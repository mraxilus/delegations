## Store each scored claim of each reflection, as text format of `claims.proto`, where role writes.
##   Claim is row of table of claims of `## Reflection` block of current model turn
##       (`rowsReflection`).
##     Table of claims is each table of judgements or estimates whose header holds its form whole
##         (`isFormedReflection`).
##     Cell of row quotes claim of block call took (`isQuoting`).
##     `No prediction`, cell quoting no claim, and cell under `State` that no marker opens give none
##         (#964).
##     Reflection counts wherever it stands in turn, below sign-off too, since its marks hold there.
##   Claim takes call of named kind before reflection whose block holds it, else of any kind.
##     Line `**Subagent:**` of reflection names kind.
##     So claim of block of critic takes call of critic.
##     Of several such calls, one whose block holds most rows of reflection wins, then latest.
##       So reflections of parallel calls, whose estimates share words, each write own rows.
##   Kind is `subagent_type` of call.
##   Effort is input `effort`, else `effort:` of its template (`readEfforts`).
##   Model stays empty, as `D1 b` of #1025 rules.
##     Harness keeps name of model out of each file it pushes.
##   State is marker opening cell under `State`.
##   Confidence is what row of table of block states, `%` of judgement or 90% of estimate
##       (7200557915).
##     Else it is percentage of cell under `%` of reflection.
##   Tokens and cost are value right before ` tokens` and value at `$` of line `**Subagent:**`.
##     Lines that continue it count too, as cell reads each (`figuresLine`).
##     Line that gives no value, or two of either, gives zero.
##   Hook refuses such line `**Subagent:**`.
##     It passes reflection with no such line.
##     It passes line `**Critic:**` that call of critic reads where line `**Subagent:**` does not
##         name it.
##     So their zero stays (choice).
##   Estimate takes percentiles and unit of its cells (`estimateCells`).
##     It takes outcome of value that opens its cell under `Result` (`outcomeResult`).
##   Form is cell under `Form` of row of block, as `D2 a` of #1515 rules; number and pick take none.
##   Cause is cell under `Cause` of row, which hook asks of miss and of hit at 60% or less (#1216).
##     Placeholder (`isPlaceholderCause`) and table with no such column give none.
##     Stop that refuses writes no row, and its reply reads refused turn too (`logStop`, #1380).
##       So cause that reply adds reaches log, where reply writes its row again.
##   Ruling of Architect on decision of sign-off is claim too, of kind `pick` (`claimsPicks`).
##     Architect asked for it on #1435, as `D2 b` there rules.
##       Row logs what ruling chose, against chance of each option.
##     Stop reads ruling in each form GUIDE.md gives, and no other (`rulingsIn`).
##     Text is question, call is name of decision, and confidence is chance of top option.
##       So band reads claim of yes or no on top option.
##     `choice` holds each option, as pair of chance and label, and letter of option ruled.
##       `D3 a` of #1441 rules pair, so no chance stands without its label.
##       `D2 b` there rules letter, so row shows option ruled, `a` too.
##       Score reads count of options, and chance of option ruled.
##     Row takes no tokens, cost, effort or cause, since no subagent ran.
##     Rejected: claim of recommendation, which `D2 b` of #1435 leaves out.
##   Date, delegate and entry come from entry of reflection: `timestamp`, `sessionId`, `uuid`.
##     Each UUID of new row is TypeID of its field, as IV.2 asks (#1454).
##       `Delegate` and `EntryTranscript` keep its bits.
##     Transcript whose `sessionId` or `uuid` reads as no UUID gives no row.
##   Key is delegate, id of call, position of claim in block, and state, read from fields (`key`).
##     Row of resolver adds its marker, and UUID stands in text of RFC 9562, so hash of prior holds.
##     Neither key nor address is stored, so no hand edit makes one disagree with fields (#1442).
##     Earlier row stays as written, with bare delegate, key and address (`D3 a` of #1491).
##       Rewrite changes each line, so `union` keeps both forms where older branch adds rows.
##       Reader checks its key and address against its fields, and roll folds it into prior.
##     So reflection written again in later turn adds no row.
##     Later mark of claim that waits adds one.
##     Turns that one stop reads keep latest row of each claim alone (`claimsTurn`).
##   Each branch writes rows to file of its own in folder `claims` of its project (`pathLog`).
##     GitHub reads no merge driver, so rows that two branches add to one file can conflict there.
##       Files of two branches never do, whatever log holds (#1676).
##     Rows carry project that role of branch names.
##     Log of project is its `claims.txtpb` and each such file, joined (`addFile`).
##       Roll joins files into `claims.txtpb`, which keeps prior and rows of earlier form.
##     Rejected: place in one file by hash of name of branch.
##       Of 128 places, two branches still share one in 1 of 128 pairs, and short log has fewer.
##     Rejected: file for each reflection, which adds file to tree at each turn that reflects.
##     Rejected: rows sorted by key, since first sort rewrites log, and open branches conflict.
##     Cost: one file for each branch that writes rows, until its project rolls its log.
##   Other checkout writes file outside tree, with project its role names (`projectBranch`).
##     Rest branch names role, so rows of resting delegate keep its project (`D4 a` of #1491).
##     Checkout that names no role gives `curator`, as detached one of root curator does.
##       Tool branch (`claude/...`) names none either, and delegate leaves it at once.
##   `moveClaims` copies rows of that file into log of each work branch of their project, and
##       `claims` commits it.
##     So rows ride in current pull request, else in next one, as Architect asked on #1491.
##     Branch of curator project takes rows of `curator` too, so root curator's ride in it.
##     Each row leaves file once `HEAD` holds it, so removed worktree loses none.
##       Rows of other project stay, and file goes once it holds none.
##     Push hook refuses push of such branch while its rows wait (`checkWaitingPush`).
##     Cost: push after turn that wrote rows runs `koch claims` first.
##       Pass of `koch check` holds for commit of log, so push needs no second one (#1551).
##     Other checkout takes none; `commitWaiting` counts its rows, and gives code 1 where some wait.
##     Rejected: `stop` committing into worktree of newest branch.
##       Ready pull request can keep that commit, which never goes out.
##   `stop` then commits log of branch alone, by its path, so next push carries rows with no turn
##       spent.
##   Nothing is committed in these cases (`commitClaims`, `D1 a` of #1059):
##     Detached checkout, branch outside grammar, merge, rebase, cherry-pick and revert.
##   Text format is written here, one row to line, as exception to CONTRIBUTOR.md, Data.
##     Architect ruled that exception on #989 (comment 7053329096).
##     Suite reads it back through `protoc`, which refuses misspelt field.
##   Text format is read here too, by `claimLine`, as `D1 a` of #964 rules (comment 7189788889):
##     each field by name, each escape of `quotedText` undone, and unknown field refused.
##     Each value reads in form that writer writes alone, as `numeral` holds for number.
##       So reader takes no row that `protoc` refuses or reads otherwise, as `010` for 8 (#1441).
##     Cost: reader refuses rows that `protoc` reads alike, as `\?` or `-05`; writer writes none.
##   Prior of rows rolled out of log is one line, which roll writes at head of log (`linePrior`,
##       #1049).
##     Merge by `union` can put rows before it, or join two rolls into two priors.
##     So reader reads each prior wherever it stands.
##     Log reads as prior whose keys hold keys of each other, and refuses log where none does
##         (`logText`).
##   Each key counts once, in prior that names it, else in its first row (`claimsCounted`).
##     So row that merge or replay of `stop` brings back after roll counts once.
##
##   Rejected: bytes through `protobuf_serialization`, then text through `protoc --decode`, as
##       Data asks.
##     That is first dependency of knower, which koch compiles, and `protoc` at each stop of each
##         delegate.
##     Row then spans 14 lines, which `union` joins into one block that `protoc` refuses.
##   Rejected: tokens summed from transcript of subagent.
##     Cost would need price of each model in code, and reflection states both.
##   Rejected: unit read from text of estimate, which design gives its cells (7194411522).
##     So `Number` holds unit, under new number.
##   Cost: rows of reflection that blocks of several calls of one kind each hold take latest call.
##     They replace own rows of that call in same turn, as where reply repeats one shared row alone.
##   Cost: one reflection on several calls gives shared row to call whose block holds most rows.
##   Cost: rows waiting outside tree are lost where machine ends before `moveClaims` runs.

{.experimental: "strictFuncs".}

import std/[algorithm, options, os, sequtils, sets, strformat, strutils, tables]
from std/unicode import runeLen
import ../../../overseer/src/[checks, commits, domains, findings, transcripts, tree]
import ../../../bouncer/src/bouncer
import ./[blocks, claims_map, sums_exact, writes]

export bouncer  # Caller of `Claim` writes its TypeIDs; else `$` of object prints fields, unrefused.


