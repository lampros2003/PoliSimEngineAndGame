//! Bills (docs/spec/06-model-format-1.md, stage S5.4): the cases in
//! conformance/bill_cases.toml, with their recorded outcomes, and the UK model's coalition
//! losing a bill, against its recorded hashes.

mod common;
use common::{check_first_step, follow, golden, root, same, simulation};

use polisim_core::Val;
use toml::Value;

#[test]
fn shared_cases_match_their_expectations() {
    check_first_step("bill_cases.toml", 20, "ran", |name, case, sim| {
        for (lever, want) in case["levers"].as_table().unwrap() {
            assert!(same(sim.scalar(lever), want), "{name}: {lever} is {:?}, not {want:?}", sim.scalar(lever));
        }
        // Stage S12.4: an expected vote may also give its cost and whether it was refused.
        let want = case["votes"].as_array().unwrap();
        assert_eq!(sim.votes().len(), want.len(), "{name}: {:?}", sim.votes());
        for (v, w) in sim.votes().iter().zip(want) {
            let w = w.as_array().unwrap();
            let got = (v.lever.as_str(), v.votes_for, v.passed);
            let expected = (w[0].as_str().unwrap(), w[1].as_integer().unwrap(), w[2].as_bool().unwrap());
            assert_eq!(got, expected, "{name}");
            if w.len() == 5 {
                assert_eq!(v.cost, w[3].as_float(), "{name}: the cost of {}", v.lever);
                assert_eq!(v.refused, w[4].as_bool().unwrap(), "{name}: {} refused", v.lever);
            }
        }
        // Stage S36: the rebels in each vote, where the case gives them.
        if let Some(rebels) = case.get("rebels").and_then(|r| r.as_array()) {
            let got: Vec<i64> = sim.votes().iter().map(|v| v.rebels).collect();
            let want: Vec<i64> = rebels.iter().map(|r| r.as_integer().unwrap()).collect();
            assert_eq!(got, want, "{name}: rebels");
        }
    });
}

#[test]
fn a_coalition_loses_a_bill_as_recorded() {
    let mut sim = simulation("models/uk/scenarios/coalition_bill.toml");
    follow(&mut sim, &golden("models/uk/golden/coalition_bill.hashes.csv"), 0);
    let votes: Vec<(&str, i64, bool)> = sim.votes().iter().map(|v| (v.lever.as_str(), v.votes_for, v.passed)).collect();
    assert_eq!(votes, [("basic_rate", 283, false), ("personal_allowance", 283, false), ("vat_rate", 627, true)]);
}

/// Stage S12.4: in the UK, two big bills in one month: the first is paid for, the second
/// costs more than is left and is refused unvoted; the costs and the refusal survive a save.
#[test]
fn a_game_refuses_a_bill_it_cannot_pay_for_and_keeps_it_through_a_save() {
    use polisim_core::Session;
    let path = root().join("models/uk/scenarios/2025.toml");
    let mut session = Session::open(&path).unwrap();
    session.step().unwrap();
    let Some(Val::F(capital)) = session.latest("political_capital") else { panic!("no political capital") };
    session.set_lever("basic_rate", Value::Float(0.5)).unwrap();
    session.set_lever("vat_rate", Value::Float(0.35)).unwrap();
    session.step().unwrap();
    let changes = session.changes();
    // Stage S13.7: both rates weigh 2. 5 + 60 * 2 * 0.3 / 1 and 5 + 60 * 2 * 0.15 / 0.5: 41
    // each, against about 47 to spend.
    let find = |lever: &str| changes.iter().find(|c| c.lever == lever).unwrap();
    let (first, second) = (find("basic_rate"), find("vat_rate"));
    assert!((first.lever.as_str(), first.passed, first.refused) == ("basic_rate", true, false), "{first:?}");
    assert!((second.lever.as_str(), second.passed, second.refused) == ("vat_rate", false, true), "{second:?}");
    assert!((first.cost.unwrap() - 41.0).abs() < 1e-9 && (second.cost.unwrap() - 41.0).abs() < 1e-9);
    assert!(capital > 41.0 && capital < 82.0, "capital {capital}");
    assert_eq!(session.latest("capital_spent"), Some(Val::F(first.cost.unwrap())));
    assert_eq!(session.latest("vat_rate"), Some(Val::F(0.2)));
    assert!(session.set_lever("capital_spent", Value::Float(0.0)).is_err(), "the player set what bills spent");
    let loaded = Session::load(&path, &session.save()).unwrap();
    assert_eq!(loaded.changes(), session.changes());
}

#[test]
fn a_game_records_the_defeat_and_keeps_it_through_a_save() {
    use polisim_core::Session;
    let path = root().join("models/uk/scenarios/early_election.toml");
    let mut session = Session::open(&path).unwrap();
    session.step().unwrap();
    session.step().unwrap();
    session.set_lever("basic_rate", Value::Float(0.18)).unwrap();
    session.step().unwrap();
    let change = &session.changes()[0];
    assert_eq!((change.lever.as_str(), change.passed, change.votes_for, change.seats), ("basic_rate", false, 283, 650));
    assert_eq!(session.latest("basic_rate"), Some(Val::F(0.2)));
    let loaded = Session::load(&path, &session.save()).unwrap();
    assert_eq!(loaded.changes(), session.changes());
}
