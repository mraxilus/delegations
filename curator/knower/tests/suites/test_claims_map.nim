## Replicate map of figures of each form, its window, and rule of words of older rows (#1515).
##   Suite holds:
##     Form of words, against forms that delegates wrote, or that hand gave on 2026-12-28.
##     Fit that finds map which drew outcomes, on seeded random judgements (`SAMPLES_FORM`).
##     Fit of calibrated figures near identity map.
##     Form of too few judgements, and form that only held.
##     Window of last judgements of each form, by day then by order.
##   Cases of words keep one or more of each branch of rule.
##     Record gives how often rule agrees with form that delegate wrote (`PROVENANCE.md`, Forms of
##         judgements).

{.experimental: "strictFuncs".}

import std/[math, options, random, sequtils, unittest]
import ../../src/knower/[blocks, claims_map]


const  #  Fix samples and bounds of laws of fit.
  SAMPLES_FORM = 3000  ## Count random judgements of each form that law of fit reads.
  SEED_MAP = 1515  ## Fix seed of random judgements of law of fit.
  MAP_DRAWN = (intercepts: [1.0, -0.5, 0.2], slope: 1.1)
    ## Hold map that draws outcomes: intercepts of `some`, `none` and `other`, then slope.
  TOLERANCE_FIT = 0.15
    ## Bound distance of each fitted parameter from drawn one.
    ##   Standard error of each is 0.04 to 0.074 over `SAMPLES_FORM` judgements of each form.
    ##     So bound is about 2 of widest, that of intercept of `some`.
    ##     Of seeds 1 to 200, 6 fall past bound, and `SEED_MAP` falls inside.
    ##     Figures come from probe in scratch, on 2026-12-24.
  FORMS = [FormClaim.Some, FormClaim.None, FormClaim.Other]  ## List forms that take map.


proc judgementsDrawn(
  intercepts: array[3, float]; slope: float; count: int; seed: int
): seq[JudgementScored] =
  ## Draw count judgements of each form: figure even in 51% to 98%, outcome from map given.
  var random = initRand(seed)
  for k, form in FORMS:
    for n in 1..count:
      let
        confidence = random.rand(0.51..0.98)
        chance = 1 / (1 + exp(-(intercepts[k] + slope * ln(confidence / (1 - confidence)))))
      result.add JudgementScored(date: "2026-12-18", order: $n, form: form,
        confidence: confidence, is_hit: random.rand(1.0) < chance)


func judgement(date, order: string; form: FormClaim; is_hit = true): JudgementScored =
  ## Write judgement at 80% of day, order and form.
  JudgementScored(date: date, order: order, form: form, confidence: 0.8, is_hit: is_hit)