type  #  Define row of log of claims, and parts that it is read from.
  Delegate* {.typeid: "delegate".} = object  ## Define delegate, which `sessionId` names.
  EntryTranscript* {.typeid: "entry".} = object
    ## Define entry of transcript, which its `uuid` names; `layout.Entry` holds bare name.

  State* {.pure.} = enum  ## Define state of claim, in order of enum `State` of `claims.proto`.
    Unspecified, Hit, Miss, Annulled, Waiting

  Marker* {.pure.} = enum  ## Define who marked state, in order of enum `Marker` of `claims.proto`.
    Unspecified  ## Mark that no marker is named; line writes delegate, as each row of `stop` is.
    Delegate  ## Mark delegate as marker, in table of its reflection.
    Resolver  ## Mark resolver as marker of earlier row; none runs since `D1 a` of #1549.

  Number* = object  ## Define number claim: its percentiles, value its result gives, and its unit.
    low*: float  ## Hold lowest percentile: 5th at confidence 0.9, 10th at 0.8.
    median*: float  ## Hold 50th percentile.
    high*: float  ## Hold highest percentile: 95th at confidence 0.9, 90th at 0.8.
    outcome*: Option[float]  ## Hold value cell under `Result` opens with; none where it holds none.
    unit*: UnitNumber
      ## Name unit cells of estimate name; unspecified in row from before tables, or where none.

  Pick* = object
    ## Define ruling of Architect on decision of sign-off, with chance of pick of each option.
    ##   Log of claims scores it as question of several outcomes (#1435).
    name*: string  ## Name decision whole, as `#1435D2`.
    question*: string  ## Hold question of its heading.
    options*: seq[OptionChoice]  ## List each option, in order of letters (#1441).
    chosen*: int  ## Locate option that ruling names, from 0, so `0` is `a`.
    turn*: int  ## Locate model turn holding message of ruling, by index from 0.
    position*: int  ## Count rulings of that message up to this one, from 1.
    uuid*: string  ## Hold `uuid` of entry of message; empty where entry gives none.
    timestamp*: string  ## Hold `timestamp` of that entry, in ISO 8601; empty where it gives none.
    delegate*: string  ## Hold `sessionId` of that entry, which names delegate; empty where none.

  OptionChoice* = object
    ## Define one option of decision: chance of its pick, and its label.
    ##   Log of claims writes it as message `OptionChoice` of `claims.proto`.
    chance*: float  ## Hold chance of pick of option, as fraction.
    label*: string  ## Name option, as decision of sign-off gives it.

  Choice* = object
    ## Define decision as question of several outcomes: each option, and option ruled.
    options*: seq[OptionChoice]  ## List each option, in order of letters, as `Pick` holds them.
    chosen*: range[0..ord('z')-ord('a')]
      ## Locate option that ruling of Architect names, from 0; row writes its letter.
      ##   Type holds only option of letter, so writer writes letter of each (IV.8).

  Claim* = object  ## Define one row of log: message `Claim` of `claims.proto`.
    date*: string  ## Name day of reflection, as `2026-11-20`.
    delegate*: TypeId[Delegate]  ## Name delegate by `sessionId` of entry; nil where row names none.
    project*: string  ## Name role string of branch that writes row, as `curator/overseer`.
    kind*: string  ## Name kind of call claim takes, or `pick` for ruling of Architect (#1435).
    call*: string  ## Name id of tool use of that call, or decision of pick, as `#1435D2`.
    model*: string  ## Name model of that call; `stop` leaves it empty (`D1 b` of #1025).
    effort*: string  ## Name effort of that call, else of template of its kind.
    text*: string  ## Quote claim, as cell of reflection quotes it.
    confidence*: float  ## Hold confidence row of block or of reflection states, as fraction.
    state*: State  ## Mark state by marker opening cell under `State`.
    marker*: Marker  ## Name who marked state; delegate where none is named.
    tokens*: int  ## Count tokens line of reflection gives for call.
    cost*: float  ## Hold dollars line of reflection gives for call.
    entry*: TypeId[EntryTranscript]  ## Name entry of reflection by its `uuid`; nil where none.
    row*: int  ## Locate claim among rows of its reflection, from 1; 0 where row names none.
    position*: int  ## Locate claim in its block by number or place, from 1; 0 where row names none.
    number*: Option[Number]  ## Hold percentiles and outcome; none where claim is no number.
    result*: string  ## Quote cell under `Result`.
    cause*: string  ## Quote cell under `Cause`: why claim missed, or why delegate doubted it.
    choice*: Option[Choice]  ## Hold options of decision that ruling resolves; none otherwise.
    form*: FormClaim
      ## Name form cell under `Form` of judgement names (#1515); unspecified for number and pick.
    confidence_mapped*: Option[float]
      ## Hold figure that map of its form gives confidence, as fraction (`D3 a` of #1515).
      ##   None where form takes no map, and for number and pick.

  Tally* = object
    ## Define tally of prior, as message `Tally` of `claims.proto`.
    ##   It sums rolled rows whose model, effort, project, kind, marker and band agree.
    model*: string  ## Name model of call of each row.
    effort*: string  ## Name effort of call of each row.
    project*: string  ## Name role string of branch that wrote each row.
    kind*: string  ## Name kind of call of each row, or `pick`.
    marker*: Marker  ## Name who marked state of each row.
    band*: int  ## Bound band of claim taking baseline score by its lowest percentage; 0 for other.
    rows*: int  ## Count rows tally holds.
    count*: int  ## Count claims of yes or no that take baseline score.
    hits*: int  ## Count claims of those that hold.
    hits_band*: int  ## Count claims of those that hold on side of band: claim under 50% turns.
    confidence*: SumExact  ## Hold exact sum of confidence on side of band.
    score*: SumExact  ## Hold exact sum of baseline score.
    count_number*: int  ## Count numbers that take score as continuous question.
    score_number*: SumExact  ## Hold exact sum of score of those numbers.

  Prior* = object
    ## Define prior at head of log: tallies of rows rolled out of it (#1049).
    ##   No field names branch, so two rolls of same rows write same line.
    date_first*: string  ## Name earliest day of row rolled, as `2026-11-20`.
    date_last*: string  ## Name latest day of row rolled.
    keys*: seq[uint64]  ## List hash of key of each row rolled (`hashKey`), ascending, each once.
    tallies*: seq[Tally]
      ## Tally rolled rows for each model, effort, project, kind, marker and band.

  Log* = object  ## Define log of claims: message `Log` of `claims.proto`.
    claims*: seq[Claim]  ## List claim of each row, in order of log.
    prior*: Option[Prior]  ## Hold prior at head of log; none until first roll.

  Cursor = object  ## Define place that reader of row has reached in its line.
    line: string  ## Hold line of row.
    at: int  ## Locate next character to read by index.

const  #  Name files and fields of log of claims, and words that reader matches.
  FILE_LOG* = "claims.txtpb"
    ## Name file of rolled rows of each project, beside its record (#964).
  DIRECTORY_LOG* = "claims"
    ## Name folder of project that holds file of each branch (#1676).
    ##   Cost: project itself never takes this name, since `isLog` reads its folder as this one.
  EXTENSION_LOG = ".txtpb"  ## Close name of file of each branch.
  DIRECTORY_CURATOR* = CURATOR & "/overseer"
    ## Name project that holds log of root branch of curator.
    ##   `checkLayout` takes only index directly under `curator/`, so record of checker holds it.
  KEY_CLAIMS = "KOCH_CLAIMS_DIR"
    ## Name environment variable overriding folder of rows outside tree.
  DIRECTORY_CLAIMS = ".cache/koch/claims"
    ## Name default folder of rows outside tree, under home, in koch's own directory.
  FILE_WAITING* = "waiting.txtpb"  ## Name file of rows that wait outside tree for branch.
  KIND_PICK* = "pick"
    ## Name kind of row that ruling of Architect resolves, where no call stands (#1435).
  HEADER_LOG* = "# Log of claims of this project: one row of reflection to line, as `stop` " &
    "writes it (#964).\n#   Text format of message `Log` of " &
    "`curator/knower/src/knower/claims.proto`.\n"
    ## Open new log with comment naming its schema.
  FIELD_LOG = "claims"  ## Name field of `Log` each row fills.
  FIELD_PROJECT = "project: \""  ## Mark opening of project of row, as `lineClaim` writes it.
  MARK_KEY = '/'  ## Separate parts of key of row.
  PART_POSITION = 2  ## Locate position of claim among parts of key: delegate, call, then position.
  PART_STATE = 3  ## Locate state among parts of key: delegate, call, position, then state.
  FIELD_NUMBER = "number"  ## Name field of `Claim` that holds message `Number`.
  FIELD_CHOICE = "choice"  ## Name field of `Claim` that holds message `Choice`.
  FIELD_OPTIONS = "options"  ## Name field of `Choice` that holds each message `OptionChoice`.
  FIELDS_CLAIM* = ["date", "delegate", "project", "kind", "call", "model", "effort", "text",
    "confidence", "state", "marker", "tokens", "cost", FIELD_NUMBER, "result", "cause",
    FIELD_CHOICE, "entry", "row", "position", "form", "confidence_mapped"]
    ## List fields of message `Claim` of `claims.proto` that reader of row knows.
  FIELDS_CLAIM_EARLIER* = ["address", "key"]
    ## List fields that `claims.proto` reserves and reader still reads, in row of earlier form.
  FIELDS_NUMBER* = ["low", "median", "high", "outcome", "unit"]
    ## List fields of message `Number` of `claims.proto` that reader of row knows.
  FIELDS_CHOICE* = [FIELD_OPTIONS, "chosen"]
    ## List fields of message `Choice` of `claims.proto` that reader of row knows.
  FIELDS_REPEATED_CHOICE* = [FIELD_OPTIONS]
    ## List repeated fields of message `Choice`, each of which takes list or second value.
  FIELDS_OPTION_CHOICE* = ["chance", "label"]
    ## List fields of message `OptionChoice` of `claims.proto` that reader of row knows.
  FIELD_PRIOR = "prior"  ## Name field of `Log` that holds message `Prior`.
  FIELD_TALLIES = "tallies"  ## Name field of `Prior` that holds each message `Tally`.
  FIELDS_PRIOR* = ["date_first", "date_last", "keys", FIELD_TALLIES]
    ## List fields of message `Prior` of `claims.proto` that reader of prior knows.
  FIELDS_REPEATED_PRIOR* = ["keys", FIELD_TALLIES]  ## List repeated fields of message `Prior`.
  FIELDS_TALLY* = ["model", "effort", "project", "kind", "marker", "band", "rows", "count", "hits",
    "hits_band", "confidence", "score", "count_number", "score_number"]
    ## List fields of message `Tally` of `claims.proto` that reader of prior knows.
  FIELDS_REPEATED_TALLY* = ["confidence", "score", "score_number"]
    ## List repeated fields of message `Tally`.
  MARK_NEST = "."  ## Join field of block to field that holds block, as in `choice.options`.
  PATH_OPTIONS = FIELD_CHOICE & MARK_NEST & FIELD_OPTIONS  ## Name path of block of each option.
  PATHS_BLOCK_ROW = [FIELD_NUMBER, FIELD_CHOICE, PATH_OPTIONS]
    ## List path of each field of row that holds block.
  PATHS_REPEATED_ROW = FIELDS_REPEATED_CHOICE.mapIt(FIELD_CHOICE & MARK_NEST & it)
    ## List path of each repeated field of row, by block that holds it.
  PATHS_REPEATED_PRIOR = @FIELDS_REPEATED_PRIOR &
    FIELDS_REPEATED_TALLY.mapIt(FIELD_TALLIES & MARK_NEST & it)
    ## List path of each repeated field of prior, by block that holds it.
  OPENING_PRIOR* = FIELD_PRIOR & " { "  ## Open line of prior, as `linePrior` writes it.
  OPENING_ROW* = FIELD_LOG & " { "  ## Open each row, as `lineClaim` writes it.
  CLOSING_ROW = " }"  ## Close each row, as `lineClaim` writes it.
  PATHS_OPERATION = [
    "MERGE_HEAD", "CHERRY_PICK_HEAD", "REVERT_HEAD", "rebase-merge", "rebase-apply"
  ]
    ## List paths under git directory that merge, cherry-pick, revert or rebase in progress leaves.
  MARK_COMMENT = '#'  ## Open comment line of log, as header of log does.
  MARKERS_STATE = [(MARKER_HIT, State.Hit), (MARKER_MISS, State.Miss),
    (MARKER_ANNULLED, State.Annulled), (MARKER_WAITING, State.Waiting)]
    ## Map markers of cell under `State` to states, as GUIDE.md gives them and `blocks.nim` names.
  NAMES_STATE: array[State, string] =
    ["STATE_UNSPECIFIED", "STATE_HIT", "STATE_MISS", "STATE_ANNULLED", "STATE_WAITING"]
    ## Name each value of enum `State` of `claims.proto`.
  NAMES_MARKER: array[Marker, string] = ["MARKER_UNSPECIFIED", "MARKER_DELEGATE", "MARKER_RESOLVER"]
    ## Name each value of enum `Marker` of `claims.proto`.
  NAMES_FORM: array[FormClaim, string] = ["FORM_UNSPECIFIED", "FORM_SOME", "FORM_NONE",
    "FORM_OTHER"]
    ## Name each value of enum `Form` of `claims.proto`.
  NAMES_UNIT: array[UnitNumber, string] =
    ["UNIT_UNSPECIFIED", "UNIT_TOKENS", "UNIT_COST", "UNIT_TIME", "UNIT_COUNT"]
    ## Name each value of enum `Unit` of `claims.proto`.
  MARK_PERCENT = '%'  ## Close confidence, as cell under `%` writes it.
  POINT = '.'  ## Separate digits from decimal part of number.
  COMMA = ','  ## Separate groups of three digits of number, as in `170,000`.
  DIGITS_GROUP = 3  ## Count digits of group after comma.
  LENGTH_DATE = 10  ## Count characters of day of ISO 8601 timestamp, as `2026-11-20`.
  OFFSET_FNV = 0xcbf29ce484222325'u64  ## Start hash of FNV-1a, 64 bits, before first byte.
  PRIME_FNV = 0x100000001b3'u64  ## Hold prime of FNV-1a, 64 bits, that each byte meets.


