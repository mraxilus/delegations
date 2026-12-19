## Read blocks of subagents and each claim they hold, and report what `stop` holds of them.
##   `hooks.nim` of audit calls `checkBlocks` at each stop, and `checkPredictions` before each call.
##   Log of claims reads claims here too (`claims_log.nim`), so hook and log read each claim alike.
##   Calls, blocks and reports come by model turn from `transcripts.nim` of audit.
##     So this module imports that one in place of `hooks.nim`, and parse keeps one direction
##         (#1522).
##   Blocks of subagents hold at end of each model turn, as Architect ruled on #962 and #969
##       (`checkBlocks`):
##     Call of subagent of kind takes `## Prediction` block that names its kind.
##       Block comes from model turn before its own and after each earlier turn that starts
##           subagent.
##       Nearest turn comes first.
##     Each report of kind of `KINDS_REFLECTED` takes `## Reflection` block after it.
##       Builder, investigator and measurer reflect after their critic.
##     Each cell under `Predicted` of reflection is one whole claim of block call took, or
##         `No prediction`.
##       Claim may stand with or without its label.
##   Block of tables gives each claim number, text, confidence or rising percentiles, and criterion.
##     `D1 a` of #1028 rules so (comment 7218520265).
##     Block holds so at stop of its own turn.
##     Each table of claims holds its form whole.
##     Each claim holds its criterion in its own row, as #1466 rules.
##     No bullet stands beside tables.
##   Each row of reflection names claim by number and quotes it whole.
##     Row stands in table that holds its form whole.
##     Result of number opens with value in its unit.
##   Line `**Subagent:**` gives tokens and cost, each as cell reads value (`figuresLine`).
##   Kinds are read from templates at each stop (`readKinds`).
##   Sign-off of `hooks.nim` reads cells, values and bounds here too, as `cellsRow` and `BOLD`.
##     Hook imports this module, so each stands once.
##
##   Cost: hook never reads these, so reading holds them:
##     Figures of line `**Critic:**`.
##     Presence of line `**Subagent:**`.
##     Run of resolver.
##     Rules of forecasting but rise of percentiles of estimate and side of judgement.
##   Cost: block in turn after call it names still serves later call of its own kind.
##     Block in turn of that call serves none.
##     Block of later turn replaces block of its kind of earlier turn.
##     Yet inside one turn, call takes earliest (7027197745).
##     So of blocks for two subagents of one kind, first call takes block of nearer turn.

{.experimental: "strictFuncs".}

import std/[algorithm, math, options, os, sequtils, strutils, tables]
from std/unicode import `==`, isWhiteSpace, lastRune, Rune, runeAt, runeLenAt
import ../../../audit/src/[checks, findings, transcripts]
from ../../../audit/src/markdown import isRowSeparator


type  #  Define claim as block and reflection write it: its form, unit, value, estimate and row.
  FormClaim* {.pure.} = enum
    ## Define form of judgement, in order of enum `Form` of `claims.proto` (#1515).
    ##   Forms err apart, so each takes map of its own (`claims_map.nim`).
    Unspecified  ## Mark estimate, and judgement written before column of form.
    Some  ## Mark existential claim: at least one X, as "report finds fault".
    None  ## Mark universal claim: no X, or each X holds, as "report finds no fault".
    Other  ## Mark claim of neither form.

  UnitNumber* {.pure.} = enum
    ## Define unit of number, in order of enum `Unit` of `claims.proto`.
    ##   Unit is what its cells mark, or what text of bullet names (7194411522).
    Unspecified  ## Mark that no cell or text names unit.
    Tokens  ## Mark tokens of subagent: bare cells of estimate whose text holds word `tokens`.
    Cost  ## Mark dollars at list price: `$` before each cell.
    Time  ## Mark minutes: `s`, `min` or `h` after one space in each cell, read as minutes.
    Count  ## Mark count of things: bare cells of estimate whose text holds no word `tokens`.

  Value* = object  ## Define value that opens text of cell: amount, and unit its marks give.
    amount*: float  ## Hold dollars, minutes or count, after scale of `k` or `M`.
    unit*: UnitNumber
      ## Name unit: `Cost` after `$`, `Time` before `s`, `min` or `h`; `Unspecified` for bare.
    stop*: int  ## Bound value by index after it in its text.
    is_scaled*: bool  ## Tell whether scale moves point of value, as `k`, `M` or `million` does.
    has_point*: bool
      ## Tell whether digits of value hold decimal point, as `170.000` or `39.1M` do.

  FiguresLine* = object  ## Define figures of line of reflection for one call, as line gives them.
    line*: string
      ## Hold first line that opens with label, and each line that continues it.
      ##   Each is stripped and joined by one space.
      ##   Empty where text holds none.
    tokens*: Option[int]  ## Hold value right before ` tokens`; none where no value or two read.
    cost*: Option[float]  ## Hold dollars at `$` after space; none where no value or two read.

  Estimate* = object  ## Define percentiles of estimate, in base unit its cells give.
    low*: float  ## Hold 5th percentile.
    median*: float  ## Hold 50th percentile.
    high*: float  ## Hold 95th percentile.
    unit*: UnitNumber  ## Name unit of its cells, never `Unspecified`.

  Forecast* = object  ## Define one claim of `## Prediction` block, as row of reflection quotes it.
    position*: int
      ## Locate claim by number under `#` of its row, else by position from 1 of its bullet.
    forms*: seq[string]  ## List text cell may quote: claim whole, and without label of its bullet.
    form*: FormClaim  ## Name form its cell under `Form` gives; unspecified for estimate or bullet.
    is_row*: bool
      ## Tell whether claim is row of table, so row of table with `#` names it by number too.
    is_number*: bool  ## Tell whether claim is estimate, or bullet that percentiles end.
    confidence*: Option[float]  ## Hold confidence row states: `%` of judgement, 90% of estimate.
    estimate*: Option[Estimate]  ## Hold percentiles of estimate whose cells rise in one unit.

  TableMarkdown = object  ## Define one pipe table of text: run of lines opening with `|`.
    line: string  ## Hold header row, stripped, as finding names it.
    header: seq[string]  ## List cells of header row.
    rows: seq[seq[string]]  ## List cells of each row under header, rule under it dropped.

  RowClaim = object  ## Define row of table of judgements or estimates of block, as cells give it.
    cell_number: string  ## Hold cell under `#`.
    text: string  ## Hold cell under `Judgement` or `Estimate @ 90%`, collapsed.
    confidence: string  ## Hold cell under `%`; empty for estimate.
    form: string  ## Hold cell under `Form`; empty for estimate.
    percentiles: array[3, string]
      ## Hold cells under `5th`, `50th` and `95th`; empty for judgement.
    criterion: string  ## Hold cell under `Resolution criterion`.
    is_estimate: bool  ## Tell whether row stands in table of estimates.

  RowReflection* = object  ## Define row of table of claims of reflection, as check and log read it.
    number*: Option[int]  ## Hold number under `#`; none where table or cell holds none.
    is_numbered*: bool
      ## Tell whether row stands in table with column `#`, so it names claim by number.
    cell_number*: string  ## Hold cell under `#`; empty in table with column `Predicted`.
    quoted*: string  ## Hold cell under `Predicted`, `Judgement` or `Estimate @ 90%`, collapsed.
    state*: string  ## Hold cell under `State`, collapsed.
    confidence*: string  ## Hold cell under `Confidence` or `%`, collapsed; empty for estimate.
    result*: string  ## Hold cell under `Result`, collapsed.
    cause*: string  ## Hold cell under `Cause`, collapsed; empty where table has no such column.

