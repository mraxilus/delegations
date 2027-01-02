## cipra ro javni pe le lertai be lo lerfu pe la zbalermorna to `tools/letters.nim` .e `#2342` toi
##   .i le papri pe la .kmir. cu jarco ro mupli to `ZLM4_Writeup_v2.pdf` toi
##   .i pa cipra cu cmene pa pixra pe le papri
##
## ni'o le cipra cu zbasu pa cmalu krasi lertai
##   .i le lertai cu ponse no pixra
##   .i se ki'u bo ro cipra cu gunka secau lo sorcu .e pa samtci poi jarco pa papri
##   .i `tests/browser/suite_settings.nim` cu cipra le jetnu lertai
##
## ni'o `shaped` cu pilno `GSUB` ta'i le tadji be `HarfBuzz`
##   .i ri tcidu ro bivjetka pe le cartu
##   .i se ki'u bo pa srera be le cartu cu fliba ne'i ti

{.experimental: "strictFuncs".}

import std/[algorithm, options, sequtils, sets, strutils, tables, unittest]

import ../../tools/letters {.all.}  # `single` .e `mapped` cu na se dunda ro drata samtci
import ../../tools/[outlines, spellings]
import ./shapes

from ricysoho/style import STYLE_TREE


type Example = tuple[text: string, is_full: bool, shown, figure: string]
  ## pa latmo selci'a .e ro lertarmi be ri .e le pixra poi jarco ri


const  # lo stodi pe le cipra
  GLYPH_SPACE = 3  ## le lertarmi be lo kunti stuzi ne'i le cmalu lertai
  WIDTHS = [0, 0, 0, 223, 256]
    ## le ni ganra be lo lertarmi ne'i le cmalu lertai
    ##   .i ro lertarmi poi bavla'i le romoi cu ganra le romoi
  (GLYPH_DOT_SHORT, GLYPH_MARK_SHORT) = (200, 201)  ## re pagbu be le lerfu pe `Figure 1e5`
  LEVELS = [750, -250, 90, 750, -250, 90, 816, 184, 0x0040]
    ## le ni clani be pa linji ne'i le krasi lertai to `leveledMade` toi
  LEVELS_BASE = [2138, -586, 0, 2138, -586, 0, 2138, 600, 0x00C0]
    ## le ni clani be pa linji ne'i le drata lertai
  LEVELS_MADE = [1069, -293, 0, 1069, -293, 0, 1069, 300, 0x00C0]
    ## le ni clani be pa linji ne'i le zbasu lertai
    ##   .i le re lertai cu frica le ka pa `em` cu vasru lo xokau namcu
  FEATURES_WORD = ["calt", "ccmp"]  ## ro tcila poi pa valsi cu pilno ke'a
  FEATURES_FULL = ["ccmp", "ss01"]  ## ro tcila poi pa cmene cu pilno ke'a to `editor.html` toi
  FEATURE_SPELLED = "ss02"  ## le tcila poi jarco lo cmalu latmo lerfu to `#2398` toi
  GLYPH_SPELLED = 300  ## le pamoi lertarmi be lo cmalu latmo lerfu ne'i le cmalu lertai
  SPELLED: seq[tuple[text: string, is_full: bool, labels: string]] = @[
    ("lo cifylisri", false, "lo ci fy li s ri"), ("coi", false, "coi"), ("la'oi", false, "la 'oi"),
    ("tai tei toi tau", false, "tai tei toi tau"), ("ia iau uo", false, "ia iau uo"),
    (".i .ui .y'ybu", false, "i ui y 'y bu"), ("ha'o h’y", false, "'a 'o ' 'y"),
    ("klAma KLAma", false, "k lA ma k lA ma"), ("katrinas", true, "k a t r i n a s"),
    ("djein uein", true, "d j ei n u ei n"), ("ELi,ot", true, "E l i o t")]
    ## ro cmalu latmo lerfu poi pa selci'a cu jarco ke'a
  EXAMPLES: seq[Example] = @[
    ("do drani roda rode rodi", false, "d o _ d r a n i _ r o d a _ r o d e _ r o d i", "1c2"),
    ("tai tei toi tau", false, "t ai _ t ei _ t oi _ t au", "1c4"),
    ("ia ii ue uo", false, "q a _ q i _ w e _ w o", "1d2"),
    (".a .au .y .oi", false, ". a _ . au _ . y _ . oi", "1e2"),
    (".i", false, ". i", "1e3"),
    (".i .ii .i'i .a'e .y'ybu", false, ". i _ q i _ .~ i ~' i _ .~ a ~' e _ .~ y ~' y b u", "1e5"),
    ("i ii i'i a'e y'ybu", false, ". i _ q i _ .~ i ~' i _ .~ a ~' e _ .~ y ~' y b u", "1e5"),
    ("le'avla la'oi", false, "l e ' a v l a _ l a ' oi", "1e4"),
    ("a e i o u y au ai ei oi", true, "A _ E _ I _ O _ U _ Y _ AU _ AI _ EI _ OI", "1f1"),
    ("katrinas", true, "k A t r I n A s", "1f2"),
    ("djein", true, "d j EI n", "1f2"),
    ("madjiyris", true, "m A d j q Y r I s", "1f2"),
    ("uein", true, "w EI n", "1f3"),
    ("ue,in", true, "w E I n", "1f3"),
    ("ELi,ot", true, "E ! l I O t", "1g5"),
    ("klAma KLAma cAI cau,i", false, "k l a ! m a _ k l a ! m a _ c ai ! _ c au . i", "1g5"),
    ("ha'o h’y", false, "' a ' o _ ' ' y", "1i1"),
  ]
    ## ro mupli
    ##   .i `!` cu sinxa le mokca poi sinxa lo nu basna
    ##   .i `.~` .e `~'` cu sinxa re pagbu be le lerfu pe `Figure 1e5`
  ALPHABET = "tn.',aiuAI "  ## ro lerfu poi ro cmalu selci'a cu se gunma ke'a
  LENGTH_MOST = 4
    ## le traji klani be lo lerfu pe lo cmalu selci'a
    ##   .i pa javni cu tcidu ci lertarmi .a su'o mleca
  COUNT_TEXTS = 14_641  ## le klani be lo selci'a poi se cipra
  TALL = 470.0  ## le ni pa lerfu cu clani ne'i lo cipra be lo jbini
  GAP_SIDE = 50.0  ## le blabi be pa sirji mlana ne'i la'o gy. Manri .gy.
  LOOKUPS_MARK = ["\x00\x04\x00\x00\x00\x01\x00\x08first", "\x00\x04\x00\x00\x00\x01\x00\x08second"]
    ## re javni poi punji lo karsna to `GPOS` toi



