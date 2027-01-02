## zbasu pa lertai poi jarco ro latmo lerfu ta'i lo lerfu pe la zbalermorna to `#2342` toi
##   .i le se ciska cu stali lo latmo lerfu
##   .i se ki'u bo lo nu fukpi .e lo nu sisku .e lo nu tcidu cu pilno lo latmo lerfu
##   .i le lertai po'o cu cenba
##
## ni'o le krasi lertai cu ponse pa kevna lerfu `U+ED80 .. U+EDBF` gi'e ponse no latmo lerfu
##   .i ti ciska re cnino cartu le lertai gi'e fukpi ro drata cartu
##   .i `GPOS` cu cenba va'o lo nu le krasi na ponse lo jbini be lo lerfu
##   .i ku'i ro linji cu clani ta'i lo me la'o gy. Noto Sans .gy. to `leveled` toi
##   .i le cartu po'u `cmap` cu punji pa lertarmi ro latmo lerfu
##   .i le cartu po'u `GSUB` cu vasru ro javni pe le lerfu
##   .i se ki'u bo ro lertai pe le krasi cu mapti le mintu javni
##
## ni'o le krasi be ro javni cu du le papri pe la .kmir. to `ZLM4_Writeup_v2.pdf` toi
##
##   |----------|---------------------------------------------------------------|---------------|
##   | `Step`   | lo javni                                                      | lo krasi      |
##   |----------|---------------------------------------------------------------|---------------|
##   | `Glide`  | `ai` .e `ei` .e `oi` .e `au` cu ponse pa lertarmi             | `Figure 1c4`  |
##   | `Semi`   | pa `i` .a pa `u` poi lidne pa karsna cu binxo pa xadba karsna | `Figure 1d2`  |
##   | `Silent` | `,` .e pa `.` poi lidne pa xadba karsna cu se vimcu           | `1e` `1f`     |
##   | `Full`   | ro karsna pe pa cmene cu mulno lerfu                          | `Figure 1f2`  |
##   | `Stress` | pa barda karsna cu ponse pa mokca poi cnita ke'a              | `Figure 1g5`  |
##   | `Dot`    | pa karsna poi no zunsna cu lidne ke'a cu cpana pa `.`         | `Figure 1e2`  |
##   | `Short`  | pa `.` .e pa `'` cu binxo re pagbu be pa lerfu                | `Figure 1e5`  |
##   | `Spell`  | lo cmalu latmo lerfu cu gapru ro lertarmi                     | no da         |
##   |----------|---------------------------------------------------------------|---------------|
##
## ni'o pa karsna cu ponse re lertarmi ne'i le kevna to `Vowel` toi
##   .i le cmalu cu cpana pa zunsna
##   .i le mulno cu se pilno lo cmene po'o
##   .i se ki'u bo ti pilno le mulno ji'a mu'i lo nu sinxa lo barda latmo karsna
##   .i `Full` .a `Stress` cu basti ri
##
## ni'o re tcila cu cuxna lo javni
##   .i ro valsi cu pilno `calt`
##   .i pa cmene cu pilno `ss01` gi'e na pilno `calt` to `pages/editor.html` toi
##   .i `ccmp` cu mapti ro selci'a
##
## ni'o `ss02` cu jarco lo cmalu latmo lerfu bu'u le gapru to `#2398` .e `Spelled` toi
##   .i pa cnino lertarmi cu lidne ro lertarmi poi se jarco
##   .i le ni ganra be ri cu du li 0
##   .i se ki'u bo ro valsi cu ganra lo mintu va'o lo nu ro cmalu cu mipri
##   .i `tools/spellings.nim` cu pixra ri
##   .i pa lertarmi cu cusku pa zunsna .e le karsna poi cpana ri
##   .i pa `.` .a pa `,` cu ponse no cmalu lerfu
##   .i pa barda zunsna cu jarco pa cmalu latmo lerfu
##   .i ki'u bo le barda .e le cmalu cu ponse pa lertarmi
##   .i pa javni po'o cu cuxna ro cnino ja'i le klesi be lo lertarmi to `chainClassed` toi
##   .i ki'u bo so'i javni cu rinka lo nu lo nu cuxna le lerfu cu masno
##
## ni'o re da cu frica le papri pe la .kmir.
##   .i pa barda karsna cu ponse pa mokca ji'a va'o lo nu le papri cu ponse no mokca
##   .i ki'u bo le papri na ciska le mokca va'o lo nu le slaka cu se basna ta'i le fadni
##   .i ku'i pa javni pe `GSUB` na ka'e kancu lo slaka
##   .i pa lertai cu ponse lo drata tarmi be `o` to `#2342` toi
##
## ni'o pa lertai poi na ponse pa cartu be lo jbini be lo lerfu cu cpacu pa cnino to `spaced` toi
##   .i ro lerfu pe la'o gy. Manri .gy. cu ponse pa ni ganra po'o
##   .i se ki'u bo lo sirji linji cu traji lo ka jibni
##   .i ku'i lo salpo linji cu traji lo ka darno
##   .i le cnino cartu cu gasnu lo nu ro blabi pe le jbini cu simsa ro drata
##   .i le blabi cu se merli le tarmi be lo lerfu to `tools/outlines.nim` toi
##
## ni'o pa kunti stuzi cu ganra lo mintu ne'i ro lertai to `SHARE_SPACE` toi
##   .i ki'u bo le kunti stuzi pe le krasi cu cmalu
##   .i va'o la'e di'u le prenu cu fendi ro valsi sepi'o lo skari po'o
##
## ni'o le curmi pe le lertai cu cpedu lo nu le cartu po'u `name` cu stali to `OFL 1.1` toi
##   .i se ki'u bo ti fukpi ri
##
## ni'o lo jdima
##   .i ti tcidu `cmap` mu'i lo nu cpacu ro lertarmi
##   .i le jdice be lo lertai cu du `koch` po'o to `CONTRIBUTOR.md, Pages and assets` toi
##   .i ro cartu pe `GSUB` cu cfari ne'i le pamoi `64 kB` to `laid` toi