suite "Internal: Map of forms":
  test "form of words is form that claim takes, on claims of each branch":
    # Domain: subject then negation, verb then quantifier, verb then clause of `that`, other verb.
    #   Then phrase between subject and verb, `for` after verb, verb that names, and one finding.
    #   Then no subject, spans of code and quotations, and mark left open.
    const cases = [
      ("The reviewer does not call the bound of the test a weakened test.", FormClaim.None),
      ("the report does not name the new import of `claims_log` into `form.nim`", FormClaim.None),
      ("The report does not object to the scan of the first `project: \"` mark.", FormClaim.None),
      ("The reviewer finds no claim in the diff that the code contradicts.", FormClaim.None),
      ("The report holds at least one finding of form, as a name or a doc.", FormClaim.Some),
      ("The critic names a rule of the charter that the diff breaks.", FormClaim.Some),
      ("it names no sentence of the diff as narration under \"Prune, never narrate\"",
        FormClaim.None),
      ("The report finds that each re-stamped record changes its `Rules` row alone.",
        FormClaim.None),
      ("The reviewer says that the pruned time of the suites is a figure that no later " &
        "figure replaces.", FormClaim.Some),
      ("The reviewer judges that the prune of four lines under the cost is allowed.",
        FormClaim.Other),
      ("The report finds the change to the record of knoller true to the code.", FormClaim.Other),
      ("The builder's last record writes each recording as `main` holds it.", FormClaim.Other),
      ("it names `sizeof(p ∘ m) < sizeof(Multivector)` as an assertion weaker than its message",
        FormClaim.Some),
      ("The report names broken code that the suites miss.", FormClaim.Some),
      ("The report flags the full rebuild of `indexSpliced` on a mismatch as a silent fallback.",
        FormClaim.Some),
      ("The report on the second half names a fixer whose suite never compiles the fixed text.",
        FormClaim.Some),
      ("The report on the diff of the command line finds no input for which the new code is worse.",
        FormClaim.None),
      ("The report on the diff does not question a sentence.", FormClaim.None),
      ("The report asks for a change of at least one sentence of the record.", FormClaim.Some),
      ("it asks for no change to the steps that score a number", FormClaim.None),
      ("The report asks for the second form of the table.", FormClaim.Other),
      ("The first finding is about a test or a text, and not about the page itself.",
        FormClaim.Other),
      ("The strongest finding is about words, and never about code.", FormClaim.Other),
      ("The first finding names a fault of the code, and not of a test.", FormClaim.Other),
      ("The fix of finding 3 changes no code.", FormClaim.None),
      ("The report marks simulation rows 32 and 35 as done.", FormClaim.Other),
      ("The reviewer of the source pull request names no test that the diff weakens.",
        FormClaim.None),
      ("The report questions the raised budget `WEIGHED_SWAN`.", FormClaim.Some),
      ("The report on the kept readings shows a planted fault that the new suite lets pass.",
        FormClaim.Some),
      ("The reviewer judges no claim that the record states as false.", FormClaim.None),
      ("no finding names a fault that changes what the code does", FormClaim.None),
      ("Each `at_most` of a build claim in `claims.json` holds by the figures.", FormClaim.None),
      ("`koch check` exits 0 on the head of the builder.", FormClaim.Other),
      ("P03's laws hold at four algebras, and they include a check of mixed grade.",
        FormClaim.Some),
      ("The suite builds at rga6d without \"VM problem: stack frame too large\".", FormClaim.None),
      ("Judgement: it finds at least one sentence of the range that narrates", FormClaim.Some),
      ("On the stack of P14 and P03, the library suite passes at cga5d.", FormClaim.Other),
      ("The reviewer runs its own search for the two words in the project.", FormClaim.Other),
      ("", FormClaim.Other),
    ]
    for (text, form) in cases:
      check text.guessForm.form == form


  test "guess of form carries share of guesses that agreed with delegates, as record counts them":
    for (text, agreed, count) in [("The report finds a fault.", 741, 754),
        ("The report finds no fault.", 440, 449), ("It lands.", 98, 133)]:
      check abs(text.guessForm.certainty - agreed / count) < 0.005  # Shares hold two places.


  test "fit finds map that drew outcomes, within about 2 standard errors of each parameter":
    let map = judgementsDrawn(MAP_DRAWN.intercepts, MAP_DRAWN.slope, SAMPLES_FORM, SEED_MAP).fitMap
    for k, form in FORMS:
      check map.intercepts[form].isSome
      check abs(map.intercepts[form].get - MAP_DRAWN.intercepts[k]) < TOLERANCE_FIT
    check abs(map.slope - MAP_DRAWN.slope) < TOLERANCE_FIT
    check map.intercepts[FormClaim.Unspecified].isNone


  test "fit of figures that held at their own rate is near identity, and maps figure to itself":
    let map = judgementsDrawn([0.0, 0.0, 0.0], 1.0, SAMPLES_FORM, SEED_MAP + 1).fitMap
    for form in FORMS:
      check abs(map.intercepts[form].get) < TOLERANCE_FIT
      check abs(map.mapped(form, 0.8).get - 0.8) < 0.03
    check abs(map.slope - 1) < TOLERANCE_FIT


  test "form of fewer than 30 judgements takes no map, and its claims log no figure":
    var judgements: seq[JudgementScored]
    for n in 1..(JUDGEMENTS_FIT_MIN - 1):
      judgements.add judgement("2026-12-18", $n, FormClaim.Some, is_hit = n mod 4 != 0)
    check judgements.fitMap.mapped(FormClaim.Some, 0.8).isNone
    judgements.add judgement("2026-12-18", "30", FormClaim.Some, is_hit = false)
    check judgements.fitMap.mapped(FormClaim.Some, 0.8).isSome
    check judgements.fitMap.mapped(FormClaim.None, 0.8).isNone  # form of no judgement
    check judgements.fitMap.mapped(FormClaim.Unspecified, 0.8).isNone

    # No judgement leaves identity map, with no form mapped.
    let empty = newSeq[JudgementScored]().fitMap
    check empty.slope == 1.0
    check FORMS.allIt(empty.intercepts[it].isNone)


  test "form whose judgements all held takes finite map, under 100%":
    # Penalty toward identity keeps fit finite where likelihood rises without bound.
    var judgements: seq[JudgementScored]
    for n in 1..60: judgements.add judgement("2026-12-18", $n, FormClaim.None)
    let figure = judgements.fitMap.mapped(FormClaim.None, 0.8)
    check figure.isSome
    check figure.get > 0.8 and figure.get < 1.0


  test "mapped figure rises with stated figure where slope is positive":
    let map = judgementsDrawn(MAP_DRAWN.intercepts, MAP_DRAWN.slope, 200, SEED_MAP + 2).fitMap
    check map.slope > 0
    for form in FORMS:
      var previous = 0.0
      for percent in 51..98:
        let figure = map.mapped(form, percent / 100).get
        check figure > previous
        previous = figure


  test "window keeps last 150 judgements of each form, by day, then by order":
    var judgements: seq[JudgementScored]
    for n in 1..200:
      judgements.add judgement("2026-12-" & $(10 + n mod 9), $(1000 + n), FormClaim.Some)
    for n in 1..20: judgements.add judgement("2026-11-30", $n, FormClaim.None)
    judgements.add JudgementScored(date: "2026-12-31", form: FormClaim.Unspecified)
    let window = judgements.windowForms
    check window.countIt(it.form == FormClaim.Some) == JUDGEMENTS_WINDOW
    check window.countIt(it.form == FormClaim.None) == 20  # form of fewer keeps each
    check window.allIt(it.form != FormClaim.Unspecified)  # number and pick never enter

    # Kept ones are latest: no dropped one is later than kept one, by day then order.
    let
      kept = window.filterIt(it.form == FormClaim.Some)
      dropped = judgements.filterIt(it.form == FormClaim.Some and it notin kept)
    check dropped.len == 200 - JUDGEMENTS_WINDOW
    for a in dropped:
      check kept.allIt((it.date, it.order) > (a.date, a.order))
    check judgements.windowForms(limit = 10).len == 10 + 10
