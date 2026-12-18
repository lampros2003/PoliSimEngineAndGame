# Making a mod

A mod adds to a country's model, or changes it, without editing the model's files: a new
tax, a new policy, a different view of how voters react. This guide builds the example
that ships with the game, `mods/dog_licence`, a dog licence for the United Kingdom (Great
Britain had one until the late 1980s; Northern Ireland still has). The
precise rules are in [`docs/spec/07-mods.md`](spec/07-mods.md); the model format they
build on is in [`docs/spec/01-model-format-v0.md`](spec/01-model-format-v0.md) and
[`docs/spec/06-model-format-1.md`](spec/06-model-format-1.md).

Until stage S17 the example was a wealth tax. Since stage S15 the UK has had a wealth tax of
its own (`net_wealth_tax`, on the Add policy sheet under Tax), so the start screen was
offering a mod that doubled a policy already in the game. That mod is kept for the engine's
tests (`tests/mods/wealth_tax`) and no longer ships; the example here adds something the
model lacks.

## 1. A folder and a mod.toml

Make a folder for the mod. To play it, put it in your own mods folder (the start screen
shows where: on Windows, under `%APPDATA%\Godot\app_userdata\PoliSim\mods`), or in the
game's `mods` folder. In it, `mod.toml` says what the mod is:

```toml
[mod]
id = "dog_licence"
name = "A dog licence"
version = "1.0"
model = "uk"
description = "A yearly licence for every dog, paid to the government, as Great Britain had until the late 1980s and Northern Ireland still has. Dog owners hold it against the government."
files = ["dog_licence.toml"]
```

`model = "uk"` means the start screen offers the mod only for the United Kingdom.

## 2. Add what is new

The mod's own file, `dog_licence.toml`, is written like any model file. Every name you add
starts with your mod's id, so that mods never collide.

A **lever** the player sets, which stands on the board as a policy in an area named after
its group (an area of that name if the scenario has one, else a new one at the end of the
rim). A mod cannot place nodes on the board otherwise: where indicators and groups stand,
their colours, which statistic a situation belongs to, the search's extra words and
Parliament's stances are the scenario's `[play.web]` table
([`docs/spec/05-game-client.md`](spec/05-game-client.md)). A mod's lever is a policy in
force, never one on the Add policy sheet: the sheet offers only the scenario's policies with
an `off` setting. `type = "money"` makes it an amount in pounds and pence;
`leaning = "left"`
makes raising it a bill the House of Commons votes on, as a move to the left:

```toml
[lever.dog_licence_fee]
label = "Dog licence"
group = "Tax"
icon = "id-card"
type = "money"
unit = "GBP/licence"
default = 0.0
range = [0, 200]
leaning = "left"
doc = "What a year's licence for one dog costs. Nought: no licence is needed"
```

`group` names the area the policy stands in on the board: an area of that name if the scenario
has one ("Tax" puts the dog licence among the taxes), else a new one at the end of the rim.
`icon` names its pictogram, a file in `client/icons` without `.svg`; without one it takes its
area's.

