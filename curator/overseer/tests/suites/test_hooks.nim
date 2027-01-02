## Replicate hook decisions: scope before write, bash refusals, body shape, sign-off, push.

{.experimental: "strictFuncs".}

import std/[
  algorithm, json, options, os, osproc, random, sequtils, strutils, tempfiles, times, unittest
]
import ../../../knower/src/knower/blocks
from ../../../knower/src/knower/claims_log import OptionChoice, Pick
import ../../../knower/tests/suites/fixtures_blocks
import ../../src/[
  findings, findings_log, homes, hooks, lags, markdown, merges, projects, role, transcripts, tree
]
import ./[fixtures, fixtures_transcripts]


const  #  Name branch and role of each turn, and hold sign-off that passes.
  BRANCH = "contributor/ronri/pga_benchmark/gap-list"
  ROLE = "**Role:** contributor/ronri/pga_benchmark"
  TITLE_PULL = "feat(pga_benchmark): propose maps"
  TITLE_WIDE = "docs(curator): " & "a".repeat(90)
  LINE_WORK = "The gap list reads the baseline of each algebra."
    ## Hold sentence that `SIGNOFF` gives below bold line of its pull request.
  PLAIN = """
## Sign-off

**Role:** contributor/ronri/pga_benchmark, branch `gap-list`

**Context:** This branch adds the gap list.

---

**[The gap list (#331)](https://github.com/mraxilus/delegations/pull/331), ready, run 412 green.**
The gap list reads the baseline of each algebra.

| Item | Evidence, or who acts |
| --- | --- |
| ✅ 1. Gap list reads each baseline | `koch check` green |
| ✅ 2. Ready, and no commit intended | checklist 3, run 412 green |
| ✅ 3. A worked example shows the gap rows | checklist 5, in the pull request body |

**Outside a pull request.**

| Item | Evidence, or who acts |
| --- | --- |
| ➖ 4. Not needed: issues, requests, page link, terms | checklist 1, 2, 4 and 6: none arose |

**Summary:** The gap list is done.

**State:** done, at `3f2a9c1`, pushed

**Decisions:** None.

**Next step:** Architect: merge #331.
"""
  FIVE = """
## Sign-off

**Role:** contributor/ronri/pga_benchmark, `contributor/ronri/pga_benchmark/gap-list`

**Context:** This branch adds the gap list.

| # | State | Item | Where | Evidence, or who acts |
| --- | --- | --- | --- | --- |
| 1 | ☑️ | Names stay by the ruling (checklist 3) | #320 | the Architect ruled |
| 2 | ✅ | Gap list reads each baseline | `src/gaps.nim` | `koch check` green |

**Summary:** The gap list is done.

**State:** done, at `3f2a9c1`, pushed, #331 ready, run 412 green

**Decisions:** None.

**Next step:** Architect: merge #331.
"""
    ## Hold sign-off in form of `GUIDE.md` before #844: one table of five columns, which phone cuts.
  STATES_ROW = "☑️ ✅ ❎ ⏭️ ↩️ ℹ️ ⏳ ⏸️ ⚠️ ⛔ ❌ ⬜ ➖"
    ## List states of row of sign-off in their order, as finding names them (#1425).
  DECISION_SECOND = """

**⚠️ #310D2. Keep the glossary of the book?** It blocks this delegate, and its ruling goes on
#310. The book defines each term.

- **a. Keep** (60%): the glossary stays.
- **b. Drop** (40%): the glossary goes.

**I predict you choose a**, because you kept it before.

**I recommend a (70%)**, because the book defines each term.

**Delay costs:** #331 stays a draft.
"""
    ## Hold second decision of #310, which `SIGNOFF` gains before its fact.
  TIMESTAMP_RULING = "2026-12-14T02:11:48.752Z"  ## Hold `timestamp` of each message of ruling.
  THREAD = "https://claude.ai/code/session_01A"  ## Hold address of thread of curator.
  ISSUE_TRIAL = "https://github.com/mraxilus/delegations/issues/1525"
    ## Hold address of issue of trial of coordinator.
  SIGNOFF_COORDINATOR = """
**🆕 [curator](https://claude.ai/code/session_01A) opened the hooks half.** It writes the hooks of
the coordinator trial. It links [the hooks (#1540)](https://github.com/o/r/pull/1540).

## Sign-off

**🆕 [curator](https://claude.ai/code/session_01A) finished the hooks.** They hold the rules of the
trial. It chose a log over a refusal, and you can still overturn that.

**Waits on you**

| # | Delegate | You do | Since (UTC) |
| --- | --- | --- | --- |
""" & "| C1 | [curator](" & THREAD & ") | Merge [the hooks (#1540)]" &
    "(https://github.com/o/r/pull/1540) | 18:20 |\n| C2 | [curator](" & THREAD &
    ") | Decide [#1525D21](" & ISSUE_TRIAL & "#issuecomment-1) | 12-18 11:06 |\n" &
    "| C900 | [curator/assayer](" & THREAD & ") | Name the package | 12-17 09:00 |\n" & """

**Needs nothing from you:** [curator/assayer](https://claude.ai/code/session_01B) waits for run 41.

**Recorded:** [the ruling on the hooks](https://github.com/o/r/issues/9#issuecomment-2).

**Reply like:** `merged C1, C2a`

**Next read:** [curator/assayer](https://claude.ai/code/session_01B) needs about 5 min more, and I
read it at 18:50 UTC.
"""
    ## Hold coordinator sign-off in form of `COORDINATOR.md`, section `Your sign-off`, after update.
  COMMAND_RULE = "<command-name>/rule</command-name>\n            " &
    "<command-message>rule</command-message>\n            <command-args>10D1 b</command-args>"
    ## Hold `/rule` typed with ruling, in tags of order harness writes for `/compact`.
  COMMAND_RULE_MESSAGE = "<command-message>rule</command-message>\n" &
    "<command-name>/rule</command-name>\n<command-args>#310D1 b</command-args>"
    ## Hold `/rule` typed with ruling, in tags whose order opens with message.


func closing(text: string): seq[string] =
  ## Read messages `checkBody` gives issue body holding text after role line.
  ##   Closing keyword binds it as it binds pull request body, and no form of template binds.
  checkBody("mcp__github__issue_write", BRANCH, "", ROLE & "\n\n" & text & "\n", [], false)
    .messages


func citedBare(message: string): seq[string] =
  ## Read reference each finding of `checkReferencesBare` names, in order.
  checkReferencesBare(message).mapIt(it.brief.split('`')[1])


func directoriesJudged(command, directory: string): seq[string] =
  ## List directory of each `git` command of shell text that rules of branch hold.
  command.commandsJudged(directory).mapIt(it.directory)


func lineArchitect(text: string; uuid = "u1"; is_queued = false): string =
  ## Write transcript line of message Architect typed, with `uuid`, `timestamp` and `sessionId`.
  ##   Message typed inside model turn arrives queued, as attachment `queued_command`.
  let entry =
    if is_queued:
      %*{"type": "attachment", "uuid": uuid, "timestamp": TIMESTAMP_RULING, "sessionId": "s1",
        "attachment": {"type": "queued_command", "prompt": text, "origin": {"kind": "human"}}}
    else:
      %*{"type": "user", "uuid": uuid, "timestamp": TIMESTAMP_RULING, "sessionId": "s1",
        "origin": {"kind": "human"}, "message": {"content": text}}
  $entry & "\n"


func linesRefused(kind: string, description = "Do the work"): string =
  ## Write transcript lines of `Agent` call of kind that hook `agent` refused, and its error result.
  ##   Result entry of its own holds error of hook and no `agentId`.
  ##     Claude Code 2.1.352 wrote it so in probe on #1501.
  let
    id = "toolu_refused_" & kind
    error = "PreToolUse:Agent hook error: [command hook]: Refused by probe.\n"
    answer = %*{"type": "user", "message": {"content": [{
      "type": "tool_result", "tool_use_id": id, "content": error, "is_error": true,
    }]}, "toolUseResult": "Error: " & error}
  lineAgent(kind, description, id) & $answer & "\n"


var DIRECTORY_KOCH = ""
  ## Hold folder of koch that `kochBuilt` built, and nothing until its first call.
  ##   Last line of this module removes it.
  ##     Procedure of `addExitProc` cannot, since Nim frees each global before it runs.


proc kochBuilt(): string =
  ## Build koch from source of this checkout at first call, and locate it at each one.
  ##   Compiler that built this suite builds it.
  ##   One build serves each test that drives koch, since it takes about 25 s.
  if DIRECTORY_KOCH.len == 0:
    DIRECTORY_KOCH = createTempDir("delegations_", "_koch")
    let (output, code) = execCmdEx(getCurrentCompilerExe().quoteShell & " c --hints:off " &
      "--nimcache:" & (DIRECTORY_KOCH / "cache").quoteShell & " -o:" &
      (DIRECTORY_KOCH / "koch").quoteShell & " " &
      (currentSourcePath().parentDir / "../../../../koch.nim").quoteShell)
    doAssert code == 0, output
  DIRECTORY_KOCH / "koch"


proc withIds(transcript: string): string =
  ## Write transcript with id of its own in `message` of each assistant entry, as harness writes it.
  ##   Fixtures above write none, and `turnsModel` ends turn by id.
  let lines = transcript.splitLines
  for k, line in lines:
    if line.strip.len == 0: continue
    let entry = line.parseJson
    if entry{"type"}.getStr == "assistant": entry["message"]["id"] = %("msg_" & $k)
    result.add $entry & "\n"



suite "Hooks":
  test "path relative to root, and write outside scope refused":
    check insideRoot("/home/u/repo", "/home/u/repo/src/a.nim") == "src/a.nim"
    check insideRoot("/home/u/repo/", "/tmp/x") == "/tmp/x"
    check checkPathEdit(BRANCH, "contributor/ronri/pga_benchmark/src/a.nim").len == 0
    check checkPathEdit(BRANCH, "CONSTITUTION.md").len == 1  # outside project
    check checkPathEdit("curator/x", "contributor/ronri/pga_benchmark/src/a.nim").len == 1
    check checkPathEdit("curator/x", "contributor/ronri/pga_benchmark/GLOSSARY.md").len == 0


  test "write outside repository passes, and scope of branch still holds inside it (#847)":
    # Case as found: scratch file such as `/tmp/x/y.md` was refused as path outside folder of
    #     branch.
    #   Every write on branch outside grammar was refused too.
    #   Directory in no repository reads as root (`checkoutAt`).
    #     So `insideRoot` hands file on whole, as `koch hook path` reads it.
    let
      root = repoTemp()
      scratch = createTempDir("delegations_", "_scratch")
    defer: removeDir(root)
    defer: removeDir(scratch)
    let checkout = checkoutAt(root, scratch / "x")
    check checkout == some(root)  # no repository, so root's branch judges
    let outside = insideRoot(checkout.get, scratch / "x" / "y.md")
    check outside == scratch / "x" / "y.md"  # handed on whole
    # Domain: every branch form passes file no commit reaches, and judges each file inside.
    for branch in [BRANCH, "curator/overseer/x", "curator/x", "claude/tool-named", "main"]:
      check checkPathEdit(branch, outside).messages == newSeq[string]()  # refusal names branch
    let
      own = insideRoot(root, root / "contributor/ronri/pga_benchmark/src/a.nim")
      other = insideRoot(root, root / "CONSTITUTION.md")
    check checkPathEdit(BRANCH, own).len == 0
    check checkPathEdit(BRANCH, other).len == 1  # inside repository, outside folder of branch
    check checkPathEdit("curator/overseer/x", other).len == 1
    check checkPathEdit("claude/tool-named", own).len == 1  # branch outside grammar


  test "write hook reads path in normal form, from each tool, through links (#883)":
    # Case as found on #883: `<root>//CONSTITUTION.md` read as `/CONSTITUTION.md`.
    #   `..` from folder outside and link to root read as outside.
    #   So each passed.
    #   NotebookEdit names `notebook_path`, so hook judged directory of call in its place.
    proc refused(root: string, input: JsonNode, branch: string = BRANCH): seq[string] =
      ## Read refusals of write, through routine `koch hook path` and `koch hook edit` call.
      let written = fileWritten(root, root, input)
      if written.isNone: return
      checkPathEdit(branch, written.get.path).messages

    # Lay out root, and scratch folder holding link to root and link to file inside it.
    let
      root = repoTemp()
      other = repoTemp()
      scratch = createTempDir("delegations_", "_links")
      constitution = root / "CONSTITUTION.md"
      refusals_scope = @["path outside branch scope `contributor/ronri/pga_benchmark/`"]
    defer: removeDir(root)
    defer: removeDir(other)
    defer: removeDir(scratch)
    root.writeInto("CONSTITUTION.md", "# Constitution\n")
    createSymlink(root, scratch / "root")
    createSymlink(constitution, scratch / "rules.md")

    # Normal form drops `.`, `..` and doubled slash; relative path resolves against directory.
    for written in [
      root & "/./CONSTITUTION.md",
      root & "//CONSTITUTION.md",
      root & "/contributor/ronri/pga_benchmark/../../../CONSTITUTION.md",
      scratch & "/../" & root.lastPathPart & "/CONSTITUTION.md",
    ]:
      check pathWritten(%*{"file_path": written}, "/w") == constitution
      check refused(root, %*{"file_path": written}) == refusals_scope
    check pathWritten(%*{"file_path": "sub/../CONSTITUTION.md"}, root) == constitution
    # Write tool drops `..` as text, before link ahead of it resolves, so hook does too.
    check pathWritten(%*{"file_path": scratch & "/root/../x.md"}, "/w").pathReal == scratch / "x.md"
    check fileWritten(root, root, %*{"file_path": scratch & "/root/../x.md"}).isNone

    # Resolve link to place file system writes: link to directory for new file, link to file whole.
    check pathReal(scratch / "root" / "new.md") == root / "new.md"
    check pathReal(scratch / "root" / "CONSTITUTION.md") == constitution
    check pathReal(scratch / "rules.md") == constitution
    check pathReal(scratch / "x" / "y.md") == scratch / "x" / "y.md"  # nothing to resolve
    check refused(root, %*{"file_path": scratch / "root" / "CONSTITUTION.md"}) == refusals_scope
    check refused(root, %*{"file_path": scratch / "rules.md"}) == refusals_scope

    # Read notebook NotebookEdit names, never directory of call.
    let notebook = %*{"notebook_path": root / "notes.ipynb"}
    check pathWritten(notebook, root) == root / "notes.ipynb"
    check refused(root, notebook) == refusals_scope
    check refused(root, %*{"notebook_path": root / "contributor/ronri/pga_benchmark/a.ipynb"})
      .len == 0
    check pathWritten(%*{"file_path": "a.md", "notebook_path": "b.ipynb"}, "/w") == "/w/a.md"

    # Read checkout and path inside it, which `path` judges and `edit` audits; none outside.
    let inside = some((checkout: root, path: "CONSTITUTION.md"))
    check fileWritten(root, root, %*{"file_path": root & "//CONSTITUTION.md"}) == inside
    check fileWritten(scratch / "root", root, %*{"file_path": constitution}) == inside
    check fileWritten(root, root, %*{"file_path": scratch / "x" / "y.md"}).isNone  # no repository
    check fileWritten(scratch / "root", root, %*{"file_path": scratch / "x.md"}).isNone
    check fileWritten(root, root, %*{"file_path": other / "a.md"}).isNone  # other repository

    # Domain: path in normal form inside folder of branch passes, and curator stays out of code.
    let code = root & "/./contributor/ronri/pga_benchmark/src/a.nim"
    check refused(root, %*{"file_path": code}).len == 0
    check refused(root, %*{"file_path": code}, "curator/x").len == 1  # records alone


  test "write hook reads text write leaves, from input of each tool (#950)":
    # `path` judges write before it lands, so it applies input of tool to text before write.
    #   Edit tool refuses `old_string` text lacks, and repeated one without `replace_all`.
    #     So first occurrence is one it replaces wherever it writes.
    func written(tool: string, input: JsonNode): Option[string] =
      ## Read text write leaves in file holding `a b a`.
      textWritten(tool, "a b a\n", input)

    # Read whole text of Write, and each edit applied as tool applies it.
    check written("Write", %*{"content": "c\n"}) == some("c\n")
    check written("Edit", %*{"old_string": "a", "new_string": "c"}) == some("c b a\n")  # first
    check written("Edit", %*{"old_string": "a", "new_string": "c", "replace_all": false}) ==
      some("c b a\n")
    check written("Edit", %*{"old_string": "a", "new_string": "c", "replace_all": true}) ==
      some("c b c\n")  # each occurrence
    check written("MultiEdit", %*{"edits": [
      {"old_string": "a", "new_string": "c"},
      {"old_string": "c b", "new_string": "d"},
    ]}) == some("d a\n")  # in order, each on text edit before it leaves

    # Give none where tool names no text, or would refuse.
    for (tool, input) in [
      ("Write", %*{"file_path": "x"}),  # no content
      ("Edit", %*{"old_string": "d", "new_string": "c"}),  # text lacks it
      ("Edit", %*{"old_string": "", "new_string": "c"}),  # names nothing to replace
      ("Edit", %*{"new_string": "c"}),
      ("Edit", %*{"old_string": "a"}),
      ("MultiEdit", %*{"edits": [
        {"old_string": "a", "new_string": "c", "replace_all": true},
        {"old_string": "a", "new_string": "d"},
      ]}),  # second edit finds none of what first replaced
      ("MultiEdit", %*{"edits": newJArray()}),  # no edit
      ("MultiEdit", %*{"file_path": "x"}),
      ("NotebookEdit", %*{"new_source": "c"}),  # no text of file
      ("Bash", %*{"content": "c\n", "old_string": "a", "new_string": "c"}),  # no write tool
    ]:
      check written(tool, input).isNone


  test "path hook passes name line of moved lock alone, as check-scope does (#950)":
    # Case as found: in move of `lojban_tagger` to `contributor/bangu/rictadni`, `path` refused
    #     Edit tool on name line of its lock.
    #   Yet `check-scope` passed that line (#950).
    #   Domain:
    #     That line from each write tool, with move staged and committed.
    #     Other line, other name, lock that stayed, and file other than lock.
    #     Branch of other role, base git lacks, and directory in no repository.
    proc refused(
      checkout, branch, path, tool: string; input: JsonNode; base = "main"
    ): seq[string] =
      ## Read refusals of write, through routine `koch hook path` calls.
      checkPathEditMoved(checkout, branch, path, base, tool, input).messages

    # Commit project and its lock on `main`, beside project that stays; move it with `git mv`.
    let
      root = repoTemp()
      scratch = createTempDir("delegations_", "_scratch")
      directory_from = "contributor/bangu/lojban_tagger"
      lock = DIRECTORY_TAGGER & "/atlas.lock"
      stayed = DIRECTORY_PARSER & "/atlas.lock"
      nimble = DIRECTORY_TAGGER & "/rictadni.nimble"
      branch = "curator/move-tagger"
      (name_from, name_to) = ("\"lojban_tagger.nimble\"", "\"rictadni.nimble\"")
    defer: removeDir(root)
    defer: removeDir(scratch)
    root.writeInto(directory_from & "/lojban_tagger.nimble", TEXT_NIMBLE)
    root.writeInto(
      directory_from & "/atlas.lock", lockWith(TEXT_NIMBLE).replace("\"teacher.nimble\"", name_from)
    )
    root.writeInto(DIRECTORY_PARSER & "/ricysoho.nimble", TEXT_NIMBLE)
    root.writeInto(
      stayed, lockWith(TEXT_NIMBLE).replace("\"teacher.nimble\"", "\"ricysoho.nimble\"")
    )
    discard root.git("add -A")
    discard root.git("commit -q -m 'build(rictadni): pin'")
    discard root.git("checkout -q -b " & branch)
    discard root.git("mv " & directory_from & " " & DIRECTORY_TAGGER)
    discard root.git("mv " & DIRECTORY_TAGGER & "/lojban_tagger.nimble " & nimble)
    let
      text = readFile(root / lock)
      edit_name = %*{"old_string": name_from, "new_string": name_to}
      edit_version = %*{"old_string": "0.1.0", "new_string": "0.2.0"}
      refusal = checkPathEdit(branch, lock).messages
    check refusal.len == 1  # scope alone refuses each write of lock

    # Pass name line from each write tool, with move staged.
    check refused(root, branch, lock, "Edit", edit_name).len == 0
    check refused(root, branch, lock, "Write", %*{"content": text.replace(name_from, name_to)})
      .len == 0
    check refused(root, branch, lock, "MultiEdit", %*{"edits": [edit_name]}).len == 0

    # Refuse each other write of that lock, as scope refuses it.
    for (tool, input) in [
      ("Edit", edit_version),  # other line
      ("Edit", %*{"old_string": name_from, "new_string": "\"gamma.nimble\""}),  # name of no folder
      ("MultiEdit", %*{"edits": [edit_name, edit_version]}),  # other line beside name line
      ("Write", %*{"content": text.replace(name_from, name_to) & "\n"}),  # line added
      ("Edit", %*{"old_string": name_to, "new_string": name_from}),  # text lacks it
      ("NotebookEdit", %*{"new_source": name_to}),  # tool names no text of file
    ]:
      check refused(root, branch, lock, tool, input) == refusal

    # Refuse lock that stayed, file other than lock, branch of other role, and git that fails.
    let refusal_stayed = checkPathEdit(branch, stayed).messages
    check refusal_stayed.len == 1
    check refused(root, branch, stayed, "Edit", %*{
      "old_string": "\"ricysoho.nimble\"", "new_string": name_to,
    }) == refusal_stayed
    check refused(root, branch, stayed, "Write", %*{"content": readFile(root / stayed)}) ==
      refusal_stayed  # its own text, one line from old text of moved lock
    check refused(root, branch, nimble, "Edit", edit_version) ==
      checkPathEdit(branch, nimble).messages
    check checkPathEdit(branch, nimble).anyIt(it.rule == "koch.contributor-files")
    for other in ["contributor/bangu/lojban_tagger/move", "curator/overseer/move"]:
      let refusal_other = checkPathEdit(other, lock).messages
      check refusal_other.len == 1
      check refused(root, other, lock, "Edit", edit_name) == refusal_other
    check refused(root, branch, lock, "Edit", edit_name, base = "origin/main") == refusal
    check refused(scratch, branch, lock, "Edit", edit_name) == refusal  # no repository

    # Pass name line once move is committed too.
    discard root.git("commit -q -m 'refactor(rictadni): move lojban_tagger here'")
    check refused(root, branch, lock, "Edit", edit_name).len == 0


  test "commit-msg reads branch that rebase rewrites, so reword passes on branch of grammar":
    # Case as found: reviewer of #1253 saw `git rebase -i` with `reword` run `commit-msg` on
    #     detached head.
    #   `findingsCommitBranch` refuses that head.
    #   Domain: branch, rebase stopped on it, and detached checkout with no rebase.
    let root = repoTemp()
    defer: removeDir(root)
    discard root.git("checkout -q -b curator/x")
    for name in ["one", "two"]:
      root.writeInto(name & ".md", name & "\n")
      discard root.git("add -A")
      discard root.git("commit -q -m 'docs(curator): add " & name & "'")
    check root.branchCommitting == "curator/x"  # on branch

    # Stop rebase on its first pick, as `reword` and `edit` do, with head detached.
    let (output, code) = execCmdEx(
      "GIT_SEQUENCE_EDITOR=" & quoteShell("sed -i 1s/^pick/edit/") & " git -C " &
        root.quoteShell & " -c user.name=Test -c user.email=test@example.invalid " &
        "rebase -q -i HEAD~1"
    )
    checkpoint output  # git says why, where rebase fails
    check code == 0 and root.git("rev-parse --abbrev-ref HEAD").strip == "HEAD"  # stopped
    check root.branchCommitting == "curator/x"  # branch that rebase rewrites
    check checkMessage(root.branchCommitting, "docs(curator): add two\n", [], [], []).len == 0
    let numbered = "docs(curator): add two\n\nThe rule of\n#795 holds it.\n# Comment of git\n#\n"
    check checkMessage(root.branchCommitting, numbered, [], [], []).filterIt(
      "got `#795 holds it.`" in it.brief
    ).len == 1  # line opening with number is body, and comment of git is none (#1440)
    discard root.git("rebase --abort")

    # Keep refusal on detached checkout that no rebase holds.
    discard root.git("checkout -q --detach")
    check root.branchCommitting == "HEAD"
    check checkMessage(root.branchCommitting, "docs(curator): add two\n", [], [], []).len == 1


  test "commit and push refusals name rest branch, and `main` only on `main` (#1248)":
    # Case as found: on rest branch `contributor/ronri/pga_visualiser`, refusal said "never commit
    #     to `main`".
    #   `commit-msg` of git let commit through.
    #   Domain: rest branch, branch outside grammar, detached checkout, `main`, and work branch.
    const rest = "contributor/ronri/pga_benchmark"
    let refused = checkBash(rest, "git commit -m x", false)
    check refused.len == 1 and refused[0].rule == "koch.commit-to-main"
    check refused.messages[0].contains("rest branch") and "`main`" notin refused.messages[0]
    check refused[0].help.contains("git branch -m " & rest & " " & rest & "/<name>")
    check checkBash(rest, "git push -u origin " & rest, false).len == 1
    let tool = checkBash("claude/x", "git commit -m x", false).messages
    check tool[0].contains("inside grammar") and "`main`" notin tool[0]
    check checkBash("HEAD", "git commit -m x", false).len == 1  # detached checkout

    # Hold same refusal in `commit-msg` of git, so harness without hooks of Claude Code holds it.
    for branch in [rest, "claude/x", "HEAD", "main"]:
      check checkMessage(branch, "chore(pga_benchmark): probe\n", [], [], [])
        .anyIt(it.rule == "koch.commit-to-main")
      check checkMessage(branch, "Merge branch 'main' into " & branch, [], [], [])
        .anyIt(it.rule == "koch.commit-to-main")  # merge too
    check checkMessage(BRANCH, "chore(pga_benchmark): probe\n", [], [], []).len == 0


  test "git commands read through shell operators and options":
    check commandsGit("git -c a=b push -u origin x && echo ok") == @[@["push", "-u", "origin", "x"]]
    check commandsGit("cd x; git commit -m 'a' | cat") == @[@["commit", "-m", "a"]]  # as shell
    check commandsGit("ls -la").len == 0


  test "git reads by path and in script of shell, and never in quoted text (#1525)":
    # Case as found: critic of #1525 saw `commandsGit` miss `/usr/bin/git commit` and
    #     `sh -c "git commit"`, so both passed `bash` of coordinator, which refuses git that writes.
    #   Domain: git by name and by path, script of each shell and flag, nested script, quoted text
    #       and heredoc that name git, `-C` and `cd` in script, each role that reads git.
    check commandsGit("/usr/bin/git commit -m x") == @[@["commit", "-m", "x"]]
    check commandsGit("sh -c \"git fetch && git push origin x\"") ==
      @[@["fetch"], @["push", "origin", "x"]]
    check commandsGit("bash -lc 'git -C /r commit -m \"a; b\"'") == @[@["commit", "-m", "a; b"]]
    check commandsGit("/bin/zsh -c \"sh -c 'git push'\"") == @[@["push"]]
    check commandsGit("env sh -c 'git push'") == @[@["push"]]
    check commandsGit("sh -c 'ls -la'").len == 0
    check commandsGit("grep -rn \"git push --force\" GUIDE.md").len == 0  # quoted text
    const message = "git commit -m \"$(cat <<'EOF'\nNever run git push --force\nEOF\n)\""
    check commandsGit(message).mapIt(it[0]) == @["commit"]  # heredoc in quotes names no git
    check checkBash(BRANCH, message, false).len == 0  # so no force push reads there

    # Refuse coordinator by path and in script, and pass script that reads.
    for writing in ["/usr/bin/git commit -m x", "sh -c 'git push'", "bash -c \"git reset --hard\""]:
      check checkBashCoordinator(writing).mapIt(it.rule) == @["koch.coordinator-act"]
    check checkBashCoordinator("sh -c 'git status && git log -1'").len == 0
    check checkBashCoordinator("grep -n \"git push\" GUIDE.md").len == 0

    # Read push of script as push of turn, and directory of git in script.
    check isTurnWriting([Call(name: "Bash", command: "bash -c 'git push -u origin x'")])
    check directoriesJudged("/usr/bin/git -C /other commit", "/work") == @["/other"]
    check directoriesJudged("bash -c \"git -C /other commit\"", "/work") == @["/other"]
    check directoriesJudged("sh -c 'cd /other && git push'", "/work") == @["/other"]
    check directoriesJudged("sh -c 'ls' && git push", "/work") == @["/work"]


  test "git reads in heredoc that shell runs, and in text of `eval`, `su` and `watch`":
    # Case as found: critic of hooks of coordinator saw reader of shell words miss git that shell
    #     runs from heredoc or from argument, which reader of plain text before it read.
    #   Domain: heredoc fed to shell, by pipe and by flag; heredoc no shell runs; `eval`, `su`,
    #       `watch`; flag with value before `-c`.
    for forced in [
      "bash <<'EOF'\ngit push --force origin x\nEOF\n",
      "cat <<EOF | sh\ngit push --force origin x\nEOF",
      "bash -s <<-EOF\n\tgit push --force origin x\n\tEOF\n",
      "eval 'git push --force origin x'",
      "su -c 'git push --force origin x' user",
      "su user -c 'git push --force origin x'",
      "watch -n 5 'git push --force origin x'",
      "bash -o pipefail -c 'git push --force origin x'",
    ]:
      check commandsGit(forced) == @[@["push", "--force", "origin", "x"]]
      check checkBash(BRANCH, forced, true).anyIt(it.rule == "koch.history-rewrite")
      check checkBashCoordinator(forced).mapIt(it.rule) == @["koch.coordinator-act"]
    check commandsGit("cat > x.md <<'EOF'\ngit push --force\nEOF\n").len == 0  # file, no shell
    check directoriesJudged("bash <<'EOF'\ngit -C /other push\nEOF\n", "/work") == @["/other"]


  test "commit is judged by checkout it acts in, past read of git in other checkout before it":
    # Case as found: reviewer of #1539 saw `N="$(git -C <other> rev-parse HEAD)"; git commit`
    #     judged by branch of other checkout, so commit of work branch read as commit to `main`.
    #   Domain: read before commit and push, in quoted substitution, backtick and command of its
    #       own; `cd` around it; two commits; read alone; flags of git that take value.
    for reading in [
      "N=\"$(git -C /other rev-parse HEAD)\"; ", "N=\"`git -C /other rev-parse HEAD`\" && ",
      "git -C /other fetch -q; ", "sh -c 'cd /other && git log'; ",
    ]:
      for writing in ["git commit -m \"$N\"", "git push -u origin x", "git rebase x"]:
        check directoriesJudged(reading & writing, "/work") == @["/work"]
        check directoriesJudged("cd /tree && " & reading & writing, "/work") == @["/tree"]
    check directoriesJudged("git -C /other log && git status", "/work").len == 0  # read alone
    check commandsGitIn("git -C /a commit; cd /b && git -C c commit; git log", "/work")
      .mapIt((it.arguments[0], it.directory)) ==
      @[("commit", "/a"), ("commit", "/b/c"), ("log", "/b")]  # each in its own directory
    for flag in ["--git-dir /x/.git", "--work-tree /x", "--namespace n", "-c a=b"]:
      check commandsGit("git " & flag & " commit -m x") == @[@["commit", "-m", "x"]]
      check checkBash("main", "git " & flag & " commit -m x", false).len == 1  # commit still read


  test "git reads after `$'` quote and quoted substitution, and in here-string and backtick":
    # Case as found: reviewer of #1539 saw `$'it\'s'` and quoted `$(` around heredoc with `"`
    #     hide later forced push, which reader of plain text before it refused.
    #   It also saw here-string of shell and backtick span run git unread.
    #   Domain: escaped quote in `$'`, `"` in heredoc of quoted substitution, quoted substitution,
    #       here-string of shell and of other command, backtick bare and in quotes.
    for forced in [
      "git commit -m $'it\\'s'; git push --force origin x",
      "git commit -m \"$(cat <<'EOF'\nfix: 5\" screen\nEOF\n)\" && git push --force origin x",
    ]:
      check commandsGit(forced).filterIt(it[0] == "push") == @[@["push", "--force", "origin", "x"]]
      check checkBash(BRANCH, forced, true).anyIt(it.rule == "koch.history-rewrite")
    check commandsGit("git commit -m $'it\\'s'") == @[@["commit", "-m", "it's"]]
    for forced in [
      "echo \"$(git push --force origin x)\"",
      "bash <<< 'git push --force origin x'",
      "x=`git push --force origin x`",
      "echo \"`git push --force origin x`\"",
    ]:
      check commandsGit(forced) == @[@["push", "--force", "origin", "x"]]
      check checkBashCoordinator(forced).mapIt(it.rule) == @["koch.coordinator-act"]
    check commandsGit("grep -c x <<< 'git push --force'").len == 0  # here-string no shell runs


  test "git reads after quoted substitution that holds comment with quote or parenthesis":
    # Case as found: reviewer of #1539 saw apostrophe of comment in `"$( )"` hide forced push.
    #   Domain: comment after each character that opens word, with quote or `)` in it, and `#`
    #       inside word, which opens no comment.
    for comment in ["ls # don't", "ls;# say \"no", "# never) mind", "(# it's\nls)", "echo a#b"]:
      let forced = "echo \"$(" & comment & "\n)\"; git push --force origin x"
      checkpoint forced
      check commandsGit(forced) == @[@["push", "--force", "origin", "x"]]
      check checkBash(BRANCH, forced, true).anyIt(it.rule == "koch.history-rewrite")


  test "shell text whose span stays open, or whose stream goes to other one, reads to its end":
    # Domain: each opening of span as last characters of text, alone and after words.
    for opening in ["\"$(", "`", "\"`", "$(", "\"", "'", "$'", "<<", "<<<"]:
      for before in ["", "git status; echo "]:
        checkpoint before & opening
        check commandsGit(before & opening).len == int(before.len > 0)
    check commandsGit("git log 2>&1 | head") == @[@["log", "2>&1"]]
    check commandsGit("git log >&2; git status") == @[@["log", ">&2"], @["status"]]
    check commandsGit("git log & git status && git diff") == @[@["log"], @["status"], @["diff"]]


  test "bash refusals":
    check checkBash("main", "git commit -m x", false).messages[0].contains("never commit to `main`")
    check checkBash("main", "git commit -m x", false)[0].rule == "koch.commit-to-main"
    check checkBash("claude/tool-named", "git push -u origin claude/tool-named", false).len == 1
    check checkBash(BRANCH, "git push -u origin " & BRANCH, false).len == 0
    check checkBash(BRANCH, "git push --force", false).messages[0].contains("XI.2")
    check checkBash(BRANCH, "git push --force", false)[0].rule == "koch.history-rewrite"
    check checkBash(BRANCH, "git push -f origin x", false).len == 1
    check checkBash(BRANCH, "git push --no-verify -u origin x", false).messages[0].contains(
      "duty 3",
    )  # pre-push hook skipped
    check checkBash(BRANCH, "git push --no-verify -u origin x", false)[0].rule == "koch.push-verify"
    check checkBash(BRANCH, "git commit --no-verify -m x", false).len == 0  # push alone
    check checkBash(BRANCH, "git commit --amend --no-edit", true).len == 1  # pushed head
    check checkBash(BRANCH, "git commit --amend --no-edit", false).len == 0  # local head
    check checkBash(BRANCH, "git rebase origin/main", true).len == 1
    check checkBash(BRANCH, "git status", true).len == 0


  test "coordinator writes no file, git, subagent, commit or push (#1525)":
    # Coordinator writes no file, and its branch `coordinator` takes no commit (COORDINATOR.md,
    #     What you may do).
    #   Domain: write, each git command that reads, each form that writes, and subagent.
    #     Fast-forward of branch to `origin/main` passes, and detach leaves branch, so it is
    #         refused (row 27 of corrections of #1525).
    check checkPathCoordinator("README.md").mapIt(it.rule) == @["koch.coordinator-act"]
    for reading in [
      "git status", "git log --oneline -3", "git fetch -q origin main",
      "git -C /x diff origin/main", "git merge --ff-only origin/main",
      "git merge -q --ff-only origin/main", "git branch", "git branch -a",
      "git branch -r --contains abc", "git branch --list 'curator/*'", "git branch --show-current",
      "git branch --format=%(refname) --merged main", "git tag", "git tag -l v1",
      "git config --get core.hooksPath", "git config core.hooksPath", "git config get user.name",
      "git config --list", "git remote", "git remote -v", "git remote get-url origin",
      "git worktree list", "git stash list", "git reflog", "git reflog show HEAD",
      "git merge-tree --write-tree a b", "git show HEAD:koch.nim | head", "git ls-remote origin",
      "git hash-object -t tree /dev/null",  # as `/triage` tests merge with no driver
      "git --attr-source=$(git hash-object -t tree /dev/null) merge-tree --write-tree a b",
      "git --git-dir .git log -1", "git diff --output-indicator-new=+ HEAD",
      "ls -la", "cd /x && git rev-parse HEAD",
    ]:
      check checkBashCoordinator(reading).len == 0
    for writing in [
      "git commit -m x", "git push -u origin x", "git checkout -b curator/x",
      "git switch curator/x", "git switch --detach HEAD~1", "git switch -c x",
      "git switch --detach origin/main", "git switch -C coordinator origin/main",
      "git merge --ff-only", "git merge --ff-only origin/curator/x", "git merge --ff origin/main",
      "git fetch origin main:main", "git fetch --set-upstream origin main",
      "git branch curator/x", "git branch -d x", "git branch -m a b",
      "git branch -u origin/main", "git tag v1", "git tag -a v1 -m x", "git tag -d v1",
      "git config user.name x", "git config set user.name x", "git config --unset x",
      "git config --add x y", "git remote add o u", "git worktree add ../x", "git stash",
      "git stash pop", "git reflog expire --all", "git reset --hard", "git restore x", "git add -A",
      "git rm x", "git merge origin/main", "git rebase origin/main", "git pull", "git clean -fd",
      "git cherry-pick a", "git revert a", "git update-ref refs/heads/x HEAD", "git gc",
      "git apply p.diff", "git mv a b", "git notes add -m x", "ls && git checkout -- x",
      "git log --output=README.md -1", "git diff --output README.md HEAD~1", "git show --outpu=x",
      "git branch --edit-desc", "git branch --mov a b", "git tag --del v1", "git config --uns x",
      "git fetch --refmap='+refs/heads/*:refs/heads/*' origin main", "git hash-object -w README.md",
    ]:
      let refused = checkBashCoordinator(writing)
      check refused.len == 1 and refused[0].rule == "koch.coordinator-act"
    check checkBashCoordinator("git status && git commit -m x && git push").len == 2

    # Refuse each subagent, one for tool coordinator lacks too (row 1 of corrections of #1525).
    for kind in ["builder", "web-fetch", "general-purpose"]:
      check checkAgentCoordinator(%*{"subagent_type": kind}).messages[0]
        .endsWith("got `" & kind & "`")


  test "branch `coordinator` takes no commit or push, and each refusal names `/refresh`":
    # Row 27 of corrections of #1525: clone of coordinator rests on branch `coordinator`.
    #   Coordinator that commits or pushes did not follow charter, so refusal names `/refresh`.
    #   Domain: `bash` of coordinator, `bash` of other role in its checkout, `commit-msg`, and
    #       each other branch that takes no commit, whose remedy names no `/refresh`.
    #     Dispatch test drives `pre-push` through hook file.
    const note = "chore(curator): note\n"
    let refusals = checkBashCoordinator("git commit -m x") &
      checkBashCoordinator("git push -u origin coordinator") &
      checkBash(COORDINATOR, "git commit -m x", false) & checkBash(COORDINATOR, "git push", false) &
      checkMessage(COORDINATOR, note, [], [], [])
    check refusals.len == 5
    for refused in refusals:
      check refused.rule == "koch.coordinator-act" and "`/refresh`" in refused.help
    for branch in ["main", "curator", "curator/overseer", "claude/x", "HEAD"]:
      let refused = checkMessage(branch, note, [], [], [])
      check refused.len == 1 and "/refresh" notin refused[0].help
    check "/refresh" notin checkBashCoordinator("git checkout -b x")[0].help  # write, no commit


  test "coordinator posts as itself, and opens, merges, closes and relabels nothing (#1525)":
    # Coordinator opens no pull request, closes nothing, and removes no label but `architect`.
    #   Domain: role line, each tool and `gh` form of each act, labels added and removed, and
    #       each form that passes.
    const
      opening = "**Role:** coordinator\n\nThe brief of the gap list.\n"
      comment = "mcp__github__add_issue_comment"
    check checkBody(comment, COORDINATOR, "", opening, [], false).len == 0
    check checkBody(comment, COORDINATOR, "", ROLE & "\n\nText.\n", [], false)
      .mapIt(it.rule) == @["koch.post-role"]
    check checkBody(comment, "HEAD", "", "Text.\n", [], false).len == 0  # no role, nothing asked

    # Refuse each act of tool, and pass post, label-free update and open state.
    for (tool, input) in [
      ("mcp__github__create_pull_request", %*{"title": "x", "body": opening}),
      ("mcp__github__merge_pull_request", %*{"pullNumber": 5}),
      ("mcp__github__issue_write", %*{"method": "update", "issue_number": 5, "state": "closed"}),
      ("mcp__github__issue_write", %*{"method": "update", "labels": ["curator"]}),
      ("mcp__github__update_issue", %*{"issue_number": 5, "state": "CLOSED"}),
      ("mcp__github__update_pull_request", %*{"pullNumber": 5, "state": "closed"}),
      ("mcp__github__update_pull_request", %*{"pullNumber": 5, "draft": true}),
      ("mcp__github__update_pull_request", %*{"pullNumber": 5, "base": "x"}),
      ("mcp__github__pull_request_review_write", %*{"method": "create", "event": "APPROVE"}),
      ("mcp__github__pull_request_review_write", %*{"event": "request_changes"}),
      ("mcp__github__enable_pr_auto_merge", %*{"pullNumber": 5}),
      ("mcp__github__label_write", %*{"method": "delete", "name": "curator"}),
      ("mcp__github__create_branch", %*{"branch": "x"}),
      ("mcp__github__update_pull_request_branch", %*{"pullNumber": 5}),
      ("mcp__github__actions_run_trigger", %*{"method": "run_workflow"}),
      ("mcp__github__push_files", %*{"branch": "x"}),
      ("mcp__github__tool_of_later_server", %*{}),  # closed list, so unknown write is refused
    ]:
      check checkToolCoordinator(tool, input).mapIt(it.rule) == @["koch.coordinator-act"]
    for (tool, input) in [
      (comment, %*{"body": opening}),
      ("mcp__github__issue_write", %*{"method": "create", "labels": ["curator"], "body": opening}),
      ("mcp__github__issue_write", %*{"method": "update", "state": "open"}),
      ("mcp__github__sub_issue_write", %*{"method": "add"}),
      ("mcp__github__pull_request_review_write", %*{"method": "create", "event": "COMMENT"}),
      ("mcp__github__list_issues", %*{}), ("mcp__github__get_job_logs", %*{}),
      ("mcp__github__search_code", %*{}), ("mcp__github__pull_request_read", %*{}),
      ("mcp__github__actions_list", %*{}), ("mcp__github__actions_get", %*{}),
    ]:
      check checkToolCoordinator(tool, input).len == 0

    # Refuse each act of `gh api`, `gh pr` and `gh issue`, and pass what coordinator may do.
    const repo = "gh api repos/o/r/"
    for command in [
      repo & "pulls -f title=x -f head=a -f base=main", repo & "pulls/5/merge -X PUT",
      repo & "issues/5 -X PATCH -f state=closed", repo & "pulls/5 -X PATCH -f state=closed",
      repo & "issues/5 -X PATCH -f 'labels[]=curator'", repo & "issues/5/labels -X PUT",
      repo & "issues/5/labels -X DELETE", repo & "issues/5/labels/curator -X DELETE",
      repo & "issues/5/labels/contributor%2Fronri%2Fpga_benchmark -X DELETE",
      repo & "issues/5/labels -f 'labels[]=coordinator'", "gh pr create --fill",
      "gh pr merge 5 --squash", "gh issue close 5", "gh pr close 5",
      "gh issue edit 5 --remove-label curator", "gh issue edit 5 --remove-label=architect,curator",
      "gh issue edit 5 --add-label coordinator", "cd /x && gh pr edit 5 --remove-label curator",
    ]:
      check checkPostsCoordinator(command, "").mapIt(it.rule) == @["koch.coordinator-act"]
    for command in [
      repo & "issues/5/labels -f 'labels[]=architect'",
      repo & "issues/5/labels/architect -X DELETE", repo & "issues/5/comments -F body=@x.md",
      repo & "issues -f title=x -F body=@x.md",
      repo & "issues/5 -X PATCH -f state=open", "gh issue edit 5 --remove-label architect",
      "gh issue edit 5 --add-label architect", "gh issue list -l architect", "gh pr view 5",
    ]:
      check checkPostsCoordinator(command, "").len == 0

    # Read state and labels of `--input` JSON, as `gh api` sends them.
    let directory = createTempDir("delegations_", "_input")
    defer: removeDir(directory)
    writeFile(directory / "close.json", $(%*{"state": "closed"}))
    writeFile(directory / "open.json", $(%*{"state": "open"}))
    check checkPostsCoordinator(repo & "issues/5 -X PATCH --input close.json", directory).len == 1
    check checkPostsCoordinator(repo & "issues/5 -X PATCH --input open.json", directory).len == 0


  test "coordinator writes on GitHub only issues, their comments and labels, by closed list":
    # Case as found: reviewer of #1539 saw writes outside `issues` and `pulls` pass `bash`.
    #   They merge branch, write ref or file, run mutation, or delete label everywhere.
    #   It also saw `gh pr checkout`, `gh label delete`, `gh issue delete` and `transfer` pass.
    #   It saw `-R` before noun hide merge.
    #   Domain: each such endpoint and verb, flag of repository at each place, and reads.
    const repo = "gh api repos/o/r/"
    for command in [
      repo & "merges -f base=main -f head=x", repo & "git/refs/heads/main -X PATCH -f sha=a",
      repo & "git/refs/heads/x -X DELETE", repo & "contents/README.md -X PUT -f message=x",
      repo & "labels/curator -X DELETE", "gh api graphql -f query='mutation { x }'",
      repo & "pulls/5/reviews -f event=APPROVE", "gh pr checkout 5", "gh pr ready 5",
      "gh pr review 5 --approve", "gh label delete curator --yes", "gh issue delete 12",
      "gh issue transfer 12 o/other", "gh pr -R o/r merge 12", "gh --repo o/r pr merge 12",
      "gh pr merge --repo=o/r 12", "gh release create v1", "gh repo delete o/r --yes",
      "gh pr edit 5 --title x", "gh pr edit 5 --base x", "gh pr edit 5 --add-reviewer x",
      "gh pr edit 5 --add-label architect --body=x", "gh pr edit 5 -t x",
    ]:
      checkpoint command
      check "koch.coordinator-act" in checkPostsCoordinator(command, "").mapIt(it.rule)
    for command in [
      repo & "issues -f title=x -F body=@x.md", repo & "issues/5/comments -F body=@x.md",
      repo & "issues/comments/9 -X PATCH -F body=@x.md", repo & "pulls/5",
      repo & "labels", "gh label list", "gh pr -R o/r view 5", "gh pr checks 5",
      "gh pr diff 5", "gh run view 7 --log", "gh issue reopen 5", "gh search issues x",
      "gh pr -R o/r edit 5 --add-label architect --remove-label=architect", "gh --version",
      "gh help pr", "gh pr --help", "gh pr", "gh", "grep -rn gh docs",  # reads that write nothing
    ]:
      checkpoint command
      check checkPostsCoordinator(command, "").len == 0


  test "coordinator posts through `gh issue` and `gh pr` as itself, and merges by no auto-merge":
    # Case as found: critic of #1525 saw these pass `bash` of coordinator, though COORDINATOR.md,
    #     Hooks, says `bash` holds each post:
    #   `gh issue comment`, `gh issue create` and `gh pr comment` with no role line.
    #   `gh issue create` with label `coordinator`.
    #   `gh api -X PUT` on `pulls/N/ccr/auto_merge`, which merges.
    #   `gh api` close with no `-X`, which `gh` sends as POST, and GitHub reads as PATCH.
    #   Domain: each verb of `gh` that posts, each form and source of body, title and labels of
    #       issue, each method on auto-merge, and POST on one item and on its comments.
    let directory = createTempDir("delegations_", "_gh")
    defer: removeDir(directory)
    writeFile(directory / "ok.md", "**Role:** coordinator\n\nThe brief of the gap list.\n")
    writeFile(directory / "bare.md", "The brief of the gap list.\n")
    template rules(command: string): seq[string] =
      ## Name rule of each finding of command of coordinator, its files read in `directory`.
      checkPostsCoordinator(command, directory).mapIt(it.rule)

    # Hold role line of each post of `gh issue` and `gh pr`, from each source of body.
    for command in [
      "gh issue comment 5 --body 'The brief of the gap list.'",
      "gh issue comment 5 -b 'The brief of the gap list.'", "gh pr comment 5 --body='The brief.'",
      "gh issue comment 5 --body-file bare.md", "gh pr comment 5 -F bare.md",
      "gh issue edit 5 --body-file bare.md", "gh pr review 5 --comment -b 'The brief.'",
      "gh issue create -t 'Read the gap list' -F bare.md -l curator",
    ]:
      check rules(command) == @["koch.post-role"]
    check "koch.post-role" in rules("gh pr edit 5 --body-file bare.md")
    for command in [
      "gh issue comment 5 --body-file ok.md", "cd " & directory & " && gh pr comment 5 -F ok.md",
      "gh issue create --title 'Read the gap list' --body-file ok.md --label curator",
      "gh issue create -t 'Read the gap list' -F ok.md -l architect,curator",
      "gh issue comment 5",  # no body, so `gh` posts none outside terminal
    ]:
      check rules(command).len == 0

    # Hold title and label of issue, and body hook cannot read before command runs.
    check rules("gh issue create -t 'Read the gap list' -F ok.md -l coordinator") ==
      @["koch.issue-label"]
    check rules("gh issue create -t 'Read the gap list' -F ok.md") == @["koch.issue-label"]
    check rules("gh issue create -t 'fix(overseer): read' -F ok.md -l curator") ==
      @["koch.issue-title"]
    for command in [
      "gh issue comment 5 --body \"$TEXT\"", "gh issue comment 5 --body-file -",
      "gh issue comment 5 -F missing.md",
    ]:
      check rules(command) == @["koch.post-body"]

    # Refuse auto-merge, and close or relabel through POST on one item, which GitHub reads as PATCH.
    const repo = "gh api repos/o/r/"
    for command in [
      repo & "pulls/5/ccr/auto_merge -X PUT", repo & "pulls/5/ccr/auto_merge --method=put",
      repo & "issues/5 -f state=closed", repo & "pulls/5 -f state=closed",
      repo & "issues/5 -f 'labels[]=curator'",
    ]:
      check rules(command) == @["koch.coordinator-act"]
    for command in [
      repo & "pulls/5/ccr/auto_merge -X DELETE", repo & "issues/5 -f state=open",
      repo & "issues/5/comments -F body=@ok.md", repo & "issues/5 -F body=@ok.md",
    ]:
      check rules(command).len == 0
    check rules(repo & "issues/5 -F body=@bare.md") == @["koch.post-role"]  # edit of body


  test "comment that asks names role it asks, and coordinator sends its own (row 76 of #1525)":
    # Domain: comment and its edit, issue, pull request and comment on line of diff; delegate and
    #     coordinator.
    const words = "\n\nPlease say here whether this fits you.\n"
    for (tool, count) in {
      "mcp__github__add_issue_comment": 1, "mcp__github__update_issue_comment": 1,
      "mcp__github__issue_write": 0, "mcp__github__add_comment_to_pending_review": 0,
    }:
      let found = checkBody(tool, BRANCH, "", ROLE & words, [], false)
      check found.countIt(it.rule == "koch.post-asks") == count
    const comment = "mcp__github__add_issue_comment"
    for (asked, count) in {"curator/teacher": 0, ROLE["**Role:** ".len .. ^1]: 1}:  # own role
      let found = checkBody(
        comment, BRANCH, "", ROLE & "\n\n**Asks:** " & asked & words, [], false
      )
      check found.countIt(it.rule == "koch.post-asks") == count and found.len == count
    check checkBody(comment, COORDINATOR, "", "**Role:** coordinator" & words, [], false).len == 0


  test "coordinator starts session of project with its issue, and sends after comment (#1525)":
    # Rows 1 and 2 of corrections of #1525, `send` of its final text, and ruling `#1525D2 a`.
    #   Domain: title of each role, none and own; brief with and without issue; message with
    #       comment, decision, or neither; tool of other name.
    const
      session = "mcp__claude-code-remote__create_session"
      message = "mcp__claude-code-remote__send_message"
      issue = "Brief on https://github.com/mraxilus/delegations/issues/1525 for this work."
      comment = "https://github.com/mraxilus/delegations/issues/1525#issuecomment-7871585478"
    for title in ["curator: fix(overseer): read the role line", "curator/assayer: feat(assayer): x",
        "contributor/ronri/pga_benchmark: feat(pga_benchmark): add gap list"]:
      check checkSendCoordinator(session, %*{"title": title, "prompt": issue}).len == 0
    for title in ["coordinator: read the threads", "reviewer: read #1536", "fix(overseer): x", ""]:
      check checkSendCoordinator(session, %*{"title": title, "prompt": issue})
        .mapIt(it.rule) == @["koch.coordinator-send"]
    for prompt in ["Do the work of #1525.", "See https://github.com/o/r/pull/5.", ""]:
      check checkSendCoordinator(session, %*{"title": "curator: x", "prompt": prompt}).len == 1
    for text in ["Stop now, as " & comment & " says.", "#1525D2 a, at 17:33 UTC.",
        "Explain D4 of your sign-off.", "As https://github.com/o/r/pull/5#issuecomment-1 asks."]:
      check checkSendCoordinator(message, %*{"message": text}).len == 0
    for text in ["Stop now.", "See https://github.com/o/r/issues/5.", "",
        "Stop, as https://github.com/o/r/issues/5#issuecomment- says."]:  # no id of comment
      check checkSendCoordinator(message, %*{"message": text}).len == 1
    check checkSendCoordinator("mcp__claude-code-remote__send_later", %*{"message": "x"}).len == 0


  test "wake of next read lies between 1 min and 2 weeks away, unless person asked for it":
    # Ruling on timing of `/poll` of #1525: gap between two reads is 1 min to 2 weeks.
    #   Domain: each bound and one past it, time of RFC 3339 and of named zone, wake person
    #       asked for, and tool of other name.
    const wake = "mcp__claude-code-remote__send_later"
    let now = "2026-12-19T18:00:00Z".parse("yyyy-MM-dd'T'HH:mm:ss'Z'", utc()).toTime
    for minutes in [1, 9, 20160]:
      check checkWake(wake, %*{"delay_minutes": minutes}, now).len == 0
    for minutes in [0, -5, 20161]:
      check checkWake(wake, %*{"delay_minutes": minutes}, now).mapIt(it.rule) == @["koch.poll-gap"]
    check checkWake(wake, %*{"at": "2026-12-19T18:30:00Z"}, now).len == 0
    check checkWake(wake, %*{"at": "2027-01-05T18:00:00Z"}, now).len == 1  # 17 days
    check checkWake(wake, %*{"at": "2026-12-19T19:30:00+01:00"}, now).len == 0  # 30 min
    check checkWake(wake, %*{"at": "2027-02-01T09:00:00[Europe/Berlin]"}, now).len == 0  # unread
    check checkWake(wake, %*{"delay_minutes": 40000, "initiation": "human_request"}, now).len == 0
    check checkWake("mcp__x__send_message", %*{"delay_minutes": 0}, now).len == 0


  test "wake of one-shot trigger, and time with fraction of second, read as any other wake":
    # Case as found: critic of #1525 saw `checkWake` read `send_later` alone.
    #   So wake that `create_trigger` arms with `run_once_at` passed unread.
    #   And time with fraction of second, which RFC 3339 allows, did not parse, so it passed too.
    #   Domain: trigger inside bounds and past each, recurring, fresh session, other session, and
    #       person asked for it; fraction of each length, after `Z` and before offset.
    const
      wake = "mcp__claude-code-remote__send_later"
      trigger = "mcp__claude-code-remote__create_trigger"
      far = "2027-01-05T18:00:00Z"  # 17 days past now
    let now = "2026-12-19T18:00:00Z".parse("yyyy-MM-dd'T'HH:mm:ss'Z'", utc()).toTime
    check checkWake(trigger, %*{"run_once_at": "2026-12-19T18:30:00Z"}, now).len == 0
    check checkWake(trigger, %*{"run_once_at": far}, now).mapIt(it.rule) == @["koch.poll-gap"]
    check checkWake(trigger, %*{"run_once_at": "2026-12-19T18:00:30Z"}, now).len == 1  # 0 min
    check checkWake(trigger, %*{"cron_expression": "0 * * * *"}, now).len == 0  # no one read
    for input in [
      %*{"run_once_at": far, "create_new_session_on_fire": true},
      %*{"run_once_at": far, "persistent_session_id": "session_x"},
      %*{"run_once_at": far, "initiation": "human_request"},
    ]:
      check checkWake(trigger, input, now).len == 0  # wakes no read of this session

    # Read fraction of second, which wake truncates.
    for at in [
      "2027-01-05T18:00:00.5Z", "2027-01-05T18:00:00.250Z", "2027-01-05T19:00:00.123456+01:00",
    ]:
      check checkWake(wake, %*{"at": at}, now).len == 1
      check checkWake(trigger, %*{"run_once_at": at}, now).len == 1
    check checkWake(wake, %*{"at": "2026-12-19T18:30:00.999Z"}, now).len == 0


  test "write without body is no post, so label-only update passes unread":
    check isPost("mcp__github__issue_write", has_body = true)
    check not isPost("mcp__github__issue_write", has_body = false)  # labels alone
    check not isPost("mcp__github__update_pull_request", has_body = false)  # draft toggle
    check not isPost("Read", has_body = true)  # not GitHub write tool


  test "post neither asks for footer nor refuses one, as Architect ruled on #845":
    # Each form passes: none, plain, proxy's, both as body of #574 held them, and one above text.
    const
      plain = "_Generated by [Claude Code](https://claude.ai/code)_"
      session = "_Generated by [Claude Code](https://claude.ai/code/session_" &
          "01PDwEo3G1FGkHxFcUV8WBMt)_"
    for body in [
      ROLE & "\n\nText.\n",
      ROLE & "\n\nText.\n\n---\n" & plain & "\n",
      ROLE & "\n\nText.\n\n---\n" & session & "\n",
      ROLE & "\n\nText.\n\n---\n" & session & "\n\n\n---\n" & plain & "\n",
      ROLE & "\n\n" & session & "\n\nText.\n",
    ]:
      for tool in ["mcp__github__add_issue_comment", "mcp__github__issue_write"]:
        check checkBody(tool, BRANCH, "", body, [], false).len == 0


  test "body holds role line, English and issue shape":
    const foot = "\n\n---\n_Generated by [Claude Code](https://claude.ai/code)_"
    let good = ROLE & "\n\nOne short claim.\n" & foot
    check checkBody("mcp__github__add_issue_comment", BRANCH, "", good, [], false).len == 0
    let coordinator = "**Role:** coordinator\n\nOne short claim.\n" & foot
    check checkBody("mcp__github__add_issue_comment", "main", "", coordinator, [], false)
      .len == 0  # `main` names no role, so no role line is compared
    let no_role = "Hello.\n" & foot
    check checkBody("mcp__github__add_issue_comment", BRANCH, "", no_role, [], false)
      .messages[0] == "post must open with `" & ROLE & "`; got `Hello.`; expect `" & ROLE & "`"
    let noted = "<!-- note -->\n" & ROLE & "\n\nOne short claim.\n"
    check checkBody("mcp__github__add_issue_comment", BRANCH, "", noted, [], false).messages ==
      @["post must open with `" & ROLE & "`; got `<!-- note -->` above `" & ROLE & "`; expect `" &
        ROLE & "`"]
    check checkBody("mcp__github__add_issue_comment", BRANCH, "", noted, [], false)[0].rule ==
      "koch.post-role"
    let long = ROLE & "\n\n" & "word ".repeat(26).strip & ".\n" & foot
    check checkBody("mcp__github__add_issue_comment", BRANCH, "", long, [], false)
      .messages.anyIt("25 words" in it)
    let issue = checkBody(
      "mcp__github__issue_write",
      BRANCH,
      "fix(x): do thing",
      good,
      ["bug"],
      true,
    ).messages
    check issue.anyIt("claim" in it) and issue.anyIt("role label" in it)
    check checkBody("mcp__github__issue_write", BRANCH, "fix(x): do thing", good, ["bug"], true)
      .mapIt(it.rule) == @["koch.issue-title", "koch.issue-label"]
    check checkBody("mcp__github__issue_write", BRANCH, "A claim", good, ["curator"], true).len == 0
    # Case as found: two issues of one project opened as `ricysoho: put …`, which ledger named.
    for (title, count) in {
      "ricysoho: put the error right": 1, "pga_visualiser: draw it": 1, "fix: read it": 1,
      "fix(x)!: Do thing.": 1, "rga3: draw it": 1, "fix(): x": 1, "fix(a)(b): x": 0,
      "fix (x): do thing": 0, "Rework the camera: it turns": 0,
      "N26: JS: a call runs twice": 0, "koch:fix writes wrongly": 0, "read(it": 0, ": x": 0,
    }:
      checkpoint title
      check checkBody("mcp__github__issue_write", BRANCH, title, good, ["curator"], true)
        .mapIt(it.rule) == newSeqWith(count, "koch.issue-title")
    check checkBody("mcp__github__issue_write", BRANCH, "Any title", good, ["curator"], false)
      .len == 0  # update reads neither title nor labels
    check checkBody("mcp__github__issue_write", BRANCH, "A claim", good, ["coordinator"], true)
      .messages.anyIt("never `coordinator`" in it)  # brief carries label of role it starts
    check checkBody(
      "mcp__github__issue_write",
      BRANCH,
      "A claim",
      good,
      ["curator", "coordinator"],
      true,
    ).messages.anyIt("never `coordinator`" in it)  # no item is coordinator's
    check checkBody(
      "mcp__github__issue_write",
      BRANCH,
      "A claim",
      good,
      ["curator", "architect"],
      true,
    ).len == 0  # queue label beside role label


  test "pull request body takes form of template on each create and each update (#845)":
    # `check-role` reads body at each event, so hook reads each update too (review of #845).
    let
      form = bodyPull(ROLE)
      old = ROLE & "\n\n## Intent\n\nX.\n\n## Scope\n\n- a\n\n## Verification\n\nGreen.\n\n" &
        "## Record\n\n- a\n\n## Notes\n\nNone.\n"  # template before #845
    for tool in TOOLS_PULL:
      let
        is_create = tool == "mcp__github__create_pull_request"
        fixes = form.replace("One point.", "It fixes #12.")
      check checkBody(tool, BRANCH, TITLE_PULL, form, [], is_create).len == 0
      check checkBody(tool, BRANCH, TITLE_PULL, old, [], is_create).messages
        .mapIt(it.startsWith("pull request body holds `## What`")) == @[true]
      check checkBody(tool, BRANCH, TITLE_PULL, fixes, [], is_create)
        .messages.mapIt(it.startsWith("body holds closing keyword")) == @[true]
      check checkBody(tool, BRANCH, TITLE_PULL, fixes, [], is_create)
        .mapIt(it.rule) == @["koch.closing-keyword"]


  test "title of pull request is held before call, on create, update and rename":
    # Merge commit takes title as subject, and `check-role` read it only after post.
    let
      form = bodyPull(ROLE)
      faults = {
        TITLE_WIDE: "koch.title-width",
        "Knoller leaves every file valid": "koch.pull-request-title",
        "docs(curator): say what fixes #12": "koch.closing-keyword",
      }
    for tool in TOOLS_PULL:
      check checkTitlePull(tool, TITLE_PULL).len == 0
      for (title, rule) in faults:
        check checkBody(tool, BRANCH, title, form, [], is_create = true).mapIt(it.rule) == @[rule]
        check checkTitlePull(tool, title).mapIt(it.rule) == @[rule]  # rename, with no body
      check checkBody(tool, BRANCH, "", form, [], is_create = false).len == 0  # title stands
      check checkTitlePull(tool, "").len == 0
    check checkTitlePull("mcp__github__issue_write", TITLE_WIDE).len == 0  # title of issue is claim


  test "title of pull request is held in `gh api` call, whatever source gives it":
    let directory = createTempDir("delegations_", "_titles")
    defer: removeDir(directory)
    directory.writeInto("body.md", bodyPull(ROLE))
    let
      create = "gh api repos/o/r/pulls -f head=curator/x -f base=main -F body=@body.md -f title="
      rename = "gh api -X PATCH repos/o/r/pulls/7 -f title="
    for call in [create, rename]:
      check checkPosts(BRANCH, call & TITLE_PULL.quoteShell, directory).len == 0
      check checkPosts(BRANCH, call & TITLE_WIDE.quoteShell, directory).mapIt(it.rule) ==
        @["koch.title-width"]
      check checkPosts(BRANCH, call & "\"$TITLE\"", directory).mapIt(it.rule) ==
        @["koch.post-body"]  # shell alone knows title
    directory.writeInto("title.json", $(%*{"title": TITLE_WIDE}))
    check checkPosts(BRANCH, "gh api -X PATCH repos/o/r/pulls/7 --input title.json", directory)
      .mapIt(it.rule) == @["koch.title-width"]
    check checkPosts(BRANCH, "gh api -X PATCH repos/o/r/pulls/7 -f state=closed", directory)
      .len == 0  # call gives no title


  test "example of #845 is refused on two rules alone, which form keeps (#845)":
    # Review of #845 ran example through hooks of `main`.
    #   Cases: keyword closing #783 inside point, and point of 26 words.
    #   So template asks for `Closes #N` alone on last line of Next steps.
    check checkBody(
      "mcp__github__create_pull_request",
      BRANCH,
      "feat(pga_benchmark): propose maps-noalias",
      BODY_EXAMPLE,
      [],
      true,
    ).messages == @[
      "body holds closing keyword before issue only on line of its own, as `Closes #783`, " &
        "since GitHub closes issue whatever sentence says; got `Closes #783`; help: drop " &
        "keyword, or put issue first, as `#783 stays open`",
      "sentence must hold at most 25 words (ASD-STE100); got `Machine counts under valgrind " &
        "and gcc 13.3.0, on ...`; help: split it",
    ]


  test "commit hook refuses closing keyword in subject and in body (#1740)":
    for message in ["docs(curator): say what fixes #12\n",
        "docs(curator): add two\n\nIt does not close #12.\n",
        "Merge branch 'main' into curator/x\n\nIt fixes #12.\n"]:  # merge closes issue too
      check checkMessage("curator/x", message, [], [], [])
        .mapIt(it.rule) == @["koch.closing-keyword"]
    check checkMessage("curator/x", "docs(curator): add two\n\nCloses: #12\n", [], [], []).len == 0
    check checkMessage("curator/x", "docs(curator): add two\n# It fixes #12\n", [], [], []).len == 0


  test "closing keyword stands before issue only on line of its own (#859)":
    let found = closing("So this pull request does not close #859.")  # body of #860, as found
    check found.len == 1
    check found.anyIt("got `close #859`" in it and "#859 stays open" in it)
    check closing("It fixes #12 in passing.").anyIt("got `fixes #12`" in it)
    check closing("It resolves https://github.com/mraxilus/delegations/issues/7 too.")
      .anyIt("got `resolves https://github.com/mraxilus/delegations/issues/7`" in it)
    check closing("Closes #859").len == 0  # line of its own: GitHub closes, as meant
    check closing("closes: #859").len == 0
    check closing("Text.\n\n  Fixed #3  \n\nMore.").len == 0
    check closing("So #859 stays open after this pull request merges.").len == 0
    check closing("It Fixed: mraxilus/delegations#3 here.")
      .anyIt("got `Fixed: mraxilus/delegations#3`" in it)
    check closing("It does not close\n#859 at all.").len == 1  # GitHub reads across line break
    check closing("Closes #859, closes #860").len == 2  # line holds two references
    check closing("Closes #859 and more").len == 1
    check closing("It enclosed #5 and prefixes #6.").len == 0  # keyword inside word
    check closing("It closes the #5.").len == 0  # word between keyword and issue
    check closing("Write `does not close #859` never.").len == 0  # code span
    check closing("```text\nSo it does not close #859.\n```").len == 0  # fenced code
    const foot = "\n\n---\n_Generated by [Claude Code](https://claude.ai/code)_"
    let fixes = ROLE & "\n\nIt fixes #12.\n" & foot
    check checkBody("mcp__github__issue_write", BRANCH, "A claim", fixes, ["curator"], true)
      .len == 1  # issue body as pull request body
    check checkBody("mcp__github__add_issue_comment", BRANCH, "", fixes, [], false)
      .len == 0  # comment closes nothing


  test "sign-off shape":
    check checkSignoff(SIGNOFF, BRANCH).messages == newSeq[string]()
    check checkSignoff(PLAIN, BRANCH).messages == newSeq[string]()  # no decision
    check checkSignoff("Done.\n", BRANCH).messages[0].contains("holds no")
    check checkSignoff("Done.\n", BRANCH)[0].rule == "koch.sign-off"
    check checkSignoff(SIGNOFF & "\n## After\n", BRANCH)
      .messages.anyIt("nothing follows sign-off" in it)  # heading rule, not Next step rule
    check checkSignoff(SIGNOFF.replace("**Summary:**", "**Gist:**"), BRANCH)
      .messages.anyIt("lacks `**Summary:**`" in it)
    check checkSignoff(SIGNOFF.replace("**Role:** contributor/ronri", "**Role:** curator"), BRANCH)
      .messages.anyIt("role must be" in it)
    # Rest branch names its project as last part (#1248), and role line holds to it.
    const rest = "contributor/ronri/pga_benchmark"
    check checkSignoff(SIGNOFF.replace("`gap-list`", "`pga_benchmark`"), rest).len == 0
    check checkSignoff(SIGNOFF, rest).messages.anyIt("last part of branch" in it)
    check checkSignoff(SIGNOFF.replace("**Role:** contributor/ronri", "**Role:** curator"), rest)
      .messages.anyIt("role must be" in it)
    check checkSignoff(SIGNOFF & "\nTrailing.\n", BRANCH)
      .messages.anyIt("nothing follows Next step" in it)


  test "sign-off reads line as heading only where space, tab or line end follows `#` run (#1436)":
    # Home of decision may wrap to open line, and `#310.` or `#331,` opens no heading (`markdown`).
    let wrapped = SIGNOFF
      .replace("and\nits ruling goes on #310.", "and its ruling goes on\n#310.")
      .replace("A fact on #331, which\nyou", "A fact on\n#331, which you")
    check wrapped.count("\n#3") == 2  # both homes open line
    check checkSignoff(wrapped, BRANCH).messages == newSeq[string]()
    for heading in ["#", "# After", "#\tAfter", "### After", "###### After"]:
      check checkSignoff(SIGNOFF & "\n" & heading & "\n", BRANCH)
        .messages.anyIt("nothing follows sign-off" in it)
    for line in ["#After", "####### After"]:
      check checkSignoff(SIGNOFF & "\n" & line & "\n", BRANCH)
        .messages.allIt("nothing follows sign-off" notin it)


  test "sign-off reads no heading in fence after its heading (#1439)":
    # Fence may quote command, and its `#` comment opens no heading (`fencedOut`).
    const fence = "\n\n```bash\n# run the baseline\nnim r koch check\n```\n"
    let
      work = SIGNOFF.replace("baseline of each algebra.\n", "baseline of each algebra." & fence)
      decision = SIGNOFF.replace("algebras so.\n", "algebras so." & fence)
    for fenced in [work, decision]:
      check fenced.count("\n# run the baseline\n") == 1  # comment of fence at column one
      check checkSignoff(fenced, BRANCH).messages == newSeq[string]()
      check checkSignoff(fenced & "\n# After\n", BRANCH)
        .messages.anyIt("nothing follows sign-off" in it)


  test "sign-off parts come in order Architect set":
    # Order is role, context, rule line, work, summary, state, decisions, next step (GUIDE.md).
    const context = "**Context:** This branch adds the gap list. The Architect asked for " &
      "baselines. #331 was a draft.\n\n"
    let work_first = SIGNOFF.replace(context, "").replace("**Summary:**", context & "**Summary:**")
    check checkSignoff(work_first, BRANCH)
      .messages.anyIt("`---` in its order" in it)  # context comes before work
    const state = "**State:** blocked, at `3f2a9c1`, pushed\n\n"
    let state_early = SIGNOFF.replace(state, "").replace("**Context:**", state & "**Context:**")
    check checkSignoff(state_early, BRANCH)
      .messages.anyIt("lacks `**State:**` in its order" in it)  # state follows summary
    const summary = "**Summary:** The gap list is done. Row 4 waits on #310D1.\n\n"
    let summary_last = SIGNOFF.replace(summary, "").replace("**Next", summary & "**Next")
    check checkSignoff(summary_last, BRANCH)
      .messages.anyIt("lacks `**State:**` in its order" in it)  # summary comes before state
    check checkSignoff(SIGNOFF.replace("---\n", ""), BRANCH)
      .messages.anyIt("lacks `---` in its order" in it)  # rule line opens work


  test "sign-off state and decisions label":
    const state = "**State:** blocked, at `3f2a9c1`, pushed\n"
    check checkSignoff(SIGNOFF.replace(state, ""), BRANCH)
      .messages.anyIt("lacks `**State:**`" in it)
    check checkSignoff(SIGNOFF.replace("**State:** blocked", "**State:** stuck"), BRANCH)
      .messages.anyIt("state is one of" in it and "got `stuck`" in it)  # word, not branch
    let spaced = checkSignoff(SIGNOFF.replace("**State:** blocked,", "**State:** blocked"), BRANCH)
      .messages
    check spaced.len == 1 and "state line gives state word" in spaced[0]  # word ends at space too
    let unblocked = SIGNOFF.replace("It blocks this delegate,", "It has a workaround: x,")
    check checkSignoff(unblocked, BRANCH).messages.anyIt("exactly when" in it)  # blocked, no block
    check checkSignoff(unblocked.replace("**State:** blocked", "**State:** waiting"), BRANCH)
      .len == 0
    check checkSignoff(SIGNOFF.replace("**State:** blocked", "**State:** waiting"), BRANCH)
      .messages.anyIt("exactly when" in it)  # block, not blocked
    check checkSignoff(PLAIN.replace("**Decisions:** None.", "**Decisions:**"), BRANCH)
      .messages.anyIt("writes `**Decisions:** None.`" in it)
    check checkSignoff(SIGNOFF.replace("**Decisions:**\n", "**Decisions:** Two.\n"), BRANCH)
      .messages.anyIt("stands alone" in it)


  test "sign-off role line and state line take their short forms (#844)":
    # Case as found: role line named whole branch, and state line pull request and run too.
    #   Bold line of each pull request now gives those.
    let five = checkSignoff(FIVE, BRANCH).messages
    check five.anyIt("as `, branch `gap-list``" in it)
    check five.anyIt("leaves pull request and run to its bold line" in it)
    # Domain: role, then word `branch` and last part of branch; state word, head and push alone.
    check checkSignoff(SIGNOFF.replace(", branch `gap-list`", ", `gap-list`"), BRANCH)
      .messages.anyIt("got `, `gap-list``" in it)
    check checkSignoff(SIGNOFF.replace(", branch `gap-list`", ""), BRANCH)
      .messages.anyIt("closes with word `branch`" in it)
    check checkSignoff(SIGNOFF.replace("pushed\n", "not pushed\n"), BRANCH)
      .messages == newSeq[string]()
    for state in [
      "**State:** blocked, at `3f2a9c1`, pushed, #331 draft",
      "**State:** blocked, at 3f2a9c1, pushed",
      "**State:** blocked, at `head`, pushed",
      "**State:** blocked, pushed",
    ]:
      check checkSignoff(SIGNOFF.replace("**State:** blocked, at `3f2a9c1`, pushed", state), BRANCH)
        .messages.anyIt("state line gives" in it)
    for other in ["claude/tool-named", "main"]:
      check checkSignoff(SIGNOFF.replace(", branch `gap-list`", ", at `main`"), other)
        .messages == newSeq[string]()  # branch outside grammar fixes no role


  test "stop hook blocks turn only for its closing block or line, and asks for no diff (#1300)":
    # Message stands on screen once hook reads it, so resent message reads twice (D1 of #570).
    #   Diff of it showed Architect each error twice, so finding in text goes to log instead.
    let
      unclosed = checkEndTurnUnclosed("Pushed.\n", is_writing = true)
      reason = reasonStop(unclosed, [])
    check reason.startsWith("Close this turn (GUIDE.md, Output contract): reply with sign-off")
    check "send that block or line alone, and no line of message again" in reason
    check "diff" notin reason
    check reason.splitLines.len == 3  # reason line, finding, then acts still owed
    check reason.splitLines[1].startsWith("koch.turn-end: message=\"turn that pushed")  # line form

    # Shape of message is no closing act: sign-off out of shape, bare number, quiet turn.
    check checkEndTurnUnclosed(SIGNOFF.replace("**Summary:**", "**Gist:**"), true).len == 0
    check checkEndTurnUnclosed("See #12.\n", is_writing = false).len == 0
    check checkEndTurnUnclosed("Pushed.\n\n**Working:** run 890 of `check`.\n", true).len == 0
    check checkEndTurn("Pushed.\n", BRANCH, is_writing = true) ==
      checkEndTurnUnclosed("Pushed.\n", is_writing = true)  # end of turn holds closing check


  test "stop logs finding in text of each message, reply to refusal too, and blocks for act alone":
    # Case as found by review of #1302: reply to refusal returned before log.
    #   So next turn named message before reply as its last.
    #   Domain: quiet turn, turn with no close, and reply to it.
    let directory = createTempDir("delegations_", "_stop")
    defer: removeDir(directory)
    let
      path = directory / "log.jsonl"
      asked = lineUser("Add the gap list.", "human")
      quiet = (asked & lineAssistant("See #12.\n")).parseTurn
      pushed = asked & linesCall("git push") & lineAssistant("Pushed, as #13 asks.\n")
      reply = (pushed & lineUser("Stop hook feedback:\nClose this turn.") &
        lineAssistant("**Working:** run 890 of `check`, as #14 asks.\n")).parseTurn
      verdict_quiet = verdictStop(quiet, BRANCH, path, "t1", [], [], [], is_reply = false)
      verdict_pushed = verdictStop(pushed.parseTurn, BRANCH, path, "t2", [], [], [], false)
      verdict_reply = verdictStop(reply, BRANCH, path, "t3", [], [], [], is_reply = true)
      lines = readFile(path).strip.splitLines
    check verdict_quiet == ""  # bare number blocks nothing
    check verdict_pushed.startsWith("Close this turn") and "diff" notin verdict_pushed
    check verdict_reply == ""  # reply passes, so blocked turn cannot loop
    check lines.len == 3  # each message logged once, reply too
    check "#12" in lines[0] and "#13" in lines[1] and "#14" in lines[2]
    check "koch.turn-end" notin lines[1]  # close that blocks is no finding of text
    check "#14" in readFile(path).contextReminders.splitLines[1]  # reply is last message


  test "stop reads coordinator by its branch: own sign-off, queue `architect`, own file (#1525)":
    # Case as found: text of #1536 gave coordinator sign-off of its own form, with no role line.
    #   Stop read it with shape of delegate, so each one logged parts it never holds.
    #   No role line named coordinator either, so its turn signed off with no read of queue.
    #   And skill `refresh` named no file of role for coordinator, as no branch named one.
    #   Branch `coordinator` names it now (row 27 of corrections of #1525).
    #   Domain: coordinator with and without read of queue, delegate, and files of `refresh`.
    #     Detached checkout reads as root curator.
    let directory = createTempDir("delegations_", "_coordinator")
    defer: removeDir(directory)
    let
      path = directory / "log.jsonl"
      asked = lineUser("Status?", "human")
      posted = linesCall("gh api repos/o/r/issues/5/comments -F body=@x.md")
      unread = (asked & posted & lineSaid(SIGNOFF_COORDINATOR)).parseTurn(is_coordinator = true)
      read = (asked & linesCall("gh issue list -l architect") & posted &
        lineSaid(SIGNOFF_COORDINATOR)).parseTurn(is_coordinator = true)
      refused = verdictStop(unread, COORDINATOR, path, "t1", [], [], [], false)
    check "labelled `architect`" in refused  # coordinator reads its queue before sign-off
    check verdictStop(read, COORDINATOR, path, "t2", [], [], [], false) == ""
    check "koch.sign-off" notin readFile(path)  # no part of delegate asked of coordinator

    # Keep shape of delegate for each other role, whose branch names it.
    discard verdictStop(read, BRANCH, path, "t3", [], [], [], false)
    check "koch.sign-off" in readFile(path).strip.splitLines[^1]

    # Read file of coordinator whole in turn of `refresh`, in place of file of curator.
    let names = namesRefresh(COORDINATOR)
    check "COORDINATOR.md" in names and "CURATOR.md" notin names
    check "CURATOR.md" in namesRefresh("HEAD", is_detached_main = true)
    check "COORDINATOR.md" notin namesRefresh("HEAD", is_detached_main = true)


  test "coordinator sign-off holds its log, then each part in order, and table in form (#1525)":
    # Row 37 of corrections of #1525 gives layout, and `#1525D17 a` has stop log each finding.
    #   Domain: each part dropped, moved or empty, each kind of cell, and each part of old form.
    check checkSignoffCoordinator(SIGNOFF_COORDINATOR).messages == newSeq[string]()
    check checkSignoffCoordinator("Read.\n").len == 0  # no sign-off, nothing asked
    const
      at = SIGNOFF_COORDINATOR.find("## Sign-off")
      (before, block_kept) = (SIGNOFF_COORDINATOR[0 ..< at], SIGNOFF_COORDINATOR[at .. ^1])
    func parts(text: string): seq[string] =
      ## Split block at each blank line: heading, log, label, table, then each other part.
      text.strip.split("\n\n")
    let whole = block_kept.parts
    check whole.len == 8

    # Leave out each part that may be absent, table together with its label.
    for dropped in [@[1], @[2, 3, 6], @[4], @[5], @[7]]:
      var kept: seq[string]
      for k, part in whole:
        if k notin dropped: kept.add part
      check checkSignoffCoordinator(before & kept.join("\n\n")).messages == newSeq[string]()
    check checkSignoffCoordinator(block_kept.replace("## Sign-off\n",
      "## Sign-off\n\n❌ `main` is red since run 12.\n")).messages == newSeq[string]()
    check checkSignoffCoordinator(block_kept.replace("**Needs nothing",
      "**Coordinator's view:** Decide C2 first.\n\n**Needs nothing")).messages == newSeq[string]()
    let put_off = block_kept.splitLines.filterIt("| C1 |" notin it and "| C2 |" notin it).join("\n")
    check "| C900 |" in put_off and put_off != block_kept
    check checkSignoffCoordinator(put_off.replace("`merged C1, C2a`", "`take up C900`"))
      .messages == newSeq[string]()  # act put off waits alone, and has number too
    check checkSignoffCoordinator(put_off.replace("`merged C1, C2a`", "`take it up`"))
      .messages.anyIt("names each step by its number" in it)
    check checkSignoffCoordinator(block_kept.replace("C2a`", "#1525D21 a`"))
      .messages == newSeq[string]()  # number of decision is no bare one

    for (old, new, said) in [
      ("**Recorded:**", "**Reply like:** `C1`\n\n**Recorded:**", "stands out of order"),
      ("**Waits on you**", "❌ `main` is red since run 12.\n\n**Waits on you**", "nothing else"),
      ("**Recorded:** [the ruling on the hooks](https://github.com/o/r/issues/9#issuecomment-2).",
        "**Recorded:**", "does not show"),  # empty, as review of #1617 found
      ("**Recorded:** [the ruling on the hooks](https://github.com/o/r/issues/9#issuecomment-2).",
        "**Recorded:** none", "does not show"),
      ("**Recorded:** [the ruling on the hooks](https://github.com/o/r/issues/9#issuecomment-2).",
        "**Recorded:** None.", "does not show"),
      ("**Reply like:** `merged C1, C2a`\n\n", "", "gives line `**Reply like:**`"),
      ("`merged C1, C2a`", "`merged 1, 2a`", "names each step by its number"),
      ("`merged C1, C2a`", "`merged C1, 2a`", "names each step by its number"),
      ("`merged C1, C2a`", "`merged, a`", "names each step by its number"),
      ("`merged C1, C2a`", "`merged, CI green`", "names each step by its number"),
      ("`merged C1, C2a`", "`merged ABC1`", "names each step by its number"),
      ("## Sign-off\n", "## Sign-off\n\n**⚠️ 1 decide · ⛔ 1 merge**\n", "nothing else"),
      ("**Waits on you**", "### Decision groups\n\n**Waits on you**", "nothing else"),
      ("**Recorded:**", "**Next step:** Architect.\n\n**Recorded:**", "nothing else"),
      ("**Next read:**", "**Working:**", "nothing else"),  # it stops compaction (row 60)
      ("**Recorded:**", "| a | b |\n| --- | --- |\n\n**Recorded:**", "nothing else"),
      ("**Reply like:**", "**🆕 [curator](" & THREAD & ") wrote.** One. Two.\n\n**Reply like:**",
        "nothing else"),  # log stands first
      ("| You do |", "| Act |", "has columns"),
      ("Merge [the hooks", "Say yes to [the hooks", "opens with `Decide`"),  # row 48
      ("Name the package", "Tell it the name", "opens with `Decide`"),  # act put off too
      ("Decide [#1525D21]", "Decide [the hooks]", "names its decision"),
      ("| C1 |", "| one |", "cell `#` holds"),
      ("| C1 |", "| 1 |", "cell `#` holds"),  # row 47: bare number names item or decision too
      ("| C1 |", "| D1 |", "cell `#` holds"),
      ("| C1 |", "| c1 |", "cell `#` holds"),
      ("| C1 |", "| C |", "cell `#` holds"),
      ("| C1 |", "| C0 |", "cell `#` holds"),
      ("| C1 |", "| C12345 |", "cell `#` holds"),  # past `DIGITS_ACT`
      ("| C1 |", "| C3 |", "stand by number"),
      ("| C1 |", "| C2 |", "stand by number"),
      ("| C1 |", "| C901 |", "stand by number"),  # act put off comes last, as its number says
      ("| C900 |", "| Put off |", "cell `#` holds"),  # words before row 63
      ("| C1 | [curator](" & THREAD & ")", "| C1 | curator", "links live thread"),
      ("| 18:20 |", "| 18:20 UTC |", "holds time"),
      ("finished the hooks.** They hold the rules of the\ntrial.", "finished the hooks.**",
        "two or three sentences"),
      ("**🆕 [curator](" & THREAD & ") finished", "**🆕 curator finished", "links live thread"),
    ]:
      checkpoint said
      let text = block_kept.replace(old, new)
      check text != block_kept
      check checkSignoffCoordinator(text).messages.anyIt(said.toLowerAscii in it.toLowerAscii)
    let bare = whole[2] & "\n\n" & whole[4 .. ^1].join("\n\n")
    check checkSignoffCoordinator(before & whole[0] & "\n\n" & bare).messages.anyIt(
      "holds its table" in it)

    # Case as found through built hook: citation stood after `got`, so line form read it as actual.
    let line = checkSignoffCoordinator(SIGNOFF_COORDINATOR.replace("| 18:20 |", "| at 18:20 |"))[0]
      .toLine
    check "actual=\"at 18:20\"" in line and "Your sign-off)\"" in line


  test "live update links its thread, gives two or three sentences, and leads its picture":
    # Section `Live updates` of `COORDINATOR.md`, and section `Hooks` of final text of #1525.
    #   Domain: update as fixture gives it, with no link, one and four sentences, and group line.
    check checkUpdatesLive([SIGNOFF_COORDINATOR]).len == 0
    const update = "**🆕 [curator](" & THREAD & ") opened the hooks half.** One. Two."
    check checkUpdatesLive([update]).len == 0
    check checkUpdatesLive(["**🆕 curator opened the hooks half.** One. Two."])
      .mapIt(it.rule) == @["koch.live-update"]
    check checkUpdatesLive([update.replace(" Two.", "")]).messages[0].endsWith("got `1`")
    check checkUpdatesLive([update & " Three. Four."]).messages[0].endsWith("got `4`")

    # Read order of texts and calls of turn, so picture follows its update.
    let
      asked = lineUser("Go on.", "human")
      sent = $(%*{"type": "assistant", "message": {"content": [{"type": "tool_use",
        "id": "toolu_s", "name": "SendUserFile", "input": {"files": ["/r/a.png"]}}]}}) & "\n"
      before = (asked & lineAssistant(update) & sent & lineSaid("**Working:** 5 s."))
        .parseTurn(is_coordinator = true)
      after = (asked & sent & lineAssistant(update) & lineSaid("**Working:** 5 s."))
        .parseTurn(is_coordinator = true)
    check before.texts.mapIt(it.calls) == @[0, 1] and before.calls[0].files == @["/r/a.png"]
    check checkPicturesTurn((asked & sent.replace("a.png", "a.nim") & lineSaid("Sent."))
      .parseTurn(is_coordinator = true)).len == 0  # file of code is no picture
    check checkPicturesTurn(before).len == 0
    check checkPicturesTurn(after).mapIt(it.rule) == @["koch.live-update"]


  test "picture follows end of its update, block or card, right before it (row 46 of #1525)":
    # Case as found on 2026-12-24: picture of act stood above each word on it.
    #   Domain: text right before picture ends with each part of message, and with block and card
    #       cut short.
    let
      asked = lineUser("Show all.", "human")
      sent = $(%*{"type": "assistant", "message": {"content": [{"type": "tool_use",
        "id": "toolu_s", "name": "SendUserFile", "input": {"files": ["/r/a.png"]}}]}}) & "\n"
      card = SIGNOFF.split("**Decisions:**\n\n")[1].split("\n\n**ℹ️")[0]
      fact = "**ℹ️" & SIGNOFF.split("\n\n**ℹ️")[1].split("\n\n")[0 .. 1].join("\n\n")
      block_pull = SIGNOFF.split("---\n\n")[1].split("\n\n**Outside")[0]
      head = "### C4 · [ronri](" & THREAD & ")\n\n"
      update = "**🆕 [ronri](" & THREAD & ") drew the page.** One. Two."
      table = "| # | Delegate | You do | What follows |\n| --- | --- | --- | --- |\n" &
        "| C4 | [ronri](" & THREAD & ") | Merge the gap list | The page ships. |"

    proc countLate(texts: varargs[string]): int =
      ## Count pictures out of place, in turn that sends one after each text.
      var lines = asked
      for text in texts: lines.add lineAssistant(text) & sent
      checkPicturesTurn(lines.parseTurn(is_coordinator = true))
        .countIt("got `/r/a.png`" in it.brief)

    for text in [
      update,
      "Two updates came.\n\n" & update & "\n\n" & update,
      head & block_pull,
      "## 1 of 1 · Ronri\n\n" & table & "\n\n" & head & block_pull,
      head & "My view differs: wait.\n\n" & block_pull,
      head & card,
      head & block_pull & "\n\n" & fact,
    ]:
      checkpoint text
      check countLate(text) == 0
      check countLate(text, "") == 0  # second picture of same act
      check countLate(text, "I read the next thread.") == 1  # other words stand between
      check countLate(text & "\n\n" & SIGNOFF_COORDINATOR) == 1  # sign-off stands between
    check countLate(head & card, fact) == 0  # next test reports fact below picture
    check countLate(SIGNOFF_COORDINATOR, update) == 1  # picture after sign-off, and not second one


    # App gives longer text before call as summary, so its picture stands alone (row 55).
    #   Text of picture before, or of turn before, hides no such picture.
    let
      summary = lineThought(summary = "One pull request is ready.")
      closed = update & "\n\n**Working:** the next read is in 40 min."
    proc late(lines: string): seq[Finding] =
      ## Find each picture of last turn of lines that stands in no place.
      checkPicturesTurn((lines & lineSaid("**Working:** 5 s.")).parseTurn(is_coordinator = true))
        .filterIt("got `/r/a.png`" in it.brief)
    for lines in [
      asked & summary & sent,
      asked & lineAssistant(update) & sent & summary & sent,
      asked & lineSaid(closed) & lineUser("Read all.", "task-notification") & summary & sent,
      asked & lineSaid(closed) & lineUser("Read all.", "task-notification") & sent,
    ]:
      check lines.late.mapIt(it.rule) == @["koch.live-update"]
      check "never saw it" in lines.late[0].help
    check late(asked & lineThought() & lineAssistant(update) & lineThought() & sent).len == 0

    # Turn that starts timer hands its message on, so picture opens next turn below its text.
    #   Feedback of hook and picture that Read shows split no message; message of Architect does.
    let
      timer = $(%*{"type": "assistant", "message": {"content": [{"type": "tool_use", "id": "t",
        "name": "Bash", "input": {"command": "sleep 5", "run_in_background": true}}]}}) & "\n"
      wake = lineUser("<task-notification>", "task-notification")
      feedback = lineUser("Stop hook feedback: close turn.") & lineSaid("**Working:** 5 s.")
    for text in [update, closed, head & block_pull, head & card]:
      check late(asked & timer & lineSaid(text) & wake & sent).len == 0
      check late(asked & timer & lineSaid(text) & wake & sent & sent).len == 0
      check late(asked & timer & lineSaid(text) & feedback & wake & sent).len == 0
      check late(asked & lineAssistant(text) & lineUser("[Image: original 2x2]") & sent).len == 0
      check late(asked & timer & lineSaid(text) & lineUser("Wait.", "human") & sent).len == 1
      check late(asked & timer & lineSaid(text & "\n\nI read on.") & wake & sent).len == 1
      check late(asked & timer.replace("true", "false") & lineSaid(text) & wake & sent).len == 1
    check late(asked & timer & lineSaid(head & card) & wake & sent & lineAssistant(fact) & sent)
      .len == 0  # number of act stands in turn before
    check late(asked & timer & lineSaid(SIGNOFF_COORDINATOR) & wake & sent).len == 1
    check late(asked & timer & lineSaid(update & "\n\n" & SIGNOFF_COORDINATOR) & feedback & wake &
      sent).len == 1  # sign-off stands above picture, and working line of reply hides none
    check late(asked & lineAssistant(update) & summary & linesCall("ls") & sent).len == 0  # remark

    # Other role hands no message on, though its timer opens turn of subagent.
    let other = (asked & timer & lineSaid(update)).parseTurn
    check not other.is_unfinished and (asked & timer & lineSaid(update)).parseTurn(
      is_coordinator = true).is_unfinished
    check (asked & timer & lineSaid(update) & wake & sent).parseTurn.texts_before.len == 0

    # Entry with text beside result of tool opens no turn.
    let mixed = $(%*{"type": "user", "message": {"content": [
      {"type": "tool_result", "tool_use_id": "toolu_s", "content": "sent"},
      {"type": "text", "text": "[Image: original 2x2]"}]}}) & "\n"
    check (asked & sent & mixed & lineSaid("Done.")).parseTurn.calls.len == 1
    for text in [
      "",
      "I read the next thread.",
      update & "\n\n**Reply like:** `merged C4`",
      "## 1 of 1 · Ronri\n\n" & table,  # table of acts belongs to no act
      head,
      head & block_pull.split("\n\n")[0],  # table of block comes after picture
      head & card.split("\n\n**Delay")[0],
      head & block_pull & "\n\n**Reply like:** `merged C4`",
      head & block_pull & "\n\n" & table,  # table of no act
      block_pull,  # no number above
      head & "**Delay costs:** one day.",  # last part of card that lacks its question
    ]:
      checkpoint text
      check countLate(text) == 1


  test "picture closes its item, so next item or close of message follows it (row 56 of #1525)":
    # Case as found on 2026-12-25: picture split item, and its two facts stood under no heading.
    #   Domain: first words below picture, for each kind of item, one picture and two, and message
    #       that ends with picture.
    let
      asked = lineUser("next group", "human")
      sent = $(%*{"type": "assistant", "message": {"content": [{"type": "tool_use",
        "id": "toolu_s", "name": "SendUserFile", "input": {"files": ["/r/a.png"]}}]}}) & "\n"
      fact = "**ℹ️" & SIGNOFF.split("\n\n**ℹ️")[1].split("\n\n")[0 .. 1].join("\n\n")
      block_pull = SIGNOFF.split("---\n\n")[1].split("\n\n**Outside")[0]
      head = "### C4 · [ronri](" & THREAD & ")\n\n"
      update = "**🆕 [ronri](" & THREAD & ") drew the page.** One. Two."
      coordinator = static(staticRead("../../../../COORDINATOR.md"))
      legend = coordinator.splitLines.filterIt(it.startsWith("⛔ waits on a merge"))[0]

    proc below(lines: string): seq[Finding] =
      ## Find each text of turn of lines that no picture takes below it.
      checkPicturesTurn((asked & lines).parseTurn(is_coordinator = true))
        .filterIt("closes its item" in it.brief)

    for item in [update, head & block_pull, head & block_pull & "\n\n" & fact]:
      for pictures in [sent, sent & sent, sent & linesCall("ls")]:
        checkpoint item
        for next in [head & block_pull, "## 2 of 4 · Ronri", update, "**Reply like:** `merged C4`",
            "**Working:** 5 s.", SIGNOFF_COORDINATOR, legend & "\n\n## Groups",
            "⏳ under way\n\n## Groups", head & block_pull & "\n\n" & fact]:
          check below(lineAssistant(item) & pictures & lineSaid(next)).len == 0
        for next in [fact, "The picture belongs to C4.\n\n" & fact, "Sent.", "#12 waits.",
            "I read on.\n\n" & head & block_pull, "⏳ under way · I read on.", head & fact,
            "#### Facts\n\n" & fact, update & "\n\n" & fact,
            "**Reply like:** `merged C4`\n\n" & fact, fact & "\n\n" & fact]:
          let found = below(lineAssistant(item) & pictures & lineSaid(next))
          check found.mapIt(it.rule) == @["koch.live-update"]  # one for run of pictures
          check "facts of item above its picture" in found[0].help
        check below(lineAssistant(item) & pictures).len == 0  # nothing follows

    # Read words between pictures too, and none below file of code, failed send or empty text.
    let texts = lineAssistant(update) & sent & lineAssistant(fact) & sent & lineSaid("Sent.")
    check below(texts).len == 2
    check below(lineAssistant(update) & sent.replace(".png", ".nim") & lineSaid("Sent.")).len == 0
    check below(lineAssistant(update) & sent & lineAssistant(" ") & lineSaid(fact)).len == 1
    check checkPicturesTurn((asked & lineAssistant(update) & lineSaid("Sent.")).parseTurn(
      is_coordinator = true)).len == 0  # no picture
    let gone = lineAssistant(update) & sent & lineAssistant(head & block_pull) & linesCall("ls")
    check below(gone & lineSaid("I read on.")).len == 0  # picture above serves first text alone
    check below(gone & lineSaid(fact)).len == 0  # block stands between
    check below(lineAssistant(update) & sent & lineAssistant(update) & linesCall("ls") &
      lineSaid(fact)).len == 1  # fact of later text, with no block since picture
    check below(lineAssistant(update) & sent & lineAssistant("Sent.") & linesCall("ls") &
      lineSaid(fact)).len == 1  # one finding for picture, and not two
    check below(lineAssistant(update) & sent & lineSaid(SIGNOFF_COORDINATOR & "\n\n" & fact))
      .len == 0  # fact of sign-off belongs to no item
    let failed = $(%*{"type": "user", "message": {"content": [{"type": "tool_result",
      "tool_use_id": "toolu_s", "content": "No such file.", "is_error": true}]}}) & "\n"
    check below(lineAssistant(update) & sent & failed & lineSaid("Sent.")).len == 0  # none came


  test "group comes where Architect asks for it, and one that wake opens is logged (#1525)":
    # Row 62 of corrections of #1525. Case as found on 2026-12-26: wake at 04:06 UTC gave group of
    #     two merges, while Architect still read group before it.
    #   Domain: what opened turn, by kind of its entry, with group, update and sign-off in it.
    let directory = createTempDir("delegations_", "_group_asked")
    defer: removeDir(directory)
    let
      path = directory / "log.jsonl"
      asked = lineUser("Merged, next group", "human")
      wake = lineUser("<task-notification>x</task-notification>", "task-notification")
      peer = lineUser("Another Claude session sent a message:", "peer")
      timer = linesCall("sleep 5")
        .replace("\"command\":", "\"run_in_background\":true,\"command\":")
      queued = $(%*{"type": "attachment", "attachment": {"type": "queued_command",
        "prompt": "Next group", "origin": {"kind": "human"}}}) & "\n"
      noted = queued.replace("human", "task-notification")
      group = "## 2 of 5 · Lojban, two new merges\n\n**Reply like:** `merged C7 C8`"
      update = "**🆕 [ronri](" & THREAD & ") drew the page.** One. Two."
      read = linesCall("gh issue list -l architect")

    proc messagesLogged(lines: string; branch = COORDINATOR): seq[string] =
      ## Read each finding on group that stop logs for last turn of lines, and refuse no turn.
      removeFile(path)
      let turn = lines.parseTurn(is_coordinator = branch == COORDINATOR)
      check verdictStop(turn, branch, path, "t1", [], [], [], false) == ""
      if fileExists(path):
        result = readFile(path).splitLines.filterIt("koch.asked-group" in it)

    # Report group in each turn that wake opened, whatever came before it.
    for before in ["", asked & lineSaid(group), asked & lineSaid(SIGNOFF_COORDINATOR)]:
      for opened in [wake, peer, wake & read]:
        let found = messagesLogged(before & opened & lineSaid(group))
        check found.len == 1 and "## 2 of 5 · Lojban, two new merges" in found[0]
        check messagesLogged(before & opened & lineSaid(group), BRANCH).len == 0  # other role
        for text in [update, update & "\n\n**Working:** 5 s.", "```md\n\n" & group & "\n```",
            "### C7 · [ronri](" & THREAD & ")", "I send 2 of 5 · Lojban when you ask."]:
          check messagesLogged(before & opened & lineSaid(text)).len == 0  # no heading of place
        check messagesLogged(before & opened & read & lineSaid(SIGNOFF_COORDINATOR)).len == 0
    # Log group at stop of turn that gave it, whatever comes after it.
    let
      table = "| # | Delegate | You do | What follows |\n| --- | --- | --- | --- |\n" &
        "| C7 | [ronri](" & THREAD & ") | Merge it | It ships. |"
      summary = lineUser("This session is being continued.")  # Compaction names no origin.
      compacted = lineUser("<command-name>/compact</command-name>", "plugin")  # Mod compacts so.
    check messagesLogged(wake & timer & lineSaid(group)).len == 1  # Timer hides none.
    check messagesLogged(wake & timer & lineSaid(group) & wake & lineSaid(update)).len == 0
    check messagesLogged(wake & lineAssistant(group) & queued & lineSaid(update)).len == 1
    check messagesLogged(wake & lineSaid(update & "\n\n" & group)).len == 1
    check messagesLogged(wake & read & lineSaid(SIGNOFF_COORDINATOR & "\n\n" & group)).len == 1
    check messagesLogged(wake & lineSaid(table)).len == 1  # Table of acts with no heading.
    check messagesLogged(wake & lineSaid(group & "\n\n" & table)).len == 1  # One message, once.
    check messagesLogged(asked & lineSaid(update) & wake & wake & lineSaid(group)).len == 1
    for entry in [summary, compacted]:
      check messagesLogged(wake & entry & lineSaid(group)).len == 1
    check messagesLogged(asked & summary & lineSaid(group)).len == 0  # Request holds over it.
    let watch = timer.replace("sleep 5", "sleep 2; python3 -I /s/watch.py 1864 1866")
    check messagesLogged(asked & watch & lineSaid(update) & wake & watch & lineSaid(group)).len == 1

    # End timer at its own end inside turn, and at message of Architect.
    let
      timed = timer.replace("\"type\":\"tool_use\"", "\"id\":\"toolu_t\",\"type\":\"tool_use\"")
      over = noted.replace("Next group", "<tool-use-id>toolu_t</tool-use-id>")
    check timed.count("toolu_t") == 1 and over.count("toolu_t") == 1  # Fixture reads as meant.
    check messagesLogged(asked & timed & over & lineSaid(update) & wake & lineSaid(group)).len == 1
    check messagesLogged(asked & timed & lineSaid(update) & wake & lineSaid(group)).len == 0
    check messagesLogged(asked & timer & lineSaid(update) & asked & lineSaid(update) & wake &
      lineSaid(group)).len == 1

    # Pass group that Architect asked for, also over timer of its picture and inside turn.
    check messagesLogged(asked & lineSaid(group)).len == 0
    check messagesLogged(asked & read & noted & lineSaid(group)).len == 0  # notice inside turn
    check messagesLogged(asked & timer & lineSaid(group) & wake & lineSaid(update)).len == 0
    check messagesLogged(asked & timer & lineSaid(update) & wake & lineSaid(group)).len == 0
    check messagesLogged(wake & read & queued & lineSaid(group)).len == 0  # asked inside turn
    check messagesLogged(lineUser("Next group") & lineSaid(group)).len == 0  # no kind given


  test "timer is lone `sleep`, so command that waits before other work goes on with no message":
    # Case as found on 2026-12-26: watch of coordinator opened with `sleep 2;`, so each turn that
    #     started it read as unfinished, and `stop` skipped message of 04:06 UTC (row 55 of #1525).
    #   Domain: `sleep` alone in each form of its time, and with other work before or after it, each
    #       in background and in foreground.
    let
      asked = lineUser("Merged, next group", "human")
      wake = lineUser("<task-notification>x</task-notification>", "task-notification")

    proc turns(command: string; is_background = true): tuple[first, second: Turn] =
      ## Read turn that starts command, then turn that its end opens.
      let first = asked & linesCall(command).replace("\"command\":",
        "\"run_in_background\":" & $is_background & ",\"command\":") & lineSaid("One.")
      (
        first: first.parseTurn(is_coordinator = true),
        second: (first & wake & lineSaid("Two.")).parseTurn(is_coordinator = true),
      )

    for command in ["sleep 5", "sleep 0.5", "sleep 5s", "sleep 1m", "sleep 1h", "sleep 1d",
        " sleep 5 \n"]:
      checkpoint command
      let (first, second) = command.turns
      check first.is_unfinished
      check second.texts_before == @["One."]
      check not turns(command, is_background = false).first.is_unfinished
    for command in ["sleep 2; python3 -I /s/watch.py 1864 1866", "sleep 2;ls", "sleep 5 && ls",
        "sleep 5\nls", "sleep 5 | cat", "sleep $(date +%S)", "sleep", "sleep now", "sleep m",
        "ls; sleep 5", "sleepy 5"]:
      checkpoint command
      let (first, second) = command.turns
      check not first.is_unfinished
      check second.texts_before.len == 0


  test "card and block relay as tool result gave them, escaped as JSON or not":
    # Rows 4, 9, 10 and 16 of corrections of #1525: coordinator relays words of delegate whole.
    #   Domain: card and block as given, reworded, and escaped as JSON of tool that reads it.
    let
      card = SIGNOFF.split("**Decisions:**\n\n")[1].split("\n\n**ℹ️")[0]
      group = SIGNOFF.split("---\n\n")[1].split("\n\n**Outside")[0]
      escaped = $(%*{"events": [{"text": SIGNOFF}]})
      nested = $(%*{"events": escaped})
      # Case as found on 2026-12-24: tool wraps JSON of `list_events` in text, so card copied word
      #   for word read as changed (point 4 of comment 8028140170).
      wrapped = "<other-session nonce=\"a1\" untrusted=\"true\">\nAnother record (JSON):\n    " &
        escaped & "\n</other-session nonce=\"a1\">"
      printed = escaped.parseJson.pretty  # JSON over many lines
    check checkCardsRelayed("Context.\n\n" & card & "\n\n" & group, [SIGNOFF]).len == 0
    for text in [escaped, nested, wrapped, printed]:
      check checkCardsRelayed(card & "\n\n" & group, text.leavesJson).len == 0
    check checkCardsRelayed(card, wrapped.replace("(75%)", "(70%)").leavesJson).len == 1
    for text in ["", "{", "[1", "Cards: {} and [].", "{\n[\n"]: check text.leavesJson == @[text]
    check checkCardsRelayed(card.replace("Keep** (75%)", "Keep** (70%)"), [SIGNOFF])
      .mapIt(it.rule) == @["koch.relayed-card"]
    check checkCardsRelayed(group.replace("412 green", "413 green"), [SIGNOFF]).len == 1
    check checkCardsRelayed(SIGNOFF_COORDINATOR, []).len == 0  # cell of table is no card


  test "card or block out of form is named as coordinator reads it (row 65 of #1525)":
    # Case as found on 2026-12-27: coordinator relayed block of #1938, whose bold line linked no
    #     pull request, and read its own finding only after Architect saw block.
    #   Domain: sign-off whole, with fault in block, in row, in card, in other part, and with part
    #       missing.
    #     Events are those of delegate, of result of its tools, of summary and of end of turn.
    #     Form of event is as `list_events` gave it on 2026-12-27; form of response is assumed.
    let
      line = SIGNOFF.splitLines.filterIt("/pull/" in it and it.startsWith("**["))[0]
      line_found = "**The flat list of nodes, #1938, ready at `178a0b65`.**"
      broken = SIGNOFF.replace(line, line_found)
    proc said(text: string): JsonNode =
      ## Render event of text that delegate said.
      %*{"assistant": {"uuid": "u", "internal_anthropic_catchall": {"message": {"content": [
        {"type": "text", "text": text}], "role": "assistant", "type": "message"}}}}
    proc called(text: string): JsonNode =
      ## Render event of call whose input holds text.
      %*{"assistant": {"internal_anthropic_catchall": {"message": {"role": "assistant", "content": [
        {"type": "tool_use", "name": "Write", "input": {"content": text}}]}}}}
    proc given(text: string): JsonNode =
      ## Render event of text that harness or tool gave delegate, as summary or result.
      %*{"user": {"internal_anthropic_catchall": {"message": {"role": "user", "content": [
        {"type": "tool_result", "content": [{"type": "text", "text": text}]},
        {"type": "text", "text": text}]}}}}
    proc ended(text: string): JsonNode =
      ## Render event that ends turn, which repeats its last text.
      %*{"result": {"internal_anthropic_catchall": {"subtype": "success", "result": text}}}
    proc response(events: varargs[JsonNode]): JsonNode =
      ## Render response of `list_events` over events, in words of tool.
      %*[{"type": "text", "text": "<other-session nonce=\"a1\">\nA record (JSON):\n    " &
        $(%*{"ccr": {"data": events.toSeq}}) & "\n</other-session nonce=\"a1\">"}]
    proc taken(response: JsonNode): seq[string] = response.textsSaid.checkFormTaken.messages
      ## Read each finding on form that coordinator gets with response.
    check broken != SIGNOFF
    check response(said(SIGNOFF)).taken == newSeq[string]()
    let whole = response(said(broken))
    for given in [whole, whole[0], whole[0]["text"], %*{"content": whole}]:
      check given.taken.len == 1 and "links its pull request" in given.taken[0]
      check line_found in given.taken[0]

    # Last sign-off that delegate said wins, whatever its calls, results and summaries quote.
    #   Case as found: reviewer of #1945 saw good block in input of call hide broken sign-off.
    for (events, count) in {
      @[said(broken), said("Working."), said(SIGNOFF), said("No change.")]: 0,
      @[said(SIGNOFF), said(broken)]: 1,
      @[called(broken), said(SIGNOFF)]: 0, @[called(SIGNOFF), said(broken)]: 1,
      @[said(broken), called(SIGNOFF)]: 1, @[said(SIGNOFF), given(broken)]: 0,
      @[said(broken), ended(SIGNOFF)]: 0, @[said(SIGNOFF), ended(broken)]: 1,
      @[said(broken), said("Read `## Sign-off`:\n\n## Sign-off\n\nNo part.")]: 1,
      @[said(broken), said(SIGNOFF_COORDINATOR)]: 1, @[said(SIGNOFF_COORDINATOR)]: 0,
      @[said("No sign-off here.")]: 0, @[said("```\n## Sign-off\n```\n")]: 0, @[]: 0,
    }:
      checkpoint $events
      check response(events).taken.len == count
    check JsonNode(nil).textsSaid.len == 0 and (%"plain").textsSaid.len == 0

    # Fault of each part of card and block is named, and one of part unrelayed is not.
    let
      row = "| ✅ 2. Gap list reads each baseline | `koch check` green |"
      card = "**⚠️ #310D1. Keep"
    for (changed, part) in {
      SIGNOFF.replace(LINE_WORK & "\n", ""): "one sentence",
      SIGNOFF.replace("draft, run", "open, run"): "state on bold line",
      SIGNOFF.replace("| Item | Evidence, or who acts |", "| Item | Evidence |"): "holds its rows",
      SIGNOFF.replace(row, row.replace("✅ ", "")): "opens first cell with state",
      SIGNOFF.replace(row, row & " |"): "holds two cells",
      SIGNOFF.replace(row, "| ✅ 2. Gap list reads each baseline | |"): "got empty cell",
      SIGNOFF.replace(row, row.replace("✅", "⬜")): "states sort",
      SIGNOFF.replace("checklist 6, #310D1", "checklist 6"): "names decision it waits on",
      SIGNOFF.replace("**Delay costs:**", "**Later:**"): "cost",
      SIGNOFF.replace(" (75%)", ""): "chance",
      SIGNOFF.replace("**I predict you choose a**", "**I guess a**"): "predict",
      SIGNOFF.replace("**I recommend a (85%)**", "**I like a**"): "recommend",
      SIGNOFF.replace(card, "### ⚠️ #310D1. Keep"): "names decision it waits on",  # reads as none
      SIGNOFF.replace(card, "### ⚠️ #310D1. Keep").replace("**ℹ️ #", "### ℹ️ #"):
        "writes `**Decisions:** None.`",
      SIGNOFF.replace("**Summary:**", "Summary:"): "got none for `**Summary:**`",
    }:
      checkpoint part
      check changed != SIGNOFF
      check response(said(changed)).taken.anyIt(part in it)
    let state = SIGNOFF.splitLines.filterIt(it.startsWith("**State:**"))[0]
    for changed in [
      SIGNOFF.replace(state, "**State:** ready"),  # no words of it are relayed
      SIGNOFF.replace("✅ 7. The request", "✅ 7. the request").replace("checklist 1, ", ""),
      SIGNOFF.replace("| ☑️ 6. ", "| ☑️ 9. "),  # number counts over whole sign-off
    ]:
      check changed != SIGNOFF
      check response(said(changed)).taken == newSeq[string]()
    check contextTaken([]).len == 0
    check "/refresh" in whole.textsSaid.checkFormTaken.contextTaken


  test "message of what waits holds its place, its acts, and number over each card (#1525)":
    # Row 34 of corrections of #1525. Cases as found on 2026-12-20: card with no name, chance, pick
    #     or cost of delay.
    #   Rows 44 and 45, on 2026-12-24: heading of number alone, and table with delegate third.
    # Domain: message whole, then each part of it missing, wrong or out of place, part by part.
    let
      card = SIGNOFF.split("**Decisions:**\n\n")[1].split("\n\n**ℹ️")[0]
      block_pull = SIGNOFF.split("---\n\n")[1].split("\n\n**Outside")[0]
      fact = "**ℹ️" & SIGNOFF.split("\n\n**ℹ️")[1].split("\n\n")[0 .. 1].join("\n\n")
      ronri = "[ronri](" & THREAD & ")"
      other = "[bangu](" & THREAD & "B)"
      head_4 = "### C4 · " & ronri & "\n\n"
      head_5 = "### C5 · " & other & "\n\n"
      table = "| # | Delegate | You do | What follows |\n| --- | --- | --- | --- |\n" &
        "| C4 | " & ronri & " | Merge the gap list | The page ships. |\n" &
        "| C5 | " & other & " | Decide #310D1 | The name stands. |\n" &
        "| C6 | " & ronri & " | Publish the release | The fetch works. |"
      table_before = "| # | You do | Delegate | What follows |\n| --- | --- | --- | --- |\n" &
        "| C4 | Merge the gap list | " & ronri & " | The page ships. |\n" &
        "| C5 | Decide #310D1 | " & other & " | The name stands. |"
      whole = ["## 2 of 4 · Lojban", "**Why together:** Both wait on one name.", table,
        head_4 & block_pull, head_5 & card, "**Reply like:** `merged C4, C5a`",
        "**Next:** curator, 2 steps."].join("\n\n") & "\n"
    check checkGroupsWhole(whole).messages == newSeq[string]()
    for kept in [
      whole.replace("**Why together:** Both wait on one name.\n\n", ""),  # one delegate alone
      whole.replace("\n\n**Next:** curator, 2 steps.", ""),  # last message
      whole.replace(head_5, head_5 & "My view differs: rename it.\n\n"),
      whole.replace(other, other & " and " & ronri),  # one question of two delegates
      whole.replace(head_5, "### C5 · " & ronri & ", " & other & "\n\n")  # in either order
        .replace("| C5 | " & other, "| C5 | " & other & " and " & ronri),
      whole.replace(card, card & "\n\n" & fact),  # fact stands below card or block of its act
      whole.replace(block_pull, block_pull & "\n\n" & fact & "\n\n" & fact.replace("D1", "D2")),
      whole & SIGNOFF_COORDINATOR,  # sign-off takes check of its own
      SIGNOFF_COORDINATOR,
      "Card #310D1 waits.\n",  # message that gives nothing whole
    ]:
      check checkGroupsWhole(kept).messages == newSeq[string]()
    for (broken, part) in [
      (whole.replace("## 2 of 4 · Lojban\n\n", ""), "place in queue"),
      (whole.replace("## 2 of 4 · Lojban", "**Group 1. Lojban.**"), "place in queue"),
      (whole.replace("## 2 of 4 · Lojban", "## 2 of 4 ·"), "place in queue"),  # no name
      (whole.replace("**Reply like:** `merged C4, C5a`\n\n", ""), "gives line `**Reply like:**`"),
      (whole.replace(table & "\n\n", ""), "numbers its steps in table"),
      (whole.replace("| You do |", "| Act |"), "numbers its steps in table"),  # word before #1967
      (whole.replace(table, table_before), "in this order"),
      (whole.replace(head_4, "### C4\n\n"), "link of its delegate"),
      (whole.replace(head_4, "### C4 · ronri\n\n"), "link of its delegate"),
      (whole.replace(head_5, "### C5 · " & ronri & "\n\n"), "link of its delegate"),
      (whole.replace("| " & other & " |", "| bangu |"), "link of its delegate"),
      (whole.replace("| " & other & " |", "| bangu |").replace(head_5, "### C5 · bangu\n\n"),
        "link of its delegate"),  # neither links
      (whole.replace("| C5 | " & other, "| C5 | " & other & " and " & ronri),
        "link of its delegate"),  # heading gives first alone
      (whole.replace(head_5, "### C5 · [ronri](" & THREAD & "B)\n\n"), "link of its delegate"),
      (whole.replace(head_5, "### C5 " & other & "\n\n"), "link of its delegate"),  # no ` · `
      (whole.replace(head_4 & block_pull, "@").replace(head_5 & card, head_4 & card)
        .replace("@", head_5 & block_pull), "block under step"),  # headings swapped whole
      (whole.replace(table, table_before).replace(head_5 & card & "\n\n", ""), "none for `C5`"),
      (whole.replace("### C5", "### 5"), "stands under heading"),  # row 47: number with no letter
      (whole.replace("Publish the release", "Say yes to the release"), "opens with `Decide`"),
      (whole.replace("Publish the release", "**Allow** the release"), "opens with `Decide`"),
      (whole.replace("Decide #310D1", "Decide the name"), "names its decision"),
      (whole.replace("| C6 |", "| 6 |"), "cell `#` of table of steps"),
      (whole.replace("| C6 |", "| Put off |"), "cell `#` of table of steps"),
      (whole.replace("`merged C4, C5a`", "`merged 4, 5a`"), "names each step by its number"),
      (whole.replace("`merged C4, C5a`", "`merged C4, 5a`"), "names each step by its number"),
      (whole & "\n**Reply like:** `5a`\n", "names each step by its number"),  # one line hides none
      (whole.replace(head_4 & block_pull & "\n\n", fact & "\n\n").replace(head_5 & card, ""),
        "stands under heading"),  # fact with no block or card above
      (whole.replace(head_4, ""), "stands under heading"),
      (whole.replace(head_5, ""), "stands under heading"),
      (whole.replace(head_5, head_5 & "One.\n\nTwo.\n\n"), "stands under heading"),
      (whole.replace(head_5 & card & "\n\n", ""), "got none for `C5`"),
      (whole.replace("### C5", "### C7"), "got none for `C7`"),
      (whole.replace("### C5", "### C7"), "got none for `C5`"),
      (whole.replace("**⚠️ #310D1. ", "**⚠️ D1. "), "names its home first"),
      (whole.replace("**Delay costs:**", "**Later:**"), "cost"),
      (whole.replace("draft, run", "open, run"), "state on bold line"),
      (whole.replace(LINE_WORK & "\n", ""), "one sentence"),
      # Card with no name of its own, or in no bold, reads as no card, so its act tells.
      (whole.replace("**⚠️ #310D1. ", "**⚠️ "), "got none for `C5`"),
      (whole.replace("**⚠️ #310D1. ", "### ⚠️ #310D1. "), "got none for `C5`"),
      (whole.replace("| Item | Evidence, or who acts |\n| --- | --- |\n", ""), "table"),
    ]:
      checkpoint part
      check broken != whole
      check checkGroupsWhole(broken).messages.anyIt(part in it)

    # Block that never came tells that Architect most likely never saw it, and no other part does.
    #   Message in two turns reads whole in last one (row 55).
    let lost = checkGroupsWhole(whole.replace(head_5 & card & "\n\n", "")
      .replace("**Reply like:**", "**Answer:**"))
    check lost.filterIt("never saw it" in it.help).mapIt(it.toLine).allIt("none for `C5`" in it)
    check lost.countIt("never saw it" in it.help) == 1 and lost.len > 1
    let
      directory = createTempDir("delegations_", "_two_turns")
      path = directory / "log.jsonl"
      parts = whole.split(head_5)
      timer = $(%*{"type": "assistant", "message": {"content": [{"type": "tool_use", "id": "t",
        "name": "Bash", "input": {"command": "sleep 5", "run_in_background": true}}]}}) & "\n"
      first = lineUser("Next.", "human") & timer & lineSaid(parts[0])
      wake = lineUser("<task-notification>", "task-notification")
    defer: removeDir(directory)
    proc read(lines: string): seq[string] =
      ## Read each finding on whole group that hook logs for last turn of lines.
      removeFile(path)
      discard verdictStop(
        lines.parseTurn(is_coordinator = true), COORDINATOR, path, "t1", [], [], [], false
      )
      readFile(path).splitLines.filterIt("koch.whole-group" in it)
    check read(first).len == 0
    check read(first & wake & lineSaid(head_5 & parts[1])).len == 0
    check read(first & wake & lineSaid(parts[1])).anyIt("never saw it" in it)
    check read(first & wake & timer & lineSaid(head_5) & wake & lineSaid(parts[1])).len == 0

    # Table in earlier order gives one finding, since its acts still read.
    check checkGroupsWhole(whole.replace(table, table_before)).len == 1


  test "list of delegates holds each live thread once, in its order (rows 53 and 54 of #1525)":
    # Form of message that coordinator gave on 2026-12-24 at 21:04 UTC, with fewer delegates.
    const status = "SESSION_STATUS_"
    func thread(id, state: string): string =
      ## Write thread as list of threads gives it.
      "{\"id\":\"session_" & id & "\",\"title\":\"curator/" & id & "\",\"session_status\":\"" &
        status & state & "\"}"
    func row(time, id: string): string =
      ## Write row of delegate, with link to its thread.
      "| " & time & " | [" & id & "](https://claude.ai/code/session_" & id & ") | Its work |\n"
    func lineThreads(threads: openArray[string]; tool = "list_sessions"; is_plain = false): string =
      ## Write call of tool and its result, which gives threads in list of texts or as plain text.
      let
        listed = "Words of tool.\n    {\"ccr\":{\"data\":[" & threads.join(",") & "]}}\n"
        content = if is_plain: %listed else: %*[{"type": "text", "text": listed}]
      $(%*{"type": "assistant", "message": {"content": [{"type": "tool_use", "id": "id_" & tool,
        "name": "mcp__claude-code-remote__" & tool, "input": {}}]}}) & "\n" &
        $(%*{"type": "user", "message": {"content": [{"type": "tool_result",
          "tool_use_id": "id_" & tool, "content": content}]}}) & "\n"
    proc turnListing(message: string, threads: openArray[string]): Turn =
      ## Read turn that lists threads, then says message.
      (lineUser("Next.", "human") & threads.lineThreads & lineSaid(message))
        .parseTurn(is_coordinator = true)
    proc read(message: string; threads: varargs[string]): seq[string] =
      ## Read findings of message over threads that its turn lists.
      checkListDelegates(message, message.turnListing(threads).threads).messages
    const
      ids = ["01A", "01B", "01C", "01D", "01E", "01F"]
      working = "| When (UTC) | Delegate | Works on |\n| --- | --- | --- |\n"
      inactive = "| Since (UTC) | Delegate | Last work |\n| --- | --- | --- |\n"
      legend = "⛔ waits on a merge · ⚠️ waits on an answer · ⏳ under way\n\n"
      line_group = " · One profiler that each project can import."
      group_a = "**[Profilers (#1698)](https://x/issues/1698)**" & line_group & "\n\n" & working &
        row("⛔ **Ready**", "01A") & row("⚠️ **Ready**", "01B") & row("⏳ by 21:45", "01B") &
        row("⏸️ 21:45", "01A") & "\n"
      group_b = "**[Lojban (#1605)](https://x/issues/1605)** · Tools that share one tree.\n\n" &
        working & row("🚫 **Overdue**", "01C") & row("⏳ 22:45", "01C") & "\n"
      own = "## On their own\n\n" & working & row("⏳ 22:00", "01D") & row("⏸️ 27 Dec", "01A") &
        row("⏳ by 3 Jan", "01D") & "\n"
      rest = "## Inactive\n\n" & inactive & row("☑️ 12:19", "01E") & row("☑️ 12:02", "01E") &
        row("☑️ 12-23 13:08", "01F") & row("☑️ 12-22 14:00", "01F") & "\n"
      close = "**Waits on you:** C62.\n\n**Working:** my next read is at 21:45 UTC.\n"
      whole = "It is done.\n\n" & legend & "## Groups\n\n" & group_a & group_b & own & rest & close
    let live = ids.mapIt(thread(it, "IDLE")) & thread("01G", "ARCHIVED")
    check read(whole, live).len == 0
    check read(whole.replace("## Groups\n\n" & group_a & group_b, ""),
      live[0], live[3], live[4], live[5]).len == 0  # no group
    check read(whole.replace(rest, "").replace(own, ""), live[0 .. 2]).len == 0
    check read(whole.replace("\xEF\xB8\x8F", ""), live).len == 0  # markers with no selector
    check read(whole & "\n## 1 of 4 · Curator\n\n**[One](https://x)** stands.\n\n| # | Act |\n",
      live).len == 0  # message of what waits below list
    check read("Nothing waits.\n", live).len == 0  # message of other kind
    check read("```\n## Groups\n```\n", live).len == 0  # example inside fence
    for title in ["coordinator", "coordinator: check rules", "Plan of week"]:  # no delegate
      check read(whole, live & ("{\"id\":\"session_9\",\"title\":\"" & title &
        "\",\"session_status\":\"X\"}")).len == 0
    check read(whole, live & ("{\"id\":\"session_9\",\"title\":\"contrib/bangu/rickuhi\"," &
      "\"session_status\":\"X\"}")).anyIt("`contrib/bangu/rickuhi` in neither" in it)
    check read(whole.replace(line_group, " · " & "word ".repeat(24) & "end."), live).len == 0
    check read(whole.replace("by 3 Jan", "26 May"), live).len == 0  # five months ahead
    check read(whole.replace("12-22 14:00", "07-22 14:00"), live).len == 0  # five months before
    check read(whole.replace("by 21:45", "by \t21:45"), live).len == 0  # tab raises nothing
    for (broken, part) in [
      (whole.replace(line_group, ""), "says what it is for"),
      (whole.replace(line_group, " ·"), "says what it is for"),
      (whole.replace(line_group, "\n\nOne profiler."), "says what it is for"),  # line of its own
      (whole.replace(line_group, " · " & "word ".repeat(25) & "end."), "says what it is for"),
      (whole.replace("**[Lojban (#1605)](https://x/issues/1605)**", "**Lojban**"),
        "links its shared issue"),
      (whole.replace(group_b & own, own & group_b), "`curator/01C` in neither"),  # group too low
      (whole.replace(own & rest, rest & own), "stand in order `## Groups`"),
      (whole.replace(group_a & group_b, group_b & group_a), "stand in order of first row"),
      (whole.replace("## Groups\n\n", "## Groups\n\n" & working & row("⛔ **Ready**", "01A") & "\n"),
        "of its own"),
      (whole.replace(working & row("⏳ 22:00", "01D"), "| When | Delegate | Works on |\n| --- | " &
        "--- | --- |\n" & row("⏳ 22:00", "01D")), "under `## On their own` has columns"),
      (whole.replace("| Last work |", "| Work |"), "under `## Inactive` has columns"),
      (whole.replace("| ⛔ **Ready** |", "| **Ready** |"), "holds `⛔ **Ready**`"),
      (whole.replace("| ⛔ **Ready** |", "| ⛔ Ready |"), "holds `⛔ **Ready**`"),
      (whole.replace("| ⛔ **Ready** |", "| ⏳ **Ready** |"), "holds `⛔ **Ready**`"),
      (whole.replace("| 🚫 **Overdue** |", "| ⚠️ **Overdue** |"), "holds `⛔ **Ready**`"),
      (whole.replace("| ⏳ 22:45 |", "| 22:45 |"), "holds `⛔ **Ready**`"),
      (whole.replace("| ⏳ 22:45 |", "| ⛔ 22:45 |"), "holds `⛔ **Ready**`"),
      (whole.replace("| ⏳ 22:45 |", "| ☑️ 22:45 |"), "holds `⛔ **Ready**`"),
      (whole.replace("| ⏳ 22:45 |", "| ⏳ |"), "holds `⛔ **Ready**`"),
      (whole.replace("| ⏳ 22:45 |", "| ⏳ 22:45 (21:00 to 23:00) |"), "holds `⛔ **Ready**`"),
      (whole.replace("| ⏳ 22:45 |", "| ⏳ 12-24 22:45 |"), "holds `⛔ **Ready**`"),  # other table
      (whole.replace("| ⏸️ 27 Dec |", "| ⏸️ 27 December |"), "holds `⛔ **Ready**`"),
      (whole.replace("| ⏸️ 27 Dec |", "| ⏸️ Dec 27 |"), "holds `⛔ **Ready**`"),
      (whole.replace("| ⏸️ 27 Dec |", "| ⏸️ ab Dec |"), "holds `⛔ **Ready**`"),
      (whole.replace("| ⏸️ 27 Dec |", "| ⏸️ 270 Dec |"), "holds `⛔ **Ready**`"),
      (whole.replace("| ⏳ 22:45 |", "| more | ⏳ 22:45 |"), "has 3 cells"),
      (whole.replace(own, "## On their own\n\n"), "has columns"),  # no table
      (whole.replace("| ☑️ 12:19 |", "| 12:19 |"), "holds `☑️ 11:06`"),
      (whole.replace("| ☑️ 12:19 |", "| ⏳ 12:19 |"), "holds `☑️ 11:06`"),
      (whole.replace("| ☑️ 12:19 |", "| ☑️ 12:19 UTC |"), "holds `☑️ 11:06`"),
      (whole.replace("| ⛔ **Ready** |", "| ⏳ 23:00 |"), "that comes first"),
      (whole.replace("| 🚫 **Overdue** |", "| ⏳ 23:00 |"), "that comes first"),
      (whole.replace("| ⏳ 22:00 |", "| ⏳ 28 Dec |"), "that comes first"),
      (whole.replace("| ⏸️ 27 Dec |", "| ⏸️ 4 Jan |"), "that comes first"),
      (whole.replace("27 Dec", "26 May").replace("by 3 Jan", "27 Dec"), "that comes first"),
      (whole.replace("| ☑️ 12:19 |", "| ☑️ 12:01 |"), "stopped last"),
      (whole.replace("| ☑️ 12:19 |", "| ☑️ 12-22 12:19 |"), "stopped last"),
      (whole.replace("| ☑️ 12-23 13:08 |", "| ☑️ 12-22 13:08 |"), "stopped last"),
      (whole.replace("| ☑️ 12-22 14:00 |", "| ☑️ 01-02 14:00 |"), "stopped last"),  # year turned
      (whole.replace(close, "").strip & "\n" & row("☑️ 12-01 09:00", "01A"), "/01A` in both"),
    ]:
      checkpoint part
      check broken != whole
      check read(broken, live).anyIt(part in it)
    check read(whole).anyIt("reads their threads first" in it)  # older list given again
    for id in ids:  # each thread in no table, exhaustive
      check read(whole.replace("session_" & id, "session_01H"), live) ==
        @["each live thread stands above `## Inactive` or in it, and not in both " &
          "(COORDINATOR.md, Give what waits); got `curator/" & id & "` in neither"]
    # Stop logs form of list for coordinator alone, and refuses no turn for it.
    let directory = createTempDir("delegations_", "_lists")
    defer: removeDir(directory)
    let
      path = directory / "log.jsonl"
      verdict = verdictStop(whole.turnListing([]), COORDINATOR, path, "t1", [], [], [], false)
    check "koch.delegate-list" in readFile(path) and "koch.delegate-list" notin verdict

    # List of threads counts alone, in either form of result, with each thread read beside it.
    #   Transcript of other delegate that turn reads can quote its own list, which counts for none.
    #   Read of one thread leaves out each other one, and list read for message before is old.
    proc countThreads(lines: string): int =
      ## Count threads of turn that lines give after message of Architect.
      (lineUser("Next.", "human") & lines & lineSaid(whole)).parseTurn(is_coordinator = true)
        .threads.len
    check live.lineThreads.countThreads == ids.len
    check live.lineThreads(is_plain = true).countThreads == ids.len
    check live.lineThreads("list_events").countThreads == 0
    check (live.lineThreads & [thread("01H", "IDLE")].lineThreads("list_events"))
      .countThreads == ids.len
    check live.lineThreads("get_session").countThreads == 0
    check (live[0 .. 1].lineThreads & live[2 .. 3].lineThreads("get_session")).countThreads == 4
    check (live.lineThreads & lineUser("List them.", "human")).countThreads == 0

    # Later state of one thread wins.
    check read(whole, live & thread("01H", "RUNNING") & thread("01H", "ARCHIVED")).len == 0


  test "coordinator suggests group below its list or in its sign-off, with evidence (row 77)":
    # Architect had to ask each time which group would help, so section for it stands unasked.
    #   Domain: each place, number of items, each kind of item, and each link taken out.
    func thread(id: string): string = "[" & id & "](https://claude.ai/code/session_" & id & ")"
      ## Write link to thread of delegate.
    func issue(number: int): string =
      ## Write link to issue on GitHub.
      "[case (#" & $number & ")](https://github.com/o/r/issues/" & $number & ")"
    let
      adding = "- **Add Voice** · " & thread("01A") & ", " & thread("01B") & ". Both need it, as " &
        issue(1) & " and\n  " & issue(2) & " show.\n"
      retiring = "- **Retire Fonts**. Its work ended, and " & issue(3) & " closes.\n"
      linked = "- **Retire [Fonts (#3)](https://github.com/o/r/issues/3)**. Its work ended.\n"
      label = "**Groups to change:**\n\n"
      section = label & adding & retiring & "\n"
      list = "None waits.\n\n## Inactive\n\n| Since (UTC) | Delegate | Last work |\n" &
        "| --- | --- | --- |\n| ☑️ 12:19 | " & thread("01A") & " | One. |\n\n"
      signoff = SIGNOFF_COORDINATOR.replace("**Needs nothing", section & "**Needs nothing")
    proc read(message: string): seq[string] = checkGroupsSuggested(message).messages
      ## Read findings of message.
    check signoff != SIGNOFF_COORDINATOR
    for message in [
      signoff,
      list & section,
      list & "**Moved:** One took 5 min more.\n\n" & section & SIGNOFF_COORDINATOR,
      list & label & adding,
      list & label & retiring,
      list & label & linked,
      list,
      SIGNOFF_COORDINATOR,
      "```md\n" & section & "```\n",  # example inside fence
    ]:
      checkpoint message
      check message.read.len == 0
    for message in [signoff, SIGNOFF_COORDINATOR]:
      check checkSignoffCoordinator(message).messages == newSeq[string]()
    check checkSignoffCoordinator(
      SIGNOFF_COORDINATOR.replace("**Reply like:**", section & "**Reply like:**")
    ).messages.anyIt("stands out of order" in it)
    check checkSignoffCoordinator(signoff.replace("**Recorded:**", "- One.\n\n**Recorded:**"))
      .messages.anyIt("nothing else" in it)  # list below other part

    for (message, said) in [
      (section, "stands below list"),
      ("## 1 of 2 · Bangu\n\n" & section, "stands below list"),  # message of what waits
      (list & "## 1 of 2 · Bangu\n\n" & section, "stands below list"),
      (section & list, "stands below list"),
      (list.replace("Inactive", "Groups") & section & list, "stands below list"),  # inside list
      (list.replace("| Since", section & "| Since"), "stands below list"),  # above its table
      ("## Groups\n\n" & section & "**[Lojban " & issue(4)[5..^1] & "** · Tools.\n",
        "stands below list"),  # above group
      (list & section & signoff, "holds section `**Groups to change:**` once"),
      (list & label & "No change.\n", "1 to 2 items"),
      (list & "**Groups to change:** none\n", "1 to 2 items"),
      (list & label & adding & retiring & linked, "1 to 2 items"),
      (list & label & adding.replace("Add Voice", "Voice"), "opens with `**Add <name>**`"),
      (list & label & adding.replace("Add Voice", "Add "), "opens with `**Add <name>**`"),
      (list & label & adding.replace("**", ""), "opens with `**Add <name>**`"),
      (list & label & adding.replace(", " & thread("01B"), ""), "links 2 of them"),
      (list & label & adding.replace(thread("01B"), thread("01A")), "links 2 of them"),
      (list & label & adding.replace(issue(2), "the other"), "links 2 of them"),
      (list & label & adding.replace(issue(2), issue(1)), "links 2 of them"),  # one case twice
      (list & label & "- **Add Voice** · " & thread("01A") & ", " & thread("01B") & ". " &
        issue(1) & ", " & issue(2) & ".\n", "says what its delegates"),  # links with no words
      (list & label & retiring.replace(issue(3), "its issue"), "says what ended"),
      (list & label & linked.replace(". Its work ended", ""), "says what ended"),
      (list & label & "- **Retire Fonts**. " & issue(3) & ".\n", "says what ended"),
    ]:
      checkpoint message
      check message.read.len == 1
      check message.read.anyIt(said in it)

    # Stop logs it for coordinator alone, and refuses no turn for it.
    let directory = createTempDir("delegations_", "_suggested")
    defer: removeDir(directory)
    let path = directory / "log.jsonl"
    for (branch, is_logged) in {COORDINATOR: true, BRANCH: false}:
      removeFile(path)
      let
        lines = lineUser("Status?", "human") & lineSaid(section)
        turn = lines.parseTurn(is_coordinator = branch == COORDINATOR)
        verdict = verdictStop(turn, branch, path, "t1", [], [], [], false)
      check "koch.suggested-group" notin verdict
      check (fileExists(path) and "koch.suggested-group" in readFile(path)) == is_logged


  test "coordinator signs off below list and below answer that posted (row 59 of #1525)":
    # Architect had no sign-off from 2026-12-24 at 18:40 to 2026-12-25 at 12:28 UTC.
    #   Each turn gave acts or list, and neither had one.
    #   Domain: message that opened turn, what turn posted, and what its message gives.
    func lineCall(command: string; is_timer = false): string =
      ## Write call of Bash, as timer in background too.
      $(%*{"type": "assistant", "message": {"content": [{"type": "tool_use", "id": "c",
        "name": "Bash", "input": {"command": command, "run_in_background": is_timer}}]}}) & "\n"
    func listUnder(heading: string): string =
      ## Write list of delegates that holds one section, under heading.
      "None waits.\n\n" & heading & "\n\n| Since (UTC) | Delegate | Last work |\n" &
        "| --- | --- | --- |\n| ☑️ 12:19 | [knower](https://claude.ai/code/session_01A) | One. |\n"
    const
      working = "\n\n**Working:** my next read is at 21:45 UTC.\n"
      list = listUnder("## Inactive")
      acts = "## 1 of 1 · Bangu\n\n| # | Delegate | You do | What follows |\n" &
        "| --- | --- | --- | --- |\n" &
        "| C5 | [bangu](https://claude.ai/code/session_01A) | Merge #316 | Its page. |\n"
    let
      asked = lineUser("Next.", "human")
      woken = lineUser("<task-notification>", "task-notification")
      post = lineCall("gh api repos/o/r/issues/1/comments -f body='**Ruling on #1D1: a.**'")
      signed = asked & post & lineSaid(SIGNOFF_COORDINATOR)
      timer = lineCall("sleep 5", is_timer = true)
      queued = lineArchitect("C5 done", is_queued = true)  # typed while turn runs
      broken = acts.replace("What follows", "Then")  # form that log reports
      failed = $(%*{"type": "user", "message": {"content": [{"type": "tool_result",
        "tool_use_id": "c", "is_error": true, "content": "422"}]}}) & "\n"
    proc verdict(lines: string; branch = COORDINATOR): string =
      ## Render what stop says of last turn of lines.
      verdictStop(
        lines.parseTurn(is_coordinator = branch == COORDINATOR), branch, "", "t1", [], [], [], false
      )
    proc owed(lines: string; branch = COORDINATOR): bool =
      ## Decide whether stop asks last turn of lines for sign-off that it owes.
      "sign-off below it" in lines.verdict(branch)
    check (asked & lineSaid(list & working)).owed
    check (woken & lineSaid(list & working)).owed  # list that wake brings
    check (asked & post & lineSaid("Recorded." & working)).owed
    check (asked & post & timer & lineSaid("Recorded.") & woken & lineSaid("It." & working)).owed
    check (woken & queued & post & lineSaid("Recorded." & working)).owed  # answer inside turn
    check (signed & queued & post & lineSaid("Recorded." & working)).owed
    check (signed & asked & post & lineSaid("Recorded." & working)).owed
    for heading in ["## Groups", "## On their own", "## Inactive"]:  # each section, exhaustive
      check (asked & lineSaid(listUnder(heading) & working)).owed
    for lines in [
      asked & lineSaid(list & SIGNOFF_COORDINATOR),
      asked & post & lineSaid("Recorded." & SIGNOFF_COORDINATOR),
      asked & post & lineSaid(acts & working),  # acts have none, also after post
      asked & lineSaid(list & acts & working),  # and below list
      asked & post & timer & lineSaid(acts) & woken & lineSaid("**Reply like:** `merged C5`"),
      asked & post & timer & lineSaid("Recorded." & working),  # next turn goes on
      asked & lineCall("git status") & lineSaid("It is done." & working),  # nothing posted
      woken & post & lineSaid("Posted." & working),  # no answer to Architect
      signed & woken & lineSaid("It." & working),
      # Sign-off that stands already serves its whole message, over own timer and later call.
      asked & timer & lineSaid(list & SIGNOFF_COORDINATOR) & woken & lineSaid("No change."),
      asked & post & timer & lineSaid(SIGNOFF_COORDINATOR) & woken & lineSaid("No change."),
      asked & lineSaid(list & SIGNOFF_COORDINATOR) & lineCall("ls") & lineSaid("It."),
      signed & lineCall("ls") & lineSaid("It." & working),
      signed & queued & lineSaid("It is done." & working),
      # Fault of form is for log, and acts stand there still.
      asked & post & lineSaid(broken & working),
      asked & lineSaid(list & broken & working),
      asked & post & failed & lineSaid("It failed." & working),  # nothing arrived on GitHub
      # Neither later wake nor later message goes on with answer before it.
      asked & lineSaid("Read." & working) & woken & post & lineSaid("Posted." & working),
      asked & post & lineSaid("Recorded." & working) & asked & lineSaid("It is done." & working),
    ]:
      checkpoint lines
      check not lines.owed
    check not (asked & post & lineSaid(list & working)).owed(BRANCH)  # other role

    # Refusal asks for sign-off alone, since working line below it stops compaction (row 60).
    #   Message with neither close takes same words, and not those that allow working line.
    for lines in [
      asked & lineSaid(list & working), asked & post & lineSaid("Recorded."), asked & lineSaid(list)
    ]:
      checkpoint lines
      check "with no working line" in lines.verdict
      check "else with working line" notin lines.verdict
    check "else with working line" in (woken & post & lineSaid("Posted.")).verdict  # none is owed

    # List with sign-off below it needs no closing lines of its own.
    let whole = list & SIGNOFF_COORDINATOR
    check checkListDelegates(whole, [(id: "session_01A", title: "curator/knower")]).len == 0
    check checkSignoffCoordinator(whole).messages ==
      checkSignoffCoordinator(SIGNOFF_COORDINATOR).messages
    check checkGroupsWhole(whole).len == 0


  test "message giving two merges or more follows run of `koch merges` in their order (#1525)":
    # Case as found on 2026-12-25: two pull requests given as free of conflict conflicted once
    #     those before them merged (row 61 of #1525).
    #   Sign-off of their delegate gave same order, and named no conflict either.
    #   Domain: sign-off of delegate, message and sign-off of coordinator.
    #     Each with no run, run over them, run in other order, and run that names conflict.
    const
      refusal = "Test order of merges"
      held = "actual=\"#340\" message=\"message gives no merge that conflicts"
    let
      asked = lineUser("Status?", "human")
      woken = lineUser("<task-notification>", "task-notification")
    func printed(tested: openArray[int]; conflicting: openArray[int] = []): string =
      ## Write what run prints, by proc that prints it.
      linesTrials("origin/main", "0123456789abcdef", tested.mapIt(Trial(
        head: Head(name: "#" & $it, commit: "0123456789abcdef"),
        conflicts:
          if it in conflicting: @[Conflict(ancestor: "0123456789", paths: @["a.txt"])] else: @[],
      ))).join("\n")
    func run(output: string; command = "nim r --hints:off koch merges 331 340"): string =
      ## Write call of Bash and its result; run that names conflict exits 1, so harness marks it.
      let
        id = "c" & $output.len & $command.len
        call = %*{"type": "assistant", "message": {"content": [{"type": "tool_use", "id": id,
          "name": "Bash", "input": {"command": command}}]}}
        answer = %*{"type": "user", "message": {"content": [{"type": "tool_result",
          "tool_use_id": id, "is_error": "conflicts" in output,
          "content": [{"type": "text", "text": output}]}]}}
      $call & "\n" & $answer & "\n"
    proc verdict(lines: string; branch = BRANCH): string =
      ## Render what stop says of last turn of lines.
      verdictStop(
        lines.parseTurn(is_coordinator = branch == COORDINATOR), branch, "", "t1", [], [], [], false
      )

    # Read order of delegate from Next step of its sign-off, over its ready pull requests.
    let
      opening = "**[The gap list (#331)](https://github.com/mraxilus/delegations/pull/331), "
      group = SIGNOFF.split("---\n\n")[1].split("**Outside")[0].replace("draft, run", "ready, run")
      other = group.replace("331", "340")
      parts = SIGNOFF.replace(opening & "draft", opening & "ready")
        .replace("**Outside", other & "**Outside").split("**Next step:**")
      two = parts[0] & "**Next step:** Architect: merge #331, then #340, and rule on #310D1.\n"
    check "koch merges 331 340`" in (asked & lineSaid(two)).verdict
    check "koch.merge-order" in (asked & lineSaid(two)).verdict
    for lines in [
      run(printed([331, 340])),
      run(printed([331, 340]), "./koch merges 331 340 2>&1 | tail"),
      run(printed([331, 340, 350])),  # merge after both changes neither
      run(printed([331, 350, 340], [350])),  # run leaves out head that conflicts
      run(printed([331, 340], [340])) & run(printed([331, 340])),  # last run decides
      run(printed([331, 340]).splitLines[^1], "nim r koch merges 331 340 | tail -1"),
    ]:
      checkpoint lines
      check refusal notin (asked & lines & lineSaid(two)).verdict
    for lines in [
      run(printed([340, 331])),
      run(printed([350, 331, 340])),  # run merged both after third one
      run(printed([331])),
      run(printed([331, 350, 340])),
      run("Command running in background with ID: b1."),
      run(printed([331, 340]), "cat notes.md"),  # text that quotes run is none
      run(printed([331, 340]), "nim r koch hook start"),
      run(printed([331, 340])) & woken,  # `main` can move between two turns
    ]:
      checkpoint lines
      check "no such run for `#331, #340`" in (asked & lines & lineSaid(two)).verdict
    let conflicting = run(printed([331, 340], [340]))
    check held in (asked & conflicting & lineSaid(two)).verdict
    check held in (asked & run(printed([331, 340])) & conflicting & lineSaid(two)).verdict
    # Head that run left out before it changes nothing, so conflict is known.
    check held in (asked & run(printed([350, 331, 340], [350, 340])) & lineSaid(two)).verdict
    for named in [
      "**Summary:** #340 conflicts with #331.",
      "**Summary:** Both are done.\nOnce #331 merged, [it\n(#340)](https://x/pull/340) conflicts.",
      "**Summary:** #340 then conflicts, so this delegate takes `main` first.",
    ]:
      checkpoint named
      let text = two.replace("**Summary:**", named)
      check refusal notin (asked & conflicting & lineSaid(text)).verdict
    check refusal notin (asked & conflicting & lineSaid(
      two.replace("| ✅ 7.", "| ⬜ 7. #340 waits for `main` | conflicts with #331 |\n| ✅ 8.")
    )).verdict
    # Words that deny conflict, or speak of other one, name none (review of #1836).
    for unnamed in [
      "**Summary:** #340 merges with no conflicts.", "**Summary:** #340 never conflicts.",
      "**Summary:** I fixed the conflicts of #340 with `main`.",
      "**Summary:** #340 merges. #331 conflicts.", "**Summary:** #340 has no conflict.",
      "**Summary:** #3401 conflicts.",
    ]:
      checkpoint unnamed
      check held in (asked & conflicting & lineSaid(two.replace("**Summary:**", unnamed))).verdict

    # Read each form of actor, order as step gives it, and pull request of other role by its link.
    let ran_two = run(printed([331, 340]))
    for step in [
      "The Architect merges #331, then #340.", "**Architect**: merge #331, then #340.",
      "`Architect`: Merge #331 and #340.", "Architect: merge #331, then #340. #331 comes first.",
    ]:
      checkpoint step
      let text = parts[0] & "**Next step:** " & step & "\n"
      check "koch merges 331 340`" in (asked & lineSaid(text)).verdict
      check refusal notin (asked & ran_two & lineSaid(text)).verdict
    for (step, order) in [
      ("merge #340, then #331.", "340 331"),
      ("merge [it (#350)](https://github.com/o/r/pull/350) of curator, then #331.", "350 331"),
    ]:
      checkpoint step
      check ("koch merges " & order & "`") in
        (asked & ran_two & lineSaid(parts[0] & "**Next step:** Architect: " & step & "\n")).verdict

    # Ask for no run where sign-off gives no two merges.
    for text in [
      two.replace("then #340, and rule on #310D1", "after which this delegate moves #340"),
      two.replace("Architect: merge", "contributor/bangu/ricysoho: merge `main` into"),
      two.replace("merge #331, then #340, and rule on #310D1", "rule on #310D1, for #331 and #340"),
      two.replace("then #340, and rule on #310D1", "then rule on #340D1"),
      two.replace("then #340", "then read [the case (#320)](https://github.com/o/r/issues/320)"),
      two.replace("then #340, and", "and"),
      two.replace("Architect: merge #331, then #340", "this delegate: merge main into #331, #340"),
      two.replace("/340), ready", "/340), draft"),
      two.replace("then #340, and rule on #310D1", "which closes #320 and #332"),
      SIGNOFF,
      "Merge #331, then #340.\n",
    ]:
      checkpoint text
      check refusal notin (asked & lineSaid(text)).verdict

    # Read order of coordinator from its table of acts and its sign-off.
    func act(number, pull: int; verb = "Merge"; closing = ""): string =
      ## Write row of table of acts, whose cell names issue beside pull request that it links.
      "| C" & $number & " | [curator](" & THREAD & ") | " & verb & " [the hooks (#" & $pull &
        ")](https://github.com/o/r/pull/" & $pull & "), as #9 asks" & closing & " | It lands. |\n"
    let
      header = "| # | Delegate | You do | What follows |\n| --- | --- | --- | --- |\n"
      given = "## 1 of 2 · Lojban\n\n" & header & act(1, 331) & act(2, 340) &
        "\n**Reply like:** `merged C1`\n"
      ran = run(printed([331, 340]))
      row = SIGNOFF_COORDINATOR.splitLines.filterIt(it.startsWith("| C1 |"))[0]
      signed = SIGNOFF_COORDINATOR.replace("#1540", "#331").replace("/1540", "/331")
        .replace(row.replace("1540", "331"), row.replace("1540", "331") & "\n" &
          row.replace("1540", "340").replace("| C1 |", "| C2 |"))
    for text in [
      given, signed, given & "\n" & signed, given.replace("| Merge", "| **Merge**"),
      given.replace("| Merge", "| Merge:"),
    ]:
      checkpoint text
      check "koch merges 331 340`" in (asked & lineSaid(text)).verdict(COORDINATOR)
      check refusal notin (asked & ran & lineSaid(text)).verdict(COORDINATOR)
      # Coordinator gives first alone, whatever its words say of conflict.
      check held in
        (asked & conflicting & lineSaid(text & "\n#340 conflicts.\n")).verdict(COORDINATOR)
    for text in [
      given.replace(act(2, 340), ""),
      given.replace(act(2, 340), act(2, 340, closing = " (put off)")),
      given.replace(act(2, 340), act(900, 340)),  # number alone tells act put off (row 63)
      given.replace(act(2, 340), act(2, 340, "Look at")),
      given.replace(act(2, 340), act(2, 340, "Wait for")),
      SIGNOFF_COORDINATOR,
    ]:
      checkpoint text
      check refusal notin (asked & lineSaid(text)).verdict(COORDINATOR)
    let bare = given
      .replace("[the hooks (#331)](https://github.com/o/r/pull/331), as #9 asks", "#331")
    check "koch merges 331 340`" in (asked & lineSaid(bare)).verdict(COORDINATOR)
    check "koch merges 331 340`" in
      (asked & lineSaid(bare.replace("#331", "#331, as #310D1 rules"))).verdict(COORDINATOR)

    # Read message that timer carries over two turns whole, once it ends, with run of either one.
    let
      timer = $(%*{"type": "assistant", "message": {"content": [{"type": "tool_use", "id": "t",
        "name": "Bash", "input": {"command": "sleep 5", "run_in_background": true}}]}}) & "\n"
      first = asked & ran & lineSaid(given.replace(act(2, 340), "")) & timer
      rest = lineSaid("## 2 of 2 · Lojban\n\n" & header & act(2, 340))
    check refusal notin (asked & lineSaid(given) & timer).verdict(COORDINATOR)  # not ended yet
    check "koch merges 331 340`" in
      (asked & lineSaid(given) & timer & woken & lineSaid("Done.")).verdict(COORDINATOR)
    check refusal notin (first & woken & rest).verdict(COORDINATOR)
    check "koch merges 331 340`" in (first.replace(ran, "") & woken & rest).verdict(COORDINATOR)
    check "koch merges 331 340`" in
      (asked & ran & lineSaid("Done.") & woken & lineSaid(given)).verdict(COORDINATOR)


  test "message gives no merge of pull request that other merge of it holds (row 67 of #1525)":
    # Architect merges by hand, so last branch of group lands each part of it by one merge.
    #   Domain: holder last, holder first, both apart, holder that message does not give, chain that
    #       run gives whole, holder that conflicts, and coordinator.
    const refusal = "message gives no merge of pull request that other merge of it holds"
    func ran(
      tested: openArray[int]; part = 0; wholes: varargs[int]; conflicting = 0
    ): string =
      ## Write run of `koch merges` over pull requests, where each of `wholes` holds `part`.
      let output = linesTrials("origin/main", "0123456789abcdef", tested.mapIt(Trial(
        head: Head(name: "#" & $it, commit: "0123456789abcdef"),
        holders: if it == part: wholes.mapIt("#" & $it) else: @[],
        conflicts:
          if it == conflicting: @[Conflict(ancestor: "0123456789", paths: @["a.txt"])] else: @[],
      ))).join("\n")
      $(%*{"type": "assistant", "message": {"content": [{"type": "tool_use", "id": "m",
        "name": "Bash", "input": {"command": "nim r koch merges"}}]}}) & "\n" &
        $(%*{"type": "user", "message": {"content": [{"type": "tool_result", "tool_use_id": "m",
          "content": [{"type": "text", "text": output}]}]}}) & "\n"
    proc verdict(lines, text: string; branch = BRANCH): string =
      ## Render what stop says of message after lines.
      let turn = (lineUser("Status?", "human") & lines & lineSaid(text))
        .parseTurn(is_coordinator = branch == COORDINATOR)
      verdictStop(turn, branch, "", "t1", [], [], [], false)
    let
      opening = "**[The gap list (#331)](https://github.com/mraxilus/delegations/pull/331), "
      group = SIGNOFF.split("---\n\n")[1].split("**Outside")[0].replace("draft, run", "ready, run")
      parts = SIGNOFF.replace(opening & "draft", opening & "ready")
        .replace("**Outside", group.replace("331", "340") & "**Outside").split("**Next step:**")
      two = parts[0] & "**Next step:** Architect: merge #331, then #340.\n"
      one = parts[0] & "**Next step:** Architect: merge #340.\n"
      given = "## 1 of 2 · Lojban\n\n| # | Delegate | You do | What follows |\n" &
        "| --- | --- | --- | --- |\n" & [331, 340].mapIt(
          "| C" & $it & " | [curator](" & THREAD & ") | Merge [it (#" & $it &
            ")](https://github.com/o/r/pull/" & $it & ") | It lands. |\n"
        ).join & "\n**Reply like:** `merged C331`\n"
    for text in [two, given]:
      checkpoint text
      let branch = if text == given: COORDINATOR else: BRANCH
      check refusal in ran([331, 340], 331, 340).verdict(text, branch)
      check "#331 by #340" in ran([331, 340], 331, 340).verdict(text, branch)
      check "give #331 alone" in ran([331, 340], 340, 331).verdict(text, branch)
      check refusal notin ran([331, 340]).verdict(text, branch)
      check refusal notin ran([331, 340, 350], 331, 350).verdict(text, branch)
      # Unrelated subject passes once message says so of one held, and of no other.
      for (said, is_passed) in {
        "#331 stays apart, since it has a subject of its own.": true,
        "#340 stays apart.": false,
        "#331 and #340 never apart.": false,
        "#331 merges first. The parts stay apart.": false,
      }:
        checkpoint said
        check (refusal notin ran([331, 340], 331, 340).verdict(said & "\n\n" & text, branch)) ==
          is_passed
      # Run over whole stack names each pair, so part of stack that message gives is found.
      check "#331 by #340`" notin ran([331, 340, 350], 331, 350).verdict(text, branch)
      check "#331 by #340" in ran([331, 340, 350], 331, 340, 350).verdict(text, branch)
      # Holder that conflicts lands nothing, so finding on conflict stands alone.
      let conflicted = ran([331, 340], 331, 340, conflicting = 340).verdict(text, branch)
      check refusal notin conflicted and "gives no merge that conflicts" in conflicted
    # What pull request holds takes no merge, in step and in act.
    for (text, branch) in {
      parts[0] & "**Next step:** Architect: merge #340, which holds #331.\n": BRANCH,
      parts[0] & "**Next step:** Architect: merge #340. It holds #331 and #332.\n": BRANCH,
      given.replace("| C331 |", "| C331 | x |").replace(
        "[it (#340)](https://github.com/o/r/pull/340)",
        "[it (#340)](https://github.com/o/r/pull/340), which holds " &
          "[it (#331)](https://github.com/o/r/pull/331)"
      ): COORDINATOR,
    }:
      checkpoint text
      check "koch.merge-order" notin "".verdict(text, branch)
      check refusal notin ran([331, 340], 331, 340).verdict(text, branch)
    check "koch merges 340 350`" in
      "".verdict(two.replace("merge #331, then #340", "merge #340, which holds #331, then " &
        "[it (#350)](https://github.com/o/r/pull/350)"))
    check "koch.held-merge" in ran([331, 340], 331, 340).verdict(two)
    check refusal notin ran([331, 340], 331, 340).verdict(one)


  test "skill loaded or image viewed opens no turn, so turn that pushed before it still closes":
    # Harness writes text of skill, and note of image, as `user` entry of its own.
    #   Read as message, it hid each act before it (review of #1817).
    let
      asked = lineUser("Next.", "human")
      push = $(%*{"type": "assistant", "message": {"content": [{"type": "tool_use", "id": "p",
        "name": "Bash", "input": {"command": "git push origin HEAD"}}]}}) & "\n"
    for text in ["Base directory for this skill: /x/triage", "[Image: original 2560x1600]"]:
      let entry = %*{"type": "user", "isMeta": true, "turnCompanion": true, "message": {"content":
        [{"type": "text", "text": text}]}}
      let turn = (asked & push & $entry & "\n" & lineSaid("Done.")).parseTurn
      check turn.calls.mapIt(it.command) == @["git push origin HEAD"]
      check "Close this turn" in verdictStop(turn, BRANCH, "", "t1", [], [], [], false)
      entry.delete("turnCompanion")  # feedback of stop hook opens turn, and has no such field
      check (asked & push & $entry & "\n" & lineSaid("Done.")).parseTurn.calls.len == 0


  test "turn that marks pull request ready closes with sign-off, and hook says so beside act":
    # Case as found on 2026-12-25: five pull requests went ready inside long turns.
    #   Block of each came late, and no hook asked for it (comment 8067761376 of #1525).
    #   Domain: endpoint of cloud session, `gh pr ready` and field `draft`, each act that takes one
    #       back, and each close of turn.
    const
      endpoint = "repos/o/r/pulls/12/ccr/"
      ready = "gh api -X POST " & endpoint & "ready_for_review"
      draft = "gh api -X POST " & endpoint & "convert_to_draft"
      tool_pull = "mcp__github__update_pull_request"
      working = "It is ready.\n\n**Working:** run 890 of `check`, about 6 min.\n"
    func bash(command: string): JsonNode = %*{"command": command}
      ## Write input of Bash.
    for command in [
      ready, "gh api --method=POST /" & endpoint & "ready_for_review --jq .draft",
      "cd /tmp && " & ready & " && gh api -X POST repos/o/r/issues/12/labels -f 'labels[]=a'",
      "for n in 12 13; do gh api -X POST repos/o/r/pulls/$n/ccr/ready_for_review; done",
      draft & "; git push; " & ready, "gh pr ready 12", "gh pr ready",
      "gh pr -R o/r ready 12", "gh --repo=o/r pr ready 12", "/usr/bin/gh pr ready 12",
      ready & "/", ready & "?x=1", "gh api -X POST ccr/ready_for_review -F pull_number=12",
      "gh pr ready 12; gh pr ready 13; gh pr ready 13 --undo", "gh pr ready 12 --undo=false",
      "gh pr ready 12; gh pr ready feature --undo",
    ]:
      checkpoint command
      check "sign off now" in contextReady("Bash", bash(command)).toLowerAscii
    for command in [
      "", draft, ready & "; " & draft, "gh api " & endpoint & "ready_for_review",
      "gh api " & endpoint & "review_threads", "echo '" & ready & "'", "gh pr ready 12 --undo",
      "gh pr edit 12 --title ready", "git log --grep ready_for_review",
      "gh pr ready 12 --undo=true",
      # One pull request, whose act and whose return name it in two forms.
      "gh pr ready 12 --repo o/r; gh pr ready 12 --undo", "gh pr ready 12 > /dev/null; " & draft,
      "gh pr ready 12 2>&1; gh pr ready https://github.com/o/r/pull/12 --undo",
      "gh api -X POST repos/o/r/pulls/12/ready_for_review",  # endpoint that GitHub lacks
    ]:
      checkpoint command
      check contextReady("Bash", bash(command)) == ""
    check contextReady(tool_pull, %*{"pullNumber": 12, "draft": false}).len > 0
    check contextReady(tool_pull, %*{"pullNumber": 12, "draft": true}) == ""
    check contextReady(tool_pull, %*{"pullNumber": 12, "title": "x"}) == ""
    check contextReady("mcp__github__create_pull_request", %*{"draft": false}).len > 0
    check contextReady("Edit", %*{"draft": false}) == ""

    # Hold end of turn too, since turn can go on past line beside act.
    let
      asked = lineUser("Next.", "human")
      woken = lineUser("<task-notification>", "task-notification")
      failed = $(%*{"type": "user", "message": {"content": [{"type": "tool_result",
        "tool_use_id": "c1", "is_error": true, "content": "422"}]}}) & "\n"
      skill = $(%*{"type": "user", "isMeta": true, "turnCompanion": true, "message": {"content":
        [{"type": "text", "text": "Base directory for this skill: /x/triage"}]}}) & "\n"
      by_tool = $(%*{"type": "assistant", "message": {"content": [{"type": "tool_use", "id": "t",
        "name": tool_pull, "input": {"pullNumber": 13, "draft": false}}]}}) & "\n"
      drafted = by_tool.replace("false", "true").replace("\"t\"", "\"u\"")
    func call(command: string; id = "c1"): string =
      ## Write call of Bash with id of its own.
      $(%*{"type": "assistant", "message": {"content": [{"type": "tool_use", "id": id,
        "name": "Bash", "input": {"command": command}}]}}) & "\n"
    proc verdict(lines: string; branch = BRANCH): string =
      ## Render what stop says of last turn of lines.
      verdictStop(
        lines.parseTurn(is_coordinator = branch == COORDINATOR), branch, "", "t1", [], [], [], false
      )
    for lines in [
      asked & call(ready) & lineSaid(working), woken & call(ready) & lineSaid("Done."),
      asked & call(ready) & skill & call("ls") & lineSaid(working),  # skill of next item opens none
      asked & by_tool & lineSaid(working),
      asked & call(ready) & by_tool & drafted & lineSaid(working),
      asked & by_tool & drafted.replace("13", "14") & lineSaid(working),  # other one goes back
      asked & call("ls") & failed & call(ready, "c2") & lineSaid(working),  # other call failed
      asked & call("git push origin HEAD") & call(ready) & lineSaid("Done."),
      asked & call(ready) & lineSaid("The block `## Sign-off` comes later.\n\n" & working),
      asked & call(draft) & call(ready) & lineSaid(working),
      asked & call(ready) & call(ready.replace("/12/", "/13/")) &
        call(draft.replace("/12/", "/13/")) & lineSaid(working),
    ]:
      checkpoint lines
      check "ready ends with sign-off" in lines.verdict
      check "with no working line" in lines.verdict
      check "else with working line" notin lines.verdict  # one close is asked for, and not two
    check "ready ends with sign-off" notin (asked & call(ready) & lineSaid(working)).verdict(
      COORDINATOR
    )
    for lines in [
      asked & call(ready) & lineSaid(SIGNOFF), asked & by_tool & drafted & lineSaid(working),
      asked & call(ready) & call(draft) & lineSaid(working),
      asked & call(ready) & failed & lineSaid(working),  # nothing went ready
      asked & call(ready) & lineSaid(SIGNOFF) & woken & lineSaid(working),  # next item goes on
    ]:
      checkpoint lines
      check "ready ends with sign-off" notin lines.verdict


  test "act that asks Architect for answer is refused, by each verb (row 48 of #1525)":
    # Case as found on 2026-12-24: act `Say yes` asked for leave to load mod, with no card.
    func act(cell: string): seq[string] =
      ## Read findings on verb of act that cell gives.
      checkGroupsWhole("## 1 of 1 · Bangu\n\n| # | Delegate | You do | What follows |\n" &
        "| --- | --- | --- | --- |\n| C6 | [bangu](" & THREAD & ") | " & cell & " | It loads. |\n" &
        "\n**Reply like:** `C6 done`\n").messages
    for verb in VERBS_ANSWER:  # each verb, exhaustive
      check act(verb & " whether it loads").anyIt("opens with `Decide`" in it)
      check act(verb & "ing it loads").len == 0  # longer word is other verb
    # Each act that hand of Architect alone can do, and act that waits for form.
    for cell in ["Read [the passage](https://x) aloud", "Publish the release",
      "Wait for the card of bangu", "Name the package", "Turn on the app in System Settings",
      ""]:
      check act(cell).len == 0
    # Verb in lower case, behind mark, or inside link, and `Decide` in lower case with no name.
    for cell in ["say yes to the mod", "Say: yes", "[Say yes](https://x)", "`Say` yes"]:
      check act(cell).anyIt("opens with `Decide`" in it)
    check act("decide the name").anyIt("names its decision" in it)


  test "last question is reported where message lacks its card (rows 48 and 74 of #1525)":
    # Cases as found on 2026-12-20 to 2026-12-24, in last messages of three delegates.
    #   Row 74, of 2026-12-31: question named decision, whose card stood in earlier message.
    const
      leave = "The mod is repaired.\n\nMay I load the repaired copy of the mod?\n"
      name = "Which do you want for #918D9: a, b, c or d?\n"
      sign_off = SIGNOFF.replace("Done.\n\n", "")  # Question stands last above it.
    for asked in [
      leave,
      leave.replace("?", "?**").replace("May I", "**May I"),
      leave & "\n**Working:** a timer of 5 s wakes this delegate.\n",
      leave & "\n" & sign_off.split("**⚠️")[0] & "None.\n\n**Next step:** none.\n",
      leave & "\n## Prediction\n\nOne.\n",
      "Should messages stay out of the table: **a** keep out, or **b** put in?\n",
      "I recommend yes, at 85%. May the listener write its guess as `¿e?` when it isn't sure?\n",
      "What did it say? Shall I go on?\n",  # last sentence alone decides
      leave & "\n```\nkoch check\n```\n",  # fence below holds no words of delegate
      "- One.\n- Shall I go on?\n",
      "May I load it? I recommend yes, at 85%.\n",  # text after question in one unit
      "Do you want me to load it? Say yes or no.\n",
      "_May I load it?_\n",
      "I ask: \"May I load it?\"\n",
      "It is repaired (may I load it?)\n",
      leave & "\n## Reflection\n\nOne.\n",
      "## Reflection\n\nOne.\n\n" & leave,  # below block that closes part above it
      "**Working:** a run.\n\n" & leave,
      "**Working:** a run. May I load it?\n",
      "May I load it?",  # no line break at end, as message of delegate has none
      "May I load it?\n## Sign-off\n\n**State:** waiting\n",  # no blank line above block
      "One.\n\n## Prediction\n\nTwo.\n\n" & leave & "\n## Reflection\n\nThree.\n",
      sign_off.split("**⚠️")[0] & "None.\n\n**Next step:** Architect: may I load it?\n",
      name,
      name.replace("#918D9", "D9"),
      name.replace("#918D9:", "**#918D9**:"),
      name & "\n" & sign_off,  # card below is one of other decision
      name.replace("#918D9", "#918D1") & "\n" & sign_off,  # same number at other home
      "What do you take for #918D9?\n",  # name asks for ruling, whatever word opens question
      "Do you choose **a** or **b** for #1531D1?\n",
      "It waits: does the table leave them out ([#1531D2](https://x/issues/1531))?\n",
      "Do you choose #1531D1/#1531D2?\n",  # name behind mark that parts no word
      "Do you choose #310D1/#1531D2?\n\n" & sign_off,  # one of two has card
      "May #1531D1's option b go?\n",
    ]:
      checkpoint asked
      let found = checkQuestionBare(asked)
      check found.len == 1
      if found.len == 1: check found[0].rule == "koch.bare-question"
    for kept in [
      name.replace("#918D9", "#310D1") & "\n" & sign_off,  # card of that name stands below
      name.replace("#918D9", "D1") & "\n" & sign_off,  # bare name gives no home
      leave & "\n" & sign_off,  # card stands below
      "What does GitHub say when you select it?\n",  # fact that Architect alone sees
      "Did the box take the file?\n",
      "May I load it?\n\nI load it now.\n",  # question that message answers itself
      "```\nMay I load it?\n```\n",
      "",
      "- What do you see?\n",
      "It loads. What do you see? The box stands on the left.\n",
      "**Next step:** Architect: will you merge #7?\n",  # step of hand takes no card
    ]:
      checkpoint kept
      check checkQuestionBare(kept).len == 0
    for word in WORDS_FREE:  # each word, exhaustive
      check checkQuestionBare(word.capitalizeAscii & " it work?\n").len == 0
      check checkQuestionBare(word & "x it work?\n").len == 1  # longer word is other word
    # Stop logs it for each role, and refuses nothing.
    let directory = createTempDir("delegations_", "_question")
    defer: removeDir(directory)
    for k, branch in [BRANCH, COORDINATOR]:
      let
        path = directory / $k & ".jsonl"
        turn = (lineUser("Go on.", "human") & lineSaid(leave)).parseTurn(branch == COORDINATOR)
      check verdictStop(turn, branch, path, "t1", [], [], [], false) == ""
      check "koch.bare-question" in readFile(path)
    # Fact offers nothing to answer, so question beside it still stands bare.
    let fact = "**ℹ️" & SIGNOFF.split("\n\n**ℹ️")[1].split("\n\n")[0 .. 1].join("\n\n")
    check checkQuestionBare(fact & "\n\n" & leave).len == 1


  test "sentence of turn that praises Architect or gives thanks is reported (row 64 of #1525)":
    # First case set rule on 2026-12-27.
    #   Next one is coordinator too, and last five are one curator since 2026-12-19.
    const recorded = [
      "Good request, and it touches every project. I first read what the charter holds.",
      "You are right, and I recorded it: a next group comes only where you ask.",
      "Good, that changes my answer on D2.",
      "Useful find: testament accepts that form, and assayer refuses it.",
      "Your upload is perfect: GitHub shows the file with exactly the right digest.",
      "Thank you for the six merges: `main` is green after each one.",
      "It works from one line.\n\n**You were right about the local imports.** They clash.",
    ]
    for text in @recorded & @[
      "**Good question.** It is the parser.",
      "Great!\n\nThe run is green.",
      "Good",
      "Good — that changes my answer.",
      "That is a very good and fair point, so I change the plan.",
      "That’s the right question.",
      "What a great idea.",
      "A good question, and it has two answers.",
      "Really smart suggestion.",
      "Good points, all three.",
      "Great work on the draft.",
      "🆕 _Excellent catch_ on the lock.",
      "Yes, good idea.",
      "Got it, thanks.",
      "Oh, you're right.",
      "You're absolutely right: the row is false.",
      "You're brilliant.",
      "You raise a fair point on the lock.",
      "Your idea on the menu is really good.",
      "Your concern is valid.",
      "Many thanks. The run is green.",
      "It runs. Good request.",
      "- It runs.\n- Fair point, and I repair it.",
    ]:
      checkpoint text
      let found = checkPraise([text])
      check found.len == 1
      if found.len == 1: check found[0].rule == "koch.praise"
    for word in WORDS_PRAISE:  # each word of each list, exhaustive
      check checkPraise([word.capitalizeAscii & ", I start now."]).len == 1
      check checkPraise([word & "x, I start now."]).len == 0  # longer word is other word
    for word in WORDS_TRUE:
      check checkPraise([word.capitalizeAscii & ", I start now."]).len == 0  # says that claim holds
    for noun in NOUNS_PRAISED:
      for word in @WORDS_PRAISE & @WORDS_TRUE:
        check checkPraise(["That is a " & word & " " & noun & "."]).len == 1
        check checkPraise([word & " " & noun & "s here."]).len == 1  # plural, and no mark after it
    for word in WORDS_LEAD:
      check checkPraise([word & " good idea."]).len == (if word == "the": 0 else: 1)
      check checkPraise(["That " & word & " good idea."]).len == 1
    for word in WORDS_ANSWER:
      check checkPraise([word & ", good idea."]).len == 1
      check checkPraise([word & " good idea."]).len == 0  # no mark after it, so it opens sentence
    for verb in VERBS_BE:
      check checkPraise(["You " & verb & " right on this."]).len == 1
      check checkPraise(["Your idea " & verb & " good."]).len == 1
    for (count, reported) in [(WORDS_VERDICT - 2, 1), (WORDS_VERDICT - 1, 0)]:  # bound of verdict
      check checkPraise(["Your idea " & "x ".repeat(count - 1) & "is good."]).len == reported
    check checkPraise(["Good request. It runs. Thanks.", "Good idea."]).len == 3  # each sentence

    # News, recommendation, question, limit and quote praise nothing.
    for text in [
      "The review is good: it found the three wide lines.",
      "A strong review, and one finding corrects a figure.",
      "The critic answered the most important question: a read still counts.",
      "**Your draft is right, and the file most likely went into the wrong field.**",
      "Merge parents are right, and `koch check` passes.",
      "The right choice is b.",
      "So the right choice is b.",
      "It is a good idea to merge #7 first.",
      "A good plan is b.",
      "A good suggestion from the critic changed the plan.",
      "I recommend b, since it is a good idea.",
      "Is this the right call?",
      "**Is that a good idea?**",
      "What is the right choice for the lock?",
      "Your reasoning is correct for a flat list, but not for a tree.",
      "Your request is clever but costs a second build.",
      "Thanks to the cache, the run takes 5 s.",
      "Good news: `main` is green.",
      "Right, the label still waits there.",
      "You can read valid JSON there.",
      "You are good to merge #7.",
      "You are done with this pull request.",
      "Your run is green.",
      "Your",
      "Your run is",
      "You",
      "You are",
      "That is",
      "Yes.",
      "> Good request, and it touches every project.",
      "\"Good request\" set the rule.",
      "```\nGood request.\n```",
      "`Good request` set the rule.",
      "| 1 | `Good request.` |",
      "D2 a.",
      "123",
      "",
    ]:
      checkpoint text
      check checkPraise([text]).len == 0

    # Stop reads each text of turn, since recorded one stood before calls of its turn.
    #   It logs finding for each role, and refuses nothing.
    let directory = createTempDir("delegations_", "_praise")
    defer: removeDir(directory)
    for k, branch in [BRANCH, COORDINATOR]:
      let
        path = directory / $k & ".jsonl"
        said = lineUser("Go on.", "human") & lineSaid(recorded[0]) & lineSaid("It is done.")
      check verdictStop(
        said.parseTurn(branch == COORDINATOR), branch, path, "t1", [], [], [], false
      ) == ""
      check readFile(path).splitLines.countIt("koch.praise" in it) == 1
      # Next turn names it no more.
      let next = (said & lineUser("Next.", "human") & lineSaid("It is done."))
        .parseTurn(branch == COORDINATOR)
      check next.said == @["It is done."]


  test "options of coordinator stand under name of decision (row 40 of #1525)":
    # Case as found on 2026-12-23: coordinator asked about security fixes in form of its own, with
    #     lettered options and no name, class, home or chance.
    let card = SIGNOFF.split("**Decisions:**\n\n")[1].split("\n\n**ℹ️")[0]
    check checkOptionsNamed(card).len == 0
    check checkOptionsNamed("- One item.\n- a.b is a field.\n- A. Capital.\n").len == 0
    check checkOptionsNamed("```\n- a. Keep.\n```\n").len == 0  # quoted in fence
    for asked in ["Skip the wait?\n\n- a. Yes.\n- b. No.\n", "- **a. Yes** (80%): now.\n",
      card & "\n\n### 6\n\nSkip it?\n\n- a. Yes.\n"]:
      let found = checkOptionsNamed(asked)
      check found.len == 1
      check found[0].rule == "koch.decision"


  test "name of delegate in own words of coordinator links its thread at each mention (row 26)":
    # Case as found on 2026-12-20: reply named pga_benchmark and root curator with no link.
    # Domain: each form of name, bare, in link to thread, in other link, in code, table and card.
    const names = ["contributor/ronri/pga_benchmark", "curator/overseer"]
    let linked = "I asked [pga_benchmark](" & THREAD & ") and the [root curator](" & THREAD & ").\n"
    check checkDelegatesLinked(linked, names).len == 0
    for (message, name) in [
      ("I asked pga_benchmark to run it.\n", "pga_benchmark"),
      ("I asked contributor/ronri/pga_benchmark.\n", "contributor/ronri/pga_benchmark"),
      ("The root curator writes it.\n", "root curator"),
      ("Root curator writes it.\n", "Root curator"),
      ("I asked [pga_benchmark](https://github.com/o/r/pull/3).\n", "pga_benchmark"),  # no thread
      ("It is work of curator/overseer.\n", "curator/overseer"),
      (linked & "Then pga_benchmark answers.\n", "pga_benchmark"),  # each mention
    ]:
      check checkDelegatesLinked(message, names).messages.mapIt(it.split('`')[1]) == @[name]
    let card = SIGNOFF.split("**Decisions:**\n\n")[1].split("\n\n**ℹ️")[0]
    for message in [
      "Run `koch test pga_benchmark`.\n",
      "Read [the pin of pga_benchmark (#5)](https://github.com/o/r/issues/5).\n",
      "| pga_benchmark | waits |\n",
      card.replace("The authority", "The project pga_benchmark"),  # words of delegate stay
      "The file contributor/ronri/pga_benchmark/README.md and my_pga_benchmark_x.\n",
    ]:
      check checkDelegatesLinked(message, names).messages == newSeq[string]()


  test "coordinator quotes Architect in no post, and relays ruling with its time (#1525)":
    # Row 6 of corrections and `#1525D2 a`, both logged, as `#1525D17 a` rules.
    check checkPostsQuoted(["**Role:** coordinator\n\n> Do it now.\n"]).mapIt(it.rule) ==
      @["koch.post-quote"]
    check checkPostsQuoted(["**Role:** coordinator\n\n```\n> shell\n```\n"]).len == 0
    check checkPostsQuoted(["**Role:** coordinator\n\nThe Architect asked for it.\n"]).len == 0
    const message = "mcp__claude-code-remote__send_message"
    for text in ["#1525D2 a", "Ruling: 25D2 b, thanks.", "d2a"]:
      check checkRulingsRelayed([Call(name: message, message: text)]).mapIt(it.rule) ==
        @["koch.ruling-time"]
    for text in ["#1525D2 a, at 17:33 UTC.", "Explain #1525D2 for the Architect.", "Stop now."]:
      check checkRulingsRelayed([Call(name: message, message: text)]).len == 0
    check checkRulingsRelayed([Call(name: message, message: "D2 a", is_failed: true)]).len == 0

    # Read body of `gh api` post from file it names, against directory of its call.
    let directory = createTempDir("delegations_", "_bodies")
    defer: removeDir(directory)
    writeFile(directory / "body.md", "**Role:** coordinator\n\n> Quoted.\n")
    let bodies = bodiesPosted([
      Call(name: "Bash", command: "gh api repos/o/r/issues/5/comments -F body=@body.md",
        directory: directory),
      Call(name: "mcp__github__add_issue_comment", has_body: true, body: "Text."),
    ])
    check bodies.len == 2 and checkPostsQuoted(bodies).len == 1


  test "picture sent is one that Read viewed in session, for each role (#1525D15 a)":
    # Ruling `#1525D15 a`: delegate views each picture with Read before it sends it.
    #   Domain: read in turn, read earlier in session, relative path, no read, failed send.
    let
      viewed = $(%*{"type": "assistant", "message": {"content": [{"type": "tool_use",
        "id": "toolu_r", "name": "Read", "input": {"file_path": "/r/./a.png"}}]}}) & "\n"
      sent = $(%*{"type": "assistant", "message": {"content": [{"type": "tool_use",
        "id": "toolu_s", "name": "SendUserFile", "input": {"files": ["/r/a.png", "b.png"]}}]}}) &
        "\n"
      turn = (viewed & lineUser("Send it.", "human") & sent & lineSaid("Sent.")).parseTurn
    check turn.paths_read == @["/r/a.png"]  # read before message of Architect counts
    check checkPicturesViewed(turn).mapIt(it.rule) == @["koch.picture-viewed"]
    check checkPicturesViewed(turn).messages == @[
      "delegate views each picture with Read before it sends it (GUIDE.md, Output contract); " &
        "got `b.png`"]
    check checkPicturesViewed(Turn(calls: @[Call(name: "SendUserFile", files: @["a.png"])],
      paths_read: @["/r/a.png"])).len == 0  # relative path
    check checkPicturesViewed(Turn(calls: @[Call(name: "SendUserFile", files: @["c.png"],
      is_failed: true)])).len == 0

    # Case as found on 2026-12-22: file of Nim that Architect asked for took this finding.
    #   Domain: each ending of picture in each case, and files that are none.
    let mixed = ["a.gif", "b.JPEG", "c.jpg", "d.Png", "e.svg", "f.webp", "tests/test_a.nim",
      "png", "notes.png.md", "page.html", "Makefile"]
    let found = checkPicturesViewed(Turn(calls: @[Call(name: "SendUserFile", files: @mixed)]))
    check found.len == 6  # pictures alone
    for k, each in found: check each.message.endsWith("got `" & mixed[k] & "`.")


  test "stop logs findings of coordinator turn, and never refuses its sign-off for form":
    # `#1525D17 a`: stop logs each finding of form, and blocks only turn with neither close.
    let directory = createTempDir("delegations_", "_stop_coordinator")
    defer: removeDir(directory)
    let
      path = directory / "log.jsonl"
      asked = lineUser("Status?", "human")
      read = linesCall("gh issue list -l architect")
      wrong = SIGNOFF_COORDINATOR.replace("| 18:20 |", "| at 18:20 |")
      turn = (asked & read & lineSaid(wrong)).parseTurn(is_coordinator = true)
    check verdictStop(turn, COORDINATOR, path, "t1", [], [], [], false) == ""
    check "koch.coordinator-sign-off" in readFile(path)
    let group = (asked & lineSaid("## 1 of 2 · curator\n\n" &
      SIGNOFF.split("**Decisions:**\n\n")[1] & "\nI ask pga_benchmark.\n"))
      .parseTurn(is_coordinator = true)
    for (branch, count) in [(COORDINATOR, 1), (BRANCH, 0)]:  # no other role gives group in full
      removeFile(path)
      check verdictStop(group, branch, path, "t3", [], [], [], false,
        roles = ["contributor/ronri/pga_benchmark"]) == ""
      let logged = if fileExists(path): readFile(path) else: ""
      for rule in ["koch.whole-group", "koch.bare-delegate"]:
        check (rule in logged) == (count > 0)

    # Picture between two blocks splits message, so texts of turn read as one (row 46).
    #   Card relayed word for word, and letter with no name, are read in earlier text too.
    let
      block_pull = SIGNOFF.split("---\n\n")[1].split("\n\n**Outside")[0]
      ronri = "[ronri](" & THREAD & ")"
      opening = "## 1 of 1 · Ronri\n\n| # | Delegate | You do | What follows |\n" &
        "| --- | --- | --- | --- |\n| C4 | " & ronri & " | Merge the gap list | It ships. |\n\n" &
        "### C4 · " & ronri & "\n\n" & block_pull
      relayed = $(%*{"type": "user", "message": {"content": [{"type": "tool_result",
        "tool_use_id": "toolu_r", "content": block_pull}]}}) & "\n"

    proc rulesLogged(first, last: string; result_read = relayed): seq[string] =
      ## Read rule of each finding that stop logs for turn of two texts with call between.
      removeFile(path)
      discard verdictStop(
        (asked & result_read & lineAssistant(first) & read & lineSaid(last))
          .replace("\"type\":\"assistant\"",
            "\"type\":\"assistant\",\"timestamp\":\"2026-12-24T12:00:00Z\"")
          .parseTurn(is_coordinator = true),
        COORDINATOR, path, "t4", [], [], [], false, roles = ["curator/overseer"],
      )
      if not fileExists(path): return
      const rules = ["koch.whole-group", "koch.relayed-card", "koch.decision", "koch.bare-number",
        "koch.bare-delegate", "koch.act-number"]
      let logged = readFile(path)
      rules.filterIt(it in logged)

    check rulesLogged(opening, "**Reply like:** `merged C4`\n") == newSeq[string]()
    check rulesLogged(opening, "I am done.\n") == @["koch.whole-group"]  # no example of answer
    check rulesLogged(opening, "**Reply like:** `merged C4`\n", "") == @["koch.relayed-card"]
    check "koch.decision" in rulesLogged("- **a. Keep** (75%): one.\n", "Which one?\n")
    const answer = "**Reply like:** `merged C4`\n"
    check rulesLogged("Then curator/overseer answers.\n\n" & opening, answer) ==
      @["koch.bare-delegate"]
    check rulesLogged(opening, "**Reply like:** `merged C4`\n\nI close #331.\n") ==
      newSeq[string]()  # first mention in text before picture is link
    check rulesLogged(opening, "**Reply like:** `merged C4`\n\nI close #332.\n") ==
      @["koch.bare-number"]
    let linked = opening.replace("Merge the gap list",
      "Merge [the gap list (#331)](https://github.com/o/r/pull/331)") & "\n\n" & answer
    check linked != opening & "\n\n" & answer
    check rulesLogged(linked, linked.replace("C4", "C6")) == @["koch.act-number"]  # act moved
    check rulesLogged(SIGNOFF_COORDINATOR, opening) == @["koch.whole-group"]
      # Example of answer in earlier sign-off serves no later message.

    let pushed = (asked & read & linesCall("git push") & lineSaid("Pushed.\n"))
      .parseTurn(is_coordinator = true)
    check verdictStop(pushed, COORDINATOR, path, "t2", [], [], [], false)
      .startsWith("Close this turn")


  test "stop of other role reads no tool result or text that coordinator alone relays":
    # Case as found: critic of #1525 saw `parseTurn` read text of each tool result through
    #     `leavesJson`, and each text of turn, at each stop of each role.
    #   Only checks of coordinator read them, so that work had no reader (Article VII.3).
    #   Domain: turn with result and texts, read for other role and for coordinator; rest of turn.
    let
      transcript = lineUser("Go on.", "human") & lineAssistant("Reading.") &
        linesCall("gh api repos/o/r/issues/5") & lineSaid("Done.")
      turn = transcript.parseTurn
      relayed = transcript.parseTurn(is_coordinator = true)
    check turn.results.len == 0 and turn.texts.len == 0
    check turn.text == "Done." and turn.calls.len == 1
    check relayed.results == @["ok"] and relayed.texts.mapIt(it.text) == @["Reading.", "Done."]
    check relayed.text == turn.text and relayed.calls == turn.calls


  test "sign-off that names picture follows file sent in its turn (D2 a on #1196)":
    # Case as found: checklist rule 4 held by reading alone.
    #   So done row could claim picture that no message carried (checklist of `CONTRIBUTOR.md`).
    let picture = PLAIN
      .replace(
        "| ✅ 3. A worked example shows the gap rows | checklist 5, in the pull request body |",
        "| ✅ 3. The change is shown | checklist 4 and 5, one picture in this message |",
      )
      .replace("checklist 1, 2, 4 and 6", "checklist 1, 2 and 6")
    check checkSignoff(picture, BRANCH).len == 0  # fixture keeps shape
    check checkSignoffPicture(picture, [])
      .messages.anyIt("`SendUserFile`" in it and "checklist rule 4 or 5" in it)
    check checkSignoffPicture(picture, [])[0].rule == "koch.picture-sent"
    check checkSignoffPicture(picture, [Call(name: "SendUserFile")]).len == 0
    check checkSignoffPicture(picture, [Call(name: "Bash", command: "ls *.png")]).len == 1
    check checkSignoffPicture(picture, [Call(name: "SendUserFile", is_failed: true)]).len == 1
    check checkSignoffPicture(picture.replace("✅ 3.", "✅ 3–4."), [])
      .messages.anyIt("3 names picture" in it)  # fold reads as its first item

    # Each word for picture that delegate writes counts, in any case.
    for evidence in [
      "two pictures in this message",
      "one Screenshot in this message",
      "two images in this message",
      "two screen captures in this message",
      "before and after shots in this message",
      "a GIF in this message",
      "two snapshots in this message",
      "two photos in this message",
      "attached as PNG files",
    ]:
      check checkSignoffPicture(picture.replace("one picture in this message", evidence), [])
        .len == 1

    # Second cell alone reads, since it names what discharged row (checklist).
    let claimed = picture
      .replace("The change is shown", "The page draws the image of each motor")
      .replace("one picture in this message", "page published again")
    check checkSignoffPicture(claimed, []).len == 0

    # Negated word, word inside another, row of other rule, and row not done ask nothing.
    for evidence in [
      "no picture, since the change is text",
      "neither picture nor page",
      "without a screenshot",
      "picturesque",
      "worked example, screenshot not needed",
      "worked example, pictures: none",
      "worked example, never a picture",
      "text change so pictures do not apply",
      "page at https://x.github.io/images/plot.html",
      "page [plot](https://x.github.io/images/plot.html)",
      "file `images/plot.png` changed",
    ]:
      check checkSignoffPicture(picture.replace("one picture in this message", evidence), [])
        .len == 0
    let
      alone = picture  # rule 5 sends its picture in same message (`D1 b` on #1199)
        .replace("checklist 4 and 5", "checklist 5")
        .replace("checklist 1, 2 and 6", "checklist 1, 2, 4 and 6")
      other = picture
        .replace("checklist 4 and 5", "checklist 3")
        .replace("checklist 1, 2 and 6", "checklist 1, 2, 4, 5 and 6")
    check checkSignoffPicture(alone, []).messages.anyIt("checklist rule 4 or 5" in it)
    check checkSignoffPicture(other, []).len == 0
    for state in ["☑️", "⬜"]:
      check checkSignoffPicture(picture.replace("✅ 3.", state & " 3."), []).len == 0

    # Transcript gives calls of turn alone, so file sent before message of Architect counts not.
    let
      asked = $(%*{"type": "user", "message": {"content": "Mark it ready."}}) & "\n"
      sent = $(%*{"type": "assistant", "message": {"content": [{
        "type": "tool_use", "id": "toolu_s", "name": "SendUserFile", "input": {"files": ["a.png"]},
      }]}}) & "\n"
      closing = $(%*{"type": "assistant", "message": {"content": [{
        "type": "text", "text": picture,
      }]}}) & "\n"
      failed = $(%*{"type": "user", "message": {"content": [{
        "type": "tool_result", "tool_use_id": "toolu_s", "is_error": true,
        "content": "File not found.",
      }]}}) & "\n"
    for (transcript, count) in [
      (asked & sent & closing, 0),
      (sent & asked & closing, 1),
      (asked & sent & failed & closing, 1),  # failed send carries no picture
    ]:
      let turn = transcript.parseTurn
      check checkSignoffPicture(turn.text, turn.calls).len == count

    # Message with no sign-off asks nothing here.
    check checkSignoffPicture("One picture follows.\n", []).len == 0


  test "stop hook asks for picture of sign-off, and no diff for it (D2 a on #1196)":
    # Fix is file sent, which no diff of message gives; row naming no real picture takes diff.
    let
      picture = PLAIN
        .replace("checklist 5, in the pull request body", "checklist 4 and 5, one picture")
        .replace("checklist 1, 2, 4 and 6", "checklist 1, 2 and 6")
      unsent = checkSignoffPicture(picture, [])
      reason = reasonStop([], [], unsent = unsent)
      every = reasonStop(
        checkEndTurnUnclosed("Pushed.\n", true), checkSignoffRead(PLAIN, []), has_signoff = true,
        unsent = unsent,
      )
    check reason.startsWith("Send each picture that sign-off names (CONTRIBUTOR.md")
    check "call `SendUserFile` with it, and reply with one line naming it, and no diff" in reason
    # Case as found by review of #1302: row of no real picture took line naming it.
    #   That line corrects nothing, since row stays on screen and no log keeps it.
    check "picture that does not exist, reply with one line that withdraws that row" in reason
    check reason.splitLines.len == 3  # reason line, finding, then acts still owed
    check every.find("Read queue") < every.find("Send each picture")
    check every.splitLines[^1] == LINE_SIGNOFF


  test "each refusal of stop asks for acts still owed before its reply (#1630)":
    # Case as found: delegate replied to refusal with one line, while its push stood undone.
    #   Hook passes such reply, so nothing woke delegate for 17 min.
    # Domain: each act that `stop` asks for alone, all of them, and sign-off refused.
    check LINE_OWED.startsWith("Before that reply, do each other act that you owe now")
    check "only run, subagent or timer already started wakes you" in LINE_OWED  # review of #1671
    let held = @[finding("", 0, "Held.")]
    for reason in [
      reasonStop(held, []),
      reasonStop([], held),
      reasonStop([], [], blocks = held),
      reasonStop([], [], unsent = held),
      reasonStop([], [], unread_whole = held),
      reasonStop([], [], unchecked = held),
      reasonStop([], [], untested = held),
      reasonStop(held, held, false, held, held, held, held, held, held),
    ]:
      check reason.count(LINE_OWED) == 1
      check reason.splitLines[^1] == LINE_OWED
    check reasonStop([], held, has_signoff = true).splitLines[^2..^1] == @[LINE_OWED, LINE_SIGNOFF]


  test "turn of skill `refresh` reads each file whole, in one checkout or another":
    # Architect asks for whole text, and delegates read diff in its place.
    #   Domain: whole call, parts that cover, gap, default limit, two copies, failed read, diff,
    #       search.
    const names = ["CONSTITUTION.md", "GUIDE.md"]
    let
      copies = [
        Copy(name: "CONSTITUTION.md", path: "/r/CONSTITUTION.md", lines: 819),
        Copy(name: "GUIDE.md", path: "/r/GUIDE.md", lines: 2500),
        Copy(name: "GUIDE.md", path: "/w/GUIDE.md", lines: 2500),
      ]
      constitution = Call(name: "Read", path: "/r/CONSTITUTION.md")
    check checkRefresh([constitution, Call(name: "Read", path: "/w/GUIDE.md", limit: 2500)],
      copies, names).len == 0  # copy in worktree serves
    let none = checkRefresh([
      Call(name: "Bash", command: "git diff origin/main -- GUIDE.md"),
      Call(name: "Grep", path: "/r/GUIDE.md"),
      Call(name: "Read", path: "/r/CONSTITUTION.md", is_failed: true),
    ], copies, names)
    check none.mapIt(it.rule) == @["koch.whole-read", "koch.whole-read"]
    check "`CONSTITUTION.md`" in none[0].message and "`GUIDE.md`" in none[1].message
    check "with no offset or limit" in none[0].help

    # Call with no limit reads 2000 lines, so longer copy takes parts that reach its last line.
    check checkRefresh([constitution, Call(name: "Read", path: "/r/GUIDE.md")], copies, names)
      .len == 1
    check checkRefresh([
      constitution,
      Call(name: "Read", path: "/r/GUIDE.md", offset: 2001, limit: 500),
      Call(name: "Read", path: "/r/GUIDE.md", limit: 2000),
    ], copies, names).len == 0  # parts in any order
    check checkRefresh([
      Call(name: "Read", path: "/r/CONSTITUTION.md", offset: 0, limit: 819),  # 0 opens at line 1
      Call(name: "Read", path: "/w/GUIDE.md", offset: 1, limit: 2500),
    ], copies, names).len == 0

    # Gap between parts, or parts of two copies, reads no copy whole.
    check checkRefresh([
      constitution,
      Call(name: "Read", path: "/w/GUIDE.md", limit: 500),
      Call(name: "Read", path: "/w/GUIDE.md", offset: 502),
    ], copies, names).len == 1
    check checkRefresh([
      constitution,
      Call(name: "Read", path: "/w/GUIDE.md", limit: 600),
      Call(name: "Read", path: "/r/GUIDE.md", offset: 601),
    ], copies, names).len == 1
    check checkRefresh([constitution], copies[0..0], names).len == 1  # file of no copy


  test "reads of skill `refresh` cover file exactly where lines they read cover it":
    # Small domain, enumerated (IX.3): file of 4 lines, and each list of up to 3 calls.
    #   Each call takes offset and limit from 0 to 5.
    #   Each list is held against reference that collects each line each call reads.
    const
      lines_file = 4
      values = 0..5
      calls_max = 3
    let copy = Copy(name: "F", path: "/r/F", lines: lines_file)
    var
      options: seq[Call]
      lists = @[newSeq[Call]()]
      checked = 0
    for offset in values:
      for limit in values:
        options.add Call(name: "Read", path: "/r/F", offset: offset, limit: limit)
    for size in 1..calls_max:
      for list in lists.filterIt(it.len == size - 1):
        for option in options: lists.add list & option
    for list in lists:
      var covered: set[0..lines_file]
      for c in list:
        let first = max(c.offset, 1)
        for line in first .. first + (if c.limit > 0: c.limit else: 2000) - 1:
          if line <= lines_file: covered.incl line
      let is_whole = covered.card == lines_file  # line 0 never read
      check (checkRefresh(list, [copy], ["F"]).len == 0) == is_whole
      inc checked
    check checked == 1 + 36 + 36 * 36 + 36 * 36 * 36  # each list, empty one included


  test "lines of copy count as Read numbers them, and newline that closes text opens none":
    check linesRead("") == 0
    check linesRead("a") == 1
    check linesRead("a\n") == 1
    check linesRead("a\nb") == 2
    check linesRead("a\n\n") == 2


  test "skill `refresh` names charter, entry file, root glossary and file of role":
    const shared = @[
      "CONSTITUTION.md", "STYLE.md", "CONTRIBUTOR.md", "EXAMPLES.md", "GUIDE.md", "AGENTS.md",
      "GLOSSARY.md",
    ]
    check namesRefresh("curator/refresh") == shared & "CURATOR.md"
    check namesRefresh("curator/knoller/wraps") == shared & "CURATOR.md"
    check namesRefresh("curator") == shared & "CURATOR.md"  # rest branch
    check namesRefresh("", is_detached_main = true) == shared & "CURATOR.md"
    check namesRefresh("contributor/bangu/rictadni/tagger") == shared  # its file is in charter
    check namesRefresh("claude/x") == shared  # outside grammar
    check namesRefresh(COORDINATOR) == shared & "COORDINATOR.md"  # branch of coordinator


  test "copies of skill `refresh` hold text of root's copy, in each checkout of repository":
    # Copy of worktree that differs is stale or ahead, so it serves no read of current text.
    let
      root = createTempDir("delegations_", "_refresh")
      other = createTempDir("delegations_", "_other")
      tree = other / "tree"
    defer:
      removeDir(root)
      removeDir(other)
    writeFile(root / "GUIDE.md", "a\nb\n")
    check copiesRefresh(root, ["GUIDE.md", "STYLE.md"]) ==
      @[Copy(name: "GUIDE.md", path: root / "GUIDE.md", lines: 2)]  # no git: root alone
    for command in [
      "git init -q",
      "git add GUIDE.md",
      "git -c user.name=t -c user.email=t@t commit -q -m x",
      "git worktree add -q " & tree,
    ]:
      check execCmdEx(command, workingDir = root).exitCode == 0
    check copiesRefresh(root, ["GUIDE.md"]) == @[
      Copy(name: "GUIDE.md", path: root / "GUIDE.md", lines: 2),
      Copy(name: "GUIDE.md", path: tree / "GUIDE.md", lines: 2),
    ]
    writeFile(tree / "GUIDE.md", "a\nb\nc\n")
    check copiesRefresh(root, ["GUIDE.md"]) ==
      @[Copy(name: "GUIDE.md", path: root / "GUIDE.md", lines: 2)]


  test "stop reads files of skill `refresh` only where it loaded, and names each one unread":
    let root = createTempDir("delegations_", "_stop")
    defer: removeDir(root)
    let names = namesRefresh("curator/refresh")
    for name in names: writeFile(root / name, "a\nb\n")
    let whole = names.mapIt(Call(name: "Read", path: (root / it).normalizedPath))
    check findingsRefresh(root, "curator/refresh", Turn(skills: @[SKILL_REFRESH], reads: whole))
      .len == 0
    let unread = findingsRefresh(root, "curator/refresh",
      Turn(skills: @[SKILL_REFRESH], reads: whole[0 ..< ^1]))
    check unread.len == 1 and "`CURATOR.md`" in unread[0].message
    check findingsRefresh(root, "curator/refresh", Turn(skills: @["triage"])).len == 0


  test "stop hook asks for whole read of each file, and no diff for it":
    let
      unread_whole = checkRefresh([], [], ["GUIDE.md"])
      reason = reasonStop([], [], unread_whole = unread_whole)
    check reason.startsWith("Read each file below whole (GUIDE.md, Output contract)")
    check "or in parts that cover each line" in reason
    check "naming each file and its count of lines, and no diff" in reason
    check reason.splitLines.len == 3  # reason line, finding, then acts still owed


  test "stop hook refuses turn that leaves work `koch check` did not pass, and asks for no diff":
    # Ruling of #1540: push gate holds what reaches GitHub, so stop holds what stays in container.
    #   Domain: edit not committed, commit not marked, commit whose check runs, and commit marked.
    #     Then tree of `main`, failed call, write outside checkout, commit through `git -C`, reply
    #         and reason of refusal.
    let
      root = repoTemp()
      other = createTempDir("delegations_", "_outside")
    defer:
      removeDir(root)
      removeDir(other)
    let
      wrote = Call(name: "Write", path: root / "notes.md")
      committed = Call(name: "Bash", command: "git -C " & root & " commit -q -am x")

    # Pass turn that writes no checkout, or whose write failed or lies outside each checkout.
    root.writeInto("notes.md", "Notes.\n")
    check findingsUnchecked(root, []).len == 0
    check findingsUnchecked(root, [Call(name: "Read", path: root / "notes.md")]).len == 0
    check findingsUnchecked(root, [Call(name: "Write", path: root / "notes.md", is_failed: true)])
      .len == 0
    check findingsUnchecked(root, [Call(name: "Write", path: other / "x.md")]).len == 0

    # Refuse edit not committed, then commit not marked, and pass commit that mark holds.
    check findingsUnchecked(root, [wrote]).mapIt(it.rule) == @["koch.unchecked-work"]
    discard root.git("add -A")
    discard root.git("commit -q -m 'chore(curator): notes'")
    check findingsUnchecked(root, [wrote]).mapIt(it.rule) == @["koch.unchecked-work"]
    check findingsUnchecked(root, [committed]).mapIt(it.rule) == @["koch.unchecked-work"]

    # Pass commit whose check runs in background, since its end wakes delegate.
    #   Case as found on 2026-12-25: stop refused 17 turns of one delegate, whose checks ran.
    func checked(command: string; is_running = true; is_failed = false; directory = ""): Call =
      ## Write call that runs command in background, from directory.
      Call(
        name: "Bash",
        command: command,
        is_running: is_running,
        is_failed: is_failed,
        directory: directory,
      )
    let clone = other / "clone"  # Other repository; directory in none reads as root.
    createDir(clone)
    discard clone.git("init -q")
    let checking = checked("cd " & root & " && nim r --hints:off koch check > x 2>&1; tail x")
    for calls in [
      @[committed, checking], @[wrote, committed, checking],
      @[committed, checked("nim r koch check")],
      @[committed, checked("binaries/koch check --base:x")],
      @[checked("cd " & root & "; git commit -qam x && nim r koch check")],
      @[committed, checked("nim r koch.nim check")],
      @[committed, checked("out=\"$(nim r koch check)\"")],
      @[committed, checked("bash -c 'cd " & root & " && nim r koch check'", directory = clone)],
      @[committed, checked("nim r koch check", directory = root / "curator")],
      @[committed, checked("pushd " & root & " && nim r koch check", directory = clone)],
      @[committed, checked("cd -- " & root & " && nim r koch check", directory = clone)],
    ]:
      checkpoint calls.mapIt(it.command).join("; ")
      check findingsUnchecked(root, calls).len == 0
    for calls in [
      @[checking, committed], @[committed, checking, wrote],  # work after check began
      @[committed, checked("nim r koch check", is_running = false)],  # it ended, and failed
      @[committed, checked("nim r koch check", is_failed = true)],  # check that never began
      @[committed, checked("nim r koch check-files")], @[committed, checked("nim r koch test x")],
      @[committed, checked("nim check koch.nim")],
      @[committed, checked("cd " & clone & " && nim r koch check")],  # other checkout
      @[committed, checked("nim r koch check", directory = clone)],
      @[committed, checked("nim r koch check --root:" & clone)],
      @[committed, checked("cd $W && nim r koch check")],  # directory that shell alone knows
      @[committed, checked("cd ~/w && nim r koch check")],
      @[committed, checked("cd - && nim r koch check")],
      @[committed, checked("cd && nim r koch check")],
      @[committed, checked("echo 'nim r koch check'")],
    ]:
      checkpoint calls.mapIt(it.command).join("; ")
      check findingsUnchecked(root, calls).len == 1
    root.writeInto("notes.md", "Edit while check runs.\n")
    check findingsUnchecked(root, [committed, checking]).len == 1  # container that ends takes it
    discard root.git("checkout -q -- notes.md")

    # Tell two worktrees of this repository apart, where turn wrote both.
    #   Second `cd` resolves against first, and one command runs both checks.
    let tree_second = other / "second"
    discard root.git("worktree add -q -b curator/second " & tree_second)
    writeFile(tree_second / "notes.md", "Second.\n")
    discard tree_second.git("commit -q -am 'chore(curator): second'")
    let both = @[committed, Call(name: "Bash", command: "git -C " & tree_second & " commit -m x")]
    check findingsUnchecked(root, both).len == 2
    for (calls, left) in [
      (both & @[checking], @["second"]),
      (both & @[checked("cd " & other & " && cd second && nim r koch check")], @["root"]),
      (both & @[checked("cd " & root & " && nim r koch check; cd " & other &
        " && cd second && nim r koch check")], newSeq[string]()),
      (both[0 .. 0] & @[checking] & both[1 .. 1], @["second"]),  # later write is of other one
    ]:
      checkpoint calls.mapIt(it.command).join("; ")
      let found = findingsUnchecked(root, calls)
      check found.len == left.len
      for name in left: check found.anyIt(("second`" in it.message) == (name == "second"))
    discard root.git("worktree remove --force " & tree_second)

    # Read from transcript which command still runs as turn ends.
    #   Case as found by reviewer of #1822: check ended inside turn, and no later wake came.
    let notice = %*{"type": "attachment", "attachment": {"type": "queued_command", "prompt":
      "<task-notification>\n<tool-use-id>c</tool-use-id>\n<status>failed</status>\n" &
      "</task-notification>", "origin": {"kind": "task-notification"}}}
    for (is_background, id, is_ended, is_running) in [
      (false, "c", false, false), (true, "c", false, true), (true, "c", true, false),
      (true, "d", true, true),  # end of other command
    ]:
      let line = %*{"type": "assistant", "message": {"content": [{"type": "tool_use", "id": id,
        "name": "Bash", "input": {"command": "x", "run_in_background": is_background}}]}}
      checkpoint id & " " & $is_background & " " & $is_ended
      let transcript = $line & "\n" & (if is_ended: $notice & "\n" else: "")
      check transcript.parseTurn.calls.mapIt(it.is_running) == @[is_running]

    # Pass commit that mark holds.
    let tree = root.git("rev-parse HEAD^{tree}").strip
    writeFile(pathMark(root, root.git("rev-parse --git-dir").strip), tree & "\n")
    check findingsUnchecked(root, [wrote, committed]).len == 0

    # Pass commit of log of claims alone after mark, as `stop` makes it.
    root.writeInto("curator/overseer/claims.txtpb", "")
    discard root.git("add -A")
    discard root.git("commit -q -m 'chore(overseer): log'")
    check findingsUnchecked(root, [committed]).len == 0

    # Read merge, and commit of failed call, as commit of turn.
    #   Case as found: reviewer of #1541 saw merge pass, and `commit && check` pass where check
    #       failed, so call came back as error.
    root.writeInto("notes.md", "More notes.\n")
    discard root.git("commit -q -am 'chore(curator): more'")
    for call in [
      Call(name: "Bash", command: "git -C " & root & " merge --no-edit x"),
      Call(name: "Bash", command: "git -C " & root & " pull origin main"),
      Call(name: "Bash", command: "git -C " & root & " commit -qam x && nim r koch check",
        is_failed: true),
      Call(name: "Bash", command: "git -C " & other & " fetch -q; git -C " & root & " commit -m x"),
      Call(name: "Bash", command: "git -C " & other & " commit -m x; git -C " & root & " commit"),
    ]:
      checkpoint call.command
      check findingsUnchecked(root, [call]).mapIt(it.rule) == @["koch.unchecked-work"]

    # Pass HEAD that `main` holds, at any age, as detached checkout of root curator.
    #   Case as found: reviewer of #1541 saw primary checkout behind `origin/main` refused, though
    #       `koch check` marks no detached HEAD, so no act of turn could clear it.
    check checkWorkUnchecked(root, false, is_merged = true, is_checked = false).len == 0
    check checkWorkUnchecked(root, false, is_merged = false, is_checked = true).len == 0
    check checkWorkUnchecked(root, false, is_merged = false, is_checked = false).len == 1
    check checkWorkUnchecked(root, true, is_merged = true, is_checked = true).len == 1  # edit
    let main = root.git("rev-parse HEAD").strip
    discard root.git("update-ref refs/remotes/origin/main " & main)
    discard root.git("checkout -q --detach HEAD~1")
    check findingsUnchecked(root, [committed]).len == 0  # behind `origin/main`, never marked

    # Ask for check and one line, and no diff; reply passes, so refused turn cannot loop.
    let
      unchecked = checkWorkUnchecked(root, true, is_merged = false, is_checked = false)
      reason = reasonStop([], [], unchecked = unchecked)
    check reason.startsWith("Run `nim r koch check` in each checkout below (AGENTS.md)")
    check "Reply with one line saying that it runs, or naming its result, and no diff" in reason
    check reason.splitLines.len == 3  # reason line, finding, then acts still owed
    check verdictStop(Turn(text: PLAIN), "", "", "", [], [], [], is_reply = true,
      unchecked = unchecked).len == 0


  test "stop hook asks for read of unread queue, and no diff for it (#742)":
    # What waits in queue can change sign-off, so delegate reads it and names it in one line.
    let
      unread = checkSignoffRead(PLAIN, [])
      reason = reasonStop([], unread)
      both = reasonStop(checkEndTurnUnclosed("Pushed.\n", is_writing = true), unread)
    check reason.startsWith("Read queue before this sign-off stands (GUIDE.md, Output contract)")
    check "take first what waits there, and reply with one line naming it, and no diff" in reason
    check "Close this turn" notin reason
    check reason.splitLines.len == 3  # reason line, finding, then acts still owed
    check both.startsWith("Close this turn") and "Read queue before" in both
    check both.splitLines.len == 5  # each reason line before its finding, then acts still owed


  test "sign-off follows read of open issues of its role, in its turn (#742)":
    # Case as found: curator signed off `done` on 2026-10-24 from turn that read runs alone.
    #   Meanwhile request #730 on label `curator` waited 13 hours unread.
    const
      list = "mcp__github__list_issues"
      role = "contributor/ronri/pga_benchmark, branch `gap-list`"
    let curator = PLAIN.replace(role, "curator, at main")
    check checkSignoffRead(curator, [Call(name: "mcp__github__actions_list")])
      .messages.anyIt("labelled `curator`" in it)
    check checkSignoffRead(curator, [Call(name: "mcp__github__actions_list")])[0].rule ==
      "koch.issue-read"

    # Tool read counts where it names role label or none, and asks for more than closed issues.
    check checkSignoffRead(curator, [Call(name: list, labels: @["curator"], state: "open")])
      .len == 0
    check checkSignoffRead(curator, [Call(name: list, labels: @["curator"])]).len == 0  # both
    check checkSignoffRead(curator, [Call(name: list, state: "open")]).len == 0  # every label
    check checkSignoffRead(curator, [Call(name: list, labels: @["curator"], state: "closed")])
      .len == 1
    check checkSignoffRead(curator, [Call(name: list, labels: @["architect"])]).len == 1

    # Shell read counts through `gh issue list` and `gh api`, in each form of flag `gh` takes.
    for command in [
      "gh issue list --label curator",
      "gh issue list -l curator --limit 10",
      "gh issue ls --label=curator",
      "gh issue list -lcurator",
      "gh issue list -l 'architect,curator'",
      "cd /x && gh issue list --state open -l curator",
      "gh issue list",
      "gh api 'repos/o/r/issues?labels=curator&state=open'",
      "gh api repos/{owner}/{repo}/issues",
    ]:
      check checkSignoffRead(curator, [Call(name: "Bash", command: command)]).len == 0
    for command in [
      "gh issue list -l curator --state closed",
      "gh issue list -s closed -l curator",
      "gh issue view 730",
      "gh pr list -l curator",
      "gh api 'repos/o/r/issues?labels=curator&state=closed'",
      "gh api repos/o/r/issues/730/comments",
      "gh api 'search/issues?q=label:curator'",
    ]:
      check checkSignoffRead(curator, [Call(name: "Bash", command: command)]).len == 1

    # Role comes from sign-off: contributor reads its own label, coordinator reads `architect`.
    const encoded = "gh api 'repos/o/r/issues?labels=contributor%2Fronri%2Fpga_benchmark'"
    check checkSignoffRead(PLAIN, [Call(name: "Bash", command: encoded)]).len == 0
    check checkSignoffRead(PLAIN, [Call(name: list, labels: @["curator"])]).len == 1
    let coordinator = PLAIN.replace(role, "coordinator")
    check checkSignoffRead(coordinator, [Call(name: list, labels: @["architect"])]).len == 0
    check checkSignoffRead(coordinator, [Call(name: list, labels: @["coordinator"])]).len == 1

    # Message with no sign-off, or role line naming no role string, asks nothing here.
    check checkSignoffRead("Done.\n", []).len == 0
    check checkSignoffRead(PLAIN.replace("contributor/ronri/pga_benchmark", "maintainer"), [])
      .len == 0


  test "turn ends with sign-off once delegate stops, else with working line":
    # Sign-off only when done, blocked or waiting; working line while work runs (GUIDE.md).
    const working =
      "Pushed.\n\n**Working:** run 890 of `check`, about 6 min, whose result wakes me.\n"
    check checkEndTurn(SIGNOFF, BRANCH, is_writing = true).len == 0
    check checkEndTurn(working, BRANCH, is_writing = true).len == 0
    check checkEndTurn("Pushed.\n", BRANCH, is_writing = true).messages.anyIt("turn that" in it)
    check checkEndTurn("Pushed.\n\n**Working:**\n", BRANCH, is_writing = true)
      .messages.anyIt("turn that" in it)  # names nothing
    check checkEndTurn(working & "\nMore.\n", BRANCH, is_writing = true)
      .messages.anyIt("turn that" in it)  # working line is last
    check checkEndTurn(SIGNOFF.replace("**Summary:**", "**Gist:**"), BRANCH, is_writing = true)
      .messages.anyIt("lacks `**Summary:**`" in it)  # sign-off read in full
    let working_state = PLAIN.replace("**State:** done", "**State:** working")
    check checkEndTurn(working_state, BRANCH, is_writing = true)
      .messages.anyIt("got `working`" in it and "**Working:**" in it)  # no state for work


  test "working line gives expected time of each wait, as SI writes it (D1 a and D2 a of #1214)":
    # Case: working line named what runs and what wakes delegate, and no time.
    #   So Architect could not tell wait of 3 min from one of 30 min.
    #   Domain: minutes, hours and seconds as symbols, word of time and metre that read as none.
    #     Domain also holds label alone, and turn that wrote nothing.
    for line in ["run 890 of `check`, about 6 min (from its last 3 runs)", "builder, about 1 h",
        "a timer of 5 s wakes this delegate"]:
      check checkWorking("Pushed.\n\n**Working:** " & line & ".\n", Subagents(), KINDS).len ==
        0  # time given
    for line in ["run 890 of `check`, whose result wakes me", "a timer of 5 seconds",
        "a walk of 12 m"]:
      let found = checkWorking("Pushed.\n\n**Working:** " & line & ".\n", Subagents(), KINDS)
      check found.mapIt(it.rule) == @["koch.working-time"]  # no time read
      check found.messages == @["working line gives expected time of each wait it names, as " &
        "`about 6 min` (GUIDE.md, The sign-off); got `" & line & ".`"]
    check checkWorking("Read.\n\n**Working:** run 890 of `check`.\n", Subagents(), KINDS)
      .mapIt(it.rule) == @["koch.working-time"]  # whatever turn did
    check checkWorking("Done.\n", Subagents(), KINDS).len == 0  # no working line


  test "working line gives median and range of time of prediction its call took (D1 a of #1214)":
    # Case: builder of `PREDICTION_TABLES` takes 20 to 120 min, 50 min at median.
    #   So working line of turn of its call gives both.
    #   Domain: both given, median or range missing, and call of earlier turn.
    #     Domain also holds block with no estimate of time.
    let
      asked = lineUser("Build the check.", "human")
      wake = lineUser("<task-notification>timer</task-notification>", "task-notification")
      start = asked & lineSaid(PREDICTION_TABLES) & wake & linesAgent("builder")
    proc held(transcript: string): seq[Finding] =
      ## Read findings of time that working line of last message gives against its prediction.
      let turn = transcript.parseTurn
      checkWorking(turn.text, turn.subagents, KINDS)

    check held(start & lineSaid("**Working:** builder, about 50 min (20 to 120 min).")).len == 0
    for line in ["builder, about 40 min (20 to 120 min)", "builder, about 50 min"]:
      let found = held(start & lineSaid("**Working:** " & line & "."))
      check found.mapIt(it.rule) == @["koch.working-time"]  # median or range missing
      check found.messages == @["working line gives median `50 min` and range `20 to 120 min` " &
        "of time that prediction of `builder` estimates (GUIDE.md, The sign-off); got `" & line &
        ".`"]
    check held(start & lineSaid("Started.") & wake &
      lineSaid("**Working:** builder, about 30 min more.")).len == 0  # call of earlier turn
    check held(start & lineQueued("builder", "abuilder") &
      lineSaid("**Working:** CI run 891 on `1a2b3c4`, about 6 min.")).len == 0  # reported in turn
    let ahead = PREDICTION_TABLES.replace("| 6 | The builder uses",
      "| 9 | The static pass takes 10 to 15 s at the head. | 10 s | 12 s | 15 s | The log. |\n" &
        "| 6 | The builder uses")
    check held(asked & lineSaid(ahead) & wake & linesAgent("builder") &
      lineSaid("**Working:** builder, about 50 min (20 to 120 min).")).len == 0  # last estimate
    let untimed = PREDICTION_TABLES.replace("| 8 | The builder takes 20 to 120 min. | 20 min | " &
      "50 min | 120 min | The line `**Subagent:**`. |\n", "")
    check untimed != PREDICTION_TABLES
    check held(asked & lineSaid(untimed) & wake & linesAgent("builder") &
      lineSaid("**Working:** builder, about 1 h.")).len == 0  # no estimate of time


  test "table of waits above working line gives each wait, and line when all end (D4 a of #1214)":
    # Case: Architect read times of several waits in one line poorly.
    #   So Architect ruled table right above working line where two or more waits run.
    #     Architect ruled time all of them end in line too.
    #   Domain:
    #     Table that holds, and row with no time or no range.
    #     Line before longest row ends.
    #     Table of one row, other header, and table inside block of prediction.
    #     Row of subagent against its prediction.
    const
      header = "| Wait | Expected | 90% range | Basis |\n| --- | ---: | ---: | --- |\n"
      rows = "| reviewer | 9 min | 4 to 18 min | its prediction |\n" &
        "| CI on `c9cbf940e` | 13 min | 10 to 20 min | its last 3 runs |\n"
      line = "**Working:** two waits, all ended in about 13 min (10 to 20 min).\n"
    proc held(text: string): seq[Finding] =
      ## Read findings of working line of message that pushed, with no call of subagent.
      checkWorking("Pushed.\n\n" & text, Subagents(), KINDS)

    check held(header & rows & "\n" & line).len == 0  # table holds
    check held(header & rows & line).len == 0  # no blank line between
    for row in ["| CI | soon | 10 to 20 min | its last 3 runs |",
        "| CI | 13 min | 10 or 20 min | its last 3 runs |"]:
      check held(header & rows & row & "\n" & line).messages == @["row of table of waits gives " &
        "expected time and 90% range, as `9 min` and `4 to 18 min` (GUIDE.md, The sign-off); " &
        "got `" & row & "`"]  # no time, or no range
    for named in ["two waits, all ended in about 9 min.",
        "two waits, all ended in about 9 min (4 to 18 min)."]:
      check held(header & rows & "**Working:** " & named & "\n").messages == @["working line " &
        "gives time all waits of table end, `13 min` at least (GUIDE.md, The sign-off); got `" &
        named & "`"]  # before longest ends, range aside
    check held(header & "| reviewer | 9 min | 4 to 18 min | its prediction |\n" &
      "**Working:** the reviewer, about 9 min.\n").messages == @["table of waits holds two " &
        "waits or more, as one wait takes working line alone (GUIDE.md, The sign-off); got " &
        "`| reviewer | 9 min | 4 to 18 min | its prediction |`"]  # one wait
    check held("| Wait | Time |\n| --- | --- |\n| CI | 13 min |\n| reviewer | 9 min |\n" &
      line).messages == @["table of waits takes header `| Wait | Expected | 90% range | Basis |` " &
        "(GUIDE.md, The sign-off); got `| Wait | Time |`"]  # other header
    check held("| wait | Expected | 90% range | Basis |\n| --- | --- | --- | --- |\n" & rows &
      line).messages == @["table of waits takes header `| Wait | Expected | 90% range | Basis |` " &
        "(GUIDE.md, The sign-off); got `| wait | Expected | 90% range | Basis |`"]  # other case
    check heldBlock(PREDICTION_TABLES.replace(
      "**Working:** a timer of 5 s wakes this delegate, and the next turn starts the builder.",
      header & rows & line.strip,
    )).len == 0  # table inside block of prediction

    let
      asked = lineUser("Build the check.", "human")
      wake = lineUser("<task-notification>timer</task-notification>", "task-notification")
      start = asked & lineSaid(PREDICTION_TABLES) & wake & linesAgent("builder")
      ci = "| CI on `c9cbf940e` | 13 min | 10 to 20 min | its last 3 runs |\n"
    proc heldCall(text: string): seq[Finding] =
      ## Read findings of working line of last message, after call that took prediction.
      let turn = (start & lineSaid(text)).parseTurn
      checkWorking(turn.text, turn.subagents, KINDS)

    check heldCall(header & "| builder | 50 min | 20 to 120 min | its prediction |\n" & ci &
      "**Working:** two waits, all ended in about 50 min (20 to 120 min).").len == 0  # row holds
    check heldCall(header & "| builder | 40 min | 20 to 120 min | its prediction |\n" & ci &
      "**Working:** two waits, all ended in about 50 min (20 to 120 min).").messages == @[
        "table of waits gives row with median `50 min` and range `20 to 120 min` of time that " &
          "prediction of `builder` estimates (GUIDE.md, The sign-off); got `40 min, 20 to 120 " &
          "min; 13 min, 10 to 20 min`"]  # median missing


  test "sign-off takes shape check whatever its turn did, and one quoted in fence is none (#844)":
    # Ruling on #844: each message that holds sign-off takes shape check.
    #   Check is not only for message of turn that pushed or posted.
    #   Reason: sign-off can close turn that wrote nothing.
    let gist = SIGNOFF.replace("**Summary:**", "**Gist:**")
    check checkEndTurn(gist, BRANCH, is_writing = false)
      .messages.anyIt("lacks `**Summary:**`" in it)
    check checkEndTurn(SIGNOFF, BRANCH, is_writing = false).messages == newSeq[string]()
    check checkEndTurn("Read.\n", BRANCH, is_writing = false).len == 0  # no sign-off, none asked
    # Sign-off in fence is quoted example, so message holds none, and no read follows it.
    let quoted = "The form:\n\n```md\n" & gist & "```\n"
    check checkEndTurn(quoted, BRANCH, is_writing = false).len == 0
    check checkEndTurn(quoted, BRANCH, is_writing = true).messages.anyIt("turn that" in it)
    check checkEndTurn(quoted, BRANCH, is_writing = true).anyIt(it.rule == "koch.turn-end")
    check checkEndTurn(quoted & "\n" & SIGNOFF, BRANCH, is_writing = true).len == 0  # real one
    check checkSignoffRead(quoted, []).len == 0


  test "message names issue and pull request by link first, then by number alone":
    # Long form once, as one link of short description and number (GUIDE.md, Output contract).
    const linked = "[the ledger fix (#456)](https://x/456), [#457] and " &
      "[the fixers (#441)][#441].\n\n[#457]: https://x/457\n[#441]: https://x/441\n"
    check checkNumbersBare(linked).len == 0
    check checkNumbersBare("Merged #463.\n").messages.anyIt("`#463` bare before any link" in it)
    check checkNumbersBare("Merged #463.\n").anyIt(it.rule == "koch.bare-number")
    check checkNumbersBare("[the ledger fix (#456)](https://x/456) merged, so #456 closes.\n")
      .len == 0  # after its link, number alone
    check checkNumbersBare("Merged #456.\n\n[The ledger fix (#456)](https://x/456) holds.\n")
      .len == 1  # bare before its link
    check checkNumbersBare("#456 is [the ledger fix (#456)](https://x/456).\n").len == 1  # line
    check checkNumbersBare("| 1 | ✅ | Gap list | #331 | green |\n\nThen #331 waits.\n")
      .len == 0  # row names its item
    check checkNumbersBare("See `#463` and\n```\n#464\n```\n").len == 0  # code
    check checkNumbersBare("``run `#463` here``\n").len == 0  # span of two backticks
    check checkNumbersBare("Undefined [#465] stays bare.\n").len == 1  # no definition
    check checkNumbersBare("&#169; and x/y#12 and a#3\n").len == 0  # reference, fragment
    check checkNumbersBare("#463 then #463 again, and #7\n").len == 2  # each number once


  test "message writes each link inline, since reference link defined below shows raw":
    # Claude Code shows `[text][label]` as text where its definition stands below it.
    check checkLinksReference("[the ledger fix (#456)](https://x/456) merged.\n").len == 0
    check checkLinksReference("[the fixers (#441)][#441].\n\n[#441]: https://x/441\n")
      .messages.anyIt("`[#441]` by reference" in it)
    check checkLinksReference("[the fixers (#441)][#441].\n\n[#441]: https://x/441\n")[0].rule ==
      "koch.reference-link"
    check checkLinksReference("```\n[#441]: https://x/441\n```\n").len == 0  # code
    check checkLinksReference("[#1]: https://x/1\n[#2]: https://x/2\n").len == 1  # once


  test "message cites each charter reference by short description, never bare":
    # Short description and its reference, as `names read head first (V.2)` (GUIDE.md, Output
    #     contract).
    #   Each passing form stands beside bare `V.2`.
    #     So stub reporting nothing fails it as stub reporting every reference does.
    check checkReferencesBare("X.9 says so.\n").messages == @[
      "message cites `X.9` with no description (GUIDE.md, Output contract); help: cite each " &
        "article and duty first by short description and its reference, as " &
        "`expression spacing (X.9)`, then reference alone",
    ]
    check checkReferencesBare("X.9 says so.\n").anyIt(it.rule == "koch.bare-reference")
    check citedBare("It holds under V.2 here.\n") == @["V.2"]
    check citedBare("Then duty 3 waits.\n") == @["duty 3"]
    check citedBare("(X.9) opens the line.\n") == @["X.9"]
    check citedBare("- (X.9) opens a bullet.\n") == @["X.9"]
    check citedBare("Spacing (X.9 stays open.\n") == @["X.9"]  # no closing parenthesis
    check citedBare("Expression spacing (X.9) holds, and V.2 alone.\n") == @["V.2"]
    check citedBare("No evidence (Article VIII.1) holds, and V.2 alone.\n") == @["V.2"]
    check citedBare("Both hold here (X.2, X.9), and V.2 alone.\n") == @["V.2"]  # one parenthesis
    check citedBare("A check that reddens a project (duty 3), and V.2 alone.\n") == @["V.2"]
    check citedBare("See `X.9`, and V.2 alone.\n") == @["V.2"]  # code span
    check citedBare("```\nX.9 and duty 3\n```\nV.2 alone.\n") == @["V.2"]  # fenced code
    check citedBare("[X.9](https://x/9) and [IV.4], and V.2 alone.\n\n[IV.4]: https://x/4\n") ==
      @["V.2"]  # inline link, and shortcut link message defines
    check citedBare("Nim 2.2.12, D1, D2, §5, MIX.3, IX.2.1 and a/V.2, and V.2 alone.\n") ==
      @["V.2"]  # version, decision, section, longer token
    check citedBare("X.9 then X.9 again, Duty 3 and duty 3.\n") == @["X.9", "Duty 3"]  # once
    check citedBare("Expression spacing (X.9) holds, so X.9 alone after it.\n").len == 0
    check citedBare("A check that reddens a project (duty 3), then Duty 3 alone.\n").len == 0
    check citedBare("X.9 first, then expression spacing (X.9).\n") == @["X.9"]  # bare before


  test "sign-off decision names its class and its home in sentence after its question (#1433)":
    # Ruling on #1433: decision is short paragraph.
    #   So sentence after question carries class and home.
    #   Coordinator lifts that sentence into context of card unchanged.
    check checkSignoff(SIGNOFF, BRANCH).messages == newSeq[string]()
    check checkSignoff(SIGNOFF.replace("It blocks this delegate, and\n", ""), BRANCH)
      .messages.anyIt("gives class and home" in it and "got `its ruling goes on" in it)
    let known =
      checkSignoff(SIGNOFF.replace("A fact on #331, which\n", "Known,\n"), BRANCH).messages
    check known.len == 1  # ℹ️ reads as fact, so missing sentence asks for no option
    check known.anyIt("gives class and home" in it)  # fact names its home after `A fact on`
    const others = "It blocks this delegate and "
    check checkSignoff(
      SIGNOFF.replace("It blocks this delegate,", others & "the visualiser,"),
      BRANCH,
    ).messages.anyIt("role string; got `the visualiser`" in it)
    check checkSignoff(
      SIGNOFF.replace("It blocks this delegate,", others & "curator, curator/overseer,"),
      BRANCH,
    ).len == 0
    let workaround = SIGNOFF
      .replace("It blocks this delegate,", "It has a workaround: a fork,")
      .replace("**State:** blocked", "**State:** waiting")
    check checkSignoff(workaround, BRANCH).len == 0
    check checkSignoff(SIGNOFF.replace("delegate, and\nits ruling", "delegate. Its ruling"), BRANCH)
      .messages.anyIt("names its home after `, and its ruling goes on`" in it)


  test "sign-off decision takes name that holds its home, which its first sentence names (#1255)":
    # Rulings `#1255D3 a`, `#1255D4 c` and `#1255D5 a`: name holds home, as `#1138D2`.
    #   Each home numbers its own decisions.
    #   No decision stands outside home, fact among them.
    check checkSignoff(SIGNOFF, BRANCH).messages == newSeq[string]()  # #310D1, then #331D1.
    let late = SIGNOFF.replace("#310D1", "#310D7")
    check checkSignoff(late, BRANCH).messages == newSeq[string]()  # home past six rulings
    check checkSignoff(SIGNOFF.replace("#310D1", "#310D0"), BRANCH)
      .messages.anyIt("numbers its decisions from 1; got `#310D0`" in it)  # below first
    check checkSignoff(SIGNOFF.replace("**ℹ️ #331D1.", "**ℹ️ D2."), BRANCH)
      .messages.anyIt("names its home first" in it and "got `D2`" in it)  # fact takes home too
    for heading in ["**⚠️ #310D1: Keep", "**⚠️ #310D1 Keep"]:
      checkpoint heading
      check checkSignoff(SIGNOFF.replace("**⚠️ #310D1. Keep", heading), BRANCH)
        .messages.anyIt("closes its name with period" in it)  # name ends where period stands
    check checkSignoff(SIGNOFF.replace("goes on #310.", "goes on #311."), BRANCH)
      .messages.anyIt("names its home `#310`; got `#311`" in it)
    for longer in ["#3100", "#1310", "310"]:
      checkpoint longer
      check checkSignoff(SIGNOFF.replace("goes on #310.", "goes on " & longer & "."), BRANCH)
        .messages.anyIt("names its home `#310`" in it)  # digits of other item, or no mark
    check checkSignoff(SIGNOFF.replace("A fact on #331,", "A fact on #332,"), BRANCH)
      .messages.anyIt("names its home `#331`; got `#332`" in it)  # fact names its home too
    for link in ["[names in the tests (#310)](https://github.com/mraxilus/delegations/issues/310)",
        "[ruling](https://github.com/mraxilus/delegations/pull/310#issuecomment-7)"]:
      checkpoint link
      check checkSignoff(SIGNOFF.replace("goes on #310.", "goes on " & link & "."), BRANCH)
        .messages == newSeq[string]()
    let twice = SIGNOFF
      .replace("**ℹ️ #331D1.", "**ℹ️ #310D1.")
      .replace("A fact on #331,", "A fact on #310,")
    check checkSignoff(twice, BRANCH).messages.anyIt("got `#310D1` twice" in it)


  test "sign-off decision offers two to four short options, in order of chance of each (#1433)":
    # Ruling on #1433: options take order of chance that Architect picks each one.
    #   Chances sum to 100%, so they read as one forecast of one ruling.
    const
      rename = "- **b. Rename** (25%): twelve suites change. A reader new to the book needs " &
        "no glossary.\n"
      more = "glossary.\n- c. Drop (0%): x.\n- d. Wait (0%): x.\n- e. Ask (0%): x.\n"
    check checkSignoff(SIGNOFF.replace(rename, ""), BRANCH)
      .messages.anyIt("offers 2 to 4 options; got `1`" in it)
    check checkSignoff(SIGNOFF.replace("glossary.\n", more), BRANCH)
      .messages.anyIt("offers 2 to 4 options; got `5`" in it)
    check checkSignoff(SIGNOFF.replace("**a. Keep**", "**a. Keep both names here**"), BRANCH)
      .messages.anyIt("at most 3 words" in it)
    check checkSignoff(SIGNOFF.replace("**a. Keep** (75%):", "**a. Keep**:"), BRANCH)
      .messages.anyIt("`<letter>. <label> (<chance>%): <explanation>`" in it)  # no chance
    # Mark of percent with no digit before it holds no chance, so option never reads as 0%.
    let bare = SIGNOFF.replace("(75%):", "(100%):").replace("(25%):", "(%):")
    check checkSignoff(bare, BRANCH)
      .messages.anyIt("`<letter>. <label> (<chance>%): <explanation>`" in it)
    const explanation = " the tests stay as they are. Each suite reads as the book does."
    check checkSignoff(SIGNOFF.replace(explanation, ""), BRANCH)
      .messages.anyIt("`<letter>. <label> (<chance>%): <explanation>`" in it)  # no explanation
    check checkSignoff(SIGNOFF.replace("**b. Rename**", "**c. Rename**"), BRANCH)
      .messages.anyIt("letters in order from `a`; got `c`" in it)
    let rising = SIGNOFF
      .replace("(75%)", "(25%x)")
      .replace("(25%)", "(75%)")
      .replace("(25%x)", "(25%)")
    check checkSignoff(rising, BRANCH)
      .messages.anyIt("order of chance" in it and "got `75%` after `25%`" in it)
    check checkSignoff(SIGNOFF.replace("(75%)", "(70%)"), BRANCH)
      .messages.anyIt("sum to 100%; got `95%`" in it)
    check checkSignoff(SIGNOFF.replace("in the tests?**", "in the tests.**"), BRANCH)
      .messages.anyIt("ends with `?`" in it)


  test "sign-off decision predicts its top option, and recommends one with its chance (#1433)":
    # Ruling on #1433: prediction names top option, and recommendation gives chance it is right.
    const
      predicts = "**I predict you choose a**, because you kept the names of the authority " &
        "before.\n\n"
      recommends = "**I recommend a (85%)**, because both names are the names of the authority." &
        "\n\n"
    check checkSignoff(SIGNOFF.replace("you choose a**", "you choose b**"), BRANCH)
      .messages.anyIt("names its top option `a`; got `b`" in it)
    check checkSignoff(SIGNOFF.replace(predicts, ""), BRANCH)
      .messages.anyIt("lacks `I predict you choose`" in it)
    check checkSignoff(SIGNOFF.replace("I recommend a (85%)", "I recommend c (85%)"), BRANCH)
      .messages.anyIt("names letter of one option" in it and "got `c`" in it)
    check checkSignoff(SIGNOFF.replace("I recommend a (85%)", "I recommend a"), BRANCH)
      .messages.anyIt("chance that it is right" in it)
    check checkSignoff(SIGNOFF.replace("I recommend a (85%)", "I recommend a (185%)"), BRANCH)
      .messages.anyIt("chance that it is right" in it)  # above all chances
    check checkSignoff(SIGNOFF.replace("I recommend a (85%)", "I recommend a (0%)"), BRANCH)
      .messages.anyIt("chance that it is right" in it)  # below all chances
    let period = SIGNOFF.replace("(85%)**, because", "(85%)**. Keep, because")
    check checkSignoff(period, BRANCH).len == 0  # chance closed by period
    check checkSignoff(SIGNOFF.replace(recommends, ""), BRANCH)
      .messages.anyIt("lacks `I recommend`" in it)
    check checkSignoff(SIGNOFF.replace("**Delay costs:** #331 stays a draft.\n\n", ""), BRANCH)
      .messages.anyIt("lacks `Delay costs:`" in it)


  test "decision that proposes term gives words of its field, each with source (row 72 of #1525)":
    # Ruling `#1525D36 a`: delegate searches papers, standards and toolkits before it coins word.
    #   Most questions follow real cards: some propose term, and others speak of words alone.
    const
      question = "Keep the names `rga4d` and `cga5d` in the tests?"
      gains = "the tests stay as they are."
      source = "**Words of the field:** \"nonce word\" " &
        "([Wikipedia](https://en.wikipedia.org/wiki/Nonce_word)).\n\n"
      predicts = "**I predict you choose a**"

    func isAsked(message: string): bool =
      ## Tell whether sign-off takes finding that names words of field.
      checkSignoff(message, BRANCH).messages.anyIt("proposes term" in it)

    for proposing in [
      "Which word replaces \"wave\"?", "Take Lineage as the word for the lit boxes?",
      "Take act, part and hand as the words of this module?", "Which term names both?",
      "Which wording is it, and which word names both?",
      "Take `unlisted lujvo` as the term for a lujvo that no list holds?",
    ]:
      let bare = SIGNOFF.replace(question, proposing)
      check bare.isAsked
      check checkSignoff(bare.replace(predicts, source & predicts), BRANCH).len == 0
    for other in [
      question, "Shall each proposed term start from the words of its field?",
      "Write the rules into the charter, in the words above?", "Which name does that module take?",
      "Which wording does the page show?", "Which words does the button show?",
    ]: check checkSignoff(SIGNOFF.replace(question, other), BRANCH).len == 0

    # Option that gives glossary term proposes one too, whatever its question says.
    check SIGNOFF.replace(gains, "the root glossary gains two names.").isAsked
    check SIGNOFF.replace("twelve suites change.", "The glossary gains one name.").isAsked
    check not SIGNOFF.replace(gains, "the root glossary loses a name.").isAsked

    # Source is page outside this repository and its published pages.
    for (field, is_asked) in {
      "\"nonce word\", as linguists say": true,  # word with no link
      "none, by [our record](https://github.com/mraxilus/delegations/issues/913)": true,
      "none, by [our page](https://claude.ai/artifact/abc)": true,
      "none, by [the record](PROVENANCE.md)": true,
      "none, by [our page](https://claude.ai/artifact/abc) and [ISO 704](https://www.iso.org/)":
        false,
      "none in [the grammar](https://lojban.github.io/cll/4/5/)": false,
      "\"walker\", by [the toolkit](https://github.com/nim-lang/Nim)": false,
    }:
      let said = "**Words of the field:** " & field & ".\n\n"
      check is_asked == SIGNOFF.replace(question, "Which word names both?")
        .replace(predicts, said & predicts).isAsked

    # Fact asks nothing, so it owes no words, whatever it chose.
    let fact = SIGNOFF.replace("The cga5d baseline runs on the machine of this delegate.",
      "The record takes baseline as the term for it.")
    check fact != SIGNOFF and checkSignoff(fact, BRANCH).len == 0


  test "sign-off fact gives what it chose and its alternatives, and asks nothing (#1433)":
    # Ruling on #1433: fact records choice made alone, as `Chose:` and `Alternatives:`.
    #   So it offers no option, predicts no pick and recommends none.
    const
      chose = "- **Chose:** a machine of 16 GB runs the baseline, since the runner has 7 GB.\n"
      alternatives = "- **Alternatives:** a larger runner costs money, and a smaller baseline " &
        "drops cga5d.\n"
      overturn = "you can still overturn.\n\n"
    check checkSignoff(SIGNOFF.replace(alternatives, ""), BRANCH)
      .messages.anyIt("lacks `Alternatives:`" in it)
    check checkSignoff(SIGNOFF.replace(chose, ""), BRANCH).messages.anyIt("lacks `Chose:`" in it)
    let asks = SIGNOFF.replace(overturn, overturn & "- **a. Buy** (100%): x.\n")
    check checkSignoff(asks, BRANCH).messages.anyIt("offers no option" in it)
    check checkSignoff(asks, BRANCH).anyIt(it.rule == "koch.decision")
    let picks = SIGNOFF.replace("drops cga5d.\n", "drops cga5d.\n\n**I recommend a (90%)**, x.\n")
    check checkSignoff(picks, BRANCH).messages.anyIt("picks no option" in it)
    let predicts =
      SIGNOFF.replace("drops cga5d.\n", "drops cga5d.\n\n**I predict you choose a**, x.\n")
    check checkSignoff(predicts, BRANCH).messages.anyIt("picks no option" in it)
    let delays = SIGNOFF.replace("drops cga5d.\n", "drops cga5d.\n\n**Delay costs:** x.\n")
    check checkSignoff(delays, BRANCH).messages.anyIt("gives no `Delay costs:`" in it)


  test "sign-off decisions stand by class, as queue sorts them (#1435)":
    # Ruling `#1435D3 a`: decision that blocks several roles comes first.
    #   Then come one that blocks delegate alone, one with workaround, and each fact.
    #   So Architect rules first on what costs most while it waits (COORDINATOR.md, section
    #       `The queue`).
    let
      at_blocks = SIGNOFF.find("**⚠️ #310D1.")
      at_fact = SIGNOFF.find("**ℹ️ #331D1.")
      at_next = SIGNOFF.find("**Next step:**")
      (head, tail) = (SIGNOFF[0..<at_blocks], SIGNOFF[at_next..^1])
      blocks = SIGNOFF[at_blocks..<at_fact]
      fact = SIGNOFF[at_fact..<at_next]
      others = blocks
        .replace("#310D1", "#310D2")
        .replace("It blocks this delegate,", "It blocks this delegate and curator,")
      workaround = blocks
        .replace("#310D1", "#310D3")
        .replace("It blocks this delegate,", "It has a workaround: a fork,")
    check checkSignoff(head & others & blocks & workaround & fact & tail, BRANCH)
      .messages == newSeq[string]()  # each class in order of queue
    check checkSignoff(head & fact & blocks & tail, BRANCH)
      .messages.anyIt("by class" in it and "got `#310D1` after `#331D1`" in it)  # fact first
    check checkSignoff(head & workaround & blocks & fact & tail, BRANCH)
      .messages.anyIt("got `#310D1` after `#310D3`" in it)  # workaround before block
    check checkSignoff(head & blocks & others & fact & tail, BRANCH)
      .messages.anyIt("got `#310D2` after `#310D1`" in it)  # several roles after one
    check checkSignoff(head & blocks & workaround & others & fact & tail, BRANCH)
      .messages.anyIt("got `#310D2` after `#310D3`" in it)  # several roles after workaround
    check checkSignoff(head & fact & blocks & workaround & tail, BRANCH)
      .messages.anyIt("got `#310D3` after `#331D1`" in it)  # highest class above, not last one
    let twin = blocks.replace("#310D1", "#310D4")
    check checkSignoff(head & twin & blocks & fact & tail, BRANCH)
      .messages == newSeq[string]()  # one class keeps order of delegate

    # Domain: decision whose class reads in neither form takes finding of its class alone.
    let unread = blocks.replace("#310D1", "#310D5").replace("It blocks this delegate, and\n", "")
    check checkSignoff(head & blocks & fact & unread & tail, BRANCH)
      .messages.anyIt("gives class and home" in it)
    check checkSignoff(head & blocks & fact & unread & tail, BRANCH)
      .messages.allIt("by class" notin it)
    check checkSignoff(head & fact & unread & blocks & tail, BRANCH)
      .messages.anyIt("got `#310D1` after `#331D1`" in it)  # unread class keeps class above


  test "sign-off decision reads label of each option and its pick through bold (#844)":
    # Case as found: example of #844 sets each label and pick in bold.
    #   Hook read `D1` as offering no option, and its pick as `**a**`.
    check checkSignoff(SIGNOFF, BRANCH).messages == newSeq[string]()
    let plain = SIGNOFF
      .replace("- **a. Keep** (75%)", "- a. Keep (75%)")
      .replace("- **b. Rename** (25%)", "- b. Rename (25%)")
      .replace("**I predict you choose a**", "I predict you choose a")
      .replace("**I recommend a (85%)**", "I recommend a (85%)")
      .replace("**Delay costs:**", "Delay costs:")
      .replace("- **Chose:**", "- Chose:")
      .replace("- **Alternatives:**", "- Alternatives:")
    check checkSignoff(plain, BRANCH).messages == newSeq[string]()  # bold is no rule
    check checkSignoff(SIGNOFF.replace("**a. Keep** (75%):", "**a. Keep (75%):**"), BRANCH)
      .messages == newSeq[string]()  # chance and colon inside bold
    # Domain: bold hides no rule of option or pick.
    check checkSignoff(SIGNOFF.replace("**a. Keep**", "**a. Keep both names here**"), BRANCH)
      .messages.anyIt("at most 3 words" in it)
    check checkSignoff(SIGNOFF.replace("**I recommend a", "**I recommend c"), BRANCH)
      .messages.anyIt("names letter of one option" in it and "got `c`" in it)


  test "sign-off decision reads its paragraph and each option across wrapped lines (#1433)":
    # Domain: heading, first sentence, option and pick each wrap, as GUIDE.md wraps at 100.
    #   Blank line ends paragraph, so sentence past it reads as none.
    let wrapped = SIGNOFF
      .replace("in the tests?** It blocks", "in\nthe tests?** It blocks")
      .replace("as they are. Each suite", "as they are.\n  Each suite")
      .replace("**I recommend a (85%)**", "**I recommend a\n(85%)**")
      .replace("**b. Rename** (25%)", "**b. Rename**\n  (25%)")
    check checkSignoff(wrapped, BRANCH).messages == newSeq[string]()
    check checkSignoff(SIGNOFF.replace("delegate, and\nits ruling", "delegate, and\n\nits ruling"),
      BRANCH).messages.anyIt("names its home" in it)

    # Domain: heading opens decision of its own with no blank line before it.
    #   Old parser read line by line, so it read such heading too.
    const chose = "- **Chose:** a machine of 16 GB runs the baseline, since the runner has 7 GB.\n"
    let glued = SIGNOFF.replace("draft.\n\n**ℹ️ #331D1.", "draft.\n**ℹ️ #331D1.")
    check checkSignoff(glued, BRANCH).messages == newSeq[string]()
    check checkSignoff(glued.replace(chose, ""), BRANCH).messages.anyIt("lacks `Chose:`" in it)

    # Domain: item that opens with `e.g.` is no option, since letter and period part from words.
    #   English check reads `e.g` apart, as word outside its dictionary.
    let example =
      SIGNOFF.replace("algebras so.\n", "algebras so.\n\n- e.g. a fork of the runner.\n")
    check checkSignoff(example, BRANCH).allIt(it.rule != "koch.decision")


  test "sign-off rows name who acts":
    const waits = "checklist 6, #310D1 |"
    check checkSignoff(SIGNOFF.replace(waits, "checklist 6, the Architect |"), BRANCH)
      .messages.anyIt("names decision it waits on" in it)
    check checkSignoff(SIGNOFF.replace(waits, "checklist 6, #310D3 |"), BRANCH)
      .messages.anyIt("names decision it waits on" in it)  # no such decision
    for short in ["D1", "10D1"]:
      checkpoint short
      check checkSignoff(SIGNOFF.replace(waits, "checklist 6, " & short & " |"), BRANCH)
        .messages.anyIt("by its whole name" in it)  # Architect may type short form, delegate never
    for written in ["`#310D1`", "[#310D1](https://github.com/mraxilus/delegations/issues/310)"]:
      checkpoint written
      check checkSignoff(SIGNOFF.replace(waits, "checklist 6, " & written & " |"), BRANCH)
        .messages == newSeq[string]()  # whole name in code span, or as link
    check checkSignoff(SIGNOFF.replace("contributor/ronri/pga_visualiser, fix", "they fix"), BRANCH)
      .messages.anyIt("opens second cell with role string" in it)
    check checkSignoff(
      SIGNOFF.replace("contributor/ronri/pga_visualiser, fix", "outside, GitHub fixes runner"),
      BRANCH,
    ).messages == newSeq[string]()
    # Checklist tag may open second cell, and role string then follows it.
    const answered = "| ✅ 7. The request of the curator is answered | checklist 2, #330 |"
    check checkSignoff(
      SIGNOFF.replace(answered, "| ⛔ 7. The request of the curator waits | checklist 2, curator |"),
      BRANCH,
    ).messages == newSeq[string]()
    check checkSignoff(
      SIGNOFF.replace(
        answered, "| ⛔ 7. The request of the curator waits | checklist 2, they act |"),
      BRANCH,
    ).messages.anyIt("got `they` in row `7`" in it)


  test "sign-off row takes each state of its vocabulary, and cell of other state takes finding":
    # Rulings of #1425: one vocabulary of states for rows, claims and decisions.
    #   Domain: each state as row 7 of table of work outside pull request, before ⬜ row.
    #     ⛔ row opens second cell with role string, `Architect` or `outside`.
    #     ⚠️ row names decision, and ⏸️ row names none.
    #   Domain also gives row second cell of other state, and marker of no state.
    #     ⚠️ row names role, and ⛔ and ⏸️ rows name decision, so each takes finding.
    const
      answered = "| ✅ 7. The request of the curator is answered | checklist 2, #330 |"
      red = "| ⛔ 8. `koch drive` red in pga_visualiser | " &
        "contributor/ronri/pga_visualiser, fix on #332 |"
      next = "| ⬜ 8. `koch drive` red in pga_visualiser | this delegate, fix on #332 |"
      rows = [("☑️", "#330"), ("✅", "#330"), ("❎", "the curator asked for another fix"),
        ("⏭️", "skipped, as #330 closed"), ("⏭", "skipped, as #330 closed"),
        ("↩️", "reverted in `3f2a9c1`"), ("ℹ️", "#330 says so"), ("⏳", "run 512 of `check`"),
        ("⏸️", "until #332 merges"), ("⚠️", "#310D1"), ("⛔", "curator"), ("⛔", "Architect"),
        ("⛔", "outside, GitHub fixes runner"), ("❌", "run 512 of `check` failed"),
        ("⬜", "this delegate")]
    let base = SIGNOFF.replace(red, next)
    check checkSignoff(base, BRANCH).messages == newSeq[string]()
    for (state, evidence) in rows:
      checkpoint state & " " & evidence
      check checkSignoff(base.replace(answered, "| " & state & " 7. The request of the " &
        "curator | checklist 2, " & evidence & " |"), BRANCH).messages == newSeq[string]()
    for (state, evidence, found) in [
        ("⚠️", "curator", "⚠️ row names decision it waits on by its whole name"),
        ("⛔", "#310D1", "⛔ row opens second cell with role string, `Architect`"),
        ("⏸️", "#310D1", "⏸️ row names no decision, as row that waits on ruling"),
        ("⏸️", "Architect", "as merge, takes ⛔; got `⏸️` in row `7`"),  # 19 of 24 rows, #1549
        ("⏳", "Architect, once it is read", "as merge, takes ⛔; got `⏳` in row `7`"),
        ("⬜", "Architect", "as merge, takes ⛔; got `⬜` in row `7`"),
        ("🟢", "#330", "opens first cell with state, one of " & STATES_ROW)]:
      checkpoint state & " " & evidence
      check checkSignoff(base.replace(answered, "| " & state & " 7. The request of the " &
        "curator | checklist 2, " & evidence & " |"), BRANCH).messages.anyIt(found in it)


  test "sign-off rows sort by state in each pair of states but ➖ (#1425)":
    # Domain: each pair of states, earlier as row 7 and later as row 8, then swapped.
    #   Both rows stand after ☑️ row 6 and before ➖ row 9, whose place earlier test holds.
    const
      answered = "| ✅ 7. The request of the curator is answered | checklist 2, #330 |"
      red = "| ⛔ 8. `koch drive` red in pga_visualiser | " &
        "contributor/ronri/pga_visualiser, fix on #332 |"
      rows = [("☑️", "#330"), ("✅", "#330"), ("❎", "the curator asked for another fix"),
        ("⏭️", "skipped, as #330 closed"), ("↩️", "reverted in `3f2a9c1`"), ("ℹ️", "#330 says so"),
        ("⏳", "run 512 of `check`"), ("⏸️", "until #332 merges"), ("⚠️", "#310D1"),
        ("⛔", "curator"), ("❌", "run 512 of `check` failed"), ("⬜", "this delegate")]
      sorting = "sort " & STATES_ROW & " inside each table"
    var pairs = 0
    for i in 0 ..< rows.len:
      for j in i + 1 ..< rows.len:
        let
          (a, a_evidence) = rows[i]
          (b, b_evidence) = rows[j]
        checkpoint a & " " & b
        check checkSignoff(SIGNOFF
          .replace(answered, "| " & a & " 7. The request | checklist 2, " & a_evidence & " |")
          .replace(red, "| " & b & " 8. The fix | " & b_evidence & " |"), BRANCH)
          .messages == newSeq[string]()
        check checkSignoff(SIGNOFF
          .replace(answered, "| " & b & " 7. The request | checklist 2, " & b_evidence & " |")
          .replace(red, "| " & a & " 8. The fix | " & a_evidence & " |"), BRANCH)
          .messages.anyIt(sorting in it)
        inc pairs
    check pairs == rows.len * (rows.len - 1) div 2  # 66 pairs of 12 states


  test "states of sign-off row sort in order that GUIDE.md lists them (#1425)":
    # Domain: list of second cell of each state in GUIDE.md, section `The table`, selector stripped.
    #   So guide and hook name one order, and change to one fails here.
    const
      guide = staticRead("../../../../GUIDE.md")
      opening = "each state holds:\n\n"
    let at = guide.find(opening)
    check at >= 0
    if at >= 0:
      var listed: seq[string]
      for line in guide[at + opening.len .. ^1].splitLines:
        if line.startsWith("  "): continue  # Item wraps onto next line.
        if not line.startsWith("- "): break
        listed.add line[2 .. ^1].splitWhitespace[0].replace("\u{FE0F}", "")
      check listed == MARKERS


  test "table of state markers of GUIDE.md places each marker where hook reads it (#1425)":
    # Domain: each row of table under `### State markers`, its marker with selector stripped.
    #   Markers in row keep order of `MARKERS`, and markers in claim that of `MARKERS_CLAIM`.
    #   Decision passes marker only where table places it in decision, for each marker and kind.
    func isKind(text: string): bool =
      ## Decide whether each decision of `text` opens with marker of its kind.
      checkSignoff(text, BRANCH).messages.allIt("opens with marker of its kind" notin it)

    const
      guide = staticRead("../../../../GUIDE.md")
      opening = "### State markers\n"
      written = "**⚠️ #310D1."
      fact = "**ℹ️ #331D1."
    let at = guide.find(opening)
    check at >= 0
    if at >= 0:
      var placed: seq[tuple[marker, places: string]]
      for line in guide[at + opening.len .. ^1].splitLines:
        if line.isLineHeading: break  # Next heading ends section.
        let cells = line.split('|').mapIt(it.strip)
        if cells.len < 6 or cells[1] in ["Marker", "---"]: continue
        placed.add (cells[1].replace("\u{FE0F}", ""), cells[4])
      check placed.len == MARKERS.len + 1  # Each state of row, and 🚫 of claim alone.
      check placed.filterIt("row" in it.places).mapIt(it.marker) == MARKERS
      check placed.filterIt("claim" in it.places).mapIt(it.marker) == @MARKERS_CLAIM
      for (marker, places) in placed:
        checkpoint marker
        let is_passed =
          SIGNOFF.replace(written, "**" & marker & " #310D1.").isKind or
          SIGNOFF.replace(fact, "**" & marker & " #331D1.").isKind
        check is_passed == ("decision" in places)


  test "decision opens with ⚠️ where it asks for ruling, and ℹ️ for fact (#1425)":
    # Domain: each kind with its marker, with selector and without, and with other marker.
    #   Decision with no marker takes finding too, as card then shows no kind.
    const kind = "opens with marker of its kind"
    check checkSignoff(SIGNOFF, BRANCH).messages == newSeq[string]()
    for (written, found) in [
        ("**⚠ #310D1.", ""),
        ("**#310D1.", "got `none` in `#310D1`"),
        ("**ℹ️ #310D1.", "got `ℹ` in `#310D1`")]:
      checkpoint written
      let messages = checkSignoff(SIGNOFF.replace("**⚠️ #310D1.", written), BRANCH).messages
      if found.len == 0: check messages == newSeq[string]()
      else: check messages.anyIt(kind in it and found in it)
    for (written, found) in [
        ("**ℹ #331D1.", ""),
        ("**#331D1.", "got `none` in `#331D1`"),
        ("**⚠️ #331D1.", "got `⚠` in `#331D1`")]:
      checkpoint written
      let messages = checkSignoff(SIGNOFF.replace("**ℹ️ #331D1.", written), BRANCH).messages
      if found.len == 0: check messages == newSeq[string]()
      else: check messages.anyIt(kind in it and found in it)
    let workaround = SIGNOFF.replace("It blocks this delegate,", "It has a workaround: x,")
    check checkSignoff(workaround, BRANCH).messages.allIt(kind notin it)

    # Class outside four classes takes finding that lists each, in its sentence.
    const listed = "opens with its class: `It blocks this delegate`, `It blocks this delegate " &
      "and <role>` or `It has a workaround: <workaround>` after ⚠️, and `A fact on <home>` after " &
      "ℹ️; got `It is urgent`"
    check checkSignoff(SIGNOFF.replace("It blocks this delegate,", "It is urgent,"), BRANCH)
      .messages.anyIt(listed in it)


  test "sign-off holds group for each pull request, each with table of two columns (#844)":
    # Case as found: table of five columns of each sign-off before #844.
    #   Phone cuts it past its first column.
    #   It holds work of each pull request in one table.
    let five = checkSignoff(FIVE, BRANCH).messages
    check five.anyIt("lacks `---` in its order" in it)
    check five.anyIt("follows bold line of its group" in it)
    check five.anyIt(
      "opens with header `| Item | Evidence, or who acts |`; got `| # | State | Item |" in it
    )
    check five.anyIt("`**Outside a pull request.**` once" in it and "got `0`" in it)
    check five.allIt("holds two cells" notin it)  # rows under header out of shape go unread

    # Bold line of group links its pull request and gives its state.
    const pull = "**[The gap list (#331)](https://github.com/mraxilus/delegations/pull/331), draft"
    check checkSignoff(SIGNOFF.replace(pull, "**The gap list (#331), draft"), BRANCH)
      .messages.anyIt("links its pull request and gives its state" in it)
    check checkSignoff(SIGNOFF.replace("/pull/331)", "/issues/331)"), BRANCH)
      .messages.anyIt("links its pull request and gives its state" in it)
    check checkSignoff(SIGNOFF.replace("/pull/331), draft", "/pull/331), open"), BRANCH)
      .messages.anyIt("one of draft, ready, merged, closed; got `open`" in it)
    for state in ["ready", "merged", "closed"]:
      check checkSignoff(SIGNOFF.replace("/pull/331), draft", "/pull/331), " & state), BRANCH)
        .messages == newSeq[string]()

    # One group for each pull request, and work outside one in last table, once.
    let
      at_pull = SIGNOFF.find("**[The gap list")
      at_outside = SIGNOFF.find("**Outside a pull request.**")
      group = SIGNOFF[at_pull ..< at_outside]
      outside = SIGNOFF[at_outside ..< SIGNOFF.find("**Summary:**")]
    check checkSignoff(SIGNOFF.replace(outside, ""), BRANCH)
      .messages.anyIt("`**Outside a pull request.**` once" in it and "got `0`" in it)
    check checkSignoff(SIGNOFF.replace(outside, outside & outside), BRANCH)
      .messages.anyIt("`**Outside a pull request.**` once" in it and "got `2`" in it)
    check checkSignoff(SIGNOFF.replace(group & outside, outside & group), BRANCH)
      .messages.anyIt("after each group of pull request" in it)
    check checkSignoff(SIGNOFF.replace(group, group & group), BRANCH)
      .messages.anyIt("one group for each pull request; got `#331` twice" in it)
    let bare = SIGNOFF.replace(group, group[group.find("| Item |") .. ^1])
    check checkSignoff(bare, BRANCH).messages.anyIt("follows bold line of its group" in it)
    check checkSignoff(bare, BRANCH).anyIt(it.rule == "koch.sign-off-groups")

    # Row holds two cells, and its first opens with state, number and claim.
    const row = "| ✅ 2. Gap list reads each baseline | `koch check` green |"
    check checkSignoff(
      SIGNOFF.replace(row, "| ✅ 2. Gap list reads each baseline | `src/` | `koch check` green |"),
      BRANCH,
    ).messages.anyIt("holds two cells" in it and "got `3`" in it)
    check checkSignoff(
      SIGNOFF.replace(row, "| ✅ 2. Gap list reads each baseline | `src/` | `koch check` green |"),
      BRANCH,
    ).anyIt(it.rule == "koch.sign-off-rows")
    for first in ["✅ Gap list reads", "✅ 2 Gap list reads", "✅ 2. "]:
      check checkSignoff(SIGNOFF.replace("✅ 2. Gap list reads each baseline", first), BRANCH)
        .messages.anyIt("opens first cell with state, number and claim" in it)
    for first in ["🟢 2. Gap list reads", "Gap list reads"]:
      check checkSignoff(SIGNOFF.replace("✅ 2. Gap list reads each baseline", first), BRANCH)
        .messages.anyIt(
          "opens first cell with state, one of " & STATES_ROW in it and
            "got `" & first.splitWhitespace[0] & "`" in it
        )  # state that no marker gives is named, with markers that are
    check checkSignoff(SIGNOFF.replace("| this delegate |", "| |"), BRANCH)
      .messages.anyIt("holds evidence, or who acts" in it and "row `5`" in it)
    check checkSignoff(SIGNOFF.replace("| `koch check` green |", "| |"), BRANCH)
      .messages.anyIt("holds evidence, or who acts" in it and "row `2`" in it)

    # Rows number from 1 across tables, and sort by state inside each table.
    check checkSignoff(SIGNOFF.replace("| ☑️ 6. The answered", "| ☑️ 1. The answered"), BRANCH)
      .messages.anyIt("numbered from 1 in order across its tables; got `1`" in it)
    check checkSignoff(SIGNOFF.replace("| ⚠️ 4.", "| ⚠️ 6."), BRANCH)
      .messages.anyIt("numbered from 1 in order across its tables; got `6`" in it)
    check checkSignoff(SIGNOFF.replace("| ✅ 2.", "| ⬜ 2."), BRANCH)
      .messages.anyIt("sort " & STATES_ROW & " inside each table" in it)  # ⬜ before ✅
    const review = "none arose |\n| ⬜ 5. Review asked | this delegate |\n"
    check checkSignoff(PLAIN.replace("none arose |\n", review), BRANCH)
      .messages.anyIt("sort " & STATES_ROW & " inside each table" in it)  # ➖ closes its table


  test "sign-off names each checklist rule beside its item, or in ➖ row (#844)":
    # Case as found: rule that did not apply went to body of pull request.
    #   So sign-off showed only some rules, each tagged in its item cell.
    check checkSignoff(FIVE, BRANCH)
      .messages.allIt("checklist rule" notin it)  # table unread, so no tag of it counts
    const draft =
      "| ☑️ 1. Draft since it opened, another commit intended | checklist 3, #331 draft |"
    let tagged = SIGNOFF.replace(draft, "| ☑️ 1. Draft since it opened (checklist 3) | #331 |")
    check checkSignoff(tagged, BRANCH)
      .messages.anyIt("names each checklist rule" in it and "got none for `3`" in it)
    check checkSignoff(SIGNOFF.replace("checklist 3,", "checklist 9,"), BRANCH)
      .messages.anyIt("names rule 1 to 6; got `9`" in it)
    check checkSignoff(SIGNOFF.replace("checklist 3,", "checklist 9,"), BRANCH)
      .anyIt(it.rule == "koch.checklist-rules")

    # Rule may stand beside two items, and never beside one and in ➖ row too.
    check checkSignoff(SIGNOFF.replace("| `koch check` green |", "| checklist 5, green |"), BRANCH)
      .messages == newSeq[string]()
    check checkSignoff(
      SIGNOFF.replace("checklist 4: no page", "checklist 4 and 5: no page"), BRANCH)
      .messages.anyIt("never in both; got `5`" in it)

    # ➖ row names its rules by tag, once, in table of work outside pull request.
    const unneeded = "| ➖ 9. Not needed: page link | checklist 4: no page changed |"
    let untagged = SIGNOFF.replace(unneeded, "| ➖ 9. Not needed: page link | no page |")
    check checkSignoff(untagged, BRANCH)
      .messages.anyIt("➖ row names each checklist rule" in it and "got `no page` in row `9`" in it)
    check checkSignoff(SIGNOFF.replace(unneeded & "\n", ""), BRANCH)
      .messages.anyIt("got none for `4`" in it)
    let
      second = "| ➖ 10. Not needed: terms | checklist 6: no term arose |"
      twice = SIGNOFF
        .replace(unneeded, unneeded & "\n" & second)
        .replace("checklist 6, #310D1", "#310D1")
    check checkSignoff(twice, BRANCH).messages.anyIt("holds one ➖ row; got `2`" in it)
    let inside = SIGNOFF
      .replace(unneeded & "\n", "")
      .replace(
        "| this delegate |", "| this delegate |\n| ➖ 6. Not needed: page link | checklist 4 |")
      .replace("| ☑️ 6.", "| ☑️ 7.").replace("| ✅ 7.", "| ✅ 8.").replace("| ⛔ 8.", "| ⛔ 9.")
    check checkSignoff(inside, BRANCH)
      .messages.anyIt("stands in table `**Outside a pull request.**`; got it in row `6`" in it)
    # Tag joins its numbers by comma and `and`; word `checklist` before no number is prose.
    check checkSignoff(PLAIN, BRANCH).messages == newSeq[string]()  # `checklist 1, 2, 4 and 6`
    check checkSignoff(
      SIGNOFF.replace("| `koch check` green |", "| checklist over, green |"), BRANCH)
      .messages == newSeq[string]()


  test "sign-off folds done rows of pull request into one row past twelve (#844)":
    # Fold names first and last item it holds, so count of items stays readable.
    const
      first = "| ☑️ 1. Draft since it opened, another commit intended | checklist 3, #331 draft |\n"
      second = "| ✅ 2. Gap list reads each baseline | `koch check` green |\n"
      folded = "| ☑️ 1–2. Draft, and gap list reads baselines | checklist 3, `koch check` green |\n"
    check checkSignoff(SIGNOFF.replace(first & second, folded), BRANCH)
      .messages == newSeq[string]()
    check checkSignoff(SIGNOFF.replace(first & second, folded.replace("1–2", "1-2")), BRANCH)
      .messages == newSeq[string]()  # hyphen reads as dash
    check checkSignoff(SIGNOFF.replace(first & second, folded.replace("1–2", "2–1")), BRANCH)
      .messages.anyIt("numbered from 1 in order across its tables" in it)
    check checkSignoff(SIGNOFF.replace("| ⬜ 5. cga5d", "| ⬜ 5–6. cga5d"), BRANCH)
      .messages.anyIt("folds done rows alone" in it and "row `5`" in it)


  test "example sign-off of GUIDE.md holds shape that stop hook reads (#844)":
    # Delegate copies form from example.
    #   So example passes hook that holds form, on branch whose role it names.
    const
      guide = staticRead("../../../../GUIDE.md")
      opening = "```md\n" & HEADING_SIGNOFF & "\n"
    let at = guide.find(opening)
    check at >= 0
    if at >= 0:
      let example = guide[at + "```md\n".len ..< guide.find("\n```", at)]
      check checkSignoff(example, "contributor/bangu/rictadni/lujvo-search")
        .messages == newSeq[string]()


  test "push and commit message":
    check checkPush("abc\n", "abc").len == 0
    check checkPush("abc", "def").messages[0].contains("must pass on content pushed")
    check checkPush("abc", "def").anyIt(it.rule == "koch.push-check")


  test "push passes log of claims that moved after check, by rules of log, and nothing else":
    # Case: `stop` commits log of claims in commit of its own, so each check before it ran again.
    #   Domain: same tree, log alone, log that no reader reads, log beside other file, no mark, and
    #       mark that names no tree of git.
    let root = repoTemp()
    defer: removeDir(root)
    proc committed(path, text: string): string =
      ## Commit text at path, and read tree of that commit.
      root.writeInto(path, text)
      discard root.git("add -A")
      discard root.git("commit -q -m x")
      root.git("rev-parse HEAD^{tree}").strip
    let
      marked = committed("notes.md", "Notes.\n")
      logged = committed("curator/overseer/claims.txtpb", "# No row yet.\n")
      broken = committed("curator/overseer/claims.txtpb", "claims { nonsense\n")
      mixed = committed("notes.md", "More.\n")
    discard root.git("reset -q --hard HEAD~3")
    let
      ragged = committed("curator/overseer/claims.txtpb", "# No row yet. \n")
      stray = committed("curator/claims.txtpb", "# No row yet.\n")
    discard root.git("reset -q --hard HEAD~2")
    let
      row = "claims { text: \"a\" }\n"
      apart = committed("curator/overseer/claims/log-files.txtpb", row)
      deep = committed("curator/overseer/claims/log-files.txtpb", "claims { nonsense\n")
      wide = committed("curator/overseer/claims/log-files.txtpb", row.repeat(2500))
      full = committed("curator/overseer/claims.txtpb", row.repeat(2501))
      elsewhere = committed("curator/claims/log-files.txtpb", row)
    check findingsPush(root, marked, apart).len == 0  # file of one branch
    check findingsPush(root, marked, deep).mapIt(it.rule) == @["koch.log-form"]
    check findingsPush(root, marked, wide).len == 0
    check findingsPush(root, wide, full).mapIt((it.path, it.rule)) ==  # both files count
      @[("curator/overseer/claims.txtpb", "koch.log-length")]
    check findingsPush(root, full, elsewhere).mapIt(it.rule) == @["koch.push-check"]  # no project
    check findingsPush(root, marked, ragged).mapIt(it.rule) == @["trailing-whitespace"]  # form
    check findingsPush(root, marked, stray).mapIt(it.rule) == @["koch.push-check"]  # no project
    check findingsPush(root, marked & "\n", marked).len == 0
    check findingsPush(root, marked, logged).len == 0
    check findingsPush(root, marked, broken).mapIt(it.rule) == @["koch.log-form"]
    for (recorded, tree) in [(marked, mixed), ("", logged), ("0".repeat(40), logged)]:
      check findingsPush(root, recorded, tree).mapIt(it.rule) == @["koch.push-check"]
    check pathMark("/repo", ".git") == "/repo/.git/koch-check"
    check pathMark("/repo/wt", "/repo/.git/worktrees/wt") ==
      "/repo/.git/worktrees/wt/koch-check"  # worktree's own dir, where `.git` is file
    check checkMessage(BRANCH, "feat(pga_benchmark): add gaps\n\nBody.\n", [], [], []).len == 0
    check checkMessage(BRANCH, "Add gaps", [], [], []).len == 1  # not conventional
    check checkMessage(BRANCH, "Merge branch 'main' into " & BRANCH, [], [], []).len ==
      0  # git's own
    check checkMessage(
      BRANCH, "# comment\nfix(pga_benchmark): x", ["feat(pga_benchmark): y"], [], []
    ).len == 1  # fix without test before it
    # Body and staged paths reach commit check too, so hook says before commit lands.
    let wrapped = "feat(pga_benchmark): add gaps\n\nGaps read baseline of each\nalgebra.\n"
    check checkMessage(BRANCH, wrapped, [], [], []).messages.anyIt("runs on" in it)
    let staged =
      ["contributor/ronri/pga_benchmark/PROVENANCE.md", "contributor/ronri/pga_benchmark/a.nim"]
    check checkMessage(BRANCH, "docs(pga_benchmark): record gaps", [], staged, []).len == 1
    # Comment lines and everything below scissors are git's, never body.
    let verbose =
      "feat(pga_benchmark): add gaps\n# Please enter.\n# ------------------------ >8\ndiff x\n"
    check checkMessage(BRANCH, verbose, [], [], []).len == 0


  test "hook refuses scope of project that index lacks, on root branch alone":
    # Case as found: old name of moved project passed on any root branch (#1565).
    let moved = ["overseer"]
    check checkMessage("curator/x", "feat(audit): add late\n", [], [], moved)
      .mapIt(it.rule) == @["koch.commit-scope"]
    check checkMessage("curator/x", "feat(overseer): add late\n", [], [], moved).len == 0
    check checkMessage(BRANCH, "feat(audit): add gaps\n", [], [], moved).len == 1  # said once
    check checkMessage(COORDINATOR, "feat(audit): add late\n", [], [], moved)
      .mapIt(it.rule) == @["koch.coordinator-act"]  # subject goes unread


  test "subject is first paragraph, as git reads it, and earlier subjects stay with check-commits":
    # Git joins lines before first blank line into subject, so line under subject is subject too.
    let joined = "feat(pga_benchmark): add gaps\nGaps read baseline of each algebra.\n"
    check checkMessage(BRANCH, joined, [], [], []).messages.anyIt("add gaps Gaps read" in it)
    check checkMessage(BRANCH, joined, [], [], []).anyIt(it.rule == "koch.commit-subject")
    # `--amend` runs hook while old head is still among earlier subjects.
    check checkMessage(BRANCH, "feat(pga_benchmark): add gaps\n", ["Old bad subject."], [], [])
      .len == 0
    # Same bad subject written again is still new finding: one earlier copy cancels one.
    check checkMessage(BRANCH, "Old bad subject.\n", ["Old bad subject."], [], []).len > 0


  test "git command reads checkout it acts in, so worktree holds its own branch":
    check directoriesJudged("git commit -m x", "/work/tree") == @["/work/tree"]
    check directoriesJudged("git -C /other commit", "/work/tree") == @["/other"]
    check directoriesJudged("git -C sub commit", "/work/tree") == @["/work/tree/sub"]
    check directoriesJudged("cd /other && git push", "/work/tree") == @["/other"]
    check directoriesJudged("cd \"sub\" && git -C deeper push", "/work") == @["/work/sub/deeper"]
    check directoriesJudged("ls && git status", "/work").len == 0  # read alone


  test "each commit of one line is judged by branch of its own checkout":
    # Case: line that committed on work branch, then on `main` in second checkout, passed, since
    #     branch of first commit judged both (row of #1983).
    #   Domain: both orders of two checkouts, read of other one, amend of pushed head, and line
    #       that commits nothing.
    let
      root = createTempDir("delegations_", "_judged")
      tree = root & "_tree"
    defer:
      removeDir(root)
      removeDir(tree)
    for command in [
      "init -q -b main", "-c user.name=t -c user.email=t@t commit -q --allow-empty -m x",
      "worktree add -q -b curator/x " & tree.quoteShell,
      "update-ref refs/remotes/origin/main refs/heads/main",
    ]:
      discard root.git(command)
    let
      on_main = "git -C " & root.quoteShell & " commit -m x"
      on_branch = "git -C " & tree.quoteShell & " commit -m x"
    check checkBashCheckouts(root, root, on_branch).len == 0
    for line in [
      on_main, on_branch & " && " & on_main, on_main & " && " & on_branch,
      "cd " & tree.quoteShell & " && git commit -m x; cd " & root.quoteShell & "; git commit -m y",
    ]:
      checkpoint line
      check checkBashCheckouts(root, tree, line).mapIt(it.rule) == @["koch.commit-to-main"]
    # Refusal names checkout that it judged, since line can hold several.
    check checkBashCheckouts(root, tree, on_branch & " && " & on_main)[0].help.endsWith(
      "checkout is `" & root.expandFilename & "`")
    check checkBashCheckouts(root, root, "git log; " & on_branch).len == 0  # read of `main`
    check checkBashCheckouts(root, tree, "git commit --amend").mapIt(it.rule) ==
      @["koch.history-rewrite"]  # HEAD stands on remote
    check checkBashCheckouts(root, root, "ls && git status").len == 0


  test "gh api write reads as tool whose rules it shares":
    # Each endpoint of map, with method; owner and repo as placeholder or variable pass too.
    const writes = [
      ("repos/o/r/issues/7/comments", "POST", "add_issue_comment"),
      ("repos/o/r/issues -f title=T", "POST", "issue_write"),
      ("-X PATCH repos/o/r/issues/7", "PATCH", "issue_write"),
      ("--method patch /repos/{owner}/{repo}/issues/comments/9", "PATCH", "update_issue_comment"),
      ("repos/$REPO/pulls -f head=h -f base=main", "POST", "create_pull_request"),
      ("-XPATCH repos/o/r/pulls/7", "PATCH", "update_pull_request"),
      ("repos/o/r/pulls/7/reviews -f event=COMMENT", "POST", "pull_request_review_write"),
      ("repos/o/r/pulls/7/comments", "POST", "add_comment_to_pending_review"),
      ("repos/o/r/pulls/7/comments/9/replies", "POST", "add_reply_to_pull_request_comment"),
      ("--method=PATCH repos/o/r/pulls/comments/9", "PATCH", "add_reply_to_pull_request_comment"),
    ]
    for (arguments, action, tool) in writes:
      let read = requests("gh api " & arguments & " -F body=@x.md", "/w")
      check read.len == 1 and read[0].action == action and read[0].tool == "mcp__github__" & tool
      check read[0].isPost and read[0].path == "/w/x.md" and read[0].is_create == (action == "POST")
    const issue = "gh api repos/o/r/issues -f title='A claim' -f 'labels[]=curator' -f body=x " &
      "-f labels[]=architect"
    check requests(issue, "")[0].title == "A claim"
    check requests(issue, "")[0].labels == @["curator", "architect"]


  test "gh api body reads whole, from text, file or input":
    const post = "gh api repos/o/r/issues/7/comments "
    let quoted = requests(post & "-f body='One claim.\n\nTwo.' | cat", "")
    check quoted.len == 1 and quoted[0].body == "One claim.\n\nTwo."  # quotes span newline
    check requests(post & "-f \"body=Say \\\"so\\\" now.\"", "")[0].body == "Say \"so\" now."
    let code = requests(post & "-f body='Run `koch check`; $5.'", "")[0]
    check code.body == "Run `koch check`; $5." and code.expansion.len == 0  # single quotes
    check requests(post & "-f body=\"$(cat x.md)\"", "")[0]
      .expansion == "body=$(cat x.md)"  # shell expands it after hook reads
    check requests(post & "-f body=@x.md", "/w")[0].body == "@x.md"  # `-f` reads no file
    let input = requests("gh api -X PATCH repos/o/r/issues/7 --input body.json", "/w")[0]
    check input.path == "/w/body.json" and input.is_input and input.isPost
    check requests("gh api repos/o/r/issues --input=/t/i.json", "/w")[0].path == "/t/i.json"
    let heredoc = "cat > x.md <<'EOF'\nIt doesn't.\n" & post & "-f body=x\nEOF\n" & post &
      "-F body=@x.md"
    check requests(heredoc, "/w").mapIt(it.path) == @["/w/x.md"]  # heredoc text is no command


  test "gh api write with no body, read, or other endpoint is no post":
    let labels = requests("gh api repos/o/r/issues/7/labels -f 'labels[]=curator'", "")[0]
    check labels.action == "POST" and labels.tool == "" and not labels.isPost
    let draft = requests("gh api -X PATCH repos/o/r/pulls/7 -F draft=true", "")[0]
    check draft.tool == "mcp__github__update_pull_request" and not draft.isPost  # no body
    let read = requests("gh api repos/o/r/issues/7/comments --jq '.[].body'", "")[0]
    check read.action == "GET" and read.tool == "" and not read.isPost
    let ready = requests("gh api -X POST ccr/ready_for_review -f repo=o/r -F pull_number=7", "")[0]
    check ready.tool == "" and not ready.isPost


  test "gh api file resolves against directory command acts in":
    const post = "gh api repos/o/r/issues/7/comments -F body=@y.md"
    check requests("cd x && " & post, "/w")[0].path == "/w/x/y.md"
    check requests("cd /a; cd b\n" & post, "/w")[0].path == "/a/b/y.md"
    check requests(post & " && cd z", "/w")[0].path == "/w/y.md"  # later `cd` moves nothing
    check requests("cd \"$W\" && " & post, "/w")[0].path == "/w/$W/y.md"


  test "gh api body hook cannot read is refused, with what serves instead":
    # Hook runs before command: shell variable, stdin and file command writes are unread.
    const post = "gh api repos/o/r/issues/7/comments "
    check checkPosts(BRANCH, post & "-F body=@$DIR/x.md", "/w").messages == @[
      "hook reads `gh api` post before command runs, so body from shell variable or stdin is " &
        "unread; got `/w/$DIR/x.md`; help: name file by literal path",
    ]
    check checkPosts(BRANCH, post & "-F body=@$DIR/x.md", "/w").anyIt(it.rule == "koch.post-body")
    check checkPosts(BRANCH, post & "-F body=@`pwd`/x.md", "/w")
      .messages.anyIt("literal path" in it)  # backtick
    check checkPosts(BRANCH, post & "-F body=@- <<'EOF'\nText.\nEOF", "/w")
      .messages.anyIt("got `-`; help: name file by literal path" in it)  # stdin
    check checkPosts(BRANCH, "cd \"$W\" && " & post & "-F body=@x.md", "/w")
      .messages.anyIt("literal path" in it)  # directory unknown
    check checkPosts(BRANCH, post & "--input -", "/w").messages.anyIt("literal path" in it)
    check checkPosts(BRANCH, post & "-f body=\"$(cat x.md)\"", "/w")
      .messages.anyIt("before shell expands it" in it)
    let directory = createTempDir("delegations_", "_posts")
    defer: removeDir(directory)
    let missing = directory / "absent.md"
    check checkPosts(BRANCH, post & "-F body=@" & missing, "/w").messages == @[
      "hook reads `gh api` post before command runs, so it cannot read file command itself " &
        "writes; got missing `" & missing & "`; help: write file in earlier call",
    ]
    check checkPosts(BRANCH, "gh api repos/o/r/issues/7/labels -f 'labels[]=$L'", "/w").len == 0


  test "gh api body is held as tool's body, read from file it names":
    # Real files, read as `bash` hook reads them before command runs (Article IX.5).
    const foot = "\n\n---\n_Generated by [Claude Code](https://claude.ai/code)_\n"
    let directory = createTempDir("delegations_", "_posts")
    defer: removeDir(directory)
    directory.writeInto("long.md", ROLE & "\n\n" & "word ".repeat(26) & "end.\n" & foot)
    directory.writeInto("short.md", ROLE & "\n\nOne short claim.\n" & foot)
    const post = "gh api repos/o/r/issues/7/comments -F body=@"
    check checkPosts(BRANCH, post & "long.md", directory).messages.anyIt("25 words" in it)
    check checkPosts(BRANCH, post & "short.md", directory).len == 0
    check checkPosts(BRANCH, "cd " & directory & " && " & post & "long.md", "/").len > 0
    check checkPosts(BRANCH, "gh api repos/o/r/issues/7/comments -f body='Hello.'", directory)
      .messages.anyIt("must open with" in it)  # inline body
    directory.writeInto("issue.json", """{"title": "fix(x): do", "labels": ["bug"], "body": "x"}""")
    let issue = checkPosts(BRANCH, "gh api repos/o/r/issues --input issue.json", directory).messages
    check issue.anyIt("claim" in it) and issue.anyIt("role label" in it)
    directory.writeInto("labels.json", "{\"labels\": [\"curator\"]}")
    check checkPosts(BRANCH, "gh api -X PATCH repos/o/r/issues/7 --input labels.json", directory)
      .len == 0  # no body, so no post
    directory.writeInto("broken.json", "{")
    check checkPosts(BRANCH, "gh api -X PATCH repos/o/r/issues/7 --input broken.json", directory)
      .messages.anyIt("JSON object" in it)


  test "start context and turn writes":
    let text = contextStart(BRANCH, "", "## List\n\n1. one\n\n## Next\n", "## List", "", @[])
    check "Role: contributor/ronri/pga_benchmark" in text and "CONTRIBUTOR.md" in text
    check "1. one" in text and "## Sign-off" in text and "**Working:**" in text
    check "outside grammar" in contextStart("claude/x", "", "", "## List", "", @[])
    # Drift prints each finding of `check-drift`: sections changed and command that shows them.
    #   So start asks for new stamp only where finding does (#843).
    let
      drift = finding(
        "GUIDE.md",
        0,
        Check.Drift,
        "Base changed sections; read `git diff a..origin/main -- GUIDE.md`; got `## Output " &
          "contract`.",
      )
      stamp = finding(
        "", 0, Check.Drift, "Branch predates code of stamp on base; got `provenance.nim`."
      )
      drifted = contextStart("curator/x", "", "", "## List", "", @[drift, stamp])
    check "\n  GUIDE.md: koch.drift: actual=\"## Output contract\" message=\"base changed " &
      "sections" in drifted  # line form, as each hook prints finding
    check "\n  koch.drift: actual=\"provenance.nim\" message=\"branch predates code of stamp on " &
      "base\"\n" in drifted  # each
    check "re-stamp" notin drifted
    # Drift names charter and code of stamp alone.
    #   It does so since checker reaches branch through merge `koch check` judges (#893).
    check "Base changed charter or code of stamp since this branch forked" in drifted
    check "checker" notin drifted

    # Name to coordinator move that its hooks pass, as `/sync` holds no step of it.
    #   Case as found: critic of row 27 of #1525 saw drift line name merge that `bash` refuses.
    let moved = contextStart("coordinator", "", "", "## List", "", @[drift])
    check "`git merge --ff-only origin/main`" in moved
    check LINE_SYNC notin moved
    check isTurnWriting([Call(name: "Bash", command: "git push -u origin x")])
    check isTurnWriting([Call(name: "mcp__github__issue_write", has_body: true)])
    check not isTurnWriting([Call(name: "mcp__github__update_pull_request")])  # draft toggle
    check not isTurnWriting([Call(name: "Bash", command: "git status"), Call(name: "Read")])
    const issue = "gh api repos/o/r/issues/7/"
    check isTurnWriting([Call(name: "Bash", command: issue & "comments -F body=@x.md")])  # post
    check not isTurnWriting([Call(name: "Bash", command: issue & "labels -f 'labels[]=curator'")])


  test "start prints each commit of lock that lags main, after drift, as koch check does":
    # D2 of #927: `koch check` and start name each commit of lock that names folder of this
    #     repository.
    #   They name it only where it lags `main`, with its count.
    #   Lines come from `noticesLag` once, so both print same lines, and none where nothing lags.
    let
      knoller = Locked(
        lock: "curator/assayer/atlas.lock",
        name: "knoller",
        folder: "curator/knoller",
        commit: "11403468a97c0d3ae922182d894606e2688504e9",
      )
      notices = noticesLag([Lag(locked: knoller, count: some(5), is_held: true)], "origin/main")
      drift = finding("GUIDE.md", 0, "Base changed sections; got `## Output contract`.")
      text = contextStart("curator/x", "", "", "## List", "", @[drift], notices)
    check notices.len == 2  # heading and one item
    check "\n" & notices.join("\n") & "\n" in text  # each line, unchanged
    check text.find(notices[1]) > text.find("GUIDE.md: Base changed")  # after drift
    check notices[0] notin contextStart("curator/x", "", "", "## List", "", @[drift])  # none lags


  test "start prints past figures of each kind under their line, after lags, and none where none":
    # GUIDE.md, Prediction, critic and reflection: start prints past figures of each kind.
    #   It prints them only where log of claims exists, as base rate (#964).
    #   Lines come from `linesBase`, each indented.
    let
      rates = @["Base rate of `reviewer`: 1 of 1 claims held, mean baseline score 58.5"]
      lag = "Commit of lock lags main."
      text = contextStart("curator/x", "", "", "## List", "", @[], [lag], rates)
      heading = "\nPast figures of each kind, from logs of claims (GUIDE.md, Prediction, critic " &
          "and reflection):\n"
    check heading & "  " & rates[0] & "\n" in text
    check text.find(heading) > text.find(lag)
    check "Past figures" notin contextStart("curator/x", "", "", "## List", "", @[], [lag])


  test "start prints headings of record branch works on, with line each opens on (#843)":
    # Case as found: `GUIDE.md`, `How to build on a project`, asked delegate to read whole record.
    #   Record of pga_visualiser holds about 93,000 tokens over 47 sections; task reads few.
    check pathRecord(BRANCH) == "contributor/ronri/pga_benchmark/PROVENANCE.md"
    check pathRecord("curator/teacher/rings") == "curator/teacher/PROVENANCE.md"
    check pathRecord("curator/rules") == "curator/overseer/PROVENANCE.md"  # checker is root work
    check pathRecord("claude/x").len == 0  # outside grammar
    let
      record = "# Provenance\n\n| Field | Value |\n\n## Build\n\nText.\n\n```md\n## Quoted\n" &
        "```\n\n## Open questions\n\n- One.\n"
      text = contextStart(BRANCH, "", "## List\n\n1. one\n", "## List", record, @[])
    check "Record `contributor/ronri/pga_benchmark/PROVENANCE.md`" in text
    check "\n5: ## Build\n13: ## Open questions\n" in text  # each heading, line it opens on
    check "## Quoted" notin text  # heading quoted in fence opens no section
    check text.endsWith(LINE_CHECKLIST)  # checklist stays last
    check "Record" notin contextStart(BRANCH, "", "## List\n", "## List", "", @[])  # none written


  test "start prints reading order from file of role, and holds no copy of its own (#891)":
    # Case as found: to curator, start printed `CONSTITUTION.md`, `STYLE.md` and `GLOSSARY.md`.
    #   Then it printed `CURATOR.md`, then `GUIDE.md`.
    #   Yet `CURATOR.md`, Read first, puts `CONTRIBUTOR.md` second and itself fourth.
    #   Domain: each arm of grammar, file of role lacking heading, and branch outside grammar.
    #     Coordinator's reads so until its trial.
    const
      heading = "## Read first, in this order"  # `HEADING_READ` of `prompts.nim`
      curator = "# Curator\n\n" & heading & "\n\n1. Charter.\n2. `CONTRIBUTOR.md`.\n" &
        "4. This file to the end.\n\n## Duties\n\nDo.\n"
      contributor = "# Contributor\n\n" & heading & "\n\n1. Charter.\n\n## List\n\n1. one\n"
    check pathPrompt("curator/rules") == "CURATOR.md"  # curator root
    check pathPrompt("curator/teacher/rings") == "CURATOR.md"  # one curator project
    check pathPrompt(BRANCH) == "CONTRIBUTOR.md"
    check pathPrompt("claude/x").len == 0  # outside grammar
    let text = contextStart("curator/rules", curator, contributor, "## List", "", @[])
    check text.startsWith("Role: curator, on branch `curator/rules`.\n\nRead first, from " &
      "`CURATOR.md`:\n1. Charter.\n2. `CONTRIBUTOR.md`.\n4. This file to the end.\n\n")
    check "Do." notin text  # next section stays out
    check "then GUIDE.md" notin text  # no copy of list of its own
    check "\nRead first, from `CONTRIBUTOR.md`:\n1. Charter.\n\n" in
      contextStart(BRANCH, contributor, contributor, "## List", "", @[])
    let lacking = "# Curator\n\nDuties.\n"  # prompt check reports it
    check "Duties." notin contextStart("curator/rules", lacking, contributor, "## List", "", @[])
    check "Read first" notin contextStart("claude/x", "", contributor, "## List", "", @[])


  test "start reads file of role that branch names, from root of checkout":
    # Koch passes this text to `contextStart`, and no suite runs event `start` of koch.
    #   So read is held here, over scratch root.
    #   Domain: curator branch, contributor branch, branch outside grammar, and root lacking file
    #       of role.
    let root = createTempDir("delegations_", "_prompts")
    defer: removeDir(root)
    writeFile(root / "CURATOR.md", "# Curator\n")
    writeFile(root / "CONTRIBUTOR.md", "# Contributor\n")
    check readPrompt(root, "curator/rules") == "# Curator\n"
    check readPrompt(root, BRANCH) == "# Contributor\n"
    check readPrompt(root, "claude/x").len == 0  # outside grammar, though root holds both
    removeFile(root / "CONTRIBUTOR.md")
    check readPrompt(root, BRANCH).len == 0  # root lacking file of role


  test "start prints role, read order and record of project on its rest branch (#1248)":
    # Case as found: delegate rested on `contributor/ronri/pga_visualiser` once its work was
    #     clean.
    #   Each resume printed grammar warning alone.
    const
      rest = "contributor/ronri/pga_benchmark"
      heading = "## Read first, in this order"  # `HEADING_READ` of `prompts.nim`
      contributor = "# Contributor\n\n" & heading & "\n\n1. Charter.\n\n## List\n\n1. one\n"
    let text = contextStart(rest, contributor, contributor, "## List", "## Build\n", @[])
    check text.startsWith("Role: contributor/ronri/pga_benchmark, on rest branch `" & rest & "`")
    check "git branch -m" in text  # step to leave it
    check "\n\nRead first, from `CONTRIBUTOR.md`:\n1. Charter.\n\n" in text
    check "Record `contributor/ronri/pga_benchmark/PROVENANCE.md`" in text
    check "outside grammar" notin text
    check pathPrompt(rest) == "CONTRIBUTOR.md"
    check pathRecord(rest) == "contributor/ronri/pga_benchmark/PROVENANCE.md"
    let root = createTempDir("delegations_", "_rest")
    defer: removeDir(root)
    writeFile(root / "CONTRIBUTOR.md", contributor)
    check readPrompt(root, rest) == contributor


  test "curator rests on role string: root on `curator`, project on `curator/<project>` (#1248)":
    # Ruling on #1248: delegate of curator project rests on `curator/<project>`, and root curator
    #   alone on `curator`. Domain: both rest branches, through start, refusal of commit and push,
    #   `commit-msg`, and role line of sign-off.
    const
      heading = "## Read first, in this order"  # `HEADING_READ` of `prompts.nim`
      curator = "# Curator\n\n" & heading & "\n\n1. Charter.\n\n## List\n\n1. one\n"
    for (rest, record, tail, leave) in [
      (  # root curator detaches, as it works in worktrees; `-d` drops no unmerged commit
        "curator",
        "curator/overseer/PROVENANCE.md",
        "curator",
        "git switch --detach origin/main && git branch -d curator",
      ),
      (
        "curator/knoller",
        "curator/knoller/PROVENANCE.md",
        "knoller",
        "git branch -m curator/knoller curator/knoller/<name>",
      ),
    ]:  # 2 rest branches of curator, exhaustive
      let
        text = contextStart(rest, curator, curator, "## List", "## Build\n", @[])
        refused = checkBash(rest, "git commit -m x", false)
        pushed = checkBash(rest, "git push -u origin " & rest, false)
        committed = checkMessage(rest, "docs(knoller): probe\n", [], [], [])
        line = "**Role:** " & rest & ", branch `" & tail & "`"
      check text.startsWith("Role: " & rest & ", on rest branch `" & rest & "`")  # role string
      check leave in text  # step to leave it
      check "\n\nRead first, from `CURATOR.md`:\n1. Charter.\n\n" in text
      check "Record `" & record & "`" in text
      check "outside grammar" notin text
      check pathPrompt(rest) == "CURATOR.md"
      check pathRecord(rest) == record

      # Refuse commit and push there under each harness, with same step.
      check refused.len == 1 and refused.messages[0].contains("rest branch")
      check refused[0].help.contains(leave)
      check pushed.len == 1 and pushed[0].help.contains(leave)
      check committed.len == 1 and committed[0].rule == "koch.commit-to-main"
      check committed[0].help.contains(leave)

      # Sign off with role string and last part of rest branch, as on work branch.
      let
        signed = SIGNOFF.replace(ROLE & ", branch `gap-list`", line)
        wrong = SIGNOFF.replace(
          ROLE & ", branch `gap-list`", "**Role:** curator/teacher, branch `x`"
        )
      check not checkSignoff(signed, rest).messages.anyIt(
        "role must be" in it or "last part of branch" in it
      )
      check checkSignoff(wrong, rest).messages.anyIt("role must be" in it)


  test "start prints role and read order of curator where checkout is detached at main (#1246)":
    # Case as found: root curator keeps primary checkout detached at `main` (CURATOR.md, Branch and
    #     commits).
    #   Start printed grammar warning alone, so compaction lost reading order.
    #   Domain: detached at tip of `main` and at older commit of it, detached off it, and on branch.
    #     Domain also holds checkout with no `origin/main`.
    let root = repoTemp()
    defer: removeDir(root)
    discard root.git("commit -q --allow-empty -m 'chore(curator): move on'")
    discard root.git("update-ref refs/remotes/origin/main main")
    discard root.git("checkout -q --detach main")
    check root.isDetachedMain  # tip of `main`
    discard root.git("checkout -q --detach main~1")
    check root.isDetachedMain  # older commit, as fetch of start moves `main` on
    discard root.git("checkout -q -b curator/x main")
    check not root.isDetachedMain  # on branch
    discard root.git("commit -q --allow-empty -m 'chore(curator): fork'")
    discard root.git("checkout -q --detach curator/x")
    check not root.isDetachedMain  # commit off `main`
    discard root.git("checkout -q --detach main")
    discard root.git("update-ref -d refs/remotes/origin/main")
    check not root.isDetachedMain  # git reads no `origin/main`

    # Print role, read order and record of curator root, as branch `curator/<name>` gets them.
    const
      heading = "## Read first, in this order"  # `HEADING_READ` of `prompts.nim`
      curator = "# Curator\n\n" & heading & "\n\n1. Charter.\n\n## Duties\n\nDo.\n"
    let text = contextStart(
      "HEAD", curator, "## List\n", "## List", "## Build\n", @[], is_detached_main = true
    )
    check text.startsWith("Role: curator, on checkout detached at commit of `main`")
    check "opening prompt names other role follows that prompt" in text  # fresh clone
    check "Coordinator" notin text and "koch role" notin text  # coordinator rests on own branch
    check "\n\nRead first, from `CURATOR.md`:\n1. Charter.\n\n" in text
    check "Record `curator/overseer/PROVENANCE.md`" in text and "\n1: ## Build\n" in text
    check "outside grammar" notin text
    let elsewhere = contextStart("HEAD", curator, "## List\n", "## List", "## Build\n", @[])
    check "outside grammar" in elsewhere  # detached at commit off `main` keeps warning alone
    check "Read first" notin elsewhere and "Record" notin elsewhere
    check pathPrompt("HEAD", is_detached_main = true) == "CURATOR.md"
    check pathRecord("HEAD", is_detached_main = true) == "curator/overseer/PROVENANCE.md"
    check pathPrompt("HEAD").len == 0 and pathRecord("HEAD").len == 0
    writeFile(root / "CURATOR.md", curator)
    check readPrompt(root, "HEAD", is_detached_main = true) == curator
    check readPrompt(root, "HEAD").len == 0


  test "start prints role, read order and queue of coordinator that its branch names (#1525)":
    # Section `Hooks` of final text of #1525: `start` prints role, read order of `COORDINATOR.md`,
    #     and command that reads queue.
    #   Branch `coordinator` names it (row 27 of corrections of #1525).
    #   Domain: branch `coordinator`, detached checkout, and branch of grammar.
    let root = repoTemp()
    defer: removeDir(root)
    const
      heading = "## Read first, in this order"  # `HEADING_READ` of `prompts.nim`
      coordinator = "# Coordinator\n\n" & heading & "\n\n1. Constitution.\n\n## Brief\n\nGo.\n"
    writeFile(root / "COORDINATOR.md", coordinator)
    check readPrompt(root, COORDINATOR) == coordinator
    check pathPrompt(COORDINATOR) == "COORDINATOR.md" and pathRecord(COORDINATOR).len == 0
    let text = contextStart(COORDINATOR, coordinator, "## List\n\n1. one\n", "## List",
      "## Build\n", @[])
    check text.startsWith("Role: coordinator, on branch `coordinator`")
    check "\n\nRead first, from `COORDINATOR.md`:\n1. Constitution.\n\n" in text
    check "Read queue of label `architect` first: `" in text
    check "Record" notin text and "## List" notin text  # no record, and no checklist rule
    check "outside grammar" notin text

    # Read detached checkout and branch of grammar as role of each, with no step of coordinator.
    for (branch, is_detached_main) in [("HEAD", true), (BRANCH, false)]:
      let other = contextStart(branch, coordinator, "## List\n", "## List", "", @[],
        is_detached_main = is_detached_main)
      check "Role: coordinator" notin other and "koch role" notin other


  test "start prints queue read that cloud session runs, and read that failed counts for none":
    # Case as found: critic of #1525 saw `start` print `gh issue list --label architect --state
    #     open`, which cloud session refuses, as GraphQL gives 403 there.
    #   That command lists no pull request either, though queue holds them (COORDINATOR.md).
    #   And `stop` counted read that came back failed as read of queue.
    #   Domain: command `start` prints, read by tool and by shell, failed, failed then read again,
    #       read of transcript, coordinator and delegate.
    const
      opening = "Read queue of label `architect` first: `"
      list = "mcp__github__list_issues"
    let
      text = contextStart(COORDINATOR, "", "## List\n", "## List", "", @[])
      at = text.find(opening) + opening.len
      command = text[at ..< text.find('`', at)]
    check command.startsWith("gh api ") and "/issues?" in command  # REST lists pull requests too
    check checkSignoffRead(SIGNOFF_COORDINATOR, [Call(name: "Bash", command: command)], COORDINATOR)
      .len == 0  # command `start` prints reads queue

    # Read that came back failed showed no queue, by tool or by shell, for each role.
    for failed in [
      Call(name: "Bash", command: command, is_failed: true),
      Call(name: list, labels: @["architect"], is_failed: true),
    ]:
      var read = failed
      read.is_failed = false
      check checkSignoffRead(SIGNOFF_COORDINATOR, [failed], COORDINATOR)
        .mapIt(it.rule) == @["koch.issue-read"]
      check checkSignoffRead(SIGNOFF_COORDINATOR, [failed, read], COORDINATOR).len == 0  # again
    const label = "contributor/ronri/pga_benchmark"
    check checkSignoffRead(PLAIN, [Call(name: list, labels: @[label], is_failed: true)]).len == 1
    check checkSignoffRead(PLAIN, [Call(name: "Bash", command: "gh issue list -l " & label,
      is_failed: true)]).len == 1

    # Read failure from result of transcript, as `stop` gets it.
    let
      asked = lineUser("Status?", "human")
      call = $(%*{"type": "assistant", "message": {"content": [{
        "type": "tool_use", "id": "toolu_q", "name": "Bash", "input": {"command": command},
      }]}}) & "\n"
      refused = $(%*{"type": "user", "message": {"content": [{
        "type": "tool_result", "tool_use_id": "toolu_q", "is_error": true,
        "content": "HTTP 403: GitHub GraphQL is not available.",
      }]}}) & "\n"
      turn = (asked & call & refused & lineSaid(SIGNOFF_COORDINATOR)).parseTurn
    check turn.calls.len == 1 and turn.calls[0].is_failed
    check checkSignoffRead(turn.text, turn.calls, COORDINATOR).len == 1


  test "prompt gives coordinator time of message, `/groups` and `/triage all` (#1525)":
    # Section `Hooks` of final text, ruling on `/groups`, and row 17 of corrections of #1525.
    #   Domain: coordinator and delegate, ask for group, for status, to triage, and notice.
    let timed = contextPrompt("Next group, please.", is_coordinator = true, at = "18:11")
    check timed.splitLines[0] == "This message arrived at 18:11 UTC. Where the Architect wrote " &
      "it, each mark 🆕 of your next sign-off counts from it (COORDINATOR.md, Your sign-off)."
    check LINE_GROUPS in timed
    for asking in ["Give me all groups", "group 2", "next group"]:
      check LINE_GROUPS in contextPrompt(asking, is_coordinator = true)
      check LINE_GROUPS notin contextPrompt(asking)  # skill of coordinator alone
    for asking in ["status", "triage", "Triage all, please", "what is the merge order"]:
      let lines = contextPrompt(asking, is_coordinator = true)
      check LINE_TRIAGE_ALL in lines and LINE_TRIAGE notin lines
    check LINE_TRIAGE in contextPrompt("status") and LINE_TRIAGE_ALL notin contextPrompt("status")
    check contextPrompt("triage").len == 0  # delegate keeps phrases it had


  test "prompt tells coordinator at wake to start no group, and no other role (row 62 of #1525)":
    # Domain: what opens turn, as notice of harness, message of Architect, skill it typed and
    #   summary of compaction, for coordinator and for delegate.
    const notice = "<task-notification>\n<status>completed</status>\n</task-notification>"
    check contextPrompt(notice, is_coordinator = true, at = "18:11") == LINE_WOKEN
    check contextPrompt("\n" & notice, is_coordinator = true) == LINE_WOKEN
    check contextPrompt(notice).len == 0  # delegate gives no group
    for message in ["Next group", "/groups", "Merged, next group", "What is <task-notification>?"]:
      check LINE_WOKEN notin contextPrompt(message, is_coordinator = true, at = "18:11")

    # Tell merge that names no group from request for one; `/merged` is skill of delegate.
    for message in ["Merged C7 C8", "merged C7, C70a"]:
      check LINE_UNASKED in contextPrompt(message, is_coordinator = true)
      check "/merged" notin contextPrompt(message, is_coordinator = true)
      check LINE_UNASKED notin contextPrompt(message) and "/merged" in contextPrompt(message)
    for message in ["Merged both, next group", "Next group", "D1 a"]:
      check LINE_UNASKED notin contextPrompt(message, is_coordinator = true)
    for message in ["<command-name>/groups</command-name>", "<artifact-content/>\nSummary.",
        "<task-notifications>"]:
      check contextPrompt(message, is_coordinator = true).len == 0  # other tag is no wake


  test "transcript parse finds calls since last message of person":
    const transcript =
      "{\"type\":\"user\",\"message\":{\"content\":[{\"type\":\"text\",\"text\":\"do it\"}]}}\n" &
      "{\"type\":\"assistant\",\"message\":{\"content\":[{\"type\":\"tool_use\"," &
      "\"name\":\"Bash\",\"input\":{\"command\":\"git push\"}}]}}\n" &
      "{\"type\":\"user\",\"message\":{\"content\":[{\"type\":\"tool_result\"," &
      "\"content\":\"ok\"}]}}\n" &
      "{\"type\":\"assistant\",\"message\":{\"content\":[{\"type\":\"text\"," &
      "\"text\":\"Done.\\n\\n## Sign-off\"}]}}\n"
    let turn = transcript.parseTurn
    check turn.calls.len == 1 and turn.calls[0].command == "git push"
    check turn.text.startsWith("Done.")
    check turn.calls.isTurnWriting


  test "transcript parse keeps labels and state that list of issues filters on (#742)":
    const transcript =
      "{\"type\":\"user\",\"message\":{\"content\":\"read queue\"}}\n" &
      "{\"type\":\"assistant\",\"message\":{\"content\":[{\"type\":\"tool_use\"," &
      "\"name\":\"mcp__github__list_issues\",\"input\":{\"labels\":[\"curator\"]," &
      "\"state\":\"OPEN\"}}]}}\n"
    let turn = transcript.parseTurn
    check turn.calls.len == 1 and turn.calls[0].labels == @["curator"]
    check turn.calls[0].state == "open"


  test "sign-off keeps each item of sign-off before it, since message of Architect (#844)":
    # Case as found on #844: second sign-off after one message of Architect drops item of first.
    #   Architect never read first sign-off, since Architect reads latest sign-off alone.
    let
      dropped = SIGNOFF
        .replace("| ⬜ 5. cga5d baseline | this delegate |\n", "")
        .replace("| ☑️ 6.", "| ☑️ 5.").replace("| ✅ 7.", "| ✅ 6.")
        .replace("| ⛔ 8.", "| ⛔ 7.").replace("| ➖ 9.", "| ➖ 8.")
      asked = lineUser("Add the gap list.", "human") & lineAssistant(SIGNOFF)
      turn = (asked & linesCall("git push") & lineAssistant(dropped)).parseTurn
    check checkSignoff(dropped, BRANCH).messages == newSeq[string]()  # shape holds alone
    check turn.text == dropped and turn.signoffs_earlier == @[SIGNOFF]
    let found = checkSignoffWindow(turn.text, BRANCH, turn.signoffs_earlier, []).messages
    check found.len == 1
    check found.anyIt("got `4` items in `#331`, which held `5`" in it)
    check found.anyIt("`⬜ 5. cga5d baseline`" in it)  # refusal quotes what group held

    # Wake, report of other session and refusal of hook are no message of Architect.
    const notice = "<task-notification>\n<status>completed</status>\n</task-notification>"
    for wake in [
      lineUser(notice, "task-notification"),
      lineUser("Another Claude session sent a message: done.", "peer"),
      lineUser("Stop hook feedback:\nFix message."),
      lineUser("This session is being continued from a previous conversation."),
    ]:
      let woken = (asked & wake & lineAssistant(dropped)).parseTurn
      check woken.signoffs_earlier == @[SIGNOFF]
      check checkSignoffWindow(woken.text, BRANCH, woken.signoffs_earlier, []).len == 1
    check (asked & lineUser("D1 b", "human") & lineAssistant(dropped)).parseTurn
      .signoffs_earlier.len == 0  # message of Architect starts window again

    # Where no entry carries `origin.kind`, window starts with turn, as before field existed.
    check (lineUser("Add the gap list.") & lineAssistant(SIGNOFF) & lineUser(notice) &
      lineAssistant(dropped)).parseTurn.signoffs_earlier.len == 0
    check (lineUser("Add the gap list.") & lineAssistant(SIGNOFF) & linesCall("git push") &
      lineAssistant(dropped)).parseTurn.signoffs_earlier == @[SIGNOFF]

    # Where entries carry `origin.kind` and none is `human`, window holds whole transcript.
    check (lineUser("Add the gap list.", "peer") & lineAssistant(SIGNOFF) &
      lineUser(notice, "task-notification") & lineAssistant(dropped)).parseTurn
      .signoffs_earlier == @[SIGNOFF]

    # Earlier message counts where it holds sign-off outside fence.
    let quoted = lineAssistant("The form:\n\n```md\n" & SIGNOFF & "```\n")
    check (lineUser("Add the gap list.", "human") & quoted & lineAssistant("Pushed.") &
      lineAssistant(dropped)).parseTurn
      .signoffs_earlier.len == 0


  test "group of pull request leaves sign-off once it merges, or once it shows closed (#844)":
    # Merge commit names its pull request on `main`, and close shows on GitHub alone.
    #   So group of closed pull request shows `closed` once, then drops.
    let
      at_pull = SIGNOFF.find("**[The gap list")
      gone = SIGNOFF.replace(SIGNOFF[at_pull ..< SIGNOFF.find("**Outside a pull request.**")], "")
    check checkSignoffWindow(gone, BRANCH, [SIGNOFF], [])
      .messages.anyIt("got none for `#331`" in it and "`⬜ 5. cga5d baseline`" in it)
    for subject in [
      "feat(pga_benchmark): add the gap list (#331)",
      "Merge pull request #331 from mraxilus/contributor/ronri/pga_benchmark/gap-list",
    ]:
      check checkSignoffWindow(gone, BRANCH, [SIGNOFF], [subject]).len == 0
    for subject in [
      "feat(pga_benchmark): add the gap list (#3310)",
      "Merge pull request #33 from mraxilus/x",
      "fix(pga_benchmark): read #331 again",
      "feat(pga_benchmark): (#331) first",
    ]:
      check checkSignoffWindow(gone, BRANCH, [SIGNOFF], [subject]).len == 1
    let
      closed = SIGNOFF.replace("/pull/331), draft", "/pull/331), closed")
      merged = SIGNOFF.replace("/pull/331), draft", "/pull/331), merged")
    check checkSignoffWindow(gone, BRANCH, [closed], []).len == 0
    check checkSignoffWindow(gone, BRANCH, [merged], []).len == 1  # word alone, main holds none


  test "group of part leaves sign-off once `main` holds its head, whichever merge landed it":
    # Subject of that merge names last pull request of group alone (row 67 of #1525).
    let
      at_pull = SIGNOFF.find("**[The gap list")
      gone = SIGNOFF.replace(SIGNOFF[at_pull ..< SIGNOFF.find("**Outside a pull request.**")], "")
      subject = "feat(pga_benchmark): add the last part (#340)"
    check checkSignoffWindow(gone, BRANCH, [SIGNOFF], [subject]).len == 1
    check checkSignoffWindow(gone, BRANCH, [SIGNOFF], [subject], landed = [331]).len == 0
    check checkSignoffWindow(gone, BRANCH, [SIGNOFF], [subject], landed = [330]).len == 1
    # Koch asks origin of each pull request that message drops and no subject names, once.
    let turn = (lineUser("Go.", "human") & lineAssistant(SIGNOFF) & lineUser("Go on.", "human") &
      lineAssistant(SIGNOFF) & lineAssistant(gone)).parseTurn
    check turn.pullsDropped([subject]) == @[331]
    check turn.pullsDropped([subject, "feat(pga_benchmark): add it (#331)"]).len == 0
    let kept = (lineUser("Go.", "human") & lineAssistant(SIGNOFF) & lineAssistant(SIGNOFF))
      .parseTurn
    check kept.pullsDropped([]).len == 0


  test "group may not shrink, and fold counts each item that it names (#844)":
    # Item keeps its place when its words change.
    #   So count of items, and no match of words, holds group (Question 2 of #844).
    const three =
      "| ☑️ 1. Draft since it opened, another commit intended | checklist 3, #331 draft |\n" &
      "| ✅ 2. Gap list reads each baseline | `koch check` green |\n" &
      "| ✅ 3. A worked example shows the gap rows | checklist 5, in the pull request body |\n"
    let
      folded = SIGNOFF.replace(three, "| ☑️ 1–3. Draft, list and example | checklist 3 and 5 |\n")
      short = SIGNOFF.replace(three, "| ☑️ 1–2. Draft and list | checklist 3 and 5 |\n")
      worded = SIGNOFF.replace("Gap list reads each baseline", "The list holds each baseline")
    check checkSignoffWindow(folded, BRANCH, [SIGNOFF], []).len == 0
    check checkSignoffWindow(short, BRANCH, [SIGNOFF], [])
      .messages.anyIt("got `4` items in `#331`, which held `5`" in it)
    check checkSignoffWindow(worded, BRANCH, [SIGNOFF], []).len == 0
    check checkSignoffWindow(PLAIN, BRANCH, [PLAIN], []).len == 0  # same sign-off again

    # Work outside pull request may not shrink either, and ➖ row names no item.
    let fewer = SIGNOFF
      .replace("| ✅ 7. The request of the curator is answered | checklist 2, #330 |\n", "")
      .replace("| ⛔ 8.", "| ⛔ 7.").replace("| ➖ 9.", "| ➖ 8.")
      .replace("checklist 4:", "checklist 2 and 4:")
    check checkSignoff(fewer, BRANCH).messages == newSeq[string]()  # shape holds alone
    check checkSignoffWindow(fewer, BRANCH, [SIGNOFF], [])
      .messages.anyIt("got `2` items in `Outside a pull request.`, which held `3`" in it)
    check checkSignoffWindow(fewer, BRANCH, [SIGNOFF], []).anyIt(it.rule == "koch.kept-groups")
    let applied = SIGNOFF
      .replace("| ➖ 9. Not needed: page link | checklist 4: no page changed |\n", "")
      .replace("checklist 5, in the pull", "checklist 4 and 5, in the pull")
    check checkSignoff(applied, BRANCH).messages == newSeq[string]()
    check checkSignoffWindow(applied, BRANCH, [SIGNOFF], []).len == 0


  test "sign-off is compared with last sign-off of window that passed (#844)":
    # Refused sign-off can lack items, and stop after its refusal passes unread.
    #   So replay of verdicts over window skips it.
    let dropped = SIGNOFF
      .replace("| ⬜ 5. cga5d baseline | this delegate |\n", "")
      .replace("| ☑️ 6.", "| ☑️ 5.").replace("| ✅ 7.", "| ✅ 6.")
      .replace("| ⛔ 8.", "| ⛔ 7.").replace("| ➖ 9.", "| ➖ 8.")
    check checkSignoffWindow(SIGNOFF, BRANCH, [SIGNOFF, dropped], []).len == 0
    check checkSignoffWindow(dropped, BRANCH, [SIGNOFF, dropped], []).len == 1
    check checkSignoffWindow(dropped, BRANCH, [], []).len == 0  # first of window
    check checkSignoffWindow(dropped, BRANCH, [FIVE], []).len == 0  # form before #844 reads none
    check checkSignoffWindow(dropped, BRANCH, [FIVE, SIGNOFF], []).len == 1
    let gist = SIGNOFF.replace("**Summary:**", "**Gist:**")
    check checkSignoffWindow(dropped, BRANCH, [gist], []).len == 0  # refused for its shape
    let stuck = SIGNOFF.replace("**State:** blocked", "**State:** stuck")
    check checkSignoffWindow(dropped, BRANCH, [stuck], []).len == 0  # groups read, shape refused
    check checkSignoffWindow(dropped, BRANCH, [dropped, SIGNOFF], []).len == 1  # last, not first

    # Sign-off whose groups do not read takes findings of its shape alone.
    #   So group that it holds is never named as dropped.
    for unread in [gist, SIGNOFF.replace("/pull/331), draft", "/issues/331), draft")]:
      check checkSignoff(unread, BRANCH).len > 0
      check checkSignoffWindow(unread, BRANCH, [SIGNOFF], []).len == 0


  test "group of open pull request comes back past message of Architect (D3 a of #895)":
    # Ruling `D3 a` on #895: short reply of Architect drops no work it has not read.
    #   After compaction hook alone still reads earlier sign-off.
    #   Work outside pull request starts again.
    let
      dropped = SIGNOFF
        .replace("| ⬜ 5. cga5d baseline | this delegate |\n", "")
        .replace("| ☑️ 6.", "| ☑️ 5.").replace("| ✅ 7.", "| ✅ 6.")
        .replace("| ⛔ 8.", "| ⛔ 7.").replace("| ➖ 9.", "| ➖ 8.")
      at_pull = SIGNOFF.find("**[The gap list")
      gone = SIGNOFF.replace(SIGNOFF[at_pull ..< SIGNOFF.find("**Outside a pull request.**")], "")
      fewer = SIGNOFF
        .replace("| ✅ 7. The request of the curator is answered | checklist 2, #330 |\n", "")
        .replace("| ⛔ 8.", "| ⛔ 7.").replace("| ➖ 9.", "| ➖ 8.")
        .replace("checklist 4:", "checklist 2 and 4:")
      fewest = fewer
        .replace("| ☑️ 6. The answered issue is closed | checklist 1, #320 |\n", "")
        .replace("| ⛔ 7.", "| ⛔ 6.").replace("| ➖ 8.", "| ➖ 7.")
        .replace("checklist 2 and 4:", "checklist 1, 2 and 4:")
      asked = lineUser("Add the gap list.", "human") & lineAssistant(SIGNOFF) &
        lineUser("D1 b", "human")
    check checkSignoff(fewest, BRANCH).messages == newSeq[string]()  # shape holds alone

    # Case as found: sign-off after message of Architect drops row of open pull request.
    let turn = (asked & lineAssistant(dropped)).parseTurn
    check turn.signoffs_earlier.len == 0 and turn.signoffs_before == @[@[SIGNOFF]]
    check checkSignoffWindow(turn.text, BRANCH, turn.signoffs_earlier, [], turn.signoffs_before)
      .messages.anyIt("got `4` items in `#331`, which held `5`" in it)

    # Spans: one list for each, oldest first, empty one left out, and one before first message.
    check (asked & lineAssistant(fewer) & lineUser("D1 a", "human") & lineAssistant(dropped))
      .parseTurn.signoffs_before == @[@[SIGNOFF], @[fewer]]
    check (lineUser("Go.", "human") & asked & lineAssistant(dropped)).parseTurn
      .signoffs_before == @[@[SIGNOFF]]
    check (lineUser("Brief.", "peer") & lineAssistant(SIGNOFF) & lineUser("D1 b", "human") &
      lineAssistant(dropped)).parseTurn.signoffs_before == @[@[SIGNOFF]]

    # Group of open pull request comes back past message, and work outside one starts again.
    check checkSignoffWindow(gone, BRANCH, [], [], [@[SIGNOFF]])
      .messages.anyIt("got none for `#331`" in it)
    check checkSignoffWindow(dropped, BRANCH, [], [], [@[SIGNOFF]]).len == 1
    check checkSignoffWindow(fewer, BRANCH, [], [], [@[SIGNOFF]]).len == 0
    check checkSignoffWindow(fewer, BRANCH, [SIGNOFF], []).len == 1  # same span holds it

    # Merge that `main` names, or `closed` shown once, lets group drop past message too.
    const merge = "feat(pga_benchmark): add the gap list (#331)"
    check checkSignoffWindow(gone, BRANCH, [], [merge], [@[SIGNOFF]]).len == 0
    let closed = SIGNOFF.replace("/pull/331), draft", "/pull/331), closed")
    check checkSignoffWindow(gone, BRANCH, [], [], [@[closed]]).len == 0

    # Replay judges each earlier sign-off by rule of its own span: base is last that passed.
    check checkSignoffWindow(dropped, BRANCH, [], [], [@[SIGNOFF], @[dropped]])
      .len == 1  # refused in its span, so no base
    check checkSignoffWindow(dropped, BRANCH, [dropped], [], [@[SIGNOFF]])
      .len == 1  # refused in this span too
    check checkSignoffWindow(fewest, BRANCH, [fewer], [], [@[SIGNOFF]])
      .len == 1  # fewer passed past message, so it is base in its own span
    check checkSignoffWindow(SIGNOFF, BRANCH, [], [], [@[FIVE], @[SIGNOFF]]).len == 0

    # Where no entry carries `origin.kind`, spans cannot be told apart, so turn alone compares.
    let bare = (lineUser("Add the gap list.") & lineAssistant(SIGNOFF) & lineUser("D1 b") &
      lineAssistant(gone)).parseTurn
    check bare.signoffs_earlier.len == 0 and bare.signoffs_before.len == 0
    check checkSignoffWindow(bare.text, BRANCH, bare.signoffs_earlier, [], bare.signoffs_before)
      .len == 0

    # Replay keeps each rule of span: refused sign-off of this span leaves base where it was.
    check checkSignoffWindow(fewer, BRANCH, [SIGNOFF, fewer], []).len == 1
    # One list holds each sign-off of its span, and call of earlier turn is no call of this one.
    check (lineUser("Add the gap list.", "human") & lineAssistant(SIGNOFF) & lineAssistant(fewer) &
      lineUser("D1 b", "human") & lineAssistant(dropped)).parseTurn
      .signoffs_before == @[@[SIGNOFF, fewer]]
    check (lineUser("Add the gap list.", "human") & linesCall("git push") & lineAssistant(SIGNOFF) &
      lineUser("D1 b", "human") & lineAssistant(dropped)).parseTurn
      .calls.len == 0

    # Koch reads subjects of `main` and compares groups only where earlier sign-off exists.
    check not Turn().isSignoffEarlier
    check Turn(signoffs_earlier: @[SIGNOFF]).isSignoffEarlier
    check Turn(signoffs_before: @[@[SIGNOFF]]).isSignoffEarlier  # one before message counts


  test "hook binary is built again where source at HEAD moves, and only there":
    # Stub compiler writes binary printing `koch.nim` it read, so output names source of binary
    #     hook ran.
    #   Real git and real `sh` run hook file itself (Article IX.5).
    proc runHook(root, toolchain, event: string): string =
      ## Run hook file of root for event, with stub compiler of toolchain first on `PATH`.
      let command = "KNOLLER_NIM_DIR=" & toolchain.quoteShell & " LOG_BUILDS=" &
        (toolchain / "builds.log").quoteShell & " CLAUDE_ENV_FILE= sh " &
        (root / ".claude" / "hooks.sh").quoteShell & " " & event
      execCmdEx(command).output.strip

    const
      hooks_script = staticRead("../../../../.claude/hooks.sh")
      stub_nim = "#!/bin/sh\n" &
        "echo \"$*\" >> \"$LOG_BUILDS\"\n" &
        "for a in \"$@\"; do case \"$a\" in -o:*) out=\"${a#-o:}\" ;; esac; done\n" &
        "[ -n \"${out:-}\" ] || exit 1\n" &
        "mkdir -p \"$(dirname \"$out\")\"\n" &
        "printf '#!/bin/sh\\necho \"built from %s\"\\n' \"$(cat koch.nim)\" > \"$out\"\n" &
        "chmod +x \"$out\"\n"
    let
      root = repoTemp()
      toolchain = createTempDir("delegations_", "_nim")
    defer: removeDir(root)
    defer: removeDir(toolchain)
    toolchain.writeInto("0.0.1/bin/nim", stub_nim)
    inclFilePermissions(toolchain / "0.0.1" / "bin" / "nim", {fpUserExec})
    root.writeInto(".claude/hooks.sh", hooks_script)
    root.writeInto("curator/overseer/overseer.nimble", "requires \"nim == 0.0.1\"\n")
    root.writeInto("curator/overseer/src/checks.nim", "discard\n")
    root.writeInto("koch.nim.cfg", "")
    root.writeInto("koch.nim", "a")
    discard root.git("add -A")
    discard root.git("commit -q -m 'chore(curator): source a'")
    check runHook(root, toolchain, "start") == "built from a"  # start builds

    # Commit and switch of branch move source at HEAD; edit in progress does not.
    root.writeInto("koch.nim", "b")
    discard root.git("commit -q -am 'chore(curator): source b'")
    check runHook(root, toolchain, "path") == "built from b"  # commit moved source
    let builds = readFile(toolchain / "builds.log").countLines
    check runHook(root, toolchain, "path") == "built from b"
    check readFile(toolchain / "builds.log").countLines == builds  # same HEAD, no build
    root.writeInto("koch.nim", "c")
    check runHook(root, toolchain, "path") == "built from b"  # edit in progress
    check readFile(toolchain / "builds.log").countLines == builds
    discard root.git("checkout -q -- koch.nim")
    discard root.git("checkout -q -b old HEAD~1")
    check runHook(root, toolchain, "path") == "built from a"  # switch of branch

    # Knoller, which checker imports by path, moves key as checker source does. Source alone,
    #   without nimble file, holds order of key's paths too (`hooks.sh`, Trap).
    discard root.git("checkout -q -")
    check runHook(root, toolchain, "path") == "built from b"
    let built = readFile(toolchain / "builds.log").countLines
    root.writeInto("curator/knoller/src/knoller.nim", "discard\n")
    discard root.git("add -A")
    discard root.git("commit -q -m 'chore(curator): source of knoller'")
    check runHook(root, toolchain, "path") == "built from b"
    check readFile(toolchain / "builds.log").countLines == built + 1  # knoller source moved key

    # Crier, which checker and knoller import by path, comes after knoller.
    #   So its source moves key where each path before it stands.
    root.writeInto("curator/knoller/knoller.nimble", "requires \"nim == 0.0.1\"\n")
    discard root.git("add -A")
    discard root.git("commit -q -m 'chore(curator): nimble file of knoller'")
    check runHook(root, toolchain, "path") == "built from b"
    check readFile(toolchain / "builds.log").countLines == built + 2  # knoller nimble moved key
    root.writeInto("curator/crier/src/crier.nim", "discard\n")
    discard root.git("add -A")
    discard root.git("commit -q -m 'chore(curator): source of crier'")
    check runHook(root, toolchain, "path") == "built from b"
    check readFile(toolchain / "builds.log").countLines == built + 3  # crier source moved key

    # Bouncer, which knower imports by path for TypeIDs of log of claims, comes after crier.
    root.writeInto("curator/crier/crier.nimble", "requires \"nim == 0.0.1\"\n")
    discard root.git("add -A")
    discard root.git("commit -q -m 'chore(curator): nimble file of crier'")
    check runHook(root, toolchain, "path") == "built from b"
    check readFile(toolchain / "builds.log").countLines == built + 4  # crier nimble moved key
    root.writeInto("curator/bouncer/src/bouncer.nim", "discard\n")
    discard root.git("add -A")
    discard root.git("commit -q -m 'chore(curator): source of bouncer'")
    check runHook(root, toolchain, "path") == "built from b"
    check readFile(toolchain / "builds.log").countLines == built + 5  # bouncer source moved key

    # Knower, which checker imports by path for log and scores of claims, comes after bouncer.
    root.writeInto("curator/bouncer/bouncer.nimble", "requires \"nim == 0.0.1\"\n")
    discard root.git("add -A")
    discard root.git("commit -q -m 'chore(curator): nimble file of bouncer'")
    check runHook(root, toolchain, "path") == "built from b"
    check readFile(toolchain / "builds.log").countLines == built + 6  # bouncer nimble moved key
    root.writeInto("curator/knower/src/knower.nim", "discard\n")
    discard root.git("add -A")
    discard root.git("commit -q -m 'chore(curator): source of knower'")
    check runHook(root, toolchain, "path") == "built from b"
    check readFile(toolchain / "builds.log").countLines == built + 7  # knower source moved key

    # Tallier, which checker imports by path to count probes, comes after knower.
    root.writeInto("curator/knower/knower.nimble", "requires \"nim == 0.0.1\"\n")
    discard root.git("add -A")
    discard root.git("commit -q -m 'chore(curator): nimble file of knower'")
    check runHook(root, toolchain, "path") == "built from b"
    check readFile(toolchain / "builds.log").countLines == built + 8  # knower nimble moved key
    root.writeInto("contributor/common/tallier/src/tallier.nim", "discard\n")
    discard root.git("add -A")
    discard root.git("commit -q -m 'chore(curator): source of tallier'")
    check runHook(root, toolchain, "path") == "built from b"
    check readFile(toolchain / "builds.log").countLines == built + 9  # tallier source moved key


  test "start leaves no compiler where its download stops early, and next start fetches it (#1668)":
    # Case as found: tarball of 2.4.4 cut at 70% left `bin/nim`, and no `lib/system.nim`.
    #   That compiler answered its version, so no later start fetched it again.
    # Stub `curl` writes real tarball, whole or cut, and real `sh` and `tar` run beneath it.
    #   `PATH` holds no compiler, as in fresh container.
    const hooks_script = staticRead("../../../../.claude/hooks.sh")
    let
      root = repoTemp()
      cache = createTempDir("delegations_", "_cache")
      tools = createTempDir("delegations_", "_tools")
    defer:
      removeDir(root)
      removeDir(cache)
      removeDir(tools)

    proc runHook(
      share: int; before = ""; event = "start"
    ): tuple[output: string, exitCode: int] =
      ## Run hook file for event, with download that stops after share of tarball, in percent.
      ##   Act `before` stands for other start, which runs while this one downloads.
      let tarball = (tools / "nim.tar.xz").quoteShell
      writeFile(tools / "curl", "#!/bin/sh\n" & before & "\nhead -c $((" & $share &
        " * $(wc -c < " & tarball & ") / 100)) " & tarball & "\n")
      inclFilePermissions(tools / "curl", {fpUserExec})
      execCmdEx("PATH=" & tools.quoteShell & ":/usr/bin:/bin KNOLLER_NIM_DIR=" & cache.quoteShell &
        " CLAUDE_ENV_FILE= sh " & (root / ".claude" / "hooks.sh").quoteShell & " " & event)

    # Pack compiler first and its library after it, as release does.
    #   Random bytes compress to no fewer, so cut falls inside library.
    var
      generator = initRand(1668)
      library = ""
    for _ in 1 .. 200_000: library.add char(generator.rand(255))
    tools.writeInto("nim-0.0.1/bin/nim", "#!/bin/sh\n" &
      "for a in \"$@\"; do case \"$a\" in -o:*) out=\"${a#-o:}\" ;; esac; done\n" &
      "printf '#!/bin/sh\\necho built\\n' > \"$out\" && chmod +x \"$out\"\n")
    inclFilePermissions(tools / "nim-0.0.1" / "bin" / "nim", {fpUserExec})
    tools.writeInto("nim-0.0.1/lib/system.nim", library)
    let packed = execCmdEx("tar cJf nim.tar.xz nim-0.0.1/bin nim-0.0.1/lib", workingDir = tools)
    check packed.exitCode == 0
    root.writeInto(".claude/hooks.sh", hooks_script)
    root.writeInto("curator/overseer/overseer.nimble", "requires \"nim == 0.0.1\"\n")
    root.writeInto("koch.nim", "a")
    discard root.git("add -A")
    discard root.git("commit -q -m 'chore(curator): hooks'")

    for share in [0, 1, 50, 99]:
      let (output, code) = runHook(share)
      checkpoint $share & ": " & output
      check code != 0
      check toSeq(walkDir(cache)).len == 0  # neither compiler nor rest of unpack

    # Replace folder of pin that holds no compiler, and tree that killed start left long ago.
    #   Tree of start that can still run stays.
    let killed = cache / "0.0.1.fetching.7"
    createDir(cache / "0.0.1" / "bin")
    createDir(killed / "bin")
    killed.setLastModificationTime(getTime() - initDuration(hours = 2))
    createDir(cache / "0.0.1.fetching.8")
    let (output, code) = runHook(100)
    checkpoint output
    check code == 0 and output.strip == "built"
    check readFile(cache / "0.0.1" / "lib" / "system.nim") == library
    check toSeq(walkDir(cache, relative = true)).mapIt(it.path).sorted ==
      @["0.0.1", "0.0.1.fetching.8"]

    # Keep tree that other start moved in during download, since that start builds with it.
    let
      tree = (cache / "0.0.1").quoteShell
      act_first = "cp -r " & (tools / "nim-0.0.1").quoteShell & " " & tree & "; touch " & tree &
        "/first"
    removeDir(cache)
    createDir(cache)
    check runHook(100, before = act_first).exitCode == 0
    check fileExists(cache / "0.0.1" / "first")
    check toSeq(walkDir(cache)).len == 1 and not dirExists(cache / "0.0.1" / "nim-0.0.1")
    check toSeq(walkDir(cache / "0.0.1")).len == 3  # `bin`, `lib` and `first`, with no tree inside

    # Refuse start alone where pin is unreadable, since exit 2 of each other hook refuses its call.
    #   Case as found: reviewer of #1678 saw `path`, `bash` and `stop` exit 2 on reworded pin.
    root.writeInto("curator/overseer/overseer.nimble", "requires \"nim >= 0.0.1\"\n")
    check runHook(100, event = "path").exitCode == 0
    removeDir(cache)
    check runHook(100).exitCode != 0
    check not dirExists(cache) or toSeq(walkDir(cache)).len == 0


  test "prompt gives what subagent used as its report arrives, and stop holds reflection to it":
    # Koch built from this checkout runs here, over transcripts as harness writes them (#2203).
    #   Reviewer used 2 million tokens of cache, at $0.20 for million.
    let
      root = repoTemp()
      session = root / "session.jsonl"
    defer: removeDir(root)
    for kind in ["builder", "critic", "reviewer"]:
      root.writeInto(".claude/agents" / kind & ".md", "---\nname: " & kind & "\n---\n")
    root.writeInto("session/subagents/agent-areviewer.jsonl", [
      %*{"type": "user", "timestamp": "2027-01-01T03:00:00.000Z"},
      %*{"type": "assistant", "requestId": "r1", "timestamp": "2027-01-01T03:06:00.000Z",
        "attributionAgent": "reviewer", "message": {"model": "claude-opus-5-6", "content": [],
        "usage": {"cache_read_input_tokens": 2_000_000}}},
    ].mapIt($it).join("\n"))
    proc hook(event: string; fields: JsonNode): string =
      ## Run hook of koch for event in root, whose files of state stand there too.
      let input = %*{"session_id": "usage", "transcript_path": session, "cwd": root}
      for key, value in fields: input[key] = value
      root.writeInto("input.json", $input)
      let (output, code) = execCmdEx("env -u KOCH_FINDINGS_DIR -u KOCH_CLAIMS_DIR HOME=" &
        root.quoteShell & " XDG_CACHE_HOME=" & root.quoteShell & " " & kochBuilt().quoteShell &
        " hook " & event & " < input.json", workingDir = root)
      check code == 0
      output

    # Report arrives, and prompt hook gives figures once, for agent that harness names alone.
    root.writeInto("session.jsonl", "")
    const
      used = "2,000,000 tokens and $0.40 at list price, 0 calls, 6.0 min"
      opening = "Another Claude session sent a message:\n<agent-message from=\"areviewer\">\n"
    check used in hook("prompt", %*{"prompt": opening & "  Report.\n</agent-message>"})
    check used notin hook("prompt", %*{"prompt": "Report of areviewer."})

    # Reflection that types other tokens or cost is refused with figures, and right one is not.
    for (tokens, cost, is_held) in [
      ("2M", "$0.40", true), ("2M", "$3.60", false), ("5M", "$0.40", false),
    ]:
      let reflection = "## Reflection\n\n**Subagent:** reviewer of the block check, " & tokens &
        " tokens and " & cost & ".\n\n| # | State | Estimate @ 90% | Result | Cause |\n" &
        "| --- | --- | --- | --- | --- |\n| 4 | 🚫 | The builder costs $1.00 to $4.00. | " & cost &
        " ↓ | I guessed. |\n"
      root.writeInto("session.jsonl", withIds(
        lineUser("Build it.", "human") & lineSaid(predicting("reviewer")) & lineUser("Timer.") &
        linesAgent("reviewer") & lineSaid("It runs.") & $(%*{
          "type": "user", "message": {"content": "Report."},
          "origin": {"kind": "peer", "from": "areviewer", "name": "reviewer", "handback": true},
        }) & "\n" & lineSaid(reflection)))
      let answer = hook("stop", newJObject())
      checkpoint tokens & " " & cost & ": " & answer
      check (used notin answer) == is_held


  test "weekly run lists projects where its `BASE` is empty, with costs and without (#2125)":
    # Case as found: weekly run gives empty `BASE`, since no push stands before it, and koch failed.
    #   Koch built from this checkout runs here, as `list-projects` of `check.yml` runs it.
    let root = repoTemp()
    defer: removeDir(root)
    root.writeInto("curator/overseer/overseer.nimble", "requires \"nim == 0.0.1\"\n")
    root.writeInto("curator/overseer/tests/probes.nim", "discard\n")
    discard root.git("add -A")
    discard root.git("commit -q -m 'feat(curator): add probes'")
    discard root.git("update-ref refs/remotes/origin/main HEAD")
    for flags in ["", " --costs"]:
      let (output, code) = execCmdEx(
        "BASE= " & kochBuilt().quoteShell & " list-projects --recent" & flags, workingDir = root
      )
      checkpoint output
      check code == 0 and "curator/overseer" in output


  test "each flag of `list-projects` keeps project alone that carries what flag names":
    # Domain: each flag that filters, over one project that carries all that flags name, and one
    #     that carries none.
    let root = repoTemp()
    defer: removeDir(root)
    for name in ["overseer", "teacher"]:
      root.writeInto("curator" / name / name & ".nimble", "requires \"nim == 0.0.1\"\n")
    var script = "case paramStr(1)\n"
    for subcommand in [SUBCOMMAND_DRIVEN, SUBCOMMAND_HEAD, SUBCOMMAND_SYSTEM_WINDOWS]:
      script.add "of \"" & subcommand & "\": discard\n"
    root.writeInto("curator/teacher/tools/build.nim", script & "else: discard\n")
    root.writeInto("curator/teacher/tests/probes.nim", "discard\n")
    for path in ["package.json", "package-lock.json"]:
      root.writeInto("curator/teacher" / path, "{}\n")
    discard root.git("add -A")
    discard root.git("commit -q -m 'feat(curator): add two projects'")
    discard root.git("update-ref refs/remotes/origin/main HEAD")
    for flag in ["", "--costs", "--drive", "--head", "--node", "--windows"]:
      let (output, code) = execCmdEx(
        kochBuilt().quoteShell & " list-projects --all " & flag, workingDir = root
      )
      checkpoint flag & ": " & output
      check code == 0 and "curator/teacher" in output
      check ("curator/overseer" in output) == (flag.len == 0)


  test "koch writes each file of run whole, or none where file system refuses one (#2138)":
    # Case held (2026-12-31): fix of file of 3,813 bytes took 4,097, under limit of 4,096.
    #   Run kept first 4,096, said that it fixed file, and exited 0.
    # Limit on size of file stands in for full disk, since system refuses bytes past either.
    # Domain: both subcommands that write over kept file, each over one file that fits and one that
    #     does not.
    when defined(windows): skip()  # Gap: shell of Windows holds no limit on size of file.
    else:
      const
        head = "## Run.\n\n{.experimental: \"strictFuncs\".}\n"
        breach = "\n\nfunc add(a:int,b:int):int =\n  ## Add.\n  a+b\n"
        record = "# Record\n\n| Field | Value |\n| --- | --- |\n| Rules | none |\n"
        size_limit = 4096
      let
        root = repoTemp()
        texts = {
          "curator/overseer/src/a.nim": head & breach,
          "curator/overseer/src/b.nim": head & breach.repeat(84),
          "curator/overseer/PROVENANCE.md": record,
          "curator/knoller/PROVENANCE.md":
            (record & "\n" & "Line of record.\n".repeat(256))[0..<size_limit-2] & "\n",
        }
      defer: removeDir(root)
      for project in ["overseer", "knoller"]:
        let path = "curator/" & project & "/" & project & ".nimble"
        root.writeInto(path, "requires \"nim == 2.4.4\"\n")
      for (path, text) in texts:
        check text.len < size_limit
        root.writeInto(path, text)
      discard root.git("add -A")
      discard root.git("commit -q -m 'feat(curator): add projects'")
      discard root.git("update-ref refs/remotes/origin/main HEAD")
      discard root.git("checkout -q -b curator/x")

      # Shell counts limit in blocks of 512 bytes, and signal of that limit would end run.
      for (call, grown, said) in [
        ("fix curator/overseer", "curator/overseer/src/b.nim", " fixed."),
        ("stamp --write", "curator/knoller/PROVENANCE.md", "curator/overseer/PROVENANCE.md"),
      ]:
        let
          run = "BASE= " & kochBuilt().quoteShell & " " & call
          limited = "trap '' XFSZ; ulimit -f " & $(size_limit div 512) & "; " & run
          (refusal, code) = execCmdEx("sh -c " & limited.quoteShell, workingDir = root)
        checkpoint refusal
        check refusal.startsWith("koch " & call.split(' ')[0] & ": System refuses file, so run ")
        check refusal.endsWith("; got `./" & grown & "`.\n") and refusal.count('\n') == 1
        check code == 2
        check texts.allIt(readFile(root / it[0]) == it[1])

        # Same run writes both files whole where nothing limits it.
        let (output, code_whole) = execCmdEx(run, workingDir = root)
        check code_whole == 0 and output.strip.endsWith(said)
        check readFile(root / grown).len > size_limit
        discard root.git("checkout -q -- .")


  test "hook file and koch built from this checkout refuse coordinator by its branch (#1525)":
    # Critic of #1525 saw no suite drive dispatch of `is_coordinator` in `runHook` of `koch.nim`.
    #   Real `sh` runs hook file, which runs koch built here from this checkout, over real git.
    #     So one suite rebuilds, then drives what it built (Article IX.5 and IX.6).
    #   Stub compiler of hook file copies that koch, so hook file runs it as one it built.
    #   Domain: `path`, `bash`, `agent`, `send`, `body`, `msg` and `push`.
    #     Each runs on branch of root curator, and on branch `coordinator`, which names coordinator
    #         (row 27 of corrections of #1525).
    #     `bash`, `msg` and `push` name `/refresh` where coordinator commits or pushes.
    #     `bash` holds git whose first command acts outside every checkout.
    #       Case as found: reviewer of #1539 saw that git pass, as its first command chose checkout.
    #     Wake of poll binds each role, so it is refused either way.
    #     Worktree of coordinator clone on branch of other role reads as that role.
    #     `stop` holds work that `koch check` did not pass, and asks coordinator for no such check.
    #       Case as found: reviewer of #1539 saw file it did not write refuse its fast-forward, and
    #           no suite drive that call of `stop`.
    const hooks_script = staticRead("../../../../.claude/hooks.sh")
    let
      root = repoTemp()
      toolchain = createTempDir("delegations_", "_nim")
      built = createTempDir("delegations_", "_koch")
      other = repoTemp()  # Repository of no checkout here.
    defer:
      removeDir(root)
      removeDir(toolchain)
      removeDir(built)
      removeDir(other)

    proc runHookFile(event, input: string): tuple[output: string, code: int] =
      ## Run hook file of root for event, with input on stdin, as Claude Code and git run it.
      ##   Base is `main`, since scratch clone holds no `origin/main`.
      let command = "BASE=main KNOLLER_NIM_DIR=" & toolchain.quoteShell & " CLAUDE_ENV_FILE= sh " &
        (root / ".claude" / "hooks.sh").quoteShell & " " & event
      let (output, code) = execCmdEx(command, input = input)
      (output.strip, code)

    # Give hook file koch of this checkout, through stub compiler that copies it.
    toolchain.writeInto("0.0.1/bin/nim", "#!/bin/sh\n" &
      "for a in \"$@\"; do case \"$a\" in -o:*) out=\"${a#-o:}\" ;; esac; done\n" &
      "cp " & kochBuilt().quoteShell & " \"$out\"\n")
    inclFilePermissions(toolchain / "0.0.1" / "bin" / "nim", {fpUserExec})
    root.writeInto(".claude/hooks.sh", hooks_script)
    root.writeInto("curator/overseer/overseer.nimble", "requires \"nim == 0.0.1\"\n")
    discard root.git("add -A")
    discard root.git("commit -q -m 'chore(curator): hooks'")

    # Pass each call on branch of root curator, then refuse it on branch `coordinator`.
    #   Git hook refuses with exit 1, and hook of Claude Code with exit 2.
    discard root.git("checkout -q -b curator/x")
    let
      calls = [
        ("path", 2, "koch.coordinator-act", $(%*{"tool_name": "Write", "cwd": root,
          "tool_input": {"file_path": root / "notes.md", "content": "Notes.\n"}})),
        ("bash", 2, "`/refresh`", $(%*{"tool_name": "Bash", "cwd": root,
          "tool_input": {"command": "git commit -m x"}})),
        ("bash", 2, "koch.coordinator-act", $(%*{"tool_name": "Bash", "cwd": root,
          "tool_input": {"command": "git -C " & other & " log; git checkout -b y"}})),
        ("agent", 2, "koch.coordinator-act", $(%*{"tool_name": "Agent", "cwd": root,
          "tool_use_id": "toolu_a", "transcript_path": root / "absent.jsonl",
          "tool_input": {"subagent_type": "builder", "prompt": "Build."}})),
        ("send", 2, "koch.coordinator-send", $(%*{
          "tool_name": "mcp__claude-code-remote__send_message", "cwd": root,
          "tool_input": {"message": "Stop now."}})),
        ("body", 2, "koch.coordinator-act", $(%*{"tool_name": "mcp__github__merge_pull_request",
          "cwd": root, "tool_input": {"pullNumber": 5}})),
        ("msg", 1, "`/refresh`", "chore(curator): note\n"),
      ]
      wake = $(%*{"tool_name": "mcp__claude-code-remote__send_later", "cwd": root,
        "tool_input": {"delay_minutes": 0, "message": "/poll"}})
      taken = $(%*{"tool_name": "mcp__claude-code-remote__list_events", "cwd": root,
        "tool_input": {"session_id": "s"}, "tool_response": [{"type": "text", "text": $(%*{
          "role": "assistant", "content": [{"type": "text", "text": SIGNOFF.replace("**[", "**")}]
        })}]})
      head = root.git("rev-parse HEAD").strip
      refs = "refs/heads/x " & head & " refs/heads/x " & '0'.repeat(40) & "\n"
    for (event, _, _, input) in calls:
      let (output, code) = runHookFile(event, input)
      checkpoint event & ": " & output
      check code == 0 and output.len == 0
    check runHookFile("send", wake).code == 2  # wake binds each role

    # Read page that call names, and refuse one whose title or links lack its path (#2008).
    let
      address = "https://claude.ai/artifact/UVdybSYjYs3oHkt6bsR1sU"
      row = "| [Overseer: claims](" & address & ") | home | rules |\n"
      page = built / "index.html"
    root.writeInto("README.md", "See https://claude.ai/artifact/MPkWJfAdRAhmzL4gqvGpPf\n")
    root.writeInto("curator/overseer/README.md", row)
    discard root.git("add -A")
    for (title, link, count) in [
      ("Delegations › Curator › Overseer", "MPkWJfAdRAhmzL4gqvGpPf", 0),
      ("Delegations › Curator › Overseer", "", 1), ("Overseer", "MPkWJfAdRAhmzL4gqvGpPf", 1),
    ]:
      writeFile(page, "<a href=\"https://claude.ai/artifact/" & link & "\">x</a>")
      let (output, code) = runHookFile("page", $(%*{"cwd": root,
        "tool_name": "mcp__claude-artifacts__publish_files",
        "tool_input": {"slug": address, "title": title,
          "files": [{"as": "index.html", "path": page}]}}))
      checkpoint output
      check code == (if count > 0: 2 else: 0) and output.count("koch.page-path") == count
    # Read page that call carries itself, and hold title alone where named file is missing.
    for (tool, key, value, count) in [
      ("publish_version", "content", %"<h1>x</h1>", 1),
      ("publish_version", "content", %("<a href=\"https://claude.ai/artifact/" &
        "MPkWJfAdRAhmzL4gqvGpPf\">x</a>"), 0),
      ("publish_files", "files", %*[{"as": "index.html", "path": built / "none.html"}], 0),
    ]:
      var input = %*{"slug": address, "title": "Delegations › Curator › Overseer"}
      input[key] = value
      let (output, code) = runHookFile("page", $(%*{"cwd": root,
        "tool_name": "mcp__claude-artifacts__" & tool, "tool_input": input}))
      checkpoint output
      check code == (if count > 0: 2 else: 0) and output.count("koch.page-path") == count
    # Settings send each tool that publishes page to that event.
    let settings =
      (currentSourcePath().parentDir / "../../../../.claude/settings.json").parseFile
    var tools: seq[string]
    for entry in settings{"hooks", "PreToolUse"}:
      if entry{"hooks"}.getElems.anyIt(it{"command"}.getStr.endsWith(" page")):
        tools.add entry{"matcher"}.getStr.split({'|', '(', ')'})
    for tool in @["Artifact"] & @TOOLS_PUBLISH:
      checkpoint tool
      check tool in tools
    discard root.git("reset -q --hard")
    check runHookFile("relay", taken) == ("", 0)  # only coordinator relays
    check "koch.coordinator-act" notin runHookFile("push", refs).output  # mark alone holds push

    # Pass removal of branch, which sends no commit, from checkout detached as root curator rests.
    #   Case as found: reviewer of #1551 saw it refused for branch `HEAD`.
    discard root.git("checkout -q --detach")
    check runHookFile("push", "(delete) " & '0'.repeat(40) & " refs/heads/curator/old " & head &
      "\n").code == 0
    discard root.git("checkout -q curator/x")

    # Hold rules of commits at push too, since commit made after check carries message check never
    #     read.
    for (subject, code) in [("Say it.", 1), ("chore(curator): say it", 0)]:
      discard root.git("commit -q --allow-empty -m " & subject.quoteShell)
      writeFile(root / ".git" / MARK_CHECK, root.git("rev-parse HEAD^{tree}"))
      let
        sent = root.git("rev-parse HEAD").strip
        pushed = runHookFile("push", "HEAD " & sent & " refs/heads/curator/x " & head & "\n")
      checkpoint pushed.output
      check pushed.code == code and ("koch.commit-subject" in pushed.output) == (code == 1)

      # Judge commit that push sends, and never HEAD, which other branch can hold.
      #   Case as found: reviewer of #1551 saw push of other branch take verdict of HEAD.
      discard root.git("checkout -q -b curator/z " & head)
      let other = runHookFile("push", "x " & sent & " refs/heads/curator/x " & head & "\n")
      checkpoint other.output
      check other.code == code
      discard root.git("checkout -q curator/x")
      discard root.git("branch -q -D curator/z")
      discard root.git("reset -q --hard " & head)
      removeFile(root / ".git" / MARK_CHECK)
    discard root.git("checkout -q -b coordinator")
    for (event, refused, rule, input) in calls:
      let (output, code) = runHookFile(event, input)
      checkpoint event & ": " & output
      check code == refused and rule in output
    check "koch.poll-gap" in runHookFile("send", wake).output
    let read = runHookFile("relay", taken)
    checkpoint read.output
    check read.code == 0 and "koch.sign-off-groups" in read.output and "PostToolUse" in read.output
    let pushed = runHookFile("push", refs)
    check pushed.code == 1 and "koch.coordinator-act" in pushed.output
    check "`/refresh`" in pushed.output

    # Pass commit of other role in worktree of clone, whose branch names that role there.
    let tree = built / "worktree"
    discard root.git("worktree add -q " & tree.quoteShell & " curator/x")
    let commit = $(%*{"tool_name": "Bash", "cwd": tree, "tool_input": {"command": "git commit"}})
    for (at, code) in [(root, 2), (tree, 0)]:
      let command = "BASE=main KNOLLER_NIM_DIR=" & toolchain.quoteShell & " CLAUDE_ENV_FILE= sh " &
        (at / ".claude" / "hooks.sh").quoteShell & " bash"
      check execCmdEx(command, input = commit).exitCode == code

    # Hold work no check passed at stop of other role, and never at stop of coordinator.
    let
      transcript = built / "transcript.jsonl"
      moved = "git merge --ff-only origin/main"
      stop = $(%*{"cwd": root, "transcript_path": transcript, "session_id": "unread"})
    writeFile(transcript, lineUser("Go on.", "human") & $(%*{"type": "assistant", "message": {
      "content": [{"type": "tool_use", "id": "t1", "name": "Bash", "input": {"command": moved}}]
    }}) & "\n" & lineSaid("Moved."))
    root.writeInto("stray.md", "Stray.\n")
    let passed = runHookFile("stop", stop)
    checkpoint passed.output
    check passed.code == 0 and "koch.unchecked-work" notin passed.output
    discard root.git("checkout -q -b curator/y")
    check "koch.unchecked-work" in runHookFile("stop", stop).output


  test "koch lists each request to coordinator, and ends no turn that leaves one (row 76 of #1525)":
    # Case as found: two comments asked importers that were at work, and coordinator told none.
    #   Built koch runs events `prompt` and `stop` over real git, with `gh` that prints one comment.
    #   Domain: branch of coordinator and of other role; role told of none, of one and of each;
    #       reply to refusal; message that next turn goes on with; `gh` that fails.
    const
      link = "https://github.com/o/r/issues/5#issuecomment-71"
      comment = "**Role:** contributor/common/tailor\n\n" &
        "**Asks:** curator/teacher, curator/knower, until 2027-01-02 05:45 UTC\n"
    let
      root = repoTemp()
      folder = createTempDir("delegations_", "_gh")
      transcript = folder / "transcript.jsonl"
      listed = $(%*[{"link": link, "created": "2027-01-02T01:33:34Z", "body": comment}])
      opening = $(%*{"type": "user", "timestamp": "2027-01-02T01:00:00Z",
        "origin": {"kind": "task-notification"}, "message": {"content": "Read ended."}}) & "\n"
    defer:
      removeDir(root)
      removeDir(folder)

    proc told(role: string): string =
      ## Write transcript line of message that forwards comment to role.
      $(%*{"type": "assistant", "message": {"content": [{"type": "tool_use", "id": "t_" & role,
        "name": "mcp__claude-code-remote__send_message",
        "input": {"message": "For " & role & ": " & link}}]}}) & "\n"

    proc answer(event, lines: string; is_reply = false): string =
      ## Read what event of built koch answers over transcript of lines.
      writeFile(transcript, opening & lines)
      let (output, code) = execCmdEx(
        "PATH=" & folder.quoteShell & ":\"$PATH\" KOCH_FINDINGS_DIR=" & folder.quoteShell & " " &
          "KOCH_CLAIMS_DIR=" & folder.quoteShell & " BASE=main " & kochBuilt().quoteShell &
          " hook " & event & " --root:" & root.quoteShell,
        input = $(%*{"cwd": root, "transcript_path": transcript, "session_id": "asked",
          "prompt": "<task-notification>Read ended.</task-notification>",
          "stop_hook_active": is_reply})
      )
      checkpoint event & ": " & output
      check code == 0
      output

    folder.writeInto("gh", "#!/bin/sh\ncase \"$2\" in *page=1) echo '" & listed &
      "' ;; *) echo '[]' ;; esac\n")
    inclFilePermissions(folder / "gh", {fpUserExec})
    discard root.git("checkout -q -b coordinator")
    const said = "No change."
    for (roles, waiting) in {
      newSeq[string](): @["curator/teacher", "curator/knower"],
      @["curator/knower"]: @["curator/teacher"], @["curator/teacher", "curator/knower"]: @[],
    }:
      let lines = roles.map(told).join
      for role in ["curator/teacher", "curator/knower"]:
        let line = "`" & role & "`: " & link
        check (line in answer("prompt", lines)) == (role in waiting)
        check (line in answer("stop", lines & lineSaid(said))) == (role in waiting)
    check "koch.forwarded-ask" in answer("stop", lineSaid(said))
    check "koch.forwarded-ask" notin answer("stop", lineSaid(said), is_reply = true)
    let timer = $(%*{"type": "assistant", "message": {"content": [{"type": "tool_use",
      "id": "t_sleep", "name": "Bash",
      "input": {"command": "sleep 5", "run_in_background": true}}]}}) & "\n"
    check "koch.forwarded-ask" notin answer("stop", timer & lineSaid(said))  # message goes on

    # Refuse list that names group outside issue of all groups, in turn that ends alone (row 78).
    #   Message with no group starts no read of that issue.
    const
      tracked = ADDRESS_REPOSITORY & "/issues/1605"
      untracked = ADDRESS_REPOSITORY & "/issues/2406"
    func listing(address: string): string =
      ## Write list of delegates with group whose name links address, and sign-off below it.
      "## Groups\n\n**[Lojban (#1605)](" & address & "#issuecomment-1)** · Tools, as [one](" &
        ADDRESS_REPOSITORY & "/issues/7) has it.\n\n" & SIGNOFF_COORDINATOR
    folder.writeInto("gh", "#!/bin/sh\ncase \"$2\" in */issues/2407/sub_issues*) touch " &
      (folder / "read").quoteShell & "; echo '" & tracked & "' ;; *) echo '[]' ;; esac\n")
    check "koch.tracked-group" notin answer("stop", lineSaid(said))
    check not fileExists(folder / "read")
    check "koch.tracked-group" notin answer("stop", lineSaid(listing(tracked)))
    check fileExists(folder / "read")
    let refused = answer("stop", lineSaid(listing(untracked)))
    check "koch.tracked-group" in refused and untracked in refused
    check "Attach each shared issue below" in refused
    for (address, listed) in {
      tracked: @[tracked & "#issuecomment-1"], "https://claude.ai/code/session_01A#a": @[],
    }:
      check (lineUser("Next.", "human") & lineSaid(listing(address))).parseTurn(
        is_coordinator = true
      ).groupsListed == listed  # link behind name is none of group
    check "koch.tracked-group" notin answer("stop", lineSaid(listing(untracked)), is_reply = true)
    check "koch.tracked-group" notin answer("stop", timer & lineSaid(listing(untracked)))

    # Say at prompt that GitHub gave no list, and refuse nothing for it.
    folder.writeInto("gh", "#!/bin/sh\necho 'HTTP 502'\nexit 1\n")
    check "koch.tracked-group" notin answer("stop", lineSaid(listing(untracked)))
    check "exit 1 of `gh`: HTTP 502" in answer("prompt", "")
    check "koch.forwarded-ask" notin answer("stop", lineSaid(said))

    # Ask nothing of other role, whose hooks start no `gh`.
    discard root.git("checkout -q -b curator/x")
    folder.writeInto("gh", "#!/bin/sh\ntouch " & (folder / "called").quoteShell & "\n")
    check link notin answer("prompt", "") and link notin answer("stop", lineSaid(said))
    check not fileExists(folder / "called")


  test "each hook that sees moment of skill names that skill (D2 a of #870)":
    # Description of skill leaves model to notice moment; hook sees it, so names skill.
    let unclosed = checkEndTurnUnclosed("Pushed.\n", is_writing = true)
    check reasonStop(unclosed, [], has_signoff = true).splitLines[^1] ==
      "The skill /sign-off holds these steps."
    check "/sign-off" notin reasonStop(unclosed, [])  # plain message holds no sign-off
    check "/sync" in contextStart("curator/x", "", "", "## List", "", @[finding("", 0, "d")])
    check "/sync" notin contextStart("curator/x", "", "", "## List", "", @[])
    check contextStart(BRANCH, "", "## List\n\n1. one\n", "## List", "", @[]).endsWith(
      "The skill /triage reports each item of this list that is not met.")
    check "/propose-term" in contextEdit("contributor/ronri/pga_benchmark/GLOSSARY.md")
    check "/propose-term" in contextEdit("GLOSSARY.md")
    check "/record" in contextEdit("curator/overseer/PROVENANCE.md")
    check contextEdit("README.md").len == 0


  test "edit hook names held findings apart from those to fix before push":
    # Case as found: curator edits contributor record where check that landed left finding.
    #   Held finding blocks no push, and duty 3 forbids curator to fix it.
    let
      path = "contributor/ronri/alpha/README.md"
      own = finding(path, 3, "Own.")
      held = finding(path, 5, "Held.")
    check contextFindings(path, [held], [own]).splitLines == @[
      "koch check-files reports 1 finding in `" & path & "`; fix before push:",
      path & ":3: message=\"own\"",
      "koch check-files holds 1 finding in `" & path & "` for its project, which clears " &
        "them in its next pull request (CURATOR.md, duty 3):",
      path & ":5: message=\"held\"",
    ]  # each finding in line form, as each hook prints it
    check "fix before push" notin contextFindings(path, [held], [])
    check contextFindings(path, [], []).len == 0


  test "prompt names skill whose moment message of Architect holds, and none otherwise":
    for ruling in ["D1 a", "a", "D1 a, D2 b", "D1a", "D2 what does a mean?", "#1138D2 a",
        "38D2 a", "38d2a", "#1255D5 a and #1138D3 b"]:
      check "/rule" in contextPrompt(ruling)
    for asking in ["status", "Recheck the status of everything", "tell me the merge order",
        "check your duties", "Anything left on your plate?", "Update the list"]:
      check "/triage" in contextPrompt(asking)
    check "/merged" in contextPrompt("trackball merged")
    let both = contextPrompt("Merged some, update the list")
    check "/merged" in both and "/triage" in both
    for again in ["Reread the charter in full", "re-read CONSTITUTION.md",
        "Refresh your memory of the rules", "reread the whole charter and triage all",
        "Read the charter again, whole", "Please read every rule again",
        "re-reading the charter now"]:
      check "/refresh" in contextPrompt(again)
    for plain in ["why is capnproto excluded?", "Is decide already a skill", "yes, build it",
        "show it in 3d", "a 2d view", "read the file", "the page refreshes", "show it again"]:
      check contextPrompt(plain).len == 0


  test "turn reads ruling in each form of GUIDE.md as pick of decision of last sign-off (#1435)":
    for ruling in ["#310D1 b", "10D1 b", "0D1 b", "D1 b", "d1b", "b", "B", "b.", "**b**", "D1: b",
        "D1 = b", "Fine. D1 b", "D1 b, since the glossary costs little", "D1 b, since b costs less",
        "D1 b, but a performance claim can be a time", "/rule #310D1 b", COMMAND_RULE,
        COMMAND_RULE_MESSAGE]:
      let picks = (lineSaid(SIGNOFF) & lineArchitect(ruling) & lineSaid("Done.")).parseTurn.picks
      check picks.len == 1
      if picks.len == 1:
        check picks[0] == Pick(
          name: "#310D1",
          question: "Keep the names `rga4d` and `cga5d` in the tests?",
          options: @[OptionChoice(chance: 0.75, label: "Keep"),
            OptionChoice(chance: 0.25, label: "Rename")],
          chosen: 1,
          turn: 1,
          position: 1,
          uuid: "u1",
          timestamp: TIMESTAMP_RULING,
          delegate: "s1",
        )  # each form of ruling GUIDE.md gives, and `/rule` in each form harness writes


  test "ruling that leaves choice open, names no option or fits no decision gives no pick":
    for open in ["D1 explain", "5D1 explain", "D1 a bit more", "D1 a?", "D1 a or b", "D1 a/b",
        "D1 c", "D2 a", "#311D1 a", "what does a mean", "a bit more", "D1 a, then D1 b",
        "a or b", "So just log what I chose", "D1", ""]:
      check (lineSaid(SIGNOFF) & lineArchitect(open) & lineSaid("Done.")).parseTurn.picks.len == 0
    check (lineArchitect("D1 a") & lineSaid("Done.")).parseTurn.picks.len == 0  # no sign-off
    # Option whose mark of percent follows no digit forecasts nothing.
    let bare = SIGNOFF.replace("(75%):", "(100%):").replace("(25%):", "(%):")
    check (lineSaid(bare) & lineArchitect("D1 b") & lineSaid("Done.")).parseTurn.picks.len == 0

    # Read word before name, or other option later in its sentence, as one that binds ruling.
    #   Cost: ruling in prose, as `Go with D1 b.`, and letter beside other words give none too.
    for bound in ["Not D1 a.", "Don't pick D1 a.", "I would not choose D1 a.", "Explain D1 a.",
        "Why D1 a.", "/explain D1 a", COMMAND_RULE.replace("rule", "explain"), "D1 a, b",
        "D1 a, then b", "D1 a, unless b is cheaper", "A, please explain the cost.", "b, thanks",
        "Go with D1 b."]:
      check (lineSaid(SIGNOFF) & lineArchitect(bound) & lineSaid("Done.")).parseTurn.picks.len == 0

    # Read later sign-off that asks nothing, so ruling fits none.
    let none = SIGNOFF.split("**Decisions:**")[0] & "**Decisions:** None.\n\n**Next step:** Done.\n"
    check (lineSaid(SIGNOFF) & lineSaid(none) & lineArchitect("D1 a")).parseTurn.picks.len == 0


  test "ruling ends wait of its decision, so later letter alone answers one that still waits":
    let
      two = SIGNOFF.replace("\n**ℹ️ #331D1.", DECISION_SECOND & "\n**ℹ️ #331D1.")
      named = (lineSaid(two) & lineArchitect("D1 a and D2 b") & lineSaid("Done.")).parseTurn.picks
    check named.mapIt((it.name, it.chosen, it.position)) == @[("#310D1", 0, 1), ("#310D2", 1, 2)]
    check named[1].options.mapIt(it.chance) == @[0.6, 0.4]
    check (lineSaid(two) & lineArchitect("a")).parseTurn.picks.len == 0  # two decisions wait
    let later = (lineSaid(two) & lineArchitect("D2 b") & lineSaid("Done.") &
      lineArchitect("a", uuid = "u2") & lineSaid("Done.")).parseTurn.picks
    check later.mapIt((it.name, it.chosen, it.turn, it.uuid)) ==
      @[("#310D2", 1, 1, "u1"), ("#310D1", 0, 2, "u2")]
    check (lineSaid(two) & lineArchitect("#310D1 a\n#310D2 b")).parseTurn.picks.len == 2
    for both in ["D1a D2b", "D1 a D2 b", "D1 a; D2 b"]:  # name after ruling opens next one
      check (lineSaid(two) & lineArchitect(both)).parseTurn.picks.len == 2
    check (lineSaid(two) & lineArchitect("D1 a or D2 b")).parseTurn.picks.len == 0


  test "message typed inside turn rules as any other, and fact neither waits nor gives pick":
    let queued = lineSaid(SIGNOFF) & linesCall("ls") & lineArchitect("D1 a", is_queued = true)
    check queued.parseTurn.picks.mapIt(it.name) == @["#310D1"]
    check (lineSaid(SIGNOFF) & lineArchitect("#331D1 a")).parseTurn.picks.len == 0
    check (lineSaid(SIGNOFF) & lineArchitect("a")).parseTurn.picks.mapIt(it.name) == @["#310D1"]
    check (lineSaid(SIGNOFF) & lineUser("D1 a")).parseTurn.picks.len == 0  # wake, no Architect


  test "decision whose options forecast no ruling gives no pick, yet waits as any other":
    let
      two = SIGNOFF.replace("\n**ℹ️ #331D1.", DECISION_SECOND & "\n**ℹ️ #331D1.")
      unsummed = two.replace("(25%)", "(20%)")
      unordered = two.replace("(75%)", "(15%)").replace("(25%)", "(85%)")
    for faulty in [unsummed, unordered, two.replace("#310D1.", "D1.")]:
      check (lineSaid(faulty) & lineArchitect("D1 a")).parseTurn.picks.len == 0
      check (lineSaid(faulty) & lineArchitect("a")).parseTurn.picks.len == 0  # two still wait
      check (lineSaid(faulty) & lineArchitect("D2 b")).parseTurn.picks.mapIt(it.name) ==
        @["#310D2"]


  test "turn reads each skill harness loaded, and each read, since last message of Architect":
    # Harness writes body of skill as user entry of text that opens with its folder.
    #   It does so whether person types `/refresh` or model calls `Skill`.
    #   That entry opens turn, and window of skill opens at message of Architect instead.
    let
      loaded = %*{"type": "user", "isMeta": true, "message": {"content": [{"type": "text",
        "text": "Base directory for this skill: /r/.claude/skills/refresh\n\n# Refresh\n"}]}}
      signoff = %*{"type": "user", "isMeta": true, "message": {"content": [{"type": "text",
        "text": "Base directory for this skill: /r/.claude/skills/sign-off\n\n# Sign-off\n"}]}}
      read = %*{"type": "assistant", "message": {"content": [{"type": "tool_use", "id": "t1",
        "name": "Read", "input": {"file_path": "/r/./GUIDE.md", "offset": 5, "limit": 10}}]}}
      whole = %*{"type": "assistant", "message": {"content": [{"type": "tool_use", "id": "t2",
        "name": "Read", "input": {"file_path": "/r/STYLE.md"}}]}}
      skill = %*{"type": "assistant", "message": {"content": [{"type": "tool_use", "id": "t0",
        "name": "Skill", "input": {"skill": "refresh"}}]}}
      launched = %*{"type": "user", "message": {"content": [{"type": "tool_result",
        "tool_use_id": "t0", "content": "Launching skill: refresh"}]}}
      asked = lineUser("Reread the charter", "human")
      typed = lineUser("<command-name>/refresh</command-name>", "human") & $loaded & "\n" &
        $read & "\n" & lineSaid("Read.")
      called = asked & $skill & "\n" & $launched & "\n" & $loaded & "\n" & $read & "\n" &
        lineSaid("Read.")
    for transcript in [typed, called]:
      let turn = transcript.parseTurn
      check turn.skills == @[SKILL_REFRESH]
      check turn.reads.mapIt(it.path) == @["/r/GUIDE.md"]  # normal form, as copy holds it
      check turn.reads[0].offset == 5 and turn.reads[0].limit == 10

    # Count read before skill loads, and read before notice or feedback of hook opens turn.
    let before = (asked & $whole & "\n" & $skill & "\n" & $launched & "\n" & $loaded & "\n" &
      lineSaid("Read.")).parseTurn
    check before.skills == @[SKILL_REFRESH] and before.reads.mapIt(it.path) == @["/r/STYLE.md"]
    for notice in ["Stop hook feedback:\nname files", "<task-notification>x</task-notification>"]:
      let resumed = (called & lineUser(notice) & $whole & "\n" & lineSaid("Read.")).parseTurn
      check resumed.skills == @[SKILL_REFRESH]
      check resumed.reads.mapIt(it.path) == @["/r/GUIDE.md", "/r/STYLE.md"]
      check resumed.calls.mapIt(it.path) == @["/r/STYLE.md"]  # turn opens at notice

    # Keep skill `refresh` past second skill, so diff before sign-off still reads no file whole.
    let diffed = (asked & $skill & "\n" & $launched & "\n" & $loaded & "\n" &
      linesCall("git diff origin/main -- GUIDE.md") & $signoff & "\n" & lineSaid("Done.")).parseTurn
    check diffed.skills == @[SKILL_REFRESH, "sign-off"] and diffed.reads.len == 0
    check checkRefresh(diffed.reads, [Copy(name: "GUIDE.md", path: "/r/GUIDE.md", lines: 3)],
      ["GUIDE.md"]).len == 1

    # Close window of skill at next message of Architect.
    let next = lineUser("next", "human") & lineSaid("Done.")
    check (typed & next).parseTurn.skills.len == 0 and (called & next).parseTurn.reads.len == 0
    check (lineUser("hi", "human") & linesCall("ls")).parseTurn.calls[0].path == ""


  test "prompt reads no notice of harness, which opens with tag, as message of Architect":
    # End of background task arrives as prompt that holds `<status>completed</status>`.
    #   Its word `status` would name `/triage` on each such notice.
    const notice = "<task-notification>\n<task-id>b1</task-id>\n<status>completed</status>\n" &
      "<summary>Background command \"Wait for the run\" completed</summary>\n</task-notification>"
    check contextPrompt(notice).len == 0
    check contextPrompt("  \n<system-reminder>\nPR merged; update the list\n</system-reminder>")
      .len == 0
    check "/triage" in contextPrompt("status <- this one")  # message that opens with words


  test "call about to run is held as stop holds it, and refused before it runs (#1501)":
    # Hook `agent` runs rule of stop before call, so miss that transcript shows never runs.
    #   Claude Code 2.1.352 writes no entry of call before its hook runs, so `checkAgent` adds one.
    let
      asked = lineUser("Build the check.", "human")
      read = lineSaid("Read.")
      wake = lineUser("<task-notification>timer</task-notification>", "task-notification")
      started = lineSaid("Started.")
      input = %*{"subagent_type": "builder", "description": "Build it", "prompt": "Do it."}

    # Verdict before call is verdict of stop after it, for each layout stop holds above.
    #   Stop names each call of turn, so law reads its finding of call under test alone.
    #   Help names way out, and it alone stands apart.
    #   Each layout runs again with id in each message, as harness writes it, since turn ends by id.
    const count_refused = 28  # layouts that refuse, of 72, so law is no pass alone
    let prefixes = [
      asked & lineSaid(PREDICTION) & wake,  # block of turn before
      asked & read & wake,  # no block
      asked & read & wake & lineSaid(PREDICTION, "tool_use"),  # block in turn of call
      asked & read & wake & lineThought(),  # thinking alone before call
      asked & lineSaid(predicting("reviewer")) & wake,  # block of other kind
      asked & lineSaid(PREDICTION) & wake & linesAgent("builder", "First"),  # block taken
      asked & lineSaid(PREDICTION) & wake & lineSaid("Waiting.") & wake,  # block two turns back
      asked & linesAgent("web-fetch") & lineSaid(PREDICTION) & wake,  # block in turn of web-fetch
      asked & lineSaid(PREDICTION) & wake & linesAgent("reviewer", "Review it"),  # other unserved
    ]
    var refused = 0
    for has_ids in [false, true]:
      for prefix in prefixes:
        for kind in ["builder", "reviewer", "critic", "general-purpose"]:
          let
            call = %*{"subagent_type": kind, "description": "Build it", "prompt": "Do it."}
            ran = prefix & linesAgent(kind, "Build it", "toolu_next") & started
            before = checkAgent(if has_ids: prefix.withIds else: prefix, "toolu_next", call, KINDS)
            after = (if has_ids: ran.withIds else: ran).parseTurn.subagents.checkBlocks(KINDS)
              .filterIt("call `Build it`" in it.message)
          check before.mapIt(it.message) == after.mapIt(it.message)
          check before.allIt(it.help == HELP_AGENT)
          if before.len > 0: inc refused
    check refused == count_refused

    # Refusal names call as stop does, and its line ends with way out.
    #   Way out names timer, since turn that ends with block wakes on nothing else (GUIDE.md).
    check checkAgent(asked & lineSaid(PREDICTION) & wake, "toolu_next", input, KINDS).len == 0
    check checkAgent(asked & read & wake, "toolu_next", input, KINDS).messages ==
      @[refusalCall("builder", "Build it") & "; help: start short background timer, end turn " &
        "that starts no subagent with block as its last message, then call again when timer " &
        "wakes next turn"]

    # Block at end of turn that started other subagent serves no call, and next turn gives way out.
    #   Help named that very turn once, and delegate who followed it was refused again (#2010).
    let busy = asked & linesAgent("reviewer", "Review it") & lineSaid(PREDICTION) & wake
    check checkAgent(busy, "toolu_next", input, KINDS).len == 1
    check checkAgent(busy & lineSaid(PREDICTION) & wake, "toolu_next", input, KINDS).len == 0

    # Transcript that holds call already keeps it, so call takes one block and no second.
    check checkAgent(asked & lineSaid(PREDICTION) & wake & lineAgent("builder", "Build it",
      "toolu_next"), "toolu_next", input, KINDS).len == 0

    # Call with no id passes, as stop holds it after it ran.
    check checkAgent(asked & read & wake, "", input, KINDS).len == 0

    # Refused call drops out at stop, so block that turn ends with serves call of next turn.
    let ended = asked & read & wake & linesRefused("builder", "Build it") & lineSaid(PREDICTION)
    check blocksHeld(ended).len == 0
    check checkAgent(ended & wake, "toolu_next", input, KINDS).len == 0
    check blocksHeld(ended & wake & linesAgent("builder", "Build it", "toolu_next") & started)
      .len == 0


  test "refusal of blocks takes part of its own after diff and queue, and asks no diff (#962)":
    # Ruling 6979936148: reply names missing prediction as miss, and no block follows call.
    let
      blocks = @[finding("", 0, "Call of `builder`.")]
      alone = reasonStop([], [], blocks = blocks)
      every = reasonStop(
        checkEndTurnUnclosed("Pushed.\n", true), checkSignoffRead(PLAIN, []), has_signoff = true,
        blocks = blocks,
      )
    check alone.splitLines ==
      @[LINE_BLOCKS, "message=\"call of `builder`\"", LINE_OWED]  # line form
    check "Reply with a diff" notin alone and "write no block for it" in alone
    check every.startsWith("Close this turn") and every.find("Read queue") < every.find(LINE_BLOCKS)
    check every.splitLines[^1] == LINE_SIGNOFF

    # Refusal asks for missing reflection now.
    #   It asks to write again each row that quotes no whole claim of block, as D5 b of #969 asks.
    let reason = reasonStop([], [], blocks = @[finding("", 0, "Report of critic.")])
    check "Write each missing reflection now" in reason
    check "fix each row that quotes no whole claim of block that call took" in reason


  test "post and sign-off pass word that glossary of project of branch defines (#1149)":
    # Ruling of #1149: `Mend` of glossary of `dance_ontology` stays in its posts and sign-offs.
    #   Every other post takes finding on that word.
    const
      tool = "mcp__github__add_issue_comment"
      body = ROLE & "\n\nThe mend of card C01 waits.\n"
    let signed = SIGNOFF.replace("The gap list is done.", "The gap list and its mends are done.")
    for found in [checkBody(tool, BRANCH, "", body, [], false),
        checkEndTurn(signed, BRANCH, is_writing = true)]:
      check found.anyIt(it.rule == "koch.approved-word")
    check checkBody(tool, BRANCH, "", body, [], false, terms = ["mend"]).allIt(
      it.rule != "koch.approved-word")
    check checkEndTurn(signed, BRANCH, is_writing = true, terms = ["mend"]).allIt(
      it.rule != "koch.approved-word")

    # Terms come from glossary of project branch names, joined to those of root glossary.
    let root = createTempDir("delegations_", "_terms")
    defer: removeDir(root)
    const project = "contributor/sincopa/dance_ontology"
    createDir(root / project)
    writeFile(root / "GLOSSARY.md", "# r\n\nAbout.\n\n## Standards\n\n## Language\n\n" &
      "**Architect**:\nThe person.\n")
    writeFile(root / project / "GLOSSARY.md", "# d\n\nAbout.\n\n## Standards\n\n" &
      "## Language\n\n**Mend**:\nA ruling.\n")
    check termsBranch(root, project & "/swans") == @["architect", "mend"]
    check termsBranch(root, "curator/words") == @["architect"]
    check termsBranch(root, "contributor/ronri/pga_benchmark/gap-list") == @["architect"]
    check termsBranch(root, "") == @["architect"]  # detached checkout of root curator



if DIRECTORY_KOCH.len > 0: removeDir(DIRECTORY_KOCH)
