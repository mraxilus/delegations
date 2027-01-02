## Test editor: words lead to its settings by their tags, and file of project places each one.
##   Laws of topics alone stand in `test_topics.nim`, and those of values in `test_settings.nim`.

{.experimental: "strictFuncs".}

import std/[options, random, sequtils, strutils, unittest]

import rictadni except Kind, find
import ricysoho except Reading, readLine
import ricysoho/nif_read

import ../../programs/[curations, editors, editors_shown, findings, frames_shown, wordings]
import ../../src/tailor


const SAMPLES = 100  #  Count random descriptions that new setting takes.


let
  FIRST = initEditor()  #  Hold editor as it ships.
  CATALOGUE_FIRST = FIRST.curation.initCatalogue  #  Hold its settings, ready for search.


proc said(line: string, editor = FIRST): Dialogue[Editor, Setting] =
  ## Say line to editor.
  result = initDialogue[Editor, Setting](editor)
  result.say(line, Modality.Voice)


func value(dialogue: Dialogue[Editor, Setting], setting: Setting): string =
  ## Read value that setting has after line.
  dialogue.state.settings.values[setting]


func added(setting: Setting, description: string): Editor =
  ## Describe one more setting.
  initEditor(TEXT_PLACES.withDescription($setting, description))


proc descriptionAny(generator: var Rand): string =
  ## Write random description out of table.
  generator.sample(generator.sample(WORDS_KNOWN).names) & " of the " &
      generator.sample(generator.sample(WORDS_KNOWN).names)


suite "Internal: Tags":
  test "words of description give tags, from wide to narrow":
    for (text, tags) in [
      ("letter size", "lerfu barda"), ("size of the letters", "lerfu barda"),
      ("how big the letters are", "lerfu barda"), ("Space between two sentences", "jufra canlu"),
      ("name of the line under each part", "pagbu linji cmene"),
      ("the word's colour", "valsi skari"), ("colour of colours", "skari"), ("", ""), ("of the", "")
    ]:
      checkpoint text
      let way = text.readWay(WORDS_KNOWN)
      check way.tags.toGismu.join(" ") == tags and way.unread.len == 0


  test "each tag and broader word is one gismu, in form that tagger writes":
    let curation = FIRST.curation
    for gismu in curation.tags.toSeq.concat.toGismu & curation.tree.concat &
        curation.words.mapIt(it.tag & it.broader).concat:
      checkpoint gismu
      let tag = gismu.readTag.tag
      check $tag == gismu and tag.words.len == 1 and tag.words[0].kind == ricysoho.Kind.Gismu


  test "no English word of table leads two ways":
    for known in WORDS_KNOWN:
      for wider in known.broader:
        check WORDS_KNOWN.anyIt(it.is_widest and it.tag == wider)
      for name in known.names:
        check WORDS_KNOWN.countIt(name in it.names) == 1
        check name.toLowerAscii.toTagged(WORDS_KNOWN).toGismu == @[known.tag]


  test "lujvo is nested topic: each kept topic has one, and it leads back":
    for topic in FIRST.curation.tree:
      checkpoint topic.toLujvo
      check topic.toLujvo.toTagged(WORDS_KNOWN).toGismu == topic
      check CATALOGUE_FIRST.toTopic(topic.toLujvo) == some(topic)
      check CATALOGUE_FIRST.toTopic(topic.join(" ")) == some(topic)
    let nested = readCuration[Setting](
      "(places 1 (topics (taiska) (tamle'u) (ciska (lerfu klesi))) (size \"letter kind\"))")
    check nested.problems.len == 0
    check nested.tree.mapIt(it.join(" ")) ==
        @["tarmi", "tarmi skari", "tarmi lerfu", "ciska", "ciska lerfu", "ciska lerfu klesi"]
    check "reveal".readWay(WORDS_KNOWN).tags.toGismu == @["mipri", "jarco"]


  test "word of gismu list leads too, and word that nobody knows is named":
    let way = "sound of the chunky window".readWay(WORDS_KNOWN)
    check way.tags.toGismu == @["canko", "sance"] and way.unread == @["chunky"]
    check way.tags.allIt(it.is_listed) and "window" in way.tags[0].explain


  test "word brings its broader words, each once, and marks them":
    let tags = @["colour of the words".readWay(WORDS_KNOWN)].toTags(WORDS_KNOWN)
    check tags.toGismu == @["valsi", "skari", "ciska", "bangu", "tarmi"]
    check tags.mapIt(it.is_broader) == @[false, false, true, true, true]


  test "lojban name of setting is what its first description gives":
    for setting in Setting:
      let
        ways = FIRST.curation.ways[setting]
        way = if ways.len > 0: ways[0] else: EXAMPLES[setting].readWay(WORDS_KNOWN)
      check setting.described.shown[Language.Lojban] == way.tags.toGismu.join(" ")


