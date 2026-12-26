## tcidu ro notci poi le samtci cu cusku ke'a lo favgau ja'i `Article XIII.2`
##   .i pa notci cu du le selci'a pe lo xusra .a lo srera .a lo minde
##   .i le genturfa'i pe le selstofanva cu tcidu le samtci ca lo nu fanva
##   .i se ki'u bo lo lerpoi .e lo pinka .e lo notci cu sepli ja'i le selstofanva
##   .i jdima fa lo nu ro nu fanva cu tcidu ro datnyvei pe le vi selgu'a
##
## ni'o pa notci ka'e vasru lo namcu .a lo cmene poi le samtci cu facki ke'a ca lo nu gasnu
##   .i le vi datnyvei na djuno ke'a gi'e basti ke'a pa sinxa
##   .i ne'i lo sitna be fi lo `backtick` me `VALUE_NAMED` cu basti
##   .i bu'u lo drata me `VALUE_NUMBERED` cu basti ro se facki poi `$` cu lidne ke'a
##   .i ro drata cmene cu bilga lo ka se sitna
##
## ni'o le vi datnyvei cu tcidu lo lerpoi .e lo jalge be lo nu `&` cu jorne kei be'o .e lo stodi .e
##     ro selci'a poi `if` .a `case` cu cuxna ke'a
##   .i lo drata tarmi poi vasru lo valsi cu srera
##   .i se ki'u bo no notci cu selvi'u ta'i lo nu no da cusku la'e di'u
##
## ni'o lo notci poi pa stodi cu vasru ke'a cu se tcidu ta'i le selci'a pe le stodi
##   .i ku'i le stodi cu zvati le datnyvei poi vasru le notci
##   .i lo notci poi pa `let` cu cmene ke'a cu srera ji'a
##   .i lo notci poi pa fancu cu zbasu ke'a na se tcidu
##   .i `test_merge.nim` .e `test_nif.nim` .e `test_speech.nim` cu tcidu ro notci pe `PATHS_BUILT`

{.experimental: "strictFuncs".}

import std/[macros, os, strutils, tables]


type  # lo se tcidu
  Message* = tuple
    ## pa notci .e lo stuzi pe le notci
    path: string
    line: int
    text: string


const  # lo stodi pe le tcidu
  VALUE = '\0'  ## lo sinxa be lo se facki poi `$` cu lidne ke'a
  VALUE_TEXT = '\1'  ## lo sinxa be lo se facki poi `$` cu na lidne ke'a
  VALUE_UNREAD = '\2'  ## lo sinxa be lo tarmi poi le vi datnyvei na ka'e tcidu ke'a
  VALUE_NAMED = "X"  ## le cmene poi basti lo se facki ne'i lo sitna
  VALUE_NUMBERED = "5"  ## le namcu poi basti lo se facki poi `$` cu lidne ke'a
  CALLS_SECOND = ["assert", "doAssert", "expectThat", "newException"]
    ## lo fancu poi le notci cu remoi sumti ke'a
  CALLS_FIRST = ["quit", "raiseAssert", "report"]  ## lo fancu poi le notci cu pamoi sumti ke'a
  CALLS_JOINING = ["checkpoint", "debugEcho", "echo"]
    ## lo fancu poi ro sumti be ke'a cu pagbu pa notci
  CALLS_WRITING = ["write", "writeLine"]
    ## lo fancu poi ro sumti be ke'a cu pagbu pa notci va'o lo nu pa vreji pe `STREAMS` cu lidne
  PATHS_BUILT = ["src/ricysoho/merge.nim", "src/ricysoho/nif_read.nim", "src/ricysoho/speech.nim"]
    ## lo datnyvei poi pa fancu cu zbasu lo pagbu be lo notci pe ke'a
    ##   .i lo cipra be le datnyvei cu tcidu ro le notci ca lo nu le notci cu se cusku
  STREAMS = ["stderr", "stdout"]  ## lo vreji poi le favgau cu tcidu ke'a
  CALL_LINES = "run.lines.add"
    ## le fancu poi jmina pa linji lo linji poi `koch drive` cu ciska ke'a
  FIELDS = ["deprecated", "error", "fatal", "msg", "warning"]
    ## lo cmene be lo me `pragma` me'u .a lo pagbu be lo srera vu'o poi pa notci cu bavla'i ke'a
  TABLE_PACKAGES = "SYSTEM"
    ## lo cmene be le liste be lo bakfu be'o poi lo krinu cu remoi pagbu ro selci be ke'a
  FORMS_UNITTEST = ["[", "Check failed: "]
    ## lo krasi be lo linji poi `report` cu ciska ke'a ta'i lo nu `unittest` ciska
    ##   .i le se ciska cu cmene lo cipra gi'e na notci


