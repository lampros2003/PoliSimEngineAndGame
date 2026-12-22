# Playing PoliSim (test build)

You are the head of government of the United Kingdom from January 2025, leading the
centre-left bloc with 411 of the 650 seats in the House of Commons. The economy, the
public finances, 20,000 synthetic households and the voters are simulated month by month
from the published figures for 2024. The first general election is due in July 2029; lose
office and the game is over.

Run from the repository, the game also has Valmora, the small invented country the client was
first built on, and two example mods: a dog licence for the UK, and a dock strike for Valmora,
which puts a question to you in the third month. The release builds (stage S46) carry the two
UK games only.

## Starting

On Windows, unpack the download and run `PoliSim.exe` (on Linux, `PoliSim.x86_64`). Windows
may warn that the publisher is unknown, because the build is not signed: choose "More info",
then "Run anyway". The start screen shows the country's map on the left, in Commons green, and on the right a card
with a list of games and their mods: pick a game, tick any mods you want and
choose **New game**, or choose **Load** to open your saved game. The game is in English. Each
new game has a seed of its own, so its chance events (a scandal, a flood) fall in other
months from game to game; a saved game keeps its seed. The UK opens at the start of January 2025, with the first month already
played so that every figure has a value.

The list has two more games: the United Kingdom in 2017, as the Conservatives or as Labour. Each
opens in May 2017, in the last month of the 2015 Parliament, and the next month is the general
election of June 2017. Its result is the same in every game. As the Conservatives you win 317
seats, short of a majority, and govern with the support of the DUP's 10. As Labour you win 300
and govern with the support of the Liberal Democrats and the SNP. Sinn Féin's seven MPs do not
take their seats, so 322 is enough to win a vote. These games have the cabinet, the party, Brexit
(below) and pledges: you make them in May 2017, before the election, and they are judged at the
next one, in May 2022.

In a 2017 game you also pick the wing of your party you lead. The start screen shows the three
wings of the side you chose, each with its share of the MPs, its Brexit aim, its core vote and
how far each wing trusts you. Your wing sets the aim you start with, adds its group to your core
vote and trusts you most; the wing furthest from it trusts you least, and its ministers are less
loyal. The wings weigh answers differently: leaving with no deal pleases Brexiteers and angers
One Nation. Each cabinet is a cast of invented ministers, five a wing; the Cabinet shows each
one's wing. (From the repository, `godot --path client -- --scenario=models/valmora/scenarios/term.toml`
starts Valmora, which the start screen does not list.)

**Menu**, then **Keyboard**, lists the keys.

## Brexit (the 2017 games)

From the first month a card on the strip says **Exit day**: March 2019. Its card shows exit day,
the months to go and, once the talks begin, the deal in its four parts, how far the EU accepts it,
GDP in the end, and the whips' count of a vote on the deal today: each wing of the two main parties
and each other party, with its votes for and against and the part of the deal it holds against it. The board's
**Brexit** area holds the same months and majority, your **Brexit aim**, and the barriers to
trade with the EU once you leave.

The Brexit aim is a policy with five levels: the single market and customs union, a customs
union, a close partnership, a free trade deal, or ready to leave with no deal. The Conservatives
start where your wing stands, from the single market (Labour's Moderates) to no deal (the
Brexiteers). Changing it is a bill: it costs political
capital and the Commons votes on it. While the talks run, the text moves toward your aim each
month. A harder aim pleases Leave voters and loses Remain voters; a softer one the opposite. The
ring has both groups under **The referendum**, sized from the 2016 result in each region.

The talks come as dated questions: the order of business (July 2017), money and the Irish border
(December 2017), a transition (February 2018) and the final text (November 2018).

The deal has four parts: **trade**, **money**, **borders** and **laws**. Each answer moves one or
more of them toward the EU or apart from it. On each part's line the thick stretch is what the EU
accepts. A ring marks a part past it, and a short upright where the EU would sign.

- The single market comes only with free movement, the EU court and the payments.
- No deal comes without the money, or without an answer on the Irish border: a guarantee for
  Northern Ireland, or a whole country that stays close in trade and laws.
- The EU signs at 50 of 100. Once you sign, any part it refuses moves to its terms.

Each wing of your party judges the parts by its own lines, and so do your partners. Brexiteers mind
the court and free movement most, One Nation and Labour's Moderates mind trade, and the DUP minds the
Irish border. **Votes lost** says how many votes each part costs. A wing gives the deal more room
when your party stands high and your aim sits near its own. The sheet's **Majority for the
deal** column says where each answer leaves the count, and the vote's sheet shows the count wing
by wing. Between the rounds come other questions of the
years: unsafe cladding, the wait for Universal Credit, a contractor that collapses, the NHS at 70,
the building safety review, the 2018 Budget and a net zero target.

After the election you set the terms of supply with your partners: the DUP for the Conservatives,
the Liberal Democrats and the SNP for Labour. Money buys firm support; a promise of a public vote
on the deal does too, for Labour; "vote by vote" costs nothing but leaves them cool. The sheet's
**Partners** column says how far each answer moves your partners' support, from 0 to 100. The
Brexit answers move it too: a guarantee on the Irish border loses the DUP. The more they back you,
the more room they give the deal in the Commons. Below 35 a card says **Partners' support
strained**. The exit clock's card shows the figure.

Some questions come from the state of the country, not the calendar. If the NHS waiting list is
long in the winter, a winter crisis asks what to do with planned operations. If strikes run high
while the railways are private and strikes are not limited, rail strikes ask whose side you take.
Each September the party conference asks what your speech says.

The Commons votes on the deal in January 2019, or later if you reopened the talks or delay. You can
write the deal with the opposition: a customs union and EU rules on goods for their votes. It costs
capital, your standing with the party, most of all its right, and your partners' support. Lose
it and you choose: put it again, ask the EU for more time, call an election, leave with no deal,
or hold a second referendum. Each but the election carries a stated chance that the Commons
votes the government down, which brings an election the month after. If exit day comes with
nothing passed and no more time, the country leaves with no deal. A second referendum is the
only way to stop Brexit, and it can only be called after a lost vote; its odds are on the sheet
and go by your wing: from 1% for the Brexiteers to 25% for Labour's Moderates. The month's report gives its result.

