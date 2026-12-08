## Define domain registry and branch grammar, i.e. one table every path rule derives from.
##
##   |-------------|--------------|---------------------------------------------|
##   | Folder      | Name         | Theme                                       |
##   |-------------|--------------|---------------------------------------------|
##   | abstand     | abstand      | Music.                                      |
##   | bangu       | bangu        | Language.                                   |
##   | ronri       | ronri        | Computing.                                  |
##   | sincopa     | síncopa      | Dance and movement.                         |
##   | comma_games | comma, games | Game development across every other domain. |
##   |-------------|--------------|---------------------------------------------|
##
##   Folder is slug, name is display form: git refs reject spaces, so `comma, games` needs
##     slug for branch prefix; keeping name preserves owner's spelling. Slug is ASCII by
##     same rule project name is, and `static` assertion below holds every folder to it:
##     git quotes non-ASCII path by default, so `git ls-files` piped into shell tool fails
##     on it, and macOS stores such name as NFD, which is different bytes for same folder.
##   Domain folders live under `contributor/`; curator projects live under `curator/`.
##     Root README.md repeats domain table by hand; layout check verifies copy against data.
##
##   Branch grammar mirrors paths:
##     curator/<name>                         rules and root work, every path allowed
##     curator/<project>/<name>               confined to curator/<project>/
##     contributor/<domain>/<project>/<name>  confined to contributor/<domain>/<project>/
##     contributor/<domain>/<project>         rest branch, outside grammar: no work, no commit
##     <project> ::= [a-z][a-z0-9_]*     <name> ::= [a-z0-9][a-z0-9_-]*
##   Commit scope is `curator` for root work, else <project>.
##
##   Cost of fixed segment counts: `curator/audit/feature/x` is rejected; flat names only.
##   Cost: grammar never checks project exists; scope check then flags every path.

{.experimental: "strictFuncs".}

import std/[options, strutils]


type  #  TODO: Document.
  Domain* = object  ## Define one life area: folder slug, display name, one-line theme.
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


const  #  TODO: Document.
  DOMAINS* = [
    Domain(folder: "abstand", name: "abstand", theme: "Music."),
    Domain(folder: "bangu", name: "bangu", theme: "Language."),
    Domain(folder: "ronri", name: "ronri", theme: "Computing."),
    Domain(folder: "sincopa", name: "síncopa", theme: "Dance and movement."),
    Domain(
      folder: "comma_games",
      name: "comma, games",
      theme: "Game development across every other domain.",
    ),
  ]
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
  # Slug is ASCII, checked at earliest boundary (Article IV.4): accented folder fails build
  #   rather than suite, and never reaches path git must quote.
  for d in DOMAINS:
    doAssert d.folder.isNameProject, "Domain folder must be slug; got `" & d.folder & "`."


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
    return some(Branch(role: Role.Curator, name: tail))
  if parts.len == 3 and parts[0] == CURATOR and parts[1].isNameProject:
    return some(Branch(role: Role.CuratorProject, project: parts[1], name: tail))
  if parts.len == 4 and parts[0] == CONTRIBUTOR and parts[1].findDomain.isSome and
      parts[2].isNameProject:
    return some(Branch(role: Role.Contributor, domain: parts[1], project: parts[2], name: tail))
  none(Branch)


func parseBranchRest*(branch: string): Option[Branch] =
  ## Parse rest branch of contributor, i.e. `contributor/<domain>/<project>`, which delegate
  ##   holds once its work is clean (#1248); `none` for any other name.
  ##   Grammar rejects it, so each hook refuses commit and push there. Name is project, since role
  ##     line of sign-off names last part of branch.
  ##   Cost: git holds no branch beside branch under it, so rest branch exists only while role
  ##     holds no other local branch.
  let parts = branch.split('/')
  if parts.len != 3 or parts[0] != CONTRIBUTOR: return none(Branch)
  if parts[1].findDomain.isNone or not parts[2].isNameProject: return none(Branch)
  some(Branch(role: Role.Contributor, domain: parts[1], project: parts[2], name: parts[2]))


func parseBranchRole*(branch: string): Option[Branch] =
  ## Parse branch that names role: branch of grammar, else rest branch of contributor.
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
  ##   It is prefix without trailing `/`, except curator root, whose prefix is whole tree and
  ##   whose role is `curator`. Same three arms, so grammar names role once.
  case b.role
  of Role.Curator: CURATOR
  of Role.CuratorProject: CURATOR & "/" & b.project
  of Role.Contributor: CONTRIBUTOR & "/" & b.domain & "/" & b.project
