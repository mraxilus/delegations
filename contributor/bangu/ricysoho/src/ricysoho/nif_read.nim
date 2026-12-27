## tcidu pa selci'a be fi `NIF 2027` ja'i lo gerna poi `doc/nif-spec.md` pe `nim-lang/nifspec` pe
##     `a31513c6` ciska ke'a
##   .i lo papri cu tcidu sepi'o le vi datnyvei lo selci'a be fi `NIF` be'o poi lo tcidu be lo
##       mivyselci'a cu dunda ke'a
##   .i lo cipra cu cipra fi `nif.nim` sepi'o le vi datnyvei
##   .i se ki'u bo lo cipra cu cipra fi le ciska ja'i le velski gi'e no roi cipra fi le ciska ja'i
##       le ciska
##
##   |--------------|---------------------------------------|
##   | lo cmene     | lo smuni                              |
##   |--------------|---------------------------------------|
##   | `readModule` | le liste be ro jgena be lo selci'a    |
##   |              | .i `ValueError` va'o lo nu to'e curmi |
##   | `roots`      | ro jgena poi no jgena cu vasru ke'a   |
##   | `children`   | ro jgena poi pa jgena cu vasru ke'a   |
##   | `text`       | le cmene .a le lerpoi be pa jgena     |
##   |              | .i ro basysni cu selga'i fi lo stuzi  |
##   | `isNamed`    | xu pa jgena cu se cmene pa cmene      |
##   |--------------|---------------------------------------|
##
## ni'o le tcidu cu tcidu lo pagbu be `NIF` po'o
##   .i le tcidu cu tcidu lo minde .e lo jgena poi vasru lo tcita .e lo jgena
##   .i le tcidu cu tcidu lo cmene poi tcita .a lo cmene poi jgena gi'e vasru no jgena
##   .i le tcidu cu tcidu lo mulna'u poi pilno 10 lerfu ku'o .e lo lerpoi .e `\xx` .e lo mu
##       torbasysni pe `\xx`
##   .i le tcidu cu tcidu lo kutle'u poi zvati lo jbini be le se tcidu
##
## ni'o ro jgena cu zvati pa liste ta'i le porsi be le selci'a
##   .i pa jgena cu jarco pa pagbu be le selci'a gi'e na ralte lo fukpi be le pagbu
##   .i ji'a pa jgena cu ralte le stuzi be le jgena poi se lidne ro selvau be vo'a
##   .i se ki'u bo lo nu tcidu cu cpedu so'u cnino canlu gi'e na ckini le ni lo jgena cu condi
##   .i le liste be ro jgena poi na pu se fanmo cu zenba ta'i lo nu pilji li 2
##   .i jdima fa lo nu lo pilno cu cpacu pa jgena ta'i lo namcu .enai lo nu cpacu le jgena
##   .i se to'e cuxna fa lo nu pa jgena cu ponse le selci'a be vo'a .e le liste be lo selvau be vo'a
##   .i ki'u bo lo nu tcidu la .alis. ta'i la'e di'u cu masno zmadu
##
## ni'o le tcidu cu to'e curmi ro datytai mu'u lo sinxa .e lo lerfu poi se sitna .e lo kutyjge .e lo
##     datni be lo linji be'o .e lo pinka
##   .i le ciska cu ciska no le datytai
##   .i se ki'u bo ro selci'a poi le tcidu cu tcidu ke'a selci'a fi `NIF` po'o
##
## ni'o le tcidu cu jersi lo gerna pe le velski
##   .i `IdentStart` du lo lerfu .a `_` .a lo stuzi poi na mleca li 128 .a lo basysni
##   .i `IdentChar` jmina lo namcu lerfu to `Identifiers` toi
##
## ni'o `\` krasi lo basysni
##   .i le basysni cu vasru re lerfu pe li 16 gi'a vasru pa lerfu pe `n t r | ^`
##   .i le lerfu pe li 16 cu barda lerfu to `Escape sequences` toi
##   .i lo lerpoi cu vasru ro stuzi poi na mleca li 32 gi'e na midle'u ku'o .e ro stuzi poi na
##       mleca li 128 ku'o .e `#` .e `:` .e lo kutle'u .e lo basysni
##   .i re `"` sruri le lerpoi to `String literals` toi
##
## ni'o lo jgena poi vasru lo tcita .e lo jgena cu du `(` ce'o lo tcita ce'o lo jgena ce'o `)`
##   .i lo minde cu du `(.name ...)` to `Directives` toi
##   .i ro jgena cu du lo jgena poi vasru no jgena ku'o .a lo jgena poi vasru lo tcita .e lo jgena
##   .i ro cmene cu du lo jgena poi vasru no jgena to `Atoms` toi
##   .i lo minde poi cusku lo namcu pe le tarmi cu krasi le selci'a gi'e se lidne no stuzi to
##       `Version directive` toi
##
## ni'o ro valsi pe `NIF` fanmo bu'u lo kutle'u .a `(` .a `)` .a lo fanmo be le selci'a
##   .i le tcidu cu to'e curmi ro datstu poi se lidne le valsi mu'u `@` pe lo datni be lo linji ge'u
##       .a `#` pe lo pinka
##   .i lo nu to'e curmi cu renro `ValueError` noi cusku lo stuzi .e lo selcpe be `NIF` bu'u le
##       stuzi
##   .i le notci pe `ValueError` cu jboselci'a to `D1 a` pe `#987` toi gi'e cusku le stuzi ta'i lo
##       lerfu pe li 10
##   .i `test_nif.nim` cipra la'e di'u
##
## ni'o le tcidu cu sepli le ciska po'u `nif.nim` gi'e nerbei no pagbu be `nif.nim`
##   .i se ki'u bo ro le re datnyvei cu cipra fi le drata

