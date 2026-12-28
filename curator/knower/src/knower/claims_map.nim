## Fit map of figures of each form of judgement over its last claims, so log keeps what map gives.
##   Forms err in opposite ways, so each takes intercept of its own (#1515).
##     Backtest on #1515 measured it over 491 judgements: 0.044 bits for each claim over one map.
##   Map is logistic: mapped figure is `σ(a_form + b · logit(p))`, one slope `b` for all forms.
##     Slope is shared, as method of that backtest that `D1 a` of #1515 builds shares it.
##   Fit reads figures that delegates stated, never mapped ones, as `D3 a` of #1515 rules.
##     So map never reads its own output, and holds still where delegates do.
##     Rejected: delegate writing mapped figure, whose next fit reads mapped figures and swings.
##   Fit reads last `JUDGEMENTS_WINDOW` judgements of each form, as `D4 a` of #1515 rules.
##     Fit from 11-30 scored 0.014 bits above fit from 11-20, over same 491 judgements.
##     Decay of 4 days gained nothing over that window, where fit ran again each day.
##     Order is day, delegate, call, and position as integer, so window reads same claims anywhere.
##     Cost: count of 150 is choice that no test measured.
##   Fit is Newton's method on log likelihood, with penalty that pulls map toward identity.
##     Penalty `PENALTY_MAP` is unit Gaussian prior on each parameter, and keeps fit finite where
##         form only held.
##       Claim near 80% gives information of 0.16 to intercept and 0.31 to slope.
##       So prior weighs as about 6 such claims on intercept, and 3 on slope (from formula).
##     Cost: map of few claims stays near identity.
##   Form of fewer than `JUDGEMENTS_FIT_MIN` judgements in window takes no map.
##     So its claims log no mapped figure, and no map of few claims reads as measured.
##   Judgement of row written before column of form takes form from its words (`guessForm`).
##     `D2 a` of #1515 rules so; rule comes from `features.py` of measurer on #1515.
##     It agrees with form that delegate wrote on 1,279 of 1,336 claims, at `aacb392b1`.
##       Rule of `features.py` agreed on 1,130, and read `other` for 105 of 778 that are `some`.
##     Row is never rewritten, since `union` then keeps both forms of it (`claims_log.nim`).
##     Window of each form holds 150 judgements, so rule fades once that many of form are written.
##
##   Cost: each stop that logs claims reads each log of tree, then fits map.
##     Fit takes `ITERATIONS_NEWTON` steps at most, each one pass over 450 judgements at most.

{.experimental: "strictFuncs".}

import std/[algorithm, math, options, sequtils, strutils]
from ./blocks import FormClaim


const FORMS_FIT = [FormClaim.Some, FormClaim.None, FormClaim.Other]
  ## List forms that take intercept, in order of parameters, before types that count them.


type  #  Define judgement that map reads, form that its words name, and map that fit gives.
  FormGuessed* = object
    ## Define form that words of judgement name: guess, as words can mislead its rule.
    form*: FormClaim  ## Name form guessed.
    certainty*: float  ## Hold share of guesses of that form that agree with form delegate wrote.

  JudgementScored* = object
    ## Define judgement that log scored, as map and rates of each form read it.
    date*: string  ## Name day of reflection, as `2026-11-20`.
    order*: string  ## Order judgements of one day: delegate, then call, joined.
    position*: int  ## Order judgements of one call by place of claim in its block, from 1.
    kind*: string  ## Name kind of call that judgement takes.
    form*: FormClaim  ## Name form of judgement, from its cell or else by guess from its words.
    confidence*: float  ## Hold figure delegate stated, as fraction.
    is_hit*: bool  ## Tell whether judgement held.
    confidence_mapped*: Option[float]
      ## Hold figure map logged beside it; none where it logged none.

  MapForms* = object  ## Define map of figures of each form: `σ(a_form + b · logit(p))`.
    slope*: float  ## Hold `b`, shared by each form.
    intercepts*: array[FormClaim, Option[float]]
      ## Hold `a_form` of each form; none for form of too few judgements, and for unspecified.

  Parameters = array[FORMS_FIT.len + 1, float]
    ## Define intercept of each form of `FORMS_FIT`, then slope, as fit holds them.


