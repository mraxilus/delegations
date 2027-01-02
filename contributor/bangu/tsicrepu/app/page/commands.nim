## Find what person tells page by voice, and take it out of text that they speak.
##   Page cannot know what speech is for, so phrase between two pauses decides alone (#1935).
##     Phrase that is one of few known lines does what line says, and leaves text.
##     Every other phrase is text, also one that holds such line among more words.
##   Phrase is drawn as it is heard, so person reads whether page heard them.
##     Cost: command stands in text until pause after it is heard, about one second.
##   Phrase that page heard with doubt stays in text until person says yes, so no text is lost.
##     So does phrase near yes or no while page asks, which it takes as answer that it misheard.
##     Cost: yes that they type in place of it leaves that phrase there.
##   Line that empties page waits for yes too, since other person can speak as well.
##   Microphone alone tells commands; recording is text throughout.
##   Cost: person cannot write such line alone as text by voice. They type it in other program.
##   Module touches no element of page, so suite holds it with no browser.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[options, sequtils, strutils]

import ricysoho/lists/gismu

import ../../src/tsicrepu
import ./actions


type  #  Define what speech of microphone gives page.
  Command* = object  ## Define one command that person spoke.
    line*: string  ## Give line that they would type for it.
    is_doubted*: bool  ## Tell whether page heard it so badly that it asks, and keeps it as text.

  Sifted* = object  ## Define what part of speech does beside text that it adds.
    count_gone*: int  ## Count leaves at end of text that leave it again, before new ones come.
    is_text*: bool
      ## Tell whether part closed phrase of text, so person went on without answer.
      ##   Phrase with no clear syllable tells nothing, since noise of room makes such ones.
    command*: Option[Command]

  Doubt = object  ## Define end of text that command takes along once person says yes.
    line: string  ## Hold line that page doubts; empty where it doubts none.
    count, bytes: int  ## Count leaves of text since that command began, and bytes they take.

  Sieve* = object  ## Define state between parts of one text, whose bytes stay without gap.
    phrase: seq[Leaf]  ## Keep leaves since last pause.
    bytes_gone: int  ## Count bytes that left text, so later leaves stand as far before.
    doubt: Doubt

const
  LETTERS_SURE = 1.5
    ## Fix letters of line that can go wrong before page asks; unclear one counts half.
    ##   Two clear ones make other words, also in long line, as `ko jarco lo lisri` (show story).
  LETTERS_SURE_ANSWER = 0.5
    ## Fix same for yes and no, so `ko'i` and `co'i` are text, and `go'i` with unclear `g` is yes.
  SHARE_NEAR = 0.375
    ## Fix share of line from which phrase is text in any case.
    ##   `PROVENANCE.md`, Lines by voice, gives how near plain speech came.
  LEAD_LEAST = 1.0  ## Fix letters by which next line must stand further, before page asks.
  LETTERS_ROOT = 5  ## Count letters of each root word (CLL 4.4).
  LINES_ASKING = [$Action.Clear]  ## List lines that page asks about in any case.


func constructOthers(): seq[string] {.compileTime.} =
  ## Construct each phrase that differs from line by one letter, and is words of lojban too.
  ##   Root words are tried in place of each other, since list of other words has no end.
  ##     List holds small words too, which mostly make no sense there.
  ##   `do` stands in place of `ko`, since `do ciska` states what `ko ciska` asks for.
  for saying in SAYINGS:
    let words = saying.said.split(' ')
    if words[0] == "ko": result.add "do " & words[1..^1].join(" ")
    for at, word in words:
      for entry in LIST_GISMU:
        if entry.word.len != LETTERS_ROOT or word.len != LETTERS_ROOT: continue
        if zip(entry.word, word).countIt(it[0] != it[1]) == 1:
          result.add (words[0..<at] & entry.word & words[at+1..^1]).join(" ")


const PHRASES_OTHER* = constructOthers()
  ## Hold phrases that are text, though one letter parts them from line, as `ko citka` (eat).


