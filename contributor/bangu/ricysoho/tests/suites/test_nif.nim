## cipra lo du'u `nif.nim` mapti `NIF 2027` poi `doc/nif-spec.md` pe `nim-lang/nifspec` pe
##     `a31513c6` ciska ke'a
##   .i le tcidu pe le cipra to `reader_nif.nim` toi cu selci'a ja'i lo gerna pe le velski
##   .i ro tricu pe le selci'aste zo'u le tcidu cu raptcidu le tricu fi le selci'a be fi `NIF` be'o
##       pe le tricu ta'i le seldu'a be le morna be le tarmi gi'e rapyzba le multricu .e ro genvla
##       pe le se tcidu le selci'a
##
## ni'o le selci'aste cu vasru ro mupli pe `CLL 1.1`
##   .i lo linji pe ro mupli cu seljo'e gi'e ralte lo valsi poi lo kurfa grile'u cu sinxa ke'a
##   .i le selci'aste cu vasru ro jufra pe le mupli pe `Tatoeba` .e ro ju'agri pe lo claro'a pe
##       `Wikipedia` to `corpora.nim` toi
##
## ni'o lo selci'a poi se to'e curmi cu vasru no tricu
##   .i se ki'u bo le flalu cu cliva le selci'a
##   .i `test_marks.nim` raptcidu le selci'a ta'i lo nu sinxa ro srera
##
## ni'o lo cipra pe lo selzba pe `JavaScript` pilno le tcidu pe le vi cipra gi'e cipra le mitfla
##     ne'i ro boi vomoi jufra pe le mupli pe `Tatoeba` gi'e cipra fi le mitmupli po'u `EXAMPLE_NIF`
##     to `tests/test_javascript.nim` toi
##
## ni'o le selci'aste cu vasru lo stuzi poi na mleca li 128 .e lo krastu poi zmadu li 1023 .e
##     lo pagbu poi vasru su'o re valsi
##   .i lo selci'a be fi `NIF` be'o pe le selci'aste cu ciska lo basysni ne'i lo selci'a poi se
##       sitna po'o
##   .i ne'i lo selci'a poi se sitna ku'o le selci'aste cu ca na vasru ro midle'u .e `\t` .e lo
##       fanmo be lo linji .e `h` .e `'`
##   .i `LITERALS` finti lo selci'a poi vasru le lerfu

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[importutils, options, random, sequtils, strutils, tables, unittest]

import ../../src/ricysoho/grammar {.all.}
import ../../src/ricysoho/nif {.all.}
import ../../src/ricysoho/[prose, selmaho]
import ./[corpora, reader_nif, texts_built]
from std/unicode import validateUtf8
from ../../src/ricysoho/nif_read {.all.} import BYTES_EACH
from ./reader_prose import errorsMessage, faultsNumbersMessage, textsRecord


