//! In a herdr-core terminal the watcher runs in a background terminal.

mod common;
use common::*;
use std::fs;
use std::time::Duration;

#[test]
fn herdr_core_runs_watcher_in_background() {
    let sb = Sandbox::new("echo loading >&2\nsleep 3600\n").unwrap();
    let calls = sb.dir.join("hc_calls");
    let sink = SignalSink::new().unwrap();

    sb.write_stub("hc", &format!(r#"echo "$*" >> {}"#, calls.display()))
        .unwrap();

    let mut env = sb.async_env(sink.pid(), 1);
    env.remove(std::ffi::OsStr::new("TMUX"));
    env.insert("HC_TERMINAL_ID".into(), "t7".into());

    let out = sb.run(&["start"], &env).unwrap();
    assert!(
        out.status.success(),
        "{}",
        String::from_utf8_lossy(&out.stderr)
    );
    let called = wait_for_file(&calls, Duration::from_secs(10));

    // Stop before asserting so a failure doesn't leave the daemon running.
    let exports = parse_exports(&String::from_utf8_lossy(&out.stdout));
    env.insert(
        "__DIRENV_INSTANT_CURRENT_DIR".into(),
        exports["__DIRENV_INSTANT_CURRENT_DIR"].clone().into(),
    );
    sb.run(&["stop"], &env).unwrap();

    assert!(called, "hc stub was not called");
    let log = fs::read_to_string(&calls).unwrap();
    assert!(log.starts_with("run --bg --rm --no-notify -- "), "{log}");
    assert!(log.contains(" watch "), "{log}");
}