const  #  Spell columns, marks, rules and bounds of blocks, as GUIDE.md and record give them.
  BOLD* = "**"  ## Open and close bold text; `hooks.nim` reads it too.
  DIGITS_NUMBER* = 9
    ## Bound digits number of claim, row or pull request holds, so it parses.
    ##   Sign-off of `hooks.nim` reads it too, for row and pull request.
  DIRECTORY_AGENTS* = ".claude/agents"
    ## Name folder whose `*.md` templates name each kind of subagent by `name:` of front matter.
  KINDS_EXEMPT* = ["critic", "resolver"]
    ## List kinds whose call passes with no block.
    ##   Prediction of critic is optional (6975216328).
    ##   Resolver marks prediction, so it takes none.
  LABEL_SUBAGENT = "**Subagent:**"
    ## Open line of block whose first word after it names kind of call that block serves
    ##   (7017187857).
  LABELS_SUBAGENT* = ["**subagent:**", "**subagent**:"]
    ## List forms of `LABEL_SUBAGENT` that line opens with, in lower case.
    ##   Match reads it in any case, with colon inside or outside bold (7027197745).
  LABELS_CRITIC* = ["**critic:**", "**critic**:"]
    ## List forms of label of line of reflection for critic, in lower case, as `LABELS_SUBAGENT`.
  MARKS_KIND = {'`', '*', '_'}
    ## List marks of code, bold and italic that word of kind may stand inside.
    ##   Match drops them, with case and final mark of `MARKS_END_KIND` (7022770415).
  MARKS_END_KIND = {',', '.', ':'}
    ## List marks after word of kind that match drops, once.
    ##   E.g. `builder,` (7022770415), and `builder.` or `builder:` (7027197745).
  COLUMN_PREDICTED* = "Predicted"  ## Name column of table of reflection whose cells quote claims.
  NO_PREDICTION* = "No prediction"
    ## Spell cell under `Predicted` of row that counts missing prediction as miss (7015791554).
  MARKERS_BULLET = {'-', '*', '+'}  ## List characters that open bullet, before space.
  LEVELS_HEADING = 6
    ## Count levels of heading of Markdown, so `#` to `######` then space open one.
  MARKS_ITEM = {'.', ')'}  ## List marks after number of item of numbered list, as `1.` or `1)`.
  DIGITS_ITEM = 9  ## Bound digits that number of item holds, as CommonMark reads it.
  SPACES_INDENT = {' ', '\t'}  ## List characters of indent, and of gap after marker of item.
  COLUMNS_TAB = 4  ## Count columns between stops of tab, as CommonMark reads indent.
  INDENT_INSIDE = 2
    ## Count columns of indent from which line stands inside bullet of claim, as `- ` opens it.
  NUMBER_INSIDE = 1
    ## Hold number of item that breaks paragraph of claim from inside its bullet.
    ##   Markdown lets list that opens at 1 alone break paragraph (CommonMark, List items).
    ##   `01.` and `001)` open at 1 too, as pandoc 3.1.3 of GFM reads them.
  MARKS_PERCENTILES = [", as the 5th", ", as the 10th"]
    ## List words opening percentiles of claim.
    ##   Samples of GUIDE.md write them at 90% coverage (7191274618).
    ##   Block written at 80% before writes them too.
    ##   Where first of them is first mark, claim ends there and no percentage ends it.
    ##     They state its confidence (7023048202).
  OPENING_CRITERION = ". "  ## Open resolution criterion of claim, as full stop and space.
  WORDS_CRITERION = "resolution criterion"
    ## Spell words opening resolution criterion of claim, as samples of GUIDE.md write them.
    ##   Words stand in lower case, and claim reads them in any case of letters (choice).
    ##   Claim reads them after `OPENING_CRITERION` and marks of emphasis.
    ##     So criterion in such form makes no later percentage confidence.
    ##   Where they are first mark, claim ends at them (7016134603).
    ##     Or it ends at confidence before them (7018501890).
  MARKS_EMPHASIS = {'*', '_'}  ## List marks of italics and bold, as Markdown writes them.
  EMPHASIS_CRITERION = 3
    ## Bound marks of emphasis that may stand between full stop and words of criterion.
    ##   They are none, italics, bold, or both, as `. ***Resolution criterion:***` (7027197745).
    ##   Four or more stay text.
  POINT_DECIMAL = '.'  ## Separate digits from decimal part of percentage, as in `(62.5%)`.
  PIPE = '|'  ## Separate cells of row of table.
  PIPE_ESCAPED = "\\" & PIPE
    ## Spell pipe as cell of table must write it; cell and claim each read it as `PIPE`
    ##   (7022872980).
  SEPARATOR_LABEL = ": "  ## Separate label of claim from its text, as in `Judgement: `.
  FORMS_LABEL = [("***", ":*** "), (BOLD, ":" & BOLD & " "), (BOLD, BOLD & ": "),
    ("__", ":__ "), ("", SEPARATOR_LABEL)]
    ## List opening and closing of label of claim, longest opening first.
    ##   Label may be bold with colon inside, as in `**Judgement:** ` (7022872980).
    ##   It may be bold with colon outside, bold of underscores, or bold and italic (7027197745).
    ##   It may be plain, as in `Judgement: `.
  FULL_STOP = '.'
    ## End sentence; claim with no mark ends before one final one of its bullet
    ##   (7017902016).
  CITATION_BULLETS = "(curator/knower/PROVENANCE.md, Quotes of claims)"
    ## Cite text that states rules of block of bullets and of table with column `Predicted`.
    ##   Hook still reads them (choice), since GUIDE.md states tables alone (#1028).
  RULE_CELL = "Cell under `" & COLUMN_PREDICTED & "` is one whole claim of `" &
    HEADING_PREDICTION & "` block that call took, up to its confidence, percentiles or " &
    "resolution criterion, or before final full stop of bullet with none, with or without its " &
    "label of one word that opens with capital, or `" & NO_PREDICTION & "` " & CITATION_BULLETS
    ## State rule of finding of each cell under `Predicted`, empty or quoting no claim.
    ##   So each names `No prediction` as form of miss (7015791554).
  COLUMN_NUMBER* = "#"  ## Name column of table of claims that numbers each claim (7200557915).
  COLUMN_CONFIDENCE* = "%"  ## Name column of confidence of judgement (7196051993).
  COLUMN_JUDGEMENT* = "Judgement"  ## Name column of text of judgement, in block and reflection.
  COLUMN_ESTIMATE* = "Estimate @ 90%"
    ## Name column of text of estimate, in block and reflection.
    ##   It names confidence of each estimate (7194411522).
  COLUMNS_PERCENTILE* = ["5th", "50th", "95th"]
    ## Name columns of percentiles of estimate, in order.
  COLUMN_CRITERION* = "Resolution criterion"  ## Name column of criterion of each claim (#1466).
  COLUMN_FORM* = "Form"  ## Name column of form of each judgement of block (`D2 a` of #1515).
  CELLS_FORM*: array[FormClaim, string] = ["", "some", "none", "other"]
    ## Name cell under `Form` of each form; unspecified takes none, so no cell gives it.
  COLUMN_STATE* = "State"  ## Name column of reflection whose marker gives state of claim.
  COLUMN_CONFIDENCE_PREDICTED* = "Confidence"
    ## Name column of confidence of table with column `Predicted`, as block of bullets takes it.
  COLUMN_RESULT* = "Result"  ## Name column of reflection that gives result of claim.
  COLUMN_CAUSE* = "Cause"
    ## Name column of reflection that says why claim missed, or why delegate doubted hit at 60% or
    ##     less.
    ##   Table takes it where row needs it, so it stays out of each form (choice).
  COLUMNS_JUDGEMENTS = [COLUMN_NUMBER, COLUMN_CONFIDENCE, COLUMN_FORM, COLUMN_JUDGEMENT,
    COLUMN_CRITERION]
    ## List columns of table of judgements of block, in any order (7196051993).
    ##   Criterion stands in row of its claim, so reader sees which goes with which (#1466).
    ##   Form stands there too, so delegate names it as it states figure (`D2 a` of #1515).
  COLUMNS_ESTIMATES = [COLUMN_NUMBER, COLUMN_ESTIMATE, COLUMNS_PERCENTILE[0],
    COLUMNS_PERCENTILE[1], COLUMNS_PERCENTILE[2], COLUMN_CRITERION]
    ## List columns of table of estimates of block, in any order (7194411522, #1466).
  COLUMNS_REFLECTION_JUDGEMENTS = [COLUMN_NUMBER, COLUMN_STATE, COLUMN_CONFIDENCE,
    COLUMN_JUDGEMENT, COLUMN_RESULT]
    ## List columns of table of judgements of reflection, in any order (7200557915).
  COLUMNS_REFLECTION_ESTIMATES = [COLUMN_NUMBER, COLUMN_STATE, COLUMN_ESTIMATE, COLUMN_RESULT]
    ## List columns of table of estimates of reflection, in any order (7200557915).
  COLUMNS_NAMING_BLOCK = [COLUMN_NUMBER, COLUMN_JUDGEMENT, COLUMN_ESTIMATE, COLUMN_CRITERION]
    ## List columns that make table of block table of claims.
    ##   Header of such table then holds each column of one form, as GUIDE.md states (choice).
    ##   `%` and percentiles stay out, as table of other figures may hold them.
    ##   `#` stays in, so header one character off is refused.
  COLUMNS_NAMING_REFLECTION = [COLUMN_NUMBER, COLUMN_JUDGEMENT, COLUMN_ESTIMATE]
    ## List columns that make table of reflection table of claims, as GUIDE.md states (choice):
    ##   Column that names claim of form of reflection, and `#`.
    ##   `Resolution criterion` names none there.
    ##   `State`, `%` and `Result` stay out, as table of other figures may hold them.
  CONFIDENCE_ESTIMATE* = 0.9
    ## Hold confidence of estimate: mass between its 5th and 95th percentiles.
  MARKER_HIT* = "✅"  ## Mark state of claim that held; `claims_log.nim` reaches it.
  MARKER_MISS* = "🚫"  ## Mark state of claim that missed; `claims_log.nim` reaches it.
  MARKER_WAITING* = "⬜"
    ## Mark state of claim not yet resolved, which waits on later event.
    ##   `claims_log.nim` reaches it, and `⬜️` opens with it.
    ##   Row marked so holds no cause and no arrow (`RULE_OPEN`).
  MARKER_ANNULLED* = "➖"
    ## Mark state of claim that is ambiguous or annulled; `claims_log.nim` reaches it.
  MARKERS_CLAIM* = [MARKER_HIT, MARKER_MISS, MARKER_WAITING, MARKER_ANNULLED]
    ## List marker of each state of claim, in order GUIDE.md gives them.
    ##   `claims_log.nim` reaches it, so its map of states holds these markers and no other.
  MARKERS_SCORED = [MARKER_HIT, MARKER_MISS]
    ## List markers under `State` of claim that takes score, hit and miss, so estimate takes
    ##   outcome.
  PERCENT_CAUSE = 60
    ## Bound percent of hit whose row gives its cause, bound included.
    ##   GUIDE.md asks so of hit at 60% or less.
  CONFIDENCE_CAUSE = PERCENT_CAUSE / 100
    ## Bound confidence of hit whose row gives its cause, from `PERCENT_CAUSE`.
    ##   So rule that finding states and bound that hook holds take one figure.
  PLACEHOLDERS_CAUSE = ["", "-", "–", "—", "n/a", "none"]
    ## List cells under `Cause` that give no cause.
    ##   Each is read in lower case and with no full stop at either end.
    ##   Each is sentinel of absence (IV.4), so hook refuses it and log keeps none.
  MARK_COST = '$'  ## Mark value of cost, before it, as `$2.50`.
  WORD_RANGE* = " to "
    ## Spell word between 5th and 95th percentiles that text of estimate names (`D1 a` of #1175).
    ##   `hooks.nim` of audit reads it, for range of estimate of working line.
  ARROW_ABOVE = "↑"  ## Mark result of estimate above its 95th percentile, right after it (#1175).
  ARROW_BELOW = "↓"  ## Mark result of estimate below its 5th percentile, right after it (#1175).
  TOLERANCE_AMOUNT = 1e-9
    ## Bound part of amount within which two amounts are one, as point of each moves before parse.
  MARK_COMMA = ','
    ## Separate groups of digits, as one mark of `MARKS_GROUP` that line of reflection reads alone.
  MARKS_GROUP = {MARK_COMMA, ' '}
    ## List marks before each group of three digits of value, one to value, as `170,000` or
    ##   `170 000`.
  LENGTH_GROUP = 3  ## Count digits of group after mark of `MARKS_GROUP`.
  SCALES_VALUE = [('k', 3), ('M', 6)]
    ## Scale value by mark after its digits, with places mark moves point.
    ##   Marks are thousand and million (7194411522).
    ##   Case tells `M` of million from `m`, metre of SI, which value refuses.
  WORDS_SCALE = [("k", 3), ("M", 6), ("thousand", 3), ("million", 6), ("billion", 9)]
    ## Scale value by word after it and one space, with places word moves point.
    ##   Word is mark in its case, or name in any case (choice).
  UNITS_TIME = [("s", 1.0 / 60), ("min", 1.0), ("h", 60.0)]
    ## List symbol of time after value and one space, as SI writes it (SI Brochure, 5.4.3; D2 b
    ##     on #1090).
    ##   Each holds minutes in one of it, as range of time is in minutes.
  SYMBOL_METRE = "m"
    ## Spell symbol SI gives metre, which value refuses after space, so `12 m` gives no minutes.
  WORD_TOKENS = "tokens"
    ## Spell word of estimate whose cells are bare that marks tokens; other bare cells mark count.
  WORDS_TIME = ["sec", "secs", "second", "seconds", "mins", "minute", "minutes", "hr", "hrs",
    "hour", "hours"]
    ## List words of time, in lower case, that result refuses after value and space.
    ##   Value takes symbol of `UNITS_TIME` alone there.
  RUNES_WIDTH_ZERO = [Rune(0x00AD), Rune(0x200B), Rune(0x200C), Rune(0x200D), Rune(0x2060),
    Rune(0xFEFF)]
    ## List runes of no width, which Unicode counts as no space.
    ##   They are:
    ##     Soft hyphen and zero-width space.
    ##     Non-joiner and joiner, and word joiner.
    ##     Zero-width no-break space.
    ##   Result reads each as space after value.
    ##     So `39.1` and zero-width space before `M` give none (choice).
  WORDS_UNIT = [(UnitNumber.Tokens, "tokens "), (UnitNumber.Cost, "cost "),
    (UnitNumber.Time, "time ")]
    ## List word that opens text of number of bullet in each unit, past its label, in lower case.
  LABEL_COUNT = "count: "
    ## Name label that opens text of number of bullet that is count, lowercase.
  RULE_ROW = "Row of table of judgements or estimates of reflection names claim of `" &
    HEADING_PREDICTION & "` block that call took by its number under `#`, and quotes that " &
    "claim whole, or holds `" & NO_PREDICTION & "` (GUIDE.md, Prediction, critic and reflection)"
    ## State rule of finding of row of table with column `#`, empty or quoting no claim.
  RULE_OUTCOME = "Cell under `Result` of estimate marked " & MARKER_HIT & " or " & MARKER_MISS &
    " opens with its value in unit of its cells: `$` for cost, `s`, `min` or `h` after space for " &
    "time, bare number for tokens or count (GUIDE.md, Prediction, critic and reflection)"
    ## State rule of finding of result of estimate, since log reads its outcome there.
  RULE_CAUSE = "Row of reflection marked " & MARKER_MISS & ", or marked " & MARKER_HIT & " at " &
    $PERCENT_CAUSE & "% or less, says under `" & COLUMN_CAUSE & "` why claim missed, or why " &
    "delegate doubted it, so log keeps cause (GUIDE.md, Prediction, critic and reflection)"
    ## State rule of finding of row that needs cause, whose cell gives none (`isPlaceholderCause`).
  RULE_STATE = "Cell under `" & COLUMN_STATE & "` of each row of reflection opens with state of " &
    "claim: " & MARKERS_CLAIM[0 .. ^2].join(", ") & " or " & MARKERS_CLAIM[^1] & " (GUIDE.md, " &
    "Prediction, critic and reflection)"
    ## State rule of finding of row whose state opens with no marker of `MARKERS_CLAIM`.
    ##   Log keeps no row of claim of other state, so claim would leave figures in silence (#1420).
    ##   Row of `No prediction` takes it too, as GUIDE.md gives its states to each row.
  RULE_OPEN = "Row of reflection marked " & MARKER_WAITING & " holds no cause under `" &
    COLUMN_CAUSE & "` and no arrow under `Result`, as its claim waits on later event, and miss " &
    "takes " & MARKER_MISS & " (GUIDE.md, Prediction, critic and reflection)"
    ## State rule of finding of row marked `MARKER_WAITING` that holds cause or arrow of miss.
    ##   Claim that waits has no result yet, so cause or arrow marks miss under wrong state.
    ##     Log would keep that miss as claim that waits, outside each score (#1425).
  RULE_ARROW = "Result of estimate marked " & MARKER_HIT & " lies from its 5th to its 95th " &
    "percentile and takes no arrow, and one marked " & MARKER_MISS & " takes `↑` right after " &
    "its value above its 95th, or `↓` below its 5th, and no other arrow (GUIDE.md, Prediction, " &
    "critic and reflection)"
    ## State rule of finding of result of estimate that disagrees with side of its value.
    ##   Its state or its arrow differs from that side (`D2 b` of #1175).
  RULE_OUTCOME_BULLETS = "Cell under `Result` of number of bullets marked " & MARKER_HIT & " or " &
    MARKER_MISS & " opens with its value, bare in unit its text names, with no scale for cost or " &
    "time, or with mark of that unit: `$` for cost, `s`, `min` or `h` after space for time " &
    CITATION_BULLETS
    ## State rule of finding of result of number of bullets.
    ##   Its percentiles stand bare in its text.
    ##     So bare value reads in unit text names (`outcomeBullets`).
    ##   Cell that opens with label, marker or word, or with no value, takes it too.
    ##     Log reads no outcome there.
    ##   Bare value with scale reads as cost or time in no case (choice).
    ##     `15 M` of time is 15 minutes or 15,000,000.
  RULE_LINE = "Line `**Subagent:**` of reflection gives tokens right before ` tokens` and cost " &
    "at `$`, each one plain value after space, as cell holds it, and value of tokens holds no " &
    "group after space (GUIDE.md, Prediction, critic and reflection)"
    ## State rule of finding of line `**Subagent:**` that gives no tokens or no cost.
    ##   Log writes field of neither then, and rows of call lose both.
  RULE_NUMBER = "Row of table of judgements or estimates of block opens with number of its own " &
    "under `#`, as digits alone, from 1 (GUIDE.md, Prediction, critic and reflection)"
    ## State rule of finding of row of block with no number, or number of other row.
  RULE_TEXT = "Claim of table states its text under `Judgement` or `Estimate @ 90%` (GUIDE.md, " &
    "Prediction, critic and reflection)"
    ## State rule of finding of row of block with empty text.
  RULE_CONFIDENCE = "Judgement states its confidence alone under `%`, as `70%` or `62.5%` " &
    "(GUIDE.md, Prediction, critic and reflection)"
    ## State rule of finding of judgement with no percentage.
  RULE_SIDE = "Judgement stands on side that its delegate believes, from 51% to 98% " &
    "(GUIDE.md, Prediction, critic and reflection)"
    ## State rule of finding of judgement whose confidence stands outside `CONFIDENCE_SIDE`.
  CONFIDENCE_SIDE = 0.51 .. 0.98
    ## Bound confidences of judgement that rules of forecasting allow, bounds included (#1117).
  JUDGEMENTS_MAX = 5  ## Count most judgements of block (`D1 b` of #1413).
  ESTIMATES_MAX = 5  ## Count most estimates of block, three numbers of subagent among them.
  CLAIMS_BESIDE_MIN = 2
    ## Count fewest claims of block beside three numbers of subagent, each judgement or estimate.
    ##   `D2 c` of #1413 rules it, so block holds 5 claims at least and 10 at most.
  UNITS_SUBAGENT = [UnitNumber.Tokens, UnitNumber.Cost, UnitNumber.Time]
    ## Name unit of each of three numbers of subagent, in order that closes estimates (`D6 a`).
  UNITS_SOLE = {UnitNumber.Tokens, UnitNumber.Cost}
    ## Name unit that one estimate of block alone takes, number of subagent (`D4 a` of #1413).
    ##   Time stays out, as claim about performance may take it too.
  RULE_ESTIMATE = "Estimate states its 5th, 50th and 95th percentiles under their columns, each " &
    "cell one value, of one unit, each above one before: `$` for cost, `s`, `min` or `h` after " &
    "space for time, bare number for tokens or count, each scaled by `k` or `M` where it needs " &
    "(GUIDE.md, Prediction, critic and reflection)"
    ## State rule of finding of estimate whose cells are no rising values of one unit.
  RULE_RANGE = "Estimate names its 5th and 95th percentiles in its text as range, as " &
    "`100k to 300k` or `5 to 30 min`, each equal to its cell, in place of its 50th (GUIDE.md, " &
    "Prediction, critic and reflection)"
    ## State rule of finding of estimate whose text names no range of its cells (`D1 a` of
    ##   #1175).
  RULE_CRITERION = "Claim takes its resolution criterion under `" & COLUMN_CRITERION &
    "` in its own row (GUIDE.md, Prediction, critic and reflection)"
    ## State rule of finding of claim with no criterion.
  RULE_FORM_CLAIM = "Judgement states its form alone under `" & COLUMN_FORM & "`: `some` for at " &
    "least one X, `none` for no X or each X, `other` for neither (GUIDE.md, Prediction, critic " &
    "and reflection)"
    ## State rule of finding of judgement whose cell under `Form` names no form (`D2 a` of #1515).
  RULE_FORM = "Table of block whose header holds `#`, `Judgement`, `Estimate @ 90%` or " &
    "`Resolution criterion` holds each column of one form: `#`, `%`, `Form`, `Judgement` and " &
    "`Resolution criterion`, or `#`, `Estimate @ 90%`, `5th`, `50th`, `95th` and " &
    "`Resolution criterion` (GUIDE.md, Prediction, critic and reflection)"
    ## State rule of finding of table of claims of block whose header holds no form whole.
    ##   Table of `#` and `Resolution criterion` alone, form that #1466 replaced, takes it.
  RULE_BULLET = "Block that holds table whose header holds `#`, `Judgement`, `Estimate @ 90%` or " &
    "`Resolution criterion` holds no bullet beside it (GUIDE.md, Prediction, critic and " &
    "reflection)"
    ## State rule of finding of bullet of block that holds table of claims.
  RULE_CAP = "Block holds at most " & $JUDGEMENTS_MAX & " judgements and " & $ESTIMATES_MAX &
    " estimates, with tokens, cost and time of its subagent among estimates (GUIDE.md, " &
    "Prediction, critic and reflection)"
    ## State rule of finding of block over its cap of claims (`D1 b` of #1413).
  RULE_FLOOR = "Block closes its estimates by number with tokens, cost and time of its subagent, " &
    "in that order, and holds at least " & $CLAIMS_BESIDE_MIN & " claims beside them, each " &
    "judgement or estimate (GUIDE.md, Prediction, critic and reflection)"
    ## State rule of finding of block under its floor of claims (`D2 c`, `D6 a` of #1413).
  RULE_SOLE = "Block gives tokens and cost in one estimate each, those of its subagent, and each " &
    "other quantity as count, or as time where it is claim about performance (GUIDE.md, " &
    "Prediction, critic and reflection)"
    ## State rule of finding of block with second estimate of tokens or of cost (`D4 a` of #1413).
  RULE_FORM_REFLECTION = "Table of reflection whose header holds `#`, `Judgement` or " &
    "`Estimate @ 90%` holds each column of one form: `#`, `State`, `%`, `Judgement` and " &
    "`Result`, or `#`, `State`, `Estimate @ 90%` and `Result` (GUIDE.md, Prediction, critic and " &
    "reflection)"
    ## State rule of finding of table of claims of reflection whose header holds no form whole.