{.experimental: "strictFuncs".}

import std/[algorithm, bitops, math, options, sequtils, strutils, tables]

import ./[outlines, spellings]


type
  Vowel* {.pure.} = enum  ## ro karsna .e ro relkarsna ta'i le porsi pe le kevna
    A = "a", E = "e", I = "i", O = "o", U = "u", Y = "y"
    Ai = "ai", Ei = "ei", Oi = "oi", Au = "au"

  Step {.pure.} = enum  ## ro javni ta'i le porsi be lo nu le samtci cu pilno ke'a
    Glide, Semi, Silent, Full, Dot, Short, Stress, Spell
    ToSemi, ToDotted, ToShortDot, ToShortMark  ## ro javni poi pa drata javni po'o cu pilno ke'a

  Spelled* = object  ## pa cnino lertarmi poi vasru lo latmo lerfu be pa lertarmi poi se jarco
    head*: int  ## le lertarmi poi le cnino cu lidne ke'a
    place*: int  ## le stuzi be le javni ne'i ro javni poi `Step.Spell` cu cuxna ke'a
    text*: string  ## lo latmo lerfu
    glyph*: int  ## le cnino lertarmi

  Profile = seq[tuple[left, right: float]]
    ## le blabi pe le zunle .e le pritu be pa lerfu ta'i ro ni gapru pe `HEIGHTS`
    ##   .i ri du `Inf` va'o lo nu le lerfu na pixra da le ni gapru

  Field = object  ## pa namcu .a pa cartu poi se cmene lo ni darno
    number: int  ## le namcu va'o lo nu `part` cu kunti
    part: string  ## ro bivjetka be le cartu


const  # lo stodi be le kevna
  CODE_FIRST* = 0xED80  ## le pamoi lerfu pe le kevna
  LETTERS* = "ptkflscmx.'     bdgvrzjn  ,     aeiouy    qw"
    ## ro lerfu ta'i le porsi pe le kevna to `unicode.md` pe `jackhumbert/zbalermorna` toi
    ##   .i `q` .e `w` cu cmene re xadba karsna to `Figure 1d1` toi
  (CODE_VOWEL*, CODE_FULL*, CODE_STRESS*) = (0xEDA0, 0xEDB0, 0xED98)
    ## le pamoi cmalu karsna .e le pamoi mulno karsna .e le mokca poi sinxa lo nu basna
  CONSONANTS = {'p', 't', 'k', 'f', 'l', 's', 'c', 'm', 'x', 'b', 'd', 'g', 'v', 'r', 'z', 'j', 'n'}
    ## ro zunsna
  LUT_STEPS_BY_FEATURE = {"calt": @[Step.Dot, Step.Short, Step.Stress],
      "ccmp": @[Step.Glide, Step.Semi, Step.Silent], "ss01": @[Step.Full],
      "ss02": @[Step.Spell]}
    ## le javni be ro tcila ta'i le porsi be lo lerfu pe le tcila
  (KIND_SINGLE, KIND_MULTIPLE, KIND_LIGATURE, KIND_CHAIN) = (1, 2, 4, 6)
    ## ro klesi be lo javni pe `GSUB` to `OpenType 1.9.1, GSUB` toi
  TABLES_DROPPED = ["GSUB", "cmap", "FFTM"]
    ## ro cartu poi na se fukpi
    ##   .i `FFTM` cu datni le samtci poi zbasu le krasi
  PLACES_LEVEL = {"OS/2": @[68, 70, 72, 74, 76], "hhea": @[4, 6, 8]}
    ## le stuzi be ro namcu poi jdice le ni clani be pa linji ne'i re cartu to `OpenType 1.9.1` toi
  HEIGHTS = toSeq(countup(-300, 900, 20))
    ## ro ni gapru poi le blabi pe le jbini be re lerfu cu se merli ke'a
  LETTER_LOW = 'v'  ## pa lerfu poi le ni clani be ke'a cu fadni gi'e na zmadu
  SHARE_WHITE = 0.46
    ## le blabi pe le jbini be re lerfu ta'i le pagbu be le ni pa lerfu cu clani
    ##   .i ri du `0.40` ne'i la'o gy. Balvi .gy. .e la'o gy. Manri .gy. poi na cenba
    ##   .i ku'i ro linji pe la'o gy. Manri .gy. cu rotsu zmadu
    ##   .i mi cuxna ti ta'i lo nu catlu vo pixra de'i `2027-01-01`
  SHARE_SPACE = 0.5
    ## le ni ganra be pa kunti stuzi ta'i le ni pa lerfu cu barda to `#2342D6` toi
    ##   .i ri cu du `0.22 .. 0.30` ne'i le krasi
    ##   .i mi cuxna ti ta'i lo nu catlu pa pixra poi vasru vo ni ganra de'i `2027-01-01`
    ##   .i da'i va'o lo nu ri du `0.6` kei lo cmalu valsi cu darno lo drata
  SHARE_EVENED = 0.7
    ## le pagbu be lo nu frica be'o poi le cartu cu vimcu ke'a
    ##   .i da'i va'o lo nu ri du `1` kei re salpo linji cu simsa lo ka pencu
  SHARE_NEAREST = 0.2  ## le traji cmalu ni jbini be re tarmi ta'i le mintu pagbu
  SHARE_DEEP = 0.42
    ## le traji blabi be pa mlana ta'i le pagbu be le ni pa lerfu cu clani
    ##   .i lo blabi poi zmadu ri cu pagbu le lerfu gi'e na pagbu le jbini
  (KIND_PAIR, FLAG_MARKS, FORM_ADVANCE) = (2, 8, 4)
    ## le klesi be pa cartu be lo re lerfu .e le sinxa be lo nu toljundi lo cpana karsna .e le
    ##     tarmi be pa namcu poi galfi le ni ganra to `OpenType 1.9.1, GPOS` toi
  HEIGHT_LINE = 1.3  ## le ni pa linji be le se ciska cu clani to `em` .e `ricysoho/style` toi
  PLACES_SPELLED = 22
    ## le klani be lo tcini be pa lertarmi poi pa latmo lerfu cu gapru ke'a
    ##   .i ri cu du 10 karsna poi basna .e 10 drata karsna .e re tcini be pa mulno karsna
  MAGIC_SUM = 0xB1B0AFBA'u32  ## le namcu poi le sumji be le lertai cu vimcu ke'a to `head` toi



