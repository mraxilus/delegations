## Do once what delegate waits on knower for, so `koch check-costs` can count it.
##   Each text here is fixed, so probe does same work in each run.

{.experimental: "strictFuncs".}

import std/[options, strutils]
import ../../../contributor/common/tallier/src/tallier/probes
import ../src/knower
import ./suites/fixtures_blocks


const  #  Fix rows of log that probes read.
  ROW = "claims { date: \"2026-12-27\" delegate: \"delegate_7r6vd34sr5bt0b5wpfex56pw9e\" " &
    "project: \"curator\" kind: \"reviewer\" call: \"call_$1\" effort: \"medium\" " &
    "text: \"The report names a lock as a risk.\" confidence: 0.$2 state: $3 " &
    "marker: MARKER_DELEGATE tokens: 2800000 cost: 2.15 result: \"It names one.\" " &
    "entry: \"entry_0fgrx9nwy894kt4hv402g1wgzn\" row: 1 position: 1 form: $4 }\n"
    ## Hold row of judgement; call, tenths of confidence, state and form stand open.
  FORMS = ["FORM_SOME", "FORM_NONE", "FORM_OTHER"]  ## List forms that rows take in turn.
  COUNT_ROWS = 3 * JUDGEMENTS_FIT_MIN  ## Count rows of log, so map of each form is fitted.
  COPIES_SPLIT = JUDGEMENTS_WINDOW div JUDGEMENTS_FIT_MIN
    ## Count copies of log, so each form fills row of its own (#1962).


func log(): string =
  ## Write log whose rows state 60% to 90%, and where one in five misses.
  for k in 1..COUNT_ROWS:
    result.add ROW % [
      $k, $(6 + k mod 4), (if k mod 5 == 0: "STATE_MISS" else: "STATE_HIT"), FORMS[k mod 3]
    ]


func copies(claims: seq[Claim]): seq[Claim] =
  ## Copy rows, each copy in calls of its own.
  for copy in 1..COPIES_SPLIT:
    for claim in claims:
      result.add claim
      result[^1].call.add "_" & $copy


let
  LOG = log()  ## Hold log as file does; written once, before any probe.
  CLAIMS = LOG.claimsLog  ## Hold rows read, so probe over claims counts no read of them.
  CLAIMS_SPLIT = CLAIMS.copies  ## Hold rows of kind that takes row for each form.
var FOUND = 0  ## Hold sum of what probes found, so compiler drops none; they write it.


proc judgePrediction() {.apart.} = FOUND += int(PREDICTION.findingsPrediction.len == 0)
  ## Judge block of prediction that passes, as `stop` hook does at end of turn.


proc readForecasts() {.apart.} = FOUND += PREDICTION.forecasts.len
  ## Read each claim of block, as hook does before it logs reflection.


proc readLog() {.apart.} = FOUND += LOG.claimsLog.len
  ## Read rows of log, as start of each delegate does.


proc rateKinds() {.apart.} =
  ## Compute base rate of each kind, as start of each delegate does.
  FOUND += CLAIMS.talliesRecent([]).linesBase(CLAIMS.judgementsScored).len


proc rateForms() {.apart.} =
  ## Compute base rate of each form of kind that takes row for each, as start does.
  FOUND += CLAIMS_SPLIT.talliesRecent([]).linesBase(CLAIMS_SPLIT.judgementsScored).len


proc measureGaps() {.apart.} = FOUND += CLAIMS.judgementsScored.linesGaps.len
  ## Write table of gap of each form, as hook does after reflection.


proc fitForms() {.apart.} =
  ## Fit map of each form and read one figure of it, as hook does before it logs reflection.
  let map = CLAIMS.judgementsScored.windowForms.fitMap
  FOUND += int(map.mapped(FormClaim.None, 0.8).isSome)


proc main() =
  ## Run each probe once, and leave by failure where one finds nothing, since it does no work then.
  if CLAIMS.len != COUNT_ROWS: quit "Log must hold each row; got `" & $CLAIMS.len & "`."
  if "reviewer some" notin CLAIMS_SPLIT.talliesRecent([])
      .linesBase(CLAIMS_SPLIT.judgementsScored).join: quit "Kind must take row for each form."
  for probe in [
    judgePrediction, readForecasts, readLog, rateKinds, rateForms, measureGaps, fitForms
  ]:
    let before = FOUND
    probe()
    if FOUND == before: quit "Each probe must read its text."


main()
