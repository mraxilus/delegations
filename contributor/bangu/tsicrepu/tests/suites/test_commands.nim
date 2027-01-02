## Hold what page takes as command out of speech, and that rest stays text with no gap.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[options, random, sequtils, strutils, unittest]

import ricysoho
import tailor/[dialogues, lines, texts]

import ../../app/page/[actions, commands]
import ../../src/tsicrepu
import ./speaker


const  #  Fix speech that suite sorts.
  PHRASES_NEAR = ["ko'i", "co'i", "na go'i ra"]
    ## Hold phrases that are text, but stand near yes or no where page asks.
  PHRASES = @[
    "mi klama lo zarci", "coi", "ko sisti fa do", "lo nu ko sisti", "ua nai", "ko citka", "ko cisma"
  ] & @PHRASES_NEAR
    ## Hold each phrase that is text: two hold line of command among more words, and two are one
    ##   letter from one.
  DOUBTED = {"ko sosta": $Action.Stop, "ko mapra": $Action.Close, "ko rajgai": $Action.Save}
    ## Hold phrases that page hears as line with doubt.
  COUNT_SPEECHES = 400  ## Count speeches whose text is compared.
  PHRASES_MOST = 8  ## Bound phrases of each one.
  LEAVES_MOST = 9  ## Bound leaves that listener gives at once, so some hold two pauses.
  LETTERS_APART = 3  ## Fix letters by which lines of one occasion differ at least.
  SEED = 1935


type Listened = object  ## Define what page holds as it hears, as `app/page/speech.nim` does.
  sieve: Sieve
  text: seq[Leaf]
  is_resting: bool
  asked: string  ## Hold line that page asks about; empty where it asks none.
  ran: seq[string]


func said(text: string): seq[Leaf] = text.toHeards.toLeaves
  ## Give leaves of speech that says text.


func obey(page: var Listened, command: Command) =
  ## Do what command says, or ask.
  let line =
    if command.line != YES: command.line
    elif command.is_doubted: ""
    else: page.asked
  if command.isAsking:
    if command.line notin [YES, NO]: page.asked = command.line
    return
  page.asked = ""
  if command.line == NO: return
  page.ran.add line
  if line in [$Action.Stop, $Action.Hear]: page.is_resting = line == $Action.Stop


func hear(page: var Listened, leaves: seq[Leaf]) =
  ## Take leaves that listener gives at once.
  for part in leaves.parts:
    var leaves = part
    let sifted = page.sieve.sift(leaves, page.is_resting, page.asked.len > 0)
    if sifted.is_text: page.asked = ""
    page.text.setLen(page.text.len - sifted.count_gone)
    page.text.add leaves
    if sifted.command.isSome: page.obey(sifted.command.get)


proc hearParts(leaves: seq[Leaf], rand: var Rand): Listened =
  ## Let page hear leaves in parts of any size, as listener gives them.
  var at = 0
  while at < leaves.len:
    let count = min(1 + rand.rand(LEAVES_MOST - 1), leaves.len - at)
    result.hear leaves[at..<at+count]
    inc at, count