suite "Internal: File of project":
  test "shared reader of NIF takes it, comments aside":
    let bare = TEXT_PLACES.splitLines.filterIt('#' notin it).join("\n")
    check bare.readModule.nodes.len > 30  # Reader raises error at first fault.
    check readCuration[Setting](bare).tree == FIRST.curation.tree


  test "tags propose tree that page ships":
    let proposed = FIRST.curation.tagsListed.propose(WORDS_KNOWN)
    check proposed == FIRST.curation.tree and TEXT_PLACES.withTree(proposed) == TEXT_PLACES


  test "new setting moves no old one, over random descriptions":
    var generator = initRand(0)
    for _ in 1..SAMPLES:
      let
        setting = generator.rand(Setting.Weight..Setting.Edge)
        after = setting.added(generator.descriptionAny)
      check setting in after.listed
      for old in FIRST.listed:
        check after.curation.initCatalogue.places(old) == CATALOGUE_FIRST.places(old)


  test "topic left out and kept again leaves every other byte":
    for topic in FIRST.curation.tree:
      checkpoint topic.join(" ")
      let less = readCuration[Setting](TEXT_PLACES.without(topic))
      check topic notin less.tree and less.tags == FIRST.curation.tags
      let bare = less.tagsListed.countIt(it.places(less.tree).len == 0)
      check less.problems.len == bare  # Setting that lost its last widest topic is named.
      if topic.len == 1: continue
      let again = readCuration[Setting](TEXT_PLACES.without(topic).withTopic(topic)).tree
      check again.len == FIRST.curation.tree.len
      check again.allIt(it in FIRST.curation.tree)


  test "file that says same thing otherwise is same, and one more topic or tag is not":
    let
      (one, two) = ("\"shape of the letters\"", "\"kind of letter\"")
      other = TEXT_PLACES.replace(one & " " & two, two & " " & one)
      fewer = TEXT_PLACES.without(@["tarmi", "lerfu"])
    check other != TEXT_PLACES
    check readCuration[Setting](other).isSame(FIRST.curation)
    check not readCuration[Setting](fewer).isSame(FIRST.curation)
    check not Setting.Weight.added("weight").curation.isSame(FIRST.curation)


  test "each problem is named, and rest counts":
    let taught = readCuration[Setting]("(places 1 (word rotsu \"chunky fat\" style) " &
        "(weight \"chunky letters\") (topics (ciska lerfu)))")
    check taught.problems.len == 0
    check taught.tags[Setting.Weight].toGismu == @["rotsu", "lerfu", "tarmi", "ciska"]
    for (text, count) in [("hello", 1), ("(places 1 (weight \"zzz\"))", 2),
        ("(places 1 (hat \"word\"))", 1), ("(places 1 (topics (ciska zzz) (ciska)))", 2),
        ("(places 1 (topics (text)) (width \"page width\"))", 1), ("(places 1 (size))", 1),
        ("(places 1 (word rotsu))", 1), ("(places 1 (word rots \"chunky\"))", 1)]:
      checkpoint text
      check readCuration[Setting](text).problems.len == count


  test "problems of text of project come in order of its lines":
    for (text, lines) in [
      ("(places 1\n (fan \"how wide\")\n (topics\n  chunky)\n (word)\n)", @[2, 4, 5]),
      ("\n(copied on)\n# note\n", @[1, 3])
    ]:
      checkpoint text
      check readCuration[Setting](text).problems.mapIt(it.line) == lines


  test "slip in text of project leaves search and lines at work":
    let places = TEXT_PLACES.replace("(topics", "(word rots \"chunky\" tarmi)\n  (topics")
    var dialogue = initDialogue[Editor, Setting](initEditor(places))
    check dialogue.state.curation.problems.len == 1
    for (line, is_known) in [("dark", true), ("chunky", false)]:
      dialogue.say(line, Modality.Text)
      check dialogue.told.isNone == is_known
    check dialogue.state.settings.values[Setting.Theme] == "dark"