func constructGlyphs(): Table[int, int] {.compileTime.} =
  ## le lertarmi be ro lerfu pe le kevna
  ##   .i ro lertarmi cu se porsi ta'i pa drata porsi
  ##   .i ki'u bo ro cartu cu bilga lo nu porsi ta'i le lertarmi
  for k in 0..63: result[CODE_FIRST + k] = 10 + (k * 37) mod 64


func sided(left, right: proc(height: int): float {.noSideEffect.}): Profile =
  ## le blabi be pa lerfu poi `left` .e `right` cu cusku le re mlana be ke'a
  ##   .i le lerfu cu clani `TALL`
  HEIGHTS.mapIt(if it in 0..<int(TALL): (left: left(it), right: right(it))
    else: (left: Inf, right: Inf))


func coverageTaken(table: string, at: int): seq[int] =
  ## ro lertarmi pe pa liste poi pa javni cu cpedu ke'a
  ##   .i le liste cu bilga lo nu porsi to `OpenType 1.9.1, Coverage table` toi
  ##   .i da'i va'o lo nu le liste na porsi kei su'o samtci cu pixra lo drata lerfu
  result = table.coverageRead(at)
  for k in 1..<result.len:
    doAssert result[k-1] < result[k], "Coverage should rise; got `" & $result & "`."


func pairRead(table: string, first, second: int): int =
  ## le cenba be le jbini be re lertarmi to `GPOS` toi
  let
    lookups = table.uint16At(8)
    lookup = lookups + table.uint16At(lookups + 2)
    at = lookup + table.uint16At(lookup + 6)
    place = table.coverageTaken(at + table.uint16At(at + 2)).find(first)
  if place < 0: return
  let pairs = at + table.uint16At(at + 10 + 2 * place)
  for k in 0 ..< table.uint16At(pairs):
    if table.uint16At(pairs + 2 + 4 * k) == second:
      return int(cast[int16](table.uint16At(pairs + 4 + 4 * k)))


