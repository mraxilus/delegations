## Hold each subcommand of `commands.nim` to what its header promises.
##   I.e. what `run` prints, reports, exits with, and does to index.
##   Each is held for `tag`, `untag`, `find`, `show`, `read` and every usage error.
##   So are suggestions `tag <name> -` reads, and flag `--nif`, over each subcommand.
##   CLL covers no subcommand, so suite is `Internal:`, tests named by behaviour (Article IX.10).
##   Subcommands run through `run`, with index built in memory, and `answer` is held against it.
##   `test_tagger.nim` drives built binary for wiring to file and streams (Article IX.5).
##   Random argument lists draw subcommand, name and word from small vocabularies.
##   Vocabularies hold refused, misspelt and usage-breaking choices.
##   So every exit code is reached (Article IX.3).
##   Samples are drawn into pools allocated once, after one seeding per test, and served by
##     `served`.
##   Corpus holds no argument list of more than four arguments after subcommand.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[algorithm, options, random, sequtils, strutils, unittest]

import ricysoho

import ../../src/rictadni/[commands, english, index, nif, search, suggestions, tags]


const  #  Fix seed, sample counts, floors and fixtures of laws of subcommands.
  SEED = 1997  ## Hold seed of every random draw, year of CLL first edition.
  SAMPLES = 800  ## Count random argument lists, and random queries, each law is checked over.
  FLOOR_TAGGING = 160
    ## Bound from below argument lists done tagging; 215 of `SAMPLES` read at `SEED`.
  SUBCOMMANDS = ["tag", "untag", "find", "show", "read", "frob", "TAG"]
    ## Hold subcommands random lists draw.
  SUBCOMMANDS_TAGGING = ["tag", "untag"]  ## Hold subcommands that change index, drawn half time.
  NAMES = ["cats", "notes", "photo", "missing"]  ## Hold names random lists draw.
  NAMES_REFUSED = ["a\tb", ""]  ## Hold names usage refuses, drawn one time in eight.
  WORDS = ["datni", "vreji", "datnyvei", "datnyvreji", "mlatu"]
    ## Hold words random lists draw: tags, two spellings of one tag among them.
  WORDS_REFUSED = ["bi", "qqqqq", "file", "qwzx"]
    ## Hold words reader refuses as tag, drawn one time in eight; English and unknown among them.
  REFUSED = [
    (RefusalTag.Empty, " "),
    (RefusalTag.Letter, "qqqqq"),
    (RefusalTag.Cmavo, "bi"),
    (RefusalTag.Unlisted, "datna"),
    (RefusalTag.Rafsi, "belvreji"),
    (RefusalTag.Ambiguous, "brodyzba"),
    (RefusalTag.Hyphen, "zaizbasu"),
    (RefusalTag.Shape, "xyz"),
  ]
    ## Hold word reader refuses for each reason.
  TERMS = @WORDS & @WORDS_REFUSED & @["pixra", "gerku"]  ## Hold terms random queries draw.
  TAGS_ALICE = [
    "cukta", "nixli", "ractu", "kevna", "mlatu", "cisma", "nobli", "traji", "turni", "karda",
    "tcati", "fenki", "mapku", "junla", "senva", "lisri", "verba", "xanri", "cizra", "smacu",
    "pinxe", "citka", "banro", "pixra", "glico",
  ]
    ## Hold tags `tagger tag` gave Alice's Adventures in Wonderland in worked example of #779.


func toIndex(rows: openArray[(string, seq[string])]): Index =
  ## Build index tagging each name with each word, read as tag.
  for (name, words) in rows: result.addTags(name, words.mapIt(it.readTag.tag))


func definition(text: string): string =
  ## Read keyword and definition of gismu as `read` prints them.
  let entry = text.word.get.english
  entry.keyword & "; " & entry.definition


func indexSample(): Index =
  ## Build index of three resources: lujvo alone, gismu alone, two gismu tags.
  toIndex([("notes", @["datnyvei"]), ("photo", @["pixra"]), ("cats", @["mlatu", "datni"])])


