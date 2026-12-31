# Provenance

| Field   | Value |
|---------|-------|
| Harness | Claude Code |
| Author  | Claude |
| Date    | 2026-10-10 |
| Style   | CONSTITUTION.md and STYLE.md, followed. |
| Rules   | 64efc07a116a6ad3 |
| Review  | **Unreviewed.** Nothing here has been read line by line by a human. |

Origin: a curator project, from the brief of the Architect. It runs each test file under each
configuration of its testament header, and all the runs go in parallel. There is no vendored
source.

The reference for each rule of testament is its source at the pin of this project, Nim 2.4.4.
Its `testament/specs.nim` is the same bytes as in 2.4.0. Its `testament/testament.nim` keeps each
line of 2.4.0, and adds two imports and two routines that end a command after a timeout. Only the
test of nimble packages reaches them, from `categories.nim`, which `testament.nim` includes.
Verified by `diff` of 2.4.0, 2.4.2 and 2.4.4, 2026-12-17.

The header comes from `testament/specs.nim`, and the command and the verdict come from
`testament/testament.nim`. Testament takes `--ic`, which is off by default, and which adds
`--ic:on` to the command of each C and C++ run. Assayer takes no such option, so it builds the
command that testament builds by default. Read in `testament/testament.nim` of Nim 2.4.0,
2026-10-29.

## Package

**Assayer requires knoller as a package, at one commit of `main` that `atlas.lock` pins.**
Knoller holds the toolchain that serves each pin (`compilers.nim`) and the reader of a pin
(`pins.nim`). Assayer imports `compilers` and `pins` by the name of the package, and no import leads
into this repository. So assayer builds wherever Atlas can fetch that commit, from the clone of
this repository that Atlas makes. From knoller 0.7.0, that clone holds crier beside knoller too.

- Origin: this repository on GitHub, `https://github.com/mraxilus/delegations`, in the folder
  `curator/knoller`. The commit is `343f41d49f2beb12c74aee9f6b5036d096fe050c`, the merge of #1899 on
  2026-12-27. It holds the newest code of knoller, and the mark of probes of tallier. The licence is
  the Prosperity Public License 3.0.0, as `knoller.nimble` gives it.
- **The same clone holds `curator/tallier`**, whose mark `tests/probes.nim` takes through a second
  path of `nim.cfg`. Nothing under `src/` imports it. Rejected: a requirement for tallier. Atlas
  0.16.3 knows a package by its repository, so it read that one as a second commit of knoller and
  refused both.
- Rejected: a copy of the toolchain code. Two copies of one fetch drift apart.
- Rejected: an import by a relative path, as `curator/overseer` imports knoller. Assayer then builds
  from a checkout of this repository alone.
- Cost: a change to knoller reaches assayer only when the lock moves to a newer commit. So a change
  to knoller selects no test of assayer, and a move of the lock selects one. The suite of the plan
  in `curator/overseer` holds both, on a fixture of the case.
- The check `koch.project-import` of `curator/overseer` holds it. An import by path of `src/` or of
  `tests/` that reaches a sibling project is a finding. So is a search path of `nim.cfg` that
  leads into one. Cost: no check holds that the nimble file requires knoller alone.

**The requirement names knoller alone, and `atlas.config` names where knoller lives.** Knoller
sits in the folder `curator/knoller` of this repository. The name override of `atlas.config` maps
`knoller` to `https://github.com/mraxilus/delegations?subdir=curator/knoller`. Atlas 0.14.7 then
clones the whole repository into `dependencies/knoller`, and reads the nimble file of knoller in
that folder. The requirement names the commit of the lock as well. Without it, Atlas selects the
first commit that carries the version of knoller.

- Rejected: `?subdir=curator/knoller` in the requirement itself. Atlas ends the name of a
  requirement at its first `=`, and then refuses `curator/knoller` as a version.
