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
##     - gismu, lujvo and their English, name of thing, command, key and address.
##
##   Language has one member, so no two cells can share words.
##     Second language brings check of that, and control that chooses it (XIII.1, XIII.7).
##   Build with `-d:rictadni.stretched=true` gives each message longer, and in brackets.
##     Drive alone builds page so: words in no bracket stand in no table, and words that leave
##         their box would be cut in longer language.

{.experimental: "strictFuncs".}

import std/[options, strutils, unicode]

from ../src/rictadni/suggestions import escapeMarkup


type  #  Define words of page by message and language.
  Language* {.pure.} = enum  ## Define languages page shows, each by its tag of BCP 47.
    English = "en"

  Message* {.pure.} = enum  ## Define each message that holds no value, by part of page.
    # Say in bar what page holds, and offer its menu.
    BarAbout  ## Say after name of page what it holds, to screen reader.
    BarMenu  ## Offer menu, on button that opens it.
    BoardRegion  ## Name board of letters to screen reader.
    BoardDigits  ## Name group of digits to screen reader.
    BoardMarks  ## Name group of marks that end and part words.
    BoardBrackets  ## Name group of brackets and quote.
    BoardSigns  ## Name group of each other sign.
    BoardSpace  ## Offer to add space to text.
    BoardLine  ## Offer to begin next line of text.
    BoardBack  ## Offer to take last letter back.
    BoardDone  ## Offer to end text, and to do what Enter does in its field.
    VoiceStart  ## Offer to hear person, on button and in menu.
    VoiceStop  ## Offer to stop, on that button while page listens.
    VoiceListening  ## Say while page listens what person can say.
    VoiceWriting  ## Say while it writes what they say into text how to stop.
    VoiceNothing  ## Say that nothing stands where person named place or card.
    VoiceEnded  ## Say that page hears person no more, though they did not ask for that.
    VoiceFailed  ## Say that nothing hears person.
    VoiceClose  ## Offer to take away what page said last of voice.

    # Name thing, list its tags, take its text, and offer gismu suggested for it.
    ThingRegion  ## Name whole column to screen reader.
    ThingEntry  ## Name field of name of thing, and fill it while it is empty.
    TagsRegion  ## Name list of tags to screen reader.
    TagsEntry  ## Name field of new tags, and fill it while it is empty.
    TagsEntryHint  ## Explain that field to screen reader.
    TextEntry  ## Name field of text, and fill it while it is empty.
    TextSuggest  ## Offer to ask for gismu for text, on button.
    SuggestedRegion  ## Name list of gismu suggested to screen reader.
    SuggestedKeep  ## Offer to keep each of them as tag, on button.
    SuggestedExample  ## Say under them that they come from worked example.

    # Read word chosen, command or report, on card.
    CardRegion  ## Name place of card to screen reader.
    CardStart  ## Say under text what click on gismu does, until first card opens.
    CardClose  ## Name button `×` that closes card, to screen reader.
    CardGismu  ## Name kind of tag under title, where it is one gismu.
    CardRefused  ## Say there that word reads as no tag.
    CardMeanings  ## Show heading over meanings that English word leads to.
    CardFind  ## Offer to find things with tag of card, on button.
    CommandTitle  ## Name card of command of `tagger`.
    CommandHint  ## Say there that browser refused clipboard, and page selected command.
    ReportTitle  ## Name card of report of last ask.
    ReportHint  ## Say there whose words report has.

    # Find things and acts, in menu.
    MenuRegion  ## Name menu to screen reader.
    MenuEntry  ## Name field of search, and fill it while it is empty.
    MenuTerms  ## Name list that says how each word of query reads, to screen reader.
    MenuFound  ## Name list of things, acts and samples found, to screen reader.
    MenuSamples  ## Name row of texts to try, beside chips of their names.
    MenuSample  ## Say beside name of such text that menu found, what it is.
    MenuEmpty  ## Say that index holds no thing at all.
    MenuNone  ## Say that query finds no thing.
    MenuUndo  ## Offer to take last change of tags of thing in front back.
    MenuRedo  ## Offer to do change taken back again.
    MenuCopy  ## Offer to copy command that tags thing in front.
    MenuReport  ## Offer to read report of last ask.
    MenuClear  ## Offer to empty text.
    MenuRestore  ## Offer to put text back that act emptied, or that sample took place of.
    MenuProfile  ## Offer to show times of acts.
    MenuProfileHide  ## Offer to hide them, while they show.
    MenuBehind  ## Offer to let text run on behind card, while it wraps beside it.
    MenuWrap  ## Offer to wrap text beside card, while it runs on behind it.
    MenuSettings  ## Offer to open file of settings, and name its card.
    MenuAbout  ## Name fold of keys and sources, on line that opens it.
    KeyMenu  ## Say what key that opens menu does.
    KeyWalk  ## Say what keys that walk menu do.
    KeySuggest  ## Say what key that asks for gismu does.
    KeyListen  ## Say what key that starts and stops to hear does.
    KeyUndo  ## Say what key that takes last change of tags back does.
    KeyRedo  ## Say what keys that do it again do.
    KeyProfile  ## Say what key that shows times of acts does.
    KeyLines  ## Say what key that changes what text does beside card does.
    KeyClose  ## Say what key that closes menu, card or panel of times does.
    NoteStorage  ## Say in fold where tags stay.
    NoteVoice  ## Say in fold where voice goes.
    NoteWalk  ## Say in fold how few keys reach each control.
    NoteSource  ## Name there source of meanings, as Logical Language Group asks.
    NoteHistory  ## Name there link to authors of sample that is article.

    # Say what line of menu does, beside name that person types for it.
    HelpEffort  ## Say what setting `effort` changes.
    HelpFind  ## Say what `find` does with words after it.
    HelpLines  ## Say what setting `lines` changes.
    HelpModel  ## Say what setting `model` changes.
    HelpOpen  ## Say what `open` does with name after it.
    HelpPort  ## Say what setting `port` changes.
    HelpRead  ## Say what `read` does with word after it.
    HelpSample  ## Say what `sample` does with name after it.
    HelpService  ## Say what setting `service` changes.
    HelpTag  ## Say what `tag` does with words after it.
    HelpTimes  ## Say what setting `times` changes.
    HelpUntag  ## Say what `untag` does with word after it.
    HelpWrite  ## Say what `write` does with words after it.

    # Hold file of settings, on card.
    SettingsHint  ## Say what file holds, and that each change counts at once.
    SettingsEntry  ## Name field of text of file to screen reader.
    SettingsSave  ## Offer to give file to person, on button.
    SettingsOpen  ## Offer to take file of person, on button.
    SettingsReset  ## Offer file of new person, on button.
    SettingsBefore  ## Offer text that stood before other one took its place, on button.
    SettingsAsked  ## Say that person has yet to allow file.
    SettingsGiven  ## Say that browser has file.
    SettingsFailed  ## Say that browser gave person no file.
    SettingsForeign  ## Say that file chosen holds no settings of this project.
    SettingsReplaced  ## Say that other text took place of that of person.
    SettingsLost  ## Say that browser refuses to keep text.

    # Show times of acts, in panel of profile.
    ProfileTitle  ## Name panel, over rows of acts and to screen reader.
    ProfileTry  ## Offer to try each work at growing sizes, on button.
    ProfileBlank  ## Say what fills panel, while no act ended since it opened.
    WorkTag  ## Name act that keeps or removes tag.
    WorkRead  ## Name act that opens card of word.
    WorkMenu  ## Name act that opens menu, which lists each thing.
    WorkFind  ## Name act that lists what query finds, or opens thing of it.
    WorkAsk  ## Name act that writes prompt for text.
    WorkClaude  ## Name wait for model, which is no work of page.
    WorkAnswer  ## Name act that reads answer and draws gismu of it.
    WorkLoad  ## Name read of index as page loads.
    PartCode  ## Name part of act that code of `tagger` and `suggester` took.
    PartStorage  ## Name part that storage of index took.
    PartElements  ## Name part that drawing of elements took.
    PartBrowser  ## Name part that browser took till act was painted.
    SizesThings  ## Name sizes of index, in things, over their columns.
    SizesText  ## Name sizes of text, in KiB, over their columns.

    # Name last act in bar.
    NoticeKept  ## Say that thing took each tag.
    NoticeHeld  ## Say that thing holds each tag given already.
    NoticeRemoved  ## Say that tag went from thing.
    NoticeAbsent  ## Say that thing holds no tag that person asked to remove.
    NoticeUndone  ## Say that last change of tags was taken back.
    NoticeRedone  ## Say that change taken back was done again.
    NoticeCopied  ## Say that clipboard holds command.
    NoticeCopiedBare  ## Say so where command leaves out what suggestions said of its tags.
    NoticeLost  ## Say that browser refuses to keep value of setting.
    NoticePress  ## Say that browser lists files only after person presses key.
    NoticeLink  ## Say that page goes to other one only after person presses key.
    NoticeSetting  ## Say that file of settings holds value that `suggester` reads.

    # Say beside button of text what ask does, or why it failed.
    StatusServer  ## Say that ask goes to server on machine of person.
    StatusAsking  ## Say that ask is under way.
    StatusRuntimeNone  ## Say that page has no way to ask, i.e. it stands outside claude.ai.
    StatusRuntimeRefused  ## Say that person has not allowed page to ask.
    StatusRuntimeLimited  ## Say that service takes no more asks now.
    StatusAnswerNone  ## Say that answer held no gismu.
    StatusRunNone  ## Say that run of server kept no gismu.
    StatusRunUnread  ## Say that page cannot read what run of server printed.

    # Say under field what is wrong with what it holds, and under tags what is with index.
    ProblemName  ## Say that index can hold no thing of name given.
    ProblemText  ## Say that field of text holds none.
    ProblemIndex  ## Say that page cannot read text of storage; reason of reader follows.
    ProblemStorage  ## Say that browser refuses to keep index.

  Words = array[Language, string]  ## Define words of one message in each language.