{.experimental: "strictFuncs".}

import std/strutils


type  # lo klesi pe le tcidu be fi `NIF`
  KindNif* {.pure.} = enum  ## lo klesi be lo jgena poi le tcidu cu dunda ke'a
    Compound
      ## lo jgena poi vasru lo tcita .e lo jgena mu'u `(tag child ...)`
      ##   .i ji'a lo minde noi lo tcita be ke'a cu selkra `.`
    Identifier  ## lo cmene poi jgena gi'e vasru no jgena mu'u `sumti_6` pe lo srejge
    Number  ## lo mulna'u mu'u `97`
    Literal  ## lo lerpoi mu'u `"mi"`

  NodeNif* = object
    ## pa jgena poi jarco pa pagbu be le selci'a gi'e na fukpi le pagbu
    kind*: KindNif
    has_escape: bool  ## xu le pagbu cu vasru su'o basysni
    first, count: int32
      ## le stuzi be le cmene .a le lerpoi ne'i le selci'a .e le ni ri barda
      ##   .i li 0 va'o lo nu le jgena cu mulna'u
    next*: int32  ## le stuna'u be le jgena poi se lidne le jgena .e ro selvau be ri
    number*: int  ## lo mulna'u to va'o lo drata cu du li 0 toi

  ModuleNif* = object  ## le selci'a .e ro jgena be ri ta'i le porsi be le selci'a
    source: string
    nodes*: seq[NodeNif]