suite "Internal: Search by tags":
  test "each setting is found by each of its tags, in lojban and in English":
    var count = 0
    for setting in FIRST.listed:
      for tag in FIRST.curation.tags[setting]:
        for word in [tag.gismu, CATALOGUE_FIRST.english(tag.gismu).toLowerAscii]:
          checkpoint $setting & " by " & word
          check setting in CATALOGUE_FIRST.found([word])
          inc count
    check count >= 80  # Fewer would mean that settings lost their tags.


  test "setting shows in topic that holds word asked for":
    for (word, setting, place) in [("skari", Setting.Colours, "tarmi skari"),
        ("words", Setting.Colours, "ciska valsi"), ("linji", Setting.Bars, "ciska pagbu")]:
      checkpoint word
      check CATALOGUE_FIRST.place(setting, [word]).join(" ") == place


  test "name of kept topic opens it, by gismu, lujvo or English":
    for (line, topic) in [("style", "tarmi"), ("Text.", "ciska"), ("ciska", "ciska"),
        ("text letters", "ciska lerfu"), ("Style colour.", "tarmi skari"),
        ("taiska", "tarmi skari")]:
      checkpoint line
      check CATALOGUE_FIRST.toTopic(line) == some(topic.splitWhitespace)
    for line in ["minde", "lerfu", "", "zzz", "text colour", "taigusni"]:
      check CATALOGUE_FIRST.toTopic(line).isNone


  test "first letters name topics, once by name, and one letter names none":
    for (query, topics) in [("sty", @["tarmi"]), ("taiska", @["tarmi skari"]),
        ("lerfu", @["ciska lerfu"]), ("s", newSeq[string]())]:
      checkpoint query
      check CATALOGUE_FIRST.named(query).mapIt(it.join(" ")) == topics


