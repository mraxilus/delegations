## Do once what person waits on this library for, so `koch check-costs` can count it.
##   Parser reads each text before any probe, since its cost is its own project's to hold.
##     Search for repairs reads changed text through parser again, so probe of it counts that part.
##   Each text here is fixed, so probe does same work in each run.
##   Texts are short, since counting takes second for each million of instructions.
##     Cost: work that grows faster than its text shows less here than in long one.
##   Answers of model are fixed too, since time of service is no cost of this library.

{.experimental: "strictFuncs".}

import std/[importutils, options]

import ricysoho
import tallier/probes

import ../src/rickuhi
import ../src/rickuhi/speech

privateAccess(Habits)  # Its count of words shows that probe counted them.


const  #  Fix texts that probes read, and answers of model.
  TEXT_MISSPELLED = "klma"  ## Hold word that no list has.
  TEXT_QUOTED = "lu klma"
    ## Hold fault inside quotation, whose search is slow one (`PROVENANCE.md`, Figures).
  TEXT_PRONOUNS = "la .alis. viska lo cribe .i ri xekri .i cy. nelci lo nu vo'a citka " &
      ".i la'e di'u pluka lo gerku noi ke'a melbi"
    ## Hold pronoun of each kind.
  TEXT_SLIP = "mi viska lo clani troci .i lo cipni cu zutse ty"  ## Hold slip that reads.
  TEXTS_HABITS = ["mi tavla do", "do tavla mi", "mi klama le zarci", "le zarci cu barda"]
    ## Hold texts that show which word follows which.
  HEARD = "TAV,?a"  ## Hold speech with one unclear sound.
  HEARD_QUOTED = "lu.?b?.lo"
    ## Hold speech that opens quotation, and whose likely words parser refuses inside it.
  ANSWER_PICK = """{"repair": 2, "word": "klama", "chance": 97}"""
  ANSWER_SLIPS = """{"slips": [{"sentence": 1, "written": "clani troci",
"meant": "clani tricu", "chance": 96}]}"""
  ANSWER_REFERENT = """{"meant": "la .alis.", "chance": 90}"""

let  #  Make inputs of probes once, so no probe counts their making.
  NIF_MISSPELLED = TEXT_MISSPELLED.readTextMarked.toNif
  NIF_QUOTED = TEXT_QUOTED.readTextMarked.toNif
  NIF_PRONOUNS = TEXT_PRONOUNS.readTextMarked.toNif
  FAULT = TEXT_MISSPELLED.faults(NIF_MISSPELLED)[0]
  USE = TEXT_PRONOUNS.uses(NIF_PRONOUNS)[0]
  HABITS = TEXTS_HABITS.initHabits

var ANSWERED = 0
  ## Count what probes found, so compiler drops none; mutable since each of them adds to it.



#[ Repairs ]#

proc repairMisspelled() {.apart.} = ANSWERED += TEXT_MISSPELLED.faults(NIF_MISSPELLED).len
  ## Find repairs of word that no list has.

proc repairQuoted() {.apart.} = ANSWERED += TEXT_QUOTED.faults(NIF_QUOTED).len
  ## Find repairs in last sentence of quotation.


proc pickRepair() {.apart.} =
  ## Ask for one repair, and check answer.
  if TEXT_MISSPELLED.question(FAULT).len == 0: return
  ANSWERED += int(TEXT_MISSPELLED.pick(FAULT, ANSWER_PICK).isSome)



#[ Meaning ]#

proc findPronouns() {.apart.} =
  ## Find what each pronoun of text repeats, over each kind.
  ANSWERED += NIF_PRONOUNS.references({KindPronoun.low..KindPronoun.high}).len


proc judgeReferent() {.apart.} =
  ## Ask what writer meant by one pronoun, and check answer.
  if TEXT_PRONOUNS.question(USE).len == 0: return
  ANSWERED += int(TEXT_PRONOUNS.referent(USE, ANSWER_REFERENT).isSome)


proc findSlips() {.apart.} =
  ## Ask for slips of one passage, and check answer.
  for passage in TEXT_SLIP.passages:
    if TEXT_SLIP.question(passage).len == 0: return
    ANSWERED += TEXT_SLIP.slips(passage, ANSWER_SLIPS).len



#[ Speech ]#

proc countHabits() {.apart.} =
  ## Count which word follows which, as caller does once.
  let habits = TEXTS_HABITS.initHabits
  ANSWERED += habits.total


proc guessWords() {.apart.} = ANSWERED += HABITS.guesses(HEARD).len
  ## Guess words of short speech.

proc guessQuoted() {.apart.} = ANSWERED += HABITS.guesses(HEARD_QUOTED).len
  ## Guess words of speech in open quotation, where parser refuses row after row.


template test(probe: untyped) =
  ## Run probe once, and leave by failure where it adds nothing, since it did not do its work.
  let before = ANSWERED
  probe()
  if ANSWERED == before: quit "Each probe must do its work; `" & astToStr(probe) & "` did not."


proc main() =
  ## Run each probe once.
  test repairMisspelled
  test repairQuoted
  test pickRepair
  test findPronouns
  test judgeReferent
  test findSlips
  test countHabits
  test guessWords
  test guessQuoted


main()