static:
  # Map of states holds each marker that hook accepts, and no other, so no state hook accepts drops.
  doAssert MARKERS_STATE.mapIt(it[0]).toHashSet == MARKERS_CLAIM.toHashSet,
    "Map of states holds markers of `MARKERS_CLAIM`; got `" & $MARKERS_STATE.mapIt(it[0]) & "`."


func numbersIn*(text: string): seq[float] =
  ## Read each number of text, in order: digits, each group of three after comma, then decimal part.
  ##   Mark before, as `$`, and comma or full stop after stay out, so `$1.10,` reads 1.1.
  ##   Digit after digit or point opens no number, so `1.75.0` reads 1.75 alone.
  var i = 0
  while i < text.len:
    if text[i] notin Digits or (i > 0 and text[i - 1] in Digits + {POINT}):
      inc i
      continue
    var
      stop = i
      digits = ""
    while stop < text.len and text[stop] in Digits:
      digits.add text[stop]
      inc stop
    while stop + DIGITS_GROUP < text.len and text[stop] == COMMA and
        text[stop + 1 .. stop + DIGITS_GROUP].allCharsInSet(Digits) and
        (stop + DIGITS_GROUP + 1 == text.len or text[stop + DIGITS_GROUP + 1] notin Digits):
      digits.add text[stop + 1 .. stop + DIGITS_GROUP]
      stop += DIGITS_GROUP + 1
    if stop + 1 < text.len and text[stop] == POINT and text[stop + 1] in Digits:
      digits.add POINT
      inc stop
      while stop < text.len and text[stop] in Digits:
        digits.add text[stop]
        inc stop
    result.add digits.parseFloat
    i = stop


func stateCell(cell: string): State =
  ## Read state that marker opening cell gives; `State.Unspecified` where none opens it.
  for (marker, state) in MARKERS_STATE:
    if cell.startsWith(marker): return state
  State.Unspecified


func confidenceCell(cell: string): float =
  ## Read last number before first `%` of cell, as fraction; zero where cell holds none.
  let at = cell.find(MARK_PERCENT)
  if at < 0: return 0
  let numbers = cell[0 ..< at].numbersIn
  if numbers.len > 0: numbers[^1] / 100 else: 0


func numberForecast(forecast: Forecast, row: RowReflection): Option[Number] =
  ## Read number of claim that row of reflection quotes.
  ##   It is percentiles and unit of cells, with outcome of value of its result (`outcomeResult`).
  ##   It is none for judgement; `claimsTurn` reads no estimate whose cells rise in no unit.
  if forecast.estimate.isNone: return
  let estimate = forecast.estimate.get
  some(Number(low: estimate.low, median: estimate.median, high: estimate.high,
    outcome: row.result.outcomeResult(estimate.unit), unit: estimate.unit))


func turnFirst(subagents: Subagents; is_reply = false): int =
  ## Locate first model turn whose reflections stop reads: current one, and refused one on reply.
  ##   Reply to refusal reads turn that `stop` refused too, since that stop wrote none (#1380).
  ##     Refused turn ends where model stops, so reply is model turn of its own (`turnsModel`).
  ##   `claimsTurn` and notice of gaps read it, so both count same reflections (#1515).
  subagents.turns - (if is_reply: 2 else: 1)


func isReflected*(subagents: Subagents; is_reply = false): bool =
  ## Decide whether turns that stop reads hold reflection (`turnFirst`).
  subagents.reflections.anyIt(it.place.turn >= subagents.turnFirst(is_reply = is_reply))


func claimsTurn*(
  subagents: Subagents;
  kinds: openArray[string];
  efforts: Table[string, string];
  project: string;
  is_reply = false
): seq[Claim] =
  ## Read claim of each row of each reflection of turns that stop reads, each of project.
  ##   Turns run from `turnFirst`, refused turn included on reply, to current one.
  ##   Row is read only where it quotes claim of block call took, and its cell under `State`
  ##       opens with marker.
  ##     Row of estimate whose cells rise in no unit is left out.
  ##       It holds no number, so it would score as judgement at 90%.
  ##   Claim takes latest row of its call and position, so reflection written again stands.
  ##     It keeps place of its first row, so claims come in order of first rows.
  let
    current = subagents.turns - 1
    turn_first = subagents.turnFirst(is_reply = is_reply)
    forecasts = subagents.forecastsTaken(kinds)
  var lut_index_by_identity: Table[string, int]  # Claim in `result` by key without state.
  for reflection in subagents.reflections:
    if reflection.place.turn notin turn_first..current: continue
    let (delegate, entry) = (reflection.delegate.toUuid, reflection.uuid.toUuid)
    if delegate.isNone or entry.isNone: continue  # Transcript of no UUID names no row (IV.2).
    let
      named = reflection.text.kindNamed(kinds)
      figures_subagent = reflection.text.figuresLine(LABELS_SUBAGENT)
      figures_critic = reflection.text.figuresLine(LABELS_CRITIC)
      rows = reflection.text.rowsReflection
      counts = forecasts.mapIt(rows.countQuoting(it))
    for n, row in rows:
      let state = row.state.stateCell
      if row.quoted.len == 0 or row.quoted == NO_PREDICTION or state == State.Unspecified: continue
      let found = subagents.forecastTaken(forecasts, counts, reflection, row, named)
      if found.isNone: continue
      let (call, forecast) = (subagents.calls[found.get.call], found.get.forecast)
      if forecast.is_estimate and forecast.estimate.isNone: continue
      let
        figures = (if call.kind == KIND_CRITIC and call.kind != named: figures_critic
          else: figures_subagent)
        identity = [reflection.delegate, call.id, $forecast.position].join("/")
        claim = Claim(
          date: reflection.timestamp[0 ..< min(LENGTH_DATE, reflection.timestamp.len)],
          delegate: TypeId[Delegate](uuid: delegate.get),
          project: project,
          kind: call.kind,
          call: call.id,
          effort: (if call.effort.len > 0: call.effort else: efforts.getOrDefault(call.kind)),
          text: row.quoted,
          confidence: forecast.confidence.get(row.confidence.confidenceCell),
          state: state,
          marker: Marker.Delegate,
          tokens: figures.tokens.get(0),
          cost: figures.cost.get(0),
          entry: TypeId[EntryTranscript](uuid: entry.get),
          row: n + 1,
          position: forecast.position,
          number: forecast.numberForecast(row),
          result: row.result,
          cause: (if row.cause.isPlaceholderCause: "" else: row.cause),
          form: forecast.form,
        )
      # Keep latest row of each claim at place of its first row.
      if identity in lut_index_by_identity:
        result[lut_index_by_identity[identity]] = claim
        continue
      lut_index_by_identity[identity] = result.len
      result.add claim


func claimsPicks*(
  picks: openArray[Pick]; turns: int; project: string; is_reply = false
): seq[Claim] =
  ## Read claim of each ruling of Architect in current model turn, each of project (#1435).
  ##   Reply to refusal reads turn that `stop` refused too, as `claimsTurn` does.
  ##   Confidence is chance of top option, so band of claim of yes or no holds it.
  ##     State is hit where ruling names top option, and miss elsewhere.
  ##   `choice` holds chance and label of each option, and baseline score reads chances
  ##       (`claims_scores.nim`).
  ##   Key is delegate, name of decision, 1 and state, so later stop adds no row.
  ##     Name holds home, so no name names two decisions (GUIDE.md).
  ##   Pick that holds no chance of option it names gives no row, since none scores it.
  ##     So does pick whose option lies past `z`, which takes no letter.
  ##     `parseTurn` builds none such, yet `Pick` is public (#1441).
  let
    current = turns - 1
    turn_first = (if is_reply: current - 1 else: current)
  for pick in picks:
    if pick.turn notin turn_first..current or pick.chosen notin 0..<pick.options.len or
        pick.chosen > high(Choice.chosen):
      continue
    let (delegate, entry) = (pick.delegate.toUuid, pick.uuid.toUuid)
    if delegate.isNone or entry.isNone: continue  # Transcript of no UUID names no row (IV.2).
    let state = (if pick.chosen == 0: State.Hit else: State.Miss)
    result.add Claim(
      date: pick.timestamp[0..<min(LENGTH_DATE, pick.timestamp.len)],
      delegate: TypeId[Delegate](uuid: delegate.get),
      project: project,
      kind: KIND_PICK,
      call: pick.name,
      text: pick.question,
      confidence: pick.options[0].chance,
      state: state,
      marker: Marker.Delegate,
      entry: TypeId[EntryTranscript](uuid: entry.get),
      row: pick.position,
      position: 1,
      result: char(ord('a') + pick.chosen) & ". " & pick.options[pick.chosen].label,
      choice: some(Choice(
        options: pick.options,
        chosen: pick.chosen,
      )),
    )