suite "Internal: Commands":
  test "each line that is said clear does what it stands for, and text that empties page asks":
    for saying in SAYINGS:
      let command = saying.said.said.filterIt(it.kind != KindLeaf.Pause).toCommand(
        is_resting = saying.occasion == Occasion.Resting,
        is_asked = saying.occasion == Occasion.Asked
      )
      check command == some(Command(line: saying.line))
      check command.get.isAsking == (saying.line == $Action.Clear)


  test "lines by voice run each action, `listen` by both its halves":
    var reached: set[Action]
    for saying in SAYINGS:
      var dialogue = initDialogue[Chosen, Action](initSettings[Action]())
      dialogue.say(saying.line.toLine, Modality.Voice)
      if dialogue.last.isSome: reached.incl dialogue.last.get.action
    check reached == {Action.low..Action.high} - {Action.Listen}


  test "parser reads each line, so each one is lojban":
    for saying in SAYINGS: check saying.said.readText.is_read


  test "no two lines of one occasion stand near each other, save both answers":
    for saying in SAYINGS:
      if saying.occasion == Occasion.Asked: continue
      let others = SAYINGS.filterIt(it.occasion == saying.occasion and it.said != saying.said)
      if others.len == 0: continue
      check saying.said.said.findMatch(others.mapIt(it.said)).get.letters >= LETTERS_APART


  test "text is what person said without commands, in parts of any size, as they stop and answer":
    var
      rand = initRand(SEED)
      (count_ran, count_doubted, count_rested) = (0, 0, 0)
    for _ in 1..COUNT_SPEECHES:

      # Say phrases, and keep by plain rule what each one leaves and runs.
      var
        phrases, plain, wanted: seq[string]
        doubted = none((string, string))  # Phrase that text holds until yes, and its line.
        is_asked, is_resting = false
        asked = ""
      for _ in 0..rand.rand(PHRASES_MOST - 1):
        case rand.rand(4)
        of 0:  # Text, which ends question, save where it is near answer.
          phrases.add rand.sample(PHRASES)
          if is_resting: continue
          plain.add phrases[^1]
          if is_asked and phrases[^1] in PHRASES_NEAR:  # Page takes it as answer that it misheard.
            doubted = some((doubted.get[0] & "." & phrases[^1], asked))
          else: (doubted, is_asked) = (none((string, string)), false)
        of 1:  # Line that page hears with doubt.
          let (phrase, line) = rand.sample(DOUBTED)
          phrases.add phrase
          if is_resting: continue
          if doubted.isNone or doubted.get[1] != line: doubted = some((phrase, line))
          else: doubted = some((doubted.get[0] & "." & phrase, line))
          plain.add phrase
          (is_asked, asked) = (true, line)
          inc count_doubted
        of 2:  # Yes, which takes that line out.
          phrases.add "go'i"
          if not is_asked:
            if not is_resting: plain.add "go'i"
            continue
          if doubted.isSome: plain.setLen(plain.len - doubted.get[0].count('.') - 1)
          wanted.add asked
          (doubted, is_asked, is_resting) = (none((string, string)), false, asked == $Action.Stop)
        else:  # Line that page hears clear.
          let line = if is_resting: "ko tirna" else: rand.sample(["ko sisti", "ko mipri"])
          phrases.add line
          wanted.add SAYINGS.filterIt(it.said == line)[0].line
          if doubted.isSome and doubted.get[1] == wanted[^1]:
            plain.setLen(plain.len - doubted.get[0].count('.') - 1)
          (doubted, is_asked, is_resting) =
            (none((string, string)), false, line == "ko sisti")
          if is_resting: inc count_rested
      let heard = said(phrases.join(".") & ".").hearParts(rand)
      check heard.ran == wanted
      check heard.text.toText == (if plain.len > 0: said(plain.join(".") & ".").toText else: "")
      inc count_ran, wanted.len
    check min([count_ran, count_doubted, count_rested]) >= COUNT_SPEECHES div 2


  test "page that rests writes nothing, and wakes at its word alone":
    var (page, rand) = (Listened(is_resting: true), initRand(SEED))
    page.hear said("mi klama.ko vimcu.ko tirna.coi.")
    check page.ran == [$Action.Hear] and page.text.toText == "coi."
    discard rand.rand(1)


  test "answer counts only while page asks, and near one is text":
    for (phrase, asked, ran) in {
      "go'i": ("", ""), "ko'i": ($Action.Clear, ""), "na ko'i": ($Action.Clear, ""),
    }.mapIt((it[0], it[1][0], it[1][1])):
      var page = Listened(asked: asked)
      page.hear said(phrase & ".")
      check page.ran.join == ran and page.text.toText == said(phrase & ".").toText
    var page = Listened(asked: $Action.Clear)
    page.hear said("go'i.")
    check page.ran == [$Action.Clear] and page.text.len == 0


  test "line with one wrong letter runs, more asks, and much more is text":
    for (said, is_doubted) in {
      "ko sisti": some(false), "ko sosti": some(false), "ko sosta": some(true),
      "ko lasto": none(bool),
      "ko kargolyliste": some(true),  # As near `ko kargau lo liste` as `ko jarco lo liste`.
      "ko jarco lo lisri": some(true),  # Two letters make other words, however long line is.
    }:
      let command = said.said.toCommand(is_resting = false, is_asked = false)
      check command.isSome == is_doubted.isSome
      if command.isSome: check command.get.is_doubted == is_doubted.get


  test "phrase that is other words of lojban is text, though one letter parts it from line":
    for phrase in ["ko citka", "do ciska"]: check phrase in PHRASES_OTHER
    for phrase in PHRASES_OTHER:
      check phrase.said.toCommand(is_resting = false, is_asked = false).isNone


  test "recording keeps each command as text, right behind what microphone left":
    let whole = said("coi.ko mipri.ko sisti.")
    var
      page: Listened
      rest = whole[whole.len-4..^1]
    page.hear whole[0..<whole.len-4]
    check page.ran == [$Action.Close]
    page.sieve.pass(rest)
    check (page.text & rest).toText == said("coi.ko sisti.").toText
