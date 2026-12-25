## Hold words that tag page shows, in one table by message and language (Article XIII).
##   Message that holds no value is row of `LUT_WORDS_BY_MESSAGE`.
##     Message that holds value is routine, whose `case` over language gives whole sentence.
##     So compiler refuses message that lacks words in one language, of either kind.
##   Shell `pages/tagger.html` holds no words: mark `data-word` names message of each element.
##     Build writes words there (`tools/page.nim`), so page shows them before its script runs.
##     Script writes each other message, in language of `LANGUAGE_PAGE`.
##       Those follow act, or hold value, as status and note on models do.
##   Rows stand by part of page that shows them, where reader looks for them.
##   Span between backticks is code, as `toMarkup` renders it.
##   Lojban inside message stands between marks of `lojban`, so page names its language there.
##
##   Not here, since each is no message of page:
##     - report of `tagger` or `suggester`, which page shows as command line prints it (#1690);
##     - gismu, lujvo and their English, name of thing, command and key of keyboard.
##
##   Language has one member, so no two cells can share words.
##     Second language brings check of that, and control that chooses it (XIII.1, XIII.7).
##   Build with `-d:rictadni.stretched=true` gives each message longer, and in brackets.
##     Drive alone builds page so: words in no bracket stand in no table, and words that leave
##         their box would be cut in longer language.

{.experimental: "strictFuncs".}

import std/[strutils, unicode]

from ../src/rictadni/suggestions import escapeMarkup


type  #  Define words of page by message and language.
  Language* {.pure.} = enum  ## Define languages page shows, each by its tag of BCP 47.
    English = "en"

  Message* {.pure.} = enum  ## Define each message that holds no value, by part of page.
    # Name page, and hold its bar.
    PageTitle  ## Name tab of browser.
    BarLine  ## Explain name of project beside it, on wide screen.
    BarFind  ## Offer search, on button that opens its panel.

    # Name thing, take its text, and list its tags.
    ThingRegion  ## Name whole column to screen reader.
    ThingHeading  ## Show heading over field of name of thing.
    ThingHint  ## Explain that field to screen reader.
    TextHeading  ## Show heading over box of text.
    TextSuggest  ## Offer to ask for gismu for text, on button.
    TagsHeading  ## Show heading over tags of thing.
    TagsEntry  ## Name field of new tags, and fill it while it is empty.
    TagsEntryHint  ## Explain that field to screen reader.

    # Offer gismu suggested, command, report and notes.
    SuggestedHeading  ## Show heading over gismu suggested.
    SuggestedKeep  ## Offer to keep each of them as tag, on button.
    SuggestedHint  ## Explain tile and its percentage.
    SuggestedExample  ## Say under tiles that they come from worked example.
    CommandHeading  ## Show heading over command of `tagger`.
    CommandCopy  ## Offer to copy command, on button.
    CommandBlank  ## Fill place of command, while thing has no tag.
    CommandCopied  ## Say beside button that clipboard holds command.
    CommandSelected  ## Say there that browser refused clipboard, and page selected command.
    ReportHeading  ## Name report of last ask, on line that opens it.
    NoteCode  ## Say at foot of page which code page runs.
    NoteDropped  ## Say there what becomes of word of answer that is no gismu.
    NoteStorage  ## Say there where tags stay.

    # Read word chosen, on card.
    CardRegion  ## Name place of card to screen reader.
    CardClose  ## Name button `×` that closes card, to screen reader.
    CardGismu  ## Name kind of tag under title, where it is one gismu.
    CardRefused  ## Say there that word reads as no tag.
    CardMeanings  ## Show heading over meanings that English word leads to.
    CardFind  ## Offer to find things with tag of card, on button.

    # Find things, in panel.
    SearchRegion  ## Name panel to screen reader.
    SearchEntry  ## Name field of search, and fill it while it is empty.
    SearchTerms  ## Name list that says how each word of query reads, to screen reader.
    SearchFound  ## Name list of things found, to screen reader.
    SearchEmpty  ## Say that index holds no thing at all.
    SearchNone  ## Say that query finds no thing.

    # Say beside button of text what ask does, or why it failed.
    StatusServer  ## Say that ask goes to server on machine of person.
    StatusAsking  ## Say that ask is under way.
    StatusBlank  ## Say that box holds no text.
    StatusRuntimeNone  ## Say that page has no way to ask, i.e. it stands outside claude.ai.
    StatusRuntimeRefused  ## Say that person has not allowed page to ask.
    StatusRuntimeLimited  ## Say that service takes no more asks now.
    StatusAnswerNone  ## Say that answer held no gismu.
    StatusRunNone  ## Say that run of server kept no gismu.
    StatusRunUnread  ## Say that page cannot read what run of server printed.

    # Say under tags why index or name takes none.
    ProblemName  ## Say that index can hold no thing of name given.
    ProblemIndex  ## Say that page cannot read text of storage; reason of reader follows.
    ProblemStorage  ## Say that browser refuses to keep index.

  Words = array[Language, string]  ## Define words of one message in each language.