func isWord(text: string): bool =
  ## jdice lo du'u le lerpoi cu vasru su'o lerfu
  for c in text:
    if c in Letters: return true
  false


func isHolding(node: NimNode): bool {.compileTime.} =
  ## jdice lo du'u su'o pagbu be le jgena cu lerpoi poi vasru su'o lerfu
  if node.kind in {nnkStrLit .. nnkTripleStrLit}: return node.strVal.isWord
  for child in node:
    if child.isHolding: return true
  false


func isDerived(node: NimNode): bool {.compileTime.} =
  ## jdice lo du'u le jgena cu galfi pa lerpoi mu'u `"mi klama".strip`
  ##   .i lo lerpoi poi sumti pa fancu cu datni gi'e na pagbu le notci
  case node.kind
  of nnkStrLit .. nnkTripleStrLit: node.strVal.isWord
  of nnkInfix, nnkPrefix: node.isHolding
  of nnkCallStrLit: true
  of nnkBracketExpr, nnkCall, nnkCommand, nnkDotExpr: node[0].isDerived
  else: false


func constructName(node: NimNode): string {.compileTime.} =
  ## dunda le cmene be pa stodi gi'e vimcu lo sinxa be lo nu favgau .e ro `pragma`
  case node.kind
  of nnkPragmaExpr: node[0].constructName
  of nnkPostfix: node[1].constructName
  else: node.repr


func constructTexts(node: NimNode, constants: Table[string, string],
    is_piece = false): seq[string] {.compileTime.} =
  ## dunda ro selci'a poi ka'e me pa notci gi'e basti ro se facki pa sinxa
  ##   .i pa `if` .a pa `case` cu dunda ro selci'a poi ke'a cuxna
  ##   .i `is_piece` jarco lo du'u le jgena cu pagbu lo se jorne
  case node.kind
  of nnkStrLit .. nnkTripleStrLit: return @[node.strVal]
  of nnkPar, nnkStmtList, nnkStmtListExpr:
    if node.len > 0: return node[^1].constructTexts(constants, is_piece)
  of nnkExprEqExpr: return node[1].constructTexts(constants, is_piece)
  of nnkInfix:
    if node[0].eqIdent("&"):
      for a in node[1].constructTexts(constants, is_piece = true):
        for b in node[2].constructTexts(constants, is_piece = true): result.add a & b
      return
  of nnkPrefix:
    if node[0].eqIdent("$"): return @[$VALUE]
  of nnkCaseStmt, nnkIfExpr, nnkIfStmt, nnkWhenStmt:
    for branch in node:
      if branch.kind in {nnkElifBranch, nnkElifExpr, nnkElse, nnkElseExpr, nnkOfBranch}:
        result.add branch[^1].constructTexts(constants, is_piece)
    return
  of nnkIdent:
    return @[constants.getOrDefault($node, $VALUE_TEXT)]
  else: discard
  # lo drata tarmi cu se facki gi'a na ka'e se tcidu
  let is_unread = if is_piece: node.isDerived else: node.isHolding
  @[$(if is_unread: VALUE_UNREAD else: VALUE_TEXT)]


func constructWhole(node: NimNode,
    constants: Table[string, string]): seq[string] {.compileTime.} =
  ## dunda ro selci'a poi ka'e me pa notci poi pa sumti cu vasru ke'a
  ##   .i lo cmene poi na cmene pa stodi na ka'e se tcidu
  result = node.constructTexts(constants)
  if node.kind == nnkIdent and result == @[$VALUE_TEXT]: result = @[$VALUE_UNREAD]


func constructJoined(nodes: openArray[NimNode],
    constants: Table[string, string]): seq[string] {.compileTime.} =
  ## dunda ro selci'a pe pa notci poi ro sumti be pa fancu cu pagbu ke'a
  result = @[""]
  for node in nodes:
    var joined: seq[string]
    for a in result:
      for b in node.constructTexts(constants): joined.add a & b
    result = joined