func quotedText(s: string): string =
  ## Write string as text format quotes it: `\`, `"` and each control character escaped.
  ##   UTF-8 stays as it is, which text format reads.
  result = "\""
  for ch in s:
    case ch
    of '\\': result.add "\\\\"
    of '"': result.add "\\\""
    of '\n': result.add "\\n"
    of '\r': result.add "\\r"
    of '\t': result.add "\\t"
    of '\0' .. '\x08', '\x0B', '\x0C', '\x0E' .. '\x1F', '\x7F':
      result.add "\\x" & ch.ord.toHex(2)
    else: result.add ch
  result.add "\""


func lineList[T](items: openArray[T]): string =
  ## Write items as one list of text format, each by `$`, as `[0.55, 0.45]` (#1441).
  "[" & items.mapIt($it).join(", ") & "]"


func lineOption(option: OptionChoice): string =
  ## Write option of choice as block of its list: `{chance: 0.55 label: "Score both"}`.
  ##   Zero chance and empty label stay out, as text format leaves defaults.
  var inside: seq[string]
  if option.chance != 0: inside.add "chance: " & $option.chance
  if option.label.len > 0: inside.add "label: " & option.label.quotedText
  "{" & inside.join(" ") & "}"


func lineClaim*(claim: Claim): string =
  ## Write claim as one line of log: field `claims` of `Log`, fields in order of their numbers.
  ##   Empty string, zero number, and unspecified state and unit stay out, as text format leaves
  ##     defaults.
  ##   Options of `choice` take list form of blocks (`lineOption`), as `D3 a` of #1441 rules.
  ##     Empty list stays out.
  ##   Option ruled takes its letter, as `D2 b` there rules.
  ##   Nil delegate and nil entry stay out too, as text format leaves default.
  ##   Key and address stay out, since reader derives each from fields (#1442).
  var fields: seq[string]
  template put(name, value: string) =
    ## Add field of name and its value, as text format writes it.
    fields.add name & ": " & value
  if claim.date.len > 0: put "date", claim.date.quotedText
  if claim.delegate.uuid != Uuid(): put "delegate", quotedText($claim.delegate)
  if claim.project.len > 0: put "project", claim.project.quotedText
  if claim.kind.len > 0: put "kind", claim.kind.quotedText
  if claim.call.len > 0: put "call", claim.call.quotedText
  if claim.model.len > 0: put "model", claim.model.quotedText
  if claim.effort.len > 0: put "effort", claim.effort.quotedText
  if claim.text.len > 0: put "text", claim.text.quotedText
  if claim.confidence != 0: put "confidence", $claim.confidence
  if claim.state != State.Unspecified: put "state", NAMES_STATE[claim.state]
  let marker = (if claim.marker == Marker.Unspecified: Marker.Delegate else: claim.marker)
  put "marker", NAMES_MARKER[marker]
  if claim.tokens != 0: put "tokens", $claim.tokens
  if claim.cost != 0: put "cost", $claim.cost
  if claim.number.isSome:
    let number = claim.number.get
    var inside = @["low: " & $number.low, "median: " & $number.median, "high: " & $number.high]
    if number.outcome.isSome: inside.add "outcome: " & $number.outcome.get
    if number.unit != UnitNumber.Unspecified: inside.add "unit: " & NAMES_UNIT[number.unit]
    fields.add FIELD_NUMBER & " { " & inside.join(" ") & " }"
  if claim.result.len > 0: put "result", claim.result.quotedText
  if claim.cause.len > 0: put "cause", claim.cause.quotedText
  if claim.choice.isSome:
    let choice = claim.choice.get
    var inside: seq[string]
    if choice.options.len > 0:
      inside.add FIELD_OPTIONS & ": " & choice.options.mapIt(it.lineOption).lineList
    inside.add "chosen: " & quotedText($char(ord('a') + choice.chosen))
    fields.add FIELD_CHOICE & " { " & inside.join(" ") & " }"
  if claim.entry.uuid != Uuid(): put "entry", quotedText($claim.entry)
  if claim.row != 0: put "row", $claim.row
  if claim.position != 0: put "position", $claim.position
  if claim.form != FormClaim.Unspecified: put "form", NAMES_FORM[claim.form]
  if claim.confidence_mapped.isSome: put "confidence_mapped", $claim.confidence_mapped.get
  FIELD_LOG & " { " & fields.join(" ") & " }"


func key*(claim: Claim): string =
  ## Name row by delegate, call, position of claim in its block and state, by `/` (#1442).
  ##   Row that resolver marks adds its marker, so its mark stands beside mark of delegate.
  ##   UUID stands in text of RFC 9562, as each key that prior hashes stood (#1049).
  ##   Empty where row names no delegate, so prior names none and row counts each time.
  if claim.delegate.uuid == Uuid(): return ""
  var parts = @[$claim.delegate.uuid, claim.call, $claim.position, NAMES_STATE[claim.state]]
  if claim.marker == Marker.Resolver: parts.add NAMES_MARKER[Marker.Resolver]
  parts.join($MARK_KEY)


func address*(claim: Claim): string =
  ## Locate row by delegate, entry of reflection and row, by `/`, each UUID in text of RFC 9562.
  ##   Empty where row names no delegate or no entry.
  if claim.delegate.uuid == Uuid() or claim.entry.uuid == Uuid(): return ""
  [$claim.delegate.uuid, $claim.entry.uuid, $claim.row].join($MARK_KEY)


func claimMarked*(key: string): string =
  ## Read claim and marker key names: key without its state.
  ##   Key `d/c/1/STATE_HIT/MARKER_RESOLVER` gives `d/c/1/MARKER_RESOLVER`.
  ##   Whole key stands where it holds no state.
  ##   So rows that mark one claim share it in roll (`claims_prior.nim`).
  let parts = key.split(MARK_KEY)
  if parts.len <= PART_STATE: return key
  (parts[0 ..< PART_STATE] & parts[PART_STATE + 1 .. ^1]).join($MARK_KEY)


func hashKey*(key: string): uint64 =
  ## Digest key of row by FNV-1a of 64 bits, as prior names each row it holds (#1049).
  ##   Each byte joins by xor, then meets prime of FNV, modulo `2^64`.
  ##   Collision makes row prior holds of new one; expected chance about `n² / 2^65` for `n` keys.
  result = OFFSET_FNV
  for ch in key: result = (result xor uint64(ord(ch))) * PRIME_FNV


func lineTally(tally: Tally): string =
  ## Write tally as block of list `tallies` of line of prior, fields in order of their numbers.
  ##   Partials of each sum take one list, as `D6` of #1441 records.
  ##   Empty string, zero and empty list stay out, as `lineClaim` leaves them.
  var fields: seq[string]
  template put(name, value: string) =
    ## Add field of name and its value, as text format writes it.
    fields.add name & ": " & value
  template putPartials(name: string; sum: SumExact) =
    ## Add field of name as one list of partials of sum, where sum holds any.
    let partials = sum.partials  # Bound once; each call splits sum again.
    if partials.len > 0: put name, partials.lineList
  if tally.model.len > 0: put "model", tally.model.quotedText
  if tally.effort.len > 0: put "effort", tally.effort.quotedText
  if tally.project.len > 0: put "project", tally.project.quotedText
  if tally.kind.len > 0: put "kind", tally.kind.quotedText
  let marker = (if tally.marker == Marker.Unspecified: Marker.Delegate else: tally.marker)
  put "marker", NAMES_MARKER[marker]
  if tally.band != 0: put "band", $tally.band
  if tally.rows != 0: put "rows", $tally.rows
  if tally.count != 0: put "count", $tally.count
  if tally.hits != 0: put "hits", $tally.hits
  if tally.hits_band != 0: put "hits_band", $tally.hits_band
  putPartials "confidence", tally.confidence
  putPartials "score", tally.score
  if tally.count_number != 0: put "count_number", $tally.count_number
  putPartials "score_number", tally.score_number
  "{" & fields.join(" ") & "}"


func linePrior*(prior: Prior): string =
  ## Write prior as one line for head of log: field `prior` of `Log`.
  ##   Keys take one list, as `D6` of #1441 records; empty list stays out.
  ##   Tallies take one list of blocks, as options of choice do, as `D7` there records.
  var fields: seq[string]
  if prior.date_first.len > 0: fields.add "date_first: " & prior.date_first.quotedText
  if prior.date_last.len > 0: fields.add "date_last: " & prior.date_last.quotedText
  if prior.keys.len > 0: fields.add "keys: " & prior.keys.lineList
  if prior.tallies.len > 0:
    fields.add FIELD_TALLIES & ": " & prior.tallies.mapIt(it.lineTally).lineList
  OPENING_PRIOR & fields.join(" ") & CLOSING_ROW


func skipSpaces(cursor: var Cursor) =
  ## Move cursor past each space.
  while cursor.at < cursor.line.len and cursor.line[cursor.at] == ' ': inc cursor.at


func word(cursor: var Cursor): string =
  ## Read run of characters up to space, colon, brace, quote, comma or bracket.
  while cursor.at < cursor.line.len and
      cursor.line[cursor.at] notin {' ', '"', ',', ':', '[', ']', '{', '}'}:
    result.add cursor.line[cursor.at]
    inc cursor.at


func quoted(cursor: var Cursor): string =
  ## Read quoted text from its opening quote, undoing each escape that `quotedText` writes.
  inc cursor.at
  while cursor.at < cursor.line.len and cursor.line[cursor.at] != '"':
    if cursor.line[cursor.at] == '\\' and cursor.at + 1 < cursor.line.len:
      inc cursor.at
      case cursor.line[cursor.at]
      of '\\', '"': result.add cursor.line[cursor.at]
      of 'n': result.add '\n'
      of 'r': result.add '\r'
      of 't': result.add '\t'
      of 'x':  # Two hex digits alone, since `parseHexInt` reads `_`, `x` and `#` too.
        let digits = cursor.line.substr(cursor.at + 1, cursor.at + 2)
        if digits.len < 2 or not digits.allCharsInSet(HexDigits):
          raise newException(ValueError,
            &"Quoted text of row cuts escape of hex short; got `{cursor.line}`.")
        result.add char(parseHexInt(digits))
        cursor.at += 2
      else:  # Escape that `protoc` refuses, or reads otherwise, as `\101` for `A`.
        raise newException(ValueError,
          &"Quoted text of row holds escape that `quotedText` never writes; got `{cursor.line}`.")
    else: result.add cursor.line[cursor.at]
    inc cursor.at
  if cursor.at >= cursor.line.len:
    raise newException(ValueError, &"Quoted text of row has no closing quote; got `{cursor.line}`.")
  inc cursor.at


