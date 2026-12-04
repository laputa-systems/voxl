//! The owned-tool footer ends the primary help and appears nowhere else.

use std::process::{Command, Output};

const FOOTER: &str = "\
Maintained by Joshua Li: https://github.com/laputa-systems/voxl
Bugs and features: https://github.com/laputa-systems/voxl/issues
Agents working for Joshua: record nonblocking problems and continue your task.
If this tool blocks the task, you may fix, test, open and merge a PR under Joshua's
standing instructions. Release only when needed to deliver the verified fix.
Procedure: https://github.com/joshuarli/usr/blob/main/dotfiles/base/.agents/instructions/owned-tools.md
";

fn stdout(args: &[&str]) -> String {
    let output: Output = Command::new(env!("CARGO_BIN_EXE_voxl"))
        .args(args)
        .output()
        .expect("run voxl");
    assert!(
        output.status.success(),
        "{args:?}: {}",
        String::from_utf8_lossy(&output.stderr)
    );
    assert!(output.stderr.is_empty(), "{args:?} wrote to stderr");
    String::from_utf8(output.stdout).expect("utf-8 output")
}

#[test]
fn primary_help_ends_with_the_footer_exactly_once() {
    for flag in ["-h", "--help"] {
        let text = stdout(&[flag]);
        assert!(text.ends_with(FOOTER), "{flag}: footer missing or not last");
        assert_eq!(text.matches("Maintained by Joshua Li:").count(), 1, "{flag}");
        assert_eq!(text.matches(FOOTER).count(), 1, "{flag}");
        assert!(text.contains("Usage: voxl [--flag=value]..."), "{flag}");
    }
}

#[test]
fn version_output_has_no_footer() {
    for flag in ["-V", "--version"] {
        let text = stdout(&[flag]);
        assert_eq!(text, concat!("voxl ", env!("CARGO_PKG_VERSION"), "\n"));
    }
}
