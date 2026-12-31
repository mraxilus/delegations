## Hold every word that page of forecasts shows, by message and language (Article XIII).
##   Shell holds token `@WORD:<Message>@`, and page draws rest, so no word stands twice.
##   Name of role is no word: it is string that its branch writes.
##
##   False voice dresses each message in brackets, and makes it longer.
##     Drive reads page in it: word with no brackets came past table, and long one leaves its box.
##     It is field of `Voice` and no member of `Language`, since member would ship with page.

{.experimental: "strictFuncs".}

import std/[math, strformat, strutils, times]


type  #  Define words of page by message and language.
  Language* {.pure.} = enum  ## Define languages that page shows, each by its tag of BCP 47.
    English = "en"

  Voice* = object  ## Define how page speaks: its language, or same words dressed for drive.
    language*: Language  ## Hold language of words.
    is_dressed*: bool  ## Tell whether each message stands in brackets, and longer.

  Message* {.pure.} = enum  ## Define each message that holds no value, by place that shows it.
    # Head of page: its title, text that search of claude.ai reads, and path above its heading.
    Title, Search, NameRepository, NameDomain, NameProject
    # Curve of all delegates: how to read it, its name for who hears it, and names of its axes.
    LineCurve, LineColours, NameAll, AxisSaid, AxisHeld
    # Four figures beside it: what each one counts, and mark to read it against.
    UnitCareful, UnitSure, UnitOrder, UnitRange, UnitGain
    MarkGap, MarkOrder, MarkRange, MarkGain
    # Table of roles: key of its marks, and head and note of each column.
    HeadRoles, LineRoles, KeyGood, KeyShort, KeyUnclear, KeyBand, KeyGoal
    ColumnRole, ColumnClaims, ColumnGap, ColumnOrder, ColumnRange, ColumnGain
    NoteGap, NoteOrder, NoteRange, NoteGain
    NameRoot  # Row of root curator, whose role string is `curator` alone.
    # Curve of each role, and weeks of all.
    HeadCurves, HeadWeeks
    # What figures cannot show.
    HeadLimits
    LimitBestHead, LimitBest, LimitChangeHead, LimitChange, LimitMarksHead
    LimitBandHead, LimitPeopleHead, LimitPeople, LimitRolledHead
    HeadSources

  Words = array[Language, string]  ## Define words of one message in each language.