const  # lo mupli pe `NIF`
  EXAMPLE_NIF_SIGN = (
    text: "€5",
    module: "(.nif27)\n(.lang \"cll-21.1\")\n(sumti_6 0 (LE 3 3 \"lo\") (tanru_unit_1 111 " &
      "(tanru_unit_2 (BRIVLA 3 3 \"ronruhu\")) (linkargs (BE 3 3 \"be\") (sumti_6 83 (LI 3 3 " &
      "\"li\") (number 310 (PA 3 4 \"5\"))) (BEhO 4 4 \"beho\"))) (KU 4 4 \"ku\"))\n",
  )
    ## lo jdini klani poi lo jdini sinxa cu sinxa ke'a to `#1003` toi
    ##   .i ro valsi pe le jdini sinxa cu vasru no stuzi gi'e se ciska ta'i re mintu stuzi
  EXAMPLE_NIF_NUMBER = (
    text: "li -5% .e li ½",
    module: "(.nif27)\n(.lang \"cll-21.1\")\n(sumti_2 0 (sumti_6 93 (LI 0 2 \"li\") (number 310 " &
      "(PA 3 4 \"-\") (PA 4 5 \"5\") (PA 5 6 \"%\"))) (ek 421 (A 8 9 \"e\")) (sumti_6 93 " &
      "(LI 10 12 \"li\") (number 310 (PA 13 15 \"½\") (PA 15 15 \"fihu\") (PA 15 15 \"re\"))))\n",
  )
    ## lo namcu poi lo sinxa pe lo namcu cu sinxa ke'a to `D4 b` pe `#1003` toi
    ##   .i le pamoi valsi pe ro sinxa cu se ciska ta'i le stuzi pe le sinxa
    ##   .i ro drata valsi pe le sinxa cu se ciska ta'i re mintu stuzi
  COUNT_TREES_LEAST = 1800
    ## lo klani be lo selci'a poi se tcidu gi'e pagbu le 1941 selci'a pe le selci'aste
    ##   .i le flalu cu tcidu lo tricu pe ro le selci'a
  SEED = 1895  ## lo tsiju be lo selci'a poi spofu
  COUNT_BROKEN = 20_000  ## lo klani be lo selci'a poi spofu
  COUNT_BROKEN_LEAST = 4_000
    ## lo klani be lo selci'a poi spofu gi'e ku'i se tcidu ku'o .e lo klani be lo se to'e curmi
    ##   .i ca lo nu le flalu cu se jmina kei le pamoi klani cu du li 4980
  PIECES_BROKEN = [
    "(", ")", "\"", " ", "\n", "\\", "\\2D", "\\5f", "_", "-", "0", "97", ".", "#", "@", "\t",
    "\x80", "(a", "(.b 1)", "\"c\"", "d", "999999999999999999", "-1234567890123456789", "-0",
  ]
    ## lo pagbu poi se setca lo selci'a
    ##   .i pa mulna'u cu vasru 19 lerfu ki'u lo nu le tcidu cu pilno re tadji to `DIGITS_SURE` toi
  BYTES_NODE = 24  ## lo klani be lo me `byte` me'u poi pa jgena cu pilno ke'a
  REQUESTS_READ_MOST = 4
    ## lo te kancu be lo nu cpedu lo canlu ca lo nu tcidu pa selci'a
    ##   .i ca lo nu le flalu cu se jmina kei le te kancu cu du li 3 va'o ro selci'a poi se cipra
    ##   .i `nimAllocStats` cu kancu lo cnino canlu gi'e na kancu lo nu lo canlu cu zenba
  REQUESTS_WORD = 3
    ## lo te kancu be lo nu cpedu lo canlu ca lo nu rapyzba pa genvla poi vasru pa valsi
    ##   .i le klesi .e le liste be lo valsi .e le lerfu pe le valsi cu cpedu
  REQUESTS_SPARE = 1.1
    ## lo pilji be lo te kancu be'o noi curmi lo nu lo liste cu zenba
    ##   .i ro javni cu cpedu pa roi ki'u lo liste be lo panzi be vo'a
    ##   .i ca lo nu le flalu cu se jmina kei le namcu cu mleca li 1.08 va'o ro selci'a poi se cipra
  COUNT_CHAINS = 591
    ## lo klani be lo javni remei pe `CLL 21.1` zi'e poi lo porsi cu jorne ke'a
    ##   .i ro le remei cu seljo'e pa porsi
  CHAIN_TERMS = [
    (rule: "terms", number: 80), (rule: "terms-1", number: 81), (rule: "terms-2", number: 82),
    (rule: "term", number: 83), (rule: "sumti", number: 90), (rule: "sumti-1", number: 91),
    (rule: "sumti-2", number: 92), (rule: "sumti-3", number: 93), (rule: "sumti-4", number: 94),
    (rule: "sumti-5", number: 95), (rule: "sumti-6", number: 97),
  ]
    ## lo porsi poi selkra `terms<80>` gi'e selfa'o `sumti-6<97>` ja'i le javni pe li 80 bi'o 97
    ##     pe `CLL 21.1`
    ##   .i ro javni cu vasru lo bavla'i javni po'o va'o lo nu le selci'a cu dunda no pagbu poi le
    ##       javni cu ka'e jmina ke'a
  NIF_SPOKEN = [
    "(srera 3 0 text (nitcu) (KOhA 0 2 \"mi 4 5 \" (slaka 0 2 \"mi\" 0 200 (basna 1))))\n",
    "(srera 11 8 text (nitcu) (KOhA 8 10 \"mi 4 5 \" (slaka 8 10 \"mi\" 0 200 (basna 1))))\n",
  ]
    ## pa linji poi vasru pa pezli pe lo nu tavla to `speech.nim` toi .e le linji poi se muvdu li 8
    ##   .i lo namcu poi zvati pa lerpoi na stuzi
  MOVES = [1, 9, 95, 1000]
    ## lo ni ro stuzi cu muvdu
    ##   .i lo namcu cu zenba lo ka clani ca lo nu ri muvdu
  SEED_MOVED = 1917  ## lo tsiju be lo selci'a poi selzba
  COUNT_MOVED_BUILT = 300  ## lo klani be lo selci'a poi selzba gi'e vasru lo srera
  COUNT_MOVED_LEAST = 2000  ## lo klani be lo selci'a poi ro stuzi pe ke'a cu muvdu
  LITERALS = [
    (
      "zoi gy. a(b)c \"d\" \\e #f :g @h ~i [j] {k} .gy.",
      "\"a\\28b\\29c \\22d\\22 \\5Ce #f :g \\40h \\7Ei \\5Bj\\5D \\7Bk\\7D\"",
    ),  # `CLL 19.10` to zo zoi sitna lo midle'u toi to le mupli cu selfi'i toi
    (
      "la'o gy. Größe .gy.",
      "\"laho\" 5 7 \"gy\" 9 16 \"Größe\" 18 20 \"gy\"",
    # zo la'o sitna lo cmene
    #   .i lo stuzi poi na mleca li 128 cu se kancu
    ),  # `CLL 19.10`
    # `\t` .e lo fanmo be lo linji cu zvati ne'i le se sitna
    #   .i le mupli cu selfi'i
    ("zoi gy. a\tb\nc .gy.", "\"a\\09b\\0Ac\""),  # `CLL 19.10`
    # lo se sitna cu ralte `h` .e `'`
    #   .i le mupli cu selfi'i
    ("zoi gy. h'a .gy.", "\"h\\27a\""),  # `CLL 19.10`
    # su'o sinxa pe lo se sitna .a lo pinka cu midle'u to `#1427` toi
    ("(\"mi\")", "(LU 1 2 \"\\22\")"),
    ("\"[mi]\"", "(TO 1 2 \"\\5B\")"),
  ]
    ## lo selci'a poi vasru lo nu sitna .a lo sinxa pe lo se sitna
    ##   .i ro le selci'a cu kansa lo lerpoi poi lo selci'a be fi `NIF` be'o pe vo'a vasru ke'a
  SIGNS_CONTROL = ["\"", "(", ")", "[", "]", "~"]
    ## ro sinxa poi lo valsi cu ka'e ponse ke'a ta'i lo lerfu pe vo'a zi'e poi midle'u pe `NIF`
  MODULES_REFUSED = [
    " (.nif27)",  # `Version directive` to no kutle'u cu lidne le minde toi
    "(.nif26)",  # `NIF 2027` to `(.nif27)` basti `(.nif26)` toi
    VERSION & "\n(sumti-6 97)",  # `Identifiers` to `-` nitcu lo basysni toi
    VERSION & "\n(2a)",  # `Identifiers` to no nacle'u cu krasi lo cmene toi
    VERSION & "\n(KOhA 0 \"ko'a\")",  # `Control characters` to ne'i lo lerpoi `'` se basti toi
    VERSION & "\n(a \"\\\\\")",  # `Escape sequences` to `\\` na basysni toi
    VERSION & "\n(a \"\\2d\")",  # `Escape sequences` to lo barda lerfu po'o cu curmi toi
    # lo stuzi poi mleca li 32 cu na visle'u
    VERSION & "\n(a \"\x01\")",  # `String literals`
    VERSION & "\n(a \"b)",  # `Control characters` to ne'i lo lerpoi `)` se basti toi
    VERSION & "\n(a \"b",  # `String literals` to `"` fanmo lo lerpoi toi
    VERSION & "\n(a \"b\"",  # `Compound nodes` to `)` fanmo lo jgena toi
    VERSION & "\n(KOhA@2,5 0)",  # `Line information` noi le ciska na ciska ke'a
    VERSION & "\n(a \"b\"#c#)",  # `Comments` noi le ciska na ciska ke'a
    VERSION & "\n(a b.0)",  # `Symbols` noi le ciska na ciska ke'a
    VERSION & "\n(a .)",  # `Empty` noi le ciska na ciska ke'a
    VERSION & "\n(a 'b')",  # `Char literals` noi le ciska na ciska ke'a
    VERSION & "\n(a 0x1F)",  # `Numbers` to le ciska cu ciska lo namcu poi pilno 10 lerfu po'o toi
    VERSION & "\n(a -x)",  # `Numbers` to lo lerfu pe li 10 cu se lidne `-` toi
    VERSION & "\n(a `)",  # lo lerfu po'u `backtick` na ka'e zvati pa samtci pagbu
  ]
    ## lo selci'a be fi `NIF` be'o poi le tcidu cu to'e curmi ke'a
    ##   .i ro le selci'a cu se to'e curmi `NIF` gi'a vasru lo tarmi poi le ciska na ciska ke'a
  MODULES_FOUND = [
    (VERSION & "\n(a \"b", "le stuzi cu fanmo le selci'a"),  # lo fanmo
    (" (.nif27)", "lo kutle'u cu zvati le stuzi"),  # lo kutle'u
    (VERSION & "\n(a @)", "`@` cu zvati le stuzi"),  # lo lerfu poi le notci cu sitna ke'a
    (VERSION & "\n(a `)", "lo me `byte` me'u po'u li 96 cu zvati le stuzi"),
      # lo lerfu po'u `backtick`
    (VERSION & "\n(a \"\x01\")", "lo me `byte` me'u po'u li 1 cu zvati le stuzi"),
      # lo lerfu poi na se viska
  ]
    ## lo selci'a be fi `NIF` .e lo pagbu be lo notci
    ##   .i le pagbu cu cusku lo zvati be le stuzi poi le tcidu cu to'e curmi bu'u ke'a