func kindNamed*(text: string, kinds: openArray[string]): string =
  ## Read kind block text names: first word after `**Subagent:**` (7017187857).
  ##   Word stands on first line of block that opens with it, after any indent.
  ##   Empty where no line opens so, or that word is no kind.
  ##   Label reads in any case, with colon inside or outside bold (7027197745).
  ##     So `**subagent**:` opens such line.
  ##     Each other form, as `__Subagent:__`, opens none.
  ##   Word runs to next whitespace.
  ##   Match drops its case, and each mark of `MARKS_KIND` around it.
  ##   It drops one final mark of `MARKS_END_KIND` too (7022770415, 7027197745).
  ##     So `**Builder**,` and `builder.` name `builder`.
  ##     Kind read is name its template gives.
  ##   Each other mark stays, so `builder;` and `builder..` name none.
  for line in text.splitLines:
    let
      s = line.strip(trailing = false)
      lower = s.toLowerAscii
    var at = -1  # End of label that line opens with; -1 where it opens with none.
    for label in LABELS_SUBAGENT:
      if lower.startsWith(label): at = label.len
    if at < 0: continue
    let words = s[at .. ^1].splitWhitespace
    if words.len == 0: return ""
    var word = words[0].strip(chars = MARKS_KIND)
    if word.len > 0 and word[^1] in MARKS_END_KIND:
      word = word[0 ..< word.high].strip(leading = false, chars = MARKS_KIND)
    for kind in kinds:
      if cmpIgnoreCase(kind, word) == 0: return kind
    return ""
  ""


func turnsBack(subagents: Subagents, turn: int): Slice[int] =
  ## Read turns that call of turn looks back over.
  ##   They are each turn after latest earlier turn holding `Agent` call of any type.
  ##   They run up to turn before its own (7014974932).
  var before = -1  # Latest turn before `turn` that starts subagent; -1 where none.
  for call in subagents.calls:
    if call.place.turn < turn: before = call.place.turn
  before + 1 ..< turn


func nearestFirst(subagents: Subagents, blocks: seq[int]): seq[int] =
  ## Sort indices in `predictions`: block of nearest turn first.
  ##   Earliest block comes first inside one turn (7017187857).
  blocks.sortedByIt((-subagents.predictions[it].place.turn, it))


func blocksTaken*(subagents: Subagents, kinds: openArray[string]): seq[int] =
  ## Read index in `predictions` of block each call took, by index of call; -1 where none.
  ##   Block serves later call where no subagent starts between them.
  ##     It does so whatever count of turns stands between (7014974932).
  ##     So call looks back over turns `turnsBack` gives.
  ##   So block of turn that starts subagent is no evidence (`D2 a` of 6982373798).
  ##   Nor is block of turn of call, since prediction is last message of turn of its own
  ##       (6980006567).
  ##   Block serves only call of kind it names (`kindNamed`), exempt kind too.
  ##   Call takes free one of nearest of those turns, earliest in that turn (`nearestFirst`,
  ##       7017187857).
  ##     Calls of one turn take in their order.
  ##   Call of type no template names is tool use, and takes none.
  result = newSeqWith(subagents.calls.len, -1)
  let named = subagents.predictions.mapIt(it.text.kindNamed(kinds))
  for k, call in subagents.calls:
    if call.kind notin kinds: continue
    let
      back = subagents.turnsBack(call.place.turn)
      free = toSeq(0 ..< subagents.predictions.len)
        .filterIt(subagents.predictions[it].place.turn in back and named[it] == call.kind)
        .filterIt(it notin result)
    if free.len > 0: result[k] = subagents.nearestFirst(free)[0]