const  #  Fix words of each message without value, language page shows, and marks inside words.
  LANGUAGE_PAGE* = Language.English  ## Hold language page shows.
  ATTRIBUTES_WORDS* = ["aria-label"]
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
    Message.BarAbout: [Language.English: "tags in Lojban"],
    Message.BarMenu: [Language.English: "Menu"],
    Message.BoardRegion: [Language.English: "Letters to choose from"],
    Message.BoardDigits: [Language.English: "Digits"],
    Message.BoardMarks: [Language.English: "Marks between words"],
    Message.BoardBrackets: [Language.English: "Quote and brackets"],
    Message.BoardSigns: [Language.English: "Other signs"],
    Message.BoardSpace: [Language.English: "Space"],
    Message.BoardLine: [Language.English: "New line"],
    Message.BoardBack: [Language.English: "Take back"],
    Message.BoardDone: [Language.English: "Done"],
    Message.VoiceStart: [Language.English: "Speak"],
    Message.VoiceStop: [Language.English: "Stop listening"],
    Message.VoiceListening: [Language.English: "Listening. Say a line of the menu, or the words " &
        "of a button."],
    Message.VoiceWriting: [Language.English: "Writing into the text. Say “done” to stop, or " &
        "“scratch that” to take a line back."],
    Message.VoiceNothing: [Language.English: "Nothing here answers to that."],
    Message.VoiceEnded: [Language.English: "Nobody listens any more. Press the microphone to " &
        "go on."],
    Message.VoiceFailed: [Language.English: "Nothing hears you: the microphone or the speech " &
        "service refused."],
    Message.VoiceClose: [Language.English: "Close"],

    Message.ThingRegion: [Language.English: "Thing to tag"],
    Message.ThingEntry: [Language.English: "name the thing: a path, a URL or a title"],
    Message.TagsRegion: [Language.English: "Tags"],
    Message.TagsEntry: [Language.English: "add gismu or lujvo"],
    Message.TagsEntryHint: [Language.English: "Put a space between two tags, then press Enter."],
    Message.TextEntry: [Language.English: "paste a text to get gismu for it"],
    Message.TextSuggest: [Language.English: "Suggest gismu"],
    Message.SuggestedRegion: [Language.English: "Suggested gismu"],
    Message.SuggestedKeep: [Language.English: "Keep all"],
    Message.SuggestedExample: [Language.English: "Worked example `alice`, whose answer is " &
        "illustrative."],

    Message.CardRegion: [Language.English: "Card of the word chosen"],
    Message.CardStart: [Language.English: "Click a gismu to keep it as a tag and read it. " &
        "Click it again to drop it. Its bar is how many of 100 searches for the text name it, as " &
        "the model judges it."],
    Message.CardClose: [Language.English: "Close card"],
    Message.CardGismu: [Language.English: "gismu"],
    Message.CardRefused: [Language.English: "not a tag"],
    Message.CardMeanings: [Language.English: "As English, it leads to"],
    Message.CardFind: [Language.English: "Find things tagged so"],
    Message.CommandTitle: [Language.English: "Command"],
    Message.CommandHint: [Language.English: "The browser refused the clipboard. Copy the command " &
        "with your keyboard."],
    Message.ReportTitle: [Language.English: "Report of the last suggestion"],
    Message.ReportHint: [Language.English: "As suggester prints it"],

    Message.MenuRegion: [Language.English: "Menu"],
    Message.MenuEntry: [Language.English: "Search things, acts and samples"],
    Message.MenuTerms: [Language.English: "How each term reads"],
    Message.MenuFound: [Language.English: "Things, acts and samples"],
    Message.MenuSamples: [Language.English: "Samples"],
    Message.MenuSample: [Language.English: "sample"],
    Message.MenuEmpty: [Language.English: "No thing is tagged yet. Tag one, then find it here."],
    Message.MenuNone: [Language.English: "No thing found. Each line above says why."],
    Message.MenuUndo: [Language.English: "Undo last change of these tags"],
    Message.MenuRedo: [Language.English: "Redo last change of these tags"],
    Message.MenuCopy: [Language.English: "Copy as command of tagger"],
    Message.MenuReport: [Language.English: "Report of last suggestion"],
    Message.MenuClear: [Language.English: "Empty the text"],
    Message.MenuRestore: [Language.English: "Bring your last text back"],
    Message.MenuProfile: [Language.English: "Show times of each act"],
    Message.MenuProfileHide: [Language.English: "Hide times of each act"],
    Message.MenuBehind: [Language.English: "Run text on behind card"],
    Message.MenuWrap: [Language.English: "Wrap text beside card"],
    Message.MenuSettings: [Language.English: "Settings"],
    Message.MenuAbout: [Language.English: "Keys and sources"],
    Message.KeyMenu: [Language.English: "this menu"],
    Message.KeyWalk: [Language.English: "move in this menu, and choose"],
    Message.KeySuggest: [Language.English: "suggest gismu for the text"],
    Message.KeyListen: [Language.English: "listen to you, or stop"],
    Message.KeyUndo: [Language.English: "undo last change of these tags"],
    Message.KeyRedo: [Language.English: "redo it"],
    Message.KeyProfile: [Language.English: "show times of each act, or hide them"],
    Message.KeyLines: [Language.English: "wrap text beside card, or run it on behind"],
    Message.KeyClose: [Language.English: "close menu, card or times"],
    Message.NoteStorage: [Language.English: "The tags stay in this browser alone, and each tab " &
        "of it shares them."],
    Message.NoteVoice: [Language.English: "Your voice goes to whoever hears for this page, as " &
        "the maker of this browser. They hear English alone."],
    Message.NoteWalk: [Language.English: "Three keys can reach all of this page, once somebody " &
        "writes them in Settings: `(key \"F2\" (next))`, and two more for `take` and `leave`. " &
        "In a field, `take` opens letters to choose from."],
    Message.NoteSource: [Language.English: "Meanings come from the word lists of Logical " &
        "Language Group, Inc., 2904 Beau Lane, Fairfax VA 22031 USA, which placed them in the " &
        "public domain. The group is a source of more information on the lists and on Lojban."],
    Message.NoteHistory: [Language.English: "authors"],

    Message.HelpEffort: [Language.English: "how long the model of suggester thinks"],
    Message.HelpFind: [Language.English: "list things that have each of these tags"],
    Message.HelpLines: [Language.English: "what the text does beside an open card"],
    Message.HelpModel: [Language.English: "the model that suggester asks"],
    Message.HelpOpen: [Language.English: "put the thing of this name in front"],
    Message.HelpPort: [Language.English: "the port that suggester serves this page on"],
    Message.HelpRead: [Language.English: "read what this word means as a tag"],
    Message.HelpSample: [Language.English: "try the page on the sample of this name"],
    Message.HelpService: [Language.English: "the service that suggester asks"],
    Message.HelpTag: [Language.English: "tag the thing in front with each of these words"],
    Message.HelpTimes: [Language.English: "how long each act takes, in a panel"],
    Message.HelpUntag: [Language.English: "take each of these tags from the thing in front"],
    Message.HelpWrite: [Language.English: "add these words to the text"],

    Message.SettingsHint: [Language.English: "Each change counts at once. Suggester reads this " &
        "file too, so save it for your command line. Type a setting in the menu, as " &
        "`effort high`, and it stands here."],
    Message.SettingsEntry: [Language.English: "File of settings"],
    Message.SettingsSave: [Language.English: "Save as file"],
    Message.SettingsOpen: [Language.English: "Open a file"],
    Message.SettingsReset: [Language.English: "Start over"],
    Message.SettingsBefore: [Language.English: "Bring back the text before"],
    Message.SettingsAsked: [Language.English: "Claude asks you whether to save the file."],
    Message.SettingsGiven: [Language.English: "Your browser has the file."],
    Message.SettingsFailed: [Language.English: "The file was not saved. Copy the text instead."],
    Message.SettingsForeign: [Language.English: "That file holds no settings of this page, so " &
        "nothing changed."],

    Message.SettingsReplaced: [Language.English: "This text counts now. The button after the " &
        "others brings back the one before it."],
    Message.SettingsLost: [Language.English: "This browser does not keep this text, so it holds " &
        "for this visit alone. Save it as a file."],

    Message.ProfileTitle: [Language.English: "Times in ms"],
    Message.ProfileTry: [Language.English: "Try sizes"],
    Message.ProfileBlank: [Language.English: "Do an act, and its time stands here."],
    Message.WorkTag: [Language.English: "tag"],
    Message.WorkRead: [Language.English: "read"],
    Message.WorkMenu: [Language.English: "open menu"],
    Message.WorkFind: [Language.English: "find"],
    Message.WorkAsk: [Language.English: "ask"],
    Message.WorkClaude: [Language.English: "wait for Claude"],
    Message.WorkAnswer: [Language.English: "answer"],
    Message.WorkLoad: [Language.English: "load"],
    Message.PartCode: [Language.English: "tagger"],
    Message.PartStorage: [Language.English: "storage"],
    Message.PartElements: [Language.English: "drawing"],
    Message.PartBrowser: [Language.English: "browser"],
    Message.SizesThings: [Language.English: "by things"],
    Message.SizesText: [Language.English: "by KiB of text"],

    Message.NoticeKept: [Language.English: "Kept."],
    Message.NoticeHeld: [Language.English: "Kept already."],
    Message.NoticeRemoved: [Language.English: "Removed."],
    Message.NoticeAbsent: [Language.English: "No such tag here."],
    Message.NoticeUndone: [Language.English: "Undone."],
    Message.NoticeRedone: [Language.English: "Redone."],
    Message.NoticeCopied: [Language.English: "Copied."],
    Message.NoticeCopiedBare: [Language.English: "Copied. The command holds the tags alone, and " &
        "not the English that came with them."],
    Message.NoticeLost: [Language.English: "Not kept: this browser keeps no settings."],
    Message.NoticePress: [Language.English: "Press Enter to choose the file."],
    Message.NoticeLink: [Language.English: "Press Enter to leave for that page."],
    Message.NoticeSetting: [Language.English: "Kept in settings, for suggester."],

    Message.StatusServer: [Language.English: "Sends text to suggester on this machine, which " &
        "asks with your key."],
    Message.StatusAsking: [Language.English: "Asking Claude…"],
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
    Message.ProblemText: [Language.English: "Paste a text first."],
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