#[ ni'o ni'o ni'o lo cmene ]#

func names(): seq[string] =
  ## dunda ro cmene poi le ciska cu ka'e ciska ke'a ta'i lo tcita
  ##   .i lo cmene be ro javni pe `CLL 21.1` cu lidne lo cmene be ro klesi be lo genvla
  privateAccess(Grammar)
  for k in 0 ..< GRAMMAR_EBNF.names.len:
    if GRAMMAR_EBNF.numbers[k].isSome: result.add GRAMMAR_EBNF.names[k]
  for selmaho in Selmaho: result.add $selmaho.toTerminal
  result.add $TERMINAL_BRIVLA
  result.add $TERMINAL_CMENE


func size(node: Node): int =
  ## kancu ro jgena be pa tricu
  result = 1
  if node.is_terminal: return
  for child in node.children: result += child.size


func pathsWord(node: Node, reading: ReadingText, word: string, trail: seq[string],
    found: var seq[seq[string]]) =
  ## jmina lo porsi be ro javni poi sruri lo genvla poi le valsi cu krasi ke'a
  if node.is_terminal:
    let unit = reading.units[node.at]
    if unit.words.len > 0 and reading.occurrences[unit.words[0]].text == word: found.add trail
    return
  for child in node.children: child.pathsWord(reading, word, trail & node.rule, found)