func checkPredictions*(subagents: Subagents, kinds: openArray[string], id = ""): seq[Finding] =
  ## Report each call of current model turn, of kind that is not exempt, that took no block.
  ##   `hooks.nim` of audit calls it, at hook `agent` before call runs.
  ##   Missing prediction asks for no block, since block after call is no evidence.
  ##     Reply names it, and reflection counts it as miss, with its cause (6979936148).
  ##   Block no call took, of turns call looks back over, adds what nearest one names.
  ##     It names other kind, or none, since block serves only call of kind it names (7017187857).
  ##   Block in turn of call adds that block stands in earlier turn (`D3 a` of 6982373798).
  ##   Thinking with no text before call adds that block in thinking reaches neither chat nor hook.
  ##     `D3 a` of 6982373798 rules so.
  ##   Call of earlier turn was held at its own stop.
  ##   Where `id` is given, call of that id alone is reported, as call about to run (`checkAgent`).
  let
    taken = subagents.blocksTaken(kinds)
    current = subagents.turns - 1
    back = subagents.turnsBack(current)
    left = subagents.nearestFirst(toSeq(0 ..< subagents.predictions.len)
      .filterIt(subagents.predictions[it].place.turn in back and it notin taken))
  for k, call in subagents.calls:
    if call.place.turn != current or call.kind notin kinds or call.kind in KINDS_EXEMPT or
        taken[k] >= 0 or (id.len > 0 and call.id != id):
      continue
    template isBefore(other: Place): bool =
      ## Decide whether place stands in turn of call, before it.
      other.turn == current and other.at < call.place.at
    let
      is_written = subagents.predictions.anyIt(it.place.isBefore)
      is_thought = subagents.thinking.anyIt(it.isBefore) and not subagents.texts.anyIt(it.isBefore)
    var hint = ""
    if left.len > 0:
      let named = subagents.predictions[left[0]].text.kindNamed(kinds)
      hint = ", and block of such turn names " &
        (if named.len > 0: "`" & named & "`" else: "no kind") &
        ": block serves only call of kind that first word of its `" & LABEL_SUBAGENT &
        "` line names"
    if is_written:
      hint.add ", and block in turn of call, which is no evidence: block stands in earlier turn"
    elif is_thought:
      hint.add ", and thinking with no text before call: block in thinking reaches neither " &
        "chat nor hook"
    result.add finding(
      "",
      0,
      Check.Prediction,
      "Call of subagent of kind takes `" & HEADING_PREDICTION & "` block of model turn before " &
        "its own, and after each earlier turn that starts subagent (GUIDE.md, Prediction, " &
        "critic and reflection); got none for `" & call.kind & "` call `" & call.description &
        "`" & hint & ".",
    )


func cellsRow*(line: string): seq[string] =
  ## Read stripped cells of pipe-table row, `\|` read as `|`; none where line opens with no `|`.
  ##   `hooks.nim` of audit reads rows of sign-off and of table of waits with it.
  let s = line.strip
  if not s.startsWith("|"): return
  var
    cell = ""
    i = 1
  while i < s.len:
    if s[i] == '\\' and i + 1 < s.len and s[i + 1] == '|':
      cell.add '|'
      i += 2
      continue
    if s[i] == '|':
      result.add cell.strip
      cell = ""
    else: cell.add s[i]
    inc i
  if cell.strip.len > 0: result.add cell.strip


func collapsed*(text: string): string =
  ## Read text with each run of whitespace as one space, and none at either end.
  text.splitWhitespace.join(" ")


func isBullet(line: string): bool =
  ## Decide whether line opens bullet: `-`, `*` or `+`, then space, after any indent.
  let s = line.strip(trailing = false)
  s.len > 1 and s[0] in MARKERS_BULLET and s[1] == ' '


func isItem(line: string): bool =
  ## Decide whether line opens item of list, as Markdown reads it right under claim (choice):
  ##   marker of bullet, or one to `DIGITS_ITEM` digits then `.` or `)`, each then space, tab or
  ##   end of line.
  ##   From `INDENT_INSIDE` columns of indent, line stands inside bullet of claim.
  ##     There only marker or number of value 1, with text after it, breaks paragraph.
  ##     CommonMark, List items, gives that rule.
  ##     Value reads past leading zeros, so `01.` breaks it as `1.` does.
  ##   Cost: from six columns, Markdown reads such line as text of claim, yet it opens item here.
  ##     It does so as bullet at any indent ends claim.
  var
    column = 0  # Column of first character after indent; tab reaches next stop.
    i = 0
  while i < line.len and line[i] in SPACES_INDENT:
    column = (if line[i] == '\t': column - column mod COLUMNS_TAB + COLUMNS_TAB else: column + 1)
    inc i
  let start = i
  if i < line.len and line[i] in MARKERS_BULLET: inc i
  else:
    while i < line.len and i - start < DIGITS_ITEM and line[i] in Digits: inc i
    if i == start or i >= line.len or line[i] notin MARKS_ITEM: return false
    inc i
  if i < line.len and line[i] notin SPACES_INDENT: return false
  column < INDENT_INSIDE or (line[i .. ^1].strip.len > 0 and
    (line[start] in MARKERS_BULLET or line[start ..< i - 1].parseInt == NUMBER_INSIDE))


func isPercentage(text: string, at: int): bool =
  ## Decide whether percentage in brackets opens at `at` of text.
  ##   Form is space, `(`, digits, then point and digits where it has decimal part, as `(62.5%)`,
  ##       then `%)`.
  ##   Ruling 7016134603 ends claim at its percentage, and digits alone would narrow it.
  if not text.continuesWith(" (", at): return false
  var i = at + 2
  while i < text.len and text[i] in Digits: inc i
  if i == at + 2: return false
  if i + 1 < text.len and text[i] == POINT_DECIMAL and text[i + 1] in Digits:
    i += 2
    while i < text.len and text[i] in Digits: inc i
  text.continuesWith("%)", i)


func labelClaim(claim: string): string =
  ## Read label that opens claim, with its closing.
  ##   Label is run with no space whose first character is capital letter.
  ##     E.g. `Judgement: `, `Q1: ` or `Follow-up: `.
  ##   It stands plain or in form of bold of `FORMS_LABEL`.
  ##     E.g. `**Judgement:** ` (7022872980) or `__Judgement:__ ` (7027197745).
  ##   Empty where claim opens with none.
  ##   Run ends at first closing of its form after its capital; capital is `A` to `Z` alone.
  for (opening, closing) in FORMS_LABEL:
    let start = opening.len  # First character of run.
    if not claim.startsWith(opening) or start >= claim.len or claim[start] notin UppercaseLetters:
      continue
    let stop = claim.find(closing, start + 1)  # End of run.
    if stop >= 0 and ' ' notin claim[start ..< stop]: return claim[0 ..< stop + closing.len]
  ""


func findCriterion(lower: string): int =
  ## Read first place of resolution criterion in text in lower case.
  ##   Criterion is `OPENING_CRITERION`, up to `EMPHASIS_CRITERION` marks of emphasis, then
  ##       `WORDS_CRITERION`.
  ##   Place is -1 where text holds none.
  var at = lower.find(OPENING_CRITERION)
  while at >= 0:
    let start = at + OPENING_CRITERION.len  # First character after full stop and space.
    var i = start
    while i < lower.len and i - start < EMPHASIS_CRITERION and lower[i] in MARKS_EMPHASIS: inc i
    if lower.continuesWith(WORDS_CRITERION, i): return at
    at = lower.find(OPENING_CRITERION, at + 1)
  -1


func stopClaim(text: string): int =
  ## Read where claim of collapsed bullet text ends, from first of its marks.
  ##   Claim whose percentiles come first ends at them, and no percentage in brackets ends it.
  ##     Percentiles state its confidence (7023048202).
  ##   Other claim runs up to its confidence.
  ##     Confidence is last percentage in brackets before its resolution criterion, or before its
  ##         end.
  ##     Percentage before confidence stays in claim (7018501890).
  ##     With no percentage there, claim runs up to criterion (7016134603).
  ##     With neither, it ends before one final full stop of its bullet (7017902016).
  ##   Criterion is read in text in lower case (`findCriterion`), whose places are those of text.
  ##     Case of ASCII letter keeps its length.
  var ranged = -1  # First place of percentiles; -1 where none.
  for mark in MARKS_PERCENTILES:
    let at = text.find(mark)
    if at >= 0 and (ranged < 0 or at < ranged): ranged = at
  let criterion = text.toLowerAscii.findCriterion  # First place of criterion; -1 where none.
  if ranged >= 0 and (criterion < 0 or ranged < criterion): return ranged
  result = (if criterion >= 0: criterion else: text.len)
  for at in countdown(result - 1, 0):  # last percentage first: it is confidence
    if text.isPercentage(at): return at
  if result == text.len and text.endsWith(FULL_STOP): dec result  # no mark: one full stop goes


func bulletsClaim(text: string): seq[string] =
  ## Read text of each bullet of block text that can hold claim, collapsed.
  ##   Such bullet has no indent, and runs to first of these:
  ##     Next blank line, or next line opening bullet at any indent.
  ##     Next line opening other item (`isItem`, choice), or end of block.
  ##   Each run of whitespace reads as one space (7016134603).
  ##   `\|` reads as `|`, as cell reads it (7022872980).
  var is_open = false  # Line continues last bullet: no blank line or item since it opened.
  for line in text.splitLines:
    if line.isBullet and line[0] in MARKERS_BULLET:
      result.add line[2 .. ^1]
      is_open = true
    elif line.strip.len == 0 or line.isBullet or line.isItem: is_open = false
    elif is_open: result[^1].add "\n" & line
  for bullet in result.mitems: bullet = bullet.collapsed.replace(PIPE_ESCAPED, $PIPE)


func confidenceBullet(bullet: string): string =
  ## Read confidence of collapsed bullet text, as `40%`.
  ##   It is percentage in brackets where its claim stops (`stopClaim`).
  ##   Empty for number, whose percentiles state 90%, or bullet with none.
  let stop = bullet.stopClaim
  if not bullet.isPercentage(stop): return
  bullet[stop + 2 .. bullet.find("%)", stop)]


func forecastsBullets(text: string): seq[Forecast] =
  ## Read claim of each bullet of block text, as block before its tables writes it.
  ##   Each is keyed by position from 1 of its bullet.
  ##   Claim comes with its label and without it, as reflection may quote it.
  ##   Claim is text of bullet `bulletsClaim` reads, up to where `stopClaim` reads:
  ##     Its percentiles, its confidence, its resolution criterion, or final full stop of bullet.
  ##   Label opens claim, as `labelClaim` reads it.
  ##     `: ` inside sentence opens none, so such claim reads whole (7018501890).
  ##   Claim is number where its percentiles end it, as `stopClaim` reads them (7023048202).
  for k, bullet in text.bulletsClaim:
    let
      stop = bullet.stopClaim
      claim = bullet[0 ..< stop].strip
      label = claim.labelClaim
    if claim.len == 0: continue
    var forecast = Forecast(position: k + 1, forms: @[claim],
      is_number: MARKS_PERCENTILES.anyIt bullet.continuesWith(it, stop))
    if label.len > 0 and claim.len > label.len: forecast.forms.add claim[label.len .. ^1]
    result.add forecast


func unitText*(text: string): UnitNumber =
  ## Read unit that text of number of bullet names, as GUIDE.md asked before tables.
  ##   Unit is label `Count:`, else word `tokens`, `cost` or `time` that opens text, past its label.
  ##   `UnitNumber.Unspecified` where none does, so `Cost: $0.80` names none.
  ##   Row written before `Number` held unit takes its unit here too, as scorer reads it.
  let
    lower = text.toLowerAscii
    colon = lower.find(SEPARATOR_LABEL)
  if lower.startsWith(LABEL_COUNT): return UnitNumber.Count
  for opening in [lower, (if colon >= 0: lower[colon + SEPARATOR_LABEL.len .. ^1] else: "")]:
    for (unit, word) in WORDS_UNIT:
      if opening.startsWith(word): return unit
  UnitNumber.Unspecified


func tablesMarkdown(text: string): seq[TableMarkdown] =
  ## Read each pipe table of text, in order.
  ##   Table is run of lines opening with `|`, header first, and rule under header dropped.
  ##   Text is fenced out already, and line above table reads as none.
  let lines = text.splitLines
  var i = 0
  while i < lines.len:
    if not lines[i].strip.startsWith("|"):
      inc i
      continue
    var stop = i
    while stop < lines.len and lines[stop].strip.startsWith("|"): inc stop
    result.add TableMarkdown(line: lines[i].strip, header: lines[i].cellsRow,
      rows: lines[i + 1 ..< stop].mapIt(it.cellsRow).filterIt(not it.isRowSeparator))
    i = stop


func cellAt(row: openArray[string], column: int): string =
  ## Read cell of row under column, collapsed.
  ##   Empty where header lacks column, as `find` gives -1, or row is short.
  if column >= 0 and column < row.len: row[column].collapsed else: ""


func numberCell(cell: string): Option[int] =
  ## Read whole number from 1 that cell holds alone, in at most `DIGITS_NUMBER` digits.
  ##   None otherwise, so `#1`, `1.` and `0` name no claim.
  if cell.len == 0 or cell.len > DIGITS_NUMBER or not cell.allCharsInSet(Digits): return
  let number = cell.parseInt
  if number >= 1: some(number) else: none(int)