#[ ni'o ni'o ni'o lo bivjetka ]#

func uint32At(bytes: string, at: int): int = (bytes.uint16At(at) shl 16) or bytes.uint16At(at + 2)
  ## tcidu pa namcu poi ponse vo bivjetka
func toBytes32(number: int): string = toBytes16(number shr 16) & toBytes16(number)
  ## ciska pa namcu sepi'o vo bivjetka


func number(value: int): Field = Field(number: value)
  ## pa datnypau poi vasru pa namcu
func part(bytes: string): Field = Field(part: bytes)
  ## pa datnypau poi cusku lo ni darno pa cartu
func tag(name: string): seq[Field] = @[number(name.uint16At(0)), number(name.uint16At(2))]
  ## re datnypau poi vasru le cmene be pa tcila
func laid(fields: openArray[Field]): string =
  ## pa cartu .e ro cartu poi ri cmene ke'a
  ##   .i ro cartu poi se cmene cu bavla'i ro datnypau
  var parts: string
  for field in fields:
    if field.part.len == 0: result.add field.number.toBytes16
    else:
      let at = 2 * fields.len + parts.len
      doAssert at < 1 shl 16, "Offset should fit sixteen bits; got `" & $at & "`."
      result.add at.toBytes16
      parts.add field.part
  result.add parts
func listed(fields: seq[Field]): seq[Field] = @[number(fields.len)] & fields
  ## le klani be pa liste .e ro cmima be ri



#[ ni'o ni'o ni'o lo nu tcidu le krasi lertai ]#

func tablesRead*(font: string): OrderedTable[string, string] =
  ## ro cartu pe pa lertai ta'i le cmene be ri
  for k in 0 ..< font.uint16At(4):
    let at = 12 + 16 * k
    result[font[at..<at+4]] = font[font.uint32At(at + 8) ..< font.uint32At(at + 8) +
        font.uint32At(at + 12)]


func glyphsRead*(table: string, span = CODE_FIRST..CODE_FIRST+63): Table[int, int] =
  ## le lertarmi be ro lerfu pe `span` to `cmap` toi
  ##   .i ro krasi lertai cu ponse pa pagbu poi se tarmi `Format 4` to `OpenType 1.9.1` toi
  for k in 0 ..< table.uint16At(2):
    let at = table.uint32At(4 + 8 * k + 4)
    if table.uint16At(4 + 8 * k) != 3 or table.uint16At(at) != 4: continue
    let size = table.uint16At(at + 6)  # re roi le klani be lo pagbu
    for s in countup(0, size - 2, 2):
      let
        (last, first) = (table.uint16At(at + 14 + s), table.uint16At(at + 16 + size + s))
        delta = table.uint16At(at + 16 + 2 * size + s)
        at_range = at + 16 + 3 * size + s
        offset = table.uint16At(at_range)
      for code in max(first, span.a) .. min(last, span.b):
        let glyph = if offset == 0: code
          else: table.uint16At(at_range + offset + 2 * (code - first))
        if glyph != 0: result[code] = (glyph + delta) and 0xFFFF


func coverageRead(table: string, at: int): seq[int] =
  ## ro lertarmi poi pa javni cu jitro ke'a
  for k in 0 ..< table.uint16At(at + 2):
    if table.uint16At(at) == 1: result.add table.uint16At(at + 4 + 2 * k)
    else:
      for glyph in table.uint16At(at + 4 + 6 * k) .. table.uint16At(at + 6 + 6 * k):
        result.add glyph