func gatherMessages(node: NimNode, path: string, constants: var Table[string, string],
    found: var seq[Message]) {.compileTime.} =
  ## jmina ro notci pe le jgena pe le samtci
  ##   .i ro stodi poi du lo lerpoi cu se jmina `constants`
  var texts: seq[string]
  case node.kind
  of nnkConstDef:
    if node[0].constructName == TABLE_PACKAGES:
      for entry in node[^1]: texts.add entry[1].constructTexts(constants)
    let read = node[^1].constructTexts(constants)
    if read.len == 1 and read[0].allCharsInSet(AllChars - {VALUE .. VALUE_UNREAD}):
      constants[node[0].constructName] = read[0]
  of nnkExprColonExpr:
    if node[0].repr in FIELDS: texts.add node[1].constructTexts(constants)
  of nnkCall, nnkCommand:
    let
      name = node[0].repr
      last = name.split('.')[^1]
      arguments = node[1 .. ^1]
    if last in CALLS_SECOND and arguments.len > 1:
      texts.add arguments[1].constructWhole(constants)
    elif last in CALLS_FIRST and arguments.len > 0:
      texts.add arguments[0].constructWhole(constants)
    elif name == CALL_LINES: texts.add arguments.constructJoined(constants)
    elif last in CALLS_JOINING: texts.add arguments.constructJoined(constants)
    elif last in CALLS_WRITING and name.split('.')[0] in STREAMS:
      texts.add arguments.constructJoined(constants)
    elif last in CALLS_WRITING and arguments.len > 1 and arguments[0].repr in STREAMS:
      texts.add arguments[1 .. ^1].constructJoined(constants)
    # lo linji poi mintu lo se ciska be `unittest` cu cmene lo cipra
    if last == "report":
      var kept: seq[string]
      for text in texts:
        var is_name = false
        for form in FORMS_UNITTEST: is_name = is_name or text.strip.startsWith(form)
        if not is_name: kept.add text
      texts = kept
  else: discard
  for text in texts: found.add (path: path, line: node.lineInfoObj.line, text: text)
  for child in node: child.gatherMessages(path, constants, found)


func constructMessages*(path, source: string): seq[Message] {.compileTime.} =
  ## dunda ro notci pe pa datnyvei
  var constants: Table[string, string]
  parseStmt(source, path).gatherMessages(path, constants, result)


proc constructMessagesProject*(directory: string): seq[Message] {.compileTime.} =
  ## dunda ro notci pe ro datnyvei pe `Nim` poi `git` cu cusku ke'a bu'u le datnyveiste
  let paths = staticExec("git -C " & directory.quoteShell &
      " ls-files --cached --others --exclude-standard '*.nim'")
  for path in paths.splitLines:
    # `nim check` na gasnu `staticExec` gi'e dunda lo kunti lerpoi
    if path.len == 0: continue
    result.add constructMessages(path, staticRead(directory / path))


func filled*(message: Message): string =
  ## basti ro sinxa be lo se facki lo cmene .a lo namcu
  ##   .i le genturfa'i ka'e tcidu le selci'a
  var is_quoted = false  # le ca stuzi cu zvati pa sitna
  for c in message.text:
    if c == '`': is_quoted = not is_quoted
    if c notin {VALUE .. VALUE_UNREAD}: result.add c
    elif is_quoted: result.add VALUE_NAMED
    elif c == VALUE: result.add VALUE_NUMBERED
    else: result.add '`' & VALUE_NAMED & '`'


func isWorded*(message: Message): bool =
  ## jdice lo du'u le notci cu vasru su'o valsi poi zvati no sitna ku'o .a pa tarmi poi na ka'e se
  ##     tcidu
  var is_quoted = false
  for c in message.text:
    if c == '`': is_quoted = not is_quoted
    elif c == VALUE_UNREAD or (not is_quoted and c in Letters): return true
  false


func isRead*(message: Message): bool =
  ## jdice lo du'u le vi datnyvei ka'e tcidu ro pagbu be le notci
  VALUE_UNREAD notin message.text


func isClosed*(message: Message): bool =
  ## jdice lo du'u ro sitna pe le notci cu ganlo
  message.text.count('`') mod 2 == 0


func isQuoted*(message: Message): bool =
  ## jdice lo du'u ro se facki poi na namcu cu zvati pa sitna
  ##   .i lo cipra be lo datnyvei pe `PATHS_BUILT` cu cipra la'e di'u le notci pe ke'a
  if message.path in PATHS_BUILT: return true
  var is_quoted = false
  for c in message.text:
    if c == '`': is_quoted = not is_quoted
    elif c == VALUE_TEXT and not is_quoted: return false
  true