func formCell(cell: string): Option[FormClaim] =
  ## Read form that cell names alone, as `CELLS_FORM` writes it; none for any other text.
  ##   Case and backticks count, so one spelling names each form (`D2 a` of #1515).
  for form in FormClaim.Some .. FormClaim.Other:
    if cell == CELLS_FORM[form]: return some(form)


func percentageCell(cell: string): Option[float] =
  ## Read confidence that cell holds alone, as fraction.
  ##   Form is digits, point and digits where it has decimal part, then `%`, as `70%` or `62.5%`.
  ##   None otherwise.
  var i = 0
  while i < cell.len and cell[i] in Digits: inc i
  if i == 0: return
  if i + 1 < cell.len and cell[i] == POINT_DECIMAL and cell[i + 1] in Digits:
    i += 2
    while i < cell.len and cell[i] in Digits: inc i
  if i + 1 != cell.len or cell[i] != '%': return
  some(cell[0 ..< i].parseFloat / 100)


func valueAt*(text: string, at = 0, groups = MARKS_GROUP): Option[Value] =
  ## Read value that opens at `at` of text, as cell of estimate writes it (7194411522).
  ##   Value holds:
  ##     `$` of cost.
  ##     Digits with each group of three after one mark of `groups`, comma or one space.
  ##     Decimal part.
  ##     Scale glued, as `k` or `M`, or after one space (`WORDS_SCALE`).
  ##     Then one space and `s`, `min` or `h` of time (`UNITS_TIME`).
  ##   None in each of these cases:
  ##     No digit opens it after any `$`.
  ##     Both marks of cost and time stand.
  ##     `m` follows space.
  ##     Letter, digit, or mark and digit follow it.
  ##       So glued mark of time, as `12m`, gives none (D2 b on #1090).
  ##   Mark other than space glued between value and digit makes none (choice).
  ##     Each of these would read part of value:
  ##       Group of other mark, as in `39 100,000`, `1.234.567`, `170_000` or `170'000`.
  ##       Decimal comma, as in `1,5 h`.
  ##       Time of clock, as in `15:30`.
  ##   Scale moves point in digits before they parse.
  ##     So `39.1M` reads 39,100,000 exactly, as `39,100,000`, `39.1 M` and `39 100 000` do.
  ##   Time reads in minutes, since range of time is in minutes.
  ##   Space before scale and between groups reads (choice).
  ##     Refusal of such result would cost reply that writes reflection again.
  var
    i = at
    unit = UnitNumber.Unspecified
  if i < text.len and text[i] == MARK_COST:
    unit = UnitNumber.Cost
    inc i
  let start = i
  while i < text.len and text[i] in Digits: inc i
  if i == start: return
  var whole = text[start ..< i]

  # Read each group of three digits after mark that opens first one, so `1,000 000` reads 1,000.
  let separator = (if i < text.len and text[i] in groups: text[i] else: '\0')
  while i + LENGTH_GROUP < text.len and text[i] == separator and
      text[i + 1 .. i + LENGTH_GROUP].allCharsInSet(Digits) and
      (i + LENGTH_GROUP + 1 == text.len or text[i + LENGTH_GROUP + 1] notin Digits):
    whole.add text[i + 1 .. i + LENGTH_GROUP]
    i += LENGTH_GROUP + 1
  var fraction = ""
  let has_point = i + 1 < text.len and text[i] == POINT_DECIMAL and text[i + 1] in Digits
  if has_point:
    inc i
    while i < text.len and text[i] in Digits:
      fraction.add text[i]
      inc i

  # Move point by places of scale, glued or after one space, so digits parse once and round once.
  var places = 0
  for (mark, moved) in SCALES_VALUE:
    if i < text.len and text[i] == mark:
      places = moved
      inc i
      break
  if places == 0 and i + 1 < text.len and text[i] == ' ':
    var stop = i + 1
    while stop < text.len and text[stop] in Letters: inc stop
    let word = text[i + 1 ..< stop]
    for (name, moved) in WORDS_SCALE:
      if word == name or (name.len > 1 and word.toLowerAscii == name):
        places = moved
        i = stop
        break
  let moved = min(places, fraction.len)
  whole.add fraction[0 ..< moved] & '0'.repeat(places - moved)
  fraction = fraction[moved .. ^1]
  var amount = (whole & (if fraction.len > 0: "." & fraction else: "")).parseFloat

  # Read symbol of time after one space, which value of cost refuses, and refuse metre of SI.
  if i + 1 < text.len and text[i] == ' ':
    var stop = i + 1
    while stop < text.len and text[stop] in Letters: inc stop
    let symbol = text[i + 1 ..< stop]
    if symbol == SYMBOL_METRE: return
    for (name, minutes) in UNITS_TIME:
      if symbol == name:
        if unit == UnitNumber.Cost: return
        unit = UnitNumber.Time
        amount *= minutes
        i = stop
        break
  if i < text.len and text[i] in Letters + Digits: return
  if i < text.len and not text.runeAt(i).isWhiteSpace and i + text.runeLenAt(i) < text.len and
      text[i + text.runeLenAt(i)] in Digits:
    return
  some(Value(amount: amount, unit: unit, stop: i, is_scaled: places > 0, has_point: has_point))


func isCount(value: Value): bool =
  ## Decide whether value may be count, as of tokens.
  ##   Count is bare, with decimal point only where scale moves it.
  ##   So `170.000`, which may group digits of 170,000, is none (choice), and `39.1k` reads.
  value.unit == UnitNumber.Unspecified and (not value.has_point or value.is_scaled)


func unitEstimate(text: string, values: openArray[Value]): Option[UnitNumber] =
  ## Read unit of estimate of text whose cells give values (7194411522).
  ##   Unit is unit of their marks where each gives same.
  ##   `Tokens` where each is bare and text holds word `tokens` in any case.
  ##   `Count` where each is bare and it holds none.
  ##   None where marks differ.
  if values.anyIt(it.unit != values[0].unit): return
  if values[0].unit != UnitNumber.Unspecified: return some(values[0].unit)
  let lower = text.toLowerAscii
  var at = lower.find(WORD_TOKENS)
  while at >= 0:
    let stop = at + WORD_TOKENS.len
    if (at == 0 or lower[at - 1] notin Letters) and
        (stop == lower.len or lower[stop] notin Letters):
      return some(UnitNumber.Tokens)
    at = lower.find(WORD_TOKENS, at + 1)
  some(UnitNumber.Count)


func estimateCells(text: string, cells: array[3, string]): Option[Estimate] =
  ## Read estimate of text from cells of its 5th, 50th and 95th percentiles.
  ##   Each is one whole value (`valueAt`), of one unit (`unitEstimate`), each above one before.
  ##   None otherwise, since number whose percentiles do not rise takes no score.
  var values: seq[Value]
  for cell in cells:
    let value = cell.valueAt
    if value.isNone or value.get.stop != cell.len: return
    values.add value.get
  let unit = text.unitEstimate(values)
  if unit.isNone or
      not (values[0].amount < values[1].amount and values[1].amount < values[2].amount):
    return
  some(Estimate(low: values[0].amount, median: values[1].amount, high: values[2].amount,
    unit: unit.get))


func isNearly*(amount, expected: float): bool =
  ## Decide whether amount lies within `TOLERANCE_AMOUNT` of expected one, or of one near zero.
  ##   `hooks.nim` of audit reads it, for estimate of working line.
  abs(amount - expected) <= TOLERANCE_AMOUNT * max(1.0, abs(expected))


func isAmount*(value: Value, amount: float, unit: UnitNumber): bool =
  ## Decide whether value is amount in unit of estimate.
  ##   `hooks.nim` of audit reads it, for estimate of working line.
  ##   It holds mark of cost or of time where unit takes one, and stands bare for tokens and count.
  let marked = (if unit in {UnitNumber.Tokens, UnitNumber.Count}: UnitNumber.Unspecified
    else: unit)
  value.unit == marked and value.amount.isNearly(amount)


func isValueOpening*(text: string, at: int): bool =
  ## Decide whether value can open at index of text.
  ##   `hooks.nim` of audit reads it, for times of working line.
  ##   It can where no letter, digit or mark of value stands before it.
  ##     So `5` inside `25 min` or `a5` opens none.
  at == 0 or text[at - 1] notin Letters + Digits + {MARK_COST, POINT_DECIMAL, ','}


func isRanging*(text: string, estimate: Estimate): bool =
  ## Decide whether text names 5th and 95th percentiles of estimate as range (`D1 a` of #1175):
  ##   `hooks.nim` of audit reads it, for range of working line.
  ##   Value that opens after no letter, digit or mark of value, then `WORD_RANGE`, then value.
  ##   Each reads as cell reads it (`valueAt`), and each equals its cell in its unit (`isAmount`).
  ##   First value may stand bare and take mark of second, symbol of time too.
  ##     E.g. `5 to 30 min` or `0.40 to $2.00`.
  ##   Second takes its own, as text names unit once (choice).
  ##   Text that names its 50th too passes, as check reads range alone (choice).
  for at in 0 ..< text.len:
    if text[at] notin Digits + {MARK_COST} or not text.isValueOpening(at): continue
    let low = text.valueAt(at)
    if low.isNone or not text.continuesWith(WORD_RANGE, low.get.stop): continue
    let
      opening = low.get.stop + WORD_RANGE.len
      high = text.valueAt(opening)
    if high.isNone or not high.get.isAmount(estimate.high, estimate.unit): continue
    var bound = low.get
    if bound.unit == UnitNumber.Unspecified and high.get.unit == UnitNumber.Cost:
      bound.unit = UnitNumber.Cost
    elif bound.unit == UnitNumber.Unspecified and high.get.unit == UnitNumber.Time:
      let
        symbol = text[opening ..< high.get.stop].rsplit(' ', maxsplit = 1)[^1]
        marked = (text[at ..< low.get.stop] & " " & symbol).valueAt
      if marked.isNone: continue
      bound = marked.get
    if bound.isAmount(estimate.low, estimate.unit): return true
  false


func isRunOn(text: string, at: int): bool =
  ## Decide whether value that ends at `at` of text runs on.
  ##   It runs on past whitespace, ASCII or Unicode, or rune of `RUNES_WIDTH_ZERO`, into one of:
  ##     Digit, word of one letter, word of `WORDS_TIME`, or word of `WORDS_SCALE` in any case.
  ##   That is group, scale or mark of time that value cannot read there.
  ##     E.g. `39 1`, `39.1 K`, `1.5 m`, or `39.1 M` after no-break space.
  ##     Value reads no-break space as no space (choice).
  var i = at
  while i < text.len and (text.runeAt(i).isWhiteSpace or text.runeAt(i) in RUNES_WIDTH_ZERO):
    i += text.runeLenAt(i)
  if i == at or i == text.len: return false
  if text[i] in Digits: return true
  var stop = i
  while stop < text.len and text[stop] in Letters: inc stop
  let word = text[i ..< stop].toLowerAscii
  stop - i == 1 or word in WORDS_TIME or WORDS_SCALE.anyIt(it[0].toLowerAscii == word)


func outcomeResult*(cell: string, unit: UnitNumber, as_bare = false): Option[float] =
  ## Read outcome that opens cell under `Result` of number of unit.
  ##   Outcome is amount of value at its start (`valueAt`) whose marks give unit.
  ##   It stands bare for `Tokens` and `Count`.
  ##   None otherwise, so `15, inside` gives no minutes of estimate, and `$1.10` no count.
  ##   Where `as_bare`, as number of bullets writes its percentiles bare:
  ##     Bare value with no scale reads in unit too.
  ##     Value of any mark reads for `Unspecified`, whose number takes no score.
  ##   So `15 M` gives no minutes, as `M` is million.
  ##   Value that runs on past space (`isRunOn`) gives none, so `1.5 m` gives no 1.5 minutes.
  ##   Tokens and count read only value that may be count (`isCount`), so `170.000` gives none.
  let value = cell.valueAt
  if value.isNone or cell.isRunOn(value.get.stop): return
  if unit in {UnitNumber.Tokens, UnitNumber.Count} and value.get.unit == UnitNumber.Unspecified and
      not value.get.isCount:
    return
  let
    marked = (if unit in {UnitNumber.Tokens, UnitNumber.Count}: UnitNumber.Unspecified else: unit)
    is_bare = value.get.unit == UnitNumber.Unspecified and not value.get.is_scaled
    is_read = value.get.unit == marked or
      (as_bare and (unit == UnitNumber.Unspecified or is_bare))
  if is_read: some(value.get.amount) else: none(float)