func swapped*(table: string, glyph: int): Option[int] =
  ## le lertarmi poi le krasi lertai cu basti `glyph` ke'a
  ##   .i ri du le pagbu be le lerfu pe `Figure 1e5`
  ##   .i ki'u bo ri ponse no lerfu pe le kevna
  ##   .i re lertai pe le krasi cu claxu ri
  let lookups = table.uint16At(8)
  for k in 0 ..< table.uint16At(lookups):
    let lookup = lookups + table.uint16At(lookups + 2 + 2 * k)
    if table.uint16At(lookup) != KIND_SINGLE: continue
    for n in 0 ..< table.uint16At(lookup + 4):
      let
        at = lookup + table.uint16At(lookup + 6 + 2 * n)
        place = table.coverageRead(at + table.uint16At(at + 2)).find(glyph)
      if place < 0: continue
      return some(if table.uint16At(at) == 1: (glyph + table.uint16At(at + 4)) and 0xFFFF
        else: table.uint16At(at + 6 + 2 * place))



#[ ni'o ni'o ni'o ro javni pe le lerfu ]#

func coverage(glyphs: seq[int]): Field = part(laid(@[number(1)] & glyphs.sorted.map(number).listed))
  ## le liste be ro lertarmi poi pa javni cu jitro ke'a


func multiple(swaps: seq[(int, seq[int])]): string =
  ## pa javni poi basti pa lertarmi su'o lertarmi
  let swaps = swaps.sortedByIt(it[0])
  laid(@[number(1), coverage(swaps.mapIt(it[0]))] &
      swaps.mapIt(part(laid(it[1].map(number).listed))).listed)


func single(swaps: seq[(int, int)]): string =
  ## pa javni poi basti pa lertarmi pa lertarmi
  let swaps = swaps.sortedByIt(it[0])
  laid(@[number(2), coverage(swaps.mapIt(it[0]))] & swaps.mapIt(number(it[1])).listed)


func ligature(joins: seq[(int, int, int)]): string =
  ## pa javni poi basti re lertarmi pa lertarmi
  let firsts = joins.mapIt(it[0]).sorted.deduplicate(is_sorted = true)
  var sets: seq[Field]
  for first in firsts:
    sets.add part(laid(joins.filterIt(it[0] == first).mapIt(
        part(laid([number(it[2]), number(2), number(it[1])]))).listed))
  laid(@[number(1), coverage(firsts)] & sets.listed)


func chain(before, input, after: seq[seq[int]], step: Option[int]): string =
  ## pa javni poi pilno `step` va'o lo nu le re mlana be le pamoi lertarmi pe `input` cu mapti
  ##   .i va'o lo nu `step` cu kunti kei no da cu cenba
  ##   .i la'e di'u cu sisti ro bavla'i javni pe le mintu lertarmi
  var records: seq[Field]
  if step.isSome: records = @[number(1), number(0), number(step.get)]
  else: records = @[number(0)]
  laid(@[number(3)] & before.map(coverage).listed & input.map(coverage).listed &
      after.map(coverage).listed & records)


func classes(groups: openArray[seq[int]]): Field =
  ## le klesi be ro lertarmi to `OpenType 1.9.1, Class definition table` toi
  ##   .i ro lertarmi pe `groups[k]` cu cmima le klesi poi le namcu be ri cu du `k + 1`
  ##   .i le liste cu cusku pa klesi be ro lertarmi
  ##   .i se ki'u bo no da cu se sisku
  let (first, last) = (groups.mapIt(it.min).min, groups.mapIt(it.max).max)
  var list = newSeq[Field](last - first + 1)
  for k, group in groups:
    for glyph in group: list[glyph-first] = number(k + 1)
  part(laid(@[number(1), number(first)] & list.listed))


func chainClassed(
  input, after: openArray[seq[int]], cases: openArray[seq[tuple[after: seq[int], step: int]]]
): string =
  ## pa javni poi cuxna pa drata javni ja'i le klesi be le lertarmi .e le klesi be ro bavla'i
  ##   .i `cases[k]` cu vasru ro tcini be pa lertarmi pe `input[k]` ta'i le porsi be lo nu cipra
  ##   .i ti sutra zmadu `chain`
  ##   .i ki'u bo `chain` cu cpedu pa liste be ro tcini
  var sets = @[number(0)]
  for rows in cases:
    sets.add part(laid(rows.mapIt(part(laid(@[number(0), number(1)] &
        it.after.mapIt(number(it + 1)).listed & @[number(1), number(0), number(it.step)])))
        .listed))
  laid(@[number(2), coverage(input.toSeq.concat), number(0), classes(input), classes(after)] &
      sets.listed)


func lookup(kind: int, tables: seq[string]): Field =
  ## pa javni .e ro pagbu be ri
  part(laid(@[number(kind), number(0)] & tables.map(part).listed))


func spellings*(glyphs: Table[int, int], short: Option[(int, int)], first: int): seq[Spelled] =
  ## lo latmo lerfu be ro lertarmi poi se jarco
  ##   .i pa zunsna .e pa karsna cu zvati pa lertarmi
  ##   .i ro mulno karsna cu ponse pa lertarmi
  ##   .i pa `.` na ponse lo latmo lerfu ki'u lo nu ri mintu ne'i re lerfu
  func glyph(letter: char): int = glyphs[CODE_FIRST + LETTERS.find(letter)]
  var heads = CONSONANTS.toSeq.mapIt((glyph(it), $it)) & @[(glyph('\''), "'"), (glyph('.'), ""),
      (glyph('q'), "i"), (glyph('w'), "u")]
  if short.isSome: heads.add [(short.get[0], ""), (short.get[1], "'")]
  let count = 2 * Vowel.toSeq.len
  for k in 0..<count:
    let
      vowel = Vowel(k mod (count div 2))
      text = if k < count div 2: ($vowel).toUpperAscii else: $vowel
    for (head, letter) in heads:
      result.add Spelled(head: head, place: k, text: letter & text)
  for k in [count, count + 1]:
    for vowel in Vowel:
      result.add Spelled(head: glyphs[CODE_FULL + vowel.ord], place: k,
          text: if k == count: ($vowel).toUpperAscii else: $vowel)
  for (head, letter) in heads:
    if letter.len > 0: result.add Spelled(head: head, place: count + 1, text: letter)
  for k in 0..<result.len: result[k].glyph = first + k