The term ends in one of four places: left with a deal, left with no deal, still a member with
exit day moved on, or Brexit stopped. After a deal come talks on the future and, in June 2020,
the last chance to extend the transition; after no deal, talks to repair trade.

Leaving costs the economy, more the harder the break. Barriers to trade with the EU rise as the
deal moves toward no deal and phase in after the transition, or within a year of no deal. They cut
exports, imports and productivity. Uncertainty while exit day nears with nothing settled holds
back business investment and weakens the pound, which raises prices. The EU payments stop, less
the settlement a deal pays. Free movement ends, and fewer EU workers come. Each Brexit question's
sheet shows where each answer leaves **GDP in the end** and **Prices in the end**, fifteen years
on against staying in: about −1% for the single market and customs union, −4% to −5% for a
free trade deal, −8% with no deal. The Brexit aim's card shows what a change of aim does in a
year.

## Pledges

A new UK game starts with a choice: make three pledges from eight. Each is about one statistic
on the board (the NHS waiting list, poverty, child poverty, homes built, crime, emissions, net
migration and the Budget balance), with a target to reach by the July 2029 election. The sheet
shows where each stands now, where it is heading if you change nothing, the target, and what it
is worth at the election: about 1.5 points of the vote for each pledge kept, and as much lost for
each one broken. None is met by doing nothing, and each can be met. Tick three with the pointer or
with the arrow keys and Space, then **Make these pledges**.

Your pledges stay in view at the board's upper left, under the strip. Each row has a gauge: it
fills as far as the statistic has come towards its target, and the black tick is where it should
be by now, the share of the term gone. For the first six months there is no verdict: a bill takes
time to show. After that, past the tick a pledge is on course (a solid fill and a dot); short of
it, off course (a hollow fill and a ring). Click a row, or press Enter on it, to open the
statistic's popup, which shows the target and its date. A pledged statistic wears a green ring on
the board.

The month's report opens under the pledges, so both are in view. It gives each pledge's first
verdict, and then says when one goes off course or comes back on; a turn is told once two months
running show it. The stake grows over the last year before the election, and election night says
which pledges were kept and which broken, and what each was worth. Win the election and you make
three pledges for the new term: each asks for the same change as before, from where the statistic
stands then.

In a 2017 game you pledge from six, the kind of promises your party made in June 2017; the wing you
lead shades the list. They are made in May 2017 and count from there. The June 2017 election does
not judge them; the next one does, in May 2022. If an election comes early, it judges them in full
on their course so far.


The whole game is one screen, the board. It is a map of cause and effect, laid out as an
ellipse that reads from the outside in, from what you control to the people it reaches. It
is the screen itself: it cannot be dragged or zoomed, it fills the window under the top bar
and the strip beneath it, and only resizing the window, or a policy coming into force or
being repealed, lays it out again. Nothing docks beside it; the month's
report, the notices and the popups float over it.

| Place | What stands there |
|---|---|
| Outer rim | **Policies**, as discs, in arcs by area: Economy, Tax, Welfare, Health, Education, Law and order, Transport, Environment and energy, Housing, Foreign and trade. The area's name is set along the rim |
| Middle | **Indicators** (statistics), as rings: the figures your policies move, in the sector of their area (in two rows where the sector is crowded). They run from GDP and unemployment to crime, school results, homelessness, rents and energy bills |
| Group ring | **Groups** of voters: one circle of arcs round the centre, one arc a group, 27 in seven families (Beliefs, Work, Homes and places, Ages, Incomes, Families, Ways of life), the families apart and named once inside the circle. Within its family, an arc is as long as the group's share of the electorate, and never too short for its pictogram |
| Centre | The government: its approval (your party's poll rating) and its change, and the months to the election, then the seats your government would win if an election were held now against the 326 it takes ("411 seats now · 326 to win", with a green dot when you are at or above it and a red ring when below). Its rim fills as the term passes, and with one month left the election line reads "Election next month" in yellow. Click it to open Parliament |
| The strip under the top bar | **Situations** in force (a recession, a record waiting list) as pennants, and questions put to you and your answers while they last. A situation also flies a small pennant on the statistic that set it off |

The UK starts with 40 policies in force on the rim and 41 statistics inside them. The 15
policies not in force are not on the board: **Add policy** on the top bar lists them.

Size says importance: nodes come in three sizes, and the biggest are the ones that matter
most (income tax, GDP, the NHS). Every policy and indicator is named at rest from a window
of 1366 by 768 up. A group's name shows when you point at it, with its approval and last
month's change; point at any node to see its value.

The ground is a pale green-grey and the cards are white. The main button, **Next month**, is
a deep red, after the despatch boxes of the House of Commons. The line under the top bar and
the pictures at the head of a sheet are Commons green. Links are blue. Yellow, always with a dark edge, means
something is waiting for you.

Colour says what a thing is, and does not change in play:

- An **indicator**'s ring is one plain ink. A small triangle on a badge says it rose or fell
  last month: green when that was for the better (output, pay, productivity and homes built
  up; unemployment, crime, poverty, homelessness and the government borrowing rate down),
  red when for the worse, ink when neither can be said (Bank Rate, the mortgage rate).
  Nodes that moved noticeably pulse in ink after each month. When a month turns, the
  gauges, figures, badges and approval move to their new values over about a third of a
  second, and the figures on the top bar count up or down.
- A **group**'s approval is a gauge just outside its arc: the share of its likely voters
  who back the governing blocs, filled from the start of the arc and full at 60% (approvals
  sit between about 20% and 50%, so a gauge to 100% would make them all look alike). It is
  green from 38%, red under 28% and slate blue between; pale grey when there is no figure.
- A **policy**'s gauge is a pale arc round its edge, filled to where its setting sits in its
  range (for a policy of several controls, the first, such as the basic rate for Income
  tax). A yellow mark and a short line on the gauge show a change waiting for a vote. A short tick on the gauge marks the 2024 setting once the law has moved from it. A
  policy whose bill to introduce it is waiting stands as a **ghost**, with a dashed edge,
  until the vote.
- A **situation**'s pennant is green if it is good (strong growth) and red if it is bad
  (a recession), on the strip and on its statistic; an answer you gave is white with a dark
  edge for its first three months, and a question waiting for you is yellow.

**Situations belong to a statistic.** Strong growth and Recession belong to Growth, Record
NHS waiting list to the waiting list, A wave of strikes to Days lost to strikes,
Rents rising fast to Rents, and so on. While one lasts, its statistic wears a small pennant. Clicking the
situation's pennant on the strip (or its line in the month's report, or finding it by
search) lights its statistic with a yellow ring and opens the situation's own popup: in
force since when, and **Triggered by**, the statistic as it stands now, which opens that
statistic's popup.