func arrowResult(cell: string): string =
  ## Read arrow that follows value opening cell under `Result`, after any space.
  ##   Arrow is `ARROW_ABOVE` or `ARROW_BELOW`.
  ##   Empty where none follows, as in `170k` or `$2.60, above`.
  let value = cell.valueAt
  if value.isNone: return
  var i = value.get.stop
  while i < cell.len and cell.runeAt(i).isWhiteSpace: i += cell.runeLenAt(i)
  for arrow in [ARROW_ABOVE, ARROW_BELOW]:
    if cell.continuesWith(arrow, i): return arrow


func isSided(row: RowReflection, outcome: float, estimate: Estimate): bool =
  ## Decide whether state and arrow of result of estimate fit side of its outcome (`D2 b` of #1175):
  ##   Hit with no arrow in cell where outcome lies from 5th to 95th percentile.
  ##     Each bound counts inside, as GUIDE.md counts it.
  ##   Else miss whose value `ARROW_ABOVE` follows above 95th, or `ARROW_BELOW` below 5th
  ##       (`arrowResult`).
  ##     Cell then holds no other arrow.
  ##   State is held too, as GUIDE.md marks hit where result falls between bounds (choice).
  ##     Miss inside range takes finding, since no arrow fits it.
  ##   Word after value, as `inside`, passes, as ruling names arrows alone (choice).
  let
    side = (if outcome > estimate.high and not outcome.isNearly(estimate.high): ARROW_ABOVE
      elif outcome < estimate.low and not outcome.isNearly(estimate.low): ARROW_BELOW
      else: "")
    arrows = row.result.count(ARROW_ABOVE) + row.result.count(ARROW_BELOW)
  if side.len == 0: row.state.startsWith(MARKER_HIT) and arrows == 0
  else: row.state.startsWith(MARKER_MISS) and row.result.arrowResult == side and arrows == 1


func isFigureAt(line: string, at: int): bool =
  ## Decide whether figure of line of reflection may open at `at`.
  ##   Space, or start of line, stands before it, and no digit stands before that space.
  ##   So no mark of emphasis or code stands before it.
  ##   No number stands before it that group after space would join, as `round 2 170 000`.
  if at == 0: return true
  let (rune, size) = line.lastRune(at - 1)
  rune.isWhiteSpace and (at - size == 0 or line[at - size - 1] notin Digits)


func figuresLine*(text: string, labels: openArray[string]): FiguresLine =
  ## Read tokens and cost of first line of text that opens with one of labels, in any case.
  ##   Each value reads as cell reads it (`valueAt`), with groups after comma alone, and above zero.
  ##   Line runs on over each line after it until it ends with full stop.
  ##   It runs up to:
  ##     Blank line.
  ##     Line that opens with label in bold, as `**Critic:**`.
  ##     Line that opens with label of claim (`labelClaim`).
  ##     Line that opens other block (`isBlockStart`).
  ##   So line that wraps gives its figures.
  ##   Line of critic, sentence, bullet or table after it gives none (choice).
  ##   Cost: line with no full stop runs on into plain sentence under it with no blank line.
  ##   Tokens are whole value of count (`isCount`) that opens after space (`isFigureAt`).
  ##     It ends right before ` tokens`.
  ##     So `39.1M tokens` and `39100k tokens` read 39,100,000, and `170.000 tokens` none.
  ##   Cost is value at `$` that opens after space.
  ##     No mark of `MARKS_KIND`, and nothing value cannot read, follows it (`isRunOn`).
  ##   Line gives one of each (choice).
  ##     So it gives none where two values end before ` tokens`, or two `$` open after space.
  ##       E.g. `at $3.00 per 1M tokens, 170,000 tokens and $1.10`.
  ##     `$` in code, or ` tokens` with no value before it, counts none.
  ##   Space parts words of line, so it reads no group after space.
  ##     Value after digit and space is none (choice).
  ##     So `round 2 170 000 tokens` gives none, where it would read 2,170,000 or 170,000.
  ##   Mark of emphasis or code around figure makes none, as no cell reads value inside them.
  ##   Cost: word between value and ` tokens`, as `170,000 cached tokens`, gives none.

  func isLabelBold(line: string): bool =
    ## Decide whether line opens with label in bold.
    ##   Label is run in bold that colon or full stop closes, or that colon follows.
    ##     E.g. `**Critic:**`, `**Critic**:` or `**Judgements.**`.
    let s = line.strip(trailing = false)
    if not s.startsWith(BOLD): return false
    let close = s.find(BOLD, BOLD.len)  # Mark that closes bold run; -1 where none.
    close > BOLD.len and
        (s[close - 1] in {':', FULL_STOP} or s.continuesWith(":", close + BOLD.len))

  func isBlockStart(line: string): bool =
    ## Decide whether line opens block that ends paragraph above it.
    ##   Such block is one of these:
    ##     Item of list (`isItem`), row of table, or quote.
    ##     Heading, as `#` run of one to six then space.
    ##     Block of HTML, as `<`.
    ##     Break, as three or more of one of `*`, `-` or `_`, spaces between.
    let
      s = line.strip(trailing = false)
      marks = s.strip.replace(" ", "")  # Line with no space, for break.
    var hashes = 0  # Marks `#` that open line.
    while hashes < s.len and s[hashes] == '#': inc hashes
    line.isItem or s.startsWith(PIPE) or s.startsWith('>') or s.startsWith('<') or
        (hashes in 1..LEVELS_HEADING and (hashes == s.len or s[hashes] == ' ')) or
        (marks.len >= 3 and marks[0] in {'*', '-', '_'} and marks.allIt(it == marks[0]))

  let lines = text.splitLines
  for k, opening in lines:
    let lower = opening.strip(trailing = false).toLowerAscii
    if not labels.anyIt(lower.startsWith(it)): continue
    var line = opening.strip
    for next in lines[k + 1 .. ^1]:
      if line.endsWith(FULL_STOP) or next.strip.len == 0 or next.isLabelBold or
          next.strip.labelClaim.len > 0 or next.isBlockStart: break
      line.add " " & next.strip
    result.line = line
    var
      values: seq[Value]  # Value right before each ` tokens` that one ends before.
      at = line.find(" " & WORD_TOKENS)
    while at >= 0:
      for start in 0 ..< at:
        if line[start] notin Digits or not line.isFigureAt(start): continue
        let value = line.valueAt(start, {MARK_COMMA})
        if value.isSome and value.get.stop == at:
          values.add value.get
          break
      at = line.find(" " & WORD_TOKENS, at + 1)
    if values.len == 1 and values[0].isCount and values[0].amount >= 1 and
        values[0].amount == values[0].amount.floor:
      result.tokens = some(int(values[0].amount))
    var dollars: seq[int]  # Each `$` that opens after space.
    for k, c in line:
      if c == MARK_COST and line.isFigureAt(k): dollars.add k
    if dollars.len == 1:
      let value = line.valueAt(dollars[0], {MARK_COMMA})
      if value.isSome and value.get.unit == UnitNumber.Cost and value.get.amount > 0 and
          not line.isRunOn(value.get.stop) and
          (value.get.stop == line.len or line[value.get.stop] notin MARKS_KIND):
        result.cost = some(value.get.amount)
    return


func outcomeBullets*(quoted, cell: string): Option[float] =
  ## Read outcome of number of bullets whose text row quotes, from its cell under `Result`.
  ##   Outcome is value that opens cell.
  ##     It stands bare in unit text names (`unitText`), as its percentiles stand bare.
  ##     Or it stands marked in that unit (`outcomeResult`).
  ##   None where label, marker or word opens cell, as `r01: $0.16` or `✅ 170,000`.
  ##     No rule tells such text from value (choice).
  ##     Hook refuses that none.
  cell.outcomeResult(quoted.unitText, as_bare = true)


func isHolding(header, columns: openArray[string]): bool =
  ## Decide whether header holds each of columns, in any order, as hook reads columns by name.
  columns.allIt(it in header)


func isClaims(header, naming: openArray[string]): bool =
  ## Decide whether header is of table of claims.
  ##   It holds column of naming, as `COLUMNS_NAMING_BLOCK` or `COLUMNS_NAMING_REFLECTION`.
  naming.anyIt(it in header)


func rowsClaim(text: string): seq[RowClaim] =
  ## Read each row of each table of judgements or estimates of block text, in order.
  ##   Its header holds each column of `COLUMNS_JUDGEMENTS` or of `COLUMNS_ESTIMATES`, in any
  ##       order (7200557915).
  ##   Bold label and sentence above table read as none, as each line that opens no table does.
  ##   Table whose header holds both reads as judgements.
  ##   Table that holds part of form reads as none, which `findingsPrediction` refuses.
  for table in text.tablesMarkdown:
    let is_estimate = not table.header.isHolding(COLUMNS_JUDGEMENTS)
    if is_estimate and not table.header.isHolding(COLUMNS_ESTIMATES): continue
    let
      at_number = table.header.find(COLUMN_NUMBER)
      at_text = table.header.find(if is_estimate: COLUMN_ESTIMATE else: COLUMN_JUDGEMENT)
    for row in table.rows:
      var claim = RowClaim(cell_number: row.cellAt(at_number), is_estimate: is_estimate,
        text: row.cellAt(at_text), criterion: row.cellAt(table.header.find(COLUMN_CRITERION)))
      if is_estimate:
        for k, column in COLUMNS_PERCENTILE:
          claim.percentiles[k] = row.cellAt(table.header.find(column))
      else:
        claim.confidence = row.cellAt(table.header.find(COLUMN_CONFIDENCE))
        claim.form = row.cellAt(table.header.find(COLUMN_FORM))
      result.add claim


func forecastsTable(text: string): seq[Forecast] =
  ## Read claim of each row of table of judgements or estimates of block text, by its number.
  ##   Row counts where it opens with number and holds text.
  ##   Claim is whole cell of its text, which row of reflection quotes (7200557915).
  ##   Judgement takes confidence of its `%`.
  ##   Estimate takes 90%, with percentiles of its cells where they rise in one unit
  ##       (`estimateCells`).
  for row in text.rowsClaim:
    let number = row.cell_number.numberCell
    if number.isNone or row.text.len == 0: continue
    var forecast = Forecast(position: number.get, forms: @[row.text], is_row: true,
      is_number: row.is_estimate)
    if row.is_estimate:
      forecast.confidence = some(CONFIDENCE_ESTIMATE)
      forecast.estimate = row.text.estimateCells(row.percentiles)
    else:
      forecast.confidence = row.confidence.percentageCell
      forecast.form = row.form.formCell.get(FormClaim.Unspecified)
    result.add forecast


func forecasts*(text: string): seq[Forecast] =
  ## Read each claim of block text.
  ##   Read each bullet (`forecastsBullets`), then each row of its tables of judgements and
  ##       estimates (`forecastsTable`).
  ##     So block of either form serves call.
  ##   Bullets stay read while delegate that runs at merge may still write them (choice).
  ##   Result of their number opens with its value, as that of estimate does (`outcomeBullets`).
  text.forecastsBullets & text.forecastsTable