const  # lo lerfu pe `NIF`
  WHITESPACE = {' ', '\t', '\n', '\r'}
    ## lo kutle'u pe `NIF` zi'e noi fendi lo valsi to `Whitespace` toi
  CONTROLS = {'(', ')', '[', ']', '{', '}', '~', '#', '\'', '"', '\\', ':', '@'}
    ## lo midle'u pe `NIF` to `Control characters` toi
  OPENERS_IDENTIFIER = {'a'..'z', 'A'..'Z', '_', '\x80'..'\xFF'}
    ## lo stuzi poi ka'e krasi lo cmene
    ##   .i lo basysni na se kancu to `IdentStart` toi
  DIGITS = {'0'..'9'}
  HEX = {'0'..'9', 'A'..'F'}
    ## lo lerfu pe li 16 pe lo basysni
    ##   .i no cmale'u cu cmima to `Escape sequences` toi
  SHORTCUTS = [('n', '\n'), ('t', '\t'), ('r', '\r'), ('|', '\\'), ('^', '"')]
    ## ro torbasysni joi lo stuzi poi le basysni cu dunda ke'a to `Escape sequences` toi
  VERSION* = "(.nif27)"
    ## lo minde poi cusku lo namcu pe le tarmi gi'e krasi lo selci'a gi'e se lidne no stuzi
  BYTES_VISIBLE = {'!'..'~'} - {'`'}
    ## lo me `byte` me'u poi le notci cu sitna ke'a ta'i pa samtci pagbu
  BYTES_LITERAL = WHITESPACE + {'#', ':'} + ({' '..'\xFF'} - CONTROLS)
    ## lo me `byte` me'u poi lo lerpoi cu vasru ke'a secau lo basysni to `String literals` toi
  ENDS_TOKEN = WHITESPACE + {'(', ')'}
    ## lo me `byte` me'u poi ka'e se lidne lo valsi pe `NIF`
  DIGITS_SURE = ($int.high).len - 1
    ## lo te kancu be lo lerfu be lo mulna'u be'o poi no roi dukse
    ##   .i le te kancu cu du li 18 ne'i le jbezba gi'e du li 9 ne'i `JavaScript`
  BYTES_EACH = 6
    ## lo te kancu be lo me `byte` me'u be'o poi pa jgena cu nitcu ke'a bu'u le selci'a
    ##   .i ro jgena be lo lisri cu nitcu li 6.7
    ##   .i ro jgena be la .alis. cu nitcu li 7.1
    ##   .i se ki'u bo le liste be lo jgena be ro selci'a poi `nif.nim` cu ciska ke'a na zenba
    ##   .i ku'i le liste ka'e zenba va'o lo nu lo jgena cu cmalu zmadu
    ##   .i jdima fa lo nu le liste cu pilno vo me `byte` me'u ro me `byte` me'u be le selci'a



func refuse(text: string, at: int, expected: string) {.noreturn.} =
  ## to'e curmi le selci'a bu'u lo stuzi poi le tcidu cu zvati ke'a
  ##   .i le fancu cu cusku lo selcpe be `NIF` bu'u le stuzi .e lo zvati be le stuzi
  ##   .i lo kutle'u cu se cusku ta'i zo kutle'u
  ##   .i lo me `byte` me'u poi na cmima `BYTES_VISIBLE` cu se cusku ta'i lo namcu pe vo'a
  let found =
    if at >= text.len: "le stuzi cu fanmo le selci'a"
    elif text[at] in WHITESPACE: "lo kutle'u cu zvati le stuzi"
    elif text[at] in BYTES_VISIBLE: "`" & text[at] & "` cu zvati le stuzi"
    else: "lo me `byte` me'u po'u li " & $ord(text[at]) & " cu zvati le stuzi"
  raise newException(ValueError, "`NIF` bu'u le stuzi poi " & $at &
      " me `byte` me'u cu lidne ke'a ku'o cu cpedu " & expected & " .i ku'i " & found)


func toSumti(name: string): string {.used.} =  # selpli ne'i `merge.nim` .e `speech.nim`
  ## dunda pa sumti poi sinxa le cmene ne'i lo notci pe lo nu to'e curmi
  ##   .i va'o lo nu ro lerfu pe le cmene cu cmima `BYTES_VISIBLE` kei le sumti cu samtci pagbu
  ##   .i lo kunti cmene .e lo cmene poi vasru lo drata me `byte` me'u cu se skicu ta'i lo
  ##       jboselci'a
  if name.len == 0: "lo kunti cmene"
  elif name.allCharsInSet(BYTES_VISIBLE): "`" & name & "`"
  else: "lo cmene poi le notci na ka'e sitna ke'a"


func isAt(text: string, at: int, bytes: set[char]): bool = at < text.len and text[at] in bytes
  ## jdice lo du'u le tcidu cu zvati lo stuzi poi cmima le selcmi
  ##   .i va'o lo nu le tcidu cu zvati lo fanmo be le selci'a kei le jalge cu jitfa