func whole*(language: Language, value: int): string =
  ## Write whole number as language writes it, with its digits in groups of three.
  case language
  of Language.English: insertSep($value, ',')


func milliseconds*(language: Language, value: float): string =
  ## Write time in milliseconds as language writes it, with one digit after its mark below 100.
  case language
  of Language.English:
    if value < 99.95: value.formatFloat(ffDecimal, 1) else: language.whole(value.toInt)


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


func cardSuggested*(language: Language; gloss: string; confidence: Option[int]): string =
  ## Say with what gloss and what confidence tag was suggested, on card.
  ##   Gloss is empty where index kept none, and confidence is none where model gave none.
  ##   Gloss is English in every language of page, so quote marks set it apart.
  let chance = if confidence.isSome: language.percent(confidence.get) else: ""
  case language
  of Language.English: given(
    if gloss.len == 0: "suggested at " & chance
    elif confidence.isNone: "suggested as “" & gloss.plain & "”"
    else: "suggested as “" & gloss.plain & "”, at " & chance
  )


func noticeTags*(language: Language, tags: string): string =
  ## Say what tags thing has after step of undo, for screen reader; tags are empty where none is.
  case language
  of Language.English: given(if tags.len > 0: "Tags now: " & tags.lojban else: "No tag now")


func cardTag*(language: Language, tanru: string): string =
  ## Show tag as its tanru, on card.
  case language
  of Language.English: given("tag " & tanru.lojban)