suite "Internal: Lines of editor":
  test "words in any order, brackets and speech give same action":
    for (line, setting, value) in [
      ("size 20", Setting.Size, "20"), ("20 size", Setting.Size, "20"),
      ("(size 20)", Setting.Size, "20"), ("Make the letter size twenty.", Setting.Size, "20"),
      ("set font size to twenty two", Setting.Size, "22"), ("size down to 18", Setting.Size, "18"),
      ("Turn off the glosses", Setting.Glosses, "off"), ("hide glosses", Setting.Glosses, "off"),
      ("show bars", Setting.Bars, "on"), ("dark", Setting.Theme, "dark"),
      ("night theme please", Setting.Theme, "dark"), ("sans serif", Setting.Typeface, "sans"),
      ("line spacing one point five", Setting.Spacing, "1.5"),
      ("bar labels role", Setting.Labels, "role"), ("turn on word colors", Setting.Colours, "on"),
      ("heading My Own Words", Setting.Heading, "My Own Words"),
      ("set the title to mi tavla do", Setting.Heading, "mi tavla do")
    ]:
      checkpoint line
      let dialogue = line.said
      check dialogue.last.isSome and dialogue.last.get.action == setting
      check dialogue.value(setting) == value


  test "word that names two settings goes to one that can take value":
    # Case as found: speech `Make the letters bigger` changed typeface, 2026-12-27.
    for (line, setting, value) in [
      ("Make the letters bigger", Setting.Size, "30"), ("letters mono", Setting.Typeface, "mono"),
      ("smaller letters", Setting.Size, "22"), ("bigger typeface", Setting.Size, "30"),
      ("bars dark", Setting.Theme, "dark"), ("smaller line spacing", Setting.Spacing, "0.75")
    ]:
      checkpoint line
      let dialogue = line.said
      check dialogue.last.isSome and dialogue.last.get.action == setting
      check dialogue.value(setting) == value


  test "tag gives setting, alone, with value and with other tag":
    for (line, setting, value) in [
      ("barda", Setting.Size, ""), ("barda 30", Setting.Size, "30"),
      ("30 lerbra", Setting.Size, "30"), ("cmalu", Setting.Size, "22"),
      ("manku", Setting.Theme, "dark"), ("Nicte.", Setting.Theme, "dark"),
      ("lertai", Setting.Typeface, ""), ("translate", Setting.Glosses, ""),
      ("mipri fanva", Setting.Glosses, "off"), ("hide fanva", Setting.Glosses, "off"),
      ("skari mipri", Setting.Colours, "off"), ("skari off", Setting.Colours, "off"),
      ("text colour", Setting.Colours, ""), ("page colour paper", Setting.Theme, "paper"),
      ("canlu 2.5", Setting.Spacing, "2.5"), ("style 2", Setting.Spacing, "2"),
      ("smuni", Setting.Labels, "meaning"), ("bridi", Setting.Labels, "role"),
      ("stedu", Setting.Heading, ""), ("darno", Setting.Spacing, "1.5"),
      ("size of the letters 30", Setting.Size, "30")
    ]:
      checkpoint line
      let dialogue = line.said
      check dialogue.action == some(setting) and dialogue.told.isNone
      check dialogue.last.isSome == (value.len > 0)
      if value.len > 0: check dialogue.value(setting) == value


  test "tag of several settings leaves them open":
    check "skari".said.between == @[Setting.Theme, Setting.Colours]
    check "lerfu".said.between == @[Setting.Typeface, Setting.Size]
    check "style".said.between.len == 5 and "text".said.between.len == 8

    # Setting that stands in no menu is none that value can mean.
    check "off".said.between.allIt(it in FIRST.listed) and "off".said.between.len > 1
    check "color".said.action == some(Setting.Colours)  # Name of setting wins over tag.


  test "near miss waits for yes, and other word is named":
    let near = "hide glasses".said
    check near.isReady and near.action == some(Setting.Glosses) and near.last.isNone
    for (line, word) in [("hide sausage", "sausage"), ("cat", "cat"), ("mlatu", "mlatu")]:
      check line.said.told == some(word.wordUnknown)


  test "setting that project placed nowhere answers to nothing, and answers once placed":
    for (line, word) in [("weight 5", "weight"), ("bolder", "bolder")]:
      check line.said.told == some(word.wordUnknown) and line.said.action.isNone
    check "(weight 5)".said.told == some("weight".actionUnknown)
    let after = Setting.Weight.added(EXAMPLES[Setting.Weight])
    for line in ["weight 5", "weight of the letters 5", "rotsu 5", "(weight 5)"]:
      checkpoint line
      check line.said(after).value(Setting.Weight) == "5"


suite "Internal: State of editor":
  test "file of new person holds each setting of menu and each key":
    let read = FIRST.toFile.readSettings(ROOT, FIRST.settings)
    check read.problems.len == 0 and read.keys.len == KEYS_FIRST.len
    check read.settings.values == FIRST.settings.values
    for setting in Setting:
      check ("(" & $setting & " ") in FIRST.toFile == (setting in FIRST.listed)
      check (setting in read.settings.chosen) == (setting in FIRST.listed)


  test "each key of new person runs its action, or its signal":
    let keys = FIRST.toFile.readSettings(ROOT, FIRST.settings).keys
    for key in keys.filterIt(it.action.isSome):
      checkpoint key.toText
      let dialogue = key.toLine.said
      check some(dialogue.last.get.action) == key.action
      check dialogue.state.settings.values != FIRST.settings.values
    let signals = keys.filterIt(it.signal.isSome)
    check signals.mapIt(it.signal.get) == @[Signal.Undo, Signal.Redo]
    var dialogue = "dark".said
    for (key, value) in zip(signals, ["auto", "dark"]):
      dialogue.say(key.toLine, Modality.Keys)
      check dialogue.value(Setting.Theme) == value


  test "walk goes over settings in order of outline, and over none that stands in no menu":
    for editor in [FIRST, Setting.Weight.added("weight of the letters")]:
      var dialogue = initDialogue[Editor, Setting](editor)
      let order = editor.curation.tree.order(editor.curation.placed)
      check order.len == editor.listed.len
      for setting in order:
        dialogue.receive(Signal.Next, Modality.Keys)
        check dialogue.is_choosing and dialogue.choices[dialogue.cursor].action == setting
      dialogue.receive(Signal.Next, Modality.Keys)
      check dialogue.cursor == 0
      check dialogue.choices.len == order.len


  test "next and take say that nothing stands there, where project placed no setting":
    for (signal, message) in [(Signal.Next, Message.NothingHere),
        (Signal.Previous, Message.NothingHere), (Signal.Take, Message.NothingToTake)]:
      var dialogue = initDialogue[Editor, Setting](initEditor(""))
      dialogue.receive(signal, Modality.Keys)
      check dialogue.told == some(message.words) and not dialogue.is_choosing


  test "undo gives back value and place":
    var dialogue = "dark".said
    dialogue.replace(dialogue.state.withPlaces(TEXT_PLACES.without(@["tarmi"])))
    check dialogue.state.curation.tree.len == 4
    dialogue.turnBack
    check dialogue.state.curation == FIRST.curation and dialogue.value(Setting.Theme) == "dark"
    dialogue.turnBack
    check dialogue.state == FIRST