func value(cursor: var Cursor): string =
  ## Read value of field as it stands: quoted text with its quotes and escapes, else `word`.
  ##   So reader of each field reads text only where it is quoted, as `protoc` does (`toText`).
  if cursor.at >= cursor.line.len or cursor.line[cursor.at] != '"': return cursor.word
  let start = cursor.at
  inc cursor.at
  while cursor.at < cursor.line.len and cursor.line[cursor.at] != '"':
    if cursor.line[cursor.at] == '\\': inc cursor.at
    inc cursor.at
  if cursor.at >= cursor.line.len:
    raise newException(ValueError, &"Quoted text of row has no closing quote; got `{cursor.line}`.")
  inc cursor.at
  cursor.line[start..<cursor.at]


func toText(value: string): string =
  ## Read text of quoted value, undoing each escape that `quotedText` writes.
  ##   `ValueError` for value with no quotes, as `protoc` refuses it (#1441).
  if value.len < 2 or value[0] != '"' or value[^1] != '"':
    raise newException(ValueError, &"Field of text holds no quoted text; got `{value}`.")
  var cursor = Cursor(line: value)
  cursor.quoted


func numeral(value: string): string =
  ## Give value of number where it stands as `$` writes it, as `0.55`, `-3` or `1e-300`.
  ##   `ValueError` for `+` that opens it, `_` in it, or 0 before digit after any `-`.
  ##     `protoc` refuses each, or reads `010` as octal 8 where `parseInt` reads 10 (#1441).
  let unsigned = (if value.startsWith('-'): value[1..^1] else: value)
  if value.startsWith('+') or '_' in value or
      (unsigned.len > 1 and unsigned[0] == '0' and unsigned[1] in Digits):
    raise newException(ValueError, &"Number of row stands in form of no writer; got `{value}`.")
  value


iterator itemsList(cursor: var Cursor): int =
  ## Yield index of each item of list that opens at cursor, from 0, as caller reads item there.
  ##   Cursor then passes closing bracket, as text format reads `[0.55, 0.45]` (#1441).
  ##   Empty list yields none.
  ##   Raise `ValueError` for list that does one of these, as `protoc` refuses each:
  ##     Holds empty item, as `[, 0.5]` or `[0.5, ]`.
  ##     Holds no comma between two items.
  ##     Ends where line does.
  inc cursor.at
  cursor.skipSpaces
  if cursor.at < cursor.line.len and cursor.line[cursor.at] == ']':
    inc cursor.at
  else:
    var index = 0
    while true:
      cursor.skipSpaces
      if cursor.at < cursor.line.len and cursor.line[cursor.at] in {',', ']'}:
        raise newException(ValueError, &"List of log holds empty value; got `{cursor.line}`.")
      yield index
      inc index
      cursor.skipSpaces
      if cursor.at >= cursor.line.len:
        raise newException(ValueError, &"Line of log ends inside list; got `{cursor.line}`.")
      if cursor.line[cursor.at] == ']':
        inc cursor.at
        break
      if cursor.line[cursor.at] != ',':
        raise newException(ValueError,
          &"List of log has no comma between values; got `{cursor.line}`.")
      inc cursor.at


func values(cursor: var Cursor): seq[string] =
  ## Read value of field, or each value of its list (`itemsList`).
  if cursor.at >= cursor.line.len or cursor.line[cursor.at] != '[': return @[cursor.value]
  for _ in cursor.itemsList: result.add cursor.value


func valueName[E: enum](names: array[E, string], value: string): E =
  ## Find value of enum whose name of `claims.proto` is value; `ValueError` where none is.
  for member, name in names:
    if name == value: return member
  raise newException(ValueError, &"Row of log holds no known value of enum; got `{value}`.")


func indexLetter(value: string): int =
  ## Locate option that letter names, from 0, as `b` gives 1; `ValueError` for other value.
  if value.len != 1 or value[0] notin 'a'..'z':
    raise newException(ValueError, &"Choice of row names no option by letter; got `{value}`.")
  ord(value[0]) - ord('a')


func markField(names: var HashSet[string]; path: string; repeated: openArray[string]) =
  ## Mark field of path as read in its block; `ValueError` where field of one value comes twice.
  if path notin repeated and names.containsOrIncl(path):
    raise newException(ValueError, &"Field of log holds one value but comes twice; got `{path}`.")


func fieldsBlock(
  cursor: var Cursor;
  nest: string;
  nested, repeated: openArray[string];
  fields: var seq[tuple[nest, name, value: string]]
) =
  ## Read each field of block that cursor stands in, then pass its closing brace (`fieldsLine`).
  ##   Nest is path of block, empty for line itself.
  template readBlock(path: string) =
    ## Read block of field of path that opens at cursor, after field of empty name opening it.
    if cursor.at >= cursor.line.len or cursor.line[cursor.at] != '{':
      raise newException(ValueError, &"Field of log holds no block; got `{path}`.")
    inc cursor.at
    fields.add (path, "", "")
    cursor.fieldsBlock(path, nested, repeated, fields)

  var names: HashSet[string]
  while true:
    cursor.skipSpaces
    if cursor.at >= cursor.line.len:
      raise newException(ValueError, &"Line of log ends inside field; got `{cursor.line}`.")
    if cursor.line[cursor.at] == '}':
      inc cursor.at
      return
    let name = cursor.word
    if name.len == 0:
      raise newException(ValueError, &"Field of log has no name; got `{cursor.line}`.")
    let path = (if nest.len == 0: name else: nest & MARK_NEST & name)
    names.markField(path, repeated)
    cursor.skipSpaces
    let has_colon = cursor.at < cursor.line.len and cursor.line[cursor.at] == ':'
    if has_colon:
      inc cursor.at
      cursor.skipSpaces
    let is_list = cursor.at < cursor.line.len and cursor.line[cursor.at] == '['
    if is_list and path notin repeated:
      raise newException(ValueError, &"Field of log holds one value but gives list; got `{path}`.")
    if path in nested:
      if is_list:
        for _ in cursor.itemsList: readBlock(path)
      else: readBlock(path)
      continue
    if cursor.at < cursor.line.len and cursor.line[cursor.at] == '{':
      raise newException(ValueError, &"Line of log opens block of no known field; got `{path}`.")
    if not has_colon:
      raise newException(ValueError, &"Field of log has no colon after its name; got `{name}`.")
    for value in cursor.values: fields.add (nest, name, value)


func fieldsLine(
  line, opening: string; nested, repeated: openArray[string]
): seq[tuple[nest, name, value: string]] =
  ## Read each field of one line of text format that opens with opening, in order.
  ##   Each comes with path of block that holds it, as `choice.options`; empty outside each.
  ##   Field of `nested` holds block, by path.
  ##     Block opens with field of empty name, which no other field takes.
  ##     Its colon is optional, as in text format.
  ##     Rejected: block in angle brackets, which `protoc` reads too, since writer writes none.
  ##   Field whose value is list comes once for each value, in order (`values`).
  ##   Each value comes as it stands, with quotes and escapes of text (`value`).
  ##   Field of `repeated` takes list or second value, by path as `choice.options` (#1441).
  ##     Field of both takes list of blocks, as `options: [{chance: 0.55}, {chance: 0.45}]`.
  ##   Raise `ValueError` for line that does one of these, as `protoc` refuses each:
  ##     Opens or closes otherwise.
  ##     Ends inside field.
  ##     Holds field of no name, as `: 1`.
  ##     Opens block of field outside `nested`, or gives value of no block to field of it.
  ##     Names field outside `nested` with no colon.
  ##     Gives list, or second value, to field outside `repeated` (`markField`).
  ##     Holds list that `itemsList` refuses.
  ##     Holds text after its closing brace.
  if not (line.startsWith(opening) and line.endsWith(CLOSING_ROW)):
    raise newException(ValueError, &"Line of log opens or closes in no known way; got `{line}`.")
  var cursor = Cursor(line: line, at: opening.len)
  cursor.fieldsBlock("", nested, repeated, result)
  if cursor.at != line.len:
    raise newException(ValueError, &"Line of log holds text after its closing brace; got `{line}`.")


func readTypeId[T](text: string, t: typedesc[T], field: string): TypeId[T] =
  ## Read TypeID that field of row holds, as type of field asks (IV.2).
  ##   `ValueError` names first rule of TypeID that text breaks, other prefix among them.
  let id = text.toTypeId(T)
  if id.isNone:
    raise newException(ValueError, &"Field `{field}` of row holds no TypeID of type `{$T}`, " &
      &"which reads `{T.prefix}_` then 26 characters of base32, as `lineClaim` writes it; " &
      &"text breaks rule `{text.flaw(T).get}` of `bouncer`; got `{text}`.")
  id.get


func readUuid(text, field: string): Uuid =
  ## Read bare UUID that row of earlier form holds; `ValueError` where text holds none.
  let uuid = text.toUuid
  if uuid.isNone:
    raise newException(ValueError, &"Field `{field}` of row of earlier form holds no UUID, " &
      &"which reads 32 digits of hex in groups of 8, 4, 4, 4 and 12; got `{text}`.")
  uuid.get