const  #  Fix window, fit and words of map of forms.
  JUDGEMENTS_WINDOW* = 150
    ## Count last judgements of each form that map and rates read (`D4 a` of #1515).
  JUDGEMENTS_FIT_MIN* = 30
    ## Count judgements of form under which it takes no map (choice).
    ##   Gap of 30 claims at 80% has 90% band of about ±0.8 logit, so fewer say little.
  PENALTY_MAP = 1.0
    ## Weigh pull of each parameter toward identity map: intercept 0, slope 1.
  CONFIDENCE_FIT_MIN = 0.01
    ## Bound figure that fit reads, from below and from above, so logit stays finite.
  ITERATIONS_NEWTON = 100  ## Bound steps of Newton's method.
  STEP_LAST = 1e-12  ## Stop Newton's method once no parameter moves more.
  WORDS_OPENING = ["the", "its", "this", "that"]
    ## List words that open subject of judgement, before its noun.
  NOUN_FINDING = "finding"
    ## Name noun of subject that is one finding, as `The first finding is about form`.
    ##   Its claim says what that finding is, so it is `Other`, whatever quantifier follows.
  NOUNS_SUBJECT = ["report", "reviewer", "review", "critic", "survey", "surveyor", "builder",
    "investigator", "measurer", "researcher", "driver", "resolver", "list", "answer", "run",
    "subagent", "reply", "summary", "table", "output", "design round", NOUN_FINDING]
    ## List nouns that close subject of judgement: those of `features.py` of #1515, and `finding`.
  PRONOUNS_SUBJECT = ["it", "they"]  ## List words that are whole subject of judgement.
  FILLERS_SUBJECT_MAX = 3
    ## Count words at most between opening and noun of subject, as `features.py` of #1515 does.
    ##   Guess agrees with delegates on 1,230 of 1,336 claims at 0, on 1,276 at 1, and on 1,279
    ##       from 2 on, so 3 leaves room for one word more than any claim needs.
  PREPOSITIONS_SUBJECT = ["on", "of", "about", "for", "from", "in", "to"]
    ## List words that open phrase between noun of subject and its verb.
  VERBS_REPORT = ["asks", "calls", "do", "does", "finds", "flags", "gives", "has", "holds",
    "keeps", "lists", "marks", "names", "puts", "questions", "ranks", "reports", "says", "shows",
    "states"]
    ## List verbs of report, at which such phrase ends.
  VERBS_NAMING = ["flags", "names", "questions"]
    ## List verbs whose object with no quantifier is one thing that report names, so form is `Some`.
    ##   Verb `marks` gives verdict on rows named before, as `marks row 36 as done`, so it is none.
  WORD_REQUEST = "for"  ## Stand between verb and its object, as in `asks for no change`.
  NEGATIONS = ["does not", "do not", "did not", "doesn't", "don't", "will not", "cannot", "can't",
    "is not", "are not", "never", "not"]
    ## List words after subject that make judgement universal.
  QUANTIFIERS_SOME = ["at least", "more than", "a", "an", "some", "any", "one", "another"]
    ## List quantifiers of existential judgement, `some`.
  QUANTIFIERS_NONE = ["no", "none", "nothing", "nobody", "neither", "each", "every", "all", "both",
    "at most", "not", "never", "without", "fewer than", "only"]
    ## List quantifiers of universal judgement, `none`.
  WORD_CLAUSE = "that"  ## Open clause after verb, inside which quantifier still counts.
  MARK_CODE = '`'  ## Open and close span of code, whose words decide no form.
  MARK_QUOTE = '"'  ## Open and close quotation, whose words decide no form.
  LUT_CERTAINTY_BY_FORM: array[FormClaim, float] = [
    FormClaim.Unspecified: 0.0, FormClaim.Some: 0.98, FormClaim.None: 0.98, FormClaim.Other: 0.74
  ]
    ## Hold share of guesses of each form that agree with form that delegate wrote.
    ##   Measured at `aacb392b1`, over 1,336 claims whose rows name form:
    ##     `some` agreed on 741 of 754, `none` on 440 of 449, and `other` on 98 of 133.
    ##   Cost: rule was written with sight of part of those claims, so its share reads too high.
    ##     On 44 older claims that hand marked before it, all once read as `other`, it agreed on 39.
    ##   Cost: older claims, which take guess, word themselves otherwise than these.
    ##     Of 269 older guesses of `other`, 56 say `0 findings` or `no findings`; here, 1 of 133.
    ##   No guess gives unspecified form, so its share is 0.


func logit(p: float): float =
  ## Read log odds of figure, bounded to `CONFIDENCE_FIT_MIN` from each end.
  let bounded = p.clamp(CONFIDENCE_FIT_MIN, 1 - CONFIDENCE_FIT_MIN)
  ln(bounded / (1 - bounded))


func sigmoid(z: float): float = 1 / (1 + exp(-z))
  ## Read figure of log odds, i.e. σ(z).



#[ Words of Judgement ]#