suite "Internal: Commands of page":
  test "each name of command, as page shows it, calls that command":
    for command in Command:
      for name in command.words:
        checkpoint name
        check name.toCommand == some(command)


  test "each name of language turns page to it, with dots, capitals and marks or without":
    for language in Language:
      check LUT_NAME_BY_LANGUAGE[language].toLanguage == some(language)
    for line in ["la .lojban.", "la.lojban.", "la  lojban", "Lojban!", "lojbo", " In Lojban. "]:
      checkpoint line
      check line.toLanguage == some(Language.Lojban)
      check line.toCommand == some(Command.Lojban)
    for line in ["English", "english.", "in  English?"]:
      checkpoint line
      check line.toLanguage == some(Language.English)
    check "in  English?".toCommand == some(Command.English)
    check "English".toCommand.isNone  # Search finds setting of glosses by it.
    for line in ["", ".", "lo.jban", "lojban size", "la"]:
      checkpoint line
      check line.toLanguage.isNone



suite "Internal: Words of counts":
  test "row with no help says its name, and what it takes":
    var about = Setting.Size.described
    check about.takesShown[Language.English].startsWith(about.helps[Language.English] & ", from ")
    about.helps = ["", ""]
    for language in Language:
      check about.takesShown[language].startsWith(about.shown[language])


  test "each count takes its plural, at none, one and two":
    func english(words: Words): string = words[Language.English]
      ## Read English alone.
    check [0, 1, 2].mapIt(topicsCounted(it, it).english) ==
        @["Kept: 0 topics, 0 places", "Kept: 1 topic, 1 place", "Kept: 2 topics, 2 places"]
    check [0, 1, 2].mapIt(leftCounted(it).english) ==
        @["0 left out", "1 left out, for a reason", "2 left out, each for a reason"]
    check [0, 1, 16_576, 1_234_567].mapIt(pathsCounted(it, 1).english) == @[
      "Tags allow 0 paths for 1 setting.", "Tags allow 1 path for 1 setting.",
      "Tags allow 16,576 paths for 1 setting.", "Tags allow 1,234,567 paths for 1 setting."
    ]
    check [0, 1, 2].mapIt(topicOpened(["Text", "ciska"], it).english) ==
        @["0 settings stand in Text.", "1 setting stands in Text.", "2 settings stand in Text."]
    check [1, 2].mapIt(countedShown(it, @[]).english) ==
        @["1 setting, in another topic too.", "2 settings, each in another topic too."]
    check [0, 1, 2].mapIt(marksCounted(it, 63).english) == @["0 of 63 are full so far.",
        "1 of 63 is full so far.", "2 of 63 are full so far."]
    check [0, 1, 2].mapIt(linesCounted(it).english) == @["Every line reads.",
        "One line needs you. The rest counts.", "2 lines need you. The rest counts."]
