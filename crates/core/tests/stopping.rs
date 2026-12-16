//! Stage S31: a look ahead nobody wants any more stops within the month it is on, and one
//! that is not stopped gives what playing gives.

use std::path::PathBuf;
use std::sync::atomic::{AtomicUsize, Ordering};

use polisim_core::Session;

fn root() -> PathBuf {
    PathBuf::from(env!("CARGO_MANIFEST_DIR")).join("../..")
}

#[test]
fn a_look_ahead_stops_within_a_month() {
    let mut session = Session::open(&root().join("models/uk/scenarios/2025.toml")).unwrap();
    session.step().unwrap();
    let fork = session.fork().unwrap();

    // Asked many times within one month, not only before it.
    let asked = AtomicUsize::new(0);
    let never = || {
        asked.fetch_add(1, Ordering::SeqCst);
        false
    };
    let whole = fork.run_until(&[], 1, &never).unwrap().unwrap();
    let per_month = asked.load(Ordering::SeqCst);
    assert!(per_month > 10, "asked {per_month} times in a month");

    // Told to stop half-way through its first month: nothing comes back.
    let asked = AtomicUsize::new(0);
    let half = || asked.fetch_add(1, Ordering::SeqCst) >= per_month / 2;
    assert_eq!(fork.run_until(&[], 1, &half).unwrap(), None);
    assert!(asked.load(Ordering::SeqCst) <= per_month / 2 + 1);
    let asked = AtomicUsize::new(0);
    let half = || asked.fetch_add(1, Ordering::SeqCst) >= per_month / 2;
    assert_eq!(fork.clone().forecast(None, &[], 1, &half).unwrap(), None);

    // Not stopped, it is the month played.
    session.step().unwrap();
    assert_eq!(whole.hash, *session.history().hashes.last().unwrap());
}