- Rejected: the package of the whole repository, by its address alone. Its install hook writes the
  modules that an importer names (`curator/overseer/PROVENANCE.md`, Package of repository). The
  restore of koch runs no hook (`--noexec`), so those modules are absent on the runner. Verified by
  hand with Atlas 0.16.3, 2026-12-24: after `atlas --noexec install`, `import knoller/pins` finds no
  file.
  - A path by hand reaches knoller in that clone too. But such an address names no folder, so the
    notice of a lag (`curator/overseer/src/lags.nim`) never names its lock.
- Cost: Atlas joins the source folder of knoller to the root of the clone, and leaves out
  `curator/knoller`. So `nim.cfg` names the correct path by hand. The path that Atlas writes into
  its own section reaches nothing, and Atlas writes it again at each install and restore.
- Cost: `atlas changed` warns that the remote of the clone differs from the address in the lock,
  since the clone has no query. It still exits 0, so the restore of koch passes.
- Another repository takes assayer through that package, with no override and no path by hand. It
  then builds assayer with knoller of the same commit, and not with the commit of this lock.
- Verified by hand with Atlas 0.14.7 and Nim 2.4.0, 2026-11-15, in a scratch project outside this
  repository. `atlas rep` restored the lock into a fresh clone, `atlas changed` exited 0, and a
  program that imports `compilers` and `pins` built and ran. The rejected `?subdir=` in the
  requirement failed as this section says.
- Atlas 0.16.3, of Nim 2.4.2 and 2.4.4, writes the git hash of the compiler beside its version in
  `nimVersion`, where 0.14.7 wrote the version alone. A lock in the old form warns of a mismatch
  at each restore. Verified by `atlas install` and `atlas pin`, 2026-11-26: the restore warns no
  more, `atlas changed` exits 0, and `nim.cfg` keeps each byte. `atlas pin` of Nim 2.4.4 wrote the
  lock in this form, 2026-12-17.
- Verified by `nim r koch test curator/assayer`, 2026-12-24, after a delete of `dependencies/`. The
  restore checked out the commit of the lock, and every suite passed. A `nim check` that names each
  file it reads named each module of knoller under `dependencies/knoller/curator/knoller/src`.

**Assayer finds the nearest nimble file itself.** Knoller keeps its own lookup private, in its
command line. The two lookups follow one rule: the nearest folder that holds a nimble file
decides, and a folder of two nimble files gives no pin.

## Headers

**A header gives four keys, and assayer refuses any other.** The keys are `action`, `cmd`,
`matrix` and `targets`, which the stubs here use. Testament also reads keys such as `output`,
`exitcode` and `disabled`. If assayer ignored them, a run could pass here and fail under
testament. So such a key refuses the file, and the message names the key. Verified by
`suites/test_headers.nim`, over each combination of the four keys.

**Assayer finds the header as testament finds it.** The header is the text between
`discard """` and the next `"""`. The opening counts only where no space stands before it, and
only on one of the first 10 lines. A second opening anywhere in the file refuses the file, and
so does an opening that never closes. Inside the header, `'''` reads as `"""`. Verified by
`suites/test_headers.nim`.

**Each key and each value reads as testament reads it.** `std/parsecfg` parses the header, and
each key is normalized, so `Action` and `tar_gets` count. `target` is another name for
`targets`, and each word of the value adds one backend, `c++` among them. A key given twice
refuses the file, where testament stops on an assertion. Verified by `suites/test_headers.nim`.

**A section or an option in the header refuses the file, as testament refuses it.** Testament
2.4.4 reports `section ignored` or `command ignored`, but it adds the report to the errors of the
spec. A spec with an error fails its file as invalid. So the refusal of assayer says that testament
refuses the file, and never that it ignores the line. Verified by `suites/test_headers.nim`.
Verified by hand on 2026-12-24: testament 2.4.4 fails a file whose header holds `[section]`, and one
whose header holds `--define: "x"`.

**`matrix` splits at each semicolon, and each configuration is stripped.** An empty
configuration stays, as testament keeps it, and it runs with no options. Verified by
`suites/test_headers.nim`.

**A file without a header asks for the defaults of testament.** The action is `run`, and the
command is the default command of testament, word for word. There is one configuration with no
options, and the backend is C. An empty `cmd` asks for the default command too, as `getCmd` of
testament reads it. Verified by `suites/test_headers.nim`.