func tokens(text: string): seq[string] =
  ## Split text into lowercase words: runs of letters, digits and `_`, as `\w` of regex.
  var word = ""
  for c in text:
    if c in IdentChars: word.add c.toLowerAscii
    elif word.len > 0:
      result.add word
      word = ""
  if word.len > 0: result.add word


func spansDropped(text: string; mark: char): string =
  ## Write text with each span between two marks as word `X`, so its words count none.
  ##   Mark left open keeps text after it, as regex of `features.py` does.
  var at = 0
  while at < text.len:
    let opening = text.find(mark, at)
    if opening < 0: break
    let closing = text.find(mark, opening + 1)
    if closing < 0: break
    result.add text[at..<opening] & " X "
    at = closing + 1
  result.add text[at .. ^1]


func quantifierAt(words: openArray[string], at: int): FormClaim =
  ## Read form of quantifier that opens words at index; unspecified where none does.
  ##   Phrase of two words comes before word alone, as longest alternative of regex does.
  for (phrases, form) in [(@QUANTIFIERS_SOME, FormClaim.Some), (@QUANTIFIERS_NONE, FormClaim.None)]:
    for phrase in phrases:
      let parts = phrase.split(' ')
      if parts.len == 2 and at + 1 < words.len and words[at] == parts[0] and
          words[at + 1] == parts[1]:
        return form
  if at >= words.len: FormClaim.Unspecified
  elif words[at] in QUANTIFIERS_SOME: FormClaim.Some
  elif words[at] in QUANTIFIERS_NONE: FormClaim.None
  else: FormClaim.Unspecified


func quantifierFirst(words: openArray[string], start = 0): FormClaim =
  ## Read form of first quantifier of words from index; `Other` where none stands.
  for at in start..<words.len:
    let form = words.quantifierAt(at)
    if form != FormClaim.Unspecified: return form
  FormClaim.Other


func subjectEnd(words: openArray[string]): Option[int] =
  ## Locate word after subject that opens words: opening, up to three words, then noun; or pronoun.
  if words.len == 0: return
  if words[0] in PRONOUNS_SUBJECT: return some(1)
  if words[0] notin WORDS_OPENING: return
  for fillers in 0..FILLERS_SUBJECT_MAX:
    let at = 1 + fillers
    for noun in NOUNS_SUBJECT:
      # Finding after preposition heads no subject, as in `The fix of finding 3`.
      if noun == NOUN_FINDING and words.len > at and words[at-1] in PREPOSITIONS_SUBJECT: continue
      let parts = noun.split(' ')
      if at + parts.len <= words.len and words[at..<at+parts.len] == parts:
        return some(at + parts.len)


func formWords(text: string): FormClaim =
  ## Read form of judgement from its words, as `guessForm` gives it.
  ##   Rule is that of `features.py` of measurer on #1515, with four phrases that it missed:
  ##     Spans of code and quotations count no word.
  ##     After subject, negation makes it `None`; else first word after verb, or after `that` that
  ##         follows verb, names it.
  ##       Phrase between subject and verb counts no word, as in `The report on diff finds no X`.
  ##       Word `for` after verb counts none either, as in `asks for no change`.
  ##       Verb of `VERBS_NAMING` with no quantifier after it gives `Some`.
  ##     Subject that is one finding gives `Other`, as `The first finding is about form`.
  ##     Without subject, first quantifier names it, and none gives `Other`.
  ##   Cost: verb of report used as noun ends phrase too early, as in `The report on marks finds X`.
  ##   Cost: words split as `\w` of regex splits them, so `doesn't` reads `doesn` and `t`.
  ##     Negation of two words is matched on whole text after subject, as regex matches it.
  let
    words = text.spansDropped(MARK_CODE).spansDropped(MARK_QUOTE).tokens
    ending = words.subjectEnd

  # Read form after subject, where judgement opens with one.
  if ending.isSome:
    var rest = words[ending.get .. ^1]
    if words[ending.get - 1] == NOUN_FINDING: return FormClaim.Other
    if rest.len > 0 and rest[0] in PREPOSITIONS_SUBJECT:  # Pass phrase before verb.
      for at, word in rest:
        if word in VERBS_REPORT:
          rest = rest[at .. ^1]
          break
    for negation in NEGATIONS:
      if (rest.join(" ") & " ").startsWith(negation.tokens.join(" ") & " "): return FormClaim.None
    if rest.len < 2: return FormClaim.Other

    # Read object of verb.
    let
      object_at = (if rest[1] == WORD_REQUEST: 2 else: 1)
      after = rest.quantifierAt(object_at)
    if after != FormClaim.Unspecified: return after
    if rest[1] == WORD_CLAUSE: return rest.quantifierFirst(2)
    return (if rest[0] in VERBS_NAMING: FormClaim.Some else: FormClaim.Other)

  # Read first quantifier of whole text, past `the` that opens it.
  words.quantifierFirst(if words.len > 0 and words[0] == "the": 1 else: 0)


