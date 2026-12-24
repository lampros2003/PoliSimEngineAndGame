//! Memory for the engine's threads in a web browser.
//!
//! There one lock guards all of the page's memory. Each month of the model takes and gives back
//! many small blocks, so the threads that look ahead and the page's main thread waited for one
//! another. Here each thread keeps the small blocks it gives back and takes them again without
//! the lock. A block comes from the system at the size of its class and can go back to it from any
//! thread: a thread that holds enough of a class gives the next ones back, and one that ends gives
//! back all it holds.

use std::alloc::{GlobalAlloc, Layout, System};
use std::cell::{Cell, UnsafeCell};

/// Sizes go up by `STEP`, which is also the alignment every block has.
const STEP: usize = 16;
/// Blocks of up to `STEP * CLASSES` bytes are kept.
const CLASSES: usize = 64;
/// The most bytes a thread keeps of one class.
const MOST: usize = 64 * 1024;

/// A block given back: the next of its class.
struct Free {
    next: *mut Free,
}

struct Kept {
    lists: UnsafeCell<[(*mut Free, usize); CLASSES]>,
}

impl Drop for Kept {
    fn drop(&mut self) {
        ENDED.with(|ended| ended.set(true));
        for (class, (head, _)) in self.lists.get_mut().iter_mut().enumerate() {
            while !head.is_null() {
                let block = *head;
                // SAFETY: every block in a list came from `System` with its class's layout, is in
                // that list alone, and holds a `Free` written when it was given back.
                unsafe {
                    *head = (*block).next;
                    System.dealloc(block.cast(), layout_of(class));
                }
            }
        }
    }
}

thread_local! {
    static KEPT: Kept = const { Kept { lists: UnsafeCell::new([(std::ptr::null_mut(), 0); CLASSES]) } };
    /// The thread is ending and its lists are gone.
    static ENDED: Cell<bool> = const { Cell::new(false) };
}

fn layout_of(class: usize) -> Layout {
    // SAFETY: the alignment is a power of two and the size is far below the limit.
    unsafe { Layout::from_size_align_unchecked((class + 1) * STEP, STEP) }
}

/// The class of a block of this layout, or `None` when it is left to the system.
fn class_of(layout: &Layout) -> Option<usize> {
    let size = layout.size().max(1);
    (layout.align() <= STEP && size <= STEP * CLASSES).then(|| (size - 1) / STEP)
}

/// This thread's list of a class, handed to `use_it`; `None` once the thread is ending.
fn with_list<R>(class: usize, use_it: impl FnOnce(&mut (*mut Free, usize)) -> R) -> Option<R> {
    if ENDED.with(Cell::get) {
        return None;
    }
    // SAFETY: only this thread reaches its lists, and `use_it` below takes no memory itself, so
    // no other reference to them is alive.
    KEPT.try_with(|kept| use_it(unsafe { &mut (*kept.lists.get())[class] })).ok()
}

pub struct PerThread;

// SAFETY: a block of a class always has the class's own size and alignment, both at least what was
// asked for, wherever it came from (a list or the system) and wherever it goes back to.
unsafe impl GlobalAlloc for PerThread {
    unsafe fn alloc(&self, layout: Layout) -> *mut u8 {
        let Some(class) = class_of(&layout) else { return unsafe { System.alloc(layout) } };
        let held = with_list(class, |(head, count)| {
            let block = *head;
            if !block.is_null() {
                *head = unsafe { (*block).next };
                *count -= 1;
            }
            block
        });
        match held {
            Some(block) if !block.is_null() => block.cast(),
            _ => unsafe { System.alloc(layout_of(class)) },
        }
    }

    unsafe fn dealloc(&self, block: *mut u8, layout: Layout) {
        let Some(class) = class_of(&layout) else { return unsafe { System.dealloc(block, layout) } };
        let kept = with_list(class, |(head, count)| {
            if (*count + 1) * (class + 1) * STEP > MOST {
                return false;
            }
            let block: *mut Free = block.cast();
            unsafe { (*block).next = *head };
            *head = block;
            *count += 1;
            true
        });
        if kept != Some(true) {
            unsafe { System.dealloc(block, layout_of(class)) };
        }
    }

    unsafe fn realloc(&self, block: *mut u8, layout: Layout, size: usize) -> *mut u8 {
        // SAFETY: the caller gives a size that fits a layout of this alignment.
        let wanted = unsafe { Layout::from_size_align_unchecked(size, layout.align()) };
        match (class_of(&layout), class_of(&wanted)) {
            (None, None) => unsafe { System.realloc(block, layout, size) },
            (Some(a), Some(b)) if a == b => block,
            _ => unsafe {
                let new = self.alloc(wanted);
                if !new.is_null() {
                    std::ptr::copy_nonoverlapping(block, new, layout.size().min(size));
                    self.dealloc(block, layout);
                }
                new
            },
        }
    }
}

#[cfg(test)]
mod tests {
    use std::sync::mpsc::channel;

    /// Blocks of every size near a class's edge keep what is written in them while they grow,
    /// shrink, cross threads and are given back by a thread other than the one that asked.
    #[test]
    fn blocks_keep_what_is_in_them_across_sizes_and_threads() {
        let (send, receive) = channel::<(usize, Vec<u8>)>();
        let makers: Vec<_> = (0..4usize)
            .map(|k| {
                let send = send.clone();
                std::thread::spawn(move || {
                    for round in 0..200 {
                        for size in [1, 15, 16, 17, 500, 1008, 1023, 1024, 1025, 5000] {
                            let mark = (k * 31 + round + size) % 251;
                            let mut block = vec![mark as u8; size];
                            block.extend_from_slice(&[mark as u8; 9]);
                            block.truncate(size);
                            block.shrink_to_fit();
                            send.send((mark, block)).unwrap();
                        }
                    }
                })
            })
            .collect();
        drop(send);
        let mut held = Vec::new();
        for (mark, block) in receive {
            assert!(block.iter().all(|b| usize::from(*b) == mark));
            held.push((mark, block));
            if held.len() > 100 {
                held.swap_remove(37);
            }
        }
        assert!(held.iter().all(|(mark, block)| block.iter().all(|b| usize::from(*b) == *mark)));
        for maker in makers {
            maker.join().unwrap();
        }
    }

    /// A block has the alignment asked for, small or large, kept or not.
    #[test]
    fn blocks_are_aligned() {
        #[repr(align(64))]
        struct Wide(#[allow(dead_code)] [u8; 64]);
        for _ in 0..100 {
            let (wide, small) = (Box::new(Wide([1; 64])), Box::new(7u128));
            assert_eq!(std::ptr::from_ref(&*wide) as usize % 64, 0);
            assert_eq!(std::ptr::from_ref(&*small) as usize % align_of::<u128>(), 0);
        }
    }
}