func rules*(
  glyphs: Table[int, int], short: Option[(int, int)], spelled: seq[Spelled] = @[]
): string =
  ## le cartu po'u `GSUB` poi vasru ro javni to `Step` toi
  ##   .i `short` cu du re pagbu be le lerfu pe `Figure 1e5`
  let
    small = Vowel.mapIt(glyphs[CODE_VOWEL + it.ord])  # ro karsna poi cpana
    full = Vowel.mapIt(glyphs[CODE_FULL + it.ord])  # ro mulno karsna
    both = small & full
    stress = glyphs[CODE_STRESS]
  func glyph(letter: char): int = glyphs[CODE_FIRST + LETTERS.find(letter)]
    ## le lertarmi be pa lerfu pe `LETTERS`
  func states(vowel: Vowel): seq[int] = @[small[vowel.ord], full[vowel.ord]]
    ## re lertarmi be pa karsna
  let
    (dot, mark, comma) = (glyph('.'), glyph('\''), glyph(','))
    semi = @[glyph('q'), glyph('w')]
    carriers = CONSONANTS.toSeq.map(glyph) & @[dot, mark] & semi

  # pa relkarsna cu sinxa lo nu basna va'o lo nu pa pagbu be ri cu barda
  var glides: seq[(int, int, int)]
  for (first, second, whole) in [(Vowel.A, Vowel.I, Vowel.Ai), (Vowel.E, Vowel.I, Vowel.Ei),
      (Vowel.O, Vowel.I, Vowel.Oi), (Vowel.A, Vowel.U, Vowel.Au)]:
    for k, a in first.states:
      for n, b in second.states: glides.add (a, b, whole.states[max(k, n)])

  var tables: array[Step, (int, seq[string])]
  tables[Step.Glide] = (KIND_LIGATURE, @[ligature(glides)])
  let closed = Vowel.I.states & Vowel.U.states
  tables[Step.Semi] = (KIND_CHAIN, @[chain(@[semi], @[closed], @[], none(int)),
      chain(@[], @[closed], @[both], some(Step.ToSemi.ord))])
  tables[Step.Silent] = (KIND_LIGATURE, @[ligature(
      (carriers.filterIt(it != dot) & both).mapIt((comma, it, it)) & semi.mapIt((dot, it, it)))])
  tables[Step.Full] = (KIND_MULTIPLE, @[multiple(Vowel.mapIt((small[it.ord], @[full[it.ord]])) &
      full.mapIt((it, @[it, stress])))])
  tables[Step.Dot] = (KIND_CHAIN, @[chain(@[carriers], @[both], @[], none(int)),
      chain(@[], @[both], @[], some(Step.ToDotted.ord))])
  tables[Step.Stress] = (KIND_MULTIPLE, @[multiple(Vowel.mapIt((full[it.ord],
      @[small[it.ord], stress])))])
  tables[Step.ToSemi] = (KIND_SINGLE, @[single(Vowel.I.states.mapIt((it, semi[0])) &
      Vowel.U.states.mapIt((it, semi[1])))])
  tables[Step.ToDotted] = (KIND_MULTIPLE, @[multiple(both.mapIt((it, @[dot, it])))])
  # le lertai poi claxu le lerfu pe `Figure 1e5` cu ponse pa javni poi basti no da
  let (dot_short, mark_short) = short.get((dot, mark))
  tables[Step.Short] = (KIND_CHAIN, @[
      chain(@[], @[@[dot]], @[both, @[mark]], some(Step.ToShortDot.ord)),
      chain(@[both, @[dot_short]], @[@[mark]], @[], some(Step.ToShortMark.ord))])
  tables[Step.ToShortDot] = (KIND_SINGLE, @[single(@[(dot, dot_short)])])
  tables[Step.ToShortMark] = (KIND_SINGLE, @[single(@[(mark, mark_short)])])

  # pa cnino lertarmi cu lidne ro lertarmi poi se jarco
  var extra: seq[(int, seq[string])]
  let first = Step.high.ord + 1
  for k in 0..<PLACES_SPELLED:
    let here = spelled.filterIt(it.place == k)
    if here.len > 0: extra.add (KIND_MULTIPLE, @[multiple(here.mapIt((it.head, @[it.glyph,
        it.head])))])
  let heads = spelled.mapIt(it.head).deduplicate.filterIt(it notin full)
  tables[Step.Spell] = (KIND_CHAIN, if spelled.len == 0: @[] else: @[chainClassed(
      [heads, full], small.mapIt(@[it]) & @[@[stress]],
      [small.mapIt((@[small.find(it), small.len], first + small.find(it))) &
      small.mapIt((@[small.find(it)], first + small.len + small.find(it))) &
      @[(newSeq[int](), first + 2 * small.len + 1)],
      @[(@[small.len], first + 2 * small.len), (newSeq[int](), first + 2 * small.len + 1)]])])

  # ro tcila cu mapti ro bangu
  let language = part(laid(@[number(0), number(0xFFFF)] &
      toSeq(0..<LUT_STEPS_BY_FEATURE.len).map(number).listed))
  var scripts, features: seq[Field]
  for name in ["DFLT", "latn"]: scripts.add name.tag & part(laid([language, number(0)]))
  for (name, steps) in LUT_STEPS_BY_FEATURE:
    features.add name.tag & part(laid(@[number(0)] & steps.mapIt(number(it.ord)).listed))
  laid([number(1), number(0), part(laid(@[number(2)] & scripts)),
      part(laid(@[number(LUT_STEPS_BY_FEATURE.len)] & features)),
      part(laid((tables.toSeq & extra).mapIt(lookup(it[0], it[1])).listed))])