suite "NIF data format, version 2027":
  test "Escape sequences: reader decodes hex pair of upper case, and each of five shortcuts":
    let module = (VERSION & "\n(a \"\\00\\5C\\22\\n\\t\\r\\|\\^\")\n").readModule.nested
    # lo liste be lo torbasysni
    check module[1].children[0].text == "\0\\\"\n\t\r\\\""  # `Escape sequences`


  test "Identifiers: each tag grammar writes is identifier with no escape, `_` for each `-`":
    let spelled = names()
    for name in spelled:
      checkpoint name
      # lo lerfu .e lo nacle'u .e `_` nitcu no basysni
      check '\\' notin name.tag  # `Identifiers`
      let module = VERSION & "\n(" & name.tag & ")\n"
      # le tcita cu selraptcidu ta'i le cmene
      check module.readModule.nested[1].text.replace('_', '-') == name  # `Identifiers`
    # lo 88 javni .e lo selma'o
    check spelled.len == COUNT_RULES + Selmaho.toSeq.len + 2  # `CLL 21.1` .e `CLL 20`
    # ro javni .e ro klesi cu se tcita pa tcita
    check spelled.deduplicate.len == spelled.len  # `CLL 21.1` .e `CLL 20`
    # no cmene cu vasru `_`
    #   .i se ki'u bo le tcidu cu tcidu `-` fi `_`
    check spelled.allIt('_' notin it)  # `CLL 21.1` .e `CLL 20`


  test "String literals: word writes `h` for `'`; quoted text keeps each byte, control escaped":
    for (text, literals) in LITERALS:
      checkpoint text
      let reading = text.readText
      check reading.is_read  # `CLL 19.10` to lo nu sitna cu se tcidu toi
      check literals in reading.toNif  # `String literals` .e `Control characters`
      check reading.isReadBack  # `String literals` to lo stuzi cu selraptcidu toi



  test "String literals: reader gives back each byte of text that writer spells as literal":
    for c in '\0'..'\255':
      let
        text = "a" & c & "b"
        module = (VERSION & "\n(a " & text.toLiteral & ")\n").readModule.nested
      checkpoint $ord(c)
      check module[1].children[0].text == text  # `String literals` .e `Control characters`
    check "mi klama #1 :ko".toLiteral == "\"mi klama #1 :ko\""  # `Control characters`