const  #  Fix words of each message without value, language page shows, and marks inside words.
  LANGUAGE_PAGE* = Language.English  ## Hold language page shows.
  ATTRIBUTES_WORDS* = ["aria-label", "data-blank"]
    ## Hold each attribute that shows words; mark `data-word-<attribute>` names its message.
  MARKS_LOJBAN* = ('\x0E', '\x0F')
    ## Hold marks before and after lojban inside message: Shift Out and Shift In of ASCII.
    ##   Value of message loses each one that it holds.
  LENGTHS_STRETCHED = [(10, 30), (30, 20)]
    ## Hold longest text, and tenths of its length it is stretched to; longer text takes 15.
    ##   Growth is that of table of W3C on length of text (GUIDE.md, How to show words).
  FILLER_STRETCHED = " longer"  ## Hold word that stretches text, so longer text still wraps.
  IS_STRETCHED* {.booldefine: "rictadni.stretched".} = false
    ## Tell whether each message comes longer and in brackets, for drive alone.

  LUT_WORDS_BY_MESSAGE*: array[Message, Words] = [
    Message.PageTitle: [Language.English: "rictadni tags"],
    Message.BarLine: [Language.English: "tags in lojban"],
    Message.BarFind: [Language.English: "Find things"],

    Message.ThingRegion: [Language.English: "Thing to tag"],
    Message.ThingHeading: [Language.English: "Thing"],
    Message.ThingHint: [Language.English: "A path, a URL or a title names the thing."],
    Message.TextHeading: [Language.English: "Text"],
    Message.TextSuggest: [Language.English: "Suggest tags"],
    Message.TagsHeading: [Language.English: "Tags"],
    Message.TagsEntry: [Language.English: "add gismu or lujvo"],
    Message.TagsEntryHint: [Language.English: "Put a space between two tags, then press Enter."],

    Message.SuggestedHeading: [Language.English: "Suggested gismu"],
    Message.SuggestedKeep: [Language.English: "Keep all"],
    Message.SuggestedHint: [Language.English: "A gismu is a root word of lojban, five letters " &
        "long. Click one to keep it as a tag, and click it again to drop it. Its percentage is " &
        "the chance, as the model judges it, that a person who looks for the text searches by it."],
    Message.SuggestedExample: [Language.English: "Worked example `alice` of `suggester`, whose " &
        "answer is illustrative, read by the same reader as a live answer."],
    Message.CommandHeading: [Language.English: "Command line"],
    Message.CommandCopy: [Language.English: "Copy"],
    Message.CommandBlank: [Language.English: "Each tag of the thing joins this command."],
    Message.CommandCopied: [Language.English: "Copied."],
    Message.CommandSelected: [Language.English: "Selected. Copy it with your keyboard."],
    Message.ReportHeading: [Language.English: "Report of the last suggestion"],
    Message.NoteCode: [Language.English: "Each tag, search and reading runs the same code as " &
        "`tagger`, and each suggestion the same prompt and reader as `suggester`, compiled to " &
        "JavaScript. A word that is no tag is refused, and the line under the tags says why."],
    Message.NoteDropped: [Language.English: "The model can answer with a word that is no gismu " &
        "of the list. That word drops alone, and the report names it."],
    Message.NoteStorage: [Language.English: "The tags stay in this browser alone, and each tab " &
        "of it shares them. The command line tags the same thing for `tagger`."],

    Message.CardRegion: [Language.English: "Card of the word chosen"],
    Message.CardClose: [Language.English: "Close card"],
    Message.CardGismu: [Language.English: "gismu"],
    Message.CardRefused: [Language.English: "not a tag"],
    Message.CardMeanings: [Language.English: "As English, it leads to"],
    Message.CardFind: [Language.English: "Find things tagged so"],

    Message.SearchRegion: [Language.English: "Find things"],
    Message.SearchEntry: [Language.English: "Find by gismu, lujvo or English"],
    Message.SearchTerms: [Language.English: "How each term reads"],
    Message.SearchFound: [Language.English: "Things found"],
    Message.SearchEmpty: [Language.English: "No thing is tagged yet. Tag one, then find it here."],
    Message.SearchNone: [Language.English: "Nothing found. Each line above says why."],

    Message.StatusServer: [Language.English: "Sends text to suggester on this machine, which " &
        "asks with your key."],
    Message.StatusAsking: [Language.English: "Asking Claude…"],
    Message.StatusBlank: [Language.English: "Paste a text first."],
    Message.StatusRuntimeNone: [Language.English: "This view cannot ask Claude. Open the page on " &
        "claude.ai, signed in."],
    Message.StatusRuntimeRefused: [Language.English: "The page may not ask Claude for you. Allow " &
        "it to try again."],
    Message.StatusRuntimeLimited: [Language.English: "Claude is busy or your usage limit is " &
        "reached. Wait, then try again."],
    Message.StatusAnswerNone: [Language.English: "Claude gave no gismu of the list; report says " &
        "why."],
    Message.StatusRunNone: [Language.English: "No gismu of the list was kept; report says why."],
    Message.StatusRunUnread: [Language.English: "Page cannot read what suggester gave; report " &
        "says why."],

    Message.ProblemName: [Language.English: "Name the thing first: a path, a URL or a title, on " &
        "one line."],
    Message.ProblemIndex: [Language.English: "This page cannot read the index that this browser " &
        "keeps, so it leaves that index as it is. New tags last for this visit alone."],
    Message.ProblemStorage: [Language.English: "This browser does not keep the index, so new " &
        "tags last for this visit alone."],
  ]
    ## List words of each message that holds no value.

