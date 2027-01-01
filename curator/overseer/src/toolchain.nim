## Enforce per-project Nim pin, and checker version derived from it (CURATOR.md duty 8).
##   Project's compiler is property of project, not of repository.
##     Project may need change no release carries yet, and pin commit where another pins release.
##     So no single version need serve them all.
##   Pin therefore lives in project's nimble file as `requires "nim == <pin>"`.
##     It stands beside package requirements Atlas already reads.
##     It is exact for same reason `atlas.lock` is exact: it records what was verified, never range
##         nobody tried.
##
##   Checker version, which builds koch and runs static checks, is not second pin.
##     It is `curator/overseer`'s pin, since koch compiles that project's modules.
##     Every workflow installing compiler names it as `NIM_VERSION`.
##     Check below demands agreement, as `layout.nim` demands agreement between `DOMAINS` and
##         README tables.
##   Each project that koch compiles by path pins checker version too (`PROJECTS_IMPORTED`).
##     Sibling imported by path is no package, so it carries no lock.
##
##   Pin is exact version, or exact commit of compiler itself.
##     It is commit where project follows dependency onto `devel` and no release carries what it
##         needs.
##     Commit records what was verified exactly as version does.
##     `devel` label would record nothing, being moving target.
##     Commit is full forty hex characters, as `atlas.lock` records commits.
##   Checker project pins version, never commit.
##     Workflow installs it through setup action, which knows releases and `devel` only.
##     Every other job waits on it.
##
##   Rejected: `requires "nim >= x"`, which cannot express upper bound project needs.
##   Rejected: separate `.nim-version` file, second place version lives beside nimble file naming
##       one already.
##   Rejected: dated nightly, cheap to install and retained only for window.
##     So old pin stops installing, and record stops being reproducible.
##   This module holds policy of this repository alone.
##     Reading pin, and obtaining compiler serving one, are knoller's (`pins.nim`, `compilers.nim`).
##       Overseer imports them.
##       Reading rule and fetching toolchain are separate jobs, and knoller's command needs both.
##   Cost: bumping pin is deliberate act per project, so four projects can sit on four compilers.
##     Koch obtains each, so no curator installs four by hand.

{.experimental: "strictFuncs".}

import std/[options, strutils]
import ../../knoller/src/knoller
import ./findings


const  #  Name projects that koch compiles as one program, and files that pin its compiler.
  DIRECTORY_OVERSEER* = "curator/overseer"
    ## Name project whose pin is checker version, since koch compiles its modules.
  DIRECTORY_KNOLLER* = "curator/knoller"
    ## Name project checker imports by path, so koch compiles it and it pins checker version.
  DIRECTORY_CRIER* = "curator/crier"
    ## Name renderer checker and knoller import by path, so koch compiles it and it pins checker
    ##   version.
  DIRECTORY_BOUNCER* = "curator/bouncer"
    ## Name checker of identifiers knower imports by path, so koch compiles it and it pins checker
    ##   version.
  DIRECTORY_KNOWER* = "curator/knower"
    ## Name log and scores of claims checker imports by path, so koch compiles it and it pins
    ##   checker version.
  DIRECTORY_TALLIER* = "contributor/common/tallier"
    ## Name profiler whose guard checker imports by path, so koch compiles it and it pins checker
    ##   version.
  PROJECTS_IMPORTED* = [
    DIRECTORY_KNOLLER, DIRECTORY_CRIER, DIRECTORY_BOUNCER, DIRECTORY_KNOWER, DIRECTORY_TALLIER
  ]
    ## List projects koch compiles by path, each of which pins checker version.
  PATH_WORKFLOW* = ".github/workflows/check.yml"
    ## Name checker's own workflow, which must name checker version; others must agree where they
    ##     do.
  KEY_VERSION = "NIM_VERSION:"  ## Spell key workflow states checker version under.


func checkPin*(path, nimble: string): seq[Finding] =
  ## Report nimble file carrying no exact Nim pin as `nim == <pin>`.
  ##   `nim#<commit>`, which knoller reads as pin too, is finding here.
  ##     Repository writes pin in one form, which CONTRIBUTOR.md (Toolchain) names.
  ##     `.claude/hooks.sh` reads that form as text.
  let is_exact = nimble.requirementNim.get("").startsWith(EXACT)
  if nimble.pinNim.isNone or not is_exact:
    result.add finding(
      path,
      0,
      Check.PinCompiler,
      "Nimble file must pin compiler exactly as `requires \"" & NIM & " " & EXACT &
        " <version>\"`, or by full commit where project follows compiler onto devel; " &
        "ranges cannot record what was verified; got `" &
        nimble.requireLiterals.join(", ") & "`.",
    )


func versionWorkflow*(workflow: string): Option[string] =
  ## Read checker version workflow states, quotes stripped; `none` when key is absent.
  for line in workflow.splitLines:
    let s = line.strip
    if not s.startsWith(KEY_VERSION): continue
    let value = s[KEY_VERSION.len .. ^1].strip.strip(chars = {'\'', '"'})
    return if value.isVersion: some(value) else: none(string)
  none(string)


func checkVersionChecker*(path, workflow, pin: string): seq[Finding] =
  ## Report checker pinned by commit, or workflow version disagreeing with checker's pin.
  ##   Every workflow installing compiler states version, and each must agree.
  ##     Second copy drifts, which is why `layout.nim` holds README tables to `DOMAINS` as well.
  ##   Pin itself and absent key are named against checker's own workflow alone, however many
  ##       state version.
  ##     Both are one fault, and reporting it per file would multiply it.
  if pin.isCommit:
    if path != PATH_WORKFLOW: return
    return @[finding(
      DIRECTORY_OVERSEER & "/" & DIRECTORY_OVERSEER.split('/')[^1] & ".nimble", 0,
      Check.PinChecker,
      "Checker project pins version, never commit: setup action installs releases only, and " &
        "every job waits on it; got `" & pin & "`.",
    )]
  let stated = workflow.versionWorkflow
  if stated.isNone:
    if path != PATH_WORKFLOW: return
    result.add finding(
      path,
      0,
      Check.VersionChecker,
      "Workflow must state checker version as `" & KEY_VERSION & " '<version>'`.",
    )
  elif stated.get != pin:
    result.add finding(
      path,
      0,
      Check.VersionChecker,
      "Checker version must equal `" & DIRECTORY_OVERSEER & "` pin `" & pin & "`; got `" &
        stated.get &
        "`.",
      expected = some(pin),
    )


func checkPinImported*(path: string; pin, checker: Option[string]): seq[Finding] =
  ## Report project checker imports by path pinning other than checker version; absent pin is
  ##   `layout.nim`'s to report.
  if pin.isNone or checker.isNone or pin == checker: return
  result.add finding(
    path,
    0,
    Check.PinImported,
    "Project checker imports by path pins checker version `" & checker.get & "`, since koch " &
      "compiles it; got `" & pin.get & "`.",
    expected = some(checker.get),
  )
