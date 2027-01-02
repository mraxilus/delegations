## Replicate domain table and branch grammar of `domains.nim` header, and CONTRIBUTOR.md.

{.experimental: "strictFuncs".}

import std/[options, os, sequtils, strutils, unittest]
import ../../src/domains
import ./fixtures


const
  TABLE = staticRead("../../src/domains.nim").tableHeader
    ## Hold heading row, then one row per domain, as `domains.nim` header holds them.
  ROOT = currentSourcePath().parentDir.parentDir.parentDir.parentDir.parentDir
    ## Hold root of repository, whose projects and guide test reads as they stand.



suite "Article I":
  test "I.4 header table is derived view of registry":
    check TABLE[0] == @["Folder", "Name", "Theme"]  # columns read below
    check TABLE[1 .. ^1] == DOMAINS.mapIt(@[it.folder, it.name, it.theme])  # row per domain



suite "Article II":
  test "II.8 guide has row with need for each project of `contributor/common/` (#2210)":
    # Case as found: no document of charter named tailor, so nobody could find it there.
    #   Domain: each folder there that holds nimble file, exhaustive.
    #     Folder that branch switch leaves behind holds ignored files alone, so it is no project.
    let
      guide = readFile(ROOT / "GUIDE.md")
      section = guide.split("\n## How to add a dependency\n")[1].split("\n## ")[0]
      rows = section.splitLines.filterIt(it.startsWith("| ")).mapIt(it.split('|').mapIt(it.strip))
      named = rows.filterIt(it.len == 4 and it[1].len > 0).mapIt(it[2])  # rows that give need
      projects = toSeq(walkFiles(ROOT / "contributor" / COMMON / "*" / "*.nimble")).mapIt(
        "contributor/" & COMMON & "/" & it.parentDir.extractFilename)
    check projects.len >= 3  # glazier, tailor and tallier, so empty walk fails
    check projects.filterIt("`" & it & "`" notin named) == newSeq[string]()  # each has row



suite "Branch grammar":
  test "contributor branches round-trip for every domain":
    for d in DOMAINS:  # 5 domains, exhaustive
      for project in ["alpha", "a1", "two_words"]:
        for tail in ["init", "0-fix", "add_parser"]:
          let
            branch = "contributor/" & d.folder & "/" & project & "/" & tail
            parsed = branch.parseBranch
          check parsed.isSome and parsed.get.role == Role.Contributor  # four segments
          check parsed.get.prefix == "contributor/" & d.folder & "/" & project & "/"  # prefix
          check parsed.get.scope == project  # scope is project
          check parsed.get.nameRole == "contributor/" & d.folder & "/" & project  # role


  test "curator project branches are confined, curator root owns tree":
    for project in ["overseer", "teacher", "a_2"]:
      for tail in ["init", "probe-koch"]:
        let parsed = ("curator/" & project & "/" & tail).parseBranch
        check parsed.isSome and parsed.get.role == Role.CuratorProject  # three segments
        check parsed.get.prefix == "curator/" & project & "/"  # prefix is project
        check parsed.get.scope == project  # scope is project
        check parsed.get.nameRole == "curator/" & project  # role is prefix without slash
    for tail in ["setup", "rules-2"]:
      let parsed = ("curator/" & tail).parseBranch
      check parsed.isSome and parsed.get.role == Role.Curator  # two segments
      check parsed.get.prefix == "" and parsed.get.scope == "curator"  # whole tree
      check parsed.get.nameRole == "curator"  # role is named where prefix is empty


  test "grammar rejects every deviation":
    for branch in [
      "main", "claude/setup", "ronri/alpha/x", "contributor/ronri/alpha",
      "contributor/ronri/alpha/x/y", "contributor/alpha/x", "contributor/nowhere/alpha/x",
      "contributor/ronri/Alpha/x", "contributor/ronri/1a/x", "contributor/ronri/alpha/",
      "contributor/ronri/alpha/-lead", "contributor/x", "contributor", "curator",
      "curator/Upper", "curator/a-b/x", "curator/x/y/z", "",
    ]:  # 18 cases
      check branch.parseBranch.isNone  # mirrors paths, fixed segment counts


  test "rest branch of contributor parses apart from grammar, project as last part (#1248)":
    # Case as found: delegate rested on `contributor/ronri/pga_visualiser` once its work was
    #     clean, and start printed grammar warning alone.
    #   Domain: rest form for each domain, work branch, other roles and deviations.
    #     Each but rest form is no rest branch.
    for d in DOMAINS:  # 5 domains, exhaustive
      let parsed = ("contributor/" & d.folder & "/alpha").parseBranchRest
      check parsed.isSome and parsed.get.role == Role.Contributor  # three segments
      check parsed.get.nameRole == "contributor/" & d.folder & "/alpha"  # role of project
      check parsed.get.name == "alpha"  # last part, as role line of sign-off names it
    for branch in [
      "main", "claude/setup", "contributor/ronri/alpha/x", "contributor/alpha/x",
      "contributor/nowhere/alpha", "contributor/ronri/Alpha", "contributor/ronri/1a",
      "contributor/ronri/", "curator/alpha", "curator/alpha/x", "contributor/x", "",
    ]:  # 12 cases
      check branch.parseBranchRest.isNone  # work branch, other role, or out of grammar
    check "contributor/ronri/alpha/x".parseBranchRole.get.name == "x"  # work branch first
    check "contributor/ronri/alpha".parseBranchRole.get.name == "alpha"  # then rest branch
    check "claude/setup".parseBranchRole.isNone


  test "rest branch of curator is role string alone: `curator`, or `curator/<project>` (#1248)":
    # Ruling on #1248: delegate of curator project rests on `curator/<project>`, and root curator
    #   alone on `curator`. Domain: each curator project, root, and name of no project.
    for project in PROJECTS_CURATOR:  # each curator project, exhaustive
      let
        branch = "curator/" & project
        parsed = branch.parseBranchRest
      check branch.parseBranch.isNone  # no work branch of root curator, so no commit
      check parsed.isSome and parsed.get.role == Role.CuratorProject
      check parsed.get.nameRole == branch  # rest branch is role string
      check parsed.get.name == project  # last part, as role line of sign-off names it
      check (branch & "/x").parseBranch.get.role == Role.CuratorProject  # work branch stays
    let root = "curator".parseBranchRest
    check root.isSome and root.get.role == Role.Curator
    check root.get.nameRole == "curator" and root.get.name == "curator"
    check "curator".parseBranch.isNone
    check "curator/alpha".parseBranch.get.role == Role.Curator  # no project: root work branch
    check "curator/alpha".parseBranchRest.isNone


  test "project names are lowercase snake_case":
    for name in ["a", "alpha", "alpha_2", "a1b2"]: check name.isNameProject  # [a-z][a-z0-9_]*
    for name in ["", "1a", "Alpha", "a-b", "a b", "_a", "síncopa"]:
      check not name.isNameProject  # [a-z][a-z0-9_]*


  test "domain lookup is exact":
    check "sincopa".findDomain.isSome  # slug is ASCII; accent lives in display name
    check "síncopa".findDomain.isNone  # folder that git would quote is gone
    check "sincopa".findDomain.get.name == "síncopa"  # slug maps to display name
    check "Abstand".findDomain.isNone  # case-sensitive
