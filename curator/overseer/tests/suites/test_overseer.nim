## Replicate umbrella: whole static audit over fixture tree, and stamp derivation.

{.experimental: "strictFuncs".}

import std/[algorithm, os, sequtils, strutils, tempfiles, unittest]
import ../../../knoller/src/knoller
import ../../src/[domains, findings, kinds, layout, overseer, prose_own, provenance, toolchain]
import ./fixtures


const  #  Hold least that broken tree reports, so that law over it is no empty one.
  RULES_ACROSS = [
    "koch.cited-test",
    "koch.duplicate-paragraph",
    "koch.root-standard",
    "koch.subcommand-mention",
    "fixed-wait",
  ]
    ## List rules of checks that read other files, or that ask for file apart from main loop.
  RULES_FILE = ["trailing-whitespace", "name-case", "fixed-wait"]
    ## List one rule of each part of check of one file, which report keeps apart.
  FLOOR_FINDINGS = 60  ## Count findings of broken tree at least, over all its files.


func pruned(named: string): string =
  ## Render record whose `Pruned` row names commit by its first eight digits.
  textProvenance("y").replace("| Review |", "| Pruned | " & named[0..7] & " |\n| Review |")



suite "Audit":
  test "good tree is clean under every static check":
    check treeGood().auditTree.len == 0  # layout, form, prose, provenance, glossary


  test "pass for one file gives findings that whole pass gives at that file, for each file":
    # Domain: each file of good tree, once every file breaks its form.
    #   Each glossary defines `utilize` and lists `JSON`, which each other file then uses.
    #   `koch.nim` dispatches one subcommand, and each file names other one and waits fixed time.
    #   Each record cites test that stands, and one that does not.
    #   So check of one file reports, and each check that reads other files reports too.
    const glossary = "# Fixture\n\nWords.\n\n## Standards\n\n- **ZQ**, own: `JSON`.\n\n" &
      "## Language\n\n**Utilize**:\nOne thing.\n"
    var broken: Tree
    for e in treeGood():
      let
        added =
          if e.path.endsWith(".nim"):
            "let xyzzy_qwe = 1\nfunc toJSON() = discard\nsleep(100)\n# Run `koch claims`.\n"
          else:
            "\n" & "Two files hold this same sentence. ".repeat(12) & "\n\nWe utilize it.\n\n" &
              "Run `koch claims`.\n\nVerified by `tall.nim`.\n\nVerified by `tgone.nim`.\n"
        spoilt = e.content.replace("## Section", "## Other") & "\n# The comment. The end \t \n" &
          "# See IX.99.\n" & added
      broken.add entry(
        e.path,
        if e.path.endsWith("GLOSSARY.md"): glossary
        elif e.path == "koch.nim": spoilt & "case options.command\nof \"check\": discard\nelse:\n"
        else: spoilt,
      )

    # Hold that tree breaks rule of each check that reads other files.
    let
      whole = broken.auditTree
      rules = whole.mapIt(it.rule).deduplicate
    checkpoint rules.join(", ")
    for rule in RULES_ACROSS: check rule in rules
    for absent in ["utilize", "toJSON", "tall.nim"]:
      check not whole.anyIt("got `" & absent & "`" in it.message)

    # Hold findings of each file, in their order.
    var count = 0
    for e in broken:
      let found = broken.auditTree(only = e.path)
      check found.mapIt(it.brief) == whole.filterIt(it.path == e.path).mapIt(it.brief)
      count += found.len
    check count >= FLOOR_FINDINGS

    # Hold order of parts and of files, since cores answer files in any order (#1953).
    let paths = broken.mapIt(it.path)
    var last = -1  # Place in report where part before closes.
    for rule in RULES_FILE:
      let
        places = toSeq(0..whole.high).filterIt(whole[it].rule == rule)
        files = places.mapIt(paths.find(whole[it].path))
      checkpoint rule & " " & $files
      check files.deduplicate.len > 1 and files.isSorted
      check places[0] > last  # each part stands after one before it
      last = places[^1]


  test "print file meets its own terms alone, and no check of text (#2123)":
    let
      path = DIRECTORIES_GOOD[0] & "/prints/housing.3mf"
      tree = treeGood() & @[Entry(path: path, kind: path.classify, size: 1)]
    check tree.auditTree.mapIt((it.path, it.rule)) ==
      @[(path, "koch.print-program"), (path, "koch.print-suite")]


  test "rules stamp derives from tree contents in RULES order":
    check treeGood().stampRules == stamp(TEXT_RULES)  # same digest as fixture, process left out
    check treeGood().without("STYLE.md").stampRules ==
      stamp([TEXT_RULES[0], "", TEXT_RULES[2], TEXT_RULES[3], TEXT_RULES[4]])  # missing is empty


  test "one change to stamped text goes stale in every project":
    let
      changed = treeGood().replaced("CONTRIBUTOR.md", TEXT_RULES[2] & "More.\n" & TEXT_PROCESS[2])
      stale = changed.auditTree.filterIt("stale" in it.brief)
    check stale.mapIt(it.path).sorted == DIRECTORIES_GOOD.mapIt(it & "/PROVENANCE.md").sorted
    let curator_only = changed.replaced("CURATOR.md", TEXT_CURATOR.replace("Duties.", "Changed."))
    check curator_only.auditTree.len == stale.len  # CURATOR.md is not stamped


  test "edit of section of process moves no Rules row (D1 d of #843)":
    # Case as found: edit of `GUIDE.md`, Output contract, as of sign-off.
    #   It stamped every project again and bound none of them.
    let
      good = treeGood()
      guide = TEXT_RULES[4] & TEXT_PROCESS[4]
      signoff = good.replaced("GUIDE.md", guide.replace("Sign off.", "Sign off, then stop."))
    check signoff.stampRules == good.stampRules  # Output contract is process
    check signoff.auditTree.len == 0  # no Rules row goes stale
    # Domain: each section of process of both documents, and one heading quoted in fence.
    for (path, k, text) in [
      ("CONTRIBUTOR.md", 2, "Read."), ("CONTRIBUTOR.md", 2, "Begin."),
      ("CONTRIBUTOR.md", 2, "Carry."), ("CONTRIBUTOR.md", 2, "Branch."),
      ("CONTRIBUTOR.md", 2, "Check."), ("GUIDE.md", 4, "Wait."), ("GUIDE.md", 4, "Hand off."),
      ("GUIDE.md", 4, "Build."),
    ]:
      let edited = TEXT_RULES[k] & TEXT_PROCESS[k].replace(text, text & " Then more.")
      check edited != TEXT_RULES[k] & TEXT_PROCESS[k]  # text stands in fixture, so edit lands
      check good.replaced(path, edited).stampRules == good.stampRules
    let
      quoted = "Sign off.\n\n```md\n## Sign-off\n```\n\nThen stop.\n"
      fenced = TEXT_RULES[4] & TEXT_PROCESS[4].replace("Sign off.\n", quoted)
    check good.replaced("GUIDE.md", fenced).stampRules == good.stampRules  # example opens none
    check good.replaced("GUIDE.md", fenced.replace("Then stop.", "Then rest.")).stampRules ==
      good.stampRules  # text past fence is still Output contract
    let crlf = good.replaced("GUIDE.md", guide.replace("\n", "\r\n"))
    check crlf.stampRules == good.stampRules  # CRLF checkout stamps same
    check crlf.auditTree.allIt("Section of process" notin it.brief)  # and finds each heading


  test "edit of article moves every Rules row (D1 a of #1188)":
    # Case as found: Article XII stood in `SECTIONS_PROCESS`, so its edit moved no stamp and bound
    #   no project.
    let
      good = treeGood()
      constitution = TEXT_RULES[0] & TEXT_PROCESS[0]
      edited = good.replaced("CONSTITUTION.md", constitution.replace("Weigh.", "Weigh twice."))
    check "## Article XII" in constitution  # fixture keeps article as found
    check edited.stampRules != good.stampRules  # article is stamped
    check edited.auditTree.countIt("stale" in it.brief) ==
      DIRECTORIES_GOOD.len  # every project goes stale
    # Domain: every article; static assertion holds it at build, and this line before fix.
    check SECTIONS_PROCESS.allIt(not it[1].startsWith("## Article "))


  test "opening, section of content and heading list does not name stay stamped":
    # New or renamed heading stays stamped until list names it, so list fails closed.
    #   Mixed section, as Boundaries or Glossary process, is no row of it.
    let
      good = treeGood()
      guide = TEXT_RULES[4] & TEXT_PROCESS[4]
      mixed = good.replaced("GUIDE.md", guide & "## Glossary process\n\nFormat.\n")
    check good.replaced("GUIDE.md", guide.replace("Steps.", "More steps.")).stampRules !=
      good.stampRules  # opening
    check mixed.stampRules != good.stampRules  # new heading
    check mixed.replaced("GUIDE.md", guide & "## Glossary process\n\nFormat, then rules.\n")
      .stampRules != mixed.stampRules  # mixed section
    let longer = guide.replace("## Output contract", "## Output contract notes")
    check good.replaced("GUIDE.md", longer).stampRules != good.stampRules  # heading read whole


  test "word that glossary of project defines passes in that project alone (#1149)":
    # Ruling of #1149: audit reads terms of glossary of each project.
    #   So term passes in its records, and same word takes finding in record of any other project.
    #   Case found by review of #1150: no suite held that audit hands terms to check.
    let
      good = treeGood()
      glossary = DIRECTORY_ALPHA & "/GLOSSARY.md"
      termed = good.replaced(glossary, TEXT_GLOSSARY & "\n**Mend**:\nA ruling on a card.\n")
      line = "# Project\n\nPurpose.\n\nEach card takes a mend.\n"
    for (tree, path, count) in [(termed, DIRECTORY_ALPHA & "/README.md", 0),
        (good, DIRECTORY_ALPHA & "/README.md", 1), (termed, DIRECTORY_OVERSEER & "/README.md", 1)]:
      let found = tree.replaced(path, line).auditTree
      check found.countIt(it.rule == "koch.approved-word" and it.path == path) == count
      check found.allIt(it.rule == "koch.approved-word")


  test "listed heading its document lacks is finding, so list cannot rot":
    let
      good = treeGood()
      renamed = TEXT_RULES[4] & TEXT_PROCESS[4].replace("## Output contract", "## Output contracts")
      found = good.replaced("GUIDE.md", renamed).auditTree.filterIt(it.path == "GUIDE.md")
    check found.len == 1 and found[0].brief.endsWith(
      "got `## Output contract`; help: restore its heading, or rename or drop its row of " &
        "`SECTIONS_PROCESS` in `provenance.nim`",
    )
    check found.anyIt(it.rule == "koch.process-section")
    check found.len == 1 and found[0].line == 0  # whole document
    check good.without("GUIDE.md").auditTree.anyIt(it.path == "GUIDE.md" and it.brief.endsWith(
      "got `## Output contract`; help: restore its heading, or rename or drop its row of " &
        "`SECTIONS_PROCESS` in `provenance.nim`",
    ))


  test "citation of section its document lacks reaches umbrella, at its line (duty 1)":
    # Case as found: comment of `koch.nim` cited heading of guide that rename left behind.
    let
      good = treeGood()
      cited = "## Drive checks (GUIDE.md, Work for subagents).\n\n" & STRICT_FUNCS & "\n\ndiscard\n"
      stale = cited.replace("Work for subagents", "Independent changes")
    check good.replaced("koch.nim", cited).auditTree.len == 0  # guide of fixture holds it
    let found = good.replaced("koch.nim", stale).auditTree
    check found.len == 1 and found[0].path == "koch.nim" and found[0].line == 1  # duty 1
    check found.len == 1 and found[0].brief.endsWith(
      "got `Independent changes`; help: cite heading or bold rule it holds, or quote its text",
    )
    check found.anyIt(it.rule == "koch.cited-section")


  test "lock that lacks required commit, and gate that lacks job, reach umbrella (#1549)":
    let
      nimble = DIRECTORY_ALPHA & "/alpha.nimble"
      required = TEXT_NIMBLE & "requires \"replications#" & COMMIT & "\"\n"
      locked = treeGood().replaced(nimble, required)
        .with(entry(DIRECTORY_ALPHA & "/atlas.lock", TEXT_LOCK))
      check_yml = ".github/workflows/check.yml"
      gated = treeGood().replaced(check_yml, TEXT_WORKFLOW & "\njobs:\n  test:\n    needs: x\n")
    check locked.auditTree.filterIt(it.rule == "koch.lock-commit").mapIt(it.path) == @[nimble]
    check gated.auditTree.filterIt(it.rule == "koch.workflow-gate").mapIt(it.path) == @[check_yml]


  test "job with no limit of time reaches umbrella":
    let
      path = ".github/workflows/other.yml"
      tree = treeGood().with(entry(path, "jobs:\n  a:\n    runs-on: x\n"))
    check tree.auditTree.filterIt(it.rule == "koch.job-limit").mapIt((it.path, it.line)) ==
      @[(path, 2)]


  test "action by tag, in workflow and in action of this tree, reaches umbrella (#1525)":
    let
      paths = @[".github/actions/x/action.yml", ".github/workflows/other.yml"]
      tree = treeGood().with(paths.mapIt(entry(it, "steps:\n  - uses: a/b@v2\n")))
    check tree.auditTree.filterIt(it.rule == "koch.action-commit").mapIt(it.path).sorted == paths


  test "weekly workflow on day of its own reaches umbrella (#1697)":
    let
      path = ".github/workflows/other.yml"
      tree = treeGood().with(entry(path, "on:\n  schedule:\n    - cron: '0 6 * * 1'\n"))
    check tree.auditTree.filterIt(it.rule == "koch.weekly-day").mapIt((it.path, it.line)) ==
      @[(path, 3)]


  test "import by path into other project, and package of script, reach umbrella (D1 of #927)":
    let
      head = "## Read parser.\n\n" & STRICT_FUNCS & "\n\n"
      tree = treeGood().with(
        entry(
          DIRECTORY_ALPHA & "/src/alpha.nim",
          head & "import ../../../bangu/lojban_parser/src/lojban_parser\n",
        ),
        entry(DIRECTORY_ALPHA & "/tools/build.nim", head & "import knoller\n"),
      )
      found = tree.auditTree
    check found.filterIt("stays inside its project" in it.brief).mapIt((it.path, it.line)) ==
      @[(DIRECTORY_ALPHA & "/src/alpha.nim", 5)]
    check found.filterIt("build script imports no package" in it.brief).mapIt((it.path, it.line)) ==
      @[(DIRECTORY_ALPHA & "/tools/build.nim", 5)]


  test "top-level glossary shape reaches umbrella":
    let termless =
      treeGood().replaced("GLOSSARY.md", "# delegations\n\nWords.\n\n## Standards\n\n## Language\n")
    check termless.auditTree.len == 0  # zero terms pass, since terms wait on agreement
    let undefined = treeGood().replaced(
      "GLOSSARY.md",
      "# delegations\n\nWords.\n\n## Standards\n\n## Language\n\n**Stamp**:\n",
    )
    check undefined.auditTree.mapIt(it.path) == @["GLOSSARY.md"]  # shape checked at root
    check "lacks definition" in undefined.auditTree[0].brief  # same check projects get
    check undefined.auditTree.anyIt(it.rule == "koch.glossary-form")


  test "idioms of any Nim code reach scripts and packages, and module's rules stay on modules":
    # Case held: `auditTree` ran `checkIdioms` on `Kind.Nim` alone (`overseer.nim`).
    #   So `.nims` and `.nimble` took none of it (#557).
    #   Domain is each kind of Nim, each reporting idioms that read any Nim code.
    #     Each reports `strictFuncs` too, which STYLE.md §2 asks of module, reported nowhere else.
    let
      breach = "{.push inline.}\nproc f() = discard\n{.pop.}\nproc g(): int =\n  return result\n"
      found = @[
        "`{.push.}` stands only over foreign bindings, which `{.pop.}` closes (STYLE.md §2); " &
          "got `{.push inline.}`; help: write each pragma on its declaration, and remove " &
          "`{.push.}` and `{.pop.}`",
        "bare `return` exits early with `result`, and routine ends on value itself (STYLE.md " &
          "§5); got `return result`; help: write `return` alone to exit early, or end the " &
          "routine on its value",
      ]
      nimble = DIRECTORY_ALPHA & "/alpha.nimble"
    for (tree, path) in [
      (treeGood().with(entry(DIRECTORY_ALPHA & "/src/a.nim", STRICT_FUNCS & "\n\n" & breach)),
        DIRECTORY_ALPHA & "/src/a.nim"),
      (treeGood().with(entry(DIRECTORY_ALPHA & "/config.nims", breach)),
        DIRECTORY_ALPHA & "/config.nims"),
      (treeGood().replaced(nimble, TEXT_NIMBLE & breach), nimble),
    ]:
      check tree.auditTree.filterIt(it.path == path).mapIt(it.brief).sorted == found.sorted
    let script = treeGood().with(entry(DIRECTORY_ALPHA & "/tests/helpers.nims", "echo x\n"))
    check script.auditTree.mapIt(it.brief) == @[
      "test leaves no debug output (VIII.5); got `echo x`; help: label the output, or print it " &
        "only under a condition that fails",
    ]  # test rules of any Nim code read script under `tests/` too


  test "acronym check reads glossary of root and of project, in each kind of Nim":
    # Domain: acronym root glossary lists, acronym project glossary lists, and acronym neither
    #     lists.
    #   Each stands in module, script and package.
    #   V.9 is overseer's, since knoller reads no glossary.
    let
      heading = "## Standards\n"
      root = TEXT_GLOSSARY.replace(heading, heading & "\n- **Acronyms**, Architect: `JSON`.\n")
      project = TEXT_GLOSSARY.replace(heading, heading & "\n- **Graphics**, Khronos: `GL`.\n")
      source = "func toJSON*() = discard\nfunc toGL*() = discard\nfunc toXML*() = discard\n"
      module = DIRECTORY_ALPHA & "/src/a.nim"
      script = DIRECTORY_ALPHA & "/config.nims"
      nimble = DIRECTORY_ALPHA & "/alpha.nimble"
      listed = treeGood().replaced("GLOSSARY.md", root).replaced(
        DIRECTORY_ALPHA & "/GLOSSARY.md",
        project,
      )
    for (tree, path) in [
      (listed.with(entry(module, STRICT_FUNCS & "\n\n" & source)), module),
      (listed.with(entry(script, source)), script),
      (listed.replaced(nimble, TEXT_NIMBLE & source), nimble),
    ]:
      check tree.auditTree.mapIt((it.path, it.brief)) == @[(
        path,
        "acronym stays only where glossary lists it (V.9); got `XML` in `toXML`; help: propose " &
          "it with /propose-term, or spell it out",
      )]
    let unlisted = treeGood().with(entry(module, STRICT_FUNCS & "\n\n" & source))
    check unlisted.auditTree.mapIt(it.brief).filterIt("acronym" in it).len == 3  # none listed
    check unlisted.auditTree.anyIt(it.rule == "koch.acronym")


  test "form and prose findings reach umbrella":
    let messy =
      treeGood() & @[entry(DIRECTORY_ALPHA & "/src/x.nim", "# the trap \n\n" & STRICT_FUNCS & "\n")]
    check messy.auditTree.mapIt(it.brief) == @[
      "line ends with whitespace (VIII.5); help: remove the whitespace at the end of " &
        "the line",
      "comment holds article (VI.5); got `the`; help: drop each article from the " &
        "comment",
    ]  # both checks ran


  test "records of project keeping its own prose take no rule of English, and every other check":
    # Case: records of `lojban_parser` move to lojban, by ruling `D4 a` of #818.
    #   Domain:
    #     Its README.
    #     Record lacking header table, and record lacking field read by name.
    #     Glossary lacking heading read by name.
    #     Same README in project list leaves out.
    let readme = "# Project\n\n" & PROSE_LOJBAN
    check treeGood().replaced(DIRECTORY_PARSER & "/README.md", readme).auditTree.len == 0
    check treeGood().replaced(DIRECTORY_ALPHA & "/README.md", readme).auditTree.mapIt(
      it.brief,
    ) == @[
      "sentence must hold at most 25 words (ASD-STE100); got " &
        "`mi klama le zarci .i do klama le ...`; help: split it",
    ]  # project list leaves out
    let unreviewed = textProvenance(stamp(TEXT_RULES)).replace("| Review | **Unreviewed.** |\n", "")
    for (file, content, message) in [
      ("PROVENANCE.md", "# Provenance\n\n" & PROSE_LOJBAN,
        "header table `| Field | Value |` missing or empty"),
      ("PROVENANCE.md", unreviewed & "\n" & PROSE_LOJBAN, "header lacks field; got `Review`"),
      ("GLOSSARY.md", "# Project\n\n" & PROSE_LOJBAN & "\n## Standards\n",
        "glossary lacks `## Language` heading"),
    ]:
      let tree = treeGood().replaced(DIRECTORY_PARSER & "/" & file, content)
      check tree.auditTree.mapIt(it.brief) == @[message]  # read by name, whatever language


  test "comments of project keeping its own prose take no rule of articles, and every other check":
    # Case: `a` of lojban joins two names as `or`, so comment of `lojban_parser` reads as one
    #   holding article. Domain: its source, and same source in project list leaves out.
    let source = "# la .alis. a la .bob. cu klama \n\n" & STRICT_FUNCS & "\n"
    check (treeGood() & @[entry(DIRECTORY_PARSER & "/src/a.nim", source)]).auditTree.mapIt(
      it.brief,
    ) == @["line ends with whitespace (VIII.5); help: remove the whitespace at the end of " &
        "the line"]  # form still reads it
    check (treeGood() & @[entry(DIRECTORY_ALPHA & "/src/a.nim", source)]).auditTree.mapIt(
      it.brief,
    ) == @["line ends with whitespace (VIII.5); help: remove the whitespace at the end of " &
        "the line", "comment holds article (VI.5); got `a`; help: drop each article from the " &
        "comment"]


  test "entry of list of own prose whose project tree lacks is finding of umbrella, at list":
    # Case: listed project moves or goes, and its entry stays.
    #   So exception names no project and nothing says so.
    #   Domain: listed project gone whole, and present.
    #     Gone project names no suite besides.
    #     Entry demanding suite tree lacks is `checkProjectsProseOwn`'s case.
    let gone = treeGood().filterIt(not it.path.startsWith(DIRECTORY_PARSER & "/"))
    check gone.auditTree.mapIt((it.path, it.brief)) == @[(
      PATH_PROSE_OWN,
      "project keeping its own prose (VI.5, VI.8) is one tree holds; got `" & DIRECTORY_PARSER &
        "`; help: remove its entry, or name project where it moved",
    )]
    check treeGood().auditTree.len == 0  # present


  test "Pruned row reads history of record across move":
    # Case held: `findingsPruned` read `git log -- <path>` without `--follow`.
    #   So move of `rga_visualiser` to `pga_visualiser` lost commits of old path.
    #     True row naming `70ced35e` was finding (#631).
    #   Domain: commit before move, move itself, edit after it, and commit that never touched
    #       record.
    let
      root = repoTemp()
      after = CONTRIBUTOR & "/ronri/beta/PROVENANCE.md"
    defer: removeDir(root)
    root.writeInto(DIRECTORY_ALPHA & "/PROVENANCE.md", textProvenance("x"))
    discard root.git("add -A")
    discard root.git("commit -q -m 'docs(alpha): open record'")
    let opened = root.git("rev-parse HEAD").strip
    root.writeInto("README.md", "# r\n")
    discard root.git("add -A")
    discard root.git("commit -q -m 'docs(curator): add readme'")
    let elsewhere = root.git("rev-parse HEAD").strip
    discard root.git("mv " & DIRECTORY_ALPHA & " " & CONTRIBUTOR & "/ronri/beta")
    discard root.git("commit -q -m 'chore(curator): move alpha to beta'")
    let moved = root.git("rev-parse HEAD").strip
    root.writeInto(after, textProvenance("y"))
    discard root.git("commit -q -am 'docs(beta): change stamp'")
    let edited = root.git("rev-parse HEAD").strip
    for named in [opened, moved, edited]:
      check findingsPruned(root, @[entry(after, pruned(named))]).len == 0  # record touched
    check findingsPruned(root, @[entry(after, pruned(elsewhere))]).mapIt(it.brief) == @[
      "`Pruned` must name commit that touched this record; got `" & elsewhere[0..7] & "`",
    ]  # commit beside record still finding
    check findingsPruned(root, @[entry(after, pruned(elsewhere))])
      .anyIt(it.rule == "koch.pruned-row")


  test "Pruned row names merge commit that log of renames drops":
    # Case held: `git log --follow` dropped merge commit `de53b987`, which `Pruned` row of
    #     `pga_benchmark` names.
    #   It dropped it once branch of move merged `main`, so true row was finding (#631).
    #   Domain: merge that changed record on both sides, and commit of each side.
    let
      root = repoTemp()
      path = DIRECTORY_ALPHA & "/PROVENANCE.md"
    defer: removeDir(root)
    root.writeInto(path, textProvenance("x") & "\nOne.\n\nTwo.\n\nThree.\n")
    discard root.git("add -A")
    discard root.git("commit -q -m 'docs(alpha): open record'")
    discard root.git("checkout -q -b side")
    root.writeInto(path, readFile(root / path).replace("One.", "Uno."))
    discard root.git("commit -q -am 'docs(alpha): change first'")
    let side = root.git("rev-parse HEAD").strip
    discard root.git("checkout -q main")
    root.writeInto(path, readFile(root / path).replace("Three.", "Tres."))
    discard root.git("commit -q -am 'docs(alpha): change third'")
    let main_side = root.git("rev-parse HEAD").strip
    discard root.git("merge -q --no-ff --no-edit side")
    let merged = root.git("rev-parse HEAD").strip
    for named in [side, main_side, merged]:
      check findingsPruned(root, @[entry(path, pruned(named))]).len == 0  # record touched


  test "Pruned row naming commit shallow clone cannot reach is unread, and never finding":
    # Case held (#1273): clone of 858 commits lacked `4bcc5eecf`, which `Pruned` row of
    #     `pga_visualiser` names.
    #   So true row was finding.
    #   Domain:
    #     True and wrong row beyond depth.
    #     True and wrong row within it.
    #     Same rows in whole history.
    let
      root = repoTemp()
      shallow = createTempDir("delegations_", "_shallow")
      path = DIRECTORY_ALPHA & "/PROVENANCE.md"
    defer:
      removeDir(root)
      removeDir(shallow)
    root.writeInto(path, textProvenance("x"))
    discard root.git("add -A")
    discard root.git("commit -q -m 'docs(alpha): open record'")
    let opened = root.git("rev-parse HEAD").strip
    root.writeInto("README.md", "# r\n")
    discard root.git("add -A")
    discard root.git("commit -q -m 'docs(curator): add readme'")
    let elsewhere = root.git("rev-parse HEAD").strip
    root.writeInto(path, textProvenance("y"))
    discard root.git("commit -q -am 'docs(alpha): change stamp'")
    let edited = root.git("rev-parse HEAD").strip
    root.writeInto("README.md", "# s\n")
    discard root.git("commit -q -am 'docs(curator): change readme'")
    let latest = root.git("rev-parse HEAD").strip
    discard shallow.git("clone -q --depth 2 file://" & root & " .")
    for named in [opened, elsewhere]:
      var unread: seq[RowUnread]
      check findingsPruned(shallow, @[entry(path, pruned(named))], "origin/main", unread).len == 0
      check unread == @[(path: path, named: named[0..7])]  # beyond depth, true or wrong
    var unread: seq[RowUnread]
    check findingsPruned(shallow, @[entry(path, pruned(edited))], "origin/main", unread).len == 0
    check findingsPruned(shallow, @[entry(path, pruned(latest))], "origin/main", unread).len == 1
    check unread.len == 0  # within depth, read
    check findingsPruned(root, @[entry(path, pruned(opened))], "origin/main", unread).len == 0
    check findingsPruned(root, @[entry(path, pruned(elsewhere))], "origin/main", unread).len == 1
    check unread.len == 0  # whole history, read


  test "Pruned row whose bound of base shallow clone cannot reach is unread, and never finding":
    # Case held (#1273): commit of row of base, fetched alone, stood past cut of clone.
    #   So walk of chain read that commit as no ancestor, and true row was finding.
    #   Domain: base row git lacks, and same row fetched past cut.
    let
      root = repoTemp()
      shallow = createTempDir("delegations_", "_shallow")
      path = DIRECTORY_ALPHA & "/PROVENANCE.md"
    defer:
      removeDir(root)
      removeDir(shallow)
    root.writeInto(path, textProvenance("x"))
    discard root.git("add -A")
    discard root.git("commit -q -m 'docs(alpha): open record'")
    root.writeInto(path, textProvenance("y"))
    discard root.git("commit -q -am 'docs(alpha): change stamp'")
    let named_base = root.git("rev-parse HEAD").strip
    discard root.git("tag base " & named_base)
    root.writeInto(path, pruned(named_base))
    discard root.git("commit -q -am 'docs(alpha): prune record'")
    let head_main = root.git("rev-parse HEAD").strip
    discard root.git("checkout -q -b side")
    root.writeInto(path, pruned(head_main))
    discard root.git("commit -q -am 'docs(alpha): prune record again'")
    root.writeInto("README.md", "# r\n")
    discard root.git("add -A")
    discard root.git("commit -q -m 'docs(curator): add readme'")
    discard shallow.git("clone -q --depth 3 -b side file://" & root & " .")
    discard shallow.git("fetch -q --depth 1 origin main:refs/remotes/origin/main")
    let tree = @[entry(path, pruned(head_main))]
    var unread: seq[RowUnread]
    check findingsPruned(shallow, tree, "origin/main", unread).len == 0  # base row git lacks
    discard shallow.git("fetch -q --depth 1 origin tag base")
    check findingsPruned(shallow, tree, "origin/main", unread).len == 0  # base row past cut
    check unread == @[(path: path, named: head_main[0..7])]
    check findingsPruned(root, tree, "main", unread).len == 0  # whole history
    check unread.len == 1


  test "Pruned row reaches each prune that row of base reaches":
    # Case held: merge of `main` into `curator/doc-period` kept row of branch.
    #   Its chain lost six lines `main` pruned.
    #   Check read only whether row's commit touched record (#1208).
    #   Domain:
    #     Commit of branch, and commit row of base names.
    #     Commit after it whose chain reaches it or skips it.
    #     Branch that lacks base, and base named in call.
    #     Base whose record holds no row.
    #     Row of base naming commit git lacks, and base git cannot read.
    let
      root = repoTemp()
      path = DIRECTORY_ALPHA & "/PROVENANCE.md"
    defer: removeDir(root)
    root.writeInto(path, textProvenance("x") & "\nOne.\n\nMid.\n\nTwo.\n")
    discard root.git("add -A")
    discard root.git("commit -q -m 'docs(alpha): open record'")
    discard root.git("update-ref refs/remotes/origin/main HEAD")
    discard root.git("checkout -q -b side")
    root.writeInto(path, readFile(root / path).replace("One.", "Uno."))
    discard root.git("commit -q -am 'docs(alpha): change first'")
    let side = root.git("rev-parse HEAD").strip
    check findingsPruned(root, @[entry(path, pruned(side))]).len == 0  # base holds no row
    discard root.git("checkout -q main")
    root.writeInto(path, readFile(root / path).replace("Two.", "Dos."))
    discard root.git("commit -q -am 'docs(alpha): change last'")
    let touched = root.git("rev-parse HEAD").strip
    root.writeInto(path, pruned(touched) & "\nOne.\n\nMid.\n")
    discard root.git("commit -q -am 'docs(alpha): prune last'")
    let after = root.git("rev-parse HEAD").strip
    discard root.git("update-ref refs/remotes/origin/main HEAD")
    discard root.git("checkout -q side")
    check findingsPruned(root, @[entry(path, pruned(side))]).len == 0  # branch lacks base
    discard root.git("merge -q --no-edit main")
    for named in [touched, after]:
      check findingsPruned(root, @[entry(path, pruned(named))]).len == 0  # chain of base kept
    root.writeInto(path, pruned(side) & "\nUno.\n\nMid.\n")
    discard root.git("commit -q -am 'docs(alpha): keep row of branch'")
    let kept = root.git("rev-parse HEAD").strip
    for named in [side, kept]:
      check findingsPruned(root, @[entry(path, pruned(named))]).mapIt(it.brief) == @[
        "`Pruned` must name `" & touched[0..7] & "`, which row of `origin/main` names, or " &
          "commit whose chain of rows reaches it; got `" & named[0..7] & "`",
      ]  # chain of base lost
    root.writeInto(path, pruned(touched) & "\nUno.\n\nMid.\n\nMore.\n")
    discard root.git("commit -q -am 'docs(alpha): take row of base'")
    let taken = root.git("rev-parse HEAD").strip
    check findingsPruned(root, @[entry(path, pruned(taken))]).len == 0  # chain reaches it
    check findingsPruned(root, @[entry(path, pruned(kept))], side).len == 0  # base named
    root.writeInto(path, pruned("f".repeat(40)) & "\nUno.\n")
    discard root.git("commit -q -am 'docs(alpha): name commit git lacks'")
    check findingsPruned(root, @[entry(path, pruned(taken))], "HEAD").len == 0  # base row lacked
    discard root.git("update-ref -d refs/remotes/origin/main")
    check findingsPruned(root, @[entry(path, pruned(side))]).len == 0  # base unread
