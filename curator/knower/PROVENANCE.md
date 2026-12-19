# Provenance

| Field   | Value |
|---------|-------|
| Harness | Claude Code |
| Author  | Claude |
| Date    | 2026-12-19 |
| Style   | CONSTITUTION.md and STYLE.md, followed. |
| Rules   | e944bbb503ad5941 |
| Review  | **Unreviewed.** Nothing here has been read line by line by a human. |

Origin: a curator project, from the ruling of the Architect on #1522 (#1522D1 a). It holds the
thinking of delegates. That is the log of their claims, its prior, the score of each claim, and the
map of each form of judgement. The code came from `curator/audit`, which imports it. There is no
vendored source.

## Package

**Knower is a nimble package that requires its compiler and nothing else.** `src/knower.nim` is the
umbrella, and the modules sit under `src/knower/`, as in crier. `tools/build.nim` declares
`protoc`, which the suite of the log needs (section Log of claims).

**Knower and audit import each other by a relative path, and koch compiles both as one program.**
The modules of claims read the parse of blocks in `curator/audit/src/hooks.nim`, and some checks of
audit. Audit, its form check and `koch.nim` read the log through the umbrella. A sibling project
imported by its path is not a package, so it needs no requirement and no lock.

- Choice: step 1 of #1522 moves the modules of claims, and leaves the parse of blocks in audit
  (#1522D2). Step 2 moves that parse here, once its seams with the checks of a sign-off are clear.
  Sections Blocks of subagents and Quotes of claims of audit give that parse until then.
- Rejected: a move of the 8 other modules of audit that knower reads, as `checks.nim` and
  `tree.nim`. It would take most of the checker into knower.
- Cost: a change to audit runs the suites of knower, and a change to knower runs those of audit
  (`plan.nim` of audit). The suites of knower import the fixtures of audit, and `test_hooks.nim` of
  audit imports `fixtures_claims.nim` from here.
- Cost: knower takes no `nim.cfg`, as audit takes none, since its modules compile those of audit.
  So an unused import fails no build of knower, as it fails a build of crier.
- Cost: each log on `main` opens with a comment that names `curator/audit/src/claims.proto`, and a
  new log names the schema here. A rewrite of that line in each log would make `union` keep both.

## Log of claims

**`stop` adds each scored claim of a reflection to the log of its role.** A log is `claims.txtpb`, a
`Log` of `src/knower/claims.proto` as text, one `Claim` to a line, beside the record (#964, comment
7016211726). A row names as project the role of its branch, and its delegate by `sessionId`.

- Each UUID of a new row is a TypeID of its field (#1454): `delegate` of `sessionId`, `entry` of the
  `uuid` of the reflection. The reader derives key and address from `delegate`, `entry`, `row` and
  `position`. `claims.proto` reserves the fields `key` and `address`, so no hand edit makes a stored
  copy disagree with the fields (#1442). A key keeps its UUID in the text of RFC 9562, so each hash
  of a prior names its row. By `cmp` on 2026-12-18, each of the 1,821 rows of the three curator logs
  derives its stored key and address.
- A judgement stores its form in field 23, and the figure of the map of its form in field 24
  (#1515). Section Scores of claims gives both.
- Each earlier row stays as written, since `D3 a` of #1491 asks for a new version of the schema and
  no rewrite. The reader reads its bare delegate beside its stored key and address, and refuses one
  that differs, or a bare delegate with no key. A `sessionId` or `uuid` of no UUID gives no row.
  Verified by `suites/test_claims_log.nim`.
- Rejected: a rewrite of each log. It changes each line, so `union` keeps both forms where a branch
  forked before it adds rows. Cost: earlier rows keep bare UUIDs until a roll folds them, and
  `protoc` 3.21.12 drops a reserved field.
- A claim is a row of a table of claims of a `## Reflection` of the current model turn, below a
  sign-off too. It quotes a claim of a block that a call took (`isQuoting`). `No prediction`, a row
  that quotes no claim, and a cell under `State` with no marker give none. The hook refuses such a
  cell, as `❌` (#1420). Rejected: a log that reads `❌` as a miss, which no rule gives. Cost: a turn.
- A ⬜ row with a cause or an arrow takes a finding, as its claim has no result yet, and a miss
  takes 🚫 (#1425). The log stores states by name, as `STATE_MISS`, so it needs no rewrite.
- The claim takes the latest call before the reflection whose block holds it, of the kind that its
  line `**Subagent:**` names, else of any kind. A claim of a block of a critic takes the critic.
- The kind is the `subagent_type` of the call, and the effort is its input `effort`, else the
  `effort:` of its template. The model stays empty, as D1 b of #1025 rules. The state is the marker
  under `State`. The confidence is that of the row of the block, `%` or 90% (comment 7200557915).
  Else it is that under `Confidence` or `%` of the reflection, since a bullet states none apart.
- The tokens are the value right before ` tokens` on the line `**Subagent:**`, and the cost the
  value at `$`. Each reads as a cell reads it, after a space and in no mark of emphasis or code. The
  tokens take no group after a space. A `critic` that the line does not name reads `**Critic:**`.
- The hook refuses a line `**Subagent:**` of no tokens or no cost, or two of either, as the log
  writes neither. A full stop, a blank line, a label, a break, HTML or another block ends the line.
  Cost: a line with no full stop runs on into a sentence under it. Rejected: groups after a space,
  as `round 2 170 000 tokens` reads 2,170,000. It passes the line `**Critic:**` and a reflection
  with none. Verified by `suites/test_claims_log.nim`, and by `test_hooks.nim` of audit.
- An estimate takes the percentiles and the unit of its cells, and the value that opens its result.
  `Number` holds the unit under field 5, as the design gives it to the cells (comment 7194411522),
  and the text need not name it. A number of bullets takes the last three numbers and unit of its
  text, and its result alike. So one claim in either form gives one row but its text, with a result
  of the form of the tables. The scorer reads the unit of an older row from its text.
- A row takes the cause of a miss, or of a hit at 60% or less, under `Cause`, apart from `Result`
  (XII.14, #1216). The hook refuses an empty cell or a placeholder, as `-` (IV.4), also in a row of
  `No prediction` (comment 7466945693). `Cause` stays out of each form, as a table with no such row
  needs none. Rejected: a table `| # | Cause |`, read as claims. Cost: older rows hold no cause.
- Verified by `suites/test_claims_log.nim`, over a `reviewer` and `critic`, a `critic`, three calls
  of one claim, the case as found, and one claim in both forms. By hand on 2026-11-20,
  `koch hook stop` at `176d9e7a` read the input `effort` of a background call on #963. Assumed: so
  does a foreground call. Both suites hold the cause, and `test_hooks.nim` of audit each refusal.

**`stop` adds a row of kind `pick` for each ruling on a ⚠️ decision of the last sign-off before
it.** D2 b of #1435 rules it (comment 7685360788). `choice` holds each option as one block of its
chance and label (#1441D3 a), and the letter ruled (#1441D2 b). The confidence is the chance of
option a. `rulingsIn` reads a ruling where `GUIDE.md` says. Rejected: a claim of the recommendation.

- A block ties each chance to its label, and a letter shows the option ruled, `a` too. Rejected:
  two lists, which a writer can fill to two lengths, and an index from 0, which text format leaves
  out for `a`. Each repeated field takes one list, in a prior too (#1441D6, #1441D7).
- Cost: a ruling in other words, as `Go with D1 b`, gives no row, nor does one on a decision whose
  chances fail the sign-off check. A later `a` reads as an article, so `D1 b, unless a is cheaper`
  rules `b`. Assumed: a harness may write a typed `/rule` in tags, as `test_hooks.nim` of audit
  models, though each transcript read on 2026-12-14 holds plain text.
- Verified by `suites/test_claims_log.nim`, and by `test_hooks.nim` of audit. By hand on 2026-12-17,
  `koch hook stop` at `eafaaacb0` wrote one row for `/rule 35D1 b` and committed the log alone. A
  second stop and a reply wrote none.

**The branch of the checkout names the log, in the scope that its role may write.**
`contributor/<domain>/<project>/<name>` and `curator/<project>/<name>` write `claims.txtpb` at the
root of the project. A root branch `curator/<name>` writes `curator/audit/claims.txtpb`, as
`checkLayout` takes only the index right under `curator/`. Each other checkout writes
`~/.cache/koch/claims/waiting.txtpb`, with the project that its role names (`projectBranch`). A
rest branch names its role, so the rows of a resting delegate keep its project (#1491D4 a). A
checkout that names no role gives `curator`: the detached checkout of the root curator, and a tool
branch.

- `nim r koch claims` on a work branch moves the waiting rows of its project into its log, and
  commits that log alone. A branch of a curator project takes the rows of `curator` too, so the
  rows of the root curator ride in it (#1494). A moved row keeps its project.
- Each row leaves the waiting file once `HEAD` holds it, and the file goes once it holds no row.
  The push hook refuses a push of each work branch while rows of its project wait. So the rows
  ride in the current pull request, or in the next one (#1491). Verified by
  `suites/test_claims_log.nim`, but for the read of the file in `koch.nim`.
- Cost: a push after a turn that wrote rows runs `koch claims`, then `koch check` again. A tool
  branch names no role, so a row that a contributor writes there takes `curator`. A row that
  another delegate writes while `koch claims` writes the file is lost.
- Rejected: `stop` commits the rows into the worktree whose branch holds the newest commit. A ready
  pull request may take no more pushes, so that commit can stay local.
- Rejected: a rest branch writes its rows into the log in the tree, with no commit (#1491D4 c). The
  rest branch then shows a change, and `git merge --ff-only` refuses it where `main` changed that
  log.
- A new log opens with a comment that names its schema. `stop` writes no row whose key the log or
  the waiting file holds, and a failed write refuses no turn.
- A stop that refuses writes no row (#1380). Its reply always passes (`verdictStop`), and reads the
  refused turn too, since a refused turn ends where the model stops (`turnsModel`). The latest row
  of each claim of those turns stands, with its result and cause. Verified by
  `suites/test_claims_log.nim`. No suite drives `koch hook stop`, which ran by hand on a refusal and
  its reply in a transcript of Claude Code 2.1.346, 2026-12-12.
- Rejected: rows at each stop, which kept a refused state and lost a cause that the reply added.
  Rejected: a row that replaces a row of its key, which writes each row again and cannot change a
  committed one. Cost: a refusal with no reply logs no row. A reply that drops a row, or writes no
  reflection, logs its refused state and cause. A stop that another hook refuses keeps its rows.
- Each row is one line, so `.gitattributes` gives each log the merge driver `union`. Two branches
  that add rows to one log then merge clean, by `git merge-tree` too. Git reads the attribute
  from the working tree, or from `HEAD` in a bare repository, and never from the merged commits.
  Verified by hand with git 2.43.0 in scratch repositories, on 2026-11-20.
- Verified by `suites/test_claims_log.nim`, in scratch roots.
- Cost: the log of the audit project holds the rows of the root curator too, each with its project.

**`stop` commits each new row of the log of the branch, as D1 a of #1059 rules.** After
`logStop`, `commitClaims` commits the log alone, by its path, where the log holds rows that `HEAD`
lacks and lost none of its rows. Its subject, `chore(<project>): log the claims of the <kinds>`,
names each new kind where it fits `SUBJECT_MAX`, and else the subagents.

- A detached checkout, a branch outside the grammar, and a merge, cherry-pick, revert or rebase in
  progress commit nothing. Nor does a `HEAD` that is a `test` commit, since its `fix` must come
  right after it. The rows then wait in the tree, and a later stop commits them.
- The commit takes the path alone (`--only`), so a change staged for another path stays staged. A
  commit that git refuses prints its error, refuses no turn, and unstages the log that it staged.
- During a merge, git refuses the partial commit too, so no test tells that guard from git.
- Verified by `suites/test_claims_log.nim`, in scratch repositories, with the checks that the commit
  hook runs on the message. Verified by hand on 2026-11-27 with `koch hook stop` in a scratch
  worktree on a branch of `rictadni`. It wrote 8 rows of a `reviewer`, and committed the log alone.
- Cost: a commit appears that the delegate did not type, and its subject names it. It moves the
  tree, so a push after it needs `koch check` again, as each commit does.
- Rejected: a tree hash that skips the log (proposal 2 of #1059), so no check judges pushed rows.

**The log of the root curator holds the 372 claims of the effort study of #963.** D3 a of #964
(comment 7065645801) filled them by a script, which read each reflection and report of a resolver.
It wrote a row by `lineClaim` for each marker. No row names a model (#1025), and each run used one.
By hand on 2026-11-26, `protoc` and `koch figures` read each of the 767 rows, and no key repeats. On
2026-11-21, each count of a batch agrees with #963, and each of 150 outcomes with its usage.

**`lineClaim` writes the text format, and `protoc` reads it back in the suite.** This is an
exception to `CONTRIBUTOR.md`, Data, which the Architect ruled on #989 (comment 7053329096). The
hook needs no library and no `protoc` at each stop, and one row stays one line, as `union` needs.
`lineClaim` escapes each `\`, `"` and control character, and keeps UTF-8 as it is.

- `protoc --encode` reads each line against the schema, and refuses a misspelt field. Then the suite
  compares each field that `protoc --decode` prints. Verified by `suites/test_claims_log.nim`, and
  by hand on 2026-11-20: a field name misspelt in `lineClaim` fails that test.
- `tools/build.nim` declares `protobuf-compiler` through its verb `system`, so the runner installs
  `protoc` for the suite. Cost: each other machine that runs the suite needs it too.
- Rejected: bytes, then `protoc --decode`, as Data asks. By hand on 2026-11-21, `protoc` 3.21.12
  prints a row over 14 lines, and `union` joins two such rows into one block that it refuses.
  Rejected: tokens summed from the transcript of a subagent, whose cost needs a price in code.
- Cost: a cell that `stop` refuses gives no row until a reflection quotes its claim whole. A claim
  in blocks of calls of one kind takes the latest, so a replay at another level needs its own
  reflection. Rows outside the tree are lost if the machine ends before `koch claims`. Whether
  GitHub merges by `union` is unmeasured, so a branch it refuses merges `main` itself.

**`claimLine` reads each row back by hand, as D1 a of #964 rules (comment 7189788889).** A row that
names no marker reads as marked by the delegate, and `priorLine` reads a prior the same way.
Verified by `suites/test_claims_log.nim`: `protoc` and the reader read the same value of each field.

**`nim r koch roll` rolls each row that can change no more into the prior at the head of the log.**
The role that writes a log rolls it, as D2 a of #1049 rules (comment 7200192998). The prior names
the first and last day of its rows, for the decay of #1051, and the FNV-1a hash of each key. It
holds a tally for each model, effort, project, kind, marker, band and doubt (#1191). Each sum of a
tally is exact, so each figure but those by `delegate` stays to the last bit. A rolled claim weighs
as a new one, as D4 a rules.

- A log holds at most 5,000 rows, as D3 a rules, and `koch check` names a log past that cap. That is
  about 3 MB, at the 606 bytes of a mean row of the audit log on 2026-11-27.
- A claim that waits stays with its rows until a row before the cutoff marks it. So does a row from
  the cutoff on, of no key, of no real day, or of a prefix for an open study.
- Each row of a call stays where one row of that call stays, by delegate and id of call. So each
  tally keeps the mark of its doubted claim (Scores of claims, #1191). Cost: a claim that waits
  holds each row of its call. No call of `1554d7e4d` spans two days or two logs, so none splits.
- The cutoff is the first day of the month that holds the day 30 days before the latest day of the
  log. So each row of the last 30 to 60 days stays. The prior names no field of a branch, and its
  keys, tallies and partials are canonical. So two rolls of one set of rows write one line.
- Each key counts once, in the prior that names it, else in its first row. So a row that `union`
  brings back, or that a replay writes again, counts none, and the next roll drops it.
- Two priors read as the one whose keys hold those of the other. Where none does, `koch check` names
  the log, so a merge of `main` fails its branch. Since branches need not be up to date, two green
  pull requests can still put such a log on `main`. Then revert one roll, merge, and roll.
- A rolled row stays in each commit before its roll. `git log -S` of its entry names that roll: of
  its TypeID, or of the bare UUID that an earlier row holds in `address`.
  The verb refuses a log that differs from `HEAD`. Verified by hand with git 2.43.0 on 2026-11-27.
- An exact sum is one integer in units of `2^-1074`, and rounds once, as `math.fsum` rounds. Past
  the largest float it gives an infinity, and NaN or an infinity of each sign gives NaN. The header
  of `sums_exact.nim` of audit gives its cost in time.
- Cost: figures by `delegate` read the prior as one delegate, `prior`. Two keys whose hashes agree
  count as one, at an expected chance near n² / 2^65. A copy counts toward the cap until the next
  roll. A probe in scratch measured 26 bytes for the key that each rolled row leaves, 2026-11-27. So
  the prior and its read at each start grow with no bound.
- Rejected: a cutoff 30 days back, and a prior that names `HEAD`, which differ on each branch.
- Verified by `suites/test_claims_prior.nim`, `test_sums_exact.nim` of audit against `test_fsum` of
  CPython and exact rationals of Python 3.13.18, and `suites/test_claims_log.nim`. Expected: a
  delegate writes again within 30 days, as one did from 2026-11-21 to 2026-11-27.

## Scores of claims

**`claims_scores.nim` scores each claim as Metaculus does, and gives the figures of each group
(#964).** The baseline score of a claim of yes or no is `100 × (ln p − ln 0.5) / ln 2`, where `p` is
the confidence for a hit, else one minus it. A claim annulled, waiting or unmarked takes none.

- Each band of confidence, 51% to 60% and on in steps of 10 to 98%, gives its count and share of
  hits. Its credible band is the 5th and 95th percentiles of `Beta(hits + 1, misses + 1)`.
- A claim under 50% counts as its other side, at one minus its confidence, with its hit and miss
  swapped. D3 c of #964 rules it (comment 7191274618), and its baseline score stays the same.
- Verified by `suites/test_claims_scores.nim`, against a binomial sum in exact rationals. By hand
  on 2026-11-21, it fails on each of four faults put into the module on purpose.
- Rejected: the bins and the band of a perfect forecaster of Metaculus. Its bins of 0.05 hold 2 to
  6 claims of a kind, where that band runs from 0 to 1.
- A pick scores `100 × ln(N p) / ln N` for `N` options and the chance `p` of the option ruled
  (#1435). `score_math.py` of Metaculus at `a88d843` scores several outcomes so. A chance under 1%
  scores as 1%, with no floor in the source (choice), and one outside 0 to 1 takes none. Verified by
  `suites/test_claims_scores.nim`.

**A number scores as Metaculus scores a continuous question, as D2 a of #964 rules (comment
7189788889).** Each step copies a step of the source of Metaculus at `8e413fb`, which was read
and never run. The unit of a number fixes its range, as `GUIDE.md` gives it. Its confidence is
the mass between its outer two percentiles, so it places them. They are the 5th and 95th at 90%,
and the 10th and 90th at 80% (comment 7191274618). A number takes no baseline score, and no band.

- The join of the steps is a choice, which comment 7189682360 describes and the ruling accepts.
  The curve is that of the form of percentiles, with no mass beyond the range. The floor is that
  of the slider, which Metaculus puts on the slider alone.
- A curve that the form refuses takes no score. `validateUserQuantileData` refuses each step
  under 0.01 / 200 or above 0.59. Narrow percentiles make a curve that falls, and the search of
  the floor never ends on such a curve. A curve that is NaN at a place fails too, as the server
  refuses it. A percentile just above the lower bound makes one. The other checks of the server
  have no copy, since the floor gives each open bound 0.001 and caps each bucket at 0.2.
- Time and a count take their ranges by D5 a and D1 a of #964 (comment 7193361977). A count has
  bare cells, or the label `Count:` in bullets, and scores on the logarithm of the count plus one.
  It runs from a closed bound at 0 to an open bound at 100,000. D1 a names 0 alone as closed, so
  100,000 stays open, as each other bound is. An outcome beyond a closed bound takes no score.
- Verified by `suites/test_claims_scores.nim`, against two copies by hand in Python, made and run
  apart, for each unit at 80% and 90%. By hand on 2026-11-26, a suite fails on 32 of 35 faults put
  on purpose into the steps, the reader and the verb. The other three pass. The first and last
  points of `hydrateQuantiles` lie on places, so its branch for them never runs. No case gives a sum
  of exactly 1 in the search, or a place of exactly 1.
- Rejected: the log score on the logarithm with no range, whose level no other site shares.
- Cost: a number of another unit takes no score until code fixes its range.

**`koch figures` prints the figures of the logs of the tree, and `start` a table of the base rate of
each kind.** The verb keeps the marks of delegate and resolver apart, grouped by the fields that it
names, and `start` reads those of the delegate alone. Its Markdown table gives each kind a row, with
each band's share held, and `↑` or `↓` where the credible band leaves its mean (#1119). Rejected: a
map that corrects each level stated, as it hides the bias. Cost: a delegate can raise each claim to
its row, which only the baseline score charges. Verified by `suites/test_claims_scores.nim`, and by
`test_hooks.nim` of audit for the lines of `start`.

- The column `doubted` holds the claim of the one lowest figure of each call, by whole percent on
  its side. That call holds two judgements or more that held or missed, as D1 d of #1191 rules
  (comment 7517679076). No level of `start` counts it, so each arrow reads the other claims alone,
  and the verb keeps it in its level. A tie at the lowest figure gives none.
- At `1554d7e4d`, level 51% to 60% of `reviewer` mixed two groups, and only its 89 doubted claims
  gave its `↑`. They held 72% at a stated 56%, and its 71 other claims held 56% at 58%.
- Each log marks its own rows, as the roll does, and rows that mark one claim rank as that claim.
  A claim that waits takes no rank until it settles, so the mark of its call can move then.
- Cost: the rank stands in for the doubt that a delegate names. Each level holds fewer claims, so
  its band is wider: 71, down from 160, at 51% to 60% of `reviewer`.

**`start` and `koch figures` print the spread of each kind after its base rates (#1179).** It gives
the 5th, 50th and 95th percentiles of the tokens, cost and time of past calls of the kind. It reads
the last 20 calls of the kind, by date (`D4 a` of #1515). Each call counts once, and its row of last
position gives each figure (`D6 a` of #1413). A last time with no result gives none. A cell under 3
calls takes `-`.

- Choice: a later block of a call gives each figure, as it likely covers more (expected, from one
  call of 403 at `6c97f2e80`). Cost: a later block that numbers its claims from 1 again gives none.
- The percentile runs straight between the two nearest ranks (Hyndman and Fan 1996, definition 7).
- The spread reads the rows alone, since a tally of a prior keeps no figure of a call.
- Cost: `start` and the verb read the logs twice. Over the logs of `b6cb01867`, the rates took
  94 ms, and 105 ms with `doubted`. Over those of `8ed9b01b4`, six alternated pairs put the spread
  at 102 to 113 ms. Reading the last position moved it 1.9 ms on average, and the unchanged rates
  1.8 ms. Each figure is the median of nine runs of nine reads in a debug build of Nim 2.4.2. A
  four-core Xeon ran them at 2.30 GHz on 2026-12-08 and 2.10 GHz on 2026-12-12.
- Rejected: the 50th of each estimate, which states what was predicted, and not what was used.
- Verified by `suites/test_claims_scores.nim`.

**Each judgement names its form, and the log scores each form apart (#1515).** `some` claims that
at least one X exists, `none` that no X exists or that each X holds, and `other` is each other
claim. The first two forms err in opposite ways. At `93b3ce496`, the last 150 judgements of `some`
held 90% at a stated 71%, and those of `none` held 70% at 81%.

- The cell under `Form` of a table of a block gives the form (`D2 a`), and the hook refuses any
  other cell. Field 23 of a row stores it. An older row takes its form from its words
  (`formWords`), and no rewrite gives it one, as `union` keeps both forms of a rewritten row.
- `formWords` ports the rule of the measurer of #1515. On 2026-12-18 it gave the form of that rule
  to each of the 1,252 texts of the logs at `427589778`. That rule was wrong on 2 of 30 claims that
  the critic read. So a new row of a table takes its form from its column. A judgement of bullets
  has no column, so it maps by the form of its words, and its field 23 stays unspecified.
- `stop` fits `σ(a_form + b · logit p)` over the last 150 judgements of each form that held or
  missed (`D3 a`, `D4 a`). One slope serves each form, and an L2 pull of weight 1 holds the fit
  near `a = 0, b = 1`. A form of fewer than 30 judgements takes no map. Field 24 stores the figure
  of the map, and the delegate writes its own figure, so the map always fits on stated figures.
- At `93b3ce496`, the fit gives a slope of 1.00, and intercepts of +1.26 for `some`, −0.60 for
  `none` and +0.21 for `other`. So a `none` at 90% maps to 83%, and a `some` at 70% to 89%.
- Evidence: the measurer of #1515 backtested 12 methods on 1,560 judgements at `427589778`. A map
  of each form beat one map by 0.044 bits a claim, band [+0.024, +0.063], in each of three tests.
  The rate of each form alone trailed it by 0.027, with a band that holds 0. A correction of each
  delegate gained nothing. The research found that forecasting programs on Metaculus fit such a
  map after the forecast. Such a map beats a history given in context (arXiv 2509.24988).
- Rejected: a decay of 4 days. It added +0.000 once training began at 11-30, so its gain was that
  of a window. Rejected: a product of the chances of the places of a `none` claim, which no source
  tests. The guide asks for a search for faults in its place (`D5 a`, arXiv 2602.06948).
- `start` and `koch figures` print the share held of each kind and form, then the gap of each
  form. The gap is `logit((h + 1) / (n + 2)) − logit(mean figure)`, with the 5th and 95th
  percentiles of `Beta(h + 1, n − h + 1)` in log odds. It stands for the stated figure and for
  the figure of the map, over rows that hold one.
- After a reflection that logs rows, `stop` writes the table of gaps to a notice beside the log of
  findings (`noticeStop`). The next `prompt` gives it once (`D6 a`). It reads each delegate, as the
  gap of one delegate rests on few claims. A notice that cannot be written gives none, so it never
  blocks `stop`. `turnFirst` gives the turns of both notice and rows. Cost: a turn that a task
  wakes runs no `prompt`, so the notice waits.
- Cost: `stop` reads each log of the tree twice after such a reflection, once to fit and once for
  the gaps. Each read took 31 to 35 ms in a release build at `93b3ce496`, and the gaps 44 ms.
- Verified by `suites/test_claims_map.nim`, `suites/test_claims_scores.nim`,
  `suites/test_claims_log.nim`, and `test_findings_log.nim` and `test_hooks.nim` of audit. The
  map suite fits 3,000 draws of each form of a known map, at seed 1515, and finds it within 0.15.
- By hand on 2026-12-18, a suite failed on each of five faults put on purpose into the code, one
  at a time. Two dropped a window, of the map and of the gaps. The others dropped the refused turn
  of a reply, the guard of the notice and the map of bullets. No suite runs `main` of koch, so its
  calls of `noticeStop` and `takeNotice` rest on reading.

## Open questions

- Whether the column `doubted` closes the gap of the doubted claims (#1191). From 2026-11-30 to
  `1554d7e4d`, 70 held 74% at a stated 60%, +0.65 in log odds (method of comment 7506619948). The
  check counts only delegates whose earliest row, on `main` or at `03285c331`, is dated 2026-12-08
  or later (D2 b). An older one started before `GUIDE.md` named the column, so the verdict waits for
  new ones. Once 70 stand, +0.4 or more proves D1 d wrong and brings back option `c`, and +0.33 or
  less closes about half the gap. Else a check-in of the curator waits for 70 more.
- Where the parse of blocks in `curator/audit/src/hooks.nim` ends, and the checks of a sign-off
  begin. Step 2 of #1522 moves the parse here, once those seams are clear.
