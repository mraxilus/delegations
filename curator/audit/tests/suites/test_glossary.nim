## Replicate glossary shape: Matt Pocock's CONTEXT.md format, checked structurally.

{.experimental: "strictFuncs".}

import std/[sequtils, strutils, unittest]
import ../../src/[findings, glossary]
import ./fixtures


func messages(source: string): seq[string] =
  ## Read finding messages of glossary text.
  checkGlossary("g", source).mapIt(it.brief)



suite "Glossary":
  test "terms read lowercase from each entry of glossary, in order (#1149)":
    const text = "# g\n\nAbout.\n\n## Standards\n\n## Language\n\n**Mend**:\nA ruling.\n" &
      "_Avoid_: repair\n\n**Font face**:\nA face.\n"
    check text.termsIn == @["mend", "font face"]
    check "# g\n\nAbout.\n".termsIn.len == 0


  test "minimal glossary passes, with or without terms":
    check messages(TEXT_GLOSSARY).len == 0  # heading, description, Standards, Language, term
    check messages("# Empty\n\nNone yet.\n\n## Standards\n\n## Language\n").len == 0  # lazy


  test "heading and both sections required, in order":
    check messages("Intro\n\n## Standards\n\n## Language\n") ==
      @["glossary must open with `# <Name>` heading"]  # heading
    check messages("# Name\n\n## Terms\n") ==
      @["glossary lacks `## Standards` heading", "glossary lacks `## Language` heading"]
    check messages("# Name\n\n## Language\n") == @["glossary lacks `## Standards` heading"]
    check messages("# Name\n\n## Language\n\n## Standards\n") ==
      @["glossary must put `## Standards` before `## Language`"]  # order


  test "standards entry names standard, owner and edition before its symbols":
    const
      head = "# N\n\n## Standards\n\n"
      tail = "\n\n## Language\n"
      good = head & "- **SI**, BIPM, 9th edition: `s` (Table 2)." & tail
    check messages(good).len == 0
    check messages(head & "- **SI**: `s`." & tail) ==
      @["standard must read `- **Name**, owner and edition: symbols`; got `- **SI**: `s`.`"]
    check messages(head & "- SI, BIPM: `s`." & tail).len == 1  # no bold name
    check messages(head & "None yet." & tail & "\n- a list\n").len == 0  # prose and list outside
    check good.standardsIn == @[(5, "SI")]  # line and name
    check (head & "Rule of\n#795.\n\n- **SI**, BIPM, 9th edition: `s`." & tail).standardsIn ==
      @[(8, "SI")]  # number wrapped to line start closes no section (#1440)
    check messages(head & "Rule of\n#795.\n\n- SI, BIPM: `s`." & tail).len == 1  # read too
    check "- **SI**, BIPM, 9th edition: `s`.".isLineStandard
    check not "- **SI** BIPM: `s`.".isLineStandard  # comma after name required
    check not "- **SI**, BIPM".isLineStandard  # colon required


  test "standard shared by projects, or repeated from root, is finding at later place":
    const
      units = "- **SI**, BIPM, 9th: `s`.\n"
      astronomy = "- **IAU**, IAU, 2015: `pc`.\n"
      root = "# delegations\n\n## Standards\n\n" & units & "\n## Language\n"
      glossary_a = "# a\n\n## Standards\n\n" & units & astronomy & "\n## Language\n"
      glossary_b = "# b\n\n## Standards\n\n" & astronomy & "\n## Language\n"
    let found = checkStandardsAcross(
      [("GLOSSARY.md", root), ("x/a/GLOSSARY.md", glossary_a), ("x/b/GLOSSARY.md", glossary_b)],
    )
    check found.mapIt((it.path, it.line)) == @[("x/a/GLOSSARY.md", 5), ("x/b/GLOSSARY.md", 5)]
    check found[0].brief.endsWith("got `SI`")  # repeated from root
    check found.anyIt(it.rule == "koch.root-standard")
    check found[1].brief.endsWith("got `IAU`, also in `x/a/GLOSSARY.md`")  # shared
    check found.allIt(it.is_propagation)  # moving standard is curator's, never held
    check checkStandardsAcross([("GLOSSARY.md", root), ("x/b/GLOSSARY.md", glossary_b)]).len == 0


  test "every term carries definition on next line":
    const head = "# N\n\n## Standards\n\n## Language\n\n"
    check messages(head & "**Order**:\n\n**Invoice**:\nA request.\n") ==
      @["term lacks definition on next line; got `Order`"]  # blank after term
    check messages(head & "**Order**:\n_Avoid_: Purchase\n") ==
      @["term lacks definition on next line; got `Order`"]  # avoid before definition
    check messages(head & "**Order**:\nA placed request.\n_Avoid_: Purchase\n")
      .len == 0  # full entry
    check messages(head & "**Order**:\n#795 defines it.\n").len == 0  # number is prose (#1440)
    check checkGlossary("g", head & "**Order**:\n")[0].line == 7  # line named


  test "term line grammar":
    check "**Order**:".isLineTerm and not "**Order**".isLineTerm  # colon required
    check not "**:".isLineTerm and not "Order:".isLineTerm  # bold and content required


  test "people words glossary avoids stay out of governed prose":
    check wordsPeopleIn("The owner merges by hand.") == @["owner"]
    check wordsPeopleIn("Sessions end; each session carries its own.") == @["Sessions", "session"]
    check wordsPeopleIn("Run `git config user.name` first.").len == 0  # code span
    check wordsPeopleIn("The Architect and the delegate.").len == 0  # agreed terms
    check wordsPeopleIn("The browser is used by many.").len == 0  # `used` is not `user`
    check wordsPeopleIn("assets, agents").len == 1  # plural read as its word
    let found = checkWordsPeople("CURATOR.md", "# T\n\nowner\n| Author | x |\n```\nbot\n```\n")
    check found.mapIt(it.line) == @[3]  # table row and fence skipped
    check found[0].brief.endsWith("got `owner`; help: write agreed term")
    check found.anyIt(it.rule == "koch.word-for-people")


  test "address of page names its words itself, so people check reads none of it (#1531)":
    # Case as found: article on shown words cites `developer.android.com`, and page of guidelines
    #     under folder `user`.
    #   Domain: target of link, target with brackets, bare address, and address between `<` and `>`.
    #     Text of link and prose around it stay read, also where link breaks off.
    for quiet in [
      "- [Android](https://developer.android.com/guide): it ships one.",
      "Read [it](https://docs.example/user/a_(owner)_b.html) first.",
      "See https://example.org/user/agents for it.",
      "See <http://example.org/bot>.",
      "[one](https://a.example/user), [two](notes/agents.md)",
    ]:
      checkpoint quiet
      check wordsPeopleIn(quiet).len == 0
    check wordsPeopleIn("[the owner](https://a.example/user) decides") == @["owner"]
    check wordsPeopleIn("[it](https://a.example/user) and the owner") == @["owner"]
    check wordsPeopleIn("See https://a.example/user, owner.") == @["owner"]
    check wordsPeopleIn("a list (the owner) and [x] (the bot)") == @["owner", "bot"]  # no link
    check wordsPeopleIn("[it](https://a.example/").len == 0  # link that line breaks
    for (line, word) in [  # word past end of address
      ("[it](notes/a.md \"what the owner reads\") is", "owner"),  # title of link is shown
      ("Broken [it](notes/a.md and the owner decides", "owner"),
      ("[it](<notes/a (the.md>) owner here", "owner"),
      ("[it](<notes/a user.md>) owner here", "owner"),
      ("[it](a\\(b) the owner", "owner"),
      ("https://a.example/x,owner says", "owner"),
    ]:
      checkpoint line
      check wordsPeopleIn(line) == @[word]


  test "import line of Claude Code names file, so people check reads no word of it":
    # Case: `CLAUDE.md` imports entry file as `@AGENTS.md` on line of its own, outside code.
    #   It does so since Claude Code loads no import in code.
    #   Check read `AGENTS` there as people word.
    #   Domain:
    #     Import line alone, and indented one.
    #     Prose beside it, and prose after it on its line.
    #     Import inside sentence, still prose.
    #     Word alone after `@`, which names no file, while path through directory does.
    check checkWordsPeople("CLAUDE.md", "# Claude Code\n\n@AGENTS.md\n").len == 0
    check checkWordsPeople("CLAUDE.md", "  @AGENTS.md\n").len == 0  # indented
    check checkWordsPeople("CLAUDE.md", "@AGENTS.md\nThe agents read it.\n").mapIt(it.line) ==
      @[2]  # prose line beside import still read
    check checkWordsPeople("CLAUDE.md", "@AGENTS.md and the agents.\n").len == 2  # line read whole
    check checkWordsPeople("CLAUDE.md", "Read @AGENTS.md first.\n").len == 1  # sentence
    check checkWordsPeople("CURATOR.md", "@agents\n").len == 1  # word alone names no file
    check checkWordsPeople("CURATOR.md", "@agents.\n").len == 1  # word closing sentence
    check checkWordsPeople("CLAUDE.md", "@notes/agents\n").len == 0  # path through directory