- Rejected: a default command without `--nimblePath:build/deps/pkgs2`, which names the layout of
  the Nim repository. A changed default would let a file pass here and fail under testament.
- Cost: assayer reads no inline error marker of testament (`#[tt.`), and no
  `NIM_COMPILE_TO_CPP`. A reject run checks the file of its last error alone, and the default
  backend stays C.

## Plans

**Each backend runs under each configuration, in the order of testament.** The runs go
configuration by configuration, and each configuration takes every backend in turn. Verified by
`suites/test_plans.nim`, over every set of backends and up to three configurations.

**The command is the template of the header, filled as testament fills it.** A leading `nim `
becomes the compiler. Then `$target`, `$options`, `$file`, `$filedir` and `$nim` take their
values. Assayer quotes the compiler for the shell, where testament writes it bare. A `$` that
names nothing else refuses the run. Verified by `suites/test_plans.nim`.

**A `$` name that testament does not fill refuses the file before any run.** Each run of the
file would fail the same way, so one line says it once, and it names the `$` name.

`$$` is a dollar sign, and `${name}` reads as `$name`, as `strutils.%` reads them. A name
compares with case and underscores ignored, as `strutils.%` compares it, so `$FILE` and
`$file_dir` fill too. A name runs on through each byte above 127, as `strutils.%` reads it.
Verified by `suites/test_plans.nim`: each name in four spellings, bare and in braces, fills under
both. Over a list of names and their edges, assayer refuses exactly where `strutils.%` raises.

- A place by number (`$1`, `$#`), an unclosed brace and a lone `$` refuse too, as a convention of
  assayer. Testament fills a place by number with the name of a key, so `$1` gives `target`. It
  reads an unclosed brace to the end, and keeps a lone `$` as written. So none of them runs as its
  writer means. Cost: a file that testament runs with one of them is refused here. Verified by
  `suites/test_plans.nim`.

**A command with no `$options` refuses the file, except where the action is `reject`.** Assayer
gives each run its cache and the path of its program through `$options`. A program of `run` would
land beside the test file, where no run looks. Parallel runs of `compile` would write one cache
together. A compile that rejects writes neither, so its verdict holds. Verified by
`suites/test_plans.nim`, over each action, and by `suites/test_command.nim`, over real runs.

- A `reject` file that compiles writes both, and it fails here and under testament. Verified by hand
  on 2026-12-24.
- Measured on 2026-12-24, with Nim 2.4.4, gcc 13.3.0 and 4 processors: 8 configurations of one
  `compile` file, 8 at once, twice. With no `$options`, 4 of 16 runs failed to link. With
  `$options`, none failed.
- Rejected: a run of the program beside the test file, as testament does. Testament makes the runs
  of one file one after another. Here two configurations would write that program together.
- Cost: testament passes a file such as `nim c $file`, and assayer refuses it. It also refuses
  `nim check $file` under `compile`, which writes no cache. For both, the remedy is `$options` in
  the command. Each test file here that gives a `cmd` names it. Verified by hand on 2026-12-24:
  `git grep -hE '^cmd: ' -- '*.nim' | grep -v options` prints nothing.

**The rerun of a compile is its command without the cache and the program of the run.** A
person reruns one configuration by hand with it, and a run of spaces outside quotes becomes one
space. The log keeps the command as it ran. Verified by `suites/test_plans.nim`.

**The options of a run come before its configuration, so the configuration speaks last.** The
options are the default of the backend, then `--nimCache` and `--out` of the run. The default of
JavaScript is `-d:nodejs`, as in testament. A `--backend` or `-b` in a configuration moves the
run to that backend, as testament moves it. Verified by `suites/test_plans.nim`.

- Cost: a configuration or a command that names its own `--out` or `--nimCache` moves the program
  or the cache. A run that cannot find its program fails with the path in the message. Parallel runs
  of `compile` then share that cache, and one can break another. On 2026-12-24, 5 of 16 such runs
  failed with 8 at once, and none of 8 with `--jobs:1`.