const  #  Hold language of page, and its words.
  LANGUAGE_PAGE* = Language.English  ## Hold language that page shows; table holds no other.
  MINUS* = "\u2212"  ## Hold sign of negative number, as wide as plus.
  LUT_WORDS_BY_MESSAGE*: array[Message, Words] = [
    Message.Title: [Language.English: "Delegations › Curator › Knower"],
    Message.Search: [
      Language.English: "How well AI delegates forecast the work of their subagents, measured as " &
          "studies of superforecasters measure people. One curve of all claims, a table with a " &
          "row for each role, a small curve for each, and the weeks. A calibration dashboard " &
          "with blue dots, orange diamonds and grey rings."
    ],
    Message.NameRepository: [Language.English: "Delegations"],
    Message.NameDomain: [Language.English: "Curator"],
    Message.NameProject: [Language.English: "Knower"],
    Message.LineCurve: [
      Language.English: "Before each piece of work, a delegate says how sure it is of each " &
          "claim. Each mark joins claims of about the same figure, and a larger one holds more. " &
          "On the dashed line, they come true as often as the delegates said."
    ],
    Message.LineColours: [
      Language.English: "If each figure were right, luck alone would keep most marks on their " &
          "grey bars. An orange diamond has its centre off its bar, and a grey ring has a bar " &
          "too long for a clear answer. Above the line, delegates were too careful, and below " &
          "it too sure."
    ],
    Message.NameAll: [Language.English: "all delegates"],
    Message.AxisSaid: [Language.English: "what the delegate said"],
    Message.AxisHeld: [Language.English: "how often it came true"],
    Message.UnitCareful: [Language.English: "points too careful"],
    Message.UnitSure: [Language.English: "points too sure"],
    Message.UnitOrder: [Language.English: "of 100 pairs in the right order"],
    Message.UnitRange: [Language.English: "of results inside their range"],
    Message.UnitGain: [Language.English: "points of score over the past share"],
    Message.MarkGap: [
      Language.English: "Superforecasters are off by 1 point, and other forecasters by 4."
    ],
    Message.MarkOrder: [
      Language.English: "A pair is one claim that came true and one of its kind that failed. " &
          "The true one should carry the higher figure. A coin gets 50."
    ],
    Message.MarkRange: [
      Language.English: "Each range should hold its result 90 times in 100."
    ],
    Message.MarkGain: [
      Language.English: "The past share is how often such claims came true before, in other " &
          "projects. At 0, the figures of delegates score as well as that share alone."
    ],
    Message.HeadRoles: [Language.English: "The delegates of each role"],
    Message.LineRoles: [
      Language.English: "A row joins every delegate that held one role, which is one project for " &
          "most rows."
    ],
    Message.KeyGood: [Language.English: "good"],
    Message.KeyShort: [Language.English: "falls short"],
    Message.KeyUnclear: [Language.English: "no clear answer yet"],
    Message.KeyBand: [Language.English: "90% band: where the true value most likely lies"],
    Message.KeyGoal: [Language.English: "the goal, or the value to pass"],
    Message.ColumnRole: [Language.English: "Role"],
    Message.ColumnClaims: [Language.English: "Claims"],
    Message.ColumnGap: [Language.English: "Points off"],
    Message.ColumnOrder: [Language.English: "Right order"],
    Message.ColumnRange: [Language.English: "Results in range"],
    Message.ColumnGain: [Language.English: "Over past share"],
    Message.NoteGap: [Language.English: "goal 0, plus is too careful"],
    Message.NoteOrder: [Language.English: "of 100 pairs, a coin gets 50"],
    Message.NoteRange: [Language.English: "goal 90%"],
    Message.NoteGain: [Language.English: "points of score, 0 to pass"],
    Message.NameRoot: [Language.English: "root curator"],
    Message.HeadCurves: [Language.English: "The curve of each role"],
    Message.HeadWeeks: [Language.English: "Week by week, all delegates"],
    Message.HeadLimits: [Language.English: "What these figures cannot show"],
    Message.LimitBestHead: [Language.English: "Who is best."],
    Message.LimitBest: [
      Language.English: "No two delegates answer the same question, so the rows stand by count " &
          "of claims and give no rank."
    ],
    Message.LimitChangeHead: [Language.English: "How a delegate changes its mind."],
    Message.LimitChange: [
      Language.English: "Superforecasters update a forecast often. Here, each claim is stated " &
          "once and never changed."
    ],
    Message.LimitMarksHead: [Language.English: "Whether each mark is right."],
    Message.LimitBandHead: [Language.English: "Small differences between small counts."],
    Message.LimitPeopleHead: [Language.English: "How far this compares with people."],
    Message.LimitPeople: [
      Language.English: "Superforecasters answered questions on world events, on a scale from 0% " &
          "to 100%. Delegates forecast the work of their subagents, and the page turns each " &
          "claim to its side above 50%."
    ],
    Message.LimitRolledHead: [Language.English: "What came before."],
    Message.HeadSources: [Language.English: "Sources"],
  ]
    ## Hold words of each message in each language.



#[ Dressing ]#

func dressed(text: string, voice: Voice): string =
  ## Give text as voice speaks it: plain, or in brackets and longer by half or more.
  ##   It grows as long word of other language does: threefold up to 10 characters, twofold up to
  ##       30, and by half past that (GUIDE.md, How to show words).
  if not voice.is_dressed: return text
  let
    count =
      if text.len <= 10: 2 * text.len
      elif text.len <= 30: text.len
      else: ceilDiv(text.len, 2)
    words = text.splitWhitespace
  var longer = text
  while longer.len < text.len + count:
    longer.add " " & words[(longer.len + text.len) mod words.len]
  "[" & longer & "]"


func words*(voice: Voice, message: Message): string =
  ## Give words of message.
  LUT_WORDS_BY_MESSAGE[message][voice.language].dressed(voice)



#[ Values ]#

func countShown*(voice: Voice, count: int): string =
  ## Write count, with mark between its thousands.
  case voice.language
  of Language.English: ($count).insertSep(',')


