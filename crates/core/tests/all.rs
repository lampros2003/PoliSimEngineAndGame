//! Every test of the engine, in one program: each file beside this one is a module of it. The release build links the
//! whole engine into a program, half a minute's work, so a program for each file took longer to build than to run.

mod answers;
mod bills;
mod broken_files;
mod common;
mod conformance;
mod dilemmas;
mod explain;
mod follows;
mod forecast;
mod format1;
mod golden;
mod hoisting;
mod lags;
mod language;
mod migration;
mod mods;
mod play;
mod raking;
mod random_models;
mod responsive;
mod robustness;
mod save;
mod session;
mod situations;
mod stopping;
mod text;
mod threads;
mod uk_dilemmas;
mod uk_long_run;

#[test]
fn every_test_file_is_a_module_of_this_program() {
    let listed: Vec<&str> =
        include_str!("all.rs").lines().filter_map(|line| line.strip_prefix("mod ")?.strip_suffix(';')).collect();
    let folder = common::root().join("crates/core/tests");
    for entry in std::fs::read_dir(folder).unwrap() {
        let path = entry.unwrap().path();
        let name = path.file_stem().unwrap().to_str().unwrap();
        assert!(name == "all" || listed.contains(&name), "crates/core/tests/{name} has no `mod {name};` in all.rs");
    }
}