**Pointing** at a node dims the rest and draws its links. A policy's links run to the
indicators and groups it moves most; an indicator's or a group's run back from the policies
that move it most. A link is green where the effect is good for what it reaches (for a
group, approval up), red where it is bad, and blue where neither can be said; a + or − by
the arrowhead says whether it rises or falls, and a faster-flowing line is a stronger
effect. Every link is drawn in one weight, ends a little short of the node it reaches, and
curves around the names of the lit nodes where it can. The links are not drawn from a diagram: each policy is nudged by one step,
the model is run twelve months ahead, and the links are what moved. That table is measured
again after each month, starting with the policy under the pointer; meanwhile the last
month's links stay, and a node not yet measured shows its name and detail and has its
links drawn grey, from the model's formulas, until the measured ones replace them. A loaded
game has its links at once, from the table kept in the save. Only the strongest are drawn:
up to seven indicators for a policy, and always the budget balance if the policy moves it.
A line from a policy to a group is drawn only while the law stands away from its 2024
setting or has a change waiting; a law you have not touched has no line to any group.
A faster-flowing line means more points of the group's approval, and at most five groups are
shown, the same five the policy's card lists.

**The key** ("?" on the top bar, or K, or **Menu**, then **The key**) is one page on what
every shape, colour and arc means, drawn by the board's own code.

## Search

The field on the top bar ("/" or Ctrl+F to jump to it) finds policies, statistics, groups,
situations and policies not in force, by their name, by the model's own name for them and by
the words of their description: "growth" finds Growth and the situation Strong growth,
"fuel" finds Fuel duty. As you type, a list under the field shows the matches by kind, the
best first, and the board dims to the nodes that match; the chosen match's node wears a
yellow ring. The arrow keys move through the list, Enter opens the chosen match (a situation
opens on its statistic; a policy not in force opens the Add policy sheet at it), and Esc
clears the search. On a window too narrow for everything on the top bar the field shuts to
a button, a magnifying glass, before any of the figures gives way: click it, or press "/",
and it opens to type in.

## Opening a policy

Click a policy to open its popup. It names the policy and its area, says what it is, and
opens with its main control (Income tax opens with its three rates): a slider and a field
for a number, or a row of named steps for a policy that works in levels (sentencing runs
from Much lighter to Much tougher). Further controls, such as thresholds and allowances, wait under
**More**. Rates are typed in percent, money in pounds (or with `m` or `bn` for millions and
billions), an age or a year as a whole number. Menu, **Amounts a year**, chooses whether money flows are
shown a year or a month.

A change is a **bill**. It waits, in yellow, and the House of Commons votes on it at the
start of the next month; **Undo** takes it back before then. The leading governing bloc
always votes for its own bills; the others vote for a move towards where they stand (a tax
rise is a move to the left, a tax cut to the right). With 411 seats you pass everything. If
you ever govern without a majority of your own, a bill can fail. The popup tells you the
vote before you commit: "The Commons would pass this", with the count of votes for and against.

Every bill also costs **political capital**: 5 for any bill, and up to 60 more the further
it moves a policy across its range, scaled by a weight each policy has: the big spending
lines (the NHS, schools, social care, police, pensions and benefits, public investment) weigh
3 and the main tax rates (the basic rate, VAT, National Insurance, corporation tax) 2, so a
point on the basic rate costs 6.2 and a quarter off the NHS 27.5. You start with 40 and earn
1.5 a month, up to 5 more the higher your own party's poll rating (nothing extra at 20% or
below, all of it at 40%; in a coalition only your party's rating counts) and 2 more in the
first year of a parliament, up to 100: about 4 a month at 30%. In the UK game what you earn
slows above 50, to none at 100, so capital held back costs what it would have earned; the
month's report names that part ("near the top −2.4"). Your capital is always on
the top bar, beside your approval, with what the bills waiting will cost; it turns red when
they cost more than there is. The popup says what the
bill costs and what it would leave; a bill that costs more than is left when its turn comes is not put to the
Commons, and the game tells you in the month's report.

Under the controls a chart shows the policy's history with your changes marked. Once you
move a control, **In a year** takes its place: the game is run twelve months ahead with
your waiting change and without it, and the table lists the difference. It starts with the
budget balance, then up to three lines of the budget and up to six indicators, whichever
move most for their size, then **Groups most affected**, the five whose approval it moves most, and **Statistics most
affected**. Bars are
solid green where the change is for the better and hollow red where it is for the worse. Click any row
to open that indicator or group. While the forecast works, the last figures stay, greyed,
marked "measuring".

## Adding and repealing policies

A policy that is not in force is not on the board. **Add policy** on the top bar (or A)
opens one sheet: the areas down the side, each with how many policies it has to add (greyed
when it has none), and for the area chosen, each policy not in force with a line on what it
does, what the smallest step in would cost in political capital, how the Commons would vote
on it ("Commons", a tick or cross and the count), and the groups **For** and **Against**: the three it would raise most
and the three it would lower most, from the same measured table as the links. Each row ends in an **Add** button with its
price in political capital. Choose one and the sheet closes and its
popup opens set to its smallest step: change the setting if you like, read **In a year**
and the vote, and press **Put to the Commons**. The policy stands on the board as a ghost
until the vote, and when the bill passes it grows onto the board. If the bill is voted down,
or you cannot afford it, it does not come in and the report says so.