static:  # Refuse empty cell, which array takes as it takes any text.
  for message, words in LUT_WORDS_BY_MESSAGE:
    for language, text in words:
      doAssert text.strip.len > 0, "Message should hold words; got none for `" & $message &
          "` in `" & $language & "`."



#[ Form ]#

func stretched*(text: string): string =
  ## Lengthen text as other language can, and put it in brackets, for drive of page.
  let count = text.runeLen
  var tenths = 15
  for k in countdown(LENGTHS_STRETCHED.high, 0):
    if count <= LENGTHS_STRETCHED[k][0]: tenths = LENGTHS_STRETCHED[k][1]
  result = "[" & text
  while 10 * result.runeLen < tenths * count: result.add FILLER_STRETCHED
  result.add ']'


template given(text: string): string =
  ## Give words as page shows them: as they stand, or stretched where build asks for that.
  when IS_STRETCHED: text.stretched else: text


func plain(value: string): string =
  ## Give value of message without marks of lojban, which person can paste into name of thing.
  value.multiReplace(($MARKS_LOJBAN[0], ""), ($MARKS_LOJBAN[1], ""))


func lojban(value: string): string = MARKS_LOJBAN[0] & value.plain & MARKS_LOJBAN[1]
  ## Mark lojban inside message, so page names its language there.