func percentShown*(voice: Voice, share: float): string =
  ## Write share as whole percent.
  case voice.language
  of Language.English: &"{int(round(100 * share))}%"


func signed(value: float, decimals: range[0..1]): string =
  ## Write number with its sign; one that rounds to 0 takes none.
  let text = formatFloat(abs(value), ffDecimal, decimals).strip(chars = {'.'}, leading = false)
  if text.parseFloat == 0: text elif value > 0: "+" & text else: MINUS & text


func pointsShown*(voice: Voice, points: float, decimals: range[0..1] = 0): string =
  ## Write points with their sign, so side of 0 shows.
  case voice.language
  of Language.English: points.signed(decimals)


func pairsShown*(voice: Voice, share: float): string =
  ## Write share of pairs as count out of 100.
  case voice.language
  of Language.English: $int(round(100 * share))


proc dayShown*(voice: Voice, date: string, has_year = true): string =
  ## Write day that log names, as `2026-12-28`, with its month as word.
  let day = date.parse("yyyy-MM-dd", utc())
  case voice.language
  of Language.English: day.format(if has_year: "d MMMM yyyy" else: "d MMM")



#[ Sentences ]#

func headline*(voice: Voice; stated, held: float): string =
  ## Say what whole page finds: mean figure, and share that came true.
  case voice.language
  of Language.English:
    let (said, came) = (voice.percentShown(stated), voice.percentShown(held))
    (&"Delegates say {said} on average, and {came} comes true").dressed(voice)


proc countsShown*(voice: Voice; claims, ranges, roles: int; first, last: string): string =
  ## Say what page reads: how many claims and ranges, of how many roles, and from when.
  case voice.language
  of Language.English:
    let
      whose = (if roles == 1: "1 role" else: &"{voice.countShown(roles)} roles")
      claimed = (if claims == 1: "1 claim" else: &"{voice.countShown(claims)} claims")
      ranged = (if ranges == 1: "1 range" else: &"{voice.countShown(ranges)} ranges")
    (&"{claimed} and {ranged} in {whose}, {voice.dayShown(first)} to {voice.dayShown(last)}.")
      .dressed(voice)


func fewShown*(voice: Voice; roles, claims, least: int): string =
  ## Say which roles take no row, and where their claims count.
  case voice.language
  of Language.English:
    let text =
      if roles == 1: &"1 more role has under {least} claims, {voice.countShown(claims)} in all. " &
        "It takes no row, and counts in the figures of all delegates."
      else: &"{roles} more roles have under {least} claims each, {voice.countShown(claims)} in " &
        "all. They take no row, and count in the figures of all delegates."
    text.dressed(voice)


func outsideShown*(voice: Voice; outside, dots: int; lucky: float): string =
  ## Say how many marks of curves of roles left their bars, and how many luck alone would take.
  case voice.language
  of Language.English:
    let
      left = (if outside == 1: "1 has" else: &"{outside} have")
      own = (if dots == 1: "the 1 mark" else: &"the {dots} marks")
      taken = voice.countShown(int(round(lucky)))
    (&"Read each one as the first curve. Of {own} here, {left} left the grey bar. If each " &
      &"figure were right, luck would take about {taken}. A role of few claims has few marks.")
      .dressed(voice)


proc weeksShown*(
  voice: Voice; ranges_first, monday_young: string; claims_last: int; has_earlier: bool
): string =
  ## Say how to read weeks, and where earlier ones have no mark.
  ##   Sentence counts none of them, since week of few claims never had mark, and roll takes claims.
  ##   First day names week that ranges start in, where others came before it.
  ##   Second day names week that runs but holds too few claims for mark; empty where last mark is
  ##       of week that runs.
  case voice.language
  of Language.English:
    let
      ranges =
        if ranges_first.len == 0: ""
        else: &" Ranges of 90% start in the week of {voice.dayShown(ranges_first, false)}."
      cut =
        if has_earlier: " Earlier weeks have no mark here. Claims that the logs still hold from " &
          "them count in every other figure."
        else: ""
      claims = (if claims_last == 1: "1 claim" else: &"{voice.countShown(claims_last)} claims")
      young =
        if monday_young.len == 0: &"The last week holds {claims} so far."
        else: &"The week of {voice.dayShown(monday_young, false)} has too few claims for a mark " &
          "yet."
    (&"Each mark is one week, by its Monday.{cut}{ranges} {young}").dressed(voice)


