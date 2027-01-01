# Provenance

| Field   | Value |
|---------|-------|
| Harness | Claude Code |
| Author  | Claude |
| Date    | 2026-12-19 |
| Style   | CONSTITUTION.md and STYLE.md, followed. |
| Rules   | f739a32b545dfbee |
| Review  | **Unreviewed.** Nothing here has been read line by line by a human. |

Origin: a curator project, from the ruling of the Architect on #1522 (#1522D1 a). It holds the
thinking of delegates. That is the log of their claims, its prior, the score of each claim, and the
map of each form of judgement. The code came from `curator/overseer`, which imports it. There is no
vendored source.

## Package

**Knower is a nimble package that requires its compiler and nothing else.** `src/knower.nim` is the
umbrella, and the modules sit under `src/knower/`, as in crier. `tools/build.nim` declares
`protoc`, which the suite of the log needs (section Log of claims).

**Knower and overseer import each other by a relative path, and koch compiles both as one program.**
The parse of blocks (`blocks.nim`) reads a transcript through
`curator/overseer/src/transcripts.nim`, and the rule row of a table through `markdown.nim` of
overseer. The modules of claims read some checks of overseer. `hooks.nim` of overseer calls the
parse at each stop. Overseer, its form check and `koch.nim` read the log through the umbrella. A
sibling project imported by its path is not a package, so it needs no requirement and no lock.

- The log makes and reads each TypeID through the umbrella of bouncer, by a relative path too
  (`claims_log.nim`).