func toMarkup*(text: string): string =
  ## Render words as markup: each span between backticks as code, and all else escaped.
  let spans = text.split('`')
  for k in 0..<spans.len:
    let escaped = spans[k].escapeMarkup
    result.add (if k mod 2 == 1: "<code>" & escaped & "</code>" else: escaped)



#[ Messages ]#

func words*(message: Message, language: Language): string =
  ## Give words of message that holds no value.
  LUT_WORDS_BY_MESSAGE[message][language].given


func percent*(language: Language, value: int): string =
  ## Write whole percent as language writes it.
  case language
  of Language.English: $value & "%"


func noticeHeld*(language: Language, name, tags: string): string =
  ## Say in bar that thing holds each tag given already.
  case language
  of Language.English: given(name.plain & " already holds " & tags.lojban & ".")


func noticeRemoved*(language: Language, name, tag: string): string =
  ## Say in bar that tag went from thing.
  case language
  of Language.English: given("Removed " & tag.lojban & " from " & name.plain & ".")


func noticeTagged*(language: Language, name, tags: string): string =
  ## Say in bar that thing took tags.
  case language
  of Language.English: given("Tagged " & name.plain & " with " & tags.lojban & ".")


func tagRemove*(language: Language, tag: string): string =
  ## Name button `×` that removes tag from thing, for screen reader.
  case language
  of Language.English: given("Remove " & tag.lojban)


func cardKeep*(language: Language, name: string): string =
  ## Name button that puts tag of card on thing; name is empty where thing has none yet.
  case language
  of Language.English: given(if name.len > 0: "Tag " & name.plain else: "Tag this thing")


func cardDrop*(language: Language, name: string): string =
  ## Name button that takes tag of card from thing, which has name since index holds it.
  case language
  of Language.English: given("Remove from " & name.plain)


func cardLujvo*(language: Language, count: int): string =
  ## Name kind of tag of several words, under title of card.
  case language
  of Language.English: given("lujvo of " & $count & (if count == 1: " word" else: " words"))


func cardSpelled*(language: Language, rafsi: string): string =
  ## Show rafsi that spell tag, on card.
  case language
  of Language.English: given("spelled " & rafsi.lojban)


func cardSure*(language: Language, value: int): string =
  ## Say with what confidence tag was suggested, on card.
  case language
  of Language.English: given("suggested at " & language.percent(value))


func cardTag*(language: Language, tanru: string): string =
  ## Show tag as its tanru, on card.
  case language
  of Language.English: given("tag " & tanru.lojban)


func cardWritten*(language: Language, text: string): string =
  ## Show form person wrote, on card, where it is not preferred form.
  case language
  of Language.English: given("written " & text.lojban)


func noteModels*(
  language: Language; model_page, effort_page, model_command, effort_command: string
): string =
  ## Say at foot of page which model page asks, and which `suggester` asks.
  case language
  of Language.English: given("This page asks `" & model_page.plain & "` at effort `" &
      effort_page.plain & "`, where `suggester` asks `" & model_command.plain & "` at effort `" &
      effort_command.plain &
      "` with a schema. The page has no schema, so its suggestions are unmeasured.")


func statusFailed*(language: Language, reason: string): string =
  ## Say that ask failed, with reason that runtime gave; empty where it gave none.
  case language
  of Language.English:
    given(
      if reason.len > 0: "Claude gave no answer: " & reason.plain
      else: "Claude gave no answer."
    )


func statusKept*(language: Language, count: int): string =
  ## Count gismu that page kept of answer; English writes one gismu and two gismu alike.
  case language
  of Language.English: given("Kept " & $count & " gismu.")


func statusRefused*(language: Language, code: int): string =
  ## Say that `suggester` refused to run, with its exit.
  case language
  of Language.English:
    given("Suggester refused to run, with exit " & $code & "; report says why.")


func statusRuntime*(language: Language, model, effort: string): string =
  ## Say which model button asks, where page can ask it.
  case language
  of Language.English:
    given("Asks " & model.plain & " at effort " & effort.plain & ", through your own Claude usage.")
