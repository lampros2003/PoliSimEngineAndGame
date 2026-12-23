//! `polisim serve` as a process: the first line, one reply per request, and a model that
//! cannot load (docs/spec/09-serve.md).

use std::io::Write;
use std::path::PathBuf;
use std::process::{Command, Stdio};

fn root() -> PathBuf {
    PathBuf::from(env!("CARGO_MANIFEST_DIR")).join("../..")
}

fn serve(path: PathBuf, input: &str) -> (Option<i32>, Vec<String>) {
    serve_bytes(path, input.as_bytes())
}

fn serve_bytes(path: PathBuf, input: &[u8]) -> (Option<i32>, Vec<String>) {
    let mut child = Command::new(env!("CARGO_BIN_EXE_polisim"))
        .arg("serve")
        .arg(path)
        .stdin(Stdio::piped())
        .stdout(Stdio::piped())
        .spawn()
        .unwrap();
    // Stage S23: a server that stops at once (a model that cannot load) may close its input
    // before it is written, so a broken pipe here is no fault; what it said is checked below.
    if let Err(e) = child.stdin.take().unwrap().write_all(input) {
        assert_eq!(e.kind(), std::io::ErrorKind::BrokenPipe, "{e}");
    }
    let out = child.wait_with_output().unwrap();
    (out.status.code(), String::from_utf8(out.stdout).unwrap().lines().map(str::to_string).collect())
}

#[test]
fn one_json_line_per_request() {
    let (code, lines) = serve(root().join("models/toy"), "open {seed = 20261113}\n@1 step 240\nnope\nquit\nstep\n");
    assert_eq!(code, Some(0));
    assert_eq!(lines.len(), 4, "the hello, three replies, nothing after quit");
    assert!(lines[0].starts_with(r#"{"ok":true,"model":"toy""#));
    // The run is the toy baseline: its last row carries the recorded hash.
    let recorded = std::fs::read_to_string(root().join("models/toy/golden/baseline.hashes.csv")).unwrap();
    let last = recorded.lines().last().unwrap().split(',').nth(1).unwrap().to_string();
    assert!(lines[2].contains(&format!(r#""step":239,"hash":"{last}""#)));
    assert!(lines[3].contains(r#""kind":"request""#));
}

#[test]
fn a_model_that_cannot_load_says_why_and_stops() {
    let (code, lines) = serve(root().join("models/no_such_model"), "step\n");
    assert_eq!(code, Some(1));
    assert_eq!(lines.len(), 1);
    assert!(lines[0].starts_with(r#"{"error":"#) && lines[0].ends_with(r#""kind":"model"}"#), "{}", lines[0]);
}

/// Stage S31: a request that is not UTF-8 text gets an error line, and the requests after it
/// are answered; it used to end the session with none.
#[test]
fn a_request_that_is_not_text_is_answered_with_an_error() {
    let (code, lines) = serve_bytes(root().join("models/toy"), b"step\n\xff\xfe\nstep\r\nquit\n");
    assert_eq!(code, Some(0));
    assert_eq!(lines.len(), 4, "the hello and three replies: {lines:?}");
    assert!(lines[1].contains(r#""step":0,"#));
    assert_eq!(lines[2], r#"{"error":"a request must be UTF-8 text","kind":"request"}"#);
    assert!(lines[3].contains(r#""step":1,"#));
}

/// A copy of a run steps as the run does, and what is done to the copy leaves the run alone.
#[test]
fn a_fork_steps_as_its_run_would() {
    let input = "step 5\nfork\n@1 step 3\nfork\n@2 set tax_rate 0.5\n@2 step 3\nstep 3\n@7 fork\nquit\n";
    let (code, lines) = serve(root().join("models/toy"), input);
    assert_eq!(code, Some(0));
    assert_eq!(lines[2], r#"{"ok":true,"run":1}"#);
    assert_eq!(lines[4], r#"{"ok":true,"run":2}"#);
    assert_eq!(lines[5], r#"{"ok":true}"#);
    assert!(lines[7].contains(r#""step":7,"#));
    assert_eq!(lines[3], lines[7], "the copy and its run");
    assert_ne!(lines[6], lines[7], "a copy with a change of its own");
    assert!(lines[8].contains(r#""kind":"request""#), "no run to copy");
}