- Choice: no module of `src/` imports `hooks.nim`, so the parse of blocks keeps one direction
  (#1522). `hooks.nim` imports knower, and knower reads the types of a transcript in
  `transcripts.nim`. `parseTurn` stays in `hooks.nim`, since it reads the sign-offs and the rulings
  of a turn too.
- Choice: `rulingsIn` stays in `hooks.nim`, and `Pick`, which it fills, lives in the log of claims.
  It reads the decisions of a sign-off, and shares its read of a name of a decision with the hook
  `prompt`. So a move would split one grammar across two projects.
- Choice: the sign-off of `hooks.nim` reads the bound `DIGITS_NUMBER` of `blocks.nim`, so it stands
  once. Its working line reads the estimates of time of a block there too (`checkWorking`).
- Choice: `cellsRow`, `collapsed` and `BOLD` read Markdown, so they live in `markdown.nim` of
  overseer, beside `isRowSeparator`. Rejected: `blocks.nim`, which would make the sign-off read
  Markdown through the parse of blocks.
- Rejected: a move of the other modules of overseer that knower reads, as `checks.nim` and
  `tree.nim`. It would take most of the checker into knower.
- Cost: a change to overseer runs the suites of knower, and a change to knower runs those of
  overseer (`plan.nim` of overseer). The suites of knower import the fixtures of overseer, and
  `test_hooks.nim` of overseer imports `fixtures_blocks.nim` from here.
- Cost: knower takes no `nim.cfg`, as overseer takes none, since its modules compile those of
  overseer. So an unused import fails no build of knower, as it fails a build of crier.
- Cost: each log on `main` opens with a comment that names `curator/audit/src/claims.proto`, and a
  new log names the schema here. A rewrite of that line in each log would make `union` keep both.

## Log of claims

**`stop` adds each scored claim of a reflection to the log of its role.** A log is a `Log` of
`src/knower/claims.proto` as text, one `Claim` to a line, beside the record (#964, comment
7016211726). It is `claims.txtpb`, and one file for each branch in the folder `claims`, which each
reader joins. A row names as project the role of its branch, and its delegate by `sessionId`.

- Each UUID of a new row is a TypeID of its field (#1454): `delegate` of `sessionId`, `entry` of the
  `uuid` of the reflection. The reader derives key and address from `delegate`, `entry`, `row` and
  `position`. `claims.proto` reserves the fields `key` and `address`, so no hand edit makes a stored
  copy disagree with the fields (#1442). A key keeps its UUID in the text of RFC 9562, so each hash
  of a prior names its row. By `cmp` on 2026-12-18, each of the 1,821 rows of the three curator logs
  derives its stored key and address.
- A judgement stores its form in field 23, and the figure of the map of its form in field 24
  (#1515). Section Forms of judgements gives both.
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
- The claim takes a call before the reflection whose block holds it, of the kind that its line
  `**Subagent:**` names, else of any kind. A claim of a block of a critic takes the critic.
- Of several such calls, the one whose block holds the most rows of the reflection wins, then the
  latest. So the reflections of parallel calls, whose estimates share words, each keep their rows.
  Verified by `suites/test_claims_log.nim`. By hand on 2026-12-22, `claimsTurn` over a turn of seven
  `reviewer` calls gave 42 rows, and 29 with the latest call alone.
- Cost: where the blocks of several calls of one kind each hold every row of a reflection, the
  latest call takes them. They replace its own rows of that turn. A reply to a refusal that repeats
  one shared row alone does so, and a reply that repeats its whole reflection does not. One
  reflection on several calls gives a shared row to the call whose block holds the most rows.
- The hook checks a row against the claim that the log keeps of it. `forecastTaken` picks the call
  for both, and a row with no such claim is refused. Rejected: the first block, as a hit at 55% then
  passed with no cause. Rejected: each block, as no mark of an estimate then passed.
- The kind is the `subagent_type` of the call, and the effort is its input `effort`, else the
  `effort:` of its template. The model stays empty, as D1 b of #1025 rules. The state is the marker
  under `State`. The confidence is that of the row of the block, `%` or 90% (comment 7200557915).
  Else it is that under `%` of the reflection.
- The tokens are the value right before ` tokens` on the line `**Subagent:**`, and the cost the
  value at `$`. Each reads as a cell reads it, after a space and in no mark of emphasis or code. The
  tokens take no group after a space, and none from 2^63, where `int` wraps (`test_blocks.nim`). A
  `critic` that the line does not name reads `**Critic:**`.
- An item of a list ends that line, as Markdown opens one under a bullet (`isItem`). Below two
  columns, each marker or number opens one. From two, only a marker or a number of value 1 with text
  after it does, so `01.` does as `1.`. Rejected: each number at each indent, which cuts a wrap that
  opens with `2. `. Cost: from six columns, Markdown reads text there.
  - Verified by `suites/test_blocks.nim`, for each form at each indent up to five columns. Its
    verdicts are the breaks that pandoc 3.1.3 of GFM gave on 2026-11-20.
- The hook refuses a line `**Subagent:**` of no tokens or no cost, or two of either, as the log
  writes neither. A full stop, a blank line, a label, a break, HTML or another block ends the line.
  Cost: a line with no full stop runs on into a sentence under it. Rejected: groups after a space,
  as `round 2 170 000 tokens` reads 2,170,000. It passes the line `**Critic:**` and a reflection
  with none. Verified by `suites/test_claims_log.nim`, and by `suites/test_blocks.nim`.
- An estimate takes the percentiles and the unit of its cells, and the value that opens its result.
  `Number` holds the unit under field 5, as the design gives it to the cells (comment 7194411522),
  and the text need not name it. The scorer reads the unit of a row from before the tables from its
  text (`unitText`).
- A row takes the cause of a miss, or of a hit at 60% or less, under `Cause`, apart from `Result`
  (XII.14, #1216). The hook refuses an empty cell or a placeholder, as `-` (IV.4), also in a row of
  `No prediction` (comment 7466945693). `Cause` stays out of each form, as a table with no such row
  needs none. Rejected: a table `| # | Cause |`, read as claims. Cost: older rows hold no cause.
- Verified by `suites/test_claims_log.nim`, over a `reviewer` and `critic`, a `critic`, three calls
  of one claim, the case as found, and one claim in both forms. By hand on 2026-11-20,
  `koch hook stop` at `176d9e7a` read the input `effort` of a background call on #963. Assumed: so
  does a foreground call. Both suites hold the cause, and `suites/test_blocks.nim` each refusal.

**`stop` adds a row of kind `pick` for each ruling on a ⚠️ decision of the last sign-off before
it.** D2 b of #1435 rules it (comment 7685360788). `choice` holds each option as one block of its
chance and label (#1441D3 a), and the letter ruled (#1441D2 b). The confidence is the chance of
option a. `rulingsIn` reads a ruling where `GUIDE.md` says. Rejected: a claim of the recommendation.

- A block ties each chance to its label, and a letter shows the option ruled, `a` too. Rejected:
  two lists, which a writer can fill to two lengths, and an index from 0, which text format leaves
  out for `a`. Each repeated field takes one list, in a prior too (#1441D6, #1441D7).
- Cost: a ruling in other words, as `Go with D1 b`, gives no row, nor does one on a decision whose
  chances fail the sign-off check. A later `a` reads as an article, so `D1 b, unless a is cheaper`
  rules `b`. Assumed: a harness may write a typed `/rule` in tags, as `test_hooks.nim` of overseer
  models, though each transcript read on 2026-12-14 holds plain text.
- Verified by `suites/test_claims_log.nim`, and by `curator/overseer/tests/suites/test_hooks.nim`.
  By hand on 2026-12-17, `koch hook stop` at `eafaaacb0` wrote one row for `/rule 35D1 b` and
  committed the log alone. A second stop and a reply wrote none.

**The branch of the checkout names its file, in the scope that its role may write.**
`contributor/<domain>/<project>/<name>` and `curator/<project>/<name>` write `claims/<name>.txtpb`
of the project. A root branch `curator/<name>` writes `curator/overseer/claims/<name>.txtpb`, as
`checkLayout` takes only the index right under `curator/`. Each other checkout writes
`~/.cache/koch/claims/waiting.txtpb`, with the project that its role names (`projectBranch`). A
rest branch names its role, so the rows of a resting delegate keep its project (#1491D4 a). A
checkout that names no role gives `curator`: the detached checkout of the root curator, and a tool
branch.

- `nim r koch claims` on a work branch moves the waiting rows of its project into its file, and
  commits that file alone. A branch of a curator project takes the rows of `curator` too, so the
  rows of the root curator ride in it (#1494). A moved row keeps its project.
- Each row leaves the waiting file once `HEAD` holds it, and the file goes once it holds no row.
  The push hook refuses a push of each work branch while rows of its project wait. So the rows
  ride in the current pull request, or in the next one (#1491). Verified by
  `suites/test_claims_log.nim`, but for the read of the file in `koch.nim`.
- Cost: a push after a turn that wrote rows runs `koch claims` first. The pass of `koch check` holds
  for that commit, so it needs no second one. A tool branch names no role, so a row that a
  contributor writes there takes `curator`. A row that another delegate writes while `koch claims`
  writes the file is lost.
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
- So two branches never write one file, and their rows merge on GitHub, whatever the log holds
  (#1676). GitHub reads no merge driver, and refused #1557 on 2026-12-22 where git with `union`
  merged both clean. Of the 317 merges that `3168be5e` holds from 2026-12-12 on, 16 conflict in a
  log with no driver, by `git merge-tree`.
- Verified by `suites/test_claims_log.nim`, for three branches of each kind of role, over logs of 0
  to 200 rows and over no log. It merges in all six orders by `git merge-tree`, with
  `--attr-source` of an empty tree, so that git reads no driver either.
- A branch commits its own file alone. So `gatherRows` first moves each row that `HEAD` lacks from
  the other files of the log into it. A switch of branch carries such a file along, where a `test`
  commit or a merge held its commit back. A row of the earlier form in `claims.txtpb` moves so too.
- `isLog` names each file of a log, and `folderLog` its project, for the checks of overseer too.
  `koch check` holds the cap of 5,000 rows over all files of a project.
- Cost: a file for each branch that writes rows until a roll, expected at 8 a day by that span.
- Cost: `curator/<name>` and `curator/overseer/<name>` write one file. A roll conflicts with a
  branch that writes on after its pull request merged, as the roll removed its file. It also
  conflicts with an open branch whose rows of the earlier form stand in `claims.txtpb`.
- `.gitattributes` still gives `claims.txtpb` the driver `union`, for two branches that both hold
  rows of the earlier form there. Git reads it from the working tree, and from no merged commit.
- Rejected: a place in one log by the hash of the name of the branch. Two branches share one of 128
  places in 1 of 128 pairs, and a log of 9 rows has 10 places.
- No reader of figures needs the order of the log, since the map of forms sorts by day itself. That
  order decides only which mark of a claim counts, where the log marks it a hit and a miss. The tree
  holds three such claims on 2026-12-24.
- Rejected: a file for each reflection, which adds a file to the tree at each turn that reflects.
  Rejected: rows sorted by key. The first sort rewrites a log, so each open branch conflicts then.
- Verified by `suites/test_claims_log.nim`, in scratch roots.
- Cost: the log of overseer holds the rows of the root curator too, each with its project.

**`stop` commits each new row of the file of the branch, as D1 a of #1059 rules.** After
`logStop`, `commitClaims` commits that file alone, by its path, where it holds rows that `HEAD`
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
- Cost: a commit appears that the delegate did not type, and its subject names it.
- That commit needs no second `koch check` before a push. `pre-push` holds the form, the cap and the
  reader of the log instead (`curator/overseer/PROVENANCE.md`, Git hooks). So a check still judges
  each row that a push sends, which was the reason against a hash that skips the log (#1059).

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
- `tools/build.nim` declares `protobuf-compiler` through its subcommand `system`, so the runner
  installs `protoc` for the suite. Cost: each other machine that runs the suite needs it too.
- Rejected: bytes, then `protoc --decode`, as Data asks. By hand on 2026-11-21, `protoc` 3.21.12
  prints a row over 14 lines, and `union` joins two such rows into one block that it refuses.
  Rejected: the count of the transcript in a row (section Usage of subagents).
- Cost: a cell that `stop` refuses gives no row until a reflection quotes its claim whole. Calls of
  one kind whose blocks hold the same rows give the latest alone, so a replay at another level needs
  its own reflection. Rows outside the tree are lost if the machine ends before `koch claims`.
  GitHub applies no `union`, so a branch whose rows meet those of `main` at one place merges `main`
  itself.

**`claimLine` reads each row back by hand, as D1 a of #964 rules (comment 7189788889).** A row that
names no marker reads as marked by the delegate, and `priorLine` reads a prior the same way.
Verified by `suites/test_claims_log.nim`: `protoc` and the reader read the same value of each field.

## Write of the log

**Each file of a log is written whole, or stays as it was (#2138).** `writeWhole` (`writes.nim`)
gives the text to a second file beside the log. That file takes the name of the log only once
`fwrite`, `fflush` and `fclose` each answered that the system took it. `writeFile` drops the last of
these answers (STYLE.md §7). So a full disk cut up to 4,095 bytes off the end, and no error said so.

- By hand on 2026-12-31, at `5f677697c`: ten rows went to a log of eight, on a disk of 64 KB with
  two free blocks. `appendClaims` counted ten. The log kept 14 of 18, with the last one cut, so the
  reader refused it. With `writeWhole`, the same run raises an `IOError` and the log keeps its
  eight.
- Each process gives its second file a name of its own (`pathSecond`), so no two processes write
  one. The last to rename wins, and the rows that it did not read before are gone. By hand on
  2026-12-31, two processes wrote one file 5,000 times each. No read of 244,416 met a part of a
  text, against 7,464 of 173,376 where both took one name. Cost: a process killed in the middle
  leaves its second file.
- Four places write so. New rows take `writeLines`, and a roll takes `rollLog`. The rest of a file
  whose rows move takes `gatherRows`, and the rest of the waiting file takes `removeRows`.
- A log that the system refuses still refuses no turn, and neither does an error that standard error
  refuses too (`warn`). `koch roll` exits 1 and names the file. So does `koch claims` where rows
  wait outside the tree. Else its line says that none waits, and only `warn` names the file.
- Rejected: a write over the file in place, once the system gave room for it, as #2134 does for a
  source. It keeps the links and the rights of a source. A log has neither to keep, since
  `git ls-files -s` gives mode 100644 for each file of a log on `main`. A process that stops in the
  middle leaves a part of both texts there.
- Rejected: `saves.nim` of glazier, which keeps both in over 700 lines, for the file of a person.
- Cost: the disk needs room for both files at once. Nothing asks it to keep the text (`fsync`), so
  power that fails can still lose the last write.
- Cost: the rows of a turn whose log is refused reach no log, since a later stop reads its own turn
  alone. The error names the log, and the transcript still holds the reflection.
- Verified by `suites/test_writes.nim`, whose linker wraps `fflush` and `fclose` to refuse each one
  alone, as the library of Wine 9.0 needs. `suites/test_claims_log.nim` and
  `suites/test_claims_prior.nim` hold the four places, under a limit on the size of a file
  (`fixtures_limits.nim`). A folder at the name of the second file refuses the last step of a roll.

## Roll of the log

**`nim r koch roll` rolls each row that can change no more into the prior at the head of the log.**
The role that writes a log rolls it, as D2 a of #1049 rules (comment 7200192998). The prior names
the first and last day of its rows, and the FNV-1a hash of each key. It holds a tally for each
model, effort, project, kind, marker and band. Each sum of a tally is exact, so each figure but
those by `delegate` stays to the last bit. A rolled claim weighs as a new one, as D4 a rules.

- No decay weighs a rolled claim, as #1051D1 a rules. The table of levels reads a window instead
  (Past figures at start).
- The roll joins the file of each branch into `claims.txtpb`, and removes it, whether its rows roll
  or stay (#1676). A roll that makes `claims.txtpb` leaves the file of its own branch with its head
  alone. Else git reads the folder that goes as renamed, and a new file of another branch conflicts.
- A log holds at most 5,000 rows, as D3 a rules, and `koch check` names a log past that cap. That is
  about 3 MB, at the 606 bytes of a mean row of the audit log on 2026-11-27.
- A claim that waits stays with its rows until a row before the cutoff marks it. So does a row from
  the cutoff on, of no key, of no real day, or of a prefix for an open study.
- Each row of a call stays where one row of that call stays, by delegate and id of call. The table
  of spread joins the time and the findings of a call from all its rows. In a trial over the logs
  of `e8615d5e1`, a roll that split calls left five calls of `reviewer` with no time. Cost: a claim
  that waits holds each row of its call.
- Rejected: a tally that keeps the mark of the lowest claim of a call (#1191D4). Only a count of
  those claims reads it, and that count finds them again from the rows. Cost: a count of rolled
  claims reads the commit before their roll. No log had rolled at `e8615d5e1`, so none held a mark.
- The cutoff is the first day of the month that holds the day 30 days before the latest day of the
  log. So each row of the last 30 to 60 days stays. The prior names no field of a branch, and its
  keys, tallies and partials are canonical. So two rolls of one set of rows write one line.
- Each key counts once, in the prior that names it, else in its first row. So a row that `union`
  brings back, or that a replay writes again, counts none, and the next roll drops it.
- Cost: a claim that its delegate marks again in another state counts twice, once for each mark. At
  `4cdd7d6`, 3 of 3,212 claims do. Rejected: the latest row in the order of the log. `union` can
  bring rows in any order, so two rolls of one set of rows would then write two lines. An order that
  holds needs a time in each row, which costs more than 0.1% of the claims gives.
- Two priors read as the one whose keys hold those of the other. Where none does, `koch check` names
  the log, so a merge of `main` fails its branch. Since branches need not be up to date, two green
  pull requests can still put such a log on `main`. Then revert one roll, merge, and roll.
- A rolled row stays in each commit before its roll. `git log -S` of its entry names that roll: of
  its TypeID, or of the bare UUID that an earlier row holds in `address`.
  The subcommand refuses a log that differs from `HEAD`. Verified by hand with git 2.43.0 on
  2026-11-27.
- An exact sum is one integer in units of `2^-1074`, and rounds once, as `math.fsum` rounds. Past
  the largest float it gives an infinity, and NaN or an infinity of each sign gives NaN. The header
  of `sums_exact.nim` gives its cost in time.
- Cost: figures by `delegate` read the prior as one delegate, `prior`. Two keys whose hashes agree
  count as one, at an expected chance near n² / 2^65. A copy counts toward the cap until the next
  roll. A probe in scratch measured 26 bytes for the key that each rolled row leaves, 2026-11-27. So
  the prior and its read at each start grow with no bound.
- Rejected: a cutoff 30 days back, and a prior that names `HEAD`, which differ on each branch.
- Verified by `suites/test_claims_prior.nim`, `suites/test_sums_exact.nim` against `test_fsum` of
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
  bare cells, or the label `Count:` in an older row. It scores on the logarithm of the count plus
  one. It runs from a closed bound at 0 to an open bound at 100,000. D1 a names 0 alone as closed,
  so 100,000 stays open, as each other bound is. An outcome beyond a closed bound takes no score.
- Verified by `suites/test_claims_scores.nim`, against two copies by hand in Python, made and run
  apart, for each unit at 80% and 90%. By hand on 2026-11-26, a suite fails on 32 of 35 faults put
  on purpose into the steps, the reader and the subcommand. The other three pass. The first and last
  points of `hydrateQuantiles` lie on places, so its branch for them never runs. No case gives a sum
  of exactly 1 in the search, or a place of exactly 1.
- Rejected: the log score on the logarithm with no range, whose level no other site shares.
- Cost: a number of another unit takes no score until code fixes its range.

## Past figures at start

**`koch figures` prints the figures of the logs of the tree, and `start` a table of the base rate of
each kind.** The subcommand keeps the marks of delegate and resolver apart, grouped by the fields
that it names, and `start` reads those of the delegate alone. Its Markdown table gives each kind a
row, with each band's share held, and `↑` or `↓` where the credible band leaves its mean (#1119).
Rejected: a map that corrects each level stated, as it hides the bias. Cost: a delegate can raise
each claim to its row, which only the baseline score charges. Verified by
`suites/test_claims_scores.nim`, and by `curator/overseer/tests/suites/test_hooks.nim` for the lines
of `start`.

- One read of the logs serves the tables of `start` (`tablesTree`), and one serves all that
  `figures` prints (#2030). A read takes most of the time of a table. With one read for each table,
  the slowest of 81 starts took 318 ms and the middle one 277 ms. With one read for all, they took
  129 and 113 ms. That was a build of koch on four cores, 2026-12-28.
- Each level counts each judgement of its row, the lowest of its call too. A delegate starts each
  judgement from its cell there, the one that it doubts too, as #1962D2 a rules. The legend of the
  table says so.
- The lowest claim of a call holds less often than the others of its form. The two held 84% and 93%
  for `some`, 59% and 76% for `none`, and 65% and 76% for `other` (comment 8131106723 of #1191). So
  the guide still asks for a claim that the delegate doubts, and its rate is only a start.

**A kind takes a row for each form in that table, once each of its forms has 150 judgements
(#1962).** #1962D2 a rules it. Only `reviewer` has them at `596b045e1`. Each other kind keeps its
one row.

- Reason: one row mixes forms that hold at very different rates. From 2026-12-08, claims on a
  `reviewer` at 71% to 80% held 118 of 177 for `none`, and 195 of 210 for `some`. One cell
  started both, at 84% as of `596b045e1`.
- Evidence: a rate is a forecast, and `starts.py` of comment 8133978770 scores each start on 1,924
  claims, each from earlier days alone. This table loses 0.415 nats a claim, and the start before
  it 0.456. The difference is −0.041, with a 90% band of −0.052 to −0.030.
- Evidence against it: about 25 starts were compared, so the best one looks better than it is. The
  figure that a delegate writes after it adjusts the start is not tested yet (Open questions).
- Evidence against it: the whole gain comes from `reviewer`. On the 391 claims on other kinds, this
  table loses 0.435 and the start before it 0.433, with a 90% band of −0.016 to +0.019. So the
  second table goes there for one rule in place of two, and no kind but `reviewer` shows a share
  by form.
- Rejected: one row for each form over all kinds (#1962D1). It loses 0.422, and `reviewer` gives 80%
  of its claims. On the 118 claims of `driver` it loses 0.086 more than the start before it, with a
  90% band of 0.012 to 0.155.
- Rejected: a second table of each kind and form, as the start of a claim that a delegate doubts
  (#1191D3). On the 498 lowest claims, this table loses 0.532, and that one 0.576.
- Rejected: a column for the lowest claim of each call. Its one rate mixed the forms, and forms err
  in opposite ways.
- Choice: 150 is the window of one row, so each form could fill that row alone. Expected: `builder`
  splits next, with 76, 92 and 122 judgements at `596b045e1`. The same script loses 0.413 with a
  limit of 100, 0.425 with 200, and 0.444 with 250. Only `reviewer` tests the limit, so the gain of
  a lower one is no evidence for another kind.
- Choice: a row of a form reads its last 300 judgements. Three rows share the five levels, so 150
  leave their cells thin. The same script loses 0.419 with 150, and 0.414 with 600.
- Cost: the row `other` of `reviewer` still reads 102 claims from before 2026-11-30, of which 89
  held on the side of their level. Without them its cell at 51% to 60% takes no `↑`. The window
  drops them once 108 more such claims are marked. Rejected: 150 for that form alone. On its 154
  later claims, that lost 0.655 against 0.664, too little for a rule of its own.
- Choice: a claim whose cell holds fewer than 20 judgements starts from the figure of its delegate
  (#1962D3), and the legend says so. A start at the share of each cell as printed loses 0.427 over
  the 1,924 claims, and 0.488 over the 391 on other kinds. The limit of 20 gives 0.416 and 0.434.
  - `cells.py` of the comment with #1962D3 scores each limit. A limit of 15 gives 0.416 and 0.436,
    one of 10 gives 0.419 and 0.451, and one of 30 gives 0.424 and 0.442.
  - `starts.py` adds one hit and one miss to each cell, so its 0.415 needs no such limit.
- A number takes no form, so the numbers of a kind of three rows take a row of their own. It reads
  the numbers that the one row of the kind would read, since its 150th last judgement.
- A row of a form counts the first mark of a claim, and the one row of a kind counts each mark. At
  `596b045e1`, three claims hold two marks, all on `builder`.
- Cost: a cell can stay thin, as `none` at 51% to 60% with 26 judgements. A tally of a prior keeps
  no form, so a roll that leaves a form under 150 rows gives the kind one row again.
- Cost: the tables of rates and of forms together take 5 to 12 ms longer at each start. The slowest
  of their 27 reads took 237 ms, and 252 ms before. Three alternated pairs of nine reads gave this
  over the logs of `596b045e1`. It was a release build of Nim 2.4.4, on four cores, on 2026-12-28.
- Verified by `suites/test_claims_scores.nim`, against cells and scores that the test keeps by hand.
  Each of 14 faults put into the code on purpose fails it. They change the limit, the window, the
  form, the kind, the state, the name, the row of numbers, or what `start` passes.

**A kind of one row in the table of levels of `start` reads its last 150 judgements (#1533).**
#1051D1 a rules a window in place of a decay of the prior. `talliesRecent` walks back from the
latest row of each kind, by day, delegate, call, and position as an integer. It stops at the 150th
judgement that the delegate marked, and keeps each row after it. The window is `JUDGEMENTS_WINDOW`,
the window of the map of forms, so one constant names one span of recent claims.

- Reason: on #1191, the gap of held over stated was +0.66 log odds up to 2026-11-29, and +0.19
  after it. So the claims before that day pull the arrows toward a bias that delegates no longer
  show. At `59b1974a4`, a window of 150 starts on 2026-12-06 for `builder` and on 2026-12-13 for
  `reviewer`. A window of 300 still reaches the builder claims of 2026-11-21. Each other kind holds
  fewer than 150, so it reads each claim.
- A number or a mark of the resolver after the cut stays, and one before it goes. A kind of no more
  than 150 judgements in its rows keeps each row, a number before its first included.
- The prior of a kind counts only where its judgements and those of the rows hold no more than 150.
  A prior keeps no day, so the window cannot cut it, and such a row never reads past the window.
- So a kind of no more than 150 judgements in all reads the same after a roll. Cost: a kind of more
  can change at a roll, since the rows that a roll keeps or drops move its cut. A kind whose rows
  hold fewer than 150 and whose prior passes the window reads its rows alone.
- Cost: each level holds fewer claims, so its band is wider and its arrow rarer. The subcommand
  `figures` still reads each claim and each prior.
- Verified by `suites/test_claims_scores.nim`, against tallies that the test keeps by hand. Rows
  before the 150th judgement count in no cell, in each order. A kind of exactly 150 keeps a number
  before its first judgement. A prior counts where it fits the window, and not where it passes it.
  Four faults put into `talliesRecent` on purpose each fail the suite. They count each row, or the
  resolver, drop each number, or drop the rows before the first judgement.
- The random law of the roll in `suites/test_claims_prior.nim` reads the window too. Its logs of
  150 rows over four kinds never pass the window, so it holds kinds of no more than 150 alone.

**`start` and `koch figures` print the spread of each kind after its base rates (#1179).** It gives
the 5th, 50th and 95th percentiles of the tokens, cost, time and findings of past calls of the kind
(`D1 a` of #1720). It reads the last 20 calls of the kind, by date (`D4 a` of #1515). Each call
counts once, and its row of last position gives each figure (`D6 a` of #1413). A last time or count
with no result gives none. A cell under 3 calls takes `-`.

- Reason for the findings: at `236c150ec`, 165 reviews gave a median of 9, against a median estimate
  of 5. The 90% ranges held 75% of them, and each miss fell above its range.
- Choice: the findings of a call come from an estimate that counts. Its text closes with a number
  and the word `findings` (`isFindings`). Cost: other wording gives none, as a bullet that names no
  unit, or `Findings reported: 3 to 12`.
- Rejected: each count whose text holds the word. One call of a surveyor counted 248 text templates
  of findings, and the table took them as its findings.
- Rejected: a shift of each stated range in the log (`b` of #1720D1). By `repairs.py` on #1720, it
  held 90% of 149 counts, the last 20 calls alone 80%, and the stated ranges 76%. But the delegate
  still plans with the low figure. It comes back where 50 more reviews hold less than 85%.
- Choice: a later block of a call gives each figure, as it likely covers more (expected, from one
  call of 403 at `6c97f2e80`). Cost: a later block that numbers its claims from 1 again gives none.
- The percentile runs straight between the two nearest ranks (Hyndman and Fan 1996, definition 7).
- The spread reads the rows alone, since a tally of a prior keeps no figure of a call.
- Cost: `start` and the subcommand read the logs three times, once for each table. Over the logs of
  `aacb392b1`, the slowest of 81 such reads of all three took 331 ms, and the median 289 ms. It ran
  in the build of koch, `release` at `-O1`, on a four-core Xeon at 2.10 GHz on 2026-12-28.
- Rejected: the 50th of each estimate, which states what was predicted, and not what was used.
- Verified by `suites/test_claims_scores.nim`.

## Forms of judgements

**Each judgement names its form, and the log scores each form apart (#1515).** `some` claims that
at least one X exists, `none` that no X exists or that each X holds, and `other` is each other
claim. The first two forms err in opposite ways. At `93b3ce496`, the last 150 judgements of `some`
held 89% at a stated 70%, and those of `none` held 69% at 80%.

- The cell under `Form` of a table of a block gives the form (`D2 a`), and the hook refuses any
  other cell. Field 23 of a row stores it. An older row takes its form by a guess from its words
  (`guessForm`). No rewrite gives it one, as `union` keeps both forms of a rewritten row.
- The type of `guessForm` says that its form is a guess, and how often such a guess agrees with the
  delegate. Its figures come from 1,336 claims at `aacb392b1` whose delegates wrote the form
  themselves. A guess of `some` agreed on 741 of 754, one of `none` on 440 of 449, and one of
  `other` on 98 of 133.
  - The rule comes from the measurer of #1515. That one agreed on 1,130 of the 1,336, and its
    guess of `other` on 45 of 176. It stopped at a phrase between the subject and the subcommand, at
    `asks for`, at `names X as a fault` and at a claim about one finding.
  - Cost: the new rule was written with sight of part of those claims, so its shares read too high.
    Forty-four older claims that the old rule read as `other` were marked by hand first. The new
    rule agrees with 39 of these marks, and the old one with 23.
  - Cost: only an older claim takes the guess, and older claims word themselves otherwise. Of 269
    older guesses of `other`, 56 say `0 findings` or `no findings`, and of the 133 newer ones, 1
    does. So the share of `other` is the least sure of the three.
  - Cost: the map and each score weigh a guess as much as a form that a delegate wrote.
  - Rejected: no guess. Then 1,592 of 2,928 claims would name no form. Each measure of the page of
    #2012 that compares claims of one form would lose them.
- A new row of a table takes its form from its column. A judgement whose row names no form maps by
  the guess, and its field 23 stays unspecified.
- `stop` fits `σ(a_form + b · logit p)` over the last 150 judgements of each form that held or
  missed (`D3 a`, `D4 a`). One slope serves each form, and an L2 pull of weight 1 holds the fit
  near `a = 0, b = 1`. A form of fewer than 30 judgements takes no map. Field 24 stores the figure
  of the map, and the delegate writes its own figure, so the map always fits on stated figures.
- The window orders the judgements by day, delegate, call, and position as an integer, so claim 10
  follows claim 9. A judgement at 0% or 100% enters neither the fit nor a row of a form, since it
  takes no baseline score. Its log odds would make a gap infinite. Verified by
  `suites/test_claims_log.nim` and `suites/test_claims_scores.nim`.
- At `93b3ce496`, the fit gives a slope of 1.07, and intercepts of +1.18 for `some`, −0.70 for
  `none` and −0.04 for `other`. So a `none` at 90% maps to 84%, and a `some` at 70% to 89%.
- Evidence: the measurer of #1515 backtested 12 methods on 1,560 judgements at `427589778`, whose
  forms its own rule guessed. A map of each form beat one map by 0.044 bits a claim, band [+0.024,
  +0.063], in each of three tests. The rate of each form alone trailed it by 0.027, with a band
  that holds 0. A correction of each delegate gained nothing. The research found that forecasting
  programs on Metaculus fit such a map after the forecast. Such a map beats a history given in
  context (arXiv 2509.24988).
- Rejected: a decay of 4 days. It added +0.000 once training began at 11-30, so its gain was that
  of a window. Rejected: a product of the chances of the places of a `none` claim, which no source
  tests. The guide asks for a search for faults in its place (`D5 a`, arXiv 2602.06948).
- `start` and `koch figures` print the gap of each form over all kinds. The gap is
  `logit((h + 1) / (n + 2)) − logit(mean figure)`, with the 5th and 95th percentiles of
  `Beta(h + 1, n − h + 1)` in log odds. It stands for the stated figure and for the figure of the
  map, over rows that hold one.
- After a reflection that logs rows, `stop` writes the table of gaps to a notice beside the log of
  findings (`noticeStop`). The next `prompt` gives it once (`D6 a`). It reads each delegate, as the
  gap of one delegate rests on few claims. A notice that cannot be written gives none, so it never
  blocks `stop`. `turnFirst` gives the turns of both notice and rows. Cost: a turn that a task
  wakes runs no `prompt`, so the notice waits.
- Cost: `stop` reads each log of the tree twice after such a reflection, once to fit and once for
  the gaps. The read with its table of gaps took 98 ms at the slowest of 81 runs, and 94 ms at the
  median. They ran over the logs of `aacb392b1`, in the build of koch.
- Verified by `suites/test_claims_map.nim`, `suites/test_claims_scores.nim`,
  `suites/test_claims_log.nim`, `curator/overseer/tests/suites/test_findings_log.nim` and
  `curator/overseer/tests/suites/test_hooks.nim`. The map suite fits 3,000 draws of each form of a
  known map, at seed 1515, and finds it within 0.15.
- By hand on 2026-12-18, a suite failed on each of five faults put on purpose into the code, one
  at a time. Two dropped a window, of the map and of the gaps. The others dropped the refused turn
  of a reply, the guard of the notice and the map of a row with no form. No suite runs `main` of
  koch, so its calls of `noticeStop` and `takeNotice` rest on reading.

**`tests/probes.nim` does once what a delegate waits on knower for, so `koch check-costs` holds its
cost** (`curator/overseer/PROVENANCE.md`, Costs of probes).

- It judges one block of prediction, and reads the claims of that block.
- Over a log of 90 rows, it reads the rows and rates each kind. It also writes both tables of the
  forms, and fits the map of each form.
- Cost: 90 rows are the fewest that fit a map for each form, and a real log holds thousands. So a
  step whose cost grows with the square of the rows shows less here than at a start. A log of 450
  rows took 1 min 54 s to count, and this one 31 s, on 4 busy cores, 2026-12-27.

## Measures of forecasts

**`claims_measures.nim` measures how well delegates forecast, for the page of knower (#2012).** Each
measure answers one question that the research on superforecasters asks. The header of the module
lists them. They read the logs alone, so the page needs no other source.

- `gapHeld` is the share held less the mean figure. Superforecasters are off by 1 point, and other
  forecasters by 4 (Mellers and others, 2015, Table 1).
- `orderPairs` takes one claim that held and one that missed, of one kind and form. It gives how
  often the first one carries the higher figure. Atanasov and Himmelstein (2023) find that this
  trait marks the best forecasters most, and other papers name less noise.
- `gainPast` sets the figure against the share that claims of its kind and form held before, in
  other projects. A gain of 0 says that both score alike, and not that the figure says nothing. By
  hand on 2026-12-28, a logistic fit over ten folds of whole calls scored 34.4 points with that
  share alone. With the figure beside it, it scored 38.9.
- Choice: the share held before is drawn to the share of every kind, by 20 claims. On 2026-12-28,
  weights from 5 to 80 moved the gain of all delegates by 0.27 points at most. Its band held 0 at
  each weight, so no weight changes the answer.
- `coverage` gives the share of ranges at 90% that hold their result. Its goal is 90% and not 100%,
  so ranges that are too wide miss it too. It counts each range with a result, of any unit.
- A measure is thin (`is_thin`) under 30 claims or 10 calls, and the order under 10 hits or 10
  misses. Claims that all agree give a band of no width, however few they are. By luck, 12% of true
  forecasters hold 20 ranges of 20. With under 10 calls, one of them carries over a tenth of the
  measure.
- `dotsHeld` draws the curve of shares held. A dot joins neighbouring figures until it holds 20
  claims. Its band is the exact chance of its own claims, were each figure true.
  - A share moves by whole claims, so the band holds over 90% of the chance. `beyond` holds the
    rest. On the logs at `62d5f2951`, 19 of the 57 dots of roles stand outside their band. The sum
    of `beyond` gives 3.6, were each figure true.
  - The band takes the claims of one call as independent. Over whole calls, the band of the gap of
    all delegates is 6% wider than over single claims. For one delegate, it is 21% narrower to 16%
    wider.
  - Rejected: the curve that never falls, of Dimitriadis, Gneiting and Jordan (2021). It takes no
    steps, whose choice moves each dot. But its band judges the line and no dot, so a dot of two
    claims outside that band reads as proven.
  - Rejected: dots of one claim or more. A delegate of 38 claims then has eight dots, and luck
    explains each one.
- Choice: ranges at 90% alone. Rows before 2026-11-26 state 80%, and at `237ad22e1` 167 such ranges
  stand beside 2,340 at 90%. One share over both would answer no question.
- Choice: a pick of the Architect stays out, since it gives a chance to each option.
- Rejected: a rank of roles by score. The score of one half of the claims of a role hardly
  tells that of the other half. Their correlation is 0.22, over ten delegates and 150 splits.
- Rejected: the score that figures lose once rounded to fewer levels, as Friedman and others
  measure it (draft of 2017). #2012D1 joins two designs that do not show it. At `237ad22e1`, five
  levels between 50% and 100% lost nothing, and three lost 0.7 points.
- Rejected: a comparison of `orderPairs` with the figure of superforecasters. Their figures run from
  0% to 100%, and those here start at 50%.

**The band of each measure resamples whole calls.** The claims of one call share its report, so they
hold or miss together.

- On 2026-12-28, a simulation drew 400 logs of known truth at each size, three claims to a call. It
  ran with ties inside a call and without them. At 30 claims, a 90% band held the truth in 82% to
  84% of the logs. At 100 and at 300, it did so in 85% to 93%. So a band under 100 claims is a
  little too narrow.
- Cost: on 2026-12-28, all measures of all roles and weeks took 0.5 s in a release build.

**The delegate marks its own claims, so its share held can read too high.** `marksChecked` counts
the only check that the log holds (section Blocks of subagents). Of 201 judgements that a delegate
marked as hits, the resolver refused 7, on two days of November. No later claim has a second mark.

- Verified by `suites/test_claims_measures.nim`, against second methods written apart. By hand on
  2026-12-28, the suite fails on each of 61 faults put on purpose into the module.
- By hand at `237ad22e1`, a script in Python gives the same gap, order, gain and coverage. It read
  each delegate of 30 claims or more, and no band.

## Page of forecasts

**`tools/page.nim` builds one page from the logs of the tree, and the page runs no script (#2012).**
`claims_page.nim` gathers each figure, `app/drawing.nim` draws each part as text of HTML, and
`pages/forecasts.html` holds the frame and the style. `app/shown.nim` holds each word.

- #2012D1 joins the cards of delegates with one table. So the page opens with the curve of all
  delegates and four figures. Then come one table, a small curve for each role, and the weeks.
- A row joins every delegate of one role, as each delegate is one run of a model. The logs at
  `62d5f2951` hold 29 delegates of 20 roles.
- Choice: the table and the curves stand apart. Twelve rows then take about 530 px, so one look down
  a column compares them. Cost: each name stands twice.
  - Rejected: a curve inside each row, where the same look takes about 1,550 px.
  - Rejected: wide cards with a curve and four marks, which have no columns.
- Choice: below 700 px, each row stands as a card. At 620 px, names of projects break and marks hide
  their bands. A pane beside a chat is about 720 px wide, so it keeps the rows.
- **Cost: a roll takes claims from the page.** The prior keeps no day, call or figure of a claim, so
  no band and no curve can read it (Roll of the log). Each log rolls on its own, so weeks up to the
  last day rolled can hold the claims of some roles alone. The page says so, and how many claims the
  rolls took.
  - In a trial on the logs at `62d5f2951`, every row before 2026-12-01 was rolled, and 2,364 of
    2,965 claims stayed. The gap read +6.5 in place of +7.3. The score over the past share read
    −1.1 in place of −0.2.
  - The warning that delegates mark their own claims stands on every page. That roll took each mark
    that a second reader checked, and the warning weighs more then.
- A mark says its verdict by its shape, its hue and hidden words. A full round is good, a diamond
  falls short, and a ring gives no clear answer yet. The two hues have a contrast of 1.08, so shape
  alone tells them apart for who sees no hue.
- Choice: a trait that should stand at its goal is good where its whole band is within 5 points of
  it. Other forecasters are off by 4 points, and superforecasters by 1. So a good measure is off by
  1 point more than other forecasters at most. No paper gives such a bound for ranges or for one
  mark of a curve, so both take the same one.
  - Rejected: a band of at most 10 points that holds the goal. It called one row of 86% good and
    another one short, and the good one had the lower band.
- A thin measure gives no clear answer (section Measures of forecasts).
- **The page holds its shape as the logs grow.** The plots of weeks mark the last 12 weeks, one
  quarter of a year, and the text says so. Each other figure still counts what the logs hold of
  earlier ones.
  - The narrowest plot is 218 px wide, on a window of 901 px. With a day under every other week, the
    days there met at 11 weeks, so four days stand at most.
  - The first week marked moves with each new week, so its value can meet any line. Its ground hides
    the line under it, and marks lie over it.
  - A young week can have a band from 0 to 100. The step of the axis widens then, to two or five
    times its size, so that its values stay apart.
  - A mark stops growing at 2,200 claims on a small curve, and at 3,300 on the large one. The
    largest mark at `5f677697c` held about 520 claims. Cost: two marks past that size look alike. At
    about 21 times the claims of that commit, every large mark does, and `drive` then fails.
  - Cost: weeks stand evenly, so a week of under 30 claims leaves no gap where it has no mark.
  - Rejected: months in place of older weeks, which join claims before and after a change of a rule.
- Marks stand at percents of their box, so text and marks keep their size at each width. Rejected: a
  picture in SVG that scales whole, whose text on a phone falls below a size that an eye reads.
- Cost: a pointer over a mark shows its values, and touch shows none. The table gives each value of
  a role as text. The weeks give the first and the last one, and their label gives each one to a
  listener, with its verdict. The label leaves out each band, since twelve of them are long to hear.
- Cost: a row that no commit holds yet is read too, and the page then names the commit before it.
- The page is the home page of the project (#2008), so its path stands above the heading, and links
  each page above it. The build takes the path from `homes.nim` of `curator/overseer`, so the tables
  of pages stay the one source of its links.
  - The title stays in `app/shown.nim`, where `test_homes.nim` of `curator/overseer` holds it.
    `drive` holds that the path reads as that title.
  - The path ends with the name of the project, which `homes.nim` leaves out. The heading here is a
    finding, so it does not give that name.
  - Cost: a change of the `README.md` of the domain or of the root plans no `drive` here. So a link
    that such a change drops fails at the next change of this project.

**`drive` reads the page that Chromium drew, and never a routine of the page.** It compares the
place of each mark and line with the values that the page says, on the axis that the page draws. It
holds the look of each mark against the key. `suites/test_drawing.nim` holds which value and which
words stand together.

- `suites/test_shown.nim` holds each word that gives a direction, a value or a side, letter for
  letter. Every other suite reads its words from the table, so a wrong word there agrees with
  itself. Cost: a change of such a word changes the suite too.
- New rows of a log change what the page draws. So no check of `drive` needs a verdict or a part
  that the rows of one day give. `drive` also passes on the two trials of a roll, of one log and of
  every log.
- **`drive` also reads a page of figures at their ends**, which no log of today holds
  (`tests/browser/figures_extreme.nim`). It has the widest value of each column, 60 weeks, a long
  name and marks of many claims. So a fault that new claims would bring fails before they come. A
  role with 100% of its results in range turned `drive` red on 2026-12-28, with no change of code.
- `drive` runs Chromium with `--font-render-hinting=none`. That of the store otherwise rounds each
  glyph to whole pixels, so `100%` took 32 px there and 33.6 px in Chrome 158. `drive` fails where
  the flag is gone. #2139 asks the other projects for it.
- Verified by `browser/suite_page.nim` at five widths, `suites/test_drawing.nim` and
  `suites/test_shown.nim`. By hand on 2026-12-28, they failed on each of 103 faults put on purpose
  into the page. The two reviews of #2023 gave 37 of those that passed the suites of their time. By
  hand on 2026-12-31, they failed on each of 32 faults in how the page grows with its logs. Four of
  the first 23 had passed at first, and so had five of the 18 that the review of #2133 planted.
- Not covered: the theme that a system names where the viewer names none.

**The store of the repository holds each font face, with its address and its digest**
(`curator/overseer/src/assets.nim`). The built page carries each one whole, so it takes 2.8 MB.

- **Noto Sans** 2.013, in the weights 400 and 600, from `notofonts/notofonts.github.io`.
- **Noto Serif** 2.013, in the weight 600, from the same source.
- **Commit Mono** 5.3.0 of Fontsource, in the weight 400.
- Each one is under the SIL Open Font License 1.1, as `curator/teacher/PROVENANCE.md`, Font faces,
  verified by hand on 2026-12-24.
- Choice: `blocks.nim` writes the markers of claims as codepoints. The check of coverage reads each
  character of a project that ships font faces, and no page draws these four.

## Blocks of subagents

**`stop` holds steps for each subagent of a kind at the end of each model turn.** `GUIDE.md`,
Prediction, critic and reflection, gives the steps of #962, #969 and #1028. `checkBlocks` holds a
prediction and its tables before each call, a reflection after each report that asks for one, and
a quote in each row. It reads each turn, as a prediction writes nothing. Reading holds the rest.

- It reads calls, blocks and reports by model turn from `transcripts.nim` of overseer, which
  `curator/overseer/PROVENANCE.md`, Transcripts, gives. `hooks.nim` of overseer calls it at each
  stop.

**A kind is the `name:` of the front matter of each `*.md` template under `.claude/agents/`.**
`readKinds` reads them at each stop, so a new template is a kind at once, and no list goes stale. A
missing folder gives no kinds, and an indented `name:`, of an inner map, names none. A type that no
template names, as `web-fetch`, is tool use, with no step. The read is in `blocks.nim`, as no suite
runs koch's `main`. Verified by `suites/test_blocks.nim`, over a scratch root and its templates.

**A block names a kind in its line `**Subagent:**`** (comment 7017187857): the first word after it,
on the first line that opens with it (`kindNamed`). The label reads in any case, with its colon
inside or outside the bold (comment 7027197745). The word drops case, backticks, bold or italic
marks, and one final comma (comment 7022770415), full stop or colon (7027197745), so
`**subagent:** Builder. of the fix` names `builder`. A block with no such line or word names none.

- Choice: the line may open after an indent, so an indented block serves too. Rejected: the first
  column alone, which refuses such a block. The label keeps its other marks, and the word each other
  mark, as the rulings name these alone. So `__Subagent:__`, `builder;`, `~~builder~~` and
  `builder,,` name no kind, nor a word with a backtick inside it, as a mark drops only at the ends.
- Verified by `suites/test_blocks.nim`: a law of each kind in four cases, in each mark, with each
  final mark or none, after five labels. It holds an indent, no space after the label, and a later
  label line. As no kind, it holds another word first, a plural, other marks and another label.

**A call of a kind takes a block that names its kind, of an earlier model turn, where no subagent
starts between them.** It looks back from the turn before the call, past each turn that starts no
subagent, at any count (comment 7014974932). A turn that starts a subagent ends that look, and its
blocks are no evidence (`D2 a` of comment 6982373798). The call takes the free block of its kind of
the nearest turn, and inside that turn the earliest (comments 7017187857 and 7027197745).

- Each call ends those turns, `web-fetch` too, which stands in for a tool (comment 6974524232).
- Each prediction is the last message of a turn of its own (comment 6980006567). So a block in the
  turn of its call is no evidence (comment 7014974932). A reply to a refusal, or a wake by another
  event, can come between a block and its call, and the block still serves it.
- Calls of one turn take blocks in their order. An exempt call, of `critic`, takes only a block of
  its kind (comment 7017187857), since the prediction of a critic is optional (comment 6975216328).
- A missing prediction asks for no block, because a block after the call is no evidence (comment
  6979936148). The finding names the kind and the `description` of the call. Where free blocks of
  the turns that the call looks back over name another kind or none, a hint gives what the nearest
  names. A block before the call, in its turn, adds that a block stands in an earlier turn. Thinking
  with no text before the call adds that a block in thinking reaches neither the chat nor the hook
  (`D3 a` of comment 6982373798). A block or thinking after it adds no hint.
- A hint also reads the latest earlier block of its kind. Where no call took it, a subagent started
  in its turn or after it, and the hint says so (#2002). It adds that a block takes a turn of its
  own, after the last start. A block that comes again is then the latest one, so it ends the hint.
- Rejected: a hint for each such block. No call ever takes one, so each later refusal would name it,
  though the delegate gave it again long before. Rejected: the words "give it again", since `stop`
  prints the hint after the call ran, where a new block is no evidence.
- A call of an earlier turn is held only at its own stop. A change to the prompt of a running
  subagent takes no new prediction (comment 6975348319), so `stop` asks for none.
- Verified by `suites/test_blocks.nim`: the pass, each refusal and hint, and no hint after the call.
  It holds each kind here by name, tool use, and a block of one kind before a call of another. It
  holds a reply, hand-back or message of the Architect before the call, up to nine turns back. It
  holds a call of each type or none between, and each layout of one or two blocks to a turn or two
  text items. An exempt call takes no block before a builder, and the nearer of two of its kind.

**Each report of a kind in `KINDS_REFLECTED` takes a `## Reflection` heading of its own after it**
(comment 6974524232, `D1 b` of #1117). Reports take headings earliest first, so n reports need n
headings. The kinds are `critic` and the four with no critic: `reviewer`, `researcher`, `surveyor`
and `driver`. `curator/overseer/PROVENANCE.md`, Transcripts, gives what a report is
(`kindReportEntry`), and which `Agent` call the read skips (`usesRejected`).

- In the last text of the turn, a heading counts only above the first `## Sign-off` or working line
  (comment 6974524232). The working line also ends a block, so one read serves both.
- Choice: a builder, an investigator and a measurer ask for none, as the report of their critic asks
  for it. Reason for the other four: a lost reflection would drop its rows in silence.
- Cost: a batch of reports reflected once takes a refusal at each stop of the batch. The hook cannot
  tell a hand-back that asks a question from a report, so it asks for a reflection there too.
- Cost: a call with no `run_in_background` runs in the background, so its hand-back, and not its
  result, reports. Rejected: no field as the foreground, which makes each launch a report.
- Verified by `suites/test_blocks.nim`: each shape and entry that is no report, a pair, a hand-back
  of another subagent, two reports, and the five kinds. It holds each order of sign-off and working
  line, a fence, two sign-offs, and two working lines around a reflection.

**Costs, which reading holds:**

- A block in a turn after its call serves a later call of its kind, where no subagent starts between
  them. A block in the turn of its call serves none. A cell may quote a block of another call.
- A block of a later turn replaces one of its kind of an earlier turn (comments 7022770415 and
  7027197745). So of two blocks for two subagents of one kind, the first call takes the block of the
  nearer turn. Verified by `suites/test_blocks.nim` (probe F4, and C12 inside one turn).
- The block check reads headers, columns that quote, `State` and `Result` of a number and the line
  `**Subagent:**`. It holds two rules for forecasting of `D1 a` (comment 6982373798). Estimate
  cells rise, each judgement holds its side, 51% to 98% (#1117), and the state of an estimate fits
  its value (#1175). Each judgement names `some`, `none` or `other` under `Form` (#1515), as
  `formCell` reads it exactly. It never checks whether a judgement meets its criterion (comment
  6982623146), or the effort of a critic (comment 6977822742). Nor does it check that a quantity
  in a range stands as an estimate (#1413).
- No resolver marks a prediction after the delegate, as `D1 a` of #1549 rules. The log keeps each
  row that a resolver marked, and the reader and the figures still read it. Cost: the scores run
  too kind. On the 372 claims of the effort study of #963, one delegate and its resolvers agreed
  on 365. The other 7 are judgements, and each went from hit to miss. So over the 222 judgements,
  the mean baseline score reads 41.0 by the delegate and 38.1 by the resolver, 7% lower.
- A call of a tool other than `Agent` is no call, so a harness that names it otherwise gives none.

## Quotes of claims

**A block of tables gives each claim a row of its own, as D1 a of #1028 rules (comment
7218520265).** The design is that of comment 7200557915, on comments 7194411522 and 7196051993.
Each table takes the columns of its form, as `GUIDE.md` names them, and each claim holds its
criterion in its own row (#1466). The hook reads each claim and its criterion from its row.

- A table is a run of lines that open with `|`, and the hook reads columns by name, in any order. So
  the bold label and sentence above a table read as no row. The claim is the whole cell of its text,
  collapsed. A judgement takes the confidence of its `%`, and an estimate 90%. A table of claims
  holds `#`, `Judgement`, `Estimate @ 90%` or `Resolution criterion`, as `GUIDE.md` says, and
  refusals of one name them. Choice: `#` makes one, so a header one character off is refused.
- At the stop of its turn, `findingsPrediction` refuses each part of a block that `GUIDE.md` lists.
  A block written again in the reply serves the call (comment 7027197745).
- A block holds at most 5 judgements and 5 estimates (`D1 b` of #1413). It holds at least the three
  numbers and 2 claims beside them (`D2 c`). A count whose 5th and 50th stand at 0 does not rise, so
  a claim of none stays a judgement (`D3 a`). Only the numbers take tokens and cost (`D4 a`). They
  close the estimates by number, as the log reads them (`D6 a`). Choice: `findingsCount` runs once
  the tables read whole, as the unit of each estimate names its number.
- Choice: a block after its call is no evidence, so the stop of the call is too late. The cells rise
  strictly, as a number that does not rise takes no score. Rejected: a check of the sentences.
  Rejected too: a table of criteria apart (comment 7196051993), read by number, as #1466 rules.
- Choice: a claim stands in a table alone, so a bullet is none, beside a table or in a block of its
  own. A block of bullets takes the refusal of the floor. Rejected: a second reader for bullets, the
  form that `GUIDE.md` gave before #1028. It took about 2,000 lines with its tests, and no open work
  writes that form.
- Cost: a delegate with a charter from before #1028 writes its block again. Where its call took a
  block of bullets first, no claim of it logs a row. A claim that a bullet holds beside tables is
  lost with no finding.
- Choice: the log leaves out an estimate whose cells rise in no unit, as `10m`. The hook refuses
  such a block at its stop, but an unmended block serves its call. The row would hold no number, so
  it would score as a judgement at 90%. Verified by `suites/test_claims_log.nim`.
- Cost: an unmended block serves its call. A header with none of those columns, as
  `| No. | % | Judgements |`, reads as no table. A block with criteria apart, the form before
  #1466, takes one refusal, and later reads as one with no claim.
- Verified by `suites/test_blocks.nim`: the case found, with no sentence, each refusal and each
  block written again, samples of `GUIDE.md`, and each order. It holds each column of a form
  dropped or a character off, and each that makes a table of claims or none. It holds each cell
  under `#` and each cost above. It holds the count of each set of numbers beside up to 6
  judgements and 3 counts. It holds each order of the numbers by row and by number, and a count or
  time on each side.

**A value is `$` of cost, digits, `k` or `M` of scale, then `s`, `min` or `h` of time** (comment
7194411522). A space stands before that symbol, as SI writes it (#1090). `valueAt` reads it, and
refuses both marks of cost and time, or a letter or a digit after it. The scale moves the point
before the digits parse, so `39.1M` reads 39,100,000 exactly. Time reads in minutes. Bare cells are
tokens where the text holds `tokens`, else a count.

- A group of three digits follows a comma or one space, and a scale may follow one space, as `M` or
  `million`. Choice: `39.1 M` and `39 100 000` read whole, as a refusal costs a reply. Rejected: a
  refusal of each. `isRunOn` refuses a result whose value a space and a digit, or a word of one
  letter, of time or scale, follow. A rune of no width reads as a space.
- Choice: a mark and a digit after a value make none, as `39 100,000` or `1.234.567`, and a space of
  Unicode opens no group or scale. Tokens and counts take a point only where a scale moves it, so
  `170.000` gives none. A glued mark of time, as `12m`, gives none (SI Brochure, 5.4.3). So does `m`
  after a space, the metre of SI. Cost: a scale it lacks, as `bn`, is text, and a space joins three
  digits of another figure as a group, as `5 100-line files`.
- Verified by `suites/test_blocks.nim`: each mark, form of digits and scale, glued or after a space,
  and a letter, digit or mark after it. It holds each unit, mix and order of the cells of an
  estimate, and each cost above. It holds four spaces of Unicode and six runes of no width.

**A row of a table with column `#` names its claim by number, and quotes its text whole.**
`isQuoting` holds both, as D5 b of #969 holds a cell to a whole claim. A row of `No prediction`
passes whatever its number. An estimate marked ✅ or 🚫 opens its cell under `Result` with a value in
its unit (`outcomeResult`), so `15, inside` gives no minutes. One marked ➖ or ⬜ needs none. A table
with `#`, `Judgement` or `Estimate @ 90%` whose header holds no form of a reflection is refused.

- Choice of the delegate: a row that quotes a part of its claim is refused, as no ruling lets a row
  quote a part. Rejected: a match by number alone, which design c of #1028 offered.
- Verified by `suites/test_blocks.nim`: a number of another claim or none, a part, whitespace, an
  empty row, and `No prediction`. It holds no table, an empty one, each state, result and header.

**An estimate names its range in its text, and a missed result the side of its value** (#1175).
`findingsPrediction` refuses an estimate whose text lacks a value, ` to `, then a value, each equal
to its cell (`isRanging`, D1 a). `isSided` holds a hit with no arrow between the bounds, each bound
inside. A miss takes `↑` right after its value above its 95th, or `↓` below its 5th (D2 b).

- Choice: a first value may stand bare, as `5 to 30 min`. A text may name its 50th or a second
  range too. The state is held too, so a miss inside its range is refused. A word such as `inside`
  passes. Cost: a range in other words, as `5 to 30 minutes` or `100k–300k`, takes a refusal.
- Verified by `suites/test_blocks.nim`: each unit, each bound off or swapped, and other words
  between. It holds each side, bound, state and mark after the value.

**A reflection quotes a claim of a block that a call took, or holds `No prediction`.** Comment
6975486646 rules the quote, and 6980006567 that it quotes only a block that a call used. Comment
7016134603 holds a cell to one whole claim, and 7015791554 rules `No prediction`. The check reads
each reflection of the turn, below the sign-off too.

- A cell equals the claim, and no other run of words. So a part, a claim with its confidence, and a
  change in the case of one letter are each a finding.
- `No prediction` passes in that case of letters alone, with a block or none. No table of claims, a
  table with no row, and an empty cell are each a finding: a choice, since each quotes no claim. The
  finding of an empty cell names `No prediction`, as a row of a miss.
- A cell and a claim read whitespace runs as one space, and `\|` as `|` (comments 7016134603 and
  7022872980). Two backslashes before a pipe read as one. `No prediction` collapses, a choice.
- A table with the column `Predicted`, the form of a reflection before #1028, is no table of claims.
- Verified by `suites/test_blocks.nim`: a block of the turn of its call, and a block that no call
  took. It holds each part above, and each form of an empty cell. It holds each count of blocks and
  of calls up to three.

## Usage of subagents

**koch counts what each subagent used, as #2203D1 a rules.** `usageTranscript` (`usages.nim`) reads
the tokens, the cost at list price, the calls and the time from the transcript of the subagent. A
delegate that types a price from memory can take the one of another model, and nothing else says so.

- Harness writes one entry for each item of a message, each with the usage of the whole request. So
  a request counts once, by its `requestId`, and its last entry that gives tokens stands. By hand on
  2027-01-01, no two entries of one request differed, over 283 requests of 15 subagents.
- Each iteration of a request counts at the price of its own model, since the totals of a usage
  leave out an advisor. No transcript read here held one: neither those 15 nor that of their
  delegate. So only the suite shows it.
- The time runs from the prompt, which is the first entry of `user`. In 12 of the 15 transcripts, an
  entry of the harness stands before it, by up to 17 min. Cost: a subagent that a message continues
  counts the wait between its two runs.
- A second count in Python gave the same tokens, cost, calls and time for each of the 15, by hand on
  2027-01-01. The largest file, 3.5 MB, read in less than 80 ms.

**The prices stand in one table, and a curator of this project moves it with the page of prices.**
`LUT_PRICE_BY_MODEL` holds ten models, each with its price of input, of a cache read and of output.
The writes to the cache derive from the input, by the multipliers of that page. The suite holds all
five columns of each model as the page printed them on 2027-01-01.

- A model that the table lacks gives no cost, and its call takes no check, as the ruling says. Nor
  does fast mode, batch or inference in the US alone, which the page prices by other rules.
- Choice: a model before Opus 4.8 stays out, since each template here names `opus`, and the newest
  one runs then. Mythos stays out too, as access to it is limited. So does Haiku 5.5, whose price
  turns on the length of a prompt.
- Assumed: the transcript names each other model as the API does. Those read here name Opus 5.5 and
  5.6 alone.
- Cost: nothing reads the page, so an old price stays until somebody sees it. Cost: a call from
  before a change of price reads at the new one. Cost: the fee of a web search stays out.
- Rejected: a fetch of the page at each stop, which needs the network and breaks with its layout.

**`checkUsages` refuses a figure over 5% off the count.** It reads the line of the call, and the
cell under `Result` of the estimate of tokens or of cost. The mark of the estimate follows from that
cell. The cost may also lie half a cent off, so a cost in whole cents passes.

- `figuresStated` lists each such place of the reflections of a turn, with each call that the place
  can mean. That is the call that the log gives the row to. Where the blocks of parallel calls hold
  the same claims, it is each of them, and a figure near one of them passes. A call that still runs
  is none of them.
- A line whose kind no row gives a call of takes each call of that kind that reported in this turn.
  So a critic with no prediction is held, and so is a row of `No prediction`. Cost: neither is a
  call that reported in an earlier turn.
- The finding names the call by its description. Two blocks of one kind can cross, since the first
  call takes the block of the nearest turn. So the description shows which call a block served.
- `checkBlocks` takes the usages as an argument, by the id of each subagent, and none by default. So
  a caller that reads no transcript of a subagent holds no figure. The hook reads those alone that
  `agentsReflected` names.
- `noticeUsage` writes the figures of each report that a prompt holds, for the hook of prompts.
  Where the table lacks the model, it links the page of prices. The harness indents each line of a
  report, as it says in each one, so no report can name another subagent.
- Choice: the log keeps the figure that the reflection states. Rejected: the count in its place,
  since the text of `result` would then give another figure than the row.
- Cost: a reply to a refusal passes unread, and the log takes its rows. So a figure over 5% off can
  still reach the log. Cost: the calls and the time take no check, since the ruling leaves them out.

**A delegate corrects a wrong figure of its own log in place, as #2203D2 a rules.** It changes the
tokens or the cost, the result of the estimate, and the mark that follows from its range. The claim,
its chance and its range stay. A commit of its own gives the evidence, and whoever finds a wrong
price corrects each row that used it. So nobody corrects only the rows that help a score.

- A file of a branch merges by lines, so an edit that meets a roll or a new row stops as a conflict.
  By hand on 2026-12-31, no such merge kept both forms of a row. Only `claims.txtpb` merges by
  `union`, which can keep both, so read the merge of a correction there by hand.
- A cause of a miss goes once the miss is a hit, and a new miss takes a cause.

## Open questions

- Whether delegates state a claim better once they start it from the row of its form (#1962). From
  2026-12-08 to 2026-12-27, the figures that they wrote lost 0.456 nats a claim over 1,924 claims.
  That is what the start of that time lost too. The table of now would have lost 0.415.
  - From 2027-01-08, a check runs `starts.py` of comment 8133978770 again. It sets the first day of
    the script to the day after the merge of this change. It waits for 400 claims on a `reviewer`.
  - The start of now must lose less than the start of that time, with a 90% band of the difference
    that leaves out 0. Else #1962D2 was wrong, and a new decision asks for the old table.
  - The check adds the pair `stated` and `split` to the script. Where the figures written lose more
    than the start, with a band that leaves out 0, the start helps too little. Then the map of the
    form becomes the next candidate. Else this entry goes.