**Each run compiles into a folder of its own, so no two runs share a cache.** The folder is
under `nimcache/assayer` in the working directory, and git ignores it. Its path is the path of
the file without its extension, then the backend and the place of the configuration. The place
counts from one, so the second configuration of `tests/test_k.nim` is `tests/test_k/c_2`. The
report shows a path that says what the folder holds, and the next run of a configuration finds
its cache again. Verified by `suites/test_plans.nim`.

A file outside the working directory takes its name and a hash of its absolute path, so no
folder climbs out of `nimcache/assayer`. Verified by `suites/test_plans.nim`.

- Rejected: one cache for each file and backend. Configurations that run at the same time would
  write it together. Testament 2.4.0 keys its cache on the configuration too.
- Rejected: a temporary folder for each start of assayer, which loses each cache at the end.
- Cost: the program lands in the folder of its run, and not beside the test file. A test that
  reads files beside its own program (`getAppDir`) reads the cache instead. No test here does,
  verified by `git grep` on 2026-10-10.

**A JavaScript run goes under Node.js, as testament runs it.** The command is
`node --unhandled-rejections=strict` and the script. If no Node.js is on PATH, the run is
refused before its compile. Verified by `suites/test_plans.nim`. Assayer looks for `nodejs`
first, then `node`, in the order of `compiler/nodejs.nim` of Nim 2.4.0, and no test holds
that order.

## Runs

**Threads make the runs, and two channels carry the work.** One channel carries each run with
its place in the plan, and the other carries each outcome back. A channel copies the value
whole, so no thread frees memory of another. The threads are `--jobs` at most, and never more
than the runs. Verified by `suites/test_runs.nim`.

- Rejected: `execProcesses` of `std/osproc`. It reads no output until a process ends. A process
  that writes more than its pipe holds then waits forever, and so does the run.

**Each command starts and closes under one lock.** The pipe of a child process carries no
close-on-exec flag. So a child that another thread starts at the same time inherits the write end
of that pipe, and the reader waits for both children. The input of each child closes under the
lock for the same reason. Read in `std/osproc` of Nim 2.2.12 on 2026-10-10, and of Nim 2.4.0
on 2026-10-29.

With stderr joined to stdout, `close` of `std/osproc` frees one descriptor twice. A pipe that
another thread opens between the two would lose its descriptor, so each process closes under the
lock too. Read in `std/osproc` of Nim 2.2.12 on 2026-10-10, and of Nim 2.4.0 on 2026-10-29.

**No command takes a working folder of its own.** On POSIX, the spawn of `std/osproc` gives a
working folder by a change of the folder of the whole process. Every other thread would see that
change. So each path that a run holds is absolute, and each command runs from the working folder
of assayer. Read in `std/osproc` of Nim 2.2.12 on 2026-10-10, and of Nim 2.4.0 on 2026-10-29.

**Each output is read to its end before the exit is waited on.** So a pipe never fills and
stops its child. Stderr joins stdout, as in testament. Verified by `suites/test_runs.nim`, where
four runs on two threads each print more lines than a pipe holds.

**The compile runs through the shell, and the program runs without one.** The command is shell
text, as in testament. Assayer deletes the program of an earlier run before the compile. So a
compile that writes no program fails the run, and no old program runs. Verified by
`suites/test_runs.nim`.

**The verdict of each run is the verdict of testament.**

- `run` passes where the compile exits 0 and prints no error, and the program then exits 0.
- `compile` passes where the compile exits 0 and prints no error.
- `reject` passes where the compile exits 1, and its last error names the test file.

An error is a line that testament reads as one: `<file>(<line>, <column>) Error:`, else a line
that opens with `Error:`. Verified by `suites/test_runs.nim`, over every action, three exit
codes of the compile, four kinds of error and three outcomes of the program.

**Each step records its duration on a monotonic clock, for the report alone.** No verdict reads
it, so no limit on time decides a run (Article IX.12). Verified by `suites/test_runs.nim` for the
sum of the steps.