func guessForm*(text: string): FormGuessed =
  ## Guess form of judgement from its words, for row written before column of form (#1515).
  let form = text.formWords
  FormGuessed(form: form, certainty: LUT_CERTAINTY_BY_FORM[form])



#[ Window and Fit ]#

func windowForms*(
  judgements: openArray[JudgementScored]; limit: int = JUDGEMENTS_WINDOW
): seq[JudgementScored] =
  ## Keep last `limit` judgements of each form, by day, delegate, call, and position as integer.
  ##   Unspecified form takes none, so number and pick never enter it.
  var sorted = judgements.filterIt(it.form != FormClaim.Unspecified)
  sorted.sort do (a, b: JudgementScored) -> int:
    result = cmp(a.date, b.date)
    if result == 0: result = cmp(a.order, b.order)
    if result == 0: result = cmp(a.position, b.position)  # As integer, so 10 follows 9.
  for form in FORMS_FIT:
    let of_form = sorted.filterIt(it.form == form)
    result.add of_form[max(0, of_form.len - limit) .. ^1]


func features(judgement: JudgementScored): Parameters =
  ## Read features of judgement: one for its form, then log odds of its figure.
  result[FORMS_FIT.find(judgement.form)] = 1
  result[^1] = judgement.confidence.logit


func solved(matrix: array[Parameters.len, Parameters]; vector: Parameters): Parameters =
  ## Solve `matrix · x = vector` by Gaussian elimination with partial pivot.
  ##   Matrix is positive definite, since penalty adds to its diagonal, so each pivot is nonzero.
  var (a, b) = (matrix, vector)
  for column in Parameters.low..Parameters.high:
    var pivot = column
    for row in column + 1 .. Parameters.high:
      if abs(a[row][column]) > abs(a[pivot][column]): pivot = row
    swap(a[column], a[pivot])
    swap(b[column], b[pivot])
    for row in column + 1 .. Parameters.high:
      let factor = a[row][column] / a[column][column]
      for k in column..Parameters.high: a[row][k] -= factor * a[column][k]
      b[row] -= factor * b[column]
  for row in countdown(Parameters.high, Parameters.low):
    var sum = b[row]
    for k in row + 1 .. Parameters.high: sum -= a[row][k] * result[k]
    result[row] = sum / a[row][row]


func fitMap*(window: openArray[JudgementScored]): MapForms =
  ## Fit map of each form on judgements of window, as `windowForms` keeps them.
  ##   Form of fewer than `JUDGEMENTS_FIT_MIN` judgements takes no intercept.
  const identity = block:  #  Hold identity map: each intercept 0, and slope 1.
    var parameters: Parameters
    parameters[^1] = 1
    parameters
  var parameters = identity

  # Step toward maximum of penalised log likelihood until no parameter moves.
  for _ in 1..ITERATIONS_NEWTON:
    var
      gradient: Parameters
      hessian: array[Parameters.len, Parameters]
    for k in Parameters.low..Parameters.high:
      gradient[k] = -PENALTY_MAP * (parameters[k] - identity[k])
      hessian[k][k] = PENALTY_MAP
    for judgement in window:
      if judgement.form notin FORMS_FIT: continue
      let
        x = judgement.features
        z = (Parameters.low..Parameters.high).toSeq.foldl(a + parameters[b] * x[b], 0.0)
        q = z.sigmoid
        y = (if judgement.is_hit: 1.0 else: 0.0)
      for k in Parameters.low..Parameters.high:
        gradient[k] += (y - q) * x[k]
        for l in Parameters.low..Parameters.high: hessian[k][l] += q * (1 - q) * x[k] * x[l]
    let step = hessian.solved(gradient)
    for k in Parameters.low..Parameters.high: parameters[k] += step[k]
    if step.allIt(abs(it) < STEP_LAST): break

  # Keep intercept of each form that holds enough judgements.
  result.slope = parameters[^1]
  for k, form in FORMS_FIT:
    if window.countIt(it.form == form) >= JUDGEMENTS_FIT_MIN:
      result.intercepts[form] = some(parameters[k])


func mapped*(map: MapForms; form: FormClaim; confidence: float): Option[float] =
  ## Read figure that map gives figure of judgement of form; none where form takes no map.
  if map.intercepts[form].isNone: return
  some((map.intercepts[form].get + map.slope * confidence.logit).sigmoid)
