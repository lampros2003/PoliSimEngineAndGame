# Licences of everything the game ships or is made from

Audit of 2026-12-19. Each licence was read again on that day, from its official page or from
the licence file inside the package. Each row says whether it was "read in full", "read in
part" or "not read". Downloads were kept outside the repository and never run.

I am not a lawyer. This is a careful reading, not legal advice. Rows marked **advice** are
ones where the owner should ask a lawyer before selling the game.

The text a shipped game must carry is in `THIRD-PARTY-NOTICES.md` at the repository root.

## To do before release

Most risky first.

1. **Done in stages S45 and S46.** Menu → Credits → Licences shows `THIRD-PARTY-NOTICES.md`.
   The web build carries the file inside the game; the desktop builds
   (`tools/build_desktop.py`, stage S46) also put it beside the game. The item as it was: **Carry the notices in every build.** Godot does not put `.txt` or `.md` files into an
   exported game unless the export's include filter names them. So today an export would ship
   the fonts without the OFL text, the pictograms without a full credit, and the data without
   its licence statements. Show `THIRD-PARTY-NOTICES.md` in the game (a "Licences" sheet
   beside Credits), and also put it beside the game in desktop builds. The web build has no
   folder for the player, so there it must be in the game.
2. **Done in stage S45.** **Fix the Credits sheet** (`client/scripts/main.gd`, `CREDITS`). It must:
   - name every pictogram author: Lorc, Delapouite, sbed, Andy Meneely, Caro Asercion and
     Guard13007 (today it says "Lorc, Delapouite and others");
   - give the licence's address, https://creativecommons.org/licenses/by/3.0/;
   - say the pictograms were changed (black square removed, recoloured);
   - carry the data statements (OGL, Open Parliament Licence, map) at all times, not only
     when the map is on screen;
   - carry the Godot licence text, or a button to the Licences sheet.
3. **Done in stage S45 in the game** (the Licences sheet shows Godot's licence, the copyright
   of each of its parts and each licence text, from the Engine calls below), **and in stage S46
   beside the desktop game**: `tools/build_desktop.py` puts Godot 4.7.2's `COPYRIGHT.txt`, from
   the 4.7.2-stable tag, beside the game as `GODOT_COPYRIGHT.txt`. **Ship Godot's third-party notices.** Copy `COPYRIGHT.txt` from Godot 4.7.2 as
   `GODOT_COPYRIGHT.txt` beside desktop builds, as Godot's own guide advises. In the web
   build, show it on the Licences sheet (`Engine.get_copyright_info()` and
   `Engine.get_license_info()` give it). It holds FreeType's and the Independent JPEG Group's
   required lines, which are also in our notices.
4. **Say where godot-rust's source is** (MPL-2.0). The notices file does this. Nothing else is
   needed while we do not change its files.
5. **Read the Open Parliament Licence.** The election results ship (votes by party in each
   seat). parliament.uk refused this environment again. The owner should read
   https://www.parliament.uk/site-information/copyright-parliament/open-parliament-licence/
   and confirm commercial use with the line "Contains Parliamentary information licensed under
   the Open Parliament Licence v3.0."
6. **Real party names (advice).** The 2017 game names Labour, the Conservatives, the Liberal
   Democrats, UKIP, the Greens, the SNP, Plaid Cymru and the DUP. The 2025 game uses general
   names ("Centre-left" and so on). No party logo is used. Ask a lawyer whether real names in
   a paid game need anything more than a disclaimer.
7. **Add a disclaimer** to the start screen or Credits and to the store pages. Suggested
   words: "PoliSim is a work of fiction and a simulation. Its ministers and events are
   invented. Any likeness to real people is a coincidence. Real parties are named only to
   describe the results of real elections. No party, Parliament or government body made or
   endorses this game."
8. **Record the game's own icon and opening picture.** `client/icon.png` and
   `client/splash.png` have no credit line. Both draw "greek-temple" by Delapouite (CC BY
   3.0), and the opening picture sets "PoliSim" in Jost (OFL). The notices file now credits
   them. If the icon becomes a store image, credit it on the store page too.
