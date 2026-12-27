## Do once what delegate waits on knower for, so `koch check-costs` can count it.
##   Each text here is fixed, so probe does same work in each run.

{.experimental: "strictFuncs".}

import std/strutils
import ../../tallier/src/tallier/probes
import ../src/knower
import ./suites/fixtures_blocks


const  #  Fix rows of log that probes read.
  ROW = "claims { date: \"2026-12-27\" delegate: \"delegate_7r6vd34sr5bt0b5wpfex56pw9e\" " &
    "project: \"curator\" kind: \"reviewer\" call: \"call_$1\" effort: \"medium\" " &
    "text: \"The report names a lock as a risk.\" confidence: 0.$2 state: $3 " &
    "marker: MARKER_DELEGATE tokens: 2800000 cost: 2.15 result: \"It names one.\" " &
    "entry: \"entry_0fgrx9nwy894kt4hv402g1wgzn\" row: 1 position: 1 form: FORM_SOME }\n"
    ## Hold row of judgement; call, tenths of confidence and state stand open.
  COUNT_ROWS = 40  ## Count rows of log, enough that map of forms is fitted.


func log(): string =
  ## Write log whose rows state 60% to 90%, and where one in four misses.
  for k in 1..COUNT_ROWS:
    result.add ROW % [$k, $(6 + k mod 4), if k mod 4 == 0: "STATE_MISS" else: "STATE_HIT"]


let
  LOG = log()  ## Hold log as file does; written once, before any probe.
  CLAIMS = LOG.claimsLog  ## Hold rows read, so probe over claims counts no read of them.
var FOUND = 0  ## Hold sum of what probes found, so compiler drops none; they write it.


proc judgePrediction() {.apart.} = FOUND += PREDICTION.findingsPrediction.len
  ## Judge block of prediction, as `stop` hook does at end of turn.


proc readForecasts() {.apart.} = FOUND += PREDICTION.forecasts.len
  ## Read each claim of block, as hook does before it logs reflection.


proc readLog() {.apart.} = FOUND += LOG.claimsLog.len
  ## Read rows of log, as start of each delegate does.


proc rateKinds() {.apart.} =
  ## Compute base rate of each kind, as start of each delegate does.
  FOUND += CLAIMS.talliesRecent(CLAIMS.marksDoubted, []).linesBase.len


proc fitForms() {.apart.} = FOUND += CLAIMS.judgementsScored.linesGaps.len
  ## Fit map of each form and write its table, as hook does after reflection.


judgePrediction()
readForecasts()
readLog()
rateKinds()
fitForms()
if CLAIMS.len != COUNT_ROWS or FOUND == 0: quit "Each probe must read its text."