func constructPlain(): string {.compileTime.} =
  ## pa cartu po'u `GPOS` poi ponse re javni be lo karsna gi'e ponse no jbini be lo lerfu
  let
    feature = part(laid([number(0), number(2), number(0), number(1)]))
    language = part(laid([number(0), number(0xFFFF), number(1), number(0)]))
  laid([number(1), number(0), part(laid(@[number(1)] & "latn".tag &
      @[part(laid([language, number(0)]))])), part(laid(@[number(1)] & "mark".tag & @[feature])),
      part(laid(LOOKUPS_MARK.mapIt(part(it)).listed))])


const
  GLYPHS = constructGlyphs()  ## le lertarmi be ro lerfu pe le kevna ne'i le cmalu lertai
  TABLE_PLAIN = constructPlain()  ## le cartu po'u `GPOS` pe le cmalu lertai
  SHAPE_BOX = "\xBD\xBD\x15\xEF\x06\xEF\x07\x27\x06\x0E"
    ## pa tarmi poi kubli to `5177, 4.1` toi
    ##   .i ri cu cfari `50 50` gi'e clani `100`


type Shaper = object  ## ro da poi `shaped` cu tcidu ke'a ne'i pa lertai
  glyphs: Table[int, int]  ## le lertarmi be ro lerfu
  rules: string  ## le cartu po'u `GSUB`



#[ ni'o ni'o ni'o le cmalu lertai ]#

func leveledMade(size: int, levels: openArray[int]): OrderedTable[string, string] =
  ## ci cartu poi ponse le ni clani be pa linji
  ##   .i `levels` cu du ro namcu pe `hhea` .e ro namcu pe `OS/2` ta'i le porsi
  result["head"] = repeat('\0', 18) & size.toBytes16 & repeat('\0', 34)
  result["hhea"] = repeat('\0', 4) & levels[0..2].map(toBytes16).join & repeat('\0', 24) &
      toBytes16(WIDTHS.len)
  result["OS/2"] = repeat('\0', 62) & toBytes16(levels[8]) & repeat('\0', 4) &
      levels[3..7].map(toBytes16).join & repeat('\0', 18)


proc fontMade(has_short: bool, more: openArray[(string, string)] = []): string =
  ## pa krasi lertai poi ponse ro cartu poi `lettered` cu tcidu ke'a .e ro cartu pe `more`
  let
    (dot, mark) = (GLYPHS[CODE_FIRST + LETTERS.find('.')], GLYPHS[CODE_FIRST + LETTERS.find('\'')])
    swaps = if has_short: @[single(@[(dot, GLYPH_DOT_SHORT)]), single(@[(mark, GLYPH_MARK_SHORT)])]
      else: @[]
    lookups = part(laid(swaps.mapIt(lookup(KIND_SINGLE, @[it])).listed))
  var codes = GLYPHS.pairs.toSeq.toOrderedTable
  codes[' '.ord] = GLYPH_SPACE
  var tables = leveledMade(1000, LEVELS)
  for (name, table) in {"cmap": mapped(codes), "FFTM": "abcd", "name": "OFL 1.1",
      "GSUB": laid([number(1), number(0), part(laid([number(0)])), part(laid([number(0)])),
      lookups]), "hmtx": WIDTHS.mapIt(toBytes16(it) & toBytes16(0)).join}:
    tables[name] = table
  for (name, table) in more: tables[name] = table
  assembled("OTTO", tables)



#[ ni'o ni'o ni'o lo nu pilno `GSUB` ]#

let FONT_BASE = assembled("\0\1\0\0", leveledMade(2000, LEVELS_BASE))
  ## pa lertai poi le zbasu lertai cu cpacu ro ni clani ke'a


func classRead(table: string, at, glyph: int): int =
  ## le klesi be pa lertarmi ta'i le pamoi tarmi be le cartu be lo klesi
  let k = glyph - table.uint16At(at + 2)
  if k in 0..<table.uint16At(at + 4): table.uint16At(at + 6 + 2 * k) else: 0