A policy in force that can be switched off has a **Repeal** button in its popup, with the
cost and the vote it would get. When the repeal passes the policy leaves the board and goes
back to the Add policy sheet.

The UK starts with 40 policies in force and 15 to add. The first five were added in stage
S13: cannabis law, home insulation, social housing, rent controls and an electric car grant.
Stage S15 added ten more, each neutral until introduced:

| Policy | Area | What it does |
|---|---|---|
| Limits on strikes | Economy | Keep health, transport and schools running in a strike (minimum service levels), or ban strikes there |
| Research grants | Economy | Grants for business research and development |
| Wealth tax | Tax | A yearly tax on the largest savings |
| Help with energy bills | Welfare | A discount on every household's energy bills |
| Free childcare | Education | Free childcare for every young child, so more parents can work |
| Identity cards | Law and order | A national identity card for every adult |
| Public ownership of rail | Transport | Take the railways into public ownership, with fares cut |
| Congestion charging | Transport | Charge cars entering the centre of every large city |
| Onshore wind | Environment and energy | Support for new wind farms on land |
| Farm support | Environment and energy | Payments to farmers beyond today's schemes |

Two more are in force from the start at today's settings, in Economy: **Public sector pay**
(the settlement against the plans) and **Trade union law** (stronger unions, as in 2024, or
tighter ballots and notice). Nineteen real-life
policies were added to the model in real units or named levels, among them the legal age to
buy alcohol, fuel, alcohol and tobacco duty, a soft drinks levy, the prescription charge,
the bus fare cap, the ban on new petrol and diesel cars, the tuition fee cap, free school
meals, planning rules, the Winter Fuel Payment and the skilled worker visa salary
threshold. Each is neutral at its 2024 setting, so the first month is the 2024 country.
`models/uk/POLICIES.md` gives every source and says which sizes of effect are judgements,
which most of them are.

## Indicators and why they moved

Click an indicator to open its popup. It shows the figure large with last month's change; its
history, with a menu to lay one more indicator of the same unit over it; **Behind last month's
change**, which lists what the figure is made of and how much each input moved it (click an
input to follow it, **Back** returns); **Who gains, who loses**, the breakdowns the
scenario gives (poverty by group; pay by industry; each public service; and, in the popups
of Household income and Jobs, net income by income tenth, household type and region, and
jobs by industry); and **Driven by**, the policies that move it most, each opening its
own popup. The explanation is available from the second month of a game.

The figures on the top bar open the same popups, and so does every line of the Budget.

Stage S15 took nine statistics off the board, because another node already says what they
say (they stay in the model): Tax receipts (the Budget has it), Exports and Imports (the
trade balance replaces them), Housing stock (homes built), NHS treatments (the waiting list),
Jobs (unemployment), Household income (median income), Working-age poverty (poverty) and
Homes' emissions (emissions). It added twelve:

| Statistic | Area | Colour |
|---|---|---|
| Business confidence | Economy | green |
| Days lost to strikes | Economy | red |
| Research (research and development, a share of output) | Economy | green |
| Tax burden (receipts as a share of output) | Tax | blue |
| Inequality (the Gini coefficient of household income) | Welfare | red |
| Congestion | Transport | red |
| Energy bills | Environment and energy | red |
| Air pollution | Environment and energy | red |
| Farm incomes | Environment and energy | green |
| Rents | Housing | red |
| House prices | Housing | blue |
| Trade balance (exports less imports) | Foreign and trade | green |

`models/uk/STATISTICS.md` gives the audit that chose them.

## The people

Click a group to meet it. Its popup shows its approval and the month's change, its history
against the country's, its share of the electorate as a hundred figures. **Driven
by** lists what is pulling on its approval, strongest first, each with a bar and its
figure in points of approval: the laws you have moved from their 2024 setting (each a link to
its card), your decisions on questions, and the other drivers of its vote (their incomes, jobs
where they live, prices and time in office, public services and the climate, the public
finances, and rents, bills, pay and farm incomes). A law weighs on a group only by how far you
have moved it from its 2024 setting, and for as long as it stays there; put back, it weighs
nothing. With more than five laws the rest fold under "N more laws". Some groups grow or
shrink slowly with your laws (smokers, public sector workers, trade unionists, home owners,
renters, socialists and capitalists). The heading **Share of voters** then shows the share now
and the share it is heading for ("23.5%, heading for 24.5%"), and the card says what moves it and charts
the share over time. Under it, **One step up in** lists up to five laws whose next step up would move the group most, each with the size of the step and its effect in points in a year. Under **Households** stand eight households drawn from the group, as
figures for adults and children; click one for its account for the year: earnings,
pensions, income tax, National Insurance, benefits and net income, before housing costs.
The households are synthetic, so they stand for the group and are not real people.

The 27 groups, in their seven families:

| Family | Groups | What moves them most |
|---|---|---|
| Beliefs | Socialists, Capitalists, Liberals, Conservatives, Environmentalists, Patriots | Where the government stands (below), as well as how they are doing |
| Work | In work, Out of work, The self-employed, Public sector workers, Trade unionists, Farmers | Public sector workers and trade unionists: public pay against prices, and the pay bill; farmers: farm incomes; everyone a little: days lost to strikes |
| Homes and places | Home owners, Renters, Town and city, Countryside | Renters: rents; home owners: house prices; town and country: fuel duty, the bus fare cap, planning, roads and railways |
| Ages | The young, Mid-life, Pensioners | Pensioners, with low incomes: energy bills |
| Incomes | Low, Middle and High incomes | |
| Families | Parents, Lone parents | |
| Ways of life | Motorists, Drinkers, Smokers | Motorists: congestion, and the green stance; smokers: tobacco duty |

