## Replicate Article XI.1: Conventional Commits with stable scope.

{.experimental: "strictFuncs".}

import std/[options, sequtils, strutils, unittest]
from std/unicode import runeLen
import ../../src/[commits, findings, provenance]



suite "Article XI":
  test "XI.1 every type parses with project or curator scope":
    for kind in TYPES:  # 11 types, exhaustive
      for scope in ["curator", "alpha", "a_2"]:
        let parsed = parseSubject(kind & "(" & scope & "): add thing")
        check parsed.isSome and parsed.get.kind == kind and parsed.get.scope == scope  # XI.1
        check parsed.get.summary == "add thing"  # summary kept
    check parseSubject("feat(alpha)!: drop api").isSome  # breaking marker


  test "XI.1 grammar rejects every deviation":
    for subject in [
      "add thing", "feat: add thing", "feat(alpha): Add thing", "feat(alpha): add thing.",
      "Feat(alpha): add thing", "feat(Alpha): add thing", "feat(alpha):add thing",
      "feat(alpha): ", "wip(alpha): add thing", "feat(a/b): add thing", "(alpha): add thing",
    ]:  # 11 cases
      check parseSubject(subject).isNone  # type(scope): lowercase summary, no period


  test "XI.1 subject at most one source line wide":
    let at_limit = "feat(alpha): " & "a".repeat(SUBJECT_MAX - 13)
    check at_limit.runeLen == SUBJECT_MAX  # fixture sits on limit
    check checkCommits("contributor/ronri/alpha/work", [at_limit]).len == 0  # at limit
    check checkCommits("contributor/ronri/alpha/work", [at_limit & "a"]).mapIt(it.brief) ==
      @["commit subject exceeds 100 characters; got `101`; expect `at most 100`"]  # one over
    check checkCommits("contributor/ronri/alpha/work", [at_limit & "a"])
      .anyIt(it.rule == "koch.commit-subject-width")
    let wide = "feat(alpha): a" & "∧".repeat(SUBJECT_MAX - 14)
    check checkCommits("contributor/ronri/alpha/work", [wide]).len == 0  # runes, not bytes
    check checkCommits("claude/setup", ["x".repeat(SUBJECT_MAX + 1)]).len ==
      2  # width checked beside grammar


  test "XI.1 scope must match project on contributor and curator project branches":
    check checkCommits("contributor/ronri/alpha/work", ["feat(alpha): add", "test(alpha): c"])
      .len == 0  # scope equals project
    check checkCommits("contributor/ronri/alpha/work", ["feat(beta): add"]).mapIt(it.brief) ==
      @["commit scope must be `alpha`; got `feat(beta): add`"]  # scope named
    check checkCommits("contributor/ronri/alpha/work", ["feat(beta): add"])
      .anyIt(it.rule == "koch.commit-scope")
    check checkCommits("curator/crier/work", ["feat(crier): add"]).len == 0  # curator project
    check checkCommits("curator/crier/work", ["docs(curator): x"]).mapIt(it.brief) ==
      @["commit scope must be `crier`; got `docs(curator): x`"]  # not curator
    check checkCommits("curator/rules", ["docs(alpha): x", "ci(curator): y"]).len == 0  # any
    check checkCommits("claude/setup", ["docs(alpha): x", "feat(curator): y"]).len ==
      0  # unparsed branch checks format only
    check checkCommits("claude/setup", ["Bad subject"]).len == 1  # format still checked
    check checkCommits("contributor/ronri/alpha/work", []).len == 0  # no commits, no findings


  test "XI.1 scope names project that tree holds, so old name of moved project is refused":
    # Case as found: `feat(audit)` passed on any root branch once `curator/audit` had moved (#1565).
    const projects = ["overseer", "alpha"]
    for subject in ["feat(overseer): add it", "docs(curator): say it", "fix(alpha)!: x"]:
      check checkScopeStanding("curator/x", subject, projects).len == 0  # tree holds it, or root
    for subject in ["Feat(audit): add it", "add it"]:
      check checkScopeStanding("curator/x", subject, projects).len == 0  # check of subject names it
    for subject in ["feat(audit): add it", "chore(alph): log it"]:  # part of name is no name
      let found = checkScopeStanding("curator/x", subject, projects)
      check found.mapIt(it.rule) == @["koch.commit-scope"]
      check "got `" & subject & "`" in found[0].brief
      check "`curator` where commit removes project" in found[0].help
      check checkScopeStanding("curator/alpha/x", subject, projects).len == 0  # one scope there


  test "Regression rule: test of same scope sits immediately before each fix":
    # Subjects arrive newest first, so commit before element `i` is element `i + 1`.
    check checkCommits(
      "curator/work", ["fix(crier): stop it", "test(crier): cover it"]
    ).len == 0  # test immediately before
    check checkCommits(
      "curator/work", ["fix(crier): stop it", "test(crier): cover it", "test(crier): cover more"]
    ).len == 0  # tests before test are free
    let found = checkCommits("curator/work", ["fix(crier): stop it"])
    check found.len == 1
    check found[0].brief.endsWith("got `fix(crier): stop it`")
    check found.anyIt(it.rule == "koch.test-before-fix")
    check "CONTRIBUTOR.md" in found[0].brief  # cites rule where it lives; Article IX has none
    check checkCommits(
      "curator/work", ["test(crier): cover it", "fix(crier): stop it"]
    ).len == 1  # test after fix does not count
    check checkCommits(
      "curator/work", ["fix(crier): stop it", "test(teacher): cover other"]
    ).len == 1  # other project's test does not count
    check checkCommits(
      "curator/work", ["fix(crier): stop other", "fix(crier): stop it", "test(crier): cover it"]
    ).len == 1  # one test clears one fix
    check checkCommits(
      "curator/work", ["fix(crier): stop it", "docs(crier): say it", "test(crier): cover it"]
    ).len == 1  # commit between them breaks pair
    check checkCommits(
      "curator/work", ["fix(crier): stop it", "revert(crier): undo it", "test(crier): cover it"]
    ).len == 1  # revert between them breaks pair too
    check checkCommits(
      "curator/work", ["refactor(crier): tidy it"]
    ).len == 0  # change needing no test is not fix


  test "XI.4 body is in sentence case, one sentence to line, trailers and code skipped":
    const trailers = "\n\nCo-Authored-By: Name <a@b.c>\nClaude-Session: https://x.y/z\n"
    let listed = "Reason sits here.\nMechanism sits here:\n- First item.\n" & trailers
    check checkBody("s", listed).len == 0
    check "sentence case" in checkBody("s", "reason sits here.")[0].brief
    check checkBody("s", "reason sits here.").anyIt(it.rule == "koch.commit-body")
    check "runs on" in checkBody("s", "Reason wraps across\nlines.")[0].brief
    check "got two" in checkBody("s", "One sentence. Second one.")[0].brief
    check checkBody("s", "Call `a. B` once.").len == 0  # code span holds no boundary
    check checkBody("s", "Version 2.2.12 is pinned.").len == 0  # decimal point, no space
    check checkBody("s", "Run this:\n\n```text\nkoch check\n```\n").len == 0  # fenced code
    check checkBody("s", "").len == 0  # subject alone is enough


  test "record travels in commit of its own":
    check checkCommitRecord("docs(a): record", ["c/d/a/PROVENANCE.md", "c/d/a/README.md"]).len == 0
    check checkCommitRecord("feat(a): add", ["c/d/a/src/a.nim"]).len == 0
    let mixed = checkCommitRecord("feat(a): add", ["c/d/a/PROVENANCE.md", "c/d/a/src/a.nim"])
    check mixed.len == 1 and "got `c/d/a/src/a.nim` beside it" in mixed[0].brief
    check mixed.anyIt(it.rule == "koch.record-commit")


  test "change of each source of portable charter takes port, or trailer that says none":
    # Domain: each source, with port before, in and after its commit, and trailer in each place.
    let
      core = "curator/wayfarer/PORTABLE_CHARTER.md"
      style = "curator/wayfarer/styles/STYLE_NIM.md"
      port = Commit(subject: "docs(wayfarer): port it", paths: @[core])
      none_ported = Commit(subject: "docs(curator): say it", body: "Port: none")
    for source in SOURCES_PORT:
      let
        change = Commit(subject: "docs(curator): change it", paths: @["README.md", source])
        found = checkPorts([change])
      check found.len == 1 and found[0].rule == "koch.missing-port"  # no port
      check "`" & source & "`" in found[0].brief and "Port: none" in found[0].brief  # both named
      check checkPorts([port, change]).len == 0  # port after change, newest first
      check checkPorts([none_ported, change]).len == 0  # trailer after change
      check checkPorts([change, port]).len == 1  # change after port needs its own
      check checkPorts([change, none_ported]).len == 1  # and after trailer
      check checkPorts([Commit(paths: @[source, style])]).len == 0  # style ports too, in one commit
      check checkPorts([Commit(
        body: "Reason.\n\nCo-Authored-By: Name <a@b.c>\nPort: none", paths: @[source]
      )]).len == 0  # trailer of its own commit, beside others
    for body in ["Port: none.", "Port: some", "It says Port: none here.", "Port: none\n\nReason."]:
      check checkPorts([Commit(body: body, paths: @[SOURCES_PORT[0]])]).len == 1  # no such trailer
    for record in ["PROVENANCE.md", "README.md", "GLOSSARY.md"]:
      let path = "curator/wayfarer/" & record
      check checkPorts([Commit(paths: @[path, SOURCES_PORT[0]])]).len == 1  # record ports nothing
    check checkPorts([Commit(paths: @["CURATOR.md", "COORDINATOR.md"])]).len == 0  # no source
    check SOURCES_PORT[0 ..< RULES.len] == @RULES  # each rules document is source


  test "history judges scope of each commit by its own tree":
    let commits = @[
      Commit(subject: "feat(audit): add late", projects: @["overseer"]),
      Commit(subject: "refactor(overseer)!: move audit here", projects: @["overseer"]),
      Commit(subject: "feat(audit): add early", projects: @["audit"]),
    ]
    let found = checkHistory("curator/x", commits)
    check found.mapIt(it.rule) == @["koch.commit-scope"]
    check "got `feat(audit): add late`" in found[0].brief  # early one keeps name its tree had


  test "history runs subject, ladder, body and paths over every commit":
    let commits = @[
      Commit(subject: "feat(curator): add", body: "reason.", paths: @["GUIDE.md"]),
      Commit(subject: "docs(curator): record", paths: @["c/PROVENANCE.md", "koch.nim"]),
    ]
    let found = checkHistory("curator/x", commits).mapIt(it.brief)
    check found.len == 3
    check found.anyIt("sentence case" in it) and found.anyIt("of its own" in it)
    check found.anyIt("Port: none" in it)