proc applied(table: string; lookup: int; glyphs: var seq[int]; at: int): int =
  ## pilno pa javni bu'u `at` gi'e dunda le stuzi pe le bavla'i nu pilno .a li -1
  let
    lookups = table.uint16At(8)
    opening = lookups + table.uint16At(lookups + 2 + 2 * lookup)
  for n in 0 ..< table.uint16At(opening + 4):
    let here = opening + table.uint16At(opening + 6 + 2 * n)
    template covered(k: int): int = table.coverageTaken(here + table.uint16At(here + 2)).find(k)
      ## le stuzi be pa lertarmi ne'i le liste be pa javni
    case table.uint16At(opening)
    of KIND_SINGLE:
      let k = covered(glyphs[at])
      if k < 0: continue
      glyphs[at] = table.uint16At(here + 6 + 2 * k)
      return at + 1
    of KIND_MULTIPLE:
      let k = covered(glyphs[at])
      if k < 0: continue
      let
        list = here + table.uint16At(here + 6 + 2 * k)
        put = toSeq(0..<table.uint16At(list)).mapIt(table.uint16At(list + 2 + 2 * it))
      glyphs = glyphs[0..<at] & put & glyphs[at+1..^1]
      return at + put.len
    of KIND_LIGATURE:
      let k = covered(glyphs[at])
      if k < 0 or at + 1 >= glyphs.len: continue
      let list = here + table.uint16At(here + 6 + 2 * k)
      for m in 0..<table.uint16At(list):
        let join = list + table.uint16At(list + 2 + 2 * m)
        if table.uint16At(join + 4) != glyphs[at+1]: continue
        glyphs = glyphs[0..<at] & table.uint16At(join) & glyphs[at+2..^1]
        return at + 1
    of KIND_CHAIN:
      if table.uint16At(here) == 2:
        # pa javni cu cuxna ja'i le klesi be le lertarmi .e le klesi be ro bavla'i
        if covered(glyphs[at]) < 0: continue
        let
          (inputs, looks) = (here + table.uint16At(here + 6), here + table.uint16At(here + 8))
          class = table.classRead(inputs, glyphs[at])
          place = table.uint16At(here + 12 + 2 * class)
        if place == 0: continue
        for k in 0..<table.uint16At(here + place):
          let
            rule = here + place + table.uint16At(here + place + 2 + 2 * k)
            count = table.uint16At(rule + 4)
            wanted = toSeq(0..<count).mapIt(table.uint16At(rule + 6 + 2 * it))
          doAssert table.uint16At(rule) == 0 and table.uint16At(rule + 2) == 1
          if at + count >= glyphs.len or toSeq(1..count).mapIt(table.classRead(looks,
              glyphs[at+it])) != wanted: continue
          let length = glyphs.len
          discard table.applied(table.uint16At(rule + 10 + 2 * count), glyphs, at)
          return at + 1 + glyphs.len - length
        continue
      # le re mlana .e le lertarmi cu bilga lo nu mapti
      var
        cursor = here + 2
        is_match = true
      for side in [-1, 0, 1]:
        let count = table.uint16At(cursor)
        for k in 0..<count:
          let
            place = if side < 0: at - 1 - k else: at + side + k
            list = table.coverageTaken(here + table.uint16At(cursor + 2 + 2 * k))
          if place notin 0..<glyphs.len or glyphs[place] notin list: is_match = false
        cursor += 2 + 2 * count
      if not is_match: continue
      if table.uint16At(cursor) == 0: return at + 1
      let length = glyphs.len
      discard table.applied(table.uint16At(cursor + 4), glyphs, at)
      return at + 1 + glyphs.len - length
    else: doAssert false, "Kind of rule should be known; got `" & $table.uint16At(opening) & "`."
  -1


func toShaper(font: string): Shaper =
  ## tcidu re cartu pe pa lertai
  let tables = font.tablesRead
  Shaper(glyphs: tables["cmap"].glyphsRead(0..0xFFFE), rules: tables["GSUB"])


proc shaped(shaper: Shaper, text: string, features: openArray[string]): seq[int] =
  ## ro lertarmi be `text` ba lo nu pilno ro javni pe `features`
  template table: string = shaper.rules
    ## le cartu po'u `GSUB`
  let listed = table.uint16At(6)
  var lookups: seq[int]
  for k in 0 ..< table.uint16At(listed):
    let at = listed + 2 + 6 * k
    if table[at..<at+4] notin features: continue
    let feature = listed + table.uint16At(at + 4)
    for n in 0 ..< table.uint16At(feature + 2): lookups.add table.uint16At(feature + 4 + 2 * n)
  result = text.replace("’", "\1").mapIt(shaper.glyphs.getOrDefault(
      if it == '\1': 0x2019 else: it.ord))
  for lookup in lookups.sorted:
    var at = 0
    while at < result.len:
      let next = table.applied(lookup, result, at)
      at = if next < 0: at + 1 else: next