func readEscape(text: string, at: int): tuple[letter: char, next: int] =
  ## tcidu lo basysni gi'e dunda lo se basti .e lo stuzi poi se lidne le basysni
  ##   .i le fancu cu cfari bu'u lo stuzi poi se lidne `\`
  ##   .i le basysni cu du re lerfu pe li 16 ge'u .a pa torbasysni
  ##   .i le fancu cu curmi lo barda lerfu po'o
  if text.isAt(at, HEX) and text.isAt(at + 1, HEX):
    return (char(parseHexInt(text[at..at+1])), at + 2)
  for (shortcut, decoded) in SHORTCUTS:
    if text.isAt(at, {shortcut}): return (decoded, at + 1)
  text.refuse(at, "re lerfu pe li 16 ge'u .a pa torbasysni")


func skipIdentifier(text: string, start: int, has_escape: var bool): int =
  ## dunda lo stuzi poi se lidne lo cmene
  ##   .i lo krale'u .a lo basysni cu pamoi
  ##   .i lo nacle'u cu ka'e se lidne le pamoi to `Identifiers` toi
  result = start
  while result < text.len:
    if text[result] == '\\':
      has_escape = true
      result = text.readEscape(result + 1).next
    elif text[result] in OPENERS_IDENTIFIER or (text[result] in DIGITS and result > start):
      inc result
    else: break
  if result == start: text.refuse(result, "lo cmene")


func skipLiteral(text: string, start: int, has_escape: var bool): int =
  ## dunda lo stuzi be `"` poi fanmo lo lerpoi
  ##   .i le fancu cu cfari bu'u lo stuzi poi se lidne `"` to `String literals` toi
  result = start
  while true:
    if result >= text.len: text.refuse(result, "`\"` poi fanmo le lerpoi")
    if text[result] == '"': return
    if text[result] == '\\':
      has_escape = true
      result = text.readEscape(result + 1).next
    elif text[result] in BYTES_LITERAL: inc result
    else: text.refuse(result, "pa me `byte` me'u poi lo lerpoi ka'e vasru ke'a")


func skipNumber(text: string, start: int): int =
  ## dunda lo stuzi poi se lidne lo mulna'u poi pilno 10 lerfu
  ##   .i va'o lo nu le mulna'u cu mleca li 0 kei `-` lidne le mulna'u to `Numbers` toi
  result = if text[start] == '-': start + 1 else: start
  if not text.isAt(result, DIGITS): text.refuse(result, "pa lerfu pe li 10")
  while text.isAt(result, DIGITS): inc result


func number(text: string, start, ending: int): int =
  ## dunda le mulna'u poi zvati lo jbini be le re stuzi
  ##   .i `parseInt` cu tcidu pa mulna'u poi ka'e dukse gi'e to'e curmi ri
  if ending - start > DIGITS_SURE: return parseInt(text[start..<ending])
  for at in start ..< ending:
    if text[at] != '-': result = 10 * result + ord(text[at]) - ord('0')
  if text[start] == '-': result = -result