func findingsCount(text: string): seq[Finding] =
  ## Report block past its cap or floor, or with second number (`D1 b`, `D2 c`, `D4 a` of #1413).
  ##   Cap is `JUDGEMENTS_MAX` judgements and `ESTIMATES_MAX` estimates.
  ##     Three numbers of subagent count among estimates.
  ##   Floor is three numbers of subagent, and `CLAIMS_BESIDE_MIN` claims beside them.
  ##     Each claim beside them is judgement or estimate, so block holds 5 to 10 claims.
  ##     Block of no table and no bullet holds no claim, so it takes floor.
  ##     Numbers close estimates by number, as tokens, cost and time (`D6 a`).
  ##       Log keeps number of each claim and not its row, so order of rows counts for nothing.
  ##       So claim about performance in time takes lower number, and log tells times apart.
  ##   Tokens and cost take one estimate each, number of subagent (`D4 a`).
  ##     Time may take more, as claim about performance may give it.
  ##   Floor holds only where each estimate reads whole, since unit of each names its number.
  ##     Estimate whose cells read as none takes finding of its own, so floor waits on it (choice).
  ##   Block of bullets, form that tables replaced, takes neither (cost).
  ##     Delegate whose charter predates tables may still write it, and escapes count.
  let is_tables = text.tablesMarkdown.anyIt(it.header.isClaims(COLUMNS_NAMING_BLOCK))
  if not is_tables and text.forecastsBullets.len > 0: return
  let rows = text.rowsClaim

  # Refuse block over its cap of judgements or of estimates.
  let
    judgements = rows.countIt(not it.is_estimate)
    estimates = rows.len - judgements
  if judgements > JUDGEMENTS_MAX or estimates > ESTIMATES_MAX:
    result.add finding("", 0, Check.TablesPrediction, RULE_CAP & "; got `" & $judgements &
      "` judgements and `" & $estimates & "` estimates.")

  # Read unit of each estimate by its number, as log reads it, and stop where one reads as none.
  var
    units: seq[UnitNumber]  # Unit of each estimate, in order of its number.
    present: set[UnitNumber]  # Each unit that one estimate takes at least.
  for row in rows.filterIt(it.is_estimate).sortedByIt(it.cell_number.numberCell.get):
    let estimate = row.text.estimateCells(row.percentiles)
    if estimate.isNone: return
    units.add estimate.get.unit
    present.incl estimate.get.unit

  # Refuse second estimate of tokens or of cost, which number of subagent alone takes.
  for unit in UNITS_SOLE:
    let count = units.count(unit)
    if count > 1:
      result.add finding("", 0, Check.TablesPrediction, RULE_SOLE & "; got `" & $count &
        "` for `" & ($unit).toLowerAscii & "`.")

  # Refuse block whose estimates close with no numbers of subagent, or with too few claims beside.
  let
    start = max(0, units.len - UNITS_SUBAGENT.len)  # Place of first of last three estimates.
    closing = units[start .. ^1]
    beside = rows.len - UNITS_SUBAGENT.countIt(it in present)
  if closing != @UNITS_SUBAGENT or beside < CLAIMS_BESIDE_MIN:
    result.add finding("", 0, Check.TablesPrediction, RULE_FLOOR & "; got `" &
      closing.mapIt(($it).toLowerAscii).join(", ") & "` for last estimates, and `" & $beside &
      "` for claims beside numbers.")


func findingsPrediction*(text: string): seq[Finding] =
  ## Report each table, row, claim and bullet of block text out of form.
  ##   Out of form are:
  ##     Table of claims whose header holds no form whole.
  ##     Row of table of judgements or estimates whose `#` holds no number of its own.
  ##     Row whose text is empty.
  ##     Judgement whose `%` holds no percentage alone, or one outside 51% to 98% (#1117).
  ##     Judgement whose `Form` names no form of `CELLS_FORM` (`D2 a` of #1515).
  ##     Estimate whose cells are no rising values of one unit.
  ##     Estimate whose text names no range of them (`isRanging`, #1175).
  ##     Claim whose row holds no criterion under `Resolution criterion` (#1466).
  ##     Bullet beside tables (7200557915).
  ##     Bullet of block of bullets whose confidence in brackets stands outside 51% to 98% (#1117).
  ##     Block over its cap or under its floor of claims (`findingsCount`).
  ##   Bullet beside tables is refused (choice).
  ##     GUIDE.md writes tables alone.
  ##     Position of bullet and number of row take one key of log, so log keeps one of two such
  ##         rows.
  ##   Bullet under `**Basis:**`, or in sentence above table, is refused too.
  ##     Reader of bullets reads each bullet as claim, one with no mark too (7017902016).
  ##     So no rule tells list of basis from claim that row of reflection may quote by its position.
  ##   Table of claims holds column of `COLUMNS_NAMING_BLOCK`.
  ##     One that holds no form whole takes that finding, since its rows read as none (choice).
  ##   Row with no number takes that finding alone, since others name it by its number. Bullets
  ##     take none, since check of their form reads only cell that quotes them.
  ##   Each claim takes its criterion from cell of its own row (#1466).
  ##     So no criterion names claim by number, and none names claim of no row or of two.
  var
    seen: seq[int]
    is_formed = true  # Each table of claims holds each column of its form.
    is_numbered = true  # Each row of claims holds number of its own.

  # Refuse each bullet beside tables, whose position may be number of row.
  let tables = text.tablesMarkdown
  if tables.anyIt(it.header.isClaims(COLUMNS_NAMING_BLOCK)):
    for forecast in text.forecastsBullets:
      result.add finding("", 0, Check.TablesPrediction, RULE_BULLET & "; got `" &
        forecast.forms[0] & "`.")

  # Refuse each bullet of block of bullets whose confidence stands outside `CONFIDENCE_SIDE`.
  if not tables.anyIt(it.header.isClaims(COLUMNS_NAMING_BLOCK)):
    for k, bullet in text.bulletsClaim:
      let cell = bullet.confidenceBullet
      if cell.len > 0 and cell.percentageCell.get notin CONFIDENCE_SIDE:
        result.add finding("", 0, Check.TablesPrediction, RULE_SIDE & "; got `" & cell &
          "` for claim `" & $(k + 1) & "`.")

  # Refuse table of claims that holds no form whole, since its rows read as none.
  for table in tables:
    let forms = [@COLUMNS_JUDGEMENTS, @COLUMNS_ESTIMATES]
    if not table.header.isClaims(COLUMNS_NAMING_BLOCK) or forms.anyIt(table.header.isHolding(it)):
      continue
    is_formed = false
    result.add finding("", 0, Check.TablesPrediction, RULE_FORM & "; got `" & table.line & "`.")

  # Refuse each row of claims that lacks part of its claim.
  for row in text.rowsClaim:
    let number = row.cell_number.numberCell
    if number.isNone or number.get in seen:
      result.add finding("", 0, Check.TablesPrediction, RULE_NUMBER & "; got `" &
        row.cell_number & "`.")
      is_numbered = false
      continue
    seen.add number.get
    let named = " for claim `" & $number.get & "`."
    if row.text.len == 0:
      result.add finding("", 0, Check.TablesPrediction, RULE_TEXT & "; got empty cell" & named)
    let estimate = (if row.is_estimate: row.text.estimateCells(row.percentiles)
      else: none(Estimate))
    if row.is_estimate and estimate.isNone:
      result.add finding("", 0, Check.TablesPrediction, RULE_ESTIMATE & "; got `" &
        row.percentiles.join("`, `") & "`" & named)
    elif estimate.isSome and row.text.len > 0 and not row.text.isRanging(estimate.get):
      result.add finding("", 0, Check.TablesPrediction, RULE_RANGE & "; got `" & row.text & "`" &
        named)
    let confidence = row.confidence.percentageCell
    if not row.is_estimate and confidence.isNone:
      result.add finding("", 0, Check.TablesPrediction, RULE_CONFIDENCE & "; got `" &
        row.confidence & "`" & named)
    elif not row.is_estimate and confidence.get notin CONFIDENCE_SIDE:
      result.add finding("", 0, Check.TablesPrediction, RULE_SIDE & "; got `" & row.confidence &
        "`" & named)
    if not row.is_estimate and row.form.formCell.isNone:
      result.add finding("", 0, Check.TablesPrediction, RULE_FORM_CLAIM & "; got `" & row.form &
        "`" & named)
    if row.criterion.len == 0:
      result.add finding("", 0, Check.TablesPrediction, RULE_CRITERION & "; got none" & named)

  # Refuse block over its cap or under its floor of claims, where each row reads by number.
  if is_formed and is_numbered: result.add text.findingsCount


func isFormedReflection(header: openArray[string]): bool =
  ## Decide whether header of table of reflection holds each column of one form of it.
  ##   Columns stand in any order.
  ##   Form is `COLUMNS_REFLECTION_JUDGEMENTS` or `COLUMNS_REFLECTION_ESTIMATES` (7200557915).
  header.isHolding(COLUMNS_REFLECTION_JUDGEMENTS) or header.isHolding(COLUMNS_REFLECTION_ESTIMATES)


func tablesReflection(text: string): seq[TableMarkdown] =
  ## Read each table of claims of reflection text, in order.
  ##   First table with column `Predicted` counts, as block of bullets takes it.
  ##   Each table whose header holds form of reflection whole counts (`isFormedReflection`).
  ##   Table that holds part of form reads as none, which `findingsReflection` refuses.
  var has_predicted = false
  for table in text.tablesMarkdown:
    if COLUMN_PREDICTED in table.header:
      if not has_predicted: result.add table
      has_predicted = true
    elif table.header.isFormedReflection: result.add table


func isPlaceholderCause*(cell: string): bool =
  ## Decide whether cell under `Cause` gives no cause, as each of `PLACEHOLDERS_CAUSE` does.
  ##   `claims_log.nim` reaches it, so log keeps no placeholder.
  cell.strip(chars = Whitespace + {'.'}).toLowerAscii in PLACEHOLDERS_CAUSE


func isOpenMiss(row: RowReflection): bool =
  ## Decide whether row marked `MARKER_WAITING` holds cause or arrow, as claim with result does.
  ##   Claim not yet resolved has neither, so such row takes `RULE_OPEN` (#1425).
  row.state.startsWith(MARKER_WAITING) and
    (not row.cause.isPlaceholderCause or [ARROW_ABOVE, ARROW_BELOW].anyIt(it in row.result))


func rowsTable(table: TableMarkdown): seq[RowReflection] =
  ## Read each row of table of claims of reflection, its cells collapsed.
  ##   Claim stands under `Predicted`, else `Judgement`, else `Estimate @ 90%`.
  ##   Confidence stands under `Confidence`, else `%`.
  ##   Cell is empty where its column is missing.
  let
    at_number = table.header.find(COLUMN_NUMBER)
    at_quoted = [COLUMN_PREDICTED, COLUMN_JUDGEMENT, COLUMN_ESTIMATE].mapIt(table.header.find(it))
      .filterIt(it >= 0)
    at_confidence = [COLUMN_CONFIDENCE_PREDICTED, COLUMN_CONFIDENCE].mapIt(table.header.find(it))
      .filterIt(it >= 0)
    is_numbered = COLUMN_PREDICTED notin table.header and at_number >= 0
  for row in table.rows:
    var read = RowReflection(
      is_numbered: is_numbered,
      quoted: row.cellAt(if at_quoted.len > 0: at_quoted[0] else: -1),
      state: row.cellAt(table.header.find(COLUMN_STATE)),
      confidence: row.cellAt(if at_confidence.len > 0: at_confidence[0] else: -1),
      result: row.cellAt(table.header.find(COLUMN_RESULT)),
      cause: row.cellAt(table.header.find(COLUMN_CAUSE)),
    )
    if is_numbered:
      read.cell_number = row.cellAt(at_number)
      read.number = read.cell_number.numberCell
    result.add read


func rowsReflection*(text: string): seq[RowReflection] =
  ## Read each row of each table of claims of reflection text, in order (`tablesReflection`).
  text.tablesReflection.mapIt(it.rowsTable).concat


func isQuoting*(row: RowReflection, forecast: Forecast): bool =
  ## Decide whether row of reflection quotes claim.
  ##   Its cell is one form of claim, word for word (7016134603).
  ##   Number of row in table with column `#` is number of claim (7200557915).
  ##   Row of table with column `Predicted` names no number, so it quotes claim of either form.
  row.quoted in forecast.forms and (not row.is_numbered or row.number == some(forecast.position))