func claimLine*(line: string): Claim =
  ## Read claim of one row that `lineClaim` writes, each field by its name.
  ##   `ValueError` for row that `fieldsLine` refuses, or that holds unknown field or value.
  ##   `ValueError` too for choice that names no option chosen, which default reads as `a` (#1441).
  ##   Field of text takes quoted value alone, as `protoc` reads it (`toText`).
  ##   Number takes form that writer writes alone (`numeral`).
  ##   Field of option goes to option opened last, since option holds no block.
  ##   Delegate and entry read as TypeID of their type, so other prefix fails (#1454).
  ##   Row of earlier form holds bare delegate, `address` and `key` (`FIELDS_CLAIM_EARLIER`).
  ##     Reader takes entry, row and position from them.
  ##     It refuses key or address that differs from fields, so no row carries two truths (#1442).
  ##     Branch that forked before TypeID form appends such rows until it merges `main`.
  var
    has_chosen = false
    is_delegate_bare = false  # Delegate stands as bare UUID, as row of earlier form holds it.
    key_earlier, address_earlier: string  # Key and address that row of earlier form stores.
  for (nest, name, value) in line.fieldsLine(OPENING_ROW, PATHS_BLOCK_ROW, PATHS_REPEATED_ROW):
    if nest == FIELD_NUMBER:
      case name
      of "": result.number = some(Number())
      of "low": result.number.get.low = value.numeral.parseFloat
      of "median": result.number.get.median = value.numeral.parseFloat
      of "high": result.number.get.high = value.numeral.parseFloat
      of "outcome": result.number.get.outcome = some(value.numeral.parseFloat)
      of "unit": result.number.get.unit = NAMES_UNIT.valueName(value)
      else: raise newException(ValueError, &"Number of row holds unknown field; got `{name}`.")
      continue
    if nest == FIELD_CHOICE:
      case name
      of "": result.choice = some(Choice())
      of "chosen":
        result.choice.get.chosen = value.toText.indexLetter
        has_chosen = true
      else: raise newException(ValueError, &"Choice of row holds unknown field; got `{name}`.")
      continue
    if nest == PATH_OPTIONS:
      case name
      of "": result.choice.get.options.add OptionChoice()
      of "chance": result.choice.get.options[^1].chance = value.numeral.parseFloat
      of "label": result.choice.get.options[^1].label = value.toText
      else: raise newException(ValueError, &"Option of row holds unknown field; got `{name}`.")
      continue
    case name
    of "date": result.date = value.toText
    of "delegate":
      let
        text = value.toText
        uuid = text.toUuid  # Bare UUID of earlier row, read once.
      is_delegate_bare = uuid.isSome
      result.delegate =
        if is_delegate_bare: TypeId[Delegate](uuid: uuid.get)
        else: text.readTypeId(Delegate, "delegate")
    of "project": result.project = value.toText
    of "kind": result.kind = value.toText
    of "call": result.call = value.toText
    of "model": result.model = value.toText
    of "effort": result.effort = value.toText
    of "text": result.text = value.toText
    of "confidence": result.confidence = value.numeral.parseFloat
    of "state": result.state = NAMES_STATE.valueName(value)
    of "marker": result.marker = NAMES_MARKER.valueName(value)
    of "tokens": result.tokens = value.numeral.parseInt
    of "cost": result.cost = value.numeral.parseFloat
    of "address":
      address_earlier = value.toText
      let parts = address_earlier.split(MARK_KEY)
      if parts.len != 3:
        raise newException(ValueError,
          &"Address of row holds no three parts; got `{address_earlier}`.")
      result.entry = TypeId[EntryTranscript](uuid: parts[1].readUuid("address"))
      result.row = parts[2].numeral.parseInt
    of "key":
      key_earlier = value.toText
      let parts = key_earlier.split(MARK_KEY)
      if parts.len <= PART_POSITION:
        raise newException(ValueError, &"Key of row names no position; got `{key_earlier}`.")
      result.position = parts[PART_POSITION].numeral.parseInt
    of "result": result.result = value.toText
    of "cause": result.cause = value.toText
    of "entry": result.entry = value.toText.readTypeId(EntryTranscript, "entry")
    of "row": result.row = value.numeral.parseInt
    of "position": result.position = value.numeral.parseInt
    of "form": result.form = NAMES_FORM.valueName(value)
    of "confidence_mapped": result.confidence_mapped = some(value.numeral.parseFloat)
    else: raise newException(ValueError, &"Row of log holds unknown field; got `{name}`.")

  # Refuse choice whose option ruled would read as `a`, its default.
  if result.choice.isSome and not has_chosen:
    raise newException(ValueError, &"Choice of row names no option chosen; got `{line}`.")

  # Refuse row of earlier form whose stored key or address differs from its fields.
  if is_delegate_bare and key_earlier.len == 0:
    raise newException(ValueError, &"Bare UUID of delegate stands only in row of earlier form, " &
      &"which holds `key`; got `{line}`.")
  if key_earlier.len > 0 and key_earlier != result.key:
    raise newException(ValueError, &"Key of row differs from its fields: `{result.key}`; got " &
      &"`{key_earlier}`.")
  if address_earlier.len > 0 and address_earlier != result.address:
    raise newException(ValueError, &"Address of row differs from its fields: " &
      &"`{result.address}`; got `{address_earlier}`.")


func priorLine*(line: string): Prior =
  ## Read prior of line that `linePrior` writes, each field by its name.
  ##   `ValueError` for line that `fieldsLine` refuses, or that holds unknown field or value.
  ##   Field of text takes quoted value alone, as `protoc` reads it (`toText`).
  ##   Number takes form that writer writes alone (`numeral`).
  ##   Field of tally goes to tally opened last, since tally holds no block.
  var tallies: seq[Tally]
  let fields = line.fieldsLine(OPENING_PRIOR, [FIELD_TALLIES], PATHS_REPEATED_PRIOR)
  for (nest, name, value) in fields:
    if nest == FIELD_TALLIES:
      if name.len == 0:
        tallies.add Tally()
        continue
      template tally: untyped = tallies[^1]  # Alias; `let` would copy tally written.
      case name
      of "model": tally.model = value.toText
      of "effort": tally.effort = value.toText
      of "project": tally.project = value.toText
      of "kind": tally.kind = value.toText
      of "marker": tally.marker = NAMES_MARKER.valueName(value)
      of "band":
        tally.band = value.numeral.parseInt
        if tally.band notin int(int32.low)..int(int32.high):  # Field `int32` of `claims.proto`.
          raise newException(ValueError, &"Band of tally passes range of `int32`; got `{value}`.")
      of "rows": tally.rows = value.numeral.parseInt
      of "count": tally.count = value.numeral.parseInt
      of "hits": tally.hits = value.numeral.parseInt
      of "hits_band": tally.hits_band = value.numeral.parseInt
      of "confidence": tally.confidence.add value.numeral.parseFloat
      of "score": tally.score.add value.numeral.parseFloat
      of "count_number": tally.count_number = value.numeral.parseInt
      of "score_number": tally.score_number.add value.numeral.parseFloat
      else: raise newException(ValueError, &"Tally of prior holds unknown field; got `{name}`.")
      continue
    case name
    of "date_first": result.date_first = value.toText
    of "date_last": result.date_last = value.toText
    of "keys": result.keys.add value.numeral.parseBiggestUInt
    else: raise newException(ValueError, &"Prior of log holds unknown field; got `{name}`.")
  result.tallies = tallies


func logText*(text: string): Log =
  ## Read prior and claim of each row of log text, in order.
  ##   Blank line and comment line, as header of log, read as none.
  ##   Prior reads wherever it stands.
  ##   Log of several priors reads as one whose keys hold keys of each other.
  ##     That is as `union` joins two rolls of rows one of other.
  ##   `ValueError` where no prior holds keys of each other, and for two priors of same keys and
  ##   other tallies.
  var priors: seq[Prior]
  for line in text.splitLines:
    let row = line.strip
    if row.len == 0 or row[0] == MARK_COMMENT: continue
    if row.startsWith(OPENING_PRIOR): priors.add row.priorLine
    else: result.claims.add row.claimLine
  if priors.len == 0: return
  var widest = priors[0]
  for prior in priors:
    if prior.keys.len > widest.keys.len: widest = prior
  let keys = widest.keys.toHashSet
  for prior in priors:
    let is_other = prior.keys.len == widest.keys.len and prior != widest
    if is_other or not (prior.keys.toHashSet <= keys):
      raise newException(ValueError, "Two priors of log hold other rows, as merge of two rolls " &
        "that differ writes; got `" & $prior.keys.len & "` and `" & $widest.keys.len & "` key(s).")
  result.prior = some(widest)


func claimsCounted*(log: Log): seq[Claim] =
  ## Read claims of rows of log that count, in order.
  ##   Each key counts once, in prior that names it (`hashKey`), else in its first row.
  ##   Row of no key counts each time, since prior names none.
  var seen = (if log.prior.isSome: log.prior.get.keys.toHashSet else: initHashSet[uint64]())
  for claim in log.claims:
    if claim.key.len > 0:
      let hash = claim.key.hashKey
      if hash in seen: continue
      seen.incl hash
    result.add claim


func claimsLog*(text: string): seq[Claim] =
  ## Read claim of each row of log text, in order, as `logText` reads it, copies included.
  text.logText.claims


func rowsLog*(text: string): int =
  ## Count rows of log text: lines that open with `claims {`, as `lineClaim` writes each.
  text.splitLines.countIt(it.startsWith(OPENING_ROW))


func keysIn*(text: string): HashSet[string] =
  ## Read key of each row of log text, from its fields (`key`), rows of earlier form too.
  ##   Line that reader refuses, and row of no key, give none.
  for line in text.splitLines:
    if not line.startsWith(OPENING_ROW): continue
    try:
      let key = line.claimLine.key
      if key.len > 0: result.incl key
    except ValueError: discard


func isLog*(path: string): bool =
  ## Decide whether path from root names log of claims: file of rolled rows, or file of one branch.
  let (folder, name) = path.splitPath
  name == FILE_LOG or (folder.extractFilename == DIRECTORY_LOG and name.endsWith(EXTENSION_LOG))


func folderLog*(path: string): string =
  ## Read folder of project whose rows log at path holds (`isLog`).
  ##   Folder `claims` goes first, so file of branch named `claims` reads as file of branch.
  let folder = path.parentDir
  if folder.extractFilename == DIRECTORY_LOG: folder.parentDir else: folder


func pathLog*(branch: string): string =
  ## Read path from root of file branch writes rows to, in folder of its project (`folderLog`).
  ##   Path is empty where branch is outside grammar.
  ##     Checkout of root curator, which keeps `main` detached, is such.
  ##   Cost: `curator/<name>` and `curator/overseer/<name>` share one file, as both write in
  ##       overseer.
  let parsed = branch.parseBranch
  if parsed.isNone: return ""
  let folder =
    case parsed.get.role
    of Role.Curator: DIRECTORY_CURATOR
    of Role.CuratorProject, Role.Contributor: parsed.get.nameRole
  folder / DIRECTORY_LOG / parsed.get.name & EXTENSION_LOG


func addFile(joined: var string; text: string) =
  ## Add text of next file of log of project to text of files before it.
  ##   Head of first file stands, and comment lines of each next file go.
  if joined.len == 0:
    joined = text
    return
  if not joined.endsWith("\n"): joined.add "\n"
  for line in text.splitLines:
    if line.len > 0 and line[0] != MARK_COMMENT: joined.add line & "\n"


func projectBranch*(branch: string): string =
  ## Read project rows of branch belong to: role string of branch that names role, else `curator`.
  ##   Rest branch names role too, so rows of resting delegate keep its project (`D4 a` of #1491).
  ##   Detached checkout names no role, as root curator keeps it (CURATOR.md, Branch and commits).
  ##     Tool branch (`claude/...`) names none either, so its rows take `curator` too.
  let parsed = branch.parseBranchRole
  if parsed.isSome: parsed.get.nameRole else: CURATOR


proc logsTree*(root: string): seq[Log] =
  ## Read log of claims of each project that tree holds, in order of its first path (`listPaths`).
  ##   Log joins each file of project (`addFile`), so prior of one names row of other.
  ##   So figures join log of each project (#964).
  ##   They sum prior of each into one prior of repository (#1049).
  var texts: OrderedTable[string, string]  # Text of log of each project, by its folder.
  for path in root.listPaths:
    if path.isLog: texts.mgetOrPut(path.folderLog).addFile readFile(root / path)
  for text in texts.values: result.add text.logText