func isAsking*(command: Command): bool = command.is_doubted or command.line in LINES_ASKING
  ## Tell whether page asks before it obeys.


func toCommand*(phrase: openArray[Leaf]; is_resting, is_asked: bool): Option[Command] =
  ## Find line that phrase says, out of ones that page offers now.
  ##   Answer counts only while page asks, and page that rests hears only what wakes it.
  let
    offered = SAYINGS.filterIt(
      case it.occasion
      of Occasion.Asked: is_asked
      of Occasion.Resting: is_resting
      of Occasion.Writing: not is_resting
    )
    found = phrase.findMatch(offered.mapIt(it.said))
  if found.isNone or found.get.share > SHARE_NEAR: return
  let (match, saying) = (found.get, offered[found.get.at])
  if phrase.findMatch(PHRASES_OTHER).get.letters < match.letters: return
  let letters_sure =
    if saying.occasion == Occasion.Asked: LETTERS_SURE_ANSWER else: LETTERS_SURE
  some Command(
    line: saying.line, is_doubted: match.letters > letters_sure or match.lead < LEAD_LEAST)


iterator parts*(leaves: openArray[Leaf]): seq[Leaf] =
  ## Cut leaves after each pause, so page obeys one phrase before it hears next one.
  var first = 0
  for at, leaf in leaves:
    if leaf.kind != KindLeaf.Pause and at < leaves.high: continue
    yield leaves[first..at]
    first = at + 1


func move(sieve: Sieve, leaves: var seq[Leaf]) =
  ## Move leaves before bytes that left text.
  ##   They are changed in place, since copy of them costs as much as their markup.
  if sieve.bytes_gone == 0: return
  for leaf in leaves.mitems:
    dec leaf.start, sieve.bytes_gone
    dec leaf.finish, sieve.bytes_gone


func sift*(sieve: var Sieve, part: var seq[Leaf]; is_resting, is_asked: bool): Sifted =
  ## Keep in part of speech what is text, and find command in phrase that its pause closes.
  ##   Caller gives one part of `parts` at once, and obeys it before next one.
  ##     So page rests or wakes only between phrases, and text holds all of open one or none.
  ##   Command goes with pause after it, so pause before it closes text.
  sieve.move part
  sieve.phrase.add part
  let count_before = sieve.phrase.len - part.len  # Text holds these, unless page rests.
  if is_resting: part = @[]
  if sieve.phrase[^1].kind != KindLeaf.Pause: return

  # Judge phrase, and take it out where it is no text.
  result.command = sieve.phrase.toCommand(is_resting, is_asked)
  let
    is_sure = result.command.isSome and not result.command.get.is_doubted
    bytes = sieve.phrase[^1].finish - sieve.phrase[0].start
  if is_resting: inc sieve.bytes_gone, bytes
  elif is_sure:
    part = @[]
    result.count_gone = count_before
    inc sieve.bytes_gone, bytes
    if sieve.doubt.line.len > 0 and result.command.get.line in [sieve.doubt.line, YES]:
      inc result.count_gone, sieve.doubt.count
      inc sieve.bytes_gone, sieve.doubt.bytes
    sieve.doubt = Doubt()
  else:
    # Doubted answer stands behind what it answers; other doubted line takes place of first one.
    result.is_text = result.command.isNone and sieve.phrase.anyIt(it.kind == KindLeaf.Syllable)
    if result.is_text: sieve.doubt = Doubt()
    elif result.command.isSome:
      let line = result.command.get.line
      if sieve.doubt.line.len == 0 or line notin [sieve.doubt.line, YES, NO]:
        sieve.doubt = Doubt(line: line)
    if sieve.doubt.line.len > 0:
      inc sieve.doubt.count, sieve.phrase.len
      inc sieve.doubt.bytes, bytes
  sieve.phrase = @[]


func pass*(sieve: var Sieve, leaves: var seq[Leaf]) =
  ## Move leaves of recording to their place, since its whole speech is text.
  sieve.move leaves
  (sieve.phrase, sieve.doubt) = (newSeq[Leaf](), Doubt())