9. **Pages that could not be read.** The owner should read them and confirm the licence:
   NHS England's terms (an empty challenge page came back), the Electoral Commission's
   copyright page (refused), and National Records of Scotland's copyright page (not found at
   the address tried). Addresses are in the tables.
10. **The map's own page.** The ONS dataset page for the ITL1 boundaries could not be read
    (it needs a script; its metadata service refused). The ONS licences page asks for two
    lines, which we show. Check on the dataset page whether it also asks for a Northern
    Ireland (Land and Property Services) line.
11. **Confirm `group.svg`.** Its credit named "badges" on game-icons.net. No such author or
    file exists there. The file is a short hand-made drawing, so the credit now says
    "original". The owner should confirm.
12. **Steam's DRM wrapper (advice).** CC BY 3.0 says you may not add "effective technological
    measures" that stop people using the licensed work. Do not wrap the game in Steam's
    optional DRM without advice.
13. **Done in stage S46.** `tools/build_desktop.py` exports Windows and Linux builds with
    Godot's release templates. They carry the files the two UK games read and the two notices,
    and no editor, notes, tests or goldens (its `--check` fails on any).
    `tools/package_windows.py` is gone. The item as it was: **Release builds.**
    `tools/package_windows.py` copies the whole `models` folder, with its
    `.md` notes (they name real politicians and link to news articles), and the Godot
    *editor* binary. A release should be an export from Godot's export templates, with only
    the files the game reads.
14. **Done in stage S45.** The web build runs on Emscripten 4.0.20's runtime and musl. Both are
    MIT (Emscripten is MIT or NCSA). Their notice is in `THIRD-PARTY-NOTICES.md`.
15. **Choose the game's own licence** (next section).

`docs/data/first-country-licences.md` says "passed". That is true for the sources it lists,
but items 5, 9 and 10 above are still open.

## The game's own licence: the owner decides

The repository has no `LICENSE` file. Without one, the game and its code are "all rights
reserved" by default. Others may not copy or sell it. The owner should choose and write it
down before release. The choice is the owner's. What the third-party items do and do not force:

- **godot-rust (MPL-2.0)** works file by file. If we change one of its files, that file must
  stay MPL-2.0 and its source must be offered. Our own Rust and GDScript files are a "Larger
  Work" under MPL 3.3: we may license them as we like, closed or open. We must tell players
  where godot-rust's source is (MPL 3.2), which the notices do.
- **MIT and Apache-2.0 crates and Godot (MIT)** ask only that their notices go with the game.
  They allow any licence for our code, and sale.
- **The fonts (OFL-1.1)** stay under the OFL whatever we choose. They may be sold only with
  the game, never alone.
- **The pictograms (CC BY 3.0)** stay under CC BY. Our licence must not take away the rights
  CC BY gives in them.
- **The data (OGL, Open Parliament Licence)** asks for attribution only.
- **Valve and itch.io** do not need the code to be open. A closed licence is allowed.

## Assets in the client