func cardWritten*(language: Language, text: string): string =
  ## Show form person wrote, on card, where it is not preferred form.
  case language
  of Language.English: given("written " & text.lojban)


func splitNamed*(language: Language; code, storage, elements, browser: float): string =
  ## Name each part of time of act with its milliseconds, for person who cannot tell its colours.
  ##   Names are those of legend, i.e. `PartCode` to `PartBrowser`.
  template ms(value: float): string = language.milliseconds(value)
    ## Write time as language writes it.
  case language
  of Language.English:
    given("tagger " & code.ms & ", storage " & storage.ms & ", drawing " & elements.ms &
        ", browser " & browser.ms)


func noteArticle*(language: Language, title: string): string =
  ## Say in fold of menu where sample comes from that is article, and what page leaves out of it,
  ##   as its licence asks.
  case language
  of Language.English: given("The sample " & title.lojban & " is the article of that name in the " &
      "Lojban Wikipedia, without its headings and markup.")


func noteModels*(
  language: Language; model_page, effort_page, model_command, effort_command: string
): string =
  ## Say in fold of menu which model page asks, and which `suggester` asks.
  case language
  of Language.English: given("This page asks `" & model_page.plain & "` at effort `" &
      effort_page.plain & "`, where `suggester` asks `" & model_command.plain & "` at effort `" &
      effort_command.plain &
      "` with a schema. The page has no schema, so its suggestions are unmeasured.")