proc argumentsRandom(): seq[string] =
  ## Draw subcommand, then zero to four arguments: name first, then words.
  ##   Tagging subcommand is drawn half time, and refused name or word one time in eight.
  ##   So subcommand done tagging is common.
  result.add (if rand(1) == 0: SUBCOMMANDS_TAGGING.sample else: SUBCOMMANDS.sample)
  for i in 1..rand(0..4):
    let is_refused = rand(7) == 0
    if i == 1: result.add (if is_refused: NAMES_REFUSED.sample else: NAMES.sample)
    else: result.add (if is_refused: WORDS_REFUSED.sample else: WORDS.sample)


proc poolArguments(): seq[seq[string]] =
  ## Draw `SAMPLES` random argument lists into pool allocated once; caller seeds first.
  result = newSeqOfCap[seq[string]](SAMPLES)
  for _ in 1..SAMPLES: result.add argumentsRandom()


proc poolQueries(): seq[seq[string]] =
  ## Draw `SAMPLES` queries of one or two terms of `TERMS` into pool allocated once; caller
  ##   seeds first.
  result = newSeqOfCap[seq[string]](SAMPLES)
  for _ in 1..SAMPLES:
    result.add @[TERMS.sample] & (if rand(1) == 0: @[TERMS.sample] else: @[])


iterator served[T](pool: seq[T]): lent T =
  ## Serve each sample of pool in order, with no copy.
  for i in 0..<pool.len: yield pool[i]