suite "Internal: NIF":
  test "Reader reads each tree of corpora back from its NIF text, and rebuilds it whole":
    var
      unread, escaped: seq[string]
      count = 0
    for (key, text) in textsCorpora():
      let reading = text.readText
      if not reading.is_read: continue  # lo nu to'e curmi cu vasru no tricu
      inc count
      if not reading.isReadBack: unread.add key
      let is_quoting = reading.units.anyIt(it.terminal == Selmaho.Zoi.toTerminal) or
        reading.occurrences.anyIt(it.sign.isSome and it.text in SIGNS_CONTROL)
      if '\\' in reading.toNif and not is_quoting: escaped.add key
    # lo tricu poi ro valsi pe ke'a zvati lo stuzi pe vo'a
    check unread == newSeq[string]()  # lo krapinka pe `nif.nim`
    # lo basysni cu zvati ne'i lo se sitna .a lo sinxa po'o
    check escaped == newSeq[string]()  # lo krapinka pe `nif.nim`
    # lo bandu cu ralte lo selci'a poi se tcidu
    check count >= COUNT_TREES_LEAST  # `Article IX.3`


  test "Two ends give one chain, as 21.1 gives chain from terms to sumti-6":
    # ro boi remei poi lo porsi cu jorne ke'a se kancu pa roi
    check LUT_CHAIN_BY_ENDS.len == COUNT_CHAINS  # `CLL 21.1`
    # le javni pe li 80 bi'o 97
    #   .i ro le javni cu vasru lo bavla'i javni
    check LUT_CHAIN_BY_ENDS[(80, 97)] == @CHAIN_TERMS  # `CLL 21.1`


  test "Name of each rule gives its number, so NIF writes no number of rule closing chain":
    check LUT_NUMBER_BY_RULE.len == COUNT_RULES  # `CLL 21.1` to ro javni cu selcme pa roi toi
    # ro namcu cu ckini pa javni po'o
    check toSeq(LUT_NUMBER_BY_RULE.values).deduplicate.len == COUNT_RULES  # `CLL 21.1`
    check LUT_NUMBER_BY_RULE["sumti-6"] == 97  # `sumti-6<97>` pe `CLL 21.1`
    for ends, chain in LUT_CHAIN_BY_ENDS:
      checkpoint $ends
      # lo cmene be lo fanmo be lo porsi
      check LUT_NUMBER_BY_RULE[chain[^1].rule] == ends[1]  # lo krapinka pe `nif.nim`
      check LUT_NUMBER_BY_RULE[chain[0].rule] == ends[0]


  test "Flat list holds each node of nested reader, or refuses at its byte, over broken texts":
    # pa jgena .a pa stuzi cu dunli le jalge be lo tcidu poi sampu
    var
      source = initRand(SEED)
      texts: seq[string]
      counts: array[bool, int]  # lo selci'a ja'i lo du'u xu kau ri se tcidu
    for (key, text) in textsCorpora():
      if text.len > 120: continue
      let reading = text.readTextMarked
      texts.add reading.toNif
      if texts.len == 200: break
    for n in 0 ..< COUNT_BROKEN:
      var text = source.sample(texts)
      for k in 0 ..< source.rand(1..3):
        let at = source.rand(VERSION.len .. text.len)
        case source.rand(3)
        of 0, 1: text.insert(source.sample(PIECES_BROKEN), at)
        of 2: text = text[0..<at] & text[min(text.len, at + source.rand(1..9)) .. ^1]
        else:
          if at < text.len: text[at] = char(source.rand(255))
      var
        nodes, want: seq[TreeNif]
        refused, refused_want = ""
      try: nodes = text.readModule.nested
      except ValueError as error: refused = error.msg
      try: want = text.readNested
      except ValueError as error: refused_want = error.msg
      inc counts[refused.len == 0]
      let is_same = nodes == want and (refused.len == 0) == (refused_want.len == 0) and
        (" " & refused_want & " me `byte` me'u cu lidne" in refused or refused == refused_want)
      if not is_same: checkpoint text & "\n" & refused & "\n" & refused_want
      check is_same  # `Article IX.2`
    check min(counts[false], counts[true]) >= COUNT_BROKEN_LEAST  # `Article IX.3`


  test "Number at each end of what `int` holds reads as nested reader reads it, or is refused":
    for digits in NUMBERS_ENDS:
      checkpoint digits
      check digits.isNumberAsNested  # `Numbers`


  test "Node is named as its text says, and its children stand in one list and one walk":
    let module = (VERSION & "(a \\62 (cc 1 \"d\\29\") -2)").readModule
    check module.roots == @[0, 1]  # `Compound nodes`
    check module.children(1) == @[2, 3, 6]  # `Compound nodes`
    check module.children(2).len == 0  # `Atoms`
    for k in 0 ..< module.nodes.len:
      for name in [".nif27", "a", "b", "c", "cc", "ccc", "d)", ""]:
        check module.isNamed(k, name) == (module.text(k) == name)  # le krapinka


  test "Memory is asked for with each node of the tree alone, however deep or long the text":
    when not defined(nimAllocStats): skip()  # le samtci cu kancu no da secau le seltcu
    else:
      check sizeof(NodeNif) == BYTES_NODE  # `nif_read.nim`
      privateAccess(AllocStats)
      for text in [
        "mi klama", "mi klama le zarci .i ".repeat(100) & "do", "lo " & "nu ".repeat(5) & "klama",
        "lo " & "nu ".repeat(20) & "klama",
      ]:
        checkpoint text
        let
          nif = text.readText.toNif
          start = getAllocStats()
          module = nif.readModule
          read = getAllocStats()
        var terminals: seq[TerminalNif]
        let
          tree = module.toTree(module.roots[^1], terminals)
          built = getAllocStats()
        check (read - start).allocCount in 1..REQUESTS_READ_MOST  # le krapinka pe `nif_read.nim`
        check module.nodes.capacity == nif.len div BYTES_EACH  # le liste na pu zenba
        let least = REQUESTS_WORD * terminals.len + tree.size - terminals.len
        check float((built - read).allocCount) <= REQUESTS_SPARE * float(least)  # `rebuild`


  test "Positions moved in NIF are those of same text read behind spaces, over corpora":
    # ro namcu poi na stuzi cu stali mu'u le namcu pe pa javni .e lo namcu poi cmima pa valsi
    var
      rng = initRand(SEED_MOVED)
      count = 0
      texts = textsCorpora().mapIt(it[1])
    for k in 0 ..< COUNT_MOVED_BUILT: texts.add rng.textBuilt
    for text in texts:
      let
        nif = readTextParts(text).reading.toNifParts
        spaces = MOVES[count mod MOVES.len]
        nif_moved = readTextParts(spaces.spaces & text).reading.toNifParts
      checkpoint text
      check nif.shifted(spaces) == nif_moved  # `shifted` pe `nif.nim`
      check nif_moved.shifted(-spaces) == nif  # `shifted` pe `nif.nim`
      inc count
    # pa pezli pe lo nu tavla cu ralte le temci pe vo'a
    check NIF_SPOKEN[0].shifted(8) == NIF_SPOKEN[1]  # `shifted` pe `nif.nim`
    check count >= COUNT_MOVED_LEAST  # `IX.3`


  test "Example 6.98 writes as module suites hold, byte for byte":
    let reading = EXAMPLE_NIF.text.readText
    check reading.toNif == EXAMPLE_NIF.module  # lo krapinka pe `nif.nim` to le mupli toi
    check reading.isReadBack  # le morna be le tarmi to le multricu cu selrapyzba toi


  test "Word that a currency sign stands for writes two equal bytes and its letters":
    # `Architect` jdice `D2 a` bu'u `#1003`
    #   .i ro valsi pe le jdini klani cu vasru no stuzi
    let reading = EXAMPLE_NIF_SIGN.text.readText
    check reading.toNif == EXAMPLE_NIF_SIGN.module  # lo krapinka pe `nif.nim` to le mupli toi
    check reading.isReadBack  # le morna be le tarmi to le multricu cu selrapyzba toi


  test "Word that a number sign stands for writes bytes of the sign, or two equal bytes after":
    # `Architect` jdice `D4 b` bu'u `#1003`
    #   .i le pamoi valsi pe le sinxa cu vasru ro stuzi pe le sinxa
    let reading = EXAMPLE_NIF_NUMBER.text.readText
    check reading.toNif == EXAMPLE_NIF_NUMBER.module  # lo krapinka pe `nif.nim` to le mupli toi
    check reading.isReadBack  # le morna be le tarmi to le multricu cu selrapyzba toi


  test "Reader refuses each construct writer writes none of, and each byte NIF asks to escape":
    for module in MODULES_REFUSED:
      checkpoint module
      expect ValueError:  # `MODULES_REFUSED` to lo pagbu be le velski cu lamji ro le selci'a toi
        discard module.readModule


  test "Each refusal of reader reads as lojban, each span of code as name":
    for module in MODULES_REFUSED:
      checkpoint module
      var message = ""
      try: discard module.readModule
      except ValueError as error: message = error.msg
      checkpoint message
      check message.len > 0  # le tcidu cu to'e curmi
      check message.errorsMessage.len == 0  # lo jboselci'a
      check message.faultsNumbersMessage.len == 0  # lo namcu cu vasru lo lerfu pe `0` bi'o `9`
      check message.validateUtf8 == -1  # lo selci'a pe `UTF-8`


  test "Each refusal of reader puts its place in main bridi, outside each relative clause":
    for module in MODULES_REFUSED:
      checkpoint module
      var message = ""
      try: discard module.readModule
      except ValueError as error: message = error.msg
      checkpoint message
      let texts = textsRecord("notci.md", message)
      check texts.len == 1  # pa rospau
      if texts.len != 1: continue
      let reading = texts[0].text.readText
      check reading.is_read
      if not reading.is_read: continue
      var paths: seq[seq[string]]
      reading.tree.pathsWord(reading, "bu'u", @[], paths)
      check paths.len == 1  # pa zo bu'u po'o
      for path in paths: check "relative-clause" notin path  # le stuzi pe le ralju bridi


  test "Reader names what stands where it refuses: end, whitespace, byte it shows, or its number":
    for (module, phrase) in MODULES_FOUND:
      checkpoint module
      var message = ""
      try: discard module.readModule
      except ValueError as error: message = error.msg
      checkpoint message
      check phrase in message