func readModule*(text: string): ModuleNif =
  ## tcidu lo selci'a be fi `NIF`
  ##   .i lo minde poi cusku lo namcu pe le tarmi cu zvati lo pamoi stuzi
  ##   .i lo jgena cu se lidne le minde gi'e klama lo fanmo be le se ciska to `Modules` toi
  ##   .i va'o lo nu lo nu tcidu cu na ka'e se fanmo kei renro `ValueError`
  if not text.startsWith(VERSION): text.refuse(0, "le minde po'u `" & VERSION & "`")
  if text.len > int32.high:  # no cipra cu ralte la'e di'u ki'u lo ni le selci'a cu barda
    text.refuse(0, "su'e " & $int32.high & " me `byte`")
  result.source = text
  result.nodes = newSeqOfCap[NodeNif](text.len div BYTES_EACH)
  var
    at = 0
    open: seq[int]  # le stuna'u be ro jgena poi na pu se fanmo

  template add(kind_read: KindNif, start, ending: int; number_read = 0) =
    ## jmina pa jgena le fanmo be le liste
    result.nodes.add NodeNif(
      kind: kind_read, has_escape: has_escape, first: int32(start), count: int32(ending - start),
      next: int32(result.nodes.len + 1), number: number_read,
    )

  while true:
    while text.isAt(at, WHITESPACE): inc at
    if at >= text.len: break
    var has_escape = false
    case text[at]
    of '(':
      let start = at + 1
      at = text.skipIdentifier(if text.isAt(start, {'.'}): start + 1 else: start, has_escape)
      open.add result.nodes.len
      add(KindNif.Compound, start, at)
    of ')':
      if open.len == 0: text.refuse(at, "pa jgena")
      result.nodes[open.pop].next = int32(result.nodes.len)
      inc at
    of '"':
      let start = at + 1
      at = text.skipLiteral(start, has_escape)
      add(KindNif.Literal, start, at)
      inc at
    of DIGITS, '-':
      let start = at
      at = text.skipNumber(start)
      add(KindNif.Number, 0, 0, text.number(start, at))
    of OPENERS_IDENTIFIER, '\\':
      let start = at
      at = text.skipIdentifier(start, has_escape)
      add(KindNif.Identifier, start, at)
    else: text.refuse(at, "pa jgena")
    if at < text.len and text[at] notin ENDS_TOKEN: text.refuse(at, "lo kutle'u .a `(` .a `)`")
  if open.len > 0: text.refuse(at, "`)` poi fanmo le jgena")


iterator roots*(module: ModuleNif): int =
  ## le stuna'u be ro jgena poi no jgena cu vasru ke'a ta'i lo porsi
  var k = 0
  while k < module.nodes.len:
    yield k
    k = int(module.nodes[k].next)


iterator children*(module: ModuleNif, k: int): int =
  ## le stuna'u be ro jgena poi pa jgena cu vasru ke'a no'u lo drata jgena ku'o ta'i lo porsi
  let ending = int(module.nodes[k].next)
  var child = k + 1
  while child < ending:
    yield child
    child = int(module.nodes[child].next)


func roots*(module: ModuleNif): seq[int] =
  ## le liste be ro stuna'u poi le mintu rapli cu dunda ke'a
  for k in module.roots: result.add k


func children*(module: ModuleNif, k: int): seq[int] =
  ## le liste be ro stuna'u poi le mintu rapli cu dunda ke'a
  for child in module.children(k): result.add child


func text*(module: ModuleNif, k: int): string =
  ## le tcita be lo jgena poi vasru lo tcita .e lo jgena be'o .a le cmene .a le lerfu pe lo lerpoi
  ##   .i ro basysni cu selga'i fi lo stuzi
  ##   .i va'o lo nu le jgena cu mulna'u kei le jalge cu kunti
  let
    first = int(module.nodes[k].first)
    ending = first + int(module.nodes[k].count)
  if not module.nodes[k].has_escape: return module.source.substr(first, ending - 1)
  var at = first
  while at < ending:
    if module.source[at] == '\\':
      let (letter, next) = module.source.readEscape(at + 1)
      result.add letter
      at = next
    else:
      result.add module.source[at]
      inc at


func isEscaped(module: ModuleNif, k: int): bool {.used.} =  # selpli ne'i `merge.nim`
  ## jdice lo du'u xu kau lo cmene .a lo lerpoi be pa jgena cu vasru su'o basysni
  module.nodes[k].has_escape


template letters(module: ModuleNif, k: int): untyped {.used.} =  # selpli ne'i `merge.nim`
  ## datcme lo lerfu pe le selci'a poi pa jgena cu jarco ke'a ku'o secau lo nu fukpi
  ##   .i ro basysni cu stali
  module.source.toOpenArray(
    int(module.nodes[k].first), int(module.nodes[k].first + module.nodes[k].count) - 1)


func isNamed*(module: ModuleNif, k: int, name: string): bool =
  ## jdice lo du'u xu kau `text` cu dunda `name`
  ##   .i le fancu cu fukpi no da va'o lo nu no basysni cu zvati
  if module.nodes[k].has_escape: return module.text(k) == name
  if int(module.nodes[k].count) != name.len: return false
  let first = int(module.nodes[k].first)
  for n in 0 ..< name.len:
    if module.source[first+n] != name[n]: return false
  true