func findingsReflection(text: string, forecasts: openArray[Forecast]): seq[Finding] =
  ## Report reflection with no table of claims, and each such table with no row.
  ##   Report each row of it that is empty or quotes no claim of block call took.
  ##   Report each result of number marked hit or miss that opens with no value in its unit
  ##       (7200557915).
  ##     Such number is estimate of table, or number of bullets (`outcomeBullets`).
  ##     Log then reads its outcome as none.
  ##   Result of estimate whose state or arrow differs from side of its value takes finding too
  ##       (`isSided`, #1175).
  ##   Table of claims is first one with column `Predicted`.
  ##     Each one whose header holds form of reflection whole is one too (`tablesReflection`).
  ##     Text is fenced out already.
  ##   Table of no column `Predicted` that holds column of `COLUMNS_NAMING_REFLECTION` and no form
  ##       whole is finding of its own.
  ##     Its rows read as none (choice).
  ##   Reflection with no such table, table with no row, and empty cell each quote nothing.
  ##     So each is finding, as cell that quotes no claim is.
  ##   Empty cell states rule of cell too.
  ##     So it names `No prediction`, which row of missed prediction holds.
  ##   Cell under `Predicted` equals one claim of block call took, with or without its label
  ##       (7016134603).
  ##     Label is run that opens with capital, plain or in form of bold of `FORMS_LABEL`
  ##         (7022872980, 7027197745).
  ##     Each run of whitespace reads as one space.
  ##   Each of these is none:
  ##     Fragment of claim, or claim with other label before it.
  ##     Claim with its confidence (7018501890).
  ##     Claim with no mark that keeps final full stop of its bullet (7017902016).
  ##   Row of table with column `#` names its claim by number too (`isQuoting`).
  ##     So text of claim of other number quotes none.
  ##   Cell `No prediction` passes too, in that case of letters alone.
  ##     It counts missing prediction in row of its own (7015791554).
  ##   Cell under `Cause` may be missing or give no cause (`isPlaceholderCause`).
  ##     Then row marked miss, or marked hit at `CONFIDENCE_CAUSE` or less, is finding (#1216).
  ##     Such row is finding since log keeps cause from that cell alone.
  ##     Row of `No prediction` marked miss is finding alike, as its cause stands under `Cause` too.
  ##       Comment 7466945693 of #1216 says so.
  ##       Yet log keeps no row of it.
  ##   Cell under `State` that opens with no marker of `MARKERS_CLAIM` is finding too (#1420).
  ##     Log keeps no row of claim of such state, so claim would leave figures in silence.
  ##     Row of `No prediction` takes it too, as GUIDE.md gives its states to each row.
  ##     Table with `Predicted` and no column `State` takes it on each row, as cell reads empty.
  ##     Row that quotes no claim takes finding of its quote alone, as with cause.
  ##   Row marked `MARKER_WAITING` that holds cause or arrow is finding too (`isOpenMiss`, #1425).
  ##     Such row reads as miss, which log would keep as claim that waits.
  let
    tables = text.tablesReflection
    misnamed = text.tablesMarkdown.filterIt(COLUMN_PREDICTED notin it.header and
      it.header.isClaims(COLUMNS_NAMING_REFLECTION) and not it.header.isFormedReflection)
  for table in misnamed:
    result.add finding("", 0, Check.TableReflection, RULE_FORM_REFLECTION & "; got `" &
      table.line & "`.")
  if tables.len + misnamed.len == 0:
    return @[finding(
      "",
      0,
      Check.TableReflection,
      "Reflection holds table of claims: table whose header holds `#`, `Judgement` or " &
        "`Estimate @ 90%`, in form of judgements or estimates (GUIDE.md, Prediction, critic and " &
        "reflection), or table whose header holds `" & COLUMN_PREDICTED & "`, as block of " &
        "bullets takes it " & CITATION_BULLETS & "."
    )]
  for table in tables:
    let rows = table.rowsTable
    if rows.len == 0:
      result.add finding(
        "",
        0,
        Check.TableReflection,
        "Table of reflection holds row under its header; got none under `" & table.line & "`."
      )
    for n, row in rows:
      let
        rule = (if row.is_numbered: RULE_ROW else: RULE_CELL)
        is_stated = MARKERS_CLAIM.anyIt(row.state.startsWith(it))
      if row.quoted.len == 0:
        result.add finding(
          "",
          0,
          Check.TableReflection,
          rule & "; got empty cell in row `" & $(n + 1) & "`.",
        )
        continue
      if row.quoted == NO_PREDICTION:
        if not is_stated:
          result.add finding("", 0, Check.TableReflection, RULE_STATE & "; got `" & row.state &
            "` under `" & COLUMN_STATE & "` for `" & NO_PREDICTION & "` in row `" & $(n + 1) &
            "`.")
        elif row.state.startsWith(MARKER_MISS) and row.cause.isPlaceholderCause:
          result.add finding("", 0, Check.TableReflection, RULE_CAUSE & "; got `" & row.cause &
            "` under `" & COLUMN_CAUSE & "` for `" & NO_PREDICTION & "` in row `" & $(n + 1) &
            "`.")
        elif row.isOpenMiss:
          result.add finding("", 0, Check.TableReflection, RULE_OPEN & "; got `" & row.cause &
            "` under `" & COLUMN_CAUSE & "` for `" & NO_PREDICTION & "` in row `" & $(n + 1) &
            "`.")
        continue
      let quoting = forecasts.filterIt(row.isQuoting(it))
      if quoting.len == 0:
        let got = (if row.is_numbered: "`" & row.cell_number & "` and `" & row.quoted & "`"
          else: "`" & row.quoted & "`")
        result.add finding("", 0, Check.TableReflection, rule & "; got " & got & ".")
        continue
      let
        forecast = quoting[0]
        got = "; got `" & row.result & "` for claim `" & $forecast.position & "`."
      if not is_stated:
        result.add finding("", 0, Check.TableReflection, RULE_STATE & "; got `" & row.state &
          "` under `" & COLUMN_STATE & "` for claim `" & $forecast.position & "`.")
      if row.isOpenMiss:
        result.add finding("", 0, Check.TableReflection, RULE_OPEN & "; got `" & row.cause &
          "` under `" & COLUMN_CAUSE & "` and `" & row.result & "` under `Result` for claim `" &
          $forecast.position & "`.")
      if not MARKERS_SCORED.anyIt(row.state.startsWith(it)): continue
      let should_cause = row.state.startsWith(MARKER_MISS) or
        forecast.confidence.get(1.0) <= CONFIDENCE_CAUSE
      if should_cause and row.cause.isPlaceholderCause:
        result.add finding("", 0, Check.TableReflection, RULE_CAUSE & "; got `" & row.cause &
          "` under `" & COLUMN_CAUSE & "` for claim `" & $forecast.position & "`.")
      if forecast.estimate.isSome:
        let outcome = row.result.outcomeResult(forecast.estimate.get.unit)
        if outcome.isNone: result.add finding("", 0, Check.TableReflection, RULE_OUTCOME & got)
        elif not row.isSided(outcome.get, forecast.estimate.get):
          result.add finding("", 0, Check.TableReflection, RULE_ARROW & got)
      elif not forecast.is_row and forecast.is_number and
          row.quoted.outcomeBullets(row.result).isNone:
        result.add finding("", 0, Check.TableReflection, RULE_OUTCOME_BULLETS & got)


func findingsLine(text: string): seq[Finding] =
  ## Report line `**Subagent:**` of reflection text that gives no tokens or no cost.
  ##   Line reads through `figuresLine`.
  ##   Such line is finding since log then writes neither for rows of its call.
  ##   Reflection with no such line takes none, as no rule of hook asks for it (choice).
  ##   Line `**Critic:**`, which log reads for call of critic, takes none, as GUIDE.md names no
  ##     such label.
  let figures = text.figuresLine(LABELS_SUBAGENT)
  if figures.line.len > 0 and (figures.tokens.isNone or figures.cost.isNone):
    result.add finding("", 0, Check.LineReflection, RULE_LINE & "; got `" & figures.line & "`.")


func checkTables(subagents: Subagents): seq[Finding] =
  ## Report each part of claim that tables of `## Prediction` block of current model turn lack.
  ##   `findingsPrediction` names each such part.
  ##   Turn of block is turn in whose stop delegate writes it again.
  ##     Block of later turn serves call in its place (7027197745).
  ##     Block after call is no evidence.
  let current = subagents.turns - 1
  for prediction in subagents.predictions:
    if prediction.place.turn == current: result.add prediction.text.findingsPrediction


func checkReflections(subagents: Subagents; kinds: openArray[string]): seq[Finding] =
  ## Report each report of current model turn with no `## Reflection` block of its own after it.
  ##   Report each table of reflection of turn that quotes no claim call took too.
  ##   Report is of kind of `KINDS_REFLECTED`:
  ##     Critic (6974524232).
  ##     Kind that takes no critic (D1 b of #1117).
  ##       Reflection of that kind otherwise holds by reading alone.
  ##   Reports match headings earliest first, so n reports need n headings.
  ##     Heading counts alone above first `## Sign-off` or working line of last text of turn.
  ##       Of those two, whichever comes first bounds it.
  ##     Reflection comes before any sign-off or working line (6974524232).
  ##   Cell quotes block word for word (6975486646), and only block call used (6980006567).
  ##     Block no call took is no evidence, so reflection quotes none of it.
  ##   Cell quotes whole claim of block, with or without its label (7016134603).
  ##     Or it is `No prediction` (7015791554).
  ##     Each run of whitespace collapses, as ruling holds.
  let
    current = subagents.turns - 1
    reports = subagents.reports.filterIt(it.place.turn == current)
  var free = subagents.reflections.filterIt(it.place.turn == current and it.is_counted)
    .mapIt(it.place.at)
  for n, report in reports:
    var k = 0
    while k < free.len and free[k] <= report.place.at: inc k
    if k < free.len:
      free.delete(k)
      continue
    result.add finding(
      "",
      0,
      Check.Reflection,
      "Report of " & report.kind & " takes `" & HEADING_REFLECTION & "` block of its own after " &
        "it, above any sign-off or working line (GUIDE.md, Prediction, critic and reflection); " &
        "got none for report `" & $(n + 1) & "` of `" & $reports.len & "` in this turn.",
    )
  let taken = subagents.blocksTaken(kinds).filterIt(it >= 0)
    .mapIt(subagents.predictions[it].text.forecasts).concat
  for reflection in subagents.reflections:
    if reflection.place.turn != current: continue
    result.add reflection.text.findingsLine
    result.add findingsReflection(reflection.text, taken)


func checkBlocks*(subagents: Subagents; kinds: openArray[string]): seq[Finding] =
  ## Report what `stop` holds of prediction, critic and reflection at end of each model turn.
  ##   Report it whether or not turn pushed or posted.
  subagents.checkPredictions(kinds) & subagents.checkTables & subagents.checkReflections(kinds)


func valueMatter(text, key: string): string =
  ## Read value of line `<key>:` of front matter, i.e. lines between opening `---` and next one.
  ##   Value is empty where text opens with none, or matter names none.
  let
    lines = text.splitLines
    opening = key & ":"
  if lines.len == 0 or lines[0].strip != "---": return ""
  for line in lines.toOpenArray(1, lines.high):
    if line.strip == "---": return ""
    if line.startsWith(opening): return line[opening.len .. ^1].strip(chars = Whitespace + {'"'})
  ""


proc readTemplates(root: string): seq[string] =
  ## Read text of each `*.md` template of `.claude/agents/` of root; none where folder is missing.
  let directory = root / DIRECTORY_AGENTS
  if not dirExists(directory): return
  for kind, path in walkDir(directory):
    if kind in {pcFile, pcLinkToFile} and path.endsWith(".md"): result.add readFile(path)


proc readKinds*(root: string): seq[string] =
  ## Read each kind of subagent root names, sorted.
  ##   Kind is `name:` of front matter of each `*.md` template of `.claude/agents/`.
  ##   None reads where folder is missing.
  ##   Kinds are read at each stop and never listed in code, so template added is kind at once.
  ##   Read lives here and not in koch, since no suite runs `main` of koch, and suite reads it
  ##     over scratch root.
  for text in root.readTemplates:
    let name = text.valueMatter("name")
    if name.len > 0: result.add name
  result.sort


proc readEfforts*(root: string): Table[string, string] =
  ## Read `effort:` of front matter of each template `readKinds` reads, by its kind.
  ##   Template that names no effort adds none, so its call reads effort of call alone.
  for text in root.readTemplates:
    let
      name = text.valueMatter("name")
      effort = text.valueMatter("effort")
    if name.len > 0 and effort.len > 0: result[name] = effort