**The outcomes arrive in any order, and the report releases them in the order of the plan.**
Each outcome goes out as soon as every run before it has one. So the report prints the same
lines in the same order each time. Verified by `suites/test_runs.nim`, over every order of
arrival of four runs.

- Cost: a run that never ends holds its thread forever, since no limit on time decides a
  verdict (Article IX.12).

## Command line

**The compiler of a file comes from the pin of its project.** `--nim` names the compiler of
every run. Otherwise the nearest nimble file at or above the file names a pin, and the toolchain
of knoller serves it from PATH, cache or fetch. If no nimble file names an exact pin, the
compiler is `nim` on PATH, as in testament. Verified by `suites/test_command.nim`, with a pin
that PATH serves and a pin that the cache serves.

**A pin that no compiler serves refuses the file, and so does a folder of two nimble files.** No
other compiler takes the place of the pin (`GUIDE.md`, Toolchain). Nimble refuses a folder of
two nimble files, so no pin there can be trusted. Verified by `suites/test_command.nim` for the
folder. A pin that nothing serves asks for a fetch, so no suite holds that refusal.

**A usage error says what is wrong, then the synopsis, on stderr, and exits 2.** The form is
that of `clap`, the argument parser of cargo: an `error:` line, the synopsis, and a pointer to
`--help`. `--help` prints the usage on stdout and exits 0. Exit 1 means that a run failed or
that assayer refused a file. Verified by `suites/test_command.nim` for each message.

**Color goes on where stdout is a terminal, unless `NO_COLOR` holds text or `TERM` is `dumb`.**
STYLE.md §3 gives the terminal and `NO_COLOR`. `isColored` of crier adds `TERM`, and holds all
three for koch and knoller. Assayer copies it (`isColoredBy`), since the commit of its lock holds
an older crier, which reads no `TERM`. Verified by `suites/test_command.nim`, over each
combination of the three inputs.

- Queued: take `isColored` from the same clone, as `tests/probes.nim` takes the mark of tallier.
  The copy goes once the lock moves past crier 0.4.0.
- Rejected: `FORCE_COLOR`, which turns color on in a pipe. No other tool here reads it, so one word
  in the environment would color one report of three.

**A file named twice, by two paths that normalize alike, runs once.** Two runs of one
configuration would share one cache. Verified by `suites/test_command.nim`, where the second path
holds `./`.

- Cost: a link to the file reads as a path of its own, so the file runs again. That run takes a
  folder of its own, and shares no cache. Verified by `suites/test_plans.nim`.
- Cost: a `..` after a link to a folder normalizes past the link, and the file system does not.
  So another file can read as the same path. It then does not run, and no line says so. Verified
  by `suites/test_plans.nim`, on a real link.

## Report

**The report follows the patterns that test runners with a good name share.** The sources are
the guidelines at clig.dev, and the reports of cargo-nextest, pytest, Jest, gotestsum, RSpec and
testament, read on 2026-10-10. Each choice below names its source.

- **The status comes first, in a fixed column**, as in nextest, gotestsum, Jest and testament.
  The eye scans the first column, and `FAIL` finds each failure in a log, as testament intends
  its `FAIL:`. The status is a word and not a symbol, so the text reads the same without color.
- **The duration, the file, the backend and the configuration align in columns.** The widths
  come from the plan, so the columns align from the first line. Nextest and testament also pad
  the duration.
- **A line at the start says what starts**, as nextest prints `Starting`. Clig.dev asks for
  output inside 100 ms.
- **The detail of each failure comes after the list of runs**, as in pytest, Vitest and RSpec.
  The list stays one line for each run, and what explains a failure stands last, where clig.dev
  says the eye ends.
- **The excerpt is short, and the log on disk is whole**, as in nextest, pytest and gotestsum.
  The excerpt drops hints, progress dots, frames outside the working directory and tests that
  passed, then keeps the last 20 lines. A terminal of 24 rows then shows a block whole.
- **A failure gives the command that reruns its step**, as RSpec, cargo and nextest give one.
- **One line closes the report with the counts and the total time**, as in nextest, pytest and
  gotestsum.