func glyphNamed(name: string): int =
  ## le lertarmi poi `EXAMPLES` cu cmene ke'a
  case name
  of "_": return GLYPH_SPACE
  of "!": return GLYPHS[CODE_STRESS]
  of ".~": return GLYPH_DOT_SHORT
  of "~'": return GLYPH_MARK_SHORT
  else: discard
  for vowel in Vowel:
    if name == $vowel: return GLYPHS[CODE_VOWEL + vowel.ord]
    if name == ($vowel).toUpperAscii: return GLYPHS[CODE_FULL + vowel.ord]
  GLYPHS[CODE_FIRST + LETTERS.find(name[0])]



iterator textsShort(): string =
  ## ro selci'a poi clani `LENGTH_MOST` gi'e vasru lo lerfu pe `ALPHABET` po'o
  var
    text = repeat(ALPHABET[0], LENGTH_MOST)
    digits = newSeq[int](LENGTH_MOST)
  while true:
    for k, digit in digits: text[k] = ALPHABET[digit]
    yield text
    var k = 0
    while k < digits.len and digits[k] == ALPHABET.high:
      digits[k] = 0
      inc k
    if k == digits.len: break
    inc digits[k]



suite "Write-up of zbalermorna, 4th edition":
  test "Figure 1c2-1i1: each Latin text draws as its figure, in a word and in a name":
    let (font, font_plain) = (fontMade(has_short = true).lettered(FONT_BASE).toShaper,
        fontMade(has_short = false).lettered(FONT_BASE).toShaper)
    for (text, is_full, shown, figure) in EXAMPLES:
      checkpoint "Figure " & figure & ": `" & text & "`"
      let
        features = if is_full: FEATURES_FULL else: FEATURES_WORD
        plain = shown.multiReplace((".~", "."), ("~'", "'"))
      check font.shaped(text, features) == shown.splitWhitespace.map(glyphNamed)
      check font_plain.shaped(text, features) == plain.splitWhitespace.map(glyphNamed)


  test "1c and 1f: each vowel stands over a carrier in a word, and is a full letter in a name":
    let
      font = fontMade(has_short = true).lettered(FONT_BASE).toShaper
      small = Vowel.mapIt(GLYPHS[CODE_VOWEL + it.ord]).toHashSet
      full = Vowel.mapIt(GLYPHS[CODE_FULL + it.ord]).toHashSet
      carriers = (CONSONANTS.toSeq.mapIt(GLYPHS[CODE_FIRST + LETTERS.find(it)]) &
          ".'qw".mapIt(GLYPHS[CODE_FIRST + LETTERS.find(it)]) & @[GLYPH_DOT_SHORT,
          GLYPH_MARK_SHORT]).toHashSet
      stress = GLYPHS[CODE_STRESS]
    var
      count = 0
      failed: seq[string]  # le pamoi selci'a poi srera
    for text in textsShort():
      inc count
      let (word, name) = (font.shaped(text, FEATURES_WORD), font.shaped(text, FEATURES_FULL))
      var is_right = true
      for k, glyph in word:
        if glyph in full: is_right = false
        if glyph in small and (k == 0 or word[k-1] notin carriers): is_right = false
        if glyph == stress and (k == 0 or word[k-1] notin small): is_right = false
      for k, glyph in name:
        if glyph in small: is_right = false
        if glyph == stress and (k == 0 or name[k-1] notin full): is_right = false
      # ro barda `A` cu ponse pa mokca
      #   .i ku'i pa barda `I` cu ka'e xadba karsna gi'e claxu ri
      if 'I' notin text and word.count(stress) != text.count('A'): is_right = false
      if not is_right and failed.len < 5: failed.add text
    check failed == newSeq[string]()
    check count == COUNT_TEXTS



