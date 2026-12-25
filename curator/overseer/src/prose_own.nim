## Name each project whose prose stays in its own language (VI.1, VI.5, VI.8, VI.10).
##   Hold each entry to tree.
##   List is policy of this repository, so it lives here and never in knoller.
##     Knoller runs on any repository.
##     Fix gives knoller two modes of each file instead, as names check passes words glossaries
##         admit:
##       Articles (`should_drop_articles`).
##       Sentences (`should_read_sentences`).
##   Listed project keeps its three records and its comments in its own language:
##     English check reads none of those records (`english.nim`).
##     Article check and fixer read none of its files.
##     Fix reads its outline by indent alone and static pass reads none (`fixes.nim`,
##         `prose.nim`, `D3 a` of #1235).
##     Planner reads those records as its code, so change to one runs suites of its project
##         (`plan.nim`).
##       Change of their stamp rows alone runs none, since that suite reads no table.
##   Every other check reads them.
##   Entry names:
##     Project.
##     Issue where Architect approves it.
##     Suite holding its prose in its own language, which audit demands once entry says so.
##   Static assertion holds project directly under `contributor/bangu/`, since language is
##       subject of that domain alone.
##   Check reports entry whose project tree lacks, at this module.
##   Check reports suite entry demands that tree lacks, at that suite.
##     That suite is inside project, so branch of that project clears it (duty 3).
##
##   Rejected: list in knoller, which would put policy of this repository into tool that runs on
##     any.
##   Rejected: list of directories with no suite, which leaves prose of listed project read by
##     nothing.
##   Cost: bare `knoller` command knows no list.
##     So it drops `a` of lojban from comment of listed project.
##     It reads its outline by sentences of English too.
##       There, lojban line below line of no closing mark continues, `.i` line among them.
##     Delegate of that project runs `koch fix` instead.
##   Cost: entry demanding no suite gives no finding where tree lacks its suite.
##     So suite could go unseen.
##     Entry demands suite once project holds it, as
##         `curator/overseer/tests/suites/test_prose_own.nim` holds.

{.experimental: "strictFuncs".}

import std/[options, sequtils, strutils]
import ./[domains, findings, layout]


type ProjectProseOwn* = object
  ## Define one project whose prose stays in its own language, and what holds it there.
  directory* {.requiresInit.}: string  ## Name project directory, repository-relative.
  issue* {.requiresInit.}: int  ## Cite issue where Architect approves project, by number.
  suite* {.requiresInit.}: string  ## Name suite holding its prose, relative to project directory.
  should_demand_suite* {.requiresInit.}: bool
    ## Tell whether audit reports suite where tree lacks it.


const  #  Name projects that keep prose of their own language.
  DOMAIN_PROSE_OWN = "bangu"
    ## Name domain whose project alone may keep its own prose, since its subject is language.
  PROJECTS_PROSE_OWN* = [
    ProjectProseOwn(
      directory: "contributor/bangu/ricysoho",
      issue: 818,
      suite: "tests/suites/test_prose_own.nim",
      should_demand_suite: true,
    ),
    ProjectProseOwn(
      directory: "contributor/bangu/rictaigau",
      issue: 818,  # It takes editor out of `ricysoho`, so same ruling covers it (#1643D1).
      suite: "tests/suites/test_prose_own.nim",
      should_demand_suite: false,  # Its small start holds no such suite yet (#1643).
    ),
  ]
    ## List projects keeping records and comments in their own language, each by Architect's ruling.
  PATH_PROSE_OWN* = "curator/overseer/src/prose_own.nim"
    ## Locate this module, which finding on project tree lacks names, since entry is what to change.


static:
  # Each entry is project of language domain, at earliest boundary (IV.4).
  #   Entry outside it fails build, rather than reading as project tree lacks.
  doAssert DOMAIN_PROSE_OWN.findDomain.isSome,
    "Domain of own prose is registered domain; got `" & DOMAIN_PROSE_OWN & "`."
  for p in PROJECTS_PROSE_OWN:
    let parts = p.directory.split('/')
    doAssert parts.len == 3 and parts[0] == CONTRIBUTOR and parts[1] == DOMAIN_PROSE_OWN and
        parts[2].isNameProject,
      "Project keeping its own prose lies directly under `" & CONTRIBUTOR & "/" &
      DOMAIN_PROSE_OWN & "/`; got `" & p.directory & "`."


func isProseOwn*(path: string): bool =
  ## Decide whether path lies inside project whose prose stays in its own language.
  PROJECTS_PROSE_OWN.anyIt path.startsWith(it.directory & "/")


func checkProjectsProseOwn*(tree: Tree, projects: openArray[ProjectProseOwn]): seq[Finding] =
  ## Report each entry whose project tree lacks, and each suite entry demands that tree lacks.
  let directories = tree.directoriesProject
  for p in projects:
    if p.directory notin directories:
      result.add finding(
        PATH_PROSE_OWN,
        0,
        Check.ProseOwn,
        "Project keeping its own prose (VI.5, VI.8) is one tree holds; got `" & p.directory &
          "`.",
        help = "remove its entry, or name project where it moved",
      )
      continue
    let suite = p.directory & "/" & p.suite
    if p.should_demand_suite and not tree.anyIt(it.path == suite):
      result.add finding(
        suite,
        0,
        Check.ProseOwn,
        "Suite holding prose of project in its own language (VI.5, VI.8) is missing; got `" &
          suite & "`.",
        help = "restore it, or demand it no longer in `" & PATH_PROSE_OWN & "`",
      )