func noteRevision*(language: Language, revision: int): string =
  ## Name link to revision of that article, by its number, which is name and takes no groups.
  case language
  of Language.English: given("revision " & $revision)


func noteRounds*(language: Language, count: int): string =
  ## Say over table of sizes which runs its two figures are, of so many.
  case language
  of Language.English: given("The slowest of " & $count & (if count == 1: " run" else: " runs") &
      ", then the middle one.")


func noteWork*(language: Language; name, source: string): string =
  ## Say in fold of menu whose translation sample is, and what page leaves out of it.
  ##   Reader of `ricysoho` drops each mark that CLL does not describe (`tools/translations.nim`).
  case language
  of Language.English: given("The sample " & name.lojban & " is this translation, without most " &
      "of its punctuation, as quotation marks and brackets: " & source.plain & ".")


func voiceWhich*(language: Language, names: openArray[string]): string =
  ## Ask which of buttons person means, whose names open alike, each with its place.
  ##   Words that part them can be lojban, which no speech of browser writes, so place answers too.
  case language
  of Language.English:
    var named: seq[string]
    for k, name in names: named.add $(k + 1) & " " & name.plain
    given("Say “take” and a number: " & named.join(", ") & ".")


func settingsKey*(language: Language; line: int; chord, known: string): string =
  ## Say that page knows no key of name that line of file of settings gives, and name that it
  ##   knows; empty where it knows none.
  case language
  of Language.English:
    given(
      if known.len > 0:
        "Line " & $line & ": this page knows no key `" & chord.plain & "`. Write `" & known & "`."
      else: "Line " & $line & ": this page knows no key `" & chord.plain & "`."
    )