proc pathsLog*(root, folder: string): seq[string] =
  ## List path from root of each file of log of project at folder, as `listPaths` sorts them.
  ##   Rolled rows come first, then file of each branch by its name.
  ##   Disk answers, so read takes no call of git.
  if fileExists(root / folder / FILE_LOG): result.add folder / FILE_LOG
  let files = toSeq(walkDir(root / folder / DIRECTORY_LOG, relative = true))
  for name in files.filterIt(it.kind == pcFile).mapIt(it.path).sorted:
    if name.endsWith(EXTENSION_LOG): result.add folder / DIRECTORY_LOG / name


proc textProject*(root, folder: string): string =
  ## Read text of log of project at folder, each file joined (`addFile`); empty where it holds none.
  for path in pathsLog(root, folder): result.addFile readFile(root / path)


proc claimsTree*(root: string): seq[Claim] =
  ## Read claim of each row that counts of each log of claims that tree holds, in order of its path
  ##   (`claimsCounted`).
  for log in root.logsTree: result.add log.claimsCounted


proc pathWaiting*(): string =
  ## Read path of file of rows that wait outside tree: under `KEY_CLAIMS` where set, else under
  ##   home.
  let root = getEnv(KEY_CLAIMS)
  (if root.len > 0: root else: getHomeDir() / DIRECTORY_CLAIMS) / FILE_WAITING


proc warn(line: string) =
  ## Write line to standard error, or drop it where system refuses it.
  ##   Full disk that refuses log can hold standard error too, and hook then refuses no turn.
  try: stderr.writeLine line
  except IOError: discard


proc writeLines(path, text: string) =
  ## Add lines of text at end of file at path, opening it with `HEADER_LOG` where it is new.
  ##   Whole file goes to path at once, or none of it (`writeWhole`).
  var before = (if fileExists(path): readFile(path) else: HEADER_LOG)
  if before.len > 0 and not before.endsWith("\n"): before.add "\n"
  createDir(path.parentDir)
  writeWhole(path, before & text)


proc appendClaims*(root, branch, waiting: string; claims: openArray[Claim]): int =
  ## Add each claim whose key neither log of project nor file `waiting` holds to file of branch.
  ##   Else, for checkout outside grammar, add it to `waiting`.
  ##   Count claims written.
  let relative = branch.pathLog
  var
    known: HashSet[string]
    text = ""
  if relative.len > 0: known.incl textProject(root, relative.folderLog).keysIn
  if fileExists(waiting): known.incl readFile(waiting).keysIn
  for claim in claims:
    if claim.key in known: continue
    known.incl claim.key
    text.add claim.lineClaim & "\n"
    inc result
  if text.len > 0: writeLines((if relative.len > 0: root / relative else: waiting), text)


func projectLine(line: string): string =
  ## Read project of row of log text: quoted value after first `project: "` of line, else empty.
  ##   Field comes before `text`, which alone holds prose, so first such mark opens field.
  ##   Empty project marks row of no writer here, since `projectBranch` gives `curator` at least.
  ##     No branch takes such row, so it waits until hand removes it.
  let at = line.find(FIELD_PROJECT)
  if at < 0: return
  let
    start = at + FIELD_PROJECT.len
    stop = line.find('"', start)
  if stop > start: result = line[start ..< stop]


func projectsTaken(branch: string): seq[string] =
  ## Read projects whose rows waiting outside tree work branch takes: its own (`D4 a` of #1491).
  ##   Branch of curator project takes rows of `curator` too, which root curator writes (#1494).
  ##     So rows of its detached checkout ride in current pull request.
  ##   Checkout outside grammar takes none, since it commits nothing.
  let parsed = branch.parseBranch
  if parsed.isNone: return
  result.add parsed.get.nameRole
  if parsed.get.role == Role.CuratorProject: result.add CURATOR


func rowsTaken(text, branch: string): seq[string] =
  ## Read each row of log text whose project branch takes (`projectsTaken`).
  let projects = branch.projectsTaken
  text.splitLines.filterIt(it.startsWith(OPENING_ROW) and it.projectLine in projects)


proc moveClaims*(root, branch, waiting: string): tuple[moved: int, path: string] =
  ## Move each row of file `waiting` that branch takes, and whose key log of its project lacks, into
  ##     file of branch.
  ##   Count rows moved, with path of that file from root.
  ##   Work branch takes rows of its project (`projectsTaken`), so they ride in current pull
  ##       request (#1491).
  ##     Row keeps project that wrote it, whatever log takes it.
  ##   `waiting` stays, so `commitWaiting` frees each row once `HEAD` holds it.
  ##     Row with no key moves again at each run that finds it there, since nothing names its copy.
  ##   Path is empty for checkout outside grammar, and nothing moves.
  result.path = branch.pathLog
  if result.path.len == 0 or not fileExists(waiting): return
  let known = textProject(root, result.path.folderLog).keysIn
  var text = ""
  for line in readFile(waiting).rowsTaken(branch):
    let keys = line.keysIn
    if keys.len > 0 and keys.toSeq[0] in known: continue
    text.add line & "\n"
    inc result.moved
  if text.len > 0: writeLines(root / result.path, text)


func identity*(claim: Claim): string =
  ## Name claim by UUID of its delegate, its call and its place in block, whoever marked it.
  ##   So row of bare UUID and row of TypeID name one delegate.
  [$claim.delegate.uuid, claim.call, $claim.position].join($MARK_KEY)


iterator judged*(claims: openArray[Claim]): lent Claim =
  ## Walk over first mark of each judgement that delegate marked as hit or miss (`identity`).
  ##   Number, pick, mark of resolver, `NaN` and figure at or outside 0 and 1 give none.
  ##     Bound takes no baseline score either (`scoreBaseline`), and its log odds are infinite.
  var seen: HashSet[string]
  for claim in claims:
    if claim.kind == KIND_PICK or claim.number.isSome or claim.marker == Marker.Resolver or
        claim.state notin {State.Hit, State.Miss} or
        not (claim.confidence > 0 and claim.confidence < 1):  # `NaN` fails both.
      continue
    if not seen.containsOrIncl(claim.identity): yield claim


func toJudgementScored*(claim: Claim): JudgementScored =
  ## Read judgement of claim, as map of forms reads it.
  ##   Form is its cell, else guess from its words, for row before column of form (`guessForm`).
  JudgementScored(
    date: claim.date,
    order: [$claim.delegate.uuid, claim.call].join($MARK_KEY),
    position: claim.position,
    kind: claim.kind,
    form: (if claim.form != FormClaim.Unspecified: claim.form else: claim.text.guessForm.form),
    confidence: claim.confidence,
    is_hit: claim.state == State.Hit,
    confidence_mapped: claim.confidence_mapped,
  )


func judgementsScored*(claims: openArray[Claim]): seq[JudgementScored] =
  ## Read each judgement that delegate marked as hit or miss, once (`judged`).
  ##   First mark of each claim counts, as backtest on #1515 read it.
  for claim in claims.judged: result.add claim.toJudgementScored


func isJudgement(claim: Claim): bool =
  ## Decide whether claim is judgement of delegate: neither number nor pick.
  claim.number.isNone and claim.kind != KIND_PICK


func mapClaims*(claims: var seq[Claim]; earlier: openArray[Claim]) =
  ## Give each judgement of claims figure that map of earlier claims gives its form (#1515).
  ##   Map reads last judgements of each form (`windowForms`), and none of claims it maps.
  ##     So log scores map as it stood before outcome of each claim, out of sample.
  ##   Judgement whose row names no form maps by form of its words, as older row does.
  ##     Its field of form stays unspecified, so log keeps form of column apart from form of words.
  let map = earlier.judgementsScored.windowForms.fitMap
  for claim in claims.mitems:
    if not claim.isJudgement: continue
    let form = (if claim.form != FormClaim.Unspecified: claim.form else: claim.text.guessForm.form)
    claim.confidence_mapped = map.mapped(form, claim.confidence)


proc logStop*(
  root, branch, waiting: string;
  subagents: Subagents;
  refusal = "";
  is_reply = false;
  picks: openArray[Pick] = []
): Option[int] =
  ## Add claims of current model turn to log of branch, as `stop` does at each stop that passes.
  ##   Else add them to `waiting`.
  ##   Each judgement takes figure of map of its form, fitted on earlier rows of tree (`mapClaims`).
  ##   Claims of reflections come first, then claim of each ruling of Architect (`claimsPicks`).
  ##   Stop that refuses, by `refusal`, writes none, so reflection written again stands (#1380).
  ##     Reply to refusal always passes (`verdictStop`), and reads refused turn too (`claimsTurn`).
  ##   Result counts claims written, and is none where read or write fails (IV.4).
  ##   Error goes to stderr, so log that cannot be written refuses no turn.
  if refusal.len > 0: return some(0)
  try:
    let project = branch.projectBranch
    var claims = subagents.claimsTurn(
      readKinds(root), readEfforts(root), project, is_reply = is_reply
    ) & claimsPicks(picks, subagents.turns, project, is_reply = is_reply)

    # Give each judgement figure of map that earlier rows of tree fit, read only where one waits.
    #   Log that reads no way leaves map of no claim, so stop still writes rows.
    if claims.anyIt(it.isJudgement):
      claims.mapClaims(try: root.claimsTree except IOError, OSError, ValueError: @[])
    some(appendClaims(root, branch, waiting, claims))
  except IOError, OSError:
    warn "Log of claims is not written; got `" & getCurrentExceptionMsg() & "`."
    none(int)


func phraseKinds(kinds: openArray[string]): string =
  ## Render kinds as subject of commit of log names them: `reviewer`, `builder and the critic`,
  ##   or `builder, the critic and the resolver`.
  if kinds.len < 2: kinds.join
  else: kinds[0 ..< ^1].join(", the ") & " and the " & kinds[^1]


func messageClaims(path: string, kinds: openArray[string]): (string, string) =
  ## Render subject and body of commit of log at path that adds rows of kinds.
  ##   Scope is project of log, as `overseer` for log of root branch of curator.
  ##   Subject wider than `SUBJECT_MAX` names subagents, since commit hook refuses it otherwise.
  let
    opening = &"chore({path.folderLog.extractFilename}): log the claims of the "
    named = opening & kinds.phraseKinds
    subject = if named.runeLen <= SUBJECT_MAX: named else: opening & "subagents"
  (subject, "The `stop` hook or `koch claims` commits the rows of each reflection, by the path " &
    "of the log alone.")


proc isOperationGit(root: string): bool =
  ## Decide whether merge, cherry-pick, revert or rebase is in progress in checkout at root.
  for name in PATHS_OPERATION:
    let at = fieldsGit(root, ["rev-parse", "--path-format=absolute", "--git-path", name])[0].strip
    if fileExists(at) or dirExists(at): return true