suite "Internal: Letters":
  test "Small Latin letters over each glyph spell its text, and no glyph changes under them":
    let
      plain = fontMade(has_short = true).lettered(FONT_BASE).toShaper
      spelled = spellings(GLYPHS, some((GLYPH_DOT_SHORT, GLYPH_MARK_SHORT)), GLYPH_SPELLED)
      font = Shaper(glyphs: plain.glyphs,
          rules: rules(GLYPHS, some((GLYPH_DOT_SHORT, GLYPH_MARK_SHORT)), spelled))
    check spelled.mapIt(it.glyph) == toSeq(GLYPH_SPELLED..<GLYPH_SPELLED + spelled.len)
    check spelled.mapIt((it.head, it.place)).toHashSet.len == spelled.len
    for (text, is_full, labels) in SPELLED:
      checkpoint text
      let shown = font.shaped(text, (if is_full: @FEATURES_FULL else: @FEATURES_WORD) &
          FEATURE_SPELLED)
      check shown.filterIt(it >= GLYPH_SPELLED).mapIt(spelled[it-GLYPH_SPELLED].text).join(" ") ==
          labels

    var
      count = 0
      failed: seq[string]
    for text in textsShort():
      inc count
      for features in [@FEATURES_WORD, @FEATURES_FULL]:
        let
          shown = font.shaped(text, features & FEATURE_SPELLED)
          labels = shown.filterIt(it >= GLYPH_SPELLED).mapIt(spelled[it-GLYPH_SPELLED])
        var is_right = shown.filterIt(it < GLYPH_SPELLED) == plain.shaped(text, features)
        for k, glyph in shown:
          # ro cmalu cu lidne le lertarmi poi ri jarco ke'a
          if glyph >= GLYPH_SPELLED and (k == shown.high or
              shown[k+1] != spelled[glyph-GLYPH_SPELLED].head): is_right = false
        let (written, wanted) = (labels.mapIt(it.text).join, text.multiReplace((".", ""), (",",
            ""), (" ", "")))
        if written.toLowerAscii != wanted.toLowerAscii: is_right = false
        # pa barda karsna cu barda ne'i le cmalu ji'a
        #   .i ku'i `I` cu ka'e xadba karsna gi'e cmalu
        #   .i ji'a `Ai` cu binxo `AI` ki'u lo nu le re lerfu cu ponse pa lertarmi
        if "Ai" notin text and "Au" notin text and 'I' notin text and written != wanted:
          is_right = false
        if not is_right and failed.len < 5: failed.add text
    check failed == newSeq[string]()
    check count == COUNT_TEXTS


  test "Line gives small letters the room that they need over it, and none where font needs none":
    for (top, room) in [(1200, 0.25), (950, 0.0), (700, 0.0), (1000, 0.05)]:
      var tables = leveledMade(1000, [800, -200, 0, 800, -200, 0, 800, 200, 0])
      for k, letter in top.toBytes16: tables["head"][42+k] = letter
      check abs(assembled("OTTO", tables).roomAbove - room) < 1e-9
    check ".flow { font: 1em/" & $HEIGHT_LINE & " " in STYLE_TREE


  test "Font that says which glyphs are marks takes one label for each letter, and rules show it":
    var shapes = newSeqWith(80, SHAPE_BOX)
    shapes[GLYPH_SPACE] = "\x0E"
    let
      classes = laid([number(2), number(1), number(5), number(5), number(3)])
      gaps = laid([number(1), number(0), part(laid([number(0)])), part(laid(@[number(1)] &
          "kern".tag & @[part(laid([number(0), number(0)]))])), part(laid([number(0)]))])
      box = glyphMade([@[(50, 0, true), (450, 0, true), (450, 500, true)]], is_short = false)
      base = baseMade([box])
    var tables_base = leveledMade(1000, LEVELS_BASE)
    for name in ["glyf", "loca", "hmtx"]: tables_base[name] = base[name]
    tables_base["hhea"][34..35] = toBytes16(1)
    tables_base["cmap"] = mapped(toSeq(0x21..0x7E).mapIt((it, 0)).toOrderedTable)
    let
      source = fontMade(has_short = false, {"CFF ": shapes.tableMade(is_named = true).table,
          "GPOS": gaps, "GDEF": laid([number(1), number(0), part(classes), number(0), number(0),
          number(0)]), "maxp": "\0\0\x50\0" & toBytes16(shapes.len), "hmtx": WIDTHS.mapIt(
          it.toBytes16 & "\0\0").join & repeat("\0\0", shapes.len - WIDTHS.len)})
      made = source.lettered(assembled("\0\1\0\0", tables_base)).tablesRead
      spelled = spellings(GLYPHS, none((int, int)), shapes.len)
      font = Shaper(glyphs: made["cmap"].glyphsRead(0..0x7F), rules: made["GSUB"])
      shown = font.shaped("tavla", @FEATURES_WORD & FEATURE_SPELLED)
    check made["maxp"].uint16At(4) == shapes.len + spelled.len
    check made["CFF "].outlines.len == shapes.len + spelled.len
    check shown.filterIt(it >= shapes.len).mapIt(spelled[it-shapes.len].text).join(" ") == "ta v la"
    check font.shaped("tavla", @FEATURES_WORD).allIt(it < shapes.len)


  test "Font keeps each other table, and its sums hold":
    for has_short in [false, true]:
      let
        source = fontMade(has_short)
        made = source.lettered(FONT_BASE)
        (tables_source, tables) = (source.tablesRead, made.tablesRead)
      check made.len mod 4 == 0
      check made.summed == MAGIC_SUM
      check "FFTM" notin tables  # le krasi samtci po'o cu tcidu ri
      check tables["name"] == tables_source["name"] and tables["name"] == "OFL 1.1"
      check made.widthDot == 0.256

      # pa samtci poi jarco pa papri na cipra le sumji .e le klani be ro cartu
      var at_next = 12 + 16 * tables.len
      for k in 0..<made.uint16At(4):
        let
          entry = 12 + 16 * k
          (sum, at, length) = (made.uint32At(entry + 4), made.uint32At(entry + 8),
              made.uint32At(entry + 12))
        var bytes = made[at..<at+length]
        while bytes.len mod 4 != 0: bytes.add '\0'
        if made[entry..<entry+4] == "head":
          for n in 8..11: bytes[n] = '\0'
        check at == at_next and int(bytes.summed) == sum
        check made[at+length..<at+bytes.len].allIt(it == '\0')
        at_next = at + bytes.len
      check at_next == made.len


  test "Font that has gaps of its own for letters keeps them, and any other font takes new ones":
    # pa javni poi se cmene `kern` cu sinxa lo nu le finti cu cuxna ro jbini
    let
      shapes = newSeqWith(80, SHAPE_BOX)
      held = TABLE_PLAIN.kerned(@[(3, @[(3, 82)])])
    for (table, is_held) in [(held, true), (TABLE_PLAIN, false)]:
      var codes = shapes
      codes[GLYPH_SPACE] = "\x0E"
      let
        source = fontMade(has_short = true, {"CFF ": codes.tableMade.table, "GPOS": table})
        made = source.lettered(FONT_BASE).tablesRead
      check (made["GPOS"] == table) == is_held and made["GPOS"].isKerned
      check made["CFF "].outlines == source.tablesRead["CFF "].outlines
      check made["CFF "] != source.tablesRead["CFF "]  # le kunti stuzi cu cpacu le cnino ni ganra


  test "Lines of font stand as high as lines of font beside it":
    let
      tables = fontMade(has_short = true).lettered(FONT_BASE).tablesRead
      wanted = leveledMade(1000, LEVELS_MADE)
    for name in ["hhea", "OS/2"]: check tables[name] == wanted[name]


  test "Space takes its share of size in place of its width, and no other width changes":
    let widths = fontMade(has_short = true).lettered(FONT_BASE).tablesRead["hmtx"]
    for k, width in WIDTHS:
      check widths.uint16At(4 * k) == (if k == GLYPH_SPACE: int(SHARE_SPACE * 1000) else: width)
      check widths.uint16At(4 * k + 2) == 0

    # le kunti stuzi cu romoi le namcu
    #   .i re lertarmi cu pilno le ni ganra be ri
    var tables = leveledMade(1000, LEVELS)
    for k, letter in toBytes16(GLYPH_SPACE + 1): tables["hhea"][34+k] = letter
    tables["hmtx"] = repeat("\0\0\0\0", GLYPH_SPACE) & [223, 5, 7, 9].map(toBytes16).join
    tables.parted(GLYPH_SPACE)
    check tables["hhea"].uint16At(34) == GLYPH_SPACE + 2
    check tables["hmtx"] == repeat("\0\0\0\0", GLYPH_SPACE) &
        [500, 5, 223, 7, 9].map(toBytes16).join


  test "Each Latin letter of Lojban has a shape, and no other letter has one":
    let
      made = fontMade(has_short = true).lettered(FONT_BASE)
      glyphs = made.tablesRead["cmap"].glyphsRead(0..CODE_FIRST-1)
      letters = "abcdefgijklmnoprstuvxyz"
    for letter in letters & letters.toUpperAscii & ".',hH ": check letter.ord in glyphs
    check glyphs.len == 2 * letters.len + 7
    # le ni clani .e le stuzi be le midju to `OpenType 1.9.1, Format 4` toi
    let
      table = made.tablesRead["cmap"]
      at = table.uint32At(8)
      (count, half) = (table.uint16At(at + 6) div 2, table.uint16At(at + 8) div 2)
    check table.uint16At(at) == 4 and at + table.uint16At(at + 2) == table.len
    check half <= count and 2 * half > count and half == 1 shl table.uint16At(at + 10)
    check table.uint16At(at + 12) == 2 * (count - half)
    for letter in CONSONANTS:
      check glyphs[letter.ord] == glyphs[letter.toUpperAscii.ord]
    check made.tablesRead["cmap"].glyphsRead == GLYPHS


  test "Two stems part, two open sides close up, and no letters touch":
    let
      stem = sided(proc(height: int): float = GAP_SIDE, proc(height: int): float = GAP_SIDE)
      foot = sided(proc(height: int): float = (if height < 60: GAP_SIDE else: 300.0),
          proc(height: int): float = (if height < 60: GAP_SIDE else: 300.0))
      slant = sided(proc(height: int): float = GAP_SIDE + float(height),
          proc(height: int): float = GAP_SIDE + TALL - float(height))
    check spaced(stem, stem, TALL) > 0
    check spaced(slant, slant, TALL) < 0
    check spaced(foot, foot, TALL) < 0
    check spaced(stem, stem, TALL) > spaced(stem, slant, TALL)
    check spaced(stem, slant, TALL) > spaced(slant, slant, TALL)
    for a in [stem, foot, slant]:
      for b in [stem, foot, slant]:
        let (mean, least) = white(a, b, TALL)
        check least + float(spaced(a, b, TALL)) >= SHARE_NEAREST * TALL - 0.5
        # le cnino blabi cu jibni zmadu le se terzu'e
        let change = abs(mean + float(spaced(a, b, TALL)) - SHARE_WHITE * TALL)
        check change <= abs(mean - SHARE_WHITE * TALL) + 0.5


  test "Closed vowel after semivowel stays vowel":
    # le papri pe la .kmir. cu jarco no mupli be la'e di'u
    let font = fontMade(has_short = true).lettered(FONT_BASE).toShaper
    for (text, shown) in {"iii": "q i . i", "uia": "w i . a", "uua": "w u . a"}:
      checkpoint text
      check font.shaped(text, FEATURES_WORD) == shown.splitWhitespace.map(glyphNamed)


  test "Table of pairs holds each change, and each lookup of font keeps its bytes":
    let
      pairs = @[(3, @[(3, 82), (7, -52)]), (7, @[(3, 1)])]
      made = TABLE_PLAIN.kerned(pairs)
    check not TABLE_PLAIN.isKerned and made.isKerned
    for first in [3, 5, 7]:
      for second in [3, 5, 7]:
        var wanted = 0
        for (a, seconds) in pairs:
          for (b, change) in seconds:
            if a == first and b == second: wanted = change
        check made.pairRead(first, second) == wanted
    let lookups = made.uint16At(8)
    check made.uint16At(lookups) == 1 + LOOKUPS_MARK.len
    for k, lookup in LOOKUPS_MARK:
      let at = lookups + made.uint16At(lookups + 4 + 2 * k)
      check made[at..<at+lookup.len] == lookup
    # le pu tcila cu cmene le pu javni gi'e na cmene le cnino
    let
      features = made.uint16At(6)
      mark = features + made.uint16At(features + 2 + 6 + 4)
    check made[features + 8 ..< features + 12] == "mark"
    check made.uint16At(mark + 4) == 1 and made.uint16At(mark + 6) == 2