#[ ni'o ni'o ni'o le jbini be lo lerfu ]#

func profile(edges: seq[Edge], advance: int): Profile =
  ## le blabi pe re mlana be pa tarmi poi le lertarmi be ke'a cu ganra `advance`
  for height in HEIGHTS:
    var (least, most) = (Inf, -Inf)
    for edge in edges:
      let (low, high) = (min(edge.a.y, edge.b.y), max(edge.a.y, edge.b.y))
      if float(height) < low or float(height) >= high: continue
      let x = edge.a.x + (float(height) - edge.a.y) * (edge.b.x - edge.a.x) / (edge.b.y - edge.a.y)
      (least, most) = (min(least, x), max(most, x))
    result.add (left: least, right: float(advance) - most)


func white*(a, b: Profile, tall: float): tuple[mean, least: float] =
  ## le midju blabi pe le jbini be re lerfu .e le traji cmalu jbini
  ##   .i `tall` cu ni clani lo fadni lerfu
  ##   .i ro blabi poi bartu le ni clani be lo fadni lerfu cu galfi le remoi po'o
  result.least = Inf
  let deep = SHARE_DEEP * tall
  var count = 0
  for k, height in HEIGHTS:
    result.least = min(result.least, a[k].right + b[k].left)
    if height <= 0 or float(height) >= tall: continue
    result.mean += min(min(a[k].right, deep) + min(b[k].left, deep), 1.5 * deep)
    inc count
  result.mean /= float(count)


func spaced*(a, b: Profile, tall: float): int =
  ## le ni le jbini be re lerfu cu zenba ja jdika to `SHARE_WHITE` toi
  ##   .i pa nu jdika cu rinka no nu re tarmi cu jibni zmadu `SHARE_NEAREST`
  let
    (mean, least) = white(a, b, tall)
    wanted = SHARE_EVENED * (SHARE_WHITE * tall - mean)
  int(round(if wanted < 0: max(wanted, SHARE_NEAREST * tall - least) else: wanted))


func profiles*(tables: OrderedTable[string, string]): (seq[(int, Profile)], float) =
  ## le lertarmi .e le blabi be ro lerfu poi zbasu lo valsi be'o .e le ni pa fadni lerfu cu clani
  ##   .i `.` .e `,` na cmima ki'u lo nu ri zvati lo fanmo be pa valsi
  let
    glyphs = tables["cmap"].glyphsRead
    lines = tables["CFF "].outlines
    count = tables["hhea"].uint16At(34)
  for k, letter in LETTERS & "AEIOUY1234":
    # `1` .. `4` cu sinxa ro mulno relkarsna
    if letter in {' ', '.', ','} or letter in {'a', 'e', 'i', 'o', 'u', 'y'}: continue
    let
      code = if k < LETTERS.len: CODE_FIRST + k else: CODE_FULL + k - LETTERS.len
      glyph = glyphs[code]
      advance = tables["hmtx"].uint16At(4 * min(glyph, count - 1))
    result[0].add (glyph, lines[glyph].profile(advance))
    if letter == LETTER_LOW:
      result[1] = lines[glyph].mapIt(max(it.a.y, it.b.y)).foldl(max(a, b))


func isKerned(table: string): bool =
  ## jdice lo du'u pa cartu po'u `GPOS` cu ponse le jbini be lo lerfu
  let features = table.uint16At(6)
  for k in 0 ..< table.uint16At(features):
    if table[features + 2 + 6 * k ..< features + 6 + 6 * k] == "kern": return true


func kerned*(table: string, pairs: seq[(int, seq[(int, int)])]): string =
  ## le cartu po'u `GPOS` poi cpacu `pairs`
  ##   .i ro cmima be `pairs` cu vasru pa lertarmi .e ro bavla'i lertarmi .e le cenba be le jbini
  ##   .i ro pu javni cu stali gi'e bavla'i le cnino
  ##   .i ki'u bo lo cpana karsna cu se stuzi ba lo nu le jbini cu cenba
  ##   .i ro bangu cu pilno ro tcila
  let
    (features, lookups) = (table.uint16At(6), table.uint16At(8))
    (count_features, count) = (table.uint16At(features), table.uint16At(lookups))
  var steps = @[("kern", @[0])]
  for k in 0..<count_features:
    let
      at = features + 2 + 6 * k
      feature = features + table.uint16At(at + 4)
    steps.add (table[at..<at+4], toSeq(0..<table.uint16At(feature + 2)).mapIt(
        1 + table.uint16At(feature + 4 + 2 * it)))

  # pa javni poi basti le ni ganra be le pamoi lertarmi
  let
    sets = pairs.mapIt(part(laid(@[number(it[1].len)] &
        it[1].mapIt(@[number(it[0]), number(it[1])]).concat)))
    pair = laid(@[number(KIND_PAIR), number(FLAG_MARKS), number(1), part(laid(@[number(1),
        coverage(pairs.mapIt(it[0])), number(FORM_ADVANCE), number(0)] & sets.listed))])

  # ro pu javni cu stali le stuzi be vo'a ne'i le pu liste
  #   .i ki'u bo ro ni darno cu cfari bu'u le krasi be le javni
  let
    head = 2 + 2 * (count + 1)
    start = head + pair.len
  var list = toBytes16(count + 1) & head.toBytes16
  for k in 0..<count: list.add toBytes16(start + table.uint16At(lookups + 2 + 2 * k))
  list.add pair & table[lookups..^1]
  doAssert list.len < 1 shl 16, "Lookups should fit sixteen bits; got `" & $list.len & "`."

  let language = part(laid(@[number(0), number(0xFFFF)] &
      toSeq(0..<steps.len).map(number).listed))
  var scripts, parts: seq[Field]
  for name in ["DFLT", "latn"]: scripts.add name.tag & part(laid([language, number(0)]))
  for (name, numbers) in steps:
    parts.add name.tag & part(laid(@[number(0)] & numbers.map(number).listed))
  laid([number(1), number(0), part(laid(@[number(2)] & scripts)),
      part(laid(@[number(steps.len)] & parts)), part(list)])