| Item | Where | Source and author | Licence (read on 2026-12-19) | What it requires | Verdict |
|---|---|---|---|---|---|
| 127 pictograms | `client/icons/*.svg` (rows in `client/icons/CREDITS.md`) | game-icons.net: Lorc, Delapouite, sbed, Andy Meneely (andymeneely), Caro Asercion, Guard13007. Each file was checked against the icon page of its credited author: 127 of 127 exist there, and each file's drawing matches | CC BY 3.0 Unported, https://creativecommons.org/licenses/by/3.0/legalcode. **Read in full** | Commercial use allowed. Name the author, the title if given, the licence address (4a, 4b). Say that the work was changed (3b). No technological measures that stop use (4a). No suggestion of endorsement. Not share-alike, not no-derivatives. We changed them: the black square was removed and the client recolours them | **Fine once** the Credits sheet names all six authors, gives the address and says they were changed (to do 2), and the notices ship (to do 1) |
| `group.svg` | `client/icons` | Credited to "badges" on game-icons.net; no such author exists there (author list read); sbed's "shield" differs | None needed if original | Nothing | **Fine once** the owner confirms it was drawn for the project (credit corrected) |
| 34 pictograms drawn for the project | `client/icons` (rows say "original to PoliSim") | Made by this project; the files are small, written by program | Own work | Nothing | **Fine as it is** |
| `group-remain.svg`, `group-leave.svg` | `client/icons` | Own drawings of a ring of twelve stars (the EU emblem's element) | EU legal notice, "Use of the EU emblem by third parties". **Read in part** (that section in full) | Use is free without permission if it does not suggest a link to, or support from, the EU or the Council of Europe, and is lawful | **Fine as it is** |
| `group-socialists.svg` (a red rose), `group-liberals.svg` (a dove) | `client/icons` | Own drawings | Own work | They name belief groups, not parties. A rose and a dove are common symbols | **Fine as it is**; do not use them as party badges |
| `icon.png`, `splash.png` | `client` | Painted by `client/tests/make_art.gd` from "greek-temple" by Delapouite (CC BY 3.0); the opening picture sets "PoliSim" in Jost | As the pictograms and Jost | Credit as an adaptation of greek-temple | **Fine once** recorded (to do 8; the notices now carry it) |
| IBM Plex Sans | `client/fonts/IBMPlexSans.ttf`, `IBMPlexSans-OFL.txt` | IBM Corp., designed by Mike Abbink, Paul van der Laan, Pieter van Rosmalen (Bold Monday); version 3.201, variable | SIL Open Font License 1.1, https://openfontlicense.org/documents/OFL.txt. **Read in full**. The OFL file in the repository matches the official text word for word. Reserved Font Name "Plex"; "IBM Plex" is a trademark of IBM | Ship the copyright line and the licence text with every copy (condition 2). Never sell the font alone. A changed font may not be called "Plex". Not changed by us | **Fine once** the OFL text ships in the build (to do 1) |
| Jost | `client/fonts/Jost.ttf`, `Jost-OFL.txt` | The Jost Project Authors (https://github.com/indestructible-type/Jost), version 3.710, variable | OFL 1.1. **Read in full**. The repository file matches. No Reserved Font Name | As above | **Fine once** the OFL text ships (to do 1) |
| PoliSim Marks (five glyphs of DejaVu Sans 2.37: the close cross and four triangles) | `client/fonts/Marks.ttf`, `Marks-LICENSE.txt` | Bitstream, Inc. (Bitstream Vera); DejaVu changes are in the public domain | Bitstream Vera licence. **Read in full** on 2026-12-19 from the copy in the Debian package, which leaves out the Arev part of DejaVu's licence file | Ship the copyright, trademark and permission notice. A changed font may not be named "Bitstream" or "Vera". Never sell the font alone. Changed by us: cut down to five glyphs and renamed | **Fine as it is**: the notice is in the notices file |
| 11 interface sounds | `client/sounds/*.ogg` (rows in `client/sounds/CREDITS.md`) | OpenGameArt: Kenney (2 packs), rubberduck (2 packs), StarNinjas, PWL, Fupi. Each page was read on 2026-12-19 and each says CC0 | CC0 1.0, https://creativecommons.org/publicdomain/zero/1.0/legalcode. **Read in full** | Nothing. StarNinjas asks for credit as a favour; PWL says "public domain". Trademarks and other people's rights are not waived (4a, 4c). Changed by us (trimmed, filtered, levelled) | **Fine as it is** |
| Music, "Waiting II" | `client/sounds/waiting_ii.ogg` | Kistol, OpenGameArt, 27 July 2014 | CC0 1.0. **Read in full**. The page says "Music by Kistol, but credit is not required" | Nothing | **Fine as it is**. The real name "Joseph Gilbert" in the credits file is not on that page; it was not checked |
| Shaders, addons, images other than the above | none found | | | | Nothing to record |

## Software in the shipped game

| Item | Where | Source and author | Licence (read on 2026-12-19) | What it requires | Verdict |
|---|---|---|---|---|---|
| Godot Engine 4.7.2 (runtime, export templates) | downloaded by `tools/get_godot.py` | Juan Linietsky, Ariel Manzur and Godot Engine contributors, https://godotengine.org | MIT (Expat), `LICENSE.txt` at tag 4.7.2-stable. **Read in full**. Godot's guide "Complying with licenses". **Read in full** | Include the MIT text in the game. Godot's guide also asks for its third-party notices | **Fine as it is**: the text is in the game (to do 2) and `GODOT_COPYRIGHT.txt` ships beside the desktop game (to do 3, stage S46). The web build's page, `client/web/shell.html`, is Godot's own page with additions, under the same MIT licence |
| Godot's third-party code (FreeType, HarfBuzz, ICU, libpng, Ogg Vorbis, Mbed TLS, zlib, its built-in fonts and about 90 more) | inside the Godot binaries | listed in Godot's `COPYRIGHT.txt` at 4.7.2-stable | MIT, BSD, Apache-2.0, Zlib, OFL, FTL, IJG, MPL-2.0 and others. **Read in part**: the list of parts and their licences, and the FTL and IJG credit clauses | Ship the notices. FreeType asks for a credit line; the IJG asks that the documentation say "this software is based in part on the work of the Independent JPEG Group" | **Fine as it is**: `GODOT_COPYRIGHT.txt` ships beside the desktop game (stage S46), the Licences sheet shows the same in every build, and both lines are in the notices |
| godot-rust (gdext): godot, godot-core, godot-ffi, godot-cell, godot-macros 0.5.5; at build time godot-bindings, godot-codegen 0.5.5 and gdextension-api 0.5.1 | linked into the engine library (`crates/godot`) | Bromeon and godot-rust contributors, https://github.com/godot-rust/gdext | MPL-2.0, https://www.mozilla.org/media/MPL/2.0/index.txt. **Read in full**. The crates carry no licence file of their own | Tell recipients where the source is and that it is MPL-2.0 (3.2). Keep its notices. Changed files stay MPL. We did not change it. Our own code may have any licence (3.3) | **Fine once** the notices ship (they say where the source is) |
| 27 Rust crates under "MIT OR Apache-2.0" (list in the notices) | linked into the engine library and `polisim.exe` | authors in the notices | MIT and Apache-2.0, from the files in each package (`LICENSE-MIT`, `LICENSE-APACHE`). **Read in full**. No crate has a NOTICE file | We choose MIT for each. Ship its copyright line and the MIT text | **Fine once** the notices ship |
| winnow 1.0.5, venial 0.6.1 | linked (winnow); venial is used only by a build-time macro | winnow-rs; Olivier Faure | MIT, from each package. **Read in full** | As MIT | **Fine once** the notices ship |
| unicode-ident 1.0.27 | used only by build-time macros | David Tolnay | (MIT OR Apache-2.0) AND Unicode-3.0, from its package. **Read in full** | Ship the Unicode notice with copies | **Fine once** the notices ship (it is in them, though the crate is probably not in the binary) |
| Rust standard library | linked into every Rust binary | The Rust Project Developers | MIT OR Apache-2.0 (the same texts as above) | As MIT | **Fine once** the notices ship |
| Emscripten 4.0.20 runtime, with musl (web build only) | `index.js` and Godot's web runtime in the web build (`tools/build_web.py`); the engine library links only a small start-up file of it | Emscripten authors; musl: Rich Felker et al. | Emscripten: MIT or University of Illinois/NCSA, from `LICENSE` in the emsdk 4.0.20 download. **Read in full**. musl: MIT, from `system/lib/libc/musl/COPYRIGHT`. **Read in part** (the licence and its holders). LLVM's libc++, libc++abi and compiler-rt: Apache-2.0 with LLVM Exceptions | We choose MIT. Ship the copyright lines and the MIT text. The LLVM exception asks for nothing in compiled form. Godot's own list of parts does not name Emscripten | **Fine as it is** (stage S45: the notice is in the notices file, which the game shows) |
| coi-serviceworker 0.1.7 (Pages play link only) | `tools/web/coi-serviceworker.js`, `coi-serviceworker-LICENSE.txt`; copied into the Pages site by `tools/web/make_site.py` | Guido Zuidhof and contributors | MIT. **Read in full** on 2026-12-23 from the npm package | Ship the copyright line and the MIT text | **Fine as it is**: the licence file is served beside the script |

The crate list comes from `cargo tree -p polisim-godot -e normal` and `cargo metadata` on this
date, for Linux, Windows, macOS and `wasm32-unknown-emscripten`. The list is the same on all
four, except `libc` (Linux only) and `cpufeatures` (not on the web).

## Tools used only to build (they do not ship)

| Tool | Licence (from package metadata or its page; not read in full) | Note |
|---|---|---|
| Python, pytest | PSF; MIT | Tests and data tools |
| openpyxl 3.1.5 | MIT | Reads the ONS spreadsheets |
| xlrd | BSD | Reads old `.xls` files |
| mapshaper 0.6.121 (by `npx`), Node.js | MPL-2.0; MIT | Thins the map (`tools/uk/map.py`). The map it writes is our data, not its code |
| heck, nanoserde | MIT OR Apache-2.0 | Build-time parts of godot-rust |
| The Godot editor | MIT | Builds and checks the client |

## Data the models are made from

None of these files is survey microdata. The household sample is built from published tables
(`models/uk/households/HOUSEHOLDS.md`: "No survey microdata are used"). A search of the tools,
models and engine for the UK Data Service, the Family Resources Survey and microdata formats
found no use. Figures from surveys (the Annual Population Survey, ASHE, the Labour Force Survey,
Households Below Average Income, the English Housing Survey) are the publishers' own published
tables and headline figures, which are under the OGL. The British Election Study and British
Social Attitudes were looked for and not used.

| Item | Where in the repository | Source | Licence (read on 2026-12-19) | Attribution required | Verdict |
|---|---|---|---|---|---|
| ONS time series, population, life tables, input-output, households, ASHE tables 3 and 6, trade, workforce jobs, emissions, regional income, Census 2021 by constituency (each in `models/uk/data/MANIFEST.toml`) | `models/uk/data`, `models/uk2017/data`, the generated model files | Office for National Statistics | OGL v3.0, https://www.nationalarchives.gov.uk/doc/open-government-licence/version/3/. **Read in full**. ONS terms page: **read in part** (the reuse section) | "Source: Office for National Statistics licensed under the Open Government Licence v3.0." The OGL also asks for a link to the licence where possible. No logos, no suggestion of official status | **Fine once** the statement is in the game (to do 2) |
| Nomis: Annual Population Survey by region | `models/uk/data/labour_regions.csv`, `politics/` | ONS (Nomis) | Nomis copyright page. **Read in full**: commercial reuse under the OGL, with "a source accreditation to ONS" | As ONS | **Fine once** as above |
| UK regions map (ITL1, January 2025, ultra generalised) | `models/uk/map/regions.geojson` (copy in `models/uk2017/map`) | ONS Open Geography Portal | ONS "Licences" page for geography. **Read in full**. The dataset's own page: **not read** (needs a script; its metadata service refused) | "Source: Office for National Statistics licensed under the Open Government Licence v.3.0" and "Contains OS data © Crown copyright and database right 2025". The Royal Mail line is needed only for postcode products, which we do not use | **Fine once** the lines show at all times (to do 2) and the dataset page is checked for a Northern Ireland line (to do 10) |
| Bank Rate and 10-year gilt yield | `models/uk/data/annual.csv`, `quarterly.csv` | Bank of England Database | Bank of England legal page. **Read in part** (the Database section in full): the Database is under the OGL, except some exchange-rate series. Ours are not exchange rates. The rest of the Bank's site is for non-commercial use only | "Contains Bank of England data licensed under the Open Government Licence v3.0." | **Fine once** the statement is in the game. Do not reuse the Bank's papers, charts or text |
| Public Expenditure Statistical Analyses 2019 and 2025 | `models/uk/data/functions.csv`, `models/uk2017/data/functions.csv` | HM Treasury, on GOV.UK | GOV.UK terms. **Read in part** (the reuse section): most content is under the OGL | "Contains public sector information licensed under the Open Government Licence v3.0." | **Fine once** in the game |
| UK House Price Index, figures for May 2017, December 2019 and May 2022 | `models/uk2017/README.md`, `tests/test_uk2017_trends.py` | HM Land Registry, publicdata.landregistry.gov.uk | GOV.UK terms. The index's own page: **not read**. Read it at https://www.gov.uk/government/publications/about-the-uk-house-price-index | "Contains HM Land Registry data © Crown copyright and database right", under the OGL (remembered) | **Fine once** the line is in the game |
| HMRC tax receipts | 2017 model | HM Revenue and Customs, on GOV.UK | As GOV.UK | As above | **Fine once** in the game |
| Referral to treatment waiting times | `models/uk/data/nhs_rtt.csv` | NHS England | Manifest says OGL v3.0. NHS England's terms page: **not read** (it returned an empty challenge page). Read it at https://www.england.nhs.uk/terms-and-conditions/ | As above, naming NHS England | **Fine once** the owner confirms the OGL there (to do 9) and the statement is in the game |
| Election results 2010, 2015, 2017, 2019, 2024, by party and seat | `models/uk/data/elections`, `models/uk2017/data/elections`, `politics/` | House of Commons Library, electionresults.parliament.uk | Open Parliament Licence v3.0. **Not read**: parliament.uk refused this environment (403). Candidates' names are dropped as personal data; the OGL, which the OPL follows, does not cover personal data | "Contains Parliamentary information licensed under the Open Parliament Licence v3.0." | **Fine once** the owner reads the licence and confirms (to do 5). **Advice** if anything is unclear |
| Hand-entered figures from other government bodies (DfT, DWP, Home Office, Ministry of Justice, DfE, Defra, MHCLG and the English Housing Survey, OBR; stages S53 and S57: HM Treasury, HMRC; stage S57: DCMS, the Department of Health, House of Commons Library; stage S60: the Migration Advisory Committee, the National Offender Management Service; stage S62: HM Treasury on Bank Rate, DWP's benefit cap statistics, Offender management statistics; stage S70: HM Treasury policy costings, DfE allocations, the LASPO review, the Graduate Route impact assessment, DfT core tables) | `models/uk/POLICIES.md`, `tools/uk/new_policies.py` and the model files written from it | GOV.UK and obr.uk | GOV.UK terms (read in part) and OBR copyright page (**read in full**: OGL, logos excluded) | The general OGL statement | **Fine once** the statement is in the game |
| Northern Ireland figures (home ownership, census) | `models/uk/politics` | NISRA | NISRA's Crown copyright page. **Read in full**: OGL, except logos and Land and Property Services mapping | It gives "Source: NISRA : Website: www.nisra.gov.uk" as its example | **Fine once** that line is in the game |
| Scotland's Census 2022 figures | `models/uk/politics` | National Records of Scotland | **Not read**: the copyright pages tried were not found (404). Read https://nrscotland.gov.uk/copyright-and-disclaimer | Probably the OGL statement | **Fine once** the owner confirms (to do 9) |
| EU referendum results by region (2017 game) | `politics/estimated_groups.csv` via `tools/uk/voters.py` | Electoral Commission | **Not read**: its copyright page refused (403). Read https://www.electoralcommission.org.uk/copyright | Unknown; likely an OGL statement | **Fine once** the owner confirms (to do 9) |
| Figures from polls and private research: More in Common's seven segments (sizes), YouGov, Ipsos MORI, Lord Ashcroft, IFS, SMMT, ASH; stage S53: Alma Economics for Crisis, the National Audit Office, ORR; stage S54: Mind; stage S57: YMCA, the Health Foundation and King's Fund, Martin, Lomas and Claxton, Villa, Dargay and Hanly; stage S60: the Education Endowment Foundation, FFT Education Datalab, Frontier Economics for the BBC, Independent Age, the Migration Observatory, PA, a newspaper's report of a DWP memo; stage S62: SMMT's electric car shares, ORR's journeys; stage S67: Brindley, Lomas and Siciliani, the King's Fund and Nuffield Trust on British Social Attitudes, IFS report R165; stage S70: IFS on higher education finance and Education Maintenance Allowance, ISER on infant meals, the Legal Aid Practitioners Group | `tools/uk/new_policies.py`, `tools/uk/segments.toml`, `tools/uk/voters.py`, `tools/uk/nhs.py`, `tools/uk/issues.py`, `models/uk/POLICIES.md`, and the numbers the tools write | the publishers' web pages | Not licensed to us. Only single numbers are used, as facts, and our own words describe them. No tables, text or charts were copied. The segment descriptions in `segments.toml` are our summaries and stay in the tools | None required. Naming the source is good practice | **Fine as it is**. Do not copy their charts, report text or segment write-ups into the game |
| Survey microdata (Family Resources Survey, British Election Study, British Social Attitudes) | not used | UK Data Service and others | Not open for commercial use without permission | | **Fine as it is** (not used). Keep it so |

`models/uk2017` has no `MANIFEST.toml` of its own. Its sources (`aps_regions_2017`, `iot2017`,
`pesa2019_ch5`, `ashe3_2017`, `ashe6_2017`, `hmrc_receipts`, `ge2015`, `ge2017` and their party
files) are recorded in `models/uk/data/MANIFEST.toml`.

## Names, likenesses, symbols and text

| Item | Where | Finding | Verdict |
|---|---|---|---|
| Real party names | `models/uk2017/politics.toml` (labels), the 2017 scenarios and Brexit deck, `client/scripts/whip_count.gd` (2017 wings) | Eight real parties are named in the 2017 game. The 2025 game uses general names. No party logo, rosette or colour scheme copied from a party's brand was found | **Fine once** the disclaimer is added (to do 7). **Advice** for a paid game (to do 6) |
| Ministers | `models/uk/cabinet`, `models/uk2017/cabinet_*` | All invented (for example Helen Marsh, David Okafor) | **Fine once** the disclaimer is added |
| Real politicians | Named only in design notes (`models/uk/POLICIES.md`: Owen Paterson, Dominic Cummings, Matt Hancock, with news links), not in game text. A search of game text for current and recent leaders found none | **Fine as it is** for the game. The release builds leave these notes out (to do 13, done in stage S46) |
| Real events in the 2017 deck (Brexit talks, the DUP deal, a building safety review after cladding) | `models/uk2017/brexit` | Described in our own words. No quotes found | **Fine as it is**. **Advice** if the owner is unsure about the cladding question's tone |
| Commons portcullis, Royal Arms, crests, department logos | none found | The Parliament pictogram and the game icon are a generic Greek temple. The OGL itself excludes logos and crests, so none may be taken from data sources | **Fine as it is** |
| Photographs or likenesses | none found | | **Fine as it is** |
| Text from manifestos or news | none found in game text (searched for manifestos and well-known slogans) | | **Fine as it is** |
| Constituency and place names | `politics.toml` | Facts, from the results files | **Fine as it is** |

## Counts

| Verdict | Items |
|---|---|
| Fine as it is | 16 (two Godot rows moved here in stage S46) |
| Fine once something is done | 25 |
| Must be replaced or removed | 0 |
| Not read, to check later | 0 (the Emscripten runtime was read in stage S45) |

## What could not be read, and where to read it

| Page | What happened | Where the owner can read it |
|---|---|---|
| Open Parliament Licence v3.0 | 403 from parliament.uk | https://www.parliament.uk/site-information/copyright-parliament/open-parliament-licence/ |
| NHS England terms | empty challenge page | https://www.england.nhs.uk/terms-and-conditions/ |
| Electoral Commission copyright | 403 | https://www.electoralcommission.org.uk/copyright |
| National Records of Scotland copyright | 404 at the addresses tried | https://nrscotland.gov.uk/copyright-and-disclaimer |
| ONS ITL1 January 2025 dataset page | needs a script; the metadata service refused | https://geoportal.statistics.gov.uk/datasets/67ad9f4414934171a08051d408cee70d |
