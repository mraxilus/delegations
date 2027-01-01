## Define domain registry and branch grammar, i.e. one table every path rule derives from.
##
##   |---------|---------|-----------------------------------------------|
##   | Folder  | Name    | Theme                                         |
##   |---------|---------|-----------------------------------------------|
##   | abstand | abstand | Music.                                        |
##   | bangu   | bangu   | Language.                                     |
##   | common  | common  | Modules that projects of every domain import. |
##   | ronri   | ronri   | Computing.                                    |
##   | sincopa | síncopa | Dance and movement.                           |
##   |---------|---------|-----------------------------------------------|
##
##   Folder is slug, name is display form.
##     Git refs reject spaces, so name that holds one needs slug for branch prefix.
##     Keeping name preserves owner's spelling.
##   Slug is ASCII by same rule project name is, and `static` assertion below holds every folder
##       to it.
##     Git quotes non-ASCII path by default, so `git ls-files` piped into shell tool fails on it.
##     On macOS, such name is stored as NFD, which is different bytes for same folder.
##   Domain folders live under `contributor/`; curator projects live under `curator/`.
##     Root README.md repeats domain table by hand; layout check verifies copy against data.
##   Curator projects stand in `PROJECTS_CURATOR` too, so `curator/<project>` reads as rest branch
##       of project.
##     Layout check reports folder under `curator/` that list lacks.
##     Cost: new curator project adds its name here first, on root branch.
##       Branch of project writes only inside its folder (CURATOR.md duty 7).
##
##   Branch grammar mirrors paths:
##     curator/<name>                         rules and root work, every path allowed
##     curator/<project>/<name>               confined to curator/<project>/
##     contributor/<domain>/<project>/<name>  confined to contributor/<domain>/<project>/
##     curator                                rest branch of root curator, outside grammar
##     curator/<project>                      rest branch of curator project, outside grammar
##     contributor/<domain>/<project>         rest branch, outside grammar: no work, no commit
##     <project> ::= [a-z][a-z0-9_]*     <name> ::= [a-z0-9][a-z0-9_-]*
##   Commit scope is `curator` for root work, else <project>.
##
##   Cost of fixed segment counts: `curator/overseer/feature/x` is rejected; flat names only.
##   Cost: grammar never checks project exists; scope check then flags every path.
##   Cost: root curator never names work branch after curator project.
##     `curator/<project>` is rest branch of that project (#1248).

{.experimental: "strictFuncs".}

import std/[options, strutils]


type  #  Define domain, owner and parsed name of branch.
  Domain* = object
    ## Define one domain: life area of Architect, or `common`, whose projects others import.
    folder*: string  ## Name directory under `contributor/`; also branch segment.
    name*: string  ## Name domain for display; may hold characters git refs reject.
    theme*: string  ## State in one sentence what projects under it are about.

  Role* {.pure.} = enum  ## Define what branch owns, one member per grammar arm.
    Curator  ## Mark `curator/<name>`: whole tree, rules and root work.
    CuratorProject  ## Mark `curator/<project>/<name>`: one curator project.
    Contributor  ## Mark `contributor/<domain>/<project>/<name>`: one domain project.

  Branch* = object  ## Define parsed branch name.
    role*: Role
    domain*: string  ## Name domain folder; empty unless `Role.Contributor`.
    project*: string  ## Name project folder; empty for `Role.Curator`.
    name*: string  ## Hold free part after prefix.


const  #  List roots and projects that name of branch can hold.
  DOMAINS* = [
    Domain(folder: "abstand", name: "abstand", theme: "Music."),
    Domain(folder: "bangu", name: "bangu", theme: "Language."),
    Domain(
      folder: "common", name: "common", theme: "Modules that projects of every domain import."
    ),
    Domain(folder: "ronri", name: "ronri", theme: "Computing."),
    Domain(folder: "sincopa", name: "síncopa", theme: "Dance and movement."),
  ]
  PROJECTS_CURATOR* = [
    "assayer", "bouncer", "crier", "knoller", "knower", "overseer", "teacher", "wayfarer"
  ]
    ## List folders of curator projects, so `curator/<project>` reads as rest branch (#1248).
  COMMON* = "common"  ## Name folder of domain whose projects every other project may import.
  CURATOR* = "curator"  ## Name root of curator projects; head of curator branches.
  CONTRIBUTOR* = "contributor"  ## Name root of domain folders; head of contributor branches.
  ROOTS* = [CURATOR, CONTRIBUTOR]  ## List project roots; each holds README.md and folders only.
  MAIN* = "main"  ## Name protected branch; owner merges into it by hand.