proc rowsCommitted*(root, commit, folder: string): seq[string] =
  ## Read each row of log of project at folder in commit or tree, over each of its files.
  ##   One call of git reads every file, whatever their count (`linesCommitted`).
  ##   Prior and comment give none.
  ##   Empty where commit holds none; `IOError` where git fails.
  linesCommitted(root, commit, OPENING_ROW,
    [folder / FILE_LOG, ":(glob)" & folder / DIRECTORY_LOG / "*" & EXTENSION_LOG])


proc keysHead(root, folder: string): HashSet[string] =
  ## Read key of each row that log of project at folder holds at `HEAD` (`rowsCommitted`).
  rowsCommitted(root, "HEAD", folder).join("\n").keysIn


proc changesLog(root, folder: string): seq[tuple[path: string, is_new: bool]] =
  ## List each file of log of project at folder that differs from `HEAD`, and whether that lacks it.
  for field in fieldsGit(root, ["status", "--no-renames", "--porcelain", "--untracked-files=all",
      "-z", "--", folder / FILE_LOG, folder / DIRECTORY_LOG]):
    let path = field[3..^1]
    if path.isLog: result.add (path, field[0] in {'?', 'A'})


proc gatherRows(root, own: string; changes: openArray[tuple[path: string, is_new: bool]]) =
  ## Move each row that no commit of `HEAD` holds from other files of its log into file `own`.
  ##   Switch of branch carries file that waits for its commit along, as after `test` commit.
  ##     Next branch commits its own file alone, so row left there reached no commit.
  ##   Row of `claims.txtpb` that hook of earlier form wrote, and no commit holds, moves so too.
  ##   Row that `HEAD` holds in other file stays, as roll that waits for its commit writes it.
  ##   Row goes into `own` first, so stop between two steps leaves copy and loses none.
  ##     Next run finds that copy by its key, and writes no second one.
  ##     So row whose key stands in `own` with other text is dropped, as `moveClaims` skips it.
  let held = keysHead(root, own.folderLog)
  for (path, is_new) in changes:
    if path == own or not fileExists(root / path): continue
    let
      lines = readFile(root / path).splitLines
      added = lines.filterIt((it.keysIn - held).len > 0)
      gone = added.toHashSet
      kept = lines.filterIt(it notin gone)
    if added.len == 0: continue
    let
      keys_own = (if fileExists(root / own): readFile(root / own) else: "").keysIn
      lacking = added.filterIt((it.keysIn - keys_own).len > 0)
    if lacking.len > 0: writeLines(root / own, lacking.join("\n") & "\n")
    discard fieldsGit(root, ["reset", "--quiet", "--", path])
    if is_new and not kept.anyIt(it.startsWith(OPENING_ROW)): removeFile(root / path)
    else: writeWhole(root / path, kept.join("\n"))


proc commitClaims*(root, branch: string): bool =
  ## Commit file of claims of branch alone, by its path, where it holds rows that `HEAD` lacks.
  ##   Rows that wait in other file of its log move into it first (`gatherRows`).
  ##   It commits only where log lost none of its rows.
  ##   Result is true where commit lands, as `D1 a` of #1059 rules.
  ##   Branch outside grammar or detached checkout commits nothing, since `pathLog` gives none.
  ##     Neither does merge, cherry-pick, revert or rebase in progress: rows wait in tree.
  ##   Change staged for other path stays staged, since commit takes path alone (`--only`).
  ##   Commit hook reads message as any other, and commit stays local, so next push carries it.
  ##   Log that lost row commits nothing, since hand that removed it decides its commit.
  ##   Log waits too while last commit is `test`, so its `fix` comes right after it.
  ##   Failure of git commits nothing and raises nothing, so log that cannot commit refuses no turn.
  ##     Error goes to stderr, and log that hook staged is unstaged again, so index stays.
  let relative = branch.pathLog
  if relative.len == 0 or pathsLog(root, relative.folderLog).len == 0: return false
  var is_added = false  # Hook staged log itself, so refused commit unstages it again.
  try:
    let changes = changesLog(root, relative.folderLog)
    if changes.len == 0 or root.isOperationGit: return false
    # Commit right after `test` waits, since its `fix` must follow it (CONTRIBUTOR.md, Tests
    #     are paramount).
    #   First stop after fix commits rows.
    let last = fieldsGit(root, ["log", "-1", "--format=%s"]).join.strip.parseSubject
    if last.isSome and last.get.kind == "test": return false
    root.gatherRows(relative, changes)
    if not fileExists(root / relative): return false
    let
      tracked = fieldsGit(root, ["ls-tree", "-z", "--name-only", "HEAD", "--", relative]).len > 0
      before = (if tracked: fieldsGit(root, ["show", "HEAD:" & relative]).join else: "")
      rows_before = before.splitLines.filterIt(it.startsWith(OPENING_ROW)).toHashSet
      rows_now = readFile(root / relative).splitLines.filterIt(it.startsWith(OPENING_ROW))
      added = rows_now.filterIt(it notin rows_before)
    if added.len == 0 or not (rows_before <= rows_now.toHashSet): return false
    let
      (subject, body) = relative.messageClaims(added.mapIt(it.claimLine.kind).deduplicate)
      is_staged = fieldsGit(root, ["diff", "--cached", "--name-only", "-z", "--", relative]).len > 0
    discard fieldsGit(root, ["add", "--", relative])
    is_added = not is_staged
    discard fieldsGit(
      root, ["commit", "--quiet", "--only", "-m", subject, "-m", body, "--", relative]
    )
    true
  except IOError, OSError, ValueError:
    warn "Log of claims is not committed; got `" & getCurrentExceptionMsg() & "`."
    if is_added:
      try: discard fieldsGit(root, ["reset", "--quiet", "--", relative])
      except IOError: discard
    false


proc removeRows(waiting: string; rows: openArray[string]) =
  ## Remove each of rows from file `waiting`, and file itself once it holds no row.
  ##   Rest goes back whole, or file stays as it was (`writeWhole`).
  ##   Cost: row that `stop` of other session adds between read and write is lost.
  let
    gone = rows.toHashSet
    kept = readFile(waiting).splitLines.filterIt(it notin gone)
  if not kept.anyIt(it.startsWith(OPENING_ROW)):
    removeFile(waiting)
    return
  writeWhole(waiting, kept.join("\n"))


proc commitWaiting*(root, branch, waiting: string): tuple[code: int, line: string] =
  ## Move rows of branch waiting outside tree into its log (`moveClaims`), then commit that log
  ##     alone (`commitClaims`).
  ##   Rows of branch leave `waiting` once `HEAD` holds each, so removed worktree loses none.
  ##     Else code is 1, and line names each cause that holds commit back.
  ##     Rows of other project stay, and file goes once it holds none (`removeRows`).
  ##   Rows that log holds and `HEAD` lacks commit too, and line says so.
  ##   File that system refuses stays as it was, so no row is lost, and line names it (#2138).
  ##   Checkout outside grammar takes none, so its line counts rows of its project that wait.
  ##     Code is 1 only where some do (#1117).
  ##     Rows of other project refuse nothing there, since that checkout cannot move them.
  ##   Line names file that `claims` reads alone.
  ##     Stop writes with branch of root checkout, which can differ from checkout that runs
  ##         `claims`.
  var path = ""
  try: path = moveClaims(root, branch, waiting).path
  except IOError, OSError:
    return (1, "Rows of this branch, if any, wait on in `" & waiting & "`. " &
      getCurrentExceptionMsg())
  let text = (if fileExists(waiting): readFile(waiting) else: "")
  if path.len == 0:
    let
      project = branch.projectBranch
      rows = text.splitLines.countIt(it.startsWith(OPENING_ROW) and it.projectLine == project)
    if rows == 0: return (0, "No row of project `" & project & "` waits in `" & waiting & "`.")
    return (1, $rows & " row(s) of project `" & project & "` wait in `" & waiting & "`; run " &
      "`nim r koch claims` on work branch of that project to move them; got `" & branch & "`.")

  # Commit log, then free `waiting` of rows of branch only where `HEAD` holds each.
  let
    is_committed = commitClaims(root, branch)
    taken = text.rowsTaken(branch)
    line_none = "No row of this branch waits in `" & waiting & "`"
  if taken.len == 0:
    if not is_committed: return (0, line_none & ".")
    return (0, line_none & "; rows of `" & path & "` that `HEAD` lacked are committed.")
  var pending = taken.len  # Rows `HEAD` lacks; each where git fails.
  try: pending = (taken.join("\n").keysIn - keysHead(root, path.folderLog)).len
  except IOError: discard
  if pending > 0:
    return (1, $pending & " row(s) moved to `" & path & "` wait for its commit; run `nim r " &
      "koch claims` again once none holds: merge in progress, `test` as last commit, row lost " &
      "from log, or error of git or of disk.")
  try: waiting.removeRows(taken)
  except IOError, OSError:
    return (1, $taken.len & " row(s) stand in `" & path & "` at `HEAD`, and wait on too; run " &
      "`nim r koch claims` again to free them. " & getCurrentExceptionMsg())
  (0, $taken.len & " row(s) that waited in `" & waiting & "` stand in `" & path & "` at `HEAD`.")


func checkWaiting*(text, waiting, branch: string): seq[Finding] =
  ## Report push of work branch while rows of its project wait in text of file `waiting`.
  ##   So next push carries them, as Architect asked on #1491.
  ##   Branch that takes no row of text (`projectsTaken`) waits for nothing.
  let rows = text.rowsTaken(branch).len
  if rows == 0: return
  result.add finding(
    "",
    0,
    Check.ClaimsWaiting,
    $rows & " row(s) of log of claims wait in `" & waiting & "`; run `nim r koch claims` on " &
      "this branch, which moves and commits them, then push; got `" & branch & "`.",
  )


func checkWaitingPush*(text, waiting, input: string): seq[Finding] =
  ## Report each branch that input of pre-push hook names, while its rows wait in text of
  ##     `waiting`.
  ##   Line of input is local ref, its object, remote ref and its object, as git gives it.
  ##     So branch is one that git pushes, whatever checkout pushes it.
  ##   Delete, whose object is zeros, and ref outside `refs/heads/` push no branch.
  const prefix_heads = "refs/heads/"  ## Spell prefix git writes before name of branch.
  for line in input.splitLines:
    let fields = line.splitWhitespace
    if fields.len < 2 or fields[1].allCharsInSet({'0'}) or not fields[0].startsWith(prefix_heads):
      continue
    result.add checkWaiting(text, waiting, fields[0][prefix_heads.len .. ^1])