**Words.** A `label` is the thing's name on screen, and its `doc` is read by the player: under a
card's title (up to its first colon or full stop) and to a screen reader. Write
both for the player, not for whoever reads the model next: what the thing is in the world, what
moves it or what it moves, and where a figure comes from ("39% in December 2024", "a
judgement"); a sentence or two, in the game's own words (a party, approval, a question), with no
stage of the project, no file and no name from a formula. Your reasoning goes in a `# comment`
above the entry. `tests/test_words.py` holds every model and mod to this.

**Parameters** for your judgements, with a `doc` that says where the number comes from:

```toml
[param.dog_licence_bought]
doc = "Licences bought a month: one a year for each of about ten million dogs (a round figure and a judgement)"
type = "real"
unit = "licence/month"
value = 833333.33
```

A **var** or **state** of type `real` in the unit `"1"` is shown as a percentage: a share or a
rate, stored as a fraction (0.043 is "4.3%", and its month's move is in points). One that is a
number of its own (an index, a score, a count of things kept as a real, hours of congestion)
says so with `plain`: `plain = true`, or what it is measured in, in words (`plain = "hours"`),
which the game puts after the figure where it gives a figure's unit ("now 62.0 hours"). The unit stays `"1"`, so the unit checks are as before, and the
engine never reads it. Without it a business barometer of 39 would read "3900.0%". A lag of a
plain value, and the value a dilemma's effect leaves, are plain too. Stage S28: a **lever** or
a **param** of type `real` in the unit `"1"` may be marked `plain` too (what bills spent in
political capital, the capital's prices). `plain` on a flow, on a whole number, or on a value
with a unit is refused:

```toml
[state.dog_licence_queue]
label = "Dog licence queue"
doc = "Hours an owner waits at the post office for a licence"
type = "real"
unit = "1"
plain = "hours"
phase = "spending"
initial = 0.5
next = "dog_licence_queue"
```

A **flow**: money moving from one sector to another each month. It appears on the Budget
sheet by itself, because the budget is built from the flows into and out of the
government:

```toml
[flow.dog_licence_paid]
label = "Dog licences"
from = "households"
to = "government"
phase = "spending"
expr = "round(dog_licence_fee * dog_licence_bought)"
```

Units are checked: pounds a licence times licences a month is pounds a month, as a flow
must be. A mistake shows when the game starts, with the formula.

## 3. Patch what the model already does

A fee that only moved money would not count in the budget balance, which the UK model
computes from its list of receipts, and no voter would mind it. `[patch]` changes the
model's own elements, and `{base}` stands for what was there, so you add to a formula
without copying it:

```toml
[patch.var.public_receipts]
expr = "{base} + dog_licence_paid"

[patch.var.voter_fundamentals]
expr = "{base} - dog_licence_aversion * dog_licence_owners * dog_licence_fee / dog_licence_dear"
```

The second patch takes a little from every voter's regard for the government: three more
parameters say what share of voters live with a dog (three in ten), what fee an owner would
call dear (£100) and how much a dear fee weighs with one. The mod does not know which
voters own dogs, so every type of voter is taken to hold the average share of them. A mod
can single voters out: the UK's 600 voter types run by region, age band, income quintile
and in work or not, the last fastest, so a value with `dims = ["voter_type"]` can work out
a type's quintile from its position, as the wealth tax kept in `tests/mods/wealth_tax`
does to find the richest fifth:

```toml
[var.wealth_tax_richest]
type = "real"
unit = "1"
phase = "politics"
dims = ["voter_type"]
expr = "select(floor(coord(voter_type) / 2.0) - 5.0 * floor(coord(voter_type) / 10.0) == 4.0, 1.0, 0.0)"
```

To find what to patch, use the game itself: click an indicator, and **Behind last month's
change** lists what it is made of. The model's files are in
`game/models/uk/`; `politics.toml` holds the voters.

A mod patches those files from outside and never edits them. To change the UK model itself,
note that most of its files are generated (each begins "GENERATED"): such a file is changed in
its source under `tools/uk/` (a template in `tools/uk/template/`, or the script that writes it)
and the script is run again, and `tests/test_generated.py` fails when a generated file and its
source part (stage S26).

## 4. Try it

Start the game, tick the mod on the start screen and choose New game. The title bar names
the mods in play. Open the Dog licence policy (it stands among the taxes), set the fee to £50 and
advance a month: the Budget shows
about £500m a year of dog licences, and after a year the government's poll rating is about
a sixth of a point lower than it would have been (two thirds of a point at £200).
`models/uk/scenarios/dog_licence.toml` runs the same from the command line.

While playing, edit the mod's file and press F5: the mod is read again with
the model, and the change takes effect from the next month.

A saved game remembers its mods. If you load it after removing a mod, it carries on
without the mod's values and says so.

## A dilemma

A mod can put a question to the player: `mods/dock_strike` is one, for Valmora. Its file
declares a counter of months and a dilemma that opens in the third:

```toml
[dilemma.dock_strike_walkout]
label = "Dock strike"
doc = "Valmora's dockers have walked out over pay. While the ports are shut, firms lose sales"
start = "dock_strike_month >= 2"

[[dilemma.dock_strike_walkout.option]]
name = "settle"
label = "Pay the dockers"
doc = "The government meets the claim: its purchases rise by a fifth for six months"
months = 6
effect = { gov_spending = "round({base} * 1.2)" }

[[dilemma.dock_strike_walkout.option]]
name = "wait"
label = "Wait them out"
doc = "The ports stay shut for three months: firms' sales fall by a tenth"
months = 3
effect = { net_sales = "round({base} * 0.9)" }
```

`start` is when the question is put; each answer's `effect` changes formulas the model
already has, with `{base}` for the formula as it was, for `months` months from the answer
(or for good without `months`); `again_after = 24` would put the question again two years
after an answer, if `start` still holds. The game stops and asks when the dilemma opens,
and the answer shows as a pennant on the strip under the top bar while it lasts. Everything
a dilemma does is an ordinary formula, so **Behind last month's change** in government
purchases' popup shows the strike's effect. The format, with every
rule, is in [`docs/spec/06-model-format-1.md`](spec/06-model-format-1.md#dilemmas-stage-s91);
`models/valmora/scenarios/dock_strike.toml` opens Valmora with the mod.

## Values from months back, and growth rates

`prev(x)` gives a value as it was last month. For longer, a mod declares a lag:
`mods/year_on_year` follows Valmora's output a year back and works out its growth over the
year.

```toml
[lag.yoy_gdp_a_year_before]
label = "Output a year before"
of = "gdp"
steps = 12
initial = 0

[var.yoy_growth]
label = "Growth over the year"
type = "real"
unit = "1"
phase = "government"
expr = "select(yoy_gdp_a_year_before > 0, gdp / yoy_gdp_a_year_before - 1.0, 0.0)"
```

The loader turns the lag into twelve states, each passing its value on to the next, and a
value that holds `gdp` as it was twelve months before (`initial` until then); **Why it
moved last month** shows it as output twelve months before. The rules are in
[`docs/spec/06-model-format-1.md`](spec/06-model-format-1.md#lags-stage-s105). For rates
and elasticities, formulas also have `ln`, `sqrt` and `pow` (as `pow(1.0 + rate, 12)`), each
computed the same way on every machine
([`docs/spec/02-formula-language-v0.md`](spec/02-formula-language-v0.md#functions)).

## Words in other languages

A mod may bring its words in other languages: `text/fr.toml` in its folder, as
[`docs/spec/08-text.md`](spec/08-text.md) describes, with `[element.dog_licence_fee]` and
so on. A translation of a whole country is a mod too: a `mod.toml` with no files and a
`text` folder. `polisim text <scenario> <language>` lists what is left untranslated. A
dilemma's words go in `[dilemma.<name>]`, with each answer's under `option.<answer>`, as
`mods/dock_strike/text/fr.toml` shows.

## A plate for a question, a map of the country, and what the issues measure

These are a scenario's, not a mod's: they sit in the scenario's `[play]` table, which the
engine does not read (`docs/spec/05-game-client.md`).

A question's sheet opens under a **plate**, a poster-style picture made from the game's
pictograms. Without a line a question has the plain one. To give it its own, name the
question in the scenario's `[play.plates]`:

```toml
[play.plates]
dock_strike_walkout = { icon = "megaphone", tone = "brick", beside = ["jobs", "jobs"] }
```

`icon` and `beside` are file names in `client/icons` (without `.svg`); `tone` is one of
ochre, blue, brick, sage and ink; the names are read and every plate is drawn in navy. `election`, `election_lost` and `term` name the plates of
election night and the end of a term.

**A map of the country** stands on the Parliament sheet when the scenario names one:

```toml
[play.web]
map = "../map/regions.geojson"   # from the scenario's own folder
places = [
  { label = "The North", row = "approval_north", share = "share_north", regions = ["TLC", "TLD", "TLE"] },
]
```

The file is GeoJSON on a flat grid with north up: a polygon for each region with a `code`,
and the lines between and around the regions with `a` and `b`, the codes either side (`b`
empty on the coast). The open tool [mapshaper](https://github.com/mbloch/mapshaper) writes
both from any boundary file; `tools/uk/map.py` holds the whole command for the United
Kingdom's, and `models/uk/map/README.md` what the result holds. Keep the publisher's
acknowledgement in the file's `attribution`: the game shows it on the Keyboard sheet (the menu).

**What the issues measure.** The Parliament sheet shows each issue voters weigh (the
`issues` measure in `[play.politics]`) as its change since the last election. Issues measured
alike stand together under the name of their measure, given by the issue's label:

```toml
[play.politics]
issue_measures = { "Health" = "Spending per person served", "The environment" = "Path to net zero" }
issue_measure = "Spending per person served"   # for any issue not named above
```

Give neither and the issues stand without a heading.

## One board for every scenario of a country

A country's board, its short names, plates and map are written once, in the scenario the
start screen offers. Another scenario of the same country (a test of an election, say)
takes them with `from` and writes only what is its own:

```toml
[play]
from = "2025.toml"       # a scenario in the same folder
term = 24                # this scenario's own; the rest is 2025.toml's [play]
```

The other file's `[play]` is laid under this one's: tables are merged key by key, this
file's value winning, and anything else, a list among them (`headline`, the board's
`[[play.web.areas]]`), is replaced whole. The file must be in the same folder, so that the
paths in its `[play]` (the map's `"../map/regions.geojson"`) mean the same here, and must not
itself take from another; a missing file, a chain or a loop stops the scenario loading with
an error that names it. The start screen still lists a scenario by its own `title` and
`summary`, never by those it takes. `models/uk/scenarios/hung_parliament.toml` is one.

## Mistakes the game refuses

Stage S29: the game reads every file a modder writes as it is, and says what is wrong with
one, naming the file and the place, rather than starting without a part of it:

- a key an element does not take (`arnge` for `range`, `lable` for `label`) is refused, as is
  a `label`, `doc`, `group` or `icon` that is not text, or an empty `label`; so is a key
  `mod.toml`'s `[mod]` does not take (`fiels`), or a `[mod]` value that is not text;
- a file a model or a mod names (`files`, an entity's or a value's `data`) must be inside its
  own folder: a path from the folder, without `..`, never an absolute path; a scenario's
  `model` is the model's folder, never a file;
- a scenario's `[scenario]` takes only `model`, `seed`, `steps` (0 to 100,000 months),
  `preset` (text) and `mods`, and the file only `[scenario]`, `[params]`, `[levers]`,
  `[[command]]` and `[play]`; a `[params]` or `[levers]` name the model does not have, or a
  `[[command]]` that sets a lever the model does not have or to a value the lever cannot
  take, stops the scenario loading;
- in `[play]`, which the engine does not read, a value of the wrong kind (a text where a list
  is read, `term` outside 1 to 1,200, a `start` that is not `YYYY-MM`, a `tone` that is not
  one of the five), a name of a value the model does not have (in `headline`, `politics`,
  `places`, `stances`, `shelf`), or a `map` outside the model's folder or not GeoJSON, is
  left out when the game starts, and the player is told which key of which file. The game
  then uses what it would without the key.

`python3 tools/break_files.py` throws broken copies of the game's files at it, and lists any
that end otherwise.

## Limits for now

A mod cannot bring data files, add households or other record sets, add sectors, or remove
an element. Two mods may patch the same formula: the later one is applied to the earlier
one's result, and the game notes it when the game starts.