Sixteen groups have no households: the six belief groups, public sector workers, trade
unionists, farmers, home owners, renters, town and city, the countryside, motorists,
drinkers and smokers. The model has no household records for those, so each is estimated from published
shares by voter type (age, income, work, region), and its popup says where from. A voter
can be in several groups. The shares of the belief groups are judgements shaped on British
Social Attitudes and the British Election Study (`models/uk/politics/README.md`, "Beliefs,
work and places").

The seven regions (Scotland, Wales, Northern Ireland, London, the North, the Midlands, the
South) are not on the ring. They stay in the model, and are in Parliament, under **The country
by place**.

**Where the government stands.** A belief group answers less to how its members are doing
than to where the government stands. Four **stances** count the government's clear moves of
policy since 2024, net (a clear move is about five points on a tax rate, a tenth on a
spending line, or a step of a level policy):

| Stance | One end | The other end |
|---|---|---|
| State or market | The market: Capitalists | The state: Socialists |
| Liberty or order | Liberty: Liberals | Order: Conservatives |
| Green | Less green | Greener: Environmentalists |
| The nation | The world | The nation: Patriots |

In the model the liberals also dislike a move toward the nation, and motorists a greener
one. Every policy is tagged for the stances it moves. A stance moves support from one side to
the other: the country as a whole barely moves, but the groups at its ends do. A belief group's
popup says which stance it reads and where the government stands on it, and opens on **Driven
by**. The figures are judgements, kept small on purpose: a larger effect made
law and order a winning strategy on its own.

## The Cabinet

A UK game has a cabinet: seven ministers, one for each post (Chancellor, Foreign Secretary,
Home Secretary, Health, Education, Work and Pensions, Environment). **Cabinet** in the top bar,
or C, opens it. Each row shows the minister, the areas of the board their post covers, their
ability (one to five dots), their loyalty (a gauge from 0 to 100; the black tick is the restless
line, 35), the side they lean to, and what bills in their areas cost with them.

- **Ability** sets the price of a bill in the post's areas: 20% less with a minister of 5, 10%
  less with 4, the usual price with 3, 5% more with 2 and 10% more with 1. A policy's card names
  the minister's part beside the price ("Helen Marsh −0.7" on a basic rate of 22%). An empty post costs 25% more.
- **Loyalty** moves each month. Laws that move the government's stance a minister's way raise
  it, 15 points for each step along the stance and at most 25 in a month; laws that move it the
  other way lower it. Each month it drifts a tenth of the way
  back to where that minister usually stands. A new game draws each minister's starting loyalty
  from the game's seed, within 10 points of that.
- Below 35 a minister in post is **restless**. The strip says so ("Chancellor may resign in 3
  months"), and so do the month's report and the sheet. If they are still below the line when
  the months run out, they resign: 10 political capital, a fall in your party's support that fades
  over six months, and an empty post until you fill it.
- **Replace** (or **Appoint**, for an empty post) shows the back benches with the same figures.
  Appointing costs 6 political capital (2 to fill an empty post). The minister you replace loses
  20 points of loyalty and goes to the back benches; the others in the cabinet lose 5, as they
  saw a colleague sacked without cause. The new minister gains 10. The change takes effect next
  month and waits on the sheet with **Undo** until then; the top bar's capital counts it.
- A scandal in your party names the minister it concerns. Letting them go empties their post.
- Beside each loyalty figure is last month's move. While a bill or a change waits, each row shows
  where loyalty will be next month ("→ 42") with a mark on the gauge, and the policy's card shows
  how the bills waiting move each minister ("Marsh loyalty −15", "Petrie +15"); a red ring marks
  one they would take below the line.

The report's **Cabinet** section says who was appointed, who resigned or was let go, and who is
restless. A scenario without a cabinet (Valmora) shows no button.

## Your party

In a UK game your own party has a say. Its **core constituency** stands behind it (for the centre-left,
trade unionists and public sector workers; Parliament lists every party's), and it has a fixed
place on each belief. Parliament shows it under the government's figures: **Your party**, its standing with you on
a gauge from 0 to 100, last month's move, and the core constituency's groups with their approval and its change
since the start. On each scale of **Where the government stands** a ring in your party's colour
marks its place; where your laws stand further from it than the 2024 laws did, the stretch between
is shaded red. A card of a group in it wears a tag ("Centre-left core constituency").

- **Standing** moves each month, by 15 at most. Your core constituency's approval counts twice; laws
  that leave the party's places cost standing, and a minister who resigns costs 5. The month's
  report names what moved it ("Your laws: State or market −6"). While a bill waits, the policy's
  card shows what it does to standing next month, first on its line ("Party −4", the ministers'
  moves after it under "Cabinet"), and Parliament shows where standing will be ("→ 63").
- **Rebels.** Below 80, some of your own MPs vote against a bill that leaves the party's place,
  at most a third of them. The card shows them on the vote line ("✓ 615–35 · 18 rebels"); enough
  of them can vote a bill down ("✕ 310–340 · 118 rebels").
- **Money.** A core constituency that likes you adds up to 15% to the political capital you earn each month,
  and one that does not takes as much away. The month's report says so ("your core constituency −0.1"), and
  names what decisions on questions cost ("your decision −10.0").
- **A challenge.** Below 30, the strip warns "Leadership challenge in 3 months". If standing is
  still below the line when the months run out, the party challenges you. Give the unions a pay
  rise (3% for good, about £9bn a year; standing +30), face the vote (the sheet gives the chance
  of losing; lose and the game ends, win and standing +20), or buy off the rebels (15 political
  capital; standing +15). The next report shows the answer's figure as its own row
  ("Leadership challenge +30") beside the month's other moves.

## The Budget and Parliament

**Budget** in the top bar opens a sheet with every payment into the government (revenue) and
out of it (spending), this month and last, with the change between them and the change
since the game began, and the Budget balance on the last row. Click a line for its popup.

**Parliament**, from the top bar or the centre of the board, opens the
House of Commons as rows of seats by bloc, the polls for the nine blocs with their change on
last month and the seats each would win if an election were held now, the month of the next
general election, the issues voters weigh beyond the economy (health, education, policing,
the environment) against the last election, and the country by group; click a group's row
for its popup. In the list of the parties, a party with a scandal
running wears a megaphone and "Scandal · 3 mo left" (the months it has left). It opens on **Where the government stands**: the four stances as scales, each
with its marker where the government stands now, its middle marked "2024", its ends named with their belief groups and
their approval, and what moved it last ("last moved by Sentencing, March 2025"). **The country
by place** lists the seven regions with their share of adults, their backing for the
government and last month's change (for Northern Ireland, where the governing party does
not stand, a note in place of the figure). On the right of the sheet is **the map**: the country
printed darker where more back the government, in five bands (from nought to a half, or from nought to 100 when any place is above a half), with
Northern Ireland hatched. Point at a place for its name and figure; click it to open the
table at that place. In a month with an election a sheet gives the results and the new
government. If your bloc is out of government the game is over: time stops, the main button reads **New game**, and a saved game
can still be loaded. In the month after a change of government the approval figures show no change.

The blocs are not real parties: they are named for where they stand (centre-left,
centre-right, liberal, populist right, green, the Scottish and Welsh nationalists,
Northern Ireland's parties and others). In the first month each region votes as it did in
2024. After that each kind of voter (by region, age, income and work) weighs the change in
its real household income, unemployment in its region and inflation since the last
election, how long the government has been in office, and its reaction to each policy. It
also weighs the public finances: borrowing, averaged over about a year, against the last
election. Half a point of output more barely registers; each point more costs more than the
last, most among pensioners, home owners and high incomes, and borrowing well below where it
started earns a little ("Lenders' confidence"). Borrowing two points of output above the
election's level costs about 7 points of approval. Past that the cost keeps growing: about 10
points at two and a half, about 16 at four and a half, enough to bring a government down.

In the UK game a pennant, **Borrowing rising**, goes up when borrowing is one and a half
points of output above the election's level, while the cost is still about 4 to 5 points.
Its card shows the rise, the approval it costs now, the level at which lenders refuse new
government bonds one month in ten, and the chance of that this month. It goes when borrowing
is back within a point.

## Interest rates, lenders and slumps

You do not set interest rates; the Bank of England does, and you live with them.

- **Bank Rate** (Economy, blue) starts at 4.75%. Each month it moves a sixth of the way
  towards what a rule asks: higher when inflation runs above 2%, lower when unemployment
  runs above its natural rate, never below 0.1% or above 15%. A borrowed boom brings dearer
  money; a tight budget brings cheaper.
- **The government borrowing rate** (Economy, red) is what new government borrowing costs. It moves half
  as much as Bank Rate, and on top of that lenders ask a premium when borrowing runs above
  its level at the start of the game, and give a little back when it runs below. The
  interest on the debt follows it over the years.
- **The mortgage rate** (Housing, blue) starts at 3.8%. New mortgages follow Bank Rate and
  the government borrowing rate half and half, and the rate on all mortgages follows them over about two
  and a half years, as fixed deals end. Households pay the change on £1.65 trillion of
  mortgages, by age and income, out of their real income, and their votes show it; firms
  pay Bank Rate's change on their loans, and invest less when borrowing is dear.
- **The lenders' crisis** comes by chance. Nothing at the start's borrowing; then a chance
  each month that rises with borrowing above the start: about 2% at a point of output above
  it, 10% at two and 22% at three, so near certain within a year at three. Then you must
  choose between an emergency budget, paying what lenders ask, or asking the Bank of England
  to buy government bonds with new money.
- **Slumps last.** Firms and the state shed staff slowly when they want fewer (about 8% of
  the gap a month) and hire faster when they want more. Long unemployment raises the
  natural rate for a time and slows hiring, and pay falls more slowly than it rises, so a
  deep slump of your own making can outlast the policy that caused it by years.
- **Homelessness** (Housing, red) is the households in temporary accommodation in England,
  126,040 in September 2024. Rent controls, more homes built and the social housing
  programme bring it down; working-age poverty, unemployment and dearer mortgages push it
  up, over about a year.
- **Productivity** (Economy, green) is output per job against its trend, 2024 = 100. It
  follows business and public investment, school results and healthy life over about five
  years, and pay and exports follow it. It moves slowly: within a point of 100 over a term.

## Advancing time and the month's report

**Next month**, **3 mo** and **1 yr** on the top bar are one control. They run the game on
(on a wide window the buttons read "3 months" and "Year"). A run of several
months stops at a month in which a question is put to you.

In the UK game, **Next month** runs on past months that have nothing to tell, and stops at
the first month that does: a question, a bill, a situation begun or ended, an answer gone
wrong, the party or the cabinet. It runs a year at most, and stops in the last month before an
election. Press it again while it runs to stop at once. The months run show in one report,
"May to August 2026".

When the months you played have something to tell (a bill passed, voted down or refused for
want of capital, a policy come into force, a situation begun or ended, an election, a
question answered), the **month's report** opens as a window over the board, under the
date: those, and the four figures that moved most against their own usual movement. It reads
from the top by importance: the election and approval first, then your bills and decisions,
your pledges, the party and the cabinet, situations, political capital, and **Most affected**.
A run cut short by a question opens on **Awaiting your decision**. Several
months played at once give one report. Click a line to open its popup. The report stays
until you close it (Close, Esc, a line clicked, or the next month); a click on the date in
the top bar brings it back. An ordinary month opens no report: one line under the date says
what moved most, and goes after three seconds. Other notices (a game saved, a change
refused) use the same line; a problem stays there, in red, until clicked.

### Questions put to you

Sometimes the government must decide: a strike, a crisis. A sheet puts the question with
two or more answers. Each answer says what it does, and beside it are its figures. The first
row, muted, is **Regardless**: where approval and the other figures go by the month the
game would next stop to ask you something ("By September 2025"; "In a year" when nothing would
stop it) with no answer's own effects. Each answer's row then shows only what that answer adds
or takes away: approval, and where an answer moves them, the Budget balance, political capital
and the figures they move most. An empty cell means the answer leaves that figure where it would
go anyway. The month's report for that month shows the answer's own part again, under it. They are the engine's own look ahead, and arrive a moment
after the sheet; you can answer before they do. An answer that carries a chance (a gift that may
come out, a by-election) shows as it is when it works, with the
odds in their own column and what going wrong costs in its words; an answer with no chance
leaves that column empty. If it does go wrong, the month's report says so on a line of its own
("It came out  34% chance"), with what that did under it. Some answers cost political capital, and the sheet shows it. An answer that costs more than you have shows its cost in bold red, with what is left in the column's heading ("6.0 left"), and its button is off. No
month runs until you answer. When the month's report opens, the question waits behind it until
you press **Decide**, so you can read what the month did first. You can close the sheet to look at the board first, and
**Decide** (the yellow pennant on the strip, and the Next month button while a question
waits) asks again. Your decision takes effect the next month, for good or for the months it
says, and shows as a pennant, "Your decision on …", for its first three months (the report of its
month and its sheet keep it after that). The UK has twenty-four: the public sector
pay round in July 2025, an NHS winter crisis once the waiting list breaks its record, the
allies' defence summit, full prisons, a climate warning, and chances (a steelworks closing,
a chip maker choosing a site, an energy price shock, floods, a failing water company or
universities, and from 2028 fuel protests and small boats) whose months the game's seed
decides; a bank in trouble comes only with a slump, and lenders refusing government debt only
with heavy borrowing. Scandals are chances too. When one strikes your own government or a
partner of it, the question is "Decide: …" (an expenses claim, a contract, messages, a
minister's conduct, or a partner's minister), and your answer shows as "Your decision on …".
When an opposition party has a scandal it is good news: the strip and the month's report say
so, and Parliament marks that party's row with a megaphone and "Scandal · 3 mo left", the months it
has left. Each new game has its own seed, so the chances come in other months in other games.

The UK game adds 29 more questions. With the model's own, about one month in three or four
brings a decision, and the questions fill the quiet: you seldom go more than six months without
one. Some
come from your ministers and name the minister asked ("**Helen Marsh**, Chancellor"): a bid for
money, two ministers at odds, a gaffe, a deal on their bills, a back-bencher who wants a job.
Some come from your party: the conference in September, the unions, a back-bench bill, a
donor's gift, a by-election. Some are about your pledges: a review halfway through of each one
off course, the opposition's attack, a windfall. Some are openings that cost political capital:
a trade deal, a royal commission, a campaign, a pact with a smaller party. The rest come from the
country: a hospital trust, a tech firm, a heatwave, a council or a house builder going bust. Their
figures add columns the model states: "Party", "Loyalty", "Bills cost", what a pledge missed costs
at the election, and for a by-election or a gift the chance it goes wrong, which follows your
approval. Each comes only when it fits: a pact after rebels put a vote at risk, a royal commission
when bills cost dear, a pledge's review from halfway through the term (two a term at most), no
by-election in the last six months, and no two questions on one subject in a term. None of them
comes in a month that starts with two things the cabinet and the party ask of you (an empty post,
a minister who may resign, a challenge to come). No answer is
best on every figure: the strong one costs capital, money, a minister's loyalty or the party.
Each game is dealt its own share of them, so two terms bring different questions.

## Keys

| Key | Does |
|---|---|
| Space | Next month. While a question waits it brings the question back. On a control that has the keyboard, Space presses that control |
| Enter | Presses what has the keyboard; it never runs a month |
| Arrow keys (on the board) | Light the nearest policy, statistic or group of voters that way; Enter opens it, Esc puts it out, Home goes to the centre |
| Arrow keys (on a chart, on the map) | Step through the months, or the places |
| R | Open or close the month's report (the date on the top bar does the same) |
| Ctrl and +, Ctrl and −, Ctrl and 0 | The size of the screen: larger, smaller, Automatic |
| B, P, C | Open or close the Budget, Parliament, the Cabinet |
| A | Open or close the Add policy sheet |
| / or Ctrl+F | Go to search |
| Up, Down, Enter, Esc (in search) | Move through the matches, open the chosen one, clear the search |
| K | Open or close the key |
| F11 | The whole screen, or back to a window (also Menu, Full screen); the game remembers which |
| F5 | Read the model's files again (for people who edit them; see "Changing the model while playing") |
| Tab, Shift+Tab | To the next control, or the one before, on the top bar, the strip, a popup or a sheet; the one that has the keyboard wears a dark ring and shows what the pointer would show. Space or Enter presses it |
| Esc | Close what is on top: the popup, then the month's report, then the sheet. The keyboard goes back to where it was |

The single-letter keys and Space do nothing while you are typing in a field, and the letters
can be turned off altogether (Menu, Letter keys).

## Settings

**Menu** holds Save, Load, **Amounts a year**, **Size of the screen**, **Size of the text**,
**Full screen**, **Sound**, **Volume**, **Music**, The key, Keyboard, Credits, **Letter keys** and New game.

- **Size of the screen** is Automatic (chosen from the window's height) or 100% to 200%,
  as far as the window can hold: a size it cannot hold is greyed. The board is designed for
  windows from 1366 by 768 up.
- **Size of the text** makes what you read at length larger: cards, sheets, the month's
  report, tooltips (100% to 150%). It works on a small screen too, where the size of the
  screen cannot grow; the board's own names stay as they are.
- **Letter keys** turns the single-letter keys (B, P, A, K, R, /) on or off.
- **Sound** switches the interface's few sounds on or off (recorded desk sounds: paper
  for a card opening and closing, a soft wooden tap for a control, a gavel for a bill, a page
  turned for a month, a bell for a question and a deeper bell for an election; pointing makes
  no sound), and **Volume** sets them at 25%
  to 100%. **Music** switches on a quiet looped track ("Waiting II" by Kistol, CC0); it
  follows Volume.

These settings are kept between games.

## Playing without a mouse, without colour, or with a screen reader

- **Keys alone**: the whole game can be played from the keyboard (the table above).
- **Colour**: nothing is told by red against green alone. A change for the better has a
  dot before its figure and a solid bar; one for the worse a ring and a hollow bar; one that
  is neither has no mark. A statistic where less is better has a broken ring, and a move for
  the worse a hollow badge. The colours of the blocs were chosen to be told apart by readers who
  do not see red from green.
- **Larger**: Menu, Size of the text, for cards, sheets and the report on any screen; and
  Menu, Size of the screen (or Ctrl and +) for everything, where the window has room.
- **A screen reader** hears the name of every control, each card as it opens, the month's
  news, a question and an election's result. The board's own nodes are reached with the
  arrow keys and named as they light. This has been checked by script, not yet with a
  reader.
- **Sound** carries nothing the screen does not show.

## Things to try

1. **Raise fuel duty by 10p** (Transport, Fuel duty: type 62.95). The bill costs about 12
   political capital. In a year public receipts are up by about £4bn a year, less than the
   rise alone would give, because drivers buy less fuel; household emissions (part of
   Emissions) fall by about 1%; consumer inflation is a little higher for the year and the government's rating about 0.3 points lower. Motorists
   turn against you a little more than the country does, London least. Point at Fuel duty to see its links.
2. **Introduce an electric car grant** (**Add policy**, Transport, Electric car grant:
   set £3,000 a car). It costs about £1.8bn in the first year, and in a year the
   electric share of new cars about 2.6 points higher. Put it to the Commons, play a month,
   and watch the policy grow onto the board.
3. **Make sentencing tougher** (Law and order, Sentencing: choose Much tougher). The prison
   population rises over two years, by about 12,600 once it has settled, and costs about
   £0.8bn a year more; crime falls about 2% over five years. Pensioners approve and the
   young do not. In a year only the start of this shows.
4. **Liberalise planning** (Housing, Planning rules: choose Liberal). Each step builds 7.5%
   more homes, about 16,500 a year, with the effect arriving over two years; Very liberal
   adds about 30,000 homes a year and lifts output by about half a per cent after five
   years. Renters and the young gain approval, home owners lose it.
5. **Raise the basic rate by a point and open High incomes** (Tax, Income tax: type 21).
   In a year income tax receipts are up by about £5bn and household income is down. Open
   the High incomes group: its approval falls by more than Low incomes'. By region (in
   Household income's popup) Scotland loses nothing, because it sets its own rates.
6. **Cut health spending by a quarter** (Health, The NHS) and advance two years. Jobs move
   out of health and social work, public employment falls with the pay bill, the NHS
   waiting list climbs past its record, healthy life
   expectancy falls, and unemployment, the polls and the situations show the cost. Leave
   health alone instead and the list still grows, more slowly, as the population ages.
7. **Leave policy alone and advance to July 2029**, answering the questions as they come.
   Time in office wears the government down, but with an economy that holds up it keeps a
   majority. Then try the same with a slump of your own making.
8. **Make sentencing tougher and watch the beliefs split** (Law and order, Sentencing:
   choose Tougher, one step). In a year the Conservatives are about 0.6 points warmer to the
   government and the Liberals about 0.7 points cooler, the Patriots about 0.6 warmer, and
   the country barely moves (+0.04). Open Parliament: the Liberty or order scale has
   moved one step toward Order, "last moved by Sentencing".
9. **Help with energy bills** (**Add policy**, Welfare: £300 a household a year). The groups
   For and Against show on its row before you choose it. In a year Energy bills are about £300 a year
   lower (£1,772 to £1,473), Low incomes are about 2.8 points warmer and Pensioners 0.5,
   High incomes about 1.4 points cooler, the country about 0.3 points warmer, and the
   budget balance about £5bn a year worse.
10. **Charge for congestion** (**Add policy**, Transport: £5 a trip). In a year the
    congestion index falls from about 62.7 to 60.8; the Countryside cools by about 0.4
    points, Motorists by 0.2 and Town and city by 0.15, and the country by 0.2.

The figures in 8 to 10 were measured on the engine (`tools/engine.py`) the way
`tests/test_beliefs.py` measures them: the change made in February 2025 and read twelve
months later, against doing nothing. A game you play lands near them, not on them, since the
questions you answer change the year. The figures in 1 to 7 were measured before stage S15
and were not measured again.

## Saving

**Menu**, **Save** keeps one saved game, including its charts. **Load** returns to it. A game
saved with older model files still loads: it carries on with the current model, and the
game says what was carried over and what started again.

In a web browser the game also saves at the end of each month, to a file of its own. When both
saves are there, **Load** offers each with its month. **Load** on the start screen takes the
newer.

## Mods

A mod adds to the model or changes it: the example, "A dog licence", adds a lever in its
own group, which stands on the board as a policy in an area of that name, a line in the
budget and a reaction among voters. Mods live in the game's `mods` folder and
in your own, which the start screen names. A saved game remembers its mods. To make one,
see `docs/MODDING.md` in the repository: it builds the dog licence step by step.

## Changing the model while playing

The UK is written in text files in `game/models/uk/` (the formats are in `docs/spec/` of
the repository). Most of them are generated from the published data by the tools in
`tools/uk/`, but you can edit any number or formula, save the file and press F5. The game reloads the files and goes on.
If the file has a mistake, the game says what and where.

The board's layout, its policies' places and the groups are described by the scenario file,
`models/uk/scenarios/2025.toml`, under `[play.web]`, which its comment block explains. A
scenario without one gets a board made from the model's own levers and headline figures,
as Valmora does: it has no groups and no policies to introduce.

## Known limits of this build

- A new term's pledge targets are the first term's change again; they were not measured for
  reachability as the first term's were.
- One labour market for the whole country: unemployment by region is the national rate
  scaled by each region's 2024 relative rate.
- The industries share out output and jobs but do not feed back into prices or the
  economy's demand.
- Situations are reported, but have no effects of their own: a recession hurts through
  incomes and jobs, as it does in the model's economy.
- The households are synthetic, built from published tables only, not survey records. They
  carry no housing costs, tenure, car or industry of work, so a household's account is
  before housing costs.
- Most sizes of a policy's effect are documented judgements around published 2024 figures
  (`models/uk/POLICIES.md`), and voters' reactions to each policy are judgements too.
- Free school meals and the Winter Fuel Payment change public spending and voters'
  reactions, but not the incomes of the households.
- Groups are built from voter types, so they cannot be sharper than the types: where a type
  holds both owners and renters, rent controls move owners' approval less than renters'.
  Small and overlapping groups (farmers; trade unionists beside capitalists) move with their
  neighbours in the same voter types.
- The belief groups' shares and the sizes of the stances are judgements; no published table
  of shares could be opened for them.
- The build is not signed and runs inside the Godot engine executable, not as a
  standalone program.
