//! Saved games on disk: the engine's bytes packed with Godot's own Zstandard, about a third of
//! their size. Everything here runs on the main thread, where Godot may be called.
//!
//! ```text
//! "PSIMPACK"       8 bytes
//! pack version     u32, currently 1
//! length           u64, of the saved game unpacked
//! packed bytes     Zstandard
//! checksum         32 bytes: the saved game's own last ones, so that a file cut short is known
//! ```
//!
//! All integers are little-endian. A file that does not begin so is a saved game as written
//! before there was a pack, and is read as it is.

use std::path::Path;

use godot::builtin::PackedByteArray;
use godot::classes::file_access::CompressionMode;

const MAGIC: &[u8; 8] = b"PSIMPACK";
const VERSION: u32 = 1;
const HEAD: usize = 20;
const TAIL: usize = 32;
/// The longest saved game a file may claim to hold: nothing longer is allocated for.
const LONGEST: u64 = 1 << 28;

/// Writes the saved game `bytes` to `path`, packed.
pub fn write(path: &Path, bytes: &[u8]) -> Result<(), String> {
    let packed = PackedByteArray::from(bytes)
        .compress(CompressionMode::ZSTD)
        .map_err(|_| "it could not be packed".to_string())?;
    std::fs::write(path, sealed(bytes, packed.as_slice())).map_err(|e| e.to_string())?;
    #[cfg(target_family = "wasm")]
    keep_user_files();
    Ok(())
}

/// In a web browser, user:// is a folder in memory that Godot copies to the
/// browser's storage (IndexedDB) after it has closed a file it wrote there. The engine writes
/// its saves with std::fs, which Godot does not see, so a small file written through Godot
/// after each save has the save kept too. Elsewhere nothing is needed.
#[cfg(target_family = "wasm")]
fn keep_user_files() {
    use godot::classes::FileAccess;
    use godot::classes::file_access::ModeFlags;
    if let Some(mut file) = FileAccess::open("user://saved.txt", ModeFlags::WRITE) {
        let _ = file.store_string("saved\n");
        file.close();
    }
}

/// The saved game in the file at `path`, unpacked if it is packed.
pub fn read(path: &Path) -> Result<Vec<u8>, String> {
    let file = std::fs::read(path).map_err(|e| e.to_string())?;
    let Some((length, packed, tail)) = opened(&file)? else { return Ok(file) };
    let bytes = PackedByteArray::from(packed).decompress(length, CompressionMode::ZSTD).map_err(|_| damaged())?;
    if bytes.as_slice().ends_with(tail) { Ok(bytes.to_vec()) } else { Err(damaged()) }
}

/// The file of the saved game `bytes`, given it packed.
fn sealed(bytes: &[u8], packed: &[u8]) -> Vec<u8> {
    let mut out = Vec::with_capacity(HEAD + packed.len() + TAIL);
    out.extend_from_slice(MAGIC);
    out.extend_from_slice(&VERSION.to_le_bytes());
    out.extend_from_slice(&(bytes.len() as u64).to_le_bytes());
    out.extend_from_slice(packed);
    out.extend_from_slice(&bytes[bytes.len().saturating_sub(TAIL)..]);
    out
}

/// A packed file's length unpacked, packed bytes and checksum.
type Opened<'a> = (usize, &'a [u8], &'a [u8]);

/// The parts of a packed file; `None` when it is not packed.
fn opened(file: &[u8]) -> Result<Option<Opened<'_>>, String> {
    if !file.starts_with(MAGIC) {
        return Ok(None);
    }
    if file.len() < HEAD + TAIL {
        return Err(damaged());
    }
    let version = u32::from_le_bytes(file[8..12].try_into().expect("4 bytes"));
    if version > VERSION {
        return Err("this saved game was made by a newer version of the game".to_string());
    }
    let length = u64::from_le_bytes(file[12..HEAD].try_into().expect("8 bytes"));
    if length > LONGEST {
        return Err(damaged());
    }
    let (packed, tail) = file[HEAD..].split_at(file.len() - HEAD - TAIL);
    Ok(Some((length as usize, packed, tail)))
}

fn damaged() -> String {
    "the saved game is damaged or cut short".to_string()
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_file_says_whether_it_is_packed_and_a_damaged_head_is_refused() {
        let game: Vec<u8> = (0..100).collect();
        let file = sealed(&game, b"packed");
        assert_eq!(opened(&file).unwrap(), Some((100, &b"packed"[..], &game[68..])));
        assert_eq!(opened(b"PSIMSESS and the rest").unwrap(), None);
        assert_eq!(opened(b"").unwrap(), None);
        for short in 8..HEAD + TAIL {
            assert!(opened(&file[..short]).is_err(), "cut at {short}");
        }
        let mut newer = file.clone();
        newer[8] = 2;
        assert!(opened(&newer).unwrap_err().contains("newer version"));
        let mut huge = file.clone();
        huge[12..HEAD].copy_from_slice(&u64::MAX.to_le_bytes());
        assert!(opened(&huge).is_err());
    }
}