suite "Internal: Commands":
  test "tag adds each tag, and prints resource line of name and tags":
    let first = run(["tag", "notes", "datni", "vreji"], Index())
    check first.code == 0 and first.report == ""  # done, nothing to report
    check first.output == "notes\tdatni vreji\n"  # name, tab, tags in order added
    check first.index == some(toIndex([("notes", @["datni", "vreji"])]))  # index caller writes
    let second = run(["tag", "notes", "datnyvreji"], first.index.get)
    check second.output == "notes\tdatni vreji datnyvei\n"  # tag prints in preferred form
    check second.index.get.resource("notes").get.tags.len == 3  # lujvo is one tag, apart from gismu
    let again = run(["tag", "notes", "Datni", "datnyvei"], second.index.get)
    check again.code == 0 and again.index.isNone  # tags held already change nothing
    check again.output == second.output  # same line printed


  test "tag of input keeps each suggestion with its gloss and its confidence, in order":
    let
      suggestions = [
        Suggestion(gismu: "cukta".word.get, gloss: "book", confidence: some(85)),
        Suggestion(gismu: "ractu".word.get, gloss: "rabbit"),
      ]
      arguments = ["tag", "alice", "-"]
      first = run(arguments, Index(), some(suggestions.toNif))
    check arguments.isReadingInput and isReadingInput(["--nif", "tag", "alice", "-"])  # asks input
    check first.code == 0 and first.index.isSome and first.report == ""  # done, nothing to report
    check first.output == "alice\tcukta ractu\n"  # line of thing, as words typed print it
    check first.index.get.resource("alice").get.kept == @[
      TagKept(tag: "cukta".readTag.tag, gloss: "book", confidence: some(85)),
      TagKept(tag: "ractu".readTag.tag, gloss: "rabbit"),
    ]  # each gismu with its gloss, and with confidence where suggestion has one
    let typed = run(["tag", "alice", "cukta"], Index())
    check typed.index.get.resource("alice").get.kept == @[TagKept(tag: "cukta".readTag.tag)]
    let again = run(arguments, typed.index.get, some(suggestions.toNif))
    check again.index.get.resource("alice").get.kept[0] ==
        TagKept(tag: "cukta".readTag.tag)  # tag stays as typed, with no gloss either
    for (input, reason) in [
      ("", "Text should read as NIF; reader says `"),  # `suggester` that kept nothing
      ("cukta\n", "Text should read as NIF; reader says `"),  # its plain output
      (first.index.get.toNif, "Node should be `(stidi gismu gloss percent)`"),  # index in its place
      (newSeq[Suggestion]().toNif, "Input should hold one suggestion at least; got none."),
    ]:
      let refused = run(arguments, first.index.get, some(input))
      check refused.code == 1 and refused.output == ""  # refused, nothing printed
      check refused.index.isNone  # and nothing changed
      check refused.report.startsWith(reason) and refused.report.endsWith("\n")  # says why
    for words in [@["tag", "alice", "cukta"], @["tag", "alice", "-", "cukta"], @["tag", "-"],
        @["tag", "", "-"], @["untag", "alice", "-"], @["find", "alice", "-"], @["show", "-"], @[]]:
      check not words.isReadingInput  # each other line of words waits for no input
    for words in [@["untag", "alice", "-"], @["tag", "alice", "-", "cukta"]]:
      let refused = run(words, first.index.get, some(suggestions.toNif))
      check refused.code == 1 and refused.report == readTag("-").explain & "\n"  # `-` is no tag
    let page = run(arguments, first.index.get)  # caller with no input, as page is
    check page.code == 1 and page.report == readTag("-").explain & "\n" and page.index.isNone


  test "each subcommand that answers from index asks for it, and `tag` and `untag` alone change it":
    let index = indexSample()
    for words in [
      @["tag", "alice", "cukta"], @["tag", "alice", "-"], @["untag", "photo", "pixra"],
      @["find", "datni"], @["show"], @["show", "photo"], @["read", "datni"],
      @["read", "file", "bi"], @["read"], @["frob"], @["-"], newSeq[string](),
      @["tag"], @["tag", "alice"], @["tag", "", "cukta"], @["untag", "photo"], @["find"],
      @["show", "photo", "alice"],
    ]:
      checkpoint $words
      let is_asking = run(words, index).code != 2 and words[0] != "read"
      check words.isReadingIndex == is_asking and isReadingIndex(@["--nif"] & words) == is_asking
      let is_changing = is_asking and words[0] in ["tag", "untag"]
      check words.isChangingIndex == is_changing
      check isChangingIndex(@["--nif"] & words) == is_changing
      if not is_asking:
        let (held, empty) = (run(words, index), run(words, Index()))
        check (held.code, held.output, held.report, held.printed) ==
            (empty.code, empty.output, empty.report, empty.printed)  # index changes no answer
        check held.index.isNone and empty.index.isNone  # so caller writes none over file


  test "flag `--nif` prints resources as NIF, which reads back whole, and changes no more":
    var index = indexSample()
    index.addTagsKept("alice",
        [TagKept(tag: "cukta".readTag.tag, gloss: "book", confidence: some(85))])
    for arguments in [
      @["show"], @["show", "alice"], @["show", "missing"], @["find", "datni"], @["find", "gerku"],
      @["find", "qwzx"], @["tag", "alice", "pixra"], @["tag", "alice", "bi"],
      @["untag", "alice", "cukta"], @["untag", "photo", "vreji"], @["frob"], newSeq[string](),
    ]:
      let (plain, nif) = (run(arguments, index), run(@["--nif"] & arguments, index))
      check (nif.code, nif.report, nif.index) == (plain.code, plain.report, plain.index)
      check nif.printed == plain.printed  # same act, other form
      if nif.code != 0: check nif.output == ""  # none printed where refused or not found
      else:
        let read = nif.output.readIndex
        check read.is_loaded and
            read.index.resources.mapIt(it.name).sorted == plain.printed.mapIt(it.name).sorted
        check nif.output == plain.printed.toNif  # each resource whole, gloss and confidence too
    check run(["--nif", "show", "alice"], index).output ==
        "(.nif27)\n(.lang \"rictadni-1\")\n" &
        "(dacti \"alice\" (tcita \"cukta\" \"book\" 85))\n"  # by hand
    for arguments in [@["--nif", "read", "datni"], @["--nif", "--nif", "show"], @["--nif"]]:
      let usage = run(arguments, index)
      check (usage.code, usage.output, usage.report) == (2, "", USAGE)  # `read` prints no resource
    let named = run(["show", "--nif"], index)
    check named.report == "Resource should be in index; got `--nif`.\n"  # flag goes first


  test "flag `--nif` keeps order of rank `find` gives, which index file refuses":
    let
      index = toIndex([("a", @["datni"]), ("m", @["vreji"]), ("z", @["datni", "vreji"])])
      found = run(["--nif", "find", "datni", "vreji"], index)
      module = found.output.readModule
    check module.roots[2..^1].mapIt(module.text(module.children(it)[0])) == ["z", "a", "m"]  # rank
    check not found.output.readIndex.is_loaded  # index file holds names in order
    check run(["--nif", "show"], index).output.readIndex.index == index  # as `show` prints them


  test "tag refuses every word where any one is no tag, naming each refusal":
    let
      before = indexSample()
      outcome = run(["tag", "notes", "datni", "qqqqq", "bi"], before)
    check outcome.code == 1 and outcome.output == ""  # refused, nothing printed
    check outcome.index.isNone  # all or nothing
    check outcome.report ==
        readTag("qqqqq").explain & "\n" & readTag("bi").explain & "\n"  # each refusal, in turn
    check outcome.report.splitLines[1] ==
        "Tag should end in gismu, as CLL 4.11 step 2 ends tanru; got cmavo `bi` in `bi`."  # cmavo
    var covered: set[RefusalTag]
    for (refusal, text) in REFUSED:
      let reading = readTag(text)
      check not reading.is_tag and reading.refusal == refusal  # sample refused for its reason
      if reading.is_tag: continue
      covered.incl refusal
      check reading.explain.endsWith("`" & reading.text & "`.")  # explain ends in text read
      check run(["tag", "notes", text], before).report == reading.explain & "\n"  # `tag` says it
    check covered == {RefusalTag.low..RefusalTag.high}  # every refusal, exhaustive


  test "untag removes each tag, and resource left with no tag leaves":
    let
      before = toIndex([("notes", @["datni", "vreji", "datnyvei"])])
      first = run(["untag", "notes", "datni", "datnyvreji"], before)
    check first.code == 0 and first.index.isSome  # tags removed, lujvo by other spelling
    check first.output == "notes\tvreji\n"  # tag left printed
    let last = run(["untag", "notes", "vreji"], first.index.get)
    check last.code == 0 and last.index.isSome  # last tag removed
    check last.output == "" and last.index.get.resource("notes").isNone  # resource leaves index
    let missing = run(["untag", "missing", "datni"], before)
    check missing.code == 0 and missing.index.isNone  # missing resource: nothing to remove
    check missing.output == ""  # nothing printed
    let refused = run(["untag", "notes", "datni", "bi"], before)
    check refused.code == 1 and refused.index.isNone  # one refused word stops all


  test "find prints each resource satisfying any term, most terms first, and reports each term":
    let
      index = indexSample()
      vreji = run(["find", "vreji"], index)
    check vreji.code == 0 and vreji.index.isNone  # found, index untouched
    check vreji.output == "notes\tdatnyvei\n"  # gismu finds lujvo holding it
    check vreji.report == "`vreji` reads as tag `vreji`.\n"  # term read as tag
    let datni = run(["find", "datni"], index)
    check datni.output == "cats\tmlatu datni\nnotes\tdatnyvei\n"  # every match, index order
    check run(["find", "datni", "mlatu"], index).output ==
        "cats\tmlatu datni\nnotes\tdatnyvei\n"  # ruling: both terms first, then one
    check run(["find", "datni", "vreji"], index).output ==
        "notes\tdatnyvei\ncats\tmlatu datni\n"  # ruling: more terms outweigh order of index
    let file = run(["find", "file"], index)
    check file.output == "notes\tdatnyvei\n"  # English leads to gismu of gloss
    check file.report.startsWith("`file` reads as English: datni+vreji (file")  # meaning named
    check run(["find", "kemdatnyvei"], index).report == "`kemdatnyvei` reads as tag " &
        "`ke+datni+vreji`, matched by its gismu; its cmavo only group or cancel, so nothing " &
        "comes first.\n"  # `ke` changes grouping, which rank does not read
    let none = run(["find", "gerku"], index)
    check none.code == 1 and none.output == ""  # nothing found exits 1, as `grep` does
    check none.report == "`gerku` reads as tag `gerku`.\n" &
        "`gerku` finds nothing in index.\n"  # report names term finding nothing
    let partial = run(["find", "datni", "gerku"], index)
    check partial.code == 0 and partial.output == datni.output  # ruling: `gerku` empties nothing
    check partial.report == "`datni` reads as tag `datni`.\n`gerku` reads as tag `gerku`.\n" &
        "`gerku` finds nothing in index.\n"  # ruling: report still names it
    let files = run(["find", "files"], index)
    check files.code == 0 and files.output == file.output  # plural finds what word finds
    let taken = "`files` finds nothing as typed, so search takes each form of `file`, as English.\n"
    check files.report == taken & file.report
    check run(["find", "files", "gerku"], index).report == taken & file.report & none.report
      # Report names form beside other terms too.
    var glossed: Index
    for (name, gloss) in [("breeze", "winds"), ("kitchen", "kettles")]:
      glossed.addTagsKept(name, [TagKept(tag: readTag("gerku").tag, gloss: gloss)])
    let wind = run(["find", "wind"], glossed)
    check wind.printed.mapIt(it.name) == @["breeze"]
    check wind.report.startsWith("`wind` finds nothing as typed, so search takes each form of " &
        "`wind`, as English.\n`wind` reads as English: ")  # lists know word, and gloss its plural
    check run(["find", "winding"], glossed).report.endsWith(
      "`wind` finds 1 thing by gloss of suggestion alone.\n"
    )  # each line after first names form that found it
    check run(["find", "kettled"], glossed).report ==
        "`kettled` finds nothing as typed, so search takes each form of `kettle`, as English.\n" &
        "`kettle` reads as neither tag nor English of lists, but gloss of suggestion holds form " &
        "of it: 1 thing found.\n"  # lists know neither
    let unknown = run(["find", "qwzx"], index)
    check unknown.code == 1  # unknown term finds nothing
    check unknown.report == "`qwzx` reads as neither tag nor English of lists, and stands in no " &
        "gloss, so finds nothing; " & readTag("qwzx").explain & "\n"  # report says why, once
    randomize(SEED)
    let pool = poolQueries()
    for terms in served(pool):
      let found = run(@["find"] & terms, index)
      var
        lines = ""
        read = terms.mapIt(it.readTerm)
      for resource in index.findForms(read):
        lines.add run(["show", resource.name], index).output
      check found.output == lines  # each resource `find` gives, in its order, as `show` prints it
      check found.code == (if found.output.len > 0: 0 else: 1)  # exit follows output


  test "find prints tag holding `se ciska` inside longer tanru first, and reports what ranks":
    var written = indexSample()
    written.addTags("letter", [readTag("veirselci'a").tag])
    let selcia = run(["find", "selci'a"], written)
    check selcia.output == "letter\tveirselci'a\n"  # tag holding `se ciska` inside longer tanru
    check selcia.report == "`selci'a` reads as tag `se+ciska`, matched by its gismu; things " &
        "whose tag holds `se+ciska` unchanged come first.\n"  # report names tanru unit that ranks
    let selcia_vreji = run(["find", "selci'a", "vreji"], written)
    check selcia_vreji.output ==
        "letter\tveirselci'a\nnotes\tdatnyvei\n"  # ruling: both terms first, then `vreji` alone
    check selcia_vreji.report.splitLines[0] == "`selci'a` reads as tag `se+ciska`, matched " &
        "by its gismu; things whose tag holds `se+ciska` unchanged come first among things " &
        "meeting same count of terms."  # rank orders each count of terms apart
    let cancel = run(["find", "selselci'a"], written)
    check cancel.output == selcia.output  # `selselci'a` finds what its gismu find
    check cancel.report == "`selselci'a` reads as tag `se+se+ciska`, matched by its gismu; " &
        "its cmavo only group or cancel, so nothing comes first.\n"  # two `se` cancel (12.11)


  test "find shows book of Alice's Adventures in Wonderland, though one term finds nothing":
    let
      book = toIndex([("alice-in-wonderland", @TAGS_ALICE)])
      line = run(["show", "alice-in-wonderland"], book).output
      hole = run(["find", "rabbit", "hole"], book)
    check run(["find", "hole"], book).code == 1  # `hole` leads to lujvo meanings alone
    check hole.code == 0 and hole.output == line  # ruling: `rabbit` finds book, `hole` nothing
    check hole.report.startsWith("`rabbit` reads as English: ractu (rabbit).\n" &
        "`hole` reads as English: batke+kevna (key hole), ")  # each term read
    check hole.report.endsWith("`hole` finds nothing in index.\n")  # report names `hole`
    let cheshire = run(["find", "cheshire", "cat"], book)
    check run(["find", "cheshire"], book).code == 1  # `cheshire` holds `h`, and lists lack it
    check cheshire.code == 0 and cheshire.output == line  # ruling: `cat` finds book
    check cheshire.report == "`cheshire` reads as neither tag nor English of lists, and stands " &
        "in no gloss, so finds nothing; " & readTag("cheshire").explain & "\n" &
        "`cat` reads as English: mlatu (cat).\n"  # report names `cheshire`, and why


  test "find shows thing by gloss that tag came with, though lists lead word elsewhere or nowhere":
    let
      suggestions = [
        Suggestion(gismu: "brife".word.get, gloss: "wind", confidence: some(20)),
        Suggestion(gismu: "mlatu".word.get, gloss: "Cheshire cat"),
      ]
      given = run(["tag", "alice", "-"], Index(), some(suggestions.toNif)).index.get
      typed = run(["tag", "alice", "brife", "mlatu"], Index()).index.get
    for word in ["wind", "cheshire", "Cheshire"]:
      let found = run(["find", word], given)
      check found.code == 0 and found.output == "alice\tbrife mlatu\n"  # gloss holds word
      check "finds nothing" notin found.report  # so report does not say that it finds none
      check run(["find", word], typed).code == 1  # cost: tag typed holds no gloss to find it by
    let wind = run(["find", "wind"], given).report
    check wind.startsWith("`wind` reads as English: ")  # lists lead it to gismu that alice lacks
    check wind.endsWith(".\n`wind` finds 1 thing by gloss of suggestion alone.\n")  # so says why
    check run(["find", "cheshire"], given).report == "`cheshire` reads as neither tag nor " &
        "English of lists, but gloss of suggestion holds it: 1 thing found.\n"  # one line for both
    check run(["find", "cat"], given).report ==
        "`cat` reads as English: mlatu (cat).\n"  # gismu finds alice too, so gloss adds nothing
    var index = given
    for count in 2..4:
      index = run(["tag", "zoo/" & $count, "-"], index, some(suggestions.toNif)).index.get
      check run(["find", "wind", "mlatu"], index).report.contains("`wind` finds " & $count &
          " things by gloss of suggestion alone.\n`mlatu` reads as tag")  # each thing counts


  test "show prints every resource, or one, or refuses name index lacks":
    let
      index = indexSample()
      every = run(["show"], index)
    check every.code == 0 and every.index.isNone  # done, index untouched
    check every.output == "cats\tmlatu datni\nnotes\tdatnyvei\nphoto\tpixra\n"  # index order
    var lines = ""
    for resource in index.resources: lines.add run(["show", resource.name], index).output
    check every.output == lines  # every resource is each resource shown alone
    let missing = run(["show", "missing"], index)
    check missing.code == 1 and missing.output == ""  # name index lacks
    check missing.report == "Resource should be in index; got `missing`.\n"  # names it
    check run(["show"], Index()).output == "" and run(["show"], Index()).code == 0  # empty


  test "read explains rafsi, gismu, preferred form and English of each word":
    let datnyvei = run(["read", "datnyvei"], Index())
    check datnyvei.code == 0 and datnyvei.index.isNone  # explained, index untouched
    check datnyvei.output ==
        "`datnyvei`: tag `datni+vreji`, preferred form `datnyvei`, spelled `datny-vei`.\n" &
        "  datni: " & definition("datni") & "\n" &
        "  vreji: " & definition("vreji") & "\n"  # rafsi spelled, then each gismu
    let spelled = run(["read", "datnyvreji"], Index()).output.splitLines[0]
    check spelled == "`datnyvreji`: tag `datni+vreji`, preferred form `datnyvei`, " &
        "spelled `datny-vreji`."  # spelling as written, preferred form apart
    check run(["read", "datni"], Index()).output ==
        "`datni`: tag `datni`, preferred form `datni`.\n" &
        "  datni: " & definition("datni") & "\n"  # gismu alone spells no rafsi
    let refused = run(["read", "datni", "bi"], Index())
    check refused.code == 1  # any word refused exits 1
    check refused.output.endsWith(readTag("bi").explain & "\n")  # refusal explained in turn
    let file = run(["read", "file"], Index())
    check file.code == 1  # English is no tag
    let explained = readTag("file").explain & "\n`file` reads as English: "
    check file.output.startsWith(explained)  # refusal explained, then English it leads to


  test "explanation of word holds as data each part `read` prints":
    let datnyvreji = toExplanation("datnyvreji")
    check datnyvreji.is_tag and datnyvreji.refusal == ""  # tag, so nothing refused
    check (datnyvreji.tanru, datnyvreji.preferred) == ("datni+vreji", "datnyvei")
    check datnyvreji.spelled == "datny-vreji"  # spelling as written, preferred form apart
    check datnyvreji.glosses.mapIt(it.word) == @["datni", "vreji"]  # each word of tag, in order
    for gloss in datnyvreji.glosses:
      check gloss.keyword & "; " & gloss.definition == definition(gloss.word)  # as list gives
    check toExplanation("datni").spelled == ""  # gismu alone spells no rafsi
    let bi = toExplanation("bi")
    check not bi.is_tag and bi.refusal == readTag("bi").explain  # refusal as `explain` renders
    check bi.tanru == "" and bi.glosses.len == 0  # no tag, so no tanru and no English of words
    let file = toExplanation("file")
    check file.meanings == "file".meanings and file.meanings.len > 0  # English it leads to
    check file.english.startsWith("`file` reads as English: ")  # as `find` reports it
    for word in ["datnyvreji", "datni", "bi", "file", "qwzx", "selci'a"]:
      let explanation = toExplanation(word)
      check (explanation.meanings.len > 0) == (explanation.english.len > 0)  # both, or neither
      let output = run(["read", word], Index()).output
      if explanation.english.len > 0:
        check output.endsWith(explanation.english)  # `read` ends in it
      else: check "reads as English" notin output  # word of no English says nothing of it


  test "subcommand holds each resource it prints, in its order, and none where it prints none":
    let index = indexSample()
    for terms in [@["datni"], @["datni", "vreji"], @["file"], @["gerku"], @["qwzx"]]:
      let found = run(@["find"] & terms, index)
      check found.printed == index.find(terms.mapIt(it.readTerm))  # resources of search, in order
      check found.output == found.printed.mapIt(run(["show", it.name], index).output).join("")
    check run(["show"], index).printed == index.resources  # every resource, in order of index
    check run(["show", "cats"], index).printed == @[index.resource("cats").get]
    let tagged = run(["tag", "cats", "pixra"], index)
    check tagged.printed == @[tagged.index.get.resource("cats").get]  # as it is after `tag`
    check run(["untag", "photo", "pixra"], index).printed.len == 0  # resource left index
    check run(["tag", "cats", "bi"], index).printed.len == 0  # refused
    check run(["read", "datni"], index).printed.len == 0  # explains word, prints no resource


  test "usage error exits 2, prints usage, and changes nothing":
    let before = indexSample()
    for arguments in [
      newSeq[string](),
      @["frob"],
      @["TAG", "notes", "datni"],
      @["tag"],
      @["tag", "notes"],
      @["untag", "notes"],
      @["tag", "a\tb", "datni"],
      @["tag", "a\nb", "datni"],
      @["tag", "", "datni"],
      @["find"],
      @["read"],
      @["show", "cats", "notes"],
    ]:
      let outcome = run(arguments, before)
      check outcome.code == 2 and outcome.report == USAGE  # usage error, usage printed
      check outcome.output == "" and outcome.index.isNone  # nothing printed or written


  test "subcommand changes index only where it says so, and only `tag` and `untag` do":
    randomize(SEED)
    let pool = poolArguments()
    var passed = 0
    for arguments in served(pool):
      let
        before = indexSample()
        outcome = run(arguments, before)
      check outcome.code in [0, 1, 2]  # exit codes of header alone
      for (given, whole) in [(arguments, outcome),
          (@["--nif"] & arguments, run(@["--nif"] & arguments, before))]:
        let data = answer(given, before)
        check (data.code, data.report, data.printed, data.index) ==
            (whole.code, whole.report, whole.printed, whole.index)  # `run` adds text alone
        if "read" notin given[0..<min(2, given.len)]: check data.output == ""  # and pays for none
      if outcome.code == 2: check outcome.report == USAGE  # usage error prints usage
      if outcome.code != 0 or arguments[0] notin ["tag", "untag"]:
        check outcome.index.isNone  # only subcommand done tagging changes index
        continue
      inc passed

      # Hold index against subcommand done by hand, so one that changed is given, and no other.
      var expected = before
      let tags = arguments[2..^1].mapIt(it.readTag.tag)
      if arguments[0] == "tag": expected.addTags(arguments[1], tags)
      else: expected.removeTags(arguments[1], tags)
      check outcome.index == (if expected == before: none(Index) else: some(expected))
      let after = outcome.index.get(before)
      check after.toNif.readIndex.is_loaded  # index after subcommand stays writable
      let again = run(arguments, after)
      check again.index.isNone and again.output == outcome.output  # idempotent subcommand
    check passed >= FLOOR_TAGGING  # guard leaves enough tagging done