func findDomain*(folder: string): Option[Domain] =
  ## Look up domain by folder slug.
  for d in DOMAINS:
    if d.folder == folder: return some(d)
  none(Domain)


func isNameProject*(s: string): bool =
  ## Decide whether `s` is valid project folder, i.e. `[a-z][a-z0-9_]*`.
  s.len > 0 and s[0] in {'a' .. 'z'} and s.allCharsInSet({'a' .. 'z', '0' .. '9', '_'})


static:
  # Slug is ASCII, checked at earliest boundary (Article IV.4).
  #   Accented folder fails build rather than suite, and never reaches path git must quote.
  for d in DOMAINS:
    doAssert d.folder.isNameProject, "Domain folder must be slug; got `" & d.folder & "`."
  for project in PROJECTS_CURATOR:
    doAssert project.isNameProject, "Curator project must be slug; got `" & project & "`."


func isBranchTail(s: string): bool =
  ## Decide whether `s` is valid free part of branch, i.e. `[a-z0-9][a-z0-9_-]*`.
  s.len > 0 and s[0] in {'a' .. 'z', '0' .. '9'} and
    s.allCharsInSet({'a' .. 'z', '0' .. '9', '_', '-'})


func parseBranch*(branch: string): Option[Branch] =
  ## Parse branch name into role and prefix; `none` when grammar rejects it.
  let parts = branch.split('/')
  if parts.len < 2 or not parts[^1].isBranchTail: return none(Branch)
  let tail = parts[^1]
  if parts.len == 2 and parts[0] == CURATOR:
    if tail in PROJECTS_CURATOR: return none(Branch)  # Rest branch of project (#1248).
    return some(Branch(role: Role.Curator, name: tail))
  if parts.len == 3 and parts[0] == CURATOR and parts[1].isNameProject:
    return some(Branch(role: Role.CuratorProject, project: parts[1], name: tail))
  if parts.len == 4 and parts[0] == CONTRIBUTOR and parts[1].findDomain.isSome and
      parts[2].isNameProject:
    return some(Branch(role: Role.Contributor, domain: parts[1], project: parts[2], name: tail))
  none(Branch)


func parseBranchRest*(branch: string): Option[Branch] =
  ## Parse rest branch, i.e. role string alone, which delegate holds once its work is clean (#1248).
  ##   Rest branch is `curator` of root curator, and `curator/<project>` of curator project.
  ##   Rest branch is `contributor/<domain>/<project>` of contributor.
  ##   Result is `none` for any other name.
  ##   Grammar rejects each, so each hook refuses commit and push there. Name is last part,
  ##     since role line of sign-off names it.
  ##   Cost: git holds no branch beside branch under it.
  ##     So rest branch exists only while clone holds no branch under it.
  ##     `curator` waits for every branch under `curator/`.
  let parts = branch.split('/')
  if parts == @[CURATOR]: return some(Branch(role: Role.Curator, name: CURATOR))
  if parts.len == 2 and parts[0] == CURATOR and parts[1] in PROJECTS_CURATOR:
    return some(Branch(role: Role.CuratorProject, project: parts[1], name: parts[1]))
  if parts.len != 3 or parts[0] != CONTRIBUTOR: return none(Branch)
  if parts[1].findDomain.isNone or not parts[2].isNameProject: return none(Branch)
  some(Branch(role: Role.Contributor, domain: parts[1], project: parts[2], name: parts[2]))


func parseBranchRole*(branch: string): Option[Branch] =
  ## Parse branch that names role: branch of grammar, else rest branch.
  result = branch.parseBranch
  if result.isNone: result = branch.parseBranchRest


func prefix*(b: Branch): string =
  ## Read directory prefix branch owns, trailing `/`; empty for curator root, i.e. tree.
  case b.role
  of Role.Curator: ""
  of Role.CuratorProject: CURATOR & "/" & b.project & "/"
  of Role.Contributor: CONTRIBUTOR & "/" & b.domain & "/" & b.project & "/"


func scope*(b: Branch): string =
  ## Read commit scope branch's commits must carry.
  case b.role
  of Role.Curator: CURATOR
  of Role.CuratorProject, Role.Contributor: b.project


func nameRole*(b: Branch): string =
  ## Read role string branch's pull request opens with and is labelled by.
  ##   It is prefix without trailing `/`, except curator root.
  ##     Prefix of curator root is whole tree, and its role is `curator`.
  ##   Same three arms, so grammar names role once.
  case b.role
  of Role.Curator: CURATOR
  of Role.CuratorProject: CURATOR & "/" & b.project
  of Role.Contributor: CONTRIBUTOR & "/" & b.domain & "/" & b.project