func settingsMoving*(language: Language; line: int; chord: string): string =
  ## Say that key on line of file of settings moves focus, so page gives it to no act.
  case language
  of Language.English:
    given("Line " & $line & ": `" & chord.plain & "` moves from control to control, so no act " &
        "can have it.")


func settingsProblem*(language: Language; line: int; problem: string): string =
  ## Say what `tailor` finds wrong with line of file of settings; its words are in `language` too.
  case language
  of Language.English: given("Line " & $line & ": " & problem.plain)


func boardCapitals*(language: Language; first, last: char): string =
  ## Name group of capitals to screen reader, which says them as it says small letters.
  case language
  of Language.English: given("Capitals " & first & " to " & last)


func settingsWalking*(language: Language; line: int; chord: string): string =
  ## Say that field keeps key, so walk would end there, and name kind of key that it does not.
  case language
  of Language.English:
    given("Line " & $line & ": a field keeps `" & chord.plain & "` for itself, so the walk " &
        "would end there. It keeps no key as `F2` or `Alt+J`.")


func settingsHeld*(language: Language, signals: openArray[string]): string =
  ## Say that text gives those steps of walk no key, and that keys of before go on meanwhile.
  case language
  of Language.English:
    var named = ""
    for at, signal in signals:
      if at > 0: named.add (if at == signals.high: " and " else: ", ")
      named.add "`" & signal.plain & "`"
    given("This text gives no key to " & named & ". " &
        (if signals.len == 1: "The key of before stays" else: "The keys of before stay") &
        " until you close this page.")


func settingsSignal*(language: Language; line: int; signal: string): string =
  ## Say that key on line of file of settings calls word of `tailor` that page does nothing at.
  case language
  of Language.English:
    given("Line " & $line & ": this page does nothing at `" & signal.plain & "`.")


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