func pairsSpaced*(profiles: seq[(int, Profile)], tall: float): seq[(int, seq[(int, int)])] =
  ## ro cenba be ro jbini be re lerfu ta'i le porsi be lo lertarmi
  let sorted = profiles.sortedByIt(it[0])
  for (first, a) in sorted:
    var seconds: seq[(int, int)]
    for (second, b) in sorted:
      let change = spaced(a, b, tall)
      if change != 0: seconds.add (second, change)
    if seconds.len > 0: result.add (first, seconds)



#[ ni'o ni'o ni'o lo nu zbasu le lertai ]#

func codes*(glyphs: Table[int, int], space: int): OrderedTable[int, int] =
  ## le lertarmi be ro lerfu poi le zbasu lertai cu pixra ke'a
  ##   .i ro zunsna cu ponse pa lertarmi ji'a va'o lo nu ri barda
  ##   .i pa barda karsna cu ponse le mulno lertarmi
  ##   .i `h` .e `’` cu ponse le lertarmi be `'` to `1i` toi
  ##   .i ro lerfu pe le kevna cu stali mu'i lo nu cipra
  result[' '.ord] = space
  for k, letter in LETTERS:
    if letter in CONSONANTS:
      for form in [letter, letter.toUpperAscii]: result[form.ord] = glyphs[CODE_FIRST + k]
    elif letter in {'.', ','}: result[letter.ord] = glyphs[CODE_FIRST + k]
    elif letter == '\'':
      for form in ['\''.ord, 'h'.ord, 'H'.ord, 0x2019]: result[form] = glyphs[CODE_FIRST + k]
  for vowel in Vowel.A..Vowel.Y:
    result[($vowel)[0].ord] = glyphs[CODE_VOWEL + vowel.ord]
    result[($vowel)[0].toUpperAscii.ord] = glyphs[CODE_FULL + vowel.ord]
  for code, glyph in glyphs: result[code] = glyph


func mapped(codes: OrderedTable[int, int]): string =
  ## le cartu po'u `cmap` ta'i `Format 4` to `OpenType 1.9.1` toi
  ##   .i pa lerfu cu ponse pa pagbu po'o ki'u lo nu la'e di'u cu sampu
  let
    sorted = codes.pairs.toSeq.sortedByIt(it[0])
    count = sorted.len + 1  # le romoi pagbu cu sinxa le fanmo
  var high = 1
  while 2 * high <= count: high *= 2
  let
    ends = sorted.mapIt(number(it[0])) & @[number(0xFFFF)]
    deltas = sorted.mapIt(number((it[1] - it[0]) and 0xFFFF)) & @[number(1)]
    steps = high.countTrailingZeroBits
    head = @[number(4), number(16 + 8 * count), number(0), number(2 * count), number(2 * high),
        number(steps), number(2 * (count - high))]
  laid([number(0), number(1), number(3), number(1), number(0), part(laid(head & ends &
      @[number(0)] & ends & deltas & newSeqWith(count, number(0))))])


func summed(bytes: string): uint32 =
  ## le sumji be ro vo bivjetka to `OpenType 1.9.1, Calculating checksums` toi
  for at in countup(0, bytes.len - 4, 4): result += uint32(bytes.uint32At(at))


func assembled*(magic: string, tables: OrderedTable[string, string]): string =
  ## pa lertai poi vasru ro cartu pe `tables`
  let names = tables.keys.toSeq.sorted
  var high = 1
  while 2 * high <= names.len: high *= 2
  var
    at = 12 + 16 * names.len
    body: string
    at_sum = 0  # le stuzi be le sumji be le lertai
  result = magic & names.len.toBytes16 & toBytes16(16 * high) &
      high.countTrailingZeroBits.toBytes16 & toBytes16(16 * (names.len - high))
  for name in names:
    var padded = tables[name]
    while padded.len mod 4 != 0: padded.add '\0'
    if name == "head":
      for k in 8..11: padded[k] = '\0'
      at_sum = at + 8
    result.add name & toBytes32(int(padded.summed)) & at.toBytes32 & tables[name].len.toBytes32
    body.add padded
    at += padded.len
  result.add body
  let sum = toBytes32(int(MAGIC_SUM - result.summed))
  for k in 0..3: result[at_sum+k] = sum[k]