- **A message has the form of rustc**: `error:`, then lowercase words with no period.
- **The lines keep the order of the plan**, as go keeps the order of its packages. So the same
  run gives the same lines in the same order.

Each line form is verified by `suites/test_reports.nim`, and the whole report by
`suites/test_command.nim` on real runs.

- Rejected: the detail of each failure under its run line, as nextest prints it by default.
  Several failures break the list apart, and the end of the report holds only the last one.
- Rejected: a list of failures before the count, as pytest prints one. The blocks of failure
  already stand last.
- Rejected: symbols such as a check mark for the status. A log without color, or a font without
  the symbol, loses them.
- Rejected: a progress bar, which needs a terminal and a timer. The start line and the lines in
  plan order already show progress.
- Cost: a slow early run holds back the lines of runs that end before it.
- Cost: an excerpt of 20 lines can cut the first of several failed tests in a long output. The
  excerpt says how many lines it cut, and the log holds them.
- Cost: two reports of one run differ in their durations, and never in their verdicts.

## Tests

**One stub runs every suite as one program**, as a copy of `curator/overseer/tests/test_suites.nim`.
Each module has one suite under `tests/suites/`. The suites start real processes through
`/bin/sh`, so they run on POSIX alone. The suite of the command line compiles small test files
with the compiler that built it (`getCurrentCompilerExe`), so it fetches no compiler. `koch test`
restores knoller from the lock before the suites compile (`## Package`).

**`tests/probes.nim` does once what a person waits on assayer for, so `koch check-costs` holds its
cost** (`curator/overseer/PROVENANCE.md`, Costs of probes). It plans the runs of `COUNT_FILES`
files, and writes the line of each run. It also writes the block of a run that failed after long
output. Two counts gave equal figures on 2026-12-28, up to 2.6 million instructions for a probe.

- Cost: the compiler takes nearly all of a real run, and no probe counts it.

## Figures

**Assayer runs the 8 configurations of the PGA library in 19.7 s, where testament takes 33.6 s.**
Both start from an empty cache, on one file that lists the 8 configurations. Assayer with
`--jobs:1` takes 34.6 s. A second run of assayer, with each cache full, takes 12.7 s.

- Method: wall time by `date` around one run of each, on 2026-10-10. The machine is the
  container of this delegate, with 4 processors, Intel Xeon at 2.10 GHz.
- Setup: the library at `4130153`, with a nimble file that pins the compiler commit `27763495`.
  Assayer takes that compiler from the cache of knoller, and testament takes the same one.
- The slowest configuration bounds the parallel time. Testament gives
  `-d:pga.dimensions=6 -d:pga.is_conformal=true` 10.65 s of its 33.6 s.

## Toolchain

**The compiler is pinned exactly at 2.4.4**: `requires "nim == 2.4.4"` in `assayer.nimble`. The pin
is the pin of this project, and it moves apart from the pin of knoller. Assayer compiles the knoller
of its lock with its own compiler, so its suites verify that pair. Verified by the jobs of
`check.yml` at `061b3083`, 2026-12-17: the suites pass on 2.4.4. With the knoller of this lock,
`nim r koch test curator/assayer` passes, 2026-12-24.

## Rules audits

Each rules change is audited against this project in the pull request that makes it, and the
`Rules` row above then moves. This record and the README use Simplified Technical English
(Article VI.8). The project holds Nim, Markdown, a nimble file, `nim.cfg`, `atlas.config` and
`atlas.lock`. It holds no page, node manifest or system package beyond the compiler and git.

## Callers

**Assayer stays by the ruling #1549D2, though no subcommand of koch calls it.** The charter asks for
one stub for each configuration (Article IX.7, STYLE.md §6), and assayer runs one file under each.
The Architect intends to adopt assayer in the PGA library, in place of those stubs. Once that
library holds one test file, the root curator lets `koch test` run assayer, and IX.7 and STYLE.md §6
change to match. The ruling stands on
[#1549](https://github.com/mraxilus/delegations/issues/1549#issuecomment-7933130811).