proc weekShown*(voice: Voice; monday, value, low, high: string): string =
  ## Say value and band of one week, for person who points at it.
  case voice.language
  of Language.English:
    (&"Week of {voice.dayShown(monday, false)}: {value}, 90% band {low} to {high}").dressed(voice)


proc seriesShown*(
  voice: Voice; head: string; weeks: openArray[tuple[monday, value, verdict: string]]
): string =
  ## Say value and verdict of each week of one trait, for person who hears page.
  case voice.language
  of Language.English:
    var text = &"{head}, week by week: "
    for i, week in weeks:
      if i > 0: text.add "; "
      text.add &"{voice.dayShown(week.monday, false)} {week.value}, {week.verdict}"
    text.dressed(voice)


proc rolledShown*(voice: Voice; claims: int; last: string): string =
  ## Say which claims page leaves out, since logs keep no more than their sums; day names last one.
  ##   Each log rolls on its own, so weeks up to that day can hold claims of some roles alone.
  case voice.language
  of Language.English:
    let
      text =
        if claims == 1: &"1 older claim, of {voice.dayShown(last)}, is folded into sums. No " &
          "figure here counts it, so the week of that day misses it."
        else: &"{voice.countShown(claims)} older claims, up to {voice.dayShown(last)}, are " &
          "folded into sums. No figure here counts them, so weeks up to that day miss claims."
    text.dressed(voice)


func bandsShown*(voice: Voice; claims_dot, claims, parts: int): string =
  ## Say how few claims make band unsure, and from how many each kind of mark answers.
  ##   Counts are least claims of mark of curve, then least claims and least calls of other marks.
  case voice.language
  of Language.English:
    (&"Under 100 claims, a band is a little too narrow. A mark of a curve joins {claims_dot} " &
      &"claims or more. For a clear answer, any other mark needs {claims} claims or ranges, from " &
      &"{parts} pieces of work. Right order also needs {parts} claims that came true and {parts} " &
      "that failed.").dressed(voice)


func marksShown*(voice: Voice; refused, hits: int; points: float): string =
  ## Say how often second reader refused mark of delegate, and what that leaves unsure.
  ##   Points say how much too careful all delegates could read by it.
  ##   Roll can take each claim that second reader checked, so none of them leaves warning alone.
  case voice.language
  of Language.English:
    if hits == 0:
      return ("Each delegate marks its own claims. No second reader checked those on this page " &
        "that were marked as true.").dressed(voice)
    let
      much = voice.countShown(int(round(points)))
      unit = (if much == "1": "point" else: "points")
    (&"Each delegate marks its own claims. A second reader checked {voice.countShown(hits)} that " &
      &"were marked as true, and refused {voice.countShown(refused)}. So delegates can be about " &
      &"{much} {unit} less careful than the page says.").dressed(voice)


func bandShown*(voice: Voice; low, high: string): string =
  ## Say between which values band lies.
  case voice.language
  of Language.English: (&"90% band: {low} to {high}").dressed(voice)


func dotShown*(voice: Voice; figure, share, low, high: float; count: int): string =
  ## Say what one dot of curve holds, for person who points at it or hears it.
  case voice.language
  of Language.English:
    let claims = (if count == 1: "1 claim" else: &"{voice.countShown(count)} claims")
    (&"Said {voice.percentShown(figure)}, came true {voice.percentShown(share)}, {claims}. " &
      &"Were each figure right, luck gives {voice.percentShown(low)} to " &
      &"{voice.percentShown(high)}.").dressed(voice)


func curveShown*(voice: Voice; name: string; dots, outside: int): string =
  ## Say what curve of delegate shows, for person who hears page.
  case voice.language
  of Language.English:
    let own = (if dots == 1: "1 mark" else: &"{dots} marks")
    (&"Curve of {name}: {outside} of {own} outside the grey bar").dressed(voice)


func builtShown*(voice: Voice, commit: string): string =
  ## Say which logs page reads.
  case voice.language
  of Language.English: (&"Drawn from the logs of claims at commit {commit}.").dressed(voice)