func leveled(tables: var OrderedTable[string, string], base: OrderedTable[string, string]) =
  ## ro ni gapru .e ro ni dizlo pe `tables` cu binxo lo me `base` to `PLACES_LEVEL` toi
  ##   .i da'i pa linji poi vasru lo lerfu pe re lertai cu binxo lo clani ki'u lo nu ri frica
  ##   .i se ki'u bo no linji cu muvdu ca lo nu le prenu cu cuxna le lerfu
  let (size, size_base) = (tables["head"].uint16At(18), base["head"].uint16At(18))
  for (name, places) in PLACES_LEVEL:
    for at in places:
      # pa namcu cu ka'e mleca li 0
      let level = int(round(base[name].int16At(at) * size / size_base))
      for k, letter in level.toBytes16: tables[name][at+k] = letter
  # le samtci cu cuxna pa namcu ja'i pa bivjetka be `fsSelection` to `USE_TYPO_METRICS` toi
  tables["OS/2"][63] = char((tables["OS/2"][63].ord and 0x7F) or (base["OS/2"][63].ord and 0x80))


func parted(tables: var OrderedTable[string, string], space: int) =
  ## le kunti stuzi poi du le lertarmi `space` cu ganra `SHARE_SPACE`
  let
    count = tables["hhea"].uint16At(34)
    width = int(round(SHARE_SPACE * float(tables["head"].uint16At(18))))
  doAssert space < count, "Space should hold width of its own; got glyph `" & $space & "`."

  # ro lertarmi poi bavla'i le romoi namcu cu pilno ri to `OpenType 1.9.1, hmtx` toi
  #   .i se ki'u bo le bavla'i cu cpacu pa namcu pe vo'a va'o lo nu le kunti stuzi cu romoi
  #   .i la'e di'u cu fasnu ne'i la'o gy. Manri .gy. .e la'o gy. Drakono .gy.
  if space == count - 1 and tables["hmtx"].len > 4 * count:
    tables["hmtx"].insert(tables["hmtx"][4*space..4*space+1], 4 * count)
    for k, letter in toBytes16(count + 1): tables["hhea"][34+k] = letter
  for k, letter in width.toBytes16: tables["hmtx"][4*space+k] = letter
  # le tarmi be le kunti stuzi ji'a cu cusku le ni ganra
  #   .i da'i va'o lo nu re namcu cu frica kei su'o samtci cu pixra le cmalu kunti stuzi
  if "CFF " in tables: tables["CFF "] = tables["CFF "].widened(space, width)


func lettered*(font, base: string): string =
  ## le zbasu lertai poi mintu le lertai po'u `base` le ka ro linji cu clani
  let tables = font.tablesRead
  var made: OrderedTable[string, string]
  for name, table in tables:
    if name notin TABLES_DROPPED: made[name] = table
  let
    glyphs = tables["cmap"].glyphsRead
    (dot, mark) = (glyphs[CODE_FIRST + LETTERS.find('.')], glyphs[CODE_FIRST + LETTERS.find('\'')])
    (dot_short, mark_short) = (tables["GSUB"].swapped(dot), tables["GSUB"].swapped(mark))
    short = if dot_short.isSome and mark_short.isSome: some((dot_short.get, mark_short.get))
      else: none((int, int))
    space = tables["cmap"].glyphsRead(0x20..0x20)[0x20]
  made["cmap"] = mapped(codes(glyphs, space))
  if "CFF " in tables and "GPOS" in tables and not tables["GPOS"].isKerned:
    let (profiles, tall) = tables.profiles
    made["GPOS"] = tables["GPOS"].kerned(pairsSpaced(profiles, tall))
  made.parted(space)
  let tables_base = base.tablesRead
  made.leveled(tables_base)
  var spelled: seq[Spelled]
  if "CFF " in made and "GDEF" in made:
    spelled = spellings(glyphs, short, made["maxp"].uint16At(4))
    var shapes: Table[char, int]
    for code, glyph in tables_base["cmap"].glyphsRead(0x20..0x7E): shapes[char(code)] = glyph
    made.grown(tables_base, shapes, spelled.mapIt((it.head, it.text)))
  made["GSUB"] = rules(glyphs, short, spelled)
  assembled(font[0..<4], made)


func widthDot*(font: string): float =
  ## le ni ganra be pa `.` to `em` toi
  ##   .i le papri cu mipri pa `.` sepi'o ri to `.dotted` toi
  let
    tables = font.tablesRead
    glyph = tables["cmap"].glyphsRead[CODE_FIRST + LETTERS.find('.')]
    k = min(glyph, tables["hhea"].uint16At(34) - 1)
  tables["hmtx"].uint16At(4 * k) / tables["head"].uint16At(18)


func roomAbove*(font: string): float =
  ## le canlu poi pa linji cu nitcu ke'a fi lo latmo lerfu bu'u le gapru to `em` .e `#2398` toi
  ##   .i lo latmo lerfu cu traji lo ka gapru ne'i le lertai
  ##   .i se ki'u bo le tanxe be ro tarmi cu cusku le gapru be ri
  ##   .i pa linji cu fendi le canlu be vo'a le gapru .e le dizlo be le lerfu
  let
    tables = font.tablesRead
    size = tables["head"].uint16At(18)
  func share(name: string, at: int): float = tables[name].int16At(at) / size
    ## pa namcu ta'i le pagbu be pa `em`
  let (high, low) = (share("hhea", 4), share("hhea", 6))
  max(0.0, share("head", 42) - (high - (high - low - HEIGHT_LINE) / 2))
