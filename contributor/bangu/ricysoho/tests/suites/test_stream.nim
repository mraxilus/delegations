## rapyzba lo nu tcidu lo porsi be lo valsi pe `CLL 3` .e `CLL 4` kei gi'e cipra lo du'u
##     `stream.nim` mapti le selzba
##   .i cipra lo flalu poi `CLL` nibli ke'a
##
## ni'o lo mupli cu fukpi lo selci'a pe `CLL` gi'e no roi fukpi lo selci'a be le samtci
##   .i lo pinka be lo mupli poi no krasi cu vasru ke'a cu cusku lo du'u le mupli cu selfi'i
##
## ni'o lo flalu cu tcidu lo cunpoi be lo valsi poi gismu ja cmavo ja lujvo be'o poi lo tsiju cu
##     jdice ke'a ku'o .e ro stuzi be ro valsi to `Article IX.3` toi
##   .i lo gismu pe le porsi cu selcu'a fi ro cmima be le gimste
##   .i lo cmavo pe le porsi cu selcu'a fi ro cmima be le ma'oste
##   .i lo lujvo pe le porsi cu selcu'a fi lo lujvo poi `$` ciska ke'a
##   .i lo fancu pe lo rapyjva cu cusku ro javni ta'i lo nu `CLL` cusku kei gi'e na pilno le
##       genturfa'i
##
## ni'o lo se cipra na ca vasru lo cunpoi poi vasru lo cmene .a lo fu'ivla .a lo nu sitna
##   .i le cipra cu cipra le cmene .e le fu'ivla .e le nu sitna sepi'o lo mupli pe `CLL` po'o
##   .i `test_prose.nim` cipra lo nu sitna ta'i la'e di'u

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[importutils, options, random, sequtils, strutils, tables, unittest]

import ../../src/ricysoho/[dictionary, forms, keys, selmaho, stream {.all.}, tanru]
import ../../src/ricysoho/lists/[cmavo, gismu]
from ../../src/ricysoho/prose {.all.} import writtenAt
import ./texts_built


const  # lo stodi pe le cipra pe le porsi be lo valsi
  LUT_CMAVO_BY_DIGIT = ["no", "pa", "re", "ci", "vo", "mu", "xa", "ze", "bi", "so"]
    ## lo cmavo pe `PA` poi ro lerfu pe `0` bi'o `9` cu sinxa ke'a to `CLL 18.2` toi
  MARKS_NUMBERED = ['1', '.', ',', ' ']
    ## lo lerfu poi le flalu pe `D1 a` cu zbasu lo selci'a sepi'o ke'a
  LENGTH_NUMBERED_MOST = 7
    ## lo selci'a poi le flalu cu zbasu ke'a cu vasru su'e ze lerfu
    ##   .i se ki'u bo pa boi slaka bu cu ka'e lidne mu lerfu
  COUNT_NUMBERED = 21845
    ## lo te kancu be ro selci'a poi le flalu cu tcidu ke'a
    ##   .i ro le selci'a cu vasru su'e ze lerfu pe `MARKS_NUMBERED`
  SIGNS_RULED = [
    ("€", @["ronru'u"]), ("$", @["rupnu"]), ("£", @["rupnu"]), ("¢", @["fepni"]),
    ("¥", @["ponjo", "ja", "jungo", "rupnu"]),
  ]
    ## lo jdini sinxa .e lo valsi poi le sinxa cu sinxa ke'a
    ##   .i `Architect` jdice la'e di'u bu'u `#1003` ta'i `D1 a`
  WORDS_SIGNED = [
    "lo", "be", "li", "be'o", "ku", "ronru'u", "rupnu", "fepni", "ponjo", "ja", "jungo",
  ]
    ## ro valsi poi lo jdini sinxa cu sinxa ke'a
  MARKS_SIGNED = ["1", "a", "$", "€", "¥", " "]
    ## lo pagbu poi le flalu pe `D3 a` cu zbasu lo selci'a sepi'o ke'a
    ##   .i lo lerfu po'u `1` .e lo lerfu po'u `a` .e ci jdini sinxa .e pa kutle'u
    ##   .i ro le jdini sinxa cu vasru su'e ci lerfu
  LENGTH_SIGNED_MOST = 6  ## lo selci'a poi le flalu cu zbasu ke'a cu vasru su'e xa pagbu
  COUNT_SIGNED = 55987
    ## lo te kancu be ro selci'a poi le flalu cu tcidu ke'a
    ##   .i ro le selci'a cu vasru su'e xa pagbu pe `MARKS_SIGNED`
  PREFIXES_RULED = [("+", "ma'u"), ("-", "ni'u"), ("−", "ni'u"), ("~", "ji'i")]
    ## lo sinxa poi lidne lo namcu .e le cmavo pe `PA` poi le sinxa cu sinxa ke'a
    ##   .i `Architect` jdice la'e di'u bu'u `#1003` ta'i `D4 b`
  CONSTANTS_RULED = [("π", @["pai"]), ("∞", @["ci'i"]), ("½", @["pa", "fi'u", "re"])]
    ## lo sinxa poi sinxa pa namcu .e le cmavo pe `PA` poi le sinxa cu sinxa ke'a
    ##   .i `Architect` jdice la'e di'u bu'u `#1003` ta'i `D4 b`
  MARKS_PREFIXED = ["1", "a", " ", "-", "−", "%", "π", "½", "€"]
    ## lo pagbu poi le flalu pe `D4 b` cu zbasu lo selci'a sepi'o ke'a
    ##   .i lo lerfu po'u `1` .e lo lerfu po'u `a` .e pa kutle'u .e xa sinxa
  LENGTH_PREFIXED_MOST = 5  ## lo selci'a poi le flalu cu zbasu ke'a cu vasru su'e mu pagbu
  COUNT_PREFIXED = 66430
    ## lo te kancu be ro selci'a poi le flalu cu tcidu ke'a
    ##   .i ro le selci'a cu vasru su'e mu pagbu pe `MARKS_PREFIXED`
  CMAVO_MARKED = [
    ("\"", "lu", "li'u"), ("`", "lu", "li'u"), ("“", "lu", "li'u"), ("„", "lu", "lu"),
    ("”", "li'u", "li'u"), ("«", "lu", "lu"), ("»", "li'u", "li'u"), ("(", "to", "to"),
    (")", "toi", "toi"), ("[", "to'i", "to'i"), ("]", "toi", "toi"),
  ]
    ## lo sinxa poi korbi lo se sitna .a lo pinka ku'o .e lo cmavo poi le sinxa cu sinxa ke'a va'o
    ##     lo nu lo kalri cu lidne le sinxa ku'o .e lo cmavo poi le sinxa cu sinxa ke'a va'o lo
    ##     drata to `D1` pe `#1427` toi
  MARKS_MARKED = ["\"", "“", "»", "(", ".", " ", "mi", "5"]
    ## lo pagbu poi le flalu pe `D3` pe `#1427` cu zbasu lo selci'a sepi'o ke'a
  LENGTH_MARKED_MOST = 5  ## lo selci'a poi le flalu cu zbasu ke'a cu vasru su'e mu pagbu
  COUNT_MARKED = 37449
    ## lo te kancu be ro selci'a poi le flalu cu tcidu ke'a
    ##   .i ro le selci'a cu vasru su'e mu pagbu pe `MARKS_MARKED`
  SAMPLES_RESUMED = 3000
    ## lo cunselci'a poi le flalu pe lo nu tcidu cu ranji cu tcidu ke'a
  FLOOR_RESUMED = 1500
    ## lo mecrailai be lo nu to'e curmi be'o poi le nu tcidu cu ranji ba ke'a
  TEXTS_RESUMED = [
    # le romoi koivla cu se to'e curmi
    #   .i se ki'u bo le nu tcidu cu xruti le pamoi koivla .a zo zoi
    "zoi gy a ,gy mi", "zoi gy a ,gy b gy mi", "mi zoi gy a ,gy zoi by b by",
    "zoi gy a ,gy zoi gy b", "zo zoi gy a ,gy", "mizoi gy\" a gy gy", "zoi gy x gyxgy gy mi",
  ]
    ## lo selci'a poi lo nu to'e curmi cu galfi lo valsi poi pu se tcidu ne'i ke'a
    ##   .i su'o le selci'a cu selkra lo nu karbi be so'i cunselci'a
    ##   .i le drata cu selfi'i
  SEED_RESUMED = 1427  ## lo tsiju be le cunselci'a
  COUNT_UNITS_REFUSED = 200  ## lo te kancu be lo nu rapli
  UNITS_REFUSED = ["{\"key\":[\"val\",\"q\"]},", "html li'u ", "html\"", "The quick brown fox. "]
    ## lo selci'a poi se rapli gi'e vasru lo valsi poi se to'e curmi
  SAMPLES = 1000
    ## lo cunpoi poi lo flalu cu cuxna ke'a sepi'o lo tsiju ku'o .e lo cunjvo poi le girzu cu cuxna
    ##     ke'a
  COUNT_WORDS_MAX = 8  ## lo rairlai be lo valsi pe lo cunpoi
  FLOOR_COMMA_READ = 11000
    ## lo mecrailai be lo lerfu po'u slaka bu poi le flalu pe slaka bu cu tcidu ke'a ta'i lo nu
    ##     fendi lo slaka
    ##   .i 11592 lerfu cu se tcidu ne'i le re liste .e lo lujvo poi selcu'a ca lo nu lo tsiju
    ##       cu du `1`
  FLOOR_COMMA_REFUSED = 4000
    ## lo mecrailai be lo lerfu po'u slaka bu poi le flalu pe slaka bu cu to'e curmi ke'a
    ##   .i 4221 lerfu cu se tcidu ne'i le mi'uvla
  FLOOR_STRESS_REFUSED = 3900
    ## lo mecrailai be lo brale'u poi na zvati le slaka poi lidne le romoi slaka pe lo brivla ku'o
    ##     gi'e se to'e curmi le genturfa'i
    ##   .i le genturfa'i na tcidu lo datyvla fi le brale'u
    ##   .i 4130 brale'u cu se tcidu ne'i le gimste .e lo lujvo poi selcu'a ca lo nu lo tsiju cu
    ##       du `1`
    ##   .i ne'i le se cipra ro drata brivla cu nitcu lo barda lerfu to `D3 a` pe `#811` toi
  SAMPLES_JOINED = 4000
    ## lo cunpoi be lo valsi be'o poi vasru re valsi .a ci valsi zi'e poi selci'a ne'i pa selci'avla
    ##     zi'e poi lo tsiju cu jdice ke'a
    ##   .i lo porsi poi nitcu lo denpa poi zvati lo jbini be le valsi cu selvi'u ki'u lo nu lo
    ##       selci'a poi jorne cu ciska no denpa
  FLOOR_JOINED = 2500
    ## lo mecrailai be lo porsi poi lo nu basna pe ke'a mapti ro brivla zi'e poi le genturfa'i cu
    ##     tcidu le mi'uvla fi ke'a
    ##   .i 2757 porsi cu se tcidu ca lo nu lo tsiju cu du `2`
  FLOOR_JOINED_OTHER = 800
    ## lo mecrailai be lo porsi poi lo nu basna pe ke'a mapti no brivla
    ##   .i 885 porsi cu se tcidu ca lo nu lo tsiju cu du `2`
  COUNT_COMMA_MARKED = 88
    ## lo lerfu po'u slaka bu poi le flalu pe lo valsi poi claxu lo brale'u cu tcidu ke'a
    ##   .i ro stuzi poi na lamji zoi gy. ' .gy. ne'i ro valsi pe `WORDS_BORROWED` .e `WORDS_NAMED`
  FLOOR_COMMA_KEPT = 65
    ## lo mecrailai be le lerfu po'u slaka bu poi za'o se tcidu
    ##   .i 71 lerfu cu se tcidu
  WORDS_GROUPED = ["meiin", "iuain", "dauarnold", "meiris", "vauensas", "uiliam", "xuakin"]
    ## lo cmene poi slaka bu ka'e fendi lo karsna pe ke'a
    ##   .i le cmene cu du lo cmene pe `Example 3.6` .e `Example 3.7` ge'u .e re cmene poi lo nu
    ##       lanli `#811` cu facki ke'a ku'o .e lo jbocme pe `CLL 4.8`
  COUNT_GROUPED = 36  ## lo klani be lo slaka pe ro nu fendi pe ro cmene poi le flalu cu tcidu ke'a
  FLOOR_COMMA_STRESS = 8
    ## lo mecrailai be lo fu'ivla poi vasru slaka bu .e lo nu basna kei gi'e se tcidu le flalu pe le
    ##     mumoi javni
    ##   .i bi fu'ivla cu se tcidu
  SAMPLES_COMMA_PAUSE = 2000
    ## lo cunso remei be lo cmavo be'o poi lo tsiju cu jdice ke'a
    ##   .i le flalu pe slaka bu ne'i lo denpa cu cuxna le remei
  FLOOR_COMMA_PAUSE = 190
    ## lo mecrailai be le remei poi nitcu lo denpa poi zvati lo jbini be le re cmavo
    ##   .i 201 boi remei cu se tcidu ca lo nu lo tsiju cu du `4`
  FLOOR_GLIDE_READ = 40
    ## lo mecrailai be lo brale'u poi le flalu pe lo sakli karsna cu tcidu ke'a ta'i pa brivla
    ##   .i 40 brale'u cu se tcidu bu'u le slaka poi lidne le romoi slaka
    ##   .i ro sakli karsna cu zvati vo greku poi vasru re slaka .a ci slaka
  FLOOR_STRESS_OTHER = 200
    ## lo mecrailai be lo brale'u poi na zvati le slaka poi lidne le romoi slaka pe lo brivla ku'o
    ##     gi'e se tcidu ta'i lo datyvla
    ##   .i 228 brale'u cu se tcidu
    ##   .i mupli fa lo nu le genturfa'i cu tcidu `xlusni pa` fi `xlUsnipa`
  FLOOR_STRESS = 800
    ## lo mecrailai be lo denpa poi le flalu pe lo nu basna cu facki ke'a ba lo romoi slaka poi se
    ##     basna
    ##   .i no datyjva cu nitcu le denpa
    ##   .i 842 denpa cu se tcidu ca lo nu lo tsiju cu du `0`
  VOWELS_SYLLABLE = "aeiouy"
    ## lo lerfu poi zbasu lo slaka
    ##   .i lo karsna pe `CLL 3.1` ge'u .e `y` to `CLL 3.4` .e `CLL 3.9` toi
  WRITTEN_SPANNED = [
    "bar,da", "le,nu", "KLAmaku", "miBROda", "secusku", ".ui,ku", "zoi gy. a, b .gy.",
    "la'o gy. X .gy. cu",
  ]
    ## lo selci'avla poi le flalu pe lo stuzi cu tcidu lo stuzi pe ke'a
    ##   .i le selci'avla cu vasru slaka bu poi zvati pa valsi ku'o .e slaka bu poi zvati lo jbini
    ##       be re valsi pe pa selci'avla ku'o .e lo brale'u .e lo ve fendi .e lo nu sitna poi vasru
    ##       slaka bu .e denpa bu
    ##   .i le mupli cu selfi'i
  CONSONANTS_SYLLABIC = "lmnr"  ## lo zunsna poi ka'e slaka to `CLL 3.4` toi
  DIPHTHONGS_OFF = ["ai", "ei", "oi", "au"]
    ## lo karsna gunma poi le romoi pagbu be ke'a cu sakli zi'e poi ka'e zvati ro valsi to `CLL 3.4`
    ##     toi
  DIPHTHONGS_ON = ["ia", "ie", "ii", "io", "iu", "ua", "ue", "ui", "uo", "uu"]
    ## lo karsna gunma poi le pamoi pagbu be ke'a cu sakli
    ##   .i le karsna gunma cu ka'e pamoi ne'i lo valsi poi sepli ku'o gi'e ka'e zvati lo cmene .e
    ##       lo fu'ivla to `CLL 3.4` .e `CLL 4.2` toi
  DIPHTHONGS_NAME = ["iy", "uy"]  ## lo karsna gunma poi `CLL 3.4` curmi ke'a ne'i lo cmene po'o
  KINDS_BRIVLA = {Kind.Gismu, Kind.Lujvo, Kind.Fuhivla}  ## lo klesi be lo brivla to `CLL 4.3` toi
  WORDS_BORROWED = [
    "spageti", "kuarka", "integrale", "saskrkuarka", "bangrkorea", "zgiee", "crarciae",
    "gackioto",
  ]
    ## lo fu'ivla poi slaka bu .e lo brale'u cu barna ke'a
    ##   .i le fu'ivla cu du lo fu'ivla pe `Example 4.46` .e `Example 4.50` .e `Example 4.56` ge'u
    ##       .e lo fu'ivla poi selzba ta'i lo nu jmina lo krapau ja'i `CLL 4.7` ku'o .e ci fu'ivla
    ##       poi lo nu lanli `#811` cu facki ke'a
    ##   .i slaka bu ka'e fendi lo lamji karsna pe le ci fu'ivla
    ##   .i le ci mupli cu selfi'i
  WORDS_NAMED = ["djim", "katrinas", "uiliam", "xuakin", "meiris", "vauensas"]
    ## lo cmene poi slaka bu .e lo brale'u cu barna ke'a
    ##   .i le cmene cu du lo cmene pe `Example 4.57` .e `Example 4.61` ge'u .e lo jbocme pe
    ##       `CLL 4.8`
  FRAMES_NAME = ["k_n", "dj_m", "m_tan", "s_lis"]
    ## lo lerfu pe lo cmene ge'u zi'e poi sruri lo karsna gunma po'u `_` pe lo cmene
    ##   .i le lerfu cu zbasu pa slaka .a re slaka
    ##   .i le mupli cu selfi'i
  FRAMES_GLIDE = ["br_", "kobr_", "spag_", "br_na", "kobr_na"]
    ## lo lerfu poi sruri lo sakli karsna po'u `_`
    ##   .i le lerfu cu zbasu pa slaka .a re slaka .a ci slaka
    ##   .i le mupli cu selfi'i
  COUNT_NAME_CAPITALS = 12
    ## lo slaka pe ro karsna gunma pe lo cmene ne'i ro greku
    ##   .i li 12 du li 2 pi'i vei pa su'i pa su'i re su'i re
  COUNT_GLIDE_CAPITALS = 100
    ## lo slaka pe ro sakli karsna ne'i ro greku
    ##   .i li 100 du li 10 pi'i vei pa su'i re su'i re su'i re su'i ci



#[ ni'o ni'o ni'o lo tcidu ]#

func wordsRead(text: string): Option[seq[string]] =
  ## tcidu le porsi gi'e liste lo lerfu pe ro valsi ta'i lo porsi
  ##   .i dunda no da va'o lo nu le porsi cu se to'e curmi
  let reading = text.readStream
  if reading.is_read: some(reading.occurrences.mapIt(it.text)) else: none(seq[string])


func pausesRead(text: string): Option[seq[Pause]] =
  ## tcidu le porsi gi'e liste lo denpa poi lidne lo valsi ta'i lo porsi
  ##   .i dunda no da va'o lo nu le porsi cu se to'e curmi
  let reading = text.readStream
  if reading.is_read: some(reading.occurrences.mapIt(it.pause)) else: none(seq[Pause])


func stressesRead(text: string): Option[seq[Option[int]]] =
  ## tcidu le porsi gi'e liste lo slaka karsna poi lo brale'u cu basna ke'a ne'i lo valsi ta'i lo
  ##     porsi
  ##   .i dunda no da va'o lo nu le porsi cu se to'e curmi
  let reading = text.readStream
  if reading.is_read: some(reading.occurrences.mapIt(it.stress)) else: none(seq[Option[int]])


func startsRead(text: string): Option[seq[int]] =
  ## tcidu le porsi gi'e liste lo stuzi poi lo valsi cu cfari bu'u ke'a ta'i lo porsi
  ##   .i dunda no da va'o lo nu le porsi cu se to'e curmi
  let reading = text.readStream
  if reading.is_read: some(reading.occurrences.mapIt(it.start)) else: none(seq[int])


func isSigned(text: string, at: int): bool =
  ## jdice lo du'u le stuzi po'u `at` cu korbi lo namcu poi lo jdini sinxa pe `SIGNS_RULED` cu
  ##     ponse ke'a
  ##   .i le ralju pagbu be pa namcu cu porsi lo lerfu pe `0` bi'o `9` .e denpa bu .e slaka bu poi
  ##       zvati lo jbini be re lerfu gi'e ka'e se lidne zoi gy. % .gy.
  ##   .ija le ralju pagbu cu du pa sinxa pe `CONSTANTS_RULED`
  ##   .i pa sinxa pe `PREFIXES_RULED` cu ka'e lidne le ralju pagbu
  ##   .i ji'a lo jdini sinxa cu ka'e zvati lo jbini be le sinxa .e le ralju pagbu
  ##   .i lo jdini sinxa cu ponse le namcu va'o lo nu le jdini sinxa cu zvati le namcu gi'a lidne le
  ##       namcu gi'a se lidne le namcu
  ##   .i le fancu cu jdice fi lo selci'a poi se tcidu po'o
  func isInner(i: int): bool =
    ## jdice lo du'u le lerfu po'u `i` cu pagbu le namcu
    i >= 0 and i < text.len and (text[i] in Digits or
      (text[i] in {'.', ','} and i > 0 and text[i - 1] in Digits and
        i + 1 < text.len and text[i + 1] in Digits))
  func sizeAt(signs: openArray[string], i: int): int =
    ## dunda lo klani be lo stuzi pe le sinxa pe `signs` poi cfari bu'u `i` ku'o .a li 0
    for sign in signs:
      if i >= 0 and text.continuesWith(sign, i): return sign.len
  func finishCore(i: int): int =
    ## dunda le fanmo be le ralju pagbu poi cfari bu'u `i` ku'o .a li -1
    let constant = CONSTANTS_RULED.mapIt(it[0]).sizeAt(i)
    if constant > 0: return i + constant
    if not isInner(i) or isInner(i - 1): return -1
    result = i
    while isInner(result): inc result
    if text.continuesWith("%", result): inc result
  let
    prefixes = PREFIXES_RULED.mapIt(it[0])
    currencies = SIGNS_RULED.mapIt(it[0])
  var first = 0  # le pamoi stuzi pe le namcu
  while first < text.len:
    let
      prefix = prefixes.sizeAt(first)
      inner = (if prefix > 0: currencies.sizeAt(first + prefix) else: 0)  # le jdini sinxa ne'i
      last = finishCore(first + prefix + inner)  # le fanmo be le namcu
    if last < 0:
      inc first
      continue
    let is_signed = inner > 0 or currencies.sizeAt(last) > 0 or
      currencies.anyIt(first >= it.len and text.continuesWith(it, first - it.len))
    if is_signed and at in [first, last]: return true
    first = last
  false


func isSpanned(text: string): bool =
  ## jdice lo du'u ro valsi pe le porsi cu selfa'o ba le romoi lerfu pe vo'a gi'e selfa'o pu lo nu
  ##     lo bavla'i valsi cu cfari
  ##   .i ji'a lo stuzi poi le valsi cu kuspe ke'a ciska le valsi ba lo nu ro brale'u cu binxo lo
  ##       cmale'u kei .e lo nu ro boi slaka bu cu selvi'u
  ##   .i ja le stuzi cu ciska le selci'a poi se sitna ta'i lo nu selci'a
  ##   .i lo jalge cu jitfa va'o lo nu le porsi cu se to'e curmi
  ##
  ## ni'o lo valsi poi lo jdini sinxa cu sinxa ke'a cu vasru no stuzi
  ##   .i se ki'u bo le valsi cu cmima `WORDS_SIGNED` gi'e na se ciska ne'i le selci'a
  ##   .i ji'a le valsi cu zvati lo korbi be lo namcu poi lo jdini sinxa cu pencu ke'a to
  ##       `isSigned` toi
  ##   .i ji'a slaka bu poi sinxa zo ki'o cu du pa valsi to `D1 a` pe `#991` toi
  ##
  ## ni'o lo pamoi valsi poi pa sinxa pe `CONSTANTS_RULED` cu sinxa ke'a cu vasru ro stuzi pe le
  ##     sinxa
  ##   .i ro drata valsi pe le sinxa cu vasru no stuzi gi'e cfari bu'u le stuzi poi se lidne le
  ##       sinxa
  let reading = text.readStream
  if not reading.is_read: return false
  for k, occurrence in reading.occurrences:
    let
      is_group = occurrence.text == ","  # slaka bu poi sinxa zo ki'o
      written = text[occurrence.start ..< occurrence.finish]
      spelled =
        if occurrence.reading.is_word and not is_group: written.toLowerAscii.replace(",", "")
        else: written
      is_before = k == reading.occurrences.high or
        occurrence.finish <= reading.occurrences[k + 1].start
      # lo drata valsi pe pa sinxa pe `CONSTANTS_RULED`
      is_constant = CONSTANTS_RULED.anyIt(occurrence.start >= it[0].len and
        text.continuesWith(it[0], occurrence.start - it[0].len) and
        occurrence.text in it[1][1 .. ^1])
    if not is_before: return false
    if occurrence.start == occurrence.finish:
      if is_constant: continue
      if occurrence.text notin WORDS_SIGNED or not text.isSigned(occurrence.start): return false
      continue
    if spelled != occurrence.text: return false
    if occurrence.reading.is_word and not is_group and text[occurrence.finish - 1] == ',':
      return false
  true


func signsRead(text: string): Option[seq[string]] =
  ## tcidu le porsi gi'e liste le lerfu .a le sinxa poi ro valsi cu sinxa ke'a
  ##   .i lo kunti lerpoi cu sinxa lo valsi poi no lerfu .e no sinxa cu sinxa ke'a
  ##   .i dunda no da va'o lo nu le porsi cu se to'e curmi
  let reading = text.readStream
  if not reading.is_read: return none(seq[string])
  some(reading.occurrences.mapIt(if it.sign.isSome: text[it.sign.get] else: ""))


func isSignNamed(text: string): bool =
  ## jdice lo du'u ro valsi pe le porsi cu sinxa le lerfu .a le sinxa poi sinxa ke'a
  ##   .i pa valsi poi vasru lo stuzi gi'e na se gunma lo jbole'u cu sinxa le stuzi pe vo'a
  ##   .i pa valsi poi vasru lo stuzi gi'e se gunma lo jbole'u cu sinxa no da
  ##   .i pa valsi poi vasru no stuzi cu sinxa pa sinxa poi ke'a cmima lo valsi pe le sinxa
  ##   .i ja le valsi cu cmima lo valsi poi krasi gi'a fanmo lo jdini klani gi'e sinxa no da
  ##   .i lo jalge cu jitfa va'o lo nu le porsi cu se to'e curmi
  let reading = text.readStream
  if not reading.is_read: return false
  let named = @SIGNS_RULED & @CONSTANTS_RULED
  for occurrence in reading.occurrences:
    let sign = occurrence.sign
    if occurrence.finish > occurrence.start:
      if occurrence.text.allCharsInSet(tanru.LETTERS):
        if sign.isSome: return false
      elif sign != some(occurrence.start ..< occurrence.finish): return false
    elif sign.isNone:
      if occurrence.text notin ["lo", "be", "li", "be'o", "ku"]: return false
    elif not named.anyIt(it[0] == text[sign.get] and occurrence.text in it[1]): return false
  true


func refusalNamed(text: string): Option[(string, int)] =
  ## tcidu le porsi gi'e dunda lo cmene be le javni poi to'e curmi le porsi ku'o .e le stuzi poi le
  ##     javni cu cusku ke'a
  ##   .i dunda no da va'o lo nu le porsi cu se tcidu
  ##   .i le cmene cu se pilno ki'u lo nu lo flalu pe `#1003` cu cmene lo javni poi `D3 a` cu
  ##       zbasu ke'a
  let reading = text.readStream
  if reading.is_read: none((string, int)) else: some(($reading.refusal, reading.start))


func refusalSigned(text: string): Option[(int, string)] =
  ## tcidu le porsi gi'e dunda le stuzi .e le tcila pe le nu to'e curmi ta'i `Sign`
  ##   .i dunda no da va'o lo nu le porsi cu se tcidu gi'a se to'e curmi ta'i lo drata javni
  let reading = text.readStream
  if reading.is_read or reading.refusal != Refusal.Sign: none((int, string))
  else: some((reading.start, reading.detail))


func widthsRead(text: string): Option[seq[int]] =
  ## tcidu le porsi gi'e liste lo klani be lo stuzi pe ro valsi ta'i lo porsi
  ##   .i dunda no da va'o lo nu le porsi cu se to'e curmi
  let reading = text.readStream
  if reading.is_read: some(reading.occurrences.mapIt(it.finish - it.start)) else: none(seq[int])


func selmahoRead(text: string): Option[seq[Option[Selmaho]]] =
  ## tcidu le porsi gi'e liste lo selma'o be lo valsi ta'i lo porsi
  ##   .i dunda no da va'o lo nu le porsi cu se to'e curmi
  let reading = text.readStream
  if reading.is_read: some(reading.occurrences.mapIt(it.reading.selmaho))
  else: none(seq[Option[Selmaho]])


func cmavoRead(text: string): Option[seq[string]] =
  ## tcidu le porsi gi'e liste lo valsi poi le genturfa'i cu tcidu ro valsi ta'i ke'a
  ##   .i dunda no da va'o lo nu le porsi cu se to'e curmi
  let reading = text.readStream
  if not reading.is_read: return none(seq[string])
  some(reading.occurrences.mapIt(if it.reading.is_word: $it.reading.tanru else: it.text))


func refusalRead(text: string): Option[(Refusal, int)] =
  ## tcidu le porsi gi'e dunda lo javni poi to'e curmi le porsi ku'o .e lo stuzi poi le javni cu
  ##     cusku ke'a
  ##   .i dunda no da va'o lo nu le porsi cu se tcidu
  let reading = text.readStream
  if reading.is_read: none((Refusal, int)) else: some((reading.refusal, reading.start))



#[ ni'o ni'o ni'o lo rapli javni ]#

func isLetteralConsonant(text: string): bool =
  ## jdice lo du'u le valsi cu seltai `Cy` gi'e sinxa lo zunsna to `CLL 4.2` .e `CLL 17.2` toi
  text.len == 2 and text[1] == 'y' and text[0] notin VOWELS_SYLLABLE & "'"


func pausesNeeded(words: openArray[string]): seq[Pause] =
  ## liste lo denpa poi lidne lo valsi pe lo porsi poi selci'a sepi'o lo kutle'u gi'e vasru no
  ##     brale'u
  ##   .i le denpa cu seljdi ja'i lo javni ta'i lo nu `CLL` cusku
  ##   .i lo denpa cu lidne lo valsi poi selkra lo karsna .a `y` to le cimoi javni pe `CLL 4.9` ge'u
  ##       .e `CLL 4.2` toi ku'o .e lo valsi poi se lidne zo y to `CLL 4.2` toi ku'o .e lo valsi poi
  ##       na seltai `Cy` gi'e se lidne lo valsi poi seltai `Cy` to le xamoi javni pe `CLL 4.9` toi
  for i, word in words:
    let is_needed =
      word[0] in VOWELS_SYLLABLE or (i > 0 and words[i - 1] == "y") or
      (i > 0 and words[i - 1].isLetteralConsonant and not word.isLetteralConsonant)
    result.add(if is_needed: Pause.Inferred else: Pause.Absent)


func isCommaAdmitted(word: string, at: int): bool =
  ## jdice lo du'u slaka bu poi lidne le lerfu pe le stuzi po'u `at` fendi lo slaka ta'i lo nu
  ##     `CLL 3.3` .e `CLL 3.4` cusku
  ##   .i ro pagbu poi lamji slaka bu gi'e selfa'o zoi gy. ' .gy. .a lo korbi be le valsi cu vasru
  ##       lo karsna .a `y` .a lo zunsna poi ka'e slaka
  ##   .i ji'a slaka bu na zvati lo jbini be re karsna
  ##   .i ne'i lo gismu .e lo lujvo .e lo cmavo re karsna cu zbasu lo karsna gunma
  let
    before = word[0 ..< at].rsplit('\'', maxsplit = 1)[^1]
    after = word[at .. ^1].split('\'', maxsplit = 1)[0]
    letters_syllabic = VOWELS_SYLLABLE & CONSONANTS_SYLLABIC
  before.anyIt(it in letters_syllabic) and after.anyIt(it in letters_syllabic) and
      not (word[at - 1] in VOWELS_SYLLABLE and word[at] in VOWELS_SYLLABLE)


func syllables(
    word: string, is_borrowing = false, is_name = false, breaks: openArray[int] = []
): seq[Slice[int]] =
  ## liste lo karsna pe ro slaka pe le valsi ta'i lo nu `CLL 3.4` jmina le karsna ne'i lo slaka
  ##   .i le nu jmina cu cfari bu'u lo zunle to `CLL 3.5` toi
  ##
  ## ni'o lo karsna gunma poi le romoi pagbu be ke'a cu sakli cu du pa slaka
  ##   .i lo karsna gunma poi le pamoi pagbu be ke'a cu sakli cu du pa slaka va'o lo nu le karsna
  ##       gunma cu krasi le valsi kei .a lo nu le valsi cu fu'ivla ja cmene
  ##   .i `iy` .e `uy` du pa slaka ne'i lo cmene po'o
  ##   .i ro drata karsna cu du pa slaka
  ##   .i slaka bu poi lidne lo lerfu pe `breaks` fendi re karsna to `CLL 3.5` toi
  var at = 0
  while at < word.len:
    if word[at] notin VOWELS_SYLLABLE:
      inc at
      continue
    let
      pair = word[at .. min(at + 1, word.high)]
      is_glide =
        (pair in DIPHTHONGS_ON and (at == 0 or is_borrowing or is_name)) or
        (pair in DIPHTHONGS_NAME and is_name)
      size = (if (pair in DIPHTHONGS_OFF or is_glide) and at + 1 notin breaks: 2 else: 1)
    result.add at .. at + size - 1
    at += size


func penultimate(word: string, is_borrowing: bool): int =
  ## dunda lo stuzi be le slaka poi le brivla cu basna ke'a ne'i lo slaka pe le valsi
  ##   .i le slaka cu lidne le romoi slaka
  ##   .i `y` na se kancu to `CLL 3.9` toi
  let spans = word.syllables(is_borrowing = is_borrowing)
  toSeq(0 .. spans.high).filterIt(word[spans[it].a] != 'y')[^2]


func isStressFit(words: openArray[string], kinds: openArray[Kind]): bool =
  ## jdice lo du'u lo nu basna pe le selci'avla noi basna le slaka po'o poi lidne le romoi slaka pe
  ##     le selci'avla cu zvati le slaka poi lidne le romoi slaka pe ro brivla pe le valsi
  ##   .i lo klesi pe ro valsi cu jdice lo du'u le valsi cu brivla to `D3 a` pe `#811` toi
  ##   .i `y` na se kancu to `CLL 3.9` toi
  let
    run = words.join("")
    spans = run.syllables
    counted = toSeq(0 .. spans.high).filterIt(run[spans[it].a] != 'y')
  var lo = 0
  for i, word in words:
    if kinds[i] != Kind.Cmavo:
      if counted.len < 2: return false
      if word.syllables[word.penultimate(false)].a + lo != spans[counted[^2]].a: return false
    lo += word.len
  true


func capitalized(word: string, span: Slice[int]): string =
  ## ciska le valsi
  ##   .i lo lerfu pe `span` barda
  ##   .i `CLL 3.9` sinxa lo slaka poi se basna ta'i lo nu lo karsna pe le slaka cu barda
  result = word
  for i in span: result[i] = result[i].toUpperAscii



#[ ni'o ni'o ni'o lo se cipra ]#

let  # lo valsi pe le liste
  # lo stuzi be ro gismu pe le liste ne'i le liste
  #   .i lo cmavo poi ponse lo rafsi cu selvi'u
  INDEXES_GISMU = block:
    var indexes: seq[Word]
    for i, entry in LIST_GISMU:
      if entry.word.isGismu: indexes.add Word(i)
    indexes
  WORDS_GISMU = INDEXES_GISMU.mapIt(it.entry.word)  ## ro gismu pe le liste

  # ro cmavo pe le ma'oste
  #   .i ku'i lo cmavo pe `ZOI` ge'u .e lo cmavo pe `FAhO` selvi'u
  #   .i `ZOI` sitna lo selci'a poi na lojbo to `CLL 19.10` toi
  #   .i `FAhO` fanmo le se ciska to `CLL 19.15` toi
  WORDS_CMAVO = block:
    var words: seq[string]
    for entry in LIST_CMAVO:
      if entry.selmaho notin {Selmaho.Zoi, Selmaho.Faho}: words.add entry.word
    words

  # lo selma'o poi le ma'oste cu dunda ke'a lo cmavo
  #   .i lo selma'o cu se tcidu fi le liste gi'e na se tcidu le genturfa'i to `CLL 20` toi
  LUT_SELMAHO_BY_CMAVO = block:
    var lut: Table[string, Selmaho]
    for entry in LIST_CMAVO: lut[entry.word] = entry.selmaho
    lut


proc drawLujvo(): seq[string] =
  ## cuxna lo lujvo sepi'o lo tsiju
  ##   .i le klani be le lujvo cu du `SAMPLES`
  ##   .i ro lujvo cu sinxa lo tanru poi vasru re gismu .a ci gismu pe le liste
  ##   .i `$` ciska le lujvo
  randomize(1)
  for _ in 1 .. SAMPLES:
    result.add $Tanru(parts: newSeqWith(rand(2 .. 3), INDEXES_GISMU.sample.toPart))


let  # lo cunjvo .e lo klesi be lo valsi
  WORDS_LUJVO = drawLujvo()
    ## lo cunjvo poi lo flalu cu tcidu ke'a
    ##   .i le lujvo cu selcu'a pa roi

  # lo klesi pe ro valsi pe ro girzu ja'i le girzu poi le valsi cu selkra ke'a
  #   .i le girzu cu du lo liste .a `$` to `CLL 4.2` bi'o `CLL 4.6` toi
  LUT_KIND_BY_WORD = block:
    var lut: Table[string, Kind]
    for word in WORDS_GISMU: lut[word] = Kind.Gismu
    for word in WORDS_CMAVO: lut[word] = Kind.Cmavo
    for word in WORDS_LUJVO: lut[word] = Kind.Lujvo
    lut


proc drawStreams(): seq[seq[string]] =
  ## cuxna lo porsi be lo valsi sepi'o lo tsiju
  ##   .i le klani be le porsi cu du `SAMPLES`
  ##   .i ro porsi cu vasru lo valsi
  ##   .i le klani be le valsi cu cmima li 1 bi'o `COUNT_WORDS_MAX`
  ##
  ## ni'o ro valsi cu gismu ja cmavo ja lujvo gi'e selcu'a fi ro valsi pe lo girzu pe vo'a
  ##   .i le ci klesi cu mintu lo ka selcu'a ta'i lo nu cunso
  randomize(0)
  for _ in 1 .. SAMPLES:
    var words: seq[string]
    for _ in 1 .. rand(1 .. COUNT_WORDS_MAX):
      words.add:
        case rand(2)
        of 0: WORDS_GISMU.sample
        of 1: WORDS_CMAVO.sample
        else: WORDS_LUJVO.sample
    result.add words


let STREAMS_RANDOM = drawStreams()
  ## lo cunpoi poi ro flalu cu tcidu ke'a
  ##   .i le porsi cu selcu'a pa roi


iterator wordsEach(): string =
  ## dunda ro gismu .e ro cmavo pe le liste
  ##   .i ba bo dunda ro cunjvo
  for word in WORDS_GISMU: yield word
  for word in WORDS_CMAVO: yield word
  for word in WORDS_LUJVO: yield word



suite "Chapter 3":
  test "Section 3.1":
    for c in "aeiou":
      # ja'i `CLL 3.1` lo brale'u cu sinxa lo nu basna
      check ($c.toUpperAscii).stressesRead == some(@[some(0)])  # `CLL 3.1`
    for c in tanru.LETTERS - {'\''} - {'a', 'e', 'i', 'o', 'u', 'y'}:  # ro zunsna
      # ja'i `CLL 3.9` le brale'u cu vasru su'o pa karsna
      check (c.toUpperAscii & "a").refusalRead == some((Refusal.Stress, 0))  # `CLL 3.9`
    for c in ['H', 'Q', 'W']:
      # zoi gy. h .gy. .e zoi gy. q .gy. .e zoi gy. w .gy. na cmima lo lerste pe `CLL 3.1`
      check (c & "a").refusalRead == some((Refusal.Letter, 0))  # `CLL 3.1`
    for c in char.low .. char.high:  # ro le 256 lerfu
      # ro lerfu pe `0` bi'o `9` cu sinxa pa cmavo pe `PA`
      #   .i ki'u bo le flalu cu bavykla le lerfu
      #   .i ji'a zoi gy. $ .gy. cu jdini sinxa to `D1 a` pe `#1003` toi
      #   .i ji'a zoi gy. + .gy. .e zoi gy. - .gy. .e zoi gy. ~ .gy. .e zoi gy. % .gy. cu sinxa lo
      #       namcu to `D4 b` pe `#1003` toi
      #   .i ji'a ro sinxa pe `CMAVO_MARKED` cu sinxa lo cmavo to `D1` pe `#1427` toi
      if c in tanru.LETTERS or c in MARKS_STREAM or c in {'0' .. '9', '$', '+', '-', '~', '%'}:
        continue
      if CMAVO_MARKED.anyIt(it[0] == $c): continue
      # ja'i lo lerste pe `CLL 3.1`
      check ("mi " & c & "a").refusalRead == some((Refusal.Letter, 3))  # `CLL 3.1`
    # ja'i `CLL 3.1` lo brale'u cu sinxa lo nu basna po'o
    check "Mi klama".refusalRead == some((Refusal.Stress, 0))  # `CLL 3.1`


  test "Section 3.3":
    # `CLL 3.3` .e `Example 3.1`
    check ".i.ai.i.ai.o".wordsRead == some(@["i", "ai", "i", "ai", "o"])  # `CLL 3.3`
    # `CLL 3.3`
    #   .i denpa bu cu selpu'i ne'i le selci'a
    check ".i.ai.i.ai.o".pausesRead == some(Pause.Written.repeat(5))  # `CLL 3.3`
    # ja'i `CLL 3.3` no kutle'u cu seltcu va'o lo nu denpa bu cu zvati
    #   .i le mupli cu selfi'i
    check "mi.klama".wordsRead == some(@["mi", "klama"])  # `CLL 3.3`
    # ja'i `CLL 3.3` le selci'a cu vasru re valsi gi'e na du pa valsi
    check "bri.vla".refusalRead == some((Refusal.Shape, 0))  # `CLL 3.3`
    check "mi klama i do klama".pausesRead ==
        some(@[Pause.Absent, Pause.Absent, Pause.Inferred, Pause.Absent, Pause.Absent])
          # ja'i `CLL 3.3` le genturfa'i cu facki lo denpa poi denpa bu na sinxa ke'a
          #   .i le mupli cu selfi'i
    # `CLL 3.3` .e `Example 3.2`
    #   .i pa cmene
    check ".i,ai,i,ai,on.".wordsRead == some(@["iaiiaion"])  # `CLL 3.3`
    # `CLL 3.3` .e `Example 3.4`
    #   .i pa cmene
    check ".i'ai'i'ai'on.".wordsRead == some(@["i'ai'i'ai'on"])  # `CLL 3.3`
    # ja'i `CLL 3.3` slaka bu cu zvati ne'i lo valsi po'o
    #   .i le mupli cu selfi'i
    check ",klama".refusalRead == some((Refusal.Comma, 0))  # `CLL 3.3`
    # ja'i `CLL 3.3` slaka bu cu fendi lo slaka
    check "kla,,ma".refusalRead == some((Refusal.Comma, 3))  # `CLL 3.3`
    # ja'i `CLL 3.3` `y` lidne lo denpa
    #   .i le mupli cu selkra lo nu lanli `#811`
    check "y,ku".refusalRead == some((Refusal.Comma, 1))  # `CLL 3.3`
    # ja'i `CLL 3.3` slaka bu na ka'e zvati lo stuzi be lo denpa
    #   .i le mupli cu selkra lo nu lanli `#811`
    check "ma,e".refusalRead == some((Refusal.Comma, 2))  # `CLL 3.3`
    # ja'i `CLL 3.9` `ia` du le slaka poi lidne le romoi slaka
    #   .i le mupli cu selfi'i
    check "crarcIae".wordsRead == some(@["crarciae"])  # `CLL 3.9`
    # ja'i `CLL 3.5` slaka bu cu fendi `ia`
    #   .i se ki'u bo le brale'u cu basna `crarcia`
    #   .i le mupli cu selfi'i
    check "crarcI,ae".wordsRead ==
        some(@["crarcia", "e"])  # `CLL 3.5`


  test "Section 3.4":
    # ja'i `CLL 3.4` lo karsna gunma cu du pa slaka
    #   .i le mupli cu selfi'i
    check "ka,i".refusalRead == some((Refusal.Comma, 2))  # `CLL 3.4`
    # ja'i `CLL 3.4` zoi gy. r .gy. slaka
    #   .i `Example 3.21`
    check "sai,r,goi".wordsRead == some(@["sairgoi"])  # `CLL 3.4`
    # ja'i `CLL 3.4` zoi gy. b .gy. na slaka
    #   .i le mupli cu selfi'i
    check "b,ridi".refusalRead == some((Refusal.Comma, 1))  # `CLL 3.4`
    # ja'i `CLL 3.4` lo zunsna poi slaka cu no roi se basna
    check "sai,R,goi".refusalRead == some((Refusal.Stress, 4))  # `CLL 3.4`
    # ja'i `CLL 3.4` lo karsna gunma cu du pa slaka
    #   .i se ki'u bo `brUa` na brivla to `CLL 4.3` toi
    #   .i le mupli cu selkra lo nu lanli `#811`
    check "brUa".refusalRead ==
        some((Refusal.Shape, 0))  # `CLL 3.4`
    # ja'i `CLL 3.4` `uy` du pa slaka ne'i lo cmene
    #   .i le mupli cu selkra lo nu lanli `#811`
    check "kUYn.".stressesRead == some(@[some(0)])  # `CLL 3.4`


  test "Section 3.5":
    for text in ["meiin.", "mei,in.", "me,iin."]:
      # `CLL 3.5` .e `Example 3.6` .e `Example 3.7`
      #   .i slaka bu cu zbasu no datyvla
      check text.wordsRead == some(@["meiin"])  # `CLL 3.5`
    # ja'i `CLL 3.5` `u` sepli `io` fi slaka bu
    #   .i le mupli cu selkra `Tatoeba`
    check ".nu,IOrk.".stressesRead == some(@[some(1)])  # `CLL 3.5`
    # `CLL 3.5` .e `Example 3.7`
    #   .i lo brale'u pe `CLL 4.8` zvati `ii`
    #   .i le mupli cu selkra lo nu lanli `#811`
    check "me,IIn.".stressesRead ==
        some(@[some(1)])  # `CLL 3.5`
    for text in [".i,UAin.", "da,UArnold."]:
      # ja'i `CLL 3.5` slaka bu cu fendi lo karsna
      #   .i le mupli cu selkra lo nu lanli `#811`
      check text.stressesRead == some(@[some(1)])  # `CLL 3.5`


  test "Section 3.9":
    check "pu,je,nai,ca,je,ba".wordsRead ==
        some(@["pu", "je", "nai", "ca", "je", "ba"])  # `CLL 3.9` .e `Example 3.18`
    check "pujenaicajeba".wordsRead ==
        "pu,je,nai,ca,je,ba".wordsRead  # `CLL 3.9` .e `Example 3.18` to slaka bu na bilga toi
    for (text, word) in [
      ("nin,mu", "ninmu"), ("fit,pri", "fitpri"), ("sair,goi", "sairgoi"),
      ("sai,r,goi", "sairgoi"), ("klez,ba", "klezba"), ("kle,zba", "klezba"),
    ]:
      check text.wordsRead == some(@[word])  # `CLL 3.9` .e `Example 3.19` bi'o bo `Example 3.22`
    for (text, word, nucleus) in [
      ("DI,ky,jvo", "dikyjvo", 0), ("BI,sy,dja", "bisydja", 0), ("BI,syd,ja", "bisydja", 0),
      ("da'UD,ja", "da'udja", 1), ("da'U,dja", "da'udja", 1),
    ]:
      # `CLL 3.9` .e `Example 3.23` .e `Example 3.28` .e `Example 3.29`
      check text.wordsRead == some(@[word])  # `CLL 3.9`
      # ja'i `CLL 3.9` le slaka poi lidne le romoi slaka
      #   .i `y` na se kancu
      check text.stressesRead == some(@[some(nucleus)])  # `CLL 3.9`
    for text in ["e'u bridi", "e'u BRI,di", "E'u BRI,di"]:
      check text.pausesRead == some(@[Pause.Inferred, Pause.Absent])  # `CLL 3.9` .e `Example 3.30`
    # `CLL 3.9` .e `Example 3.30`
    check "e'U.BRI,di".pausesRead == some(@[Pause.Inferred, Pause.Written])  # `CLL 3.9`
    check "e'U.BRI,di".stressesRead == some(@[some(1), some(0)])  # `CLL 3.9` .e `Example 3.30`
    # `CLL 3.9` .e `Example 3.30`
    #   .i le genturfa'i cu facki lo denpa poi denpa bu na sinxa ke'a to `CLL 3.3` toi
    check "e'U BRI,di".pausesRead ==
        some(@[Pause.Inferred, Pause.Inferred])  # `CLL 3.9`
    check "le re NObli PREnu".stressesRead ==
        some(@[none(int), none(int), some(0), some(0)])  # `CLL 3.9` .e `Example 3.31`
    check "le re no bliPREnu".wordsRead ==
        some(@["le", "re", "no", "bliprenu"])  # `CLL 3.9` .e `Example 3.32`
    check "le re no bliPREnu".stressesRead ==
        some(@[none(int), none(int), none(int), some(1)])  # `CLL 3.9` .e `Example 3.32`
    # ja'i `CLL 3.9` lo brivla cu basna le slaka poi lidne le romoi slaka
    #   .i le mupli cu selfi'i
    check "briDI".refusalRead == some((Refusal.Stress, 3))  # `CLL 3.9`
    # ja'i `CLL 3.9` zoi gy. y .gy. no roi se basna
    check "dikYjvo".refusalRead == some((Refusal.Stress, 3))  # `CLL 3.9`
    # ja'i `CLL 3.9` pa slaka po'o cu se basna
    #   .i le mupli cu selfi'i
    check "BrIdi".refusalRead == some((Refusal.Stress, 0))  # `CLL 3.9`
    check ".ARM,strong.".wordsRead == some(@["armstrong"])  # `CLL 3.9` .e `Example 3.24`
    # `CLL 3.9` .e `Example 3.24`
    #   .i le pamoi slaka
    check ".ARM,strong.".stressesRead == some(@[some(0)])  # `CLL 3.9`



suite "Chapter 4":
  test "Section 4.2":
    check ".iseci'i".wordsRead == some(@["i", "se", "ci'i"])  # `CLL 4.2` .e `Example 4.1`
    check ".iseci'i".pausesRead ==
        some(@[Pause.Written, Pause.Absent, Pause.Absent])  # `CLL 4.2` .e `Example 4.1`
    check ".iseci'i".selmahoRead ==
        some(@[some(Selmaho.I), some(Selmaho.Se), some(Selmaho.Pa)])  # `CLL 20` to ro cmavo toi
    # `CLL 4.2` .e `Example 4.2`
    check "punaijecanai".wordsRead == some(@["pu", "nai", "je", "ca", "nai"])  # `CLL 4.2`
    check "ki'e.u'e".wordsRead == some(@["ki'e", "u'e"])  # `CLL 4.2` .e `Example 4.3`
    # ja'i `CLL 4.2` le denpa cu stali
    check "ki'e.u'e".pausesRead == some(@[Pause.Absent, Pause.Written])  # `CLL 4.2`
    # `CLL 4.2` .e `Example 4.4`
    #   .i le cmavo cu cipma'o
    check "ki'e'u'e".wordsRead == some(@["ki'e'u'e"])  # `CLL 4.2`
    # `CLL 4.2` .e `Example 4.5`
    check "cy.ibu.abu".wordsRead == some(@["cy", "i", "bu", "a", "bu"])  # `CLL 4.2`
    check "cy.ibu.abu".pausesRead == some(@[
      Pause.Absent, Pause.Written, Pause.Absent, Pause.Written, Pause.Absent,
    ])  # `CLL 4.2` .e `Example 4.5` to le denpa cu bilga toi
    # `CLL 4.2` .e `Example 4.6`
    check ".e'o ko ko kurji".wordsRead == some(@["e'o", "ko", "ko", "kurji"])  # `CLL 4.2`
    check ".E'o ko ko KURji".stressesRead ==
        some(@[some(0), none(int), none(int), some(0)])  # `CLL 4.2` .e `Example 4.6`
    check "le re nanmu".wordsRead == some(@["le", "re", "nanmu"])  # `CLL 4.2` .e `Example 4.7`
    check "le RE. NANmu".pausesRead ==
        some(@[Pause.Absent, Pause.Absent, Pause.Written])  # `CLL 4.2` .e `Example 4.8`
    # ja'i `CLL 4.2` lo nu basna cu nitcu lo denpa to `CLL 3.3` toi
    check "le RE NANmu".pausesRead ==
        some(@[Pause.Absent, Pause.Absent, Pause.Inferred])  # `CLL 4.2`
    # `CLL 4.2`
    #   .i re slaka poi se basna cu penmi
    #   .i le mumoi javni pe `CLL 4.9`
    #   .i le mupli cu selfi'i
    check "le RE LE nanmu".pausesRead == some(@[
      Pause.Absent, Pause.Absent, Pause.Inferred, Pause.Inferred,
    ])
    check "LE re NANmu".pausesRead ==
        some(@[Pause.Absent, Pause.Absent, Pause.Absent])  # `CLL 4.2` .e `Example 4.9`
    check "le re NANmu".stressesRead ==
        some(@[none(int), none(int), some(0)])  # `CLL 4.2` .e `Example 4.10`
    # ja'i `CLL 4.2` zoi gy. .y. .gy. se lidne lo denpa gi'e lidne lo denpa
    check "mi .y. klama".pausesRead ==
        some(@[Pause.Absent, Pause.Written, Pause.Written])  # `CLL 4.2`
    # ja'i `CLL 4.2` le denpa cu se facki to `CLL 3.3` toi
    #   .i le mupli cu selfi'i
    check "mi y klama".pausesRead ==
        some(@[Pause.Absent, Pause.Inferred, Pause.Inferred])  # `CLL 4.2`


  test "Section 4.7":
    for (text, word) in [("bang,r,kore,a", "bangrkorea"), ("kuln,r,kore,a", "kulnrkorea")]:
      # `CLL 4.7` .e `Example 4.55` .e `Example 4.56`
      #   .i slaka bu cu fendi `ea` pe le fu'ivla
      check text.wordsRead == some(@[word])  # `CLL 4.7`


  test "Section 4.8":
    for (text, words) in [
      ("djim.", @["djim"]), ("djein.", @["djein"]), (".arnold.", @["arnold"]),
      ("pit.", @["pit"]), ("katrinas.", @["katrinas"]), ("kat,r,in.", @["katrin"]),
      ("katis.", @["katis"]), ("keit.", @["keit"]), ("djan. braun.", @["djan", "braun"]),
      ("djanbraun.", @["djanbraun"]), ("pav.", @["pav"]), ("sol.", @["sol"]),
      ("ralj.", @["ralj"]), ("nol.", @["nol"]),
    ]:
      check text.wordsRead == some(words)  # `CLL 4.8` .e `Example 4.57` bi'o bo `Example 4.70`
    # `CLL 4.8` cusku zoi gy. look like Lojban words la plas. .gy.
    check "laplas.".wordsRead == some(@["la", "plas"])  # `CLL 4.8`
    # `CLL 4.8` cusku zoi gy. misunderstood as .i la nas. .gy.
    check "ilanas.".wordsRead == some(@["i", "la", "nas"])  # `CLL 4.8`
    # `CLL 4.8` cusku zoi gy. cannot be misheard .gy.
    check "NEderlants.".stressesRead == some(@[some(0)])  # `CLL 4.8`
    # le cmeste pe `CLL 4.8`
    #   .i zoi gy. Elise .gy.
    check ".eLIS.".stressesRead == some(@[some(1)])  # `CLL 4.8`
    # `CLL 4.8`
    #   .i zoi gy. Lech Walesa .gy.
    check "lex. va,uensas.".wordsRead == some(@["lex", "vauensas"])  # `CLL 4.8`
    # `CLL 4.7` .e `Example 4.45`
    check "me la spagetis.".wordsRead == some(@["me", "la", "spagetis"])  # `CLL 4.7`


  test "Section 4.9":
    # le pamoi javni
    #   .i lo denpa cu fendi lo valsi
    check "bri.vla".refusalRead == some((Refusal.Shape, 0))  # le pamoi javni
    check ".i mi klama".pausesRead ==
        # le mupli cu selfi'i
        some(@[Pause.Written, Pause.Absent, Pause.Absent])  # le cimoi javni
    # le xamoi javni
    #   .i le mupli cu selfi'i
    check "cy klama".pausesRead == some(@[Pause.Absent, Pause.Inferred])  # le xamoi javni
    # le xamoi javni
    #   .i lo valsi poi se lidne cu seltai zoi gy. Cy .gy.
    #   .i le mupli cu selfi'i
    check "cy ky klama".pausesRead ==
        some(@[Pause.Absent, Pause.Absent, Pause.Inferred])  # le xamoi javni
    check "la djan cu klama".pausesRead == some(@[
      Pause.Absent, Pause.Absent, Pause.Inferred, Pause.Absent,
    # zo la lidne no denpa
    #   .i le mupli cu selfi'i
    ])  # le remoi javni .e le vomoi javni
    # le vomoi javni
    #   .i le mupli cu selfi'i
    check "mi djan".pausesRead == some(@[Pause.Absent, Pause.Inferred])  # le vomoi javni
    # zo doi
    check "doi djan".pausesRead == some(@[Pause.Absent, Pause.Absent])  # le vomoi javni
    # le mumoi javni
    #   .i slaka bu cu rinka lo nu `A` zvati le slaka poi lidne le romoi slaka
    #   .i le mupli cu selkra lo nu lanli `#811`
    check "ku,Arka broda".pausesRead ==
        some(@[Pause.Absent, Pause.Absent])  # `#811`
    # le zemoi javni
    #   .i le selci'a poi se sitna cu mulno
    #   .i `CLL 19.10`
    check "zoi gy. John .gy.".wordsRead ==
        some(@["zoi", "gy", "John", "gy"])  # `CLL 19.10`
    check "zoi gy. John .gy.".pausesRead == some(@[
      Pause.Absent, Pause.Absent, Pause.Written, Pause.Written,
    ])  # le zemoi javni to le selci'a poi se sitna cu se lidne lo denpa gi'e lidne lo denpa toi
    check "zo zoi".wordsRead == some(@["zo", "zoi"])  # ja'i `CLL 19.10` zo zo sitna zo zoi
    # ja'i `CLL 19.9` le valsi cu se sitna
    check "lo'u zoi le'u".wordsRead == some(@["lo'u", "zoi", "le'u"])  # `CLL 19.9`
    # ja'i `CLL 19.10` no koivla cu zvati
    #   .i le mupli cu selfi'i
    check "mi zoi".refusalRead == some((Refusal.Quotation, 3))  # `CLL 19.10`
    # le zemoi javni
    #   .i zo la'o ji'a
    #   .i le mupli cu selfi'i
    check "mi cusku la'o gy. Mary .gy.".wordsRead ==
        some(@["mi", "cusku", "la'o", "gy", "Mary", "gy"])  # le zemoi javni
    # `CLL 19.10` .e `Example 19.50`
    #   .i le koivla cu zvati le selci'a
    check "zoi gy. gyrations .gy.".refusalRead ==
        some((Refusal.Quotation, 8))  # `CLL 19.10`
    # `CLL 19.10`
    #   .i le mupli cu selfi'i
    check "zoi gy. never closes".refusalRead == some((Refusal.Quotation, 0))  # `CLL 19.10`
    # `CLL 19.10`
    #   .i le koivla cu du pa valsi po'o
    #   .i se ki'u bo le genturfa'i cu to'e curmi bu'u le remoi valsi
    #   .i ro mupli cu selfi'i
    for (text, start) in [
      ("zoi lenu a lenu", 6), ("mi zoi .abu a .abu", 9), ("zoi 5% a 5%", 5), ("zoi -3 a -3", 5),
    ]:
      check text.refusalRead == some((Refusal.Quotation, start))  # `CLL 19.10`
    # ja'i `CLL 19.15` zo fa'o fanmo le selci'a
    check "mi fa'o 日本".wordsRead == some(@["mi", "fa'o"])  # `CLL 19.15`
    check "mi fa'omi".wordsRead == some(@["mi", "fa'o"])  # `CLL 19.15` to pa selci'avla toi
    # ja'i `CLL 19.15` va'o lo nu zo fa'o na se sitna
    check "zo fa'o mi".wordsRead == some(@["zo", "fa'o", "mi"])  # `CLL 19.15`



func numberedRead(written: string): tuple[words, cmavo: seq[string], refused: Option[int]] =
  ## tcidu `written` ja'i `D1 a` pe `#991` .e `D5 c` pe `#1003` gi'e dunda lo valsi .e lo cmavo
  ##     .a le stuzi pe slaka bu poi se to'e curmi
  ##   .i ro lerfu pe `0` bi'o `9` cu du pa valsi
  ##   .i denpa bu poi zvati lo jbini be re lerfu cu du pa valsi
  ##   .i le cmavo pe le valsi cu du zo pi'e va'o lo nu le porsi be lo lerfu be'o poi vasru le valsi
  ##       cu vasru su'o re boi denpa bu
  ##   .i le porsi cu vasru lo lerfu .e denpa bu .e slaka bu poi zvati lo jbini be re lerfu
  ##   .i va'o lo drata le cmavo cu du zo pi
  ##   .i denpa bu poi na zvati lo jbini be re lerfu cu fendi
  ##   .i slaka bu poi se lidne pa lerfu gi'e lidne ci lerfu po'o cu du pa valsi
  ##   .i slaka bu poi na mapti la'e di'u cu se to'e curmi
  ##   .i le fancu cu ciska le javni ji'a gi'e pilno no fancu pe `stream.nim`
  func isInner(at: int): bool =
    ## jdice lo du'u le lerfu po'u `at` cu pagbu lo namcu
    at >= 0 and at < written.len and (written[at] in Digits or
      (written[at] in {'.', ','} and at > 0 and written[at - 1] in Digits and
        at + 1 < written.len and written[at + 1] in Digits))
  for at, c in written:
    case c
    of '0' .. '9':
      result.words.add $c
      result.cmavo.add LUT_CMAVO_BY_DIGIT[ord(c) - ord('0')]
    of '.':
      if not isInner(at): continue  # le denpa cu fendi
      var (first, last) = (at, at)  # le stuzi pe le namcu
      while isInner(first - 1): dec first
      while isInner(last + 1): inc last
      result.words.add "."
      result.cmavo.add(if written[first .. last].count('.') >= 2: "pi'e" else: "pi")
    of ',':
      var count = 0
      while at + 1 + count < written.len and written[at + 1 + count] in Digits: inc count
      if at == 0 or written[at - 1] notin Digits or count != 3:
        return (result.words, result.cmavo, some(at))
      result.words.add ","
      result.cmavo.add "ki'o"
    else: discard  # lo kutle'u cu fendi


func signedRead(pieces: openArray[string]): tuple[words: seq[string], refused: Option[int]] =
  ## tcidu le selci'a poi `pieces` zbasu ke'a ja'i `D1 a` .e `D2 a` .e `D3 a` pe `#1003`
  ##   .i dunda lo cmavo .a le stuzi pe le jdini sinxa poi se to'e curmi
  ##   .i ro pagbu cu cmima `MARKS_SIGNED`
  ##   .i lo jdini sinxa poi pencu pa namcu po'o cu sinxa lo jdini klani
  ##   .i ro namcu cu ponse su'e pa jdini sinxa ki'u lo nu lo jdini klani cu vasru lo valsi pe pa
  ##       sinxa po'o to `D2 a` toi
  ##   .i lo drata jdini sinxa cu se to'e curmi
  ##   .i ro lerfu po'u `a` cu du pa valsi
  ##   .i le fancu cu ciska le javni ji'a gi'e pilno no fancu pe `stream.nim`
  var
    starts: seq[int]  # le stuzi pe ro pagbu
    at = 0
    owners = -1.repeat(pieces.len)  # le jdini sinxa poi ponse ro lerfu ku'o .a `-1`
  for piece in pieces:
    starts.add at
    at += piece.len
  for k, piece in pieces:
    if piece notin ["$", "€", "¥"]: continue
    let
      is_after = k > 0 and pieces[k - 1] == "1"
      is_before = k + 1 < pieces.len and pieces[k + 1] == "1"
    if is_after == is_before: return (result.words, some(starts[k]))
    # le jdini sinxa cu ponse ro lerfu pe le namcu poi pencu ke'a
    var
      digits: seq[int]
      j = (if is_after: k - 1 else: k + 1)
    while j >= 0 and j < pieces.len and pieces[j] == "1":
      digits.add j
      j += (if is_after: -1 else: 1)
    if digits.anyIt(owners[it] >= 0): return (result.words, some(starts[k]))
    for d in digits: owners[d] = k
  for k, piece in pieces:
    if piece == "a": result.words.add "a"
    if piece != "1": continue
    let
      words =
        if owners[k] < 0: newSeq[string]()
        elif pieces[owners[k]] == "$": @["rupnu"]
        elif pieces[owners[k]] == "¥": @["ponjo", "ja", "jungo", "rupnu"]
        else: @["ronru'u"]
      is_first = k == 0 or pieces[k - 1] != "1"
      is_last = k == pieces.high or pieces[k + 1] != "1"
    if owners[k] >= 0 and is_first: result.words.add @["lo"] & words & @["be", "li"]
    result.words.add "pa"
    if owners[k] >= 0 and is_last: result.words.add @["be'o", "ku"]


func prefixedRead(pieces: openArray[string]): tuple[words: seq[string], refused: Option[int]] =
  ## tcidu le selci'a poi `pieces` zbasu ke'a ja'i `D2 a` .e `D3 a` .e `D4 b` .e `D6 b` .e `D7 c`
  ##     .e `D9 b` pe `#1003` gi'e dunda lo cmavo .a le stuzi pe le sinxa poi se to'e curmi
  ##   .i ro pagbu cu cmima `MARKS_PREFIXED`
  ##   .i le ralju pagbu be pa namcu cu porsi lo lerfu po'u `1` gi'e ka'e se lidne zoi gy. % .gy.
  ##   .ija le ralju pagbu cu du zoi gy. π .gy. .a zoi gy. ½ .gy.
  ##   .i zoi gy. - .gy. .a zoi gy. − .gy. cu ka'e lidne le ralju pagbu
  ##   .i ji'a lo jdini sinxa cu ka'e zvati lo jbini be le sinxa .e le ralju pagbu
  ##   .i zoi gy. - .gy. .e zoi gy. − .gy. cu se tcidu va'o lo nu no lerfu po'u `1` cu lidne le
  ##       sinxa kei .e lo nu le sinxa cu lidne le ralju pagbu .a lo jdini sinxa poi lidne le ralju
  ##       pagbu
  ##   .i zoi gy. % .gy. cu se tcidu va'o lo nu lo lerfu po'u `1` cu lidne le sinxa kei .e lo nu no
  ##       lerfu po'u `1` cu se lidne le sinxa
  ##   .i zoi gy. π .gy. .e zoi gy. ½ .gy. cu se tcidu va'o lo nu no lerfu po'u `1` cu pencu le
  ##       sinxa kei .e lo nu ro sinxa poi pencu le sinxa cu pagbu le namcu
  ##   .i lo jdini sinxa cu se tcidu va'o lo nu le sinxa cu pencu pa namcu po'o poi ponse no drata
  ##       jdini sinxa gi'e na vasru zoi gy. % .gy.
  ##   .i lo jdini klani cu vasru ro sinxa pe le namcu
  ##   .i ro lerfu po'u `a` cu du pa valsi
  ##   .i lo drata sinxa cu se to'e curmi
  ##   .i le fancu cu ciska le javni ji'a gi'e pilno no fancu pe `stream.nim`
  template isPiece(k: int, marks: openArray[string]): bool =
    ## jdice lo du'u le pagbu po'u `k` cu cmima `marks`
    k >= 0 and k < pieces.len and pieces[k] in marks
  template isDigit(k: int): bool = isPiece(k, ["1"])  ## lo lerfu po'u `1`
  template isPrefix(k: int): bool = isPiece(k, ["-", "−"])  ## lo sinxa poi lidne lo namcu
  template isConstant(k: int): bool = isPiece(k, ["π", "½"])  ## lo sinxa poi sinxa pa namcu
  template isCore(k: int): bool = isDigit(k) or isConstant(k)
    ## jdice lo du'u le pagbu po'u `k` cu krasi le ralju pagbu be lo namcu
  template isSign(k: int): bool = isPiece(k, ["-", "−", "%", "π", "½", "€"])  ## lo sinxa
  var
    starts: seq[int]  # le stuzi pe ro pagbu
    at = 0
    numbers: seq[Slice[int]]  # le pagbu pe ro namcu
    owned: seq[int]  # lo namcu poi lo jdini sinxa cu ponse ke'a
  for piece in pieces:
    starts.add at
    at += piece.len

  # facki ro namcu
  var first = 0  # le pamoi pagbu pe le namcu
  while first < pieces.len:
    let core =  # le pamoi pagbu pe le ralju pagbu
      if isCore(first): first
      elif isPrefix(first) and isCore(first + 1): first + 1
      elif isPrefix(first) and isPiece(first + 1, ["€"]) and isCore(first + 2): first + 2
      else: -1
    if core < 0:
      inc first
      continue
    var last = core
    if isDigit(core):
      while isDigit(last + 1): inc last
      if isPiece(last + 1, ["%"]) and not isDigit(last + 2): inc last
    numbers.add first .. last
    first = last + 1

  # to'e curmi le pamoi sinxa poi na mapti le javni
  for k, piece in pieces:
    var is_read = true
    case piece
    of "-", "−":
      is_read = not isDigit(k - 1) and
        (isCore(k + 1) or (isPiece(k + 1, ["€"]) and isCore(k + 2)))
    of "%": is_read = isDigit(k - 1) and not isDigit(k + 1)
    of "π", "½":
      is_read = not isDigit(k - 1) and not isDigit(k + 1) and
        (not isSign(k - 1) or isPiece(k - 1, ["-", "−", "€"])) and
        (not isSign(k + 1) or isPiece(k + 1, ["€"]))
    of "€":
      # lo namcu poi le sinxa cu pencu ke'a gi'a zvati ke'a
      var touched: seq[int]
      for n, span in numbers:
        if span.b == k - 1 or span.a == k + 1 or k in span: touched.add n
      # le namcu cu na vasru zoi gy. % .gy. to `D9 b` toi
      is_read = touched.len == 1 and touched[0] notin owned and
        pieces[numbers[touched[0]].b] != "%"
      owned.add touched
    else: discard
    if not is_read: return (result.words, some(starts[k]))

  # ciska le cmavo
  for k, piece in pieces:
    var number = none(int)  # le namcu poi vasru le pagbu
    for n, span in numbers:
      if k in span: number = some(n)
    let is_amount = number.isSome and number.get in owned
    if is_amount and k == numbers[number.get].a:
      result.words.add @["lo", "ronru'u", "be", "li"]
    case piece
    of "a": result.words.add "a"
    of "1": result.words.add "pa"
    of "-", "−": result.words.add "ni'u"
    of "%": result.words.add "ce'i"
    of "π": result.words.add "pai"
    of "½": result.words.add @["pa", "fi'u", "re"]
    else: discard  # lo kutle'u .e lo jdini sinxa
    if is_amount and k == numbers[number.get].b: result.words.add @["be'o", "ku"]


func isOpening(pieces: openArray[string], k: int): bool =
  ## jdice lo du'u lo kalri cu lidne le pagbu po'u `k`
  ##   .i le krasi be le selci'a be'o .e lo kutle'u .e lo sinxa poi krasi cu kalri
  ##   .i denpa bu cu galfi no da
  var j = k - 1
  while j >= 0 and pieces[j] == ".": dec j
  if j < 0 or pieces[j] == " " or pieces[j] == "(": return true
  pieces[j] in ["\"", "“"] and pieces.isOpening(j)


func markedRead(pieces: openArray[string]): string =
  ## ciska le selci'a poi `pieces` zbasu ke'a gi'e basti ro sinxa pe `CMAVO_MARKED` lo cmavo poi le
  ##     sinxa cu sinxa ke'a
  ##   .i ro pagbu cu cmima `MARKS_MARKED`
  ##   .i le fancu cu ciska le javni pe `D3` pe `#1427` ji'a gi'e pilno no fancu pe `stream.nim`
  for k, piece in pieces:
    let row = CMAVO_MARKED.mapIt(it[0]).find(piece)
    if row < 0:
      result.add piece
      continue
    let (_, opening, other) = CMAVO_MARKED[row]
    result.add " " & (if pieces.isOpening(k): opening else: other) & " "



suite "Internal: Stream":
  test "Each digit reads as word of PA that names it in 18.2, one word for each digit":
    for digit in '0' .. '9':
      let
        text = "li " & digit
        cmavo = LUT_CMAVO_BY_DIGIT[ord(digit) - ord('0')].readWord
      checkpoint text
      # pa valsi pe `PA` cu sinxa ro lerfu pe li 10
      check text.wordsRead == some(@["li", $digit])  # `CLL 18.2`
      check text.selmahoRead == some(@[some(Selmaho.Li), cmavo.selmaho])  # `CLL 18.2`
      check text.startsRead == some(@[0, 3])
    # lo lerfu pe li 10 cu fendi lo valsi poi lo lerfu pe la lojban. cu ciska ke'a
    check "li 1987".wordsRead == some(@["li", "1", "9", "8", "7"])
    check "li 1987".startsRead == some(@[0, 3, 4, 5, 6])
    check "li 1987".isSpanned
    check "li 1987".stressesRead == some(none(int).repeat(5))
    check "le 10moi".wordsRead == some(@["le", "1", "0", "moi"])
    check "pa3".wordsRead == some(@["pa", "3"])
    # le cipra po'u lo bavla'i cu cipra lo nu tcidu slaka bu .e denpa bu poi zvati lo jbini be re
    #     lerfu


  test "Period between two digits reads as pi in run with one period, comma before three as ki'o":
    # `Architect` jdice `D1 a` bu'u `#991`
    #   .i lo mupli po'u `CLL 18.6` .e `CLL 18.11` cu pilno zo pi .e zo ki'o ne'i lo namcu
    for (text, words, cmavo) in [
        ("li 3.14", @["li", "3", ".", "1", "4"], @["li", "ci", "pi", "pa", "vo"]),
        ("li 1,000", @["li", "1", ",", "0", "0", "0"], @["li", "pa", "ki'o", "no", "no", "no"]),
        ("li 1,234,567", @["li", "1", ",", "2", "3", "4", ",", "5", "6", "7"],
          @["li", "pa", "ki'o", "re", "ci", "vo", "ki'o", "mu", "xa", "ze"]),
        ("li 1,000.5", @["li", "1", ",", "0", "0", "0", ".", "5"],
          @["li", "pa", "ki'o", "no", "no", "no", "pi", "mu"]),
        ("le 1,000moi", @["le", "1", ",", "0", "0", "0", "moi"],
          @["le", "pa", "ki'o", "no", "no", "no", "moi"]),
        # slaka bu poi se lidne su'o vo lerfu cu du zo ki'o ji'a
        ("li 1234,567", @["li", "1", "2", "3", "4", ",", "5", "6", "7"],
          @["li", "pa", "re", "ci", "vo", "ki'o", "mu", "xa", "ze"])]:
      checkpoint text
      check text.wordsRead == some(words)  # `CLL 18.2`
      check text.cmavoRead == some(cmavo)  # `CLL 18.2`
      check text.startsRead == some(toSeq(0 ..< words.len).mapIt(if it == 0: 0 else: it + 2))
      check text.pausesRead == some(Pause.Absent.repeat(words.len))  # no denpa
    # slaka bu poi lidne lo drata be ci lerfu cu se to'e curmi to `CLL 3.3` toi
    for text in ["li 3,14", "li 1,2,3", "li 1,0000", "li 1,00"]:
      checkpoint text
      check text.refusalRead == some((Refusal.Comma, 4))  # `CLL 3.3`
    # denpa bu poi na zvati lo jbini be re lerfu cu sinxa lo denpa to `CLL 3.3` toi
    check "mi viska 3. do".pausesRead ==
      some(@[Pause.Absent, Pause.Absent, Pause.Absent, Pause.Written])  # `CLL 3.3`
    check "li .5".pausesRead == some(@[Pause.Absent, Pause.Written])  # `CLL 3.3`
    check "1.ai".pausesRead == some(@[Pause.Absent, Pause.Written])  # `CLL 3.3`


  test "Run of digits with two or more periods reads each period as pi'e":
    # `Architect` jdice `D5 c` bu'u `#1003`
    #   .i zo pi'e cu fendi lo pagbu be lo namcu to `CLL 18.10` toi
    #   .i lo mupli po'u `CLL 18.74` .e `CLL 18.76` cu pilno zo pi'e ne'i lo namcu poi vasru ci
    #       pagbu
    for (text, cmavo) in [
        ("li 1.2.3", @["li", "pa", "pi'e", "re", "pi'e", "ci"]),
        ("li 192.168.0.1",
          @["li", "pa", "so", "re", "pi'e", "pa", "xa", "bi", "pi'e", "no", "pi'e", "pa"]),
        ("li 1,000.2.3", @["li", "pa", "ki'o", "no", "no", "no", "pi'e", "re", "pi'e", "ci"]),
        # slaka bu cu pagbu le porsi
        #   .i se ki'u bo pa porsi cu vasru su'e pa boi zo pi
        ("li 1.2,000.3", @["li", "pa", "pi'e", "re", "ki'o", "no", "no", "no", "pi'e", "ci"]),
        # ro porsi pe pa selci'avla cu se tcidu ne'i vo'a
        ("li 1.2.3boi4.5",
          @["li", "pa", "pi'e", "re", "pi'e", "ci", "boi", "vo", "pi", "mu"]),
        ("li 1.2.3 .e li 4.5",
          @["li", "pa", "pi'e", "re", "pi'e", "ci", "e", "li", "vo", "pi", "mu"]),
        ("li -1.2.3%", @["li", "ni'u", "pa", "pi'e", "re", "pi'e", "ci", "ce'i"]),
        ("mi ponse €1.2.3", @["mi", "ponse", "lo", "ronru'u", "be", "li", "pa", "pi'e", "re",
          "pi'e", "ci", "be'o", "ku"]),
        # le namcu pe la .europas. cu se tcidu ta'i lo namcu poi vasru ci pagbu
        ("li 86.000.704", @["li", "bi", "xa", "pi'e", "no", "no", "no", "pi'e", "ze", "no", "vo"])]:
      checkpoint text
      check text.cmavoRead == some(cmavo)
      check text.isSpanned  # le flalu pe lo stuzi
    # le valsi cu vasru le stuzi pe denpa bu
    check "li 1.2.3".widthsRead == some(@[2, 1, 1, 1, 1, 1])
    # pa boi denpa bu po'o cu sinxa zo pi to `D1 a` pe `#991` toi
    check "li 1.5".cmavoRead == some(@["li", "pa", "pi", "mu"])
    check "li 18.10".cmavoRead == some(@["li", "pa", "bi", "pi", "pa", "no"])


  test "Each text of digits, periods, commas and spaces after li reads as D1 a and D5 c read it":
    # `Architect` jdice `D1 a` bu'u `#991` gi'e jdice `D5 c` bu'u `#1003`
    #   .i le flalu cu tcidu ro selci'a poi `MARKS_NUMBERED` cu zbasu ke'a
    #   .i `numberedRead` cu ciska le javni gi'e pilno no fancu pe `stream.nim`
    var
      count = 0
      written = @[""]  # ro selci'a poi le flalu cu tcidu ke'a ja'i le ni ke'a cu clani
    while written.len > 0:
      var longer: seq[string]
      for text in written:
        let (words, cmavo, refused) = text.numberedRead
        checkpoint "`li " & text & "`"
        if refused.isSome:
          # slaka bu poi na mapti `D1 a` cu se to'e curmi bu'u le stuzi pe vo'a
          let refusal = ("li " & text).refusalRead
          check refusal.isSome and refusal.get[1] == 3 + refused.get
        else:
          check ("li " & text).wordsRead == some(@["li"] & words)  # `CLL 18.2`
          check ("li " & text).cmavoRead == some(@["li"] & cmavo)
          check ("li " & text).isSignNamed  # ro valsi cu sinxa le lerfu poi sinxa ke'a
        inc count
        if text.len < LENGTH_NUMBERED_MOST:
          for mark in MARKS_NUMBERED: longer.add text & mark
      written = longer
    check count == COUNT_NUMBERED  # `IX.3`


  test "Currency sign that touches one number reads as lo, its words, be li, number, be'o ku":
    # `Architect` jdice `D1 a` .e `D2 a` .e `D3 a` bu'u `#1003`
    #   .i le jdini sinxa cu ka'e lidne le namcu gi'a se lidne le namcu
    for (sign, words) in SIGNS_RULED:
      for text in [sign & "5", "5" & sign]:
        checkpoint text
        check text.cmavoRead == some(@["lo"] & words & @["be", "li", "mu", "be'o", "ku"])
        check text.pausesRead == some(Pause.Absent.repeat(words.len + 6))  # no denpa
    let amount = @[
      "lo", "ronru'u", "be", "li", "bi", "xa", "ki'o", "no", "no", "no", "ki'o", "ze", "no", "vo",
      "pi", "ze", "mu", "be'o", "ku",
    ]
    check "mi ponse €86,000,704.75".cmavoRead == some(@["mi", "ponse"] & amount)
    check "86,000,704.75€ cu jdima".cmavoRead == some(amount & @["cu", "jdima"])
    # lo lerfu poi se lidne le jdini klani gi'a lidne le jdini klani cu pagbu no klani
    check "5€moi".cmavoRead == some(@["lo", "ronru'u", "be", "li", "mu", "be'o", "ku", "moi"])
    check "ponse€5".cmavoRead == some(@["ponse", "lo", "ronru'u", "be", "li", "mu", "be'o", "ku"])
    # re jdini sinxa poi lamji cu sinxa re jdini klani ki'u lo nu ro le sinxa cu pencu pa namcu
    let five = @["lo", "ronru'u", "be", "li", "mu", "be'o", "ku"]
    check "5€€5".cmavoRead == some(five & five)
    # denpa bu poi lidne le jdini sinxa cu zvati zo lo
    check "xy. €5".pausesRead == some(@[Pause.Absent, Pause.Written] & Pause.Absent.repeat(6))


  test "Words that a sign stands for take no bytes, at first and last byte of its number":
    # le valsi cu vasru no stuzi gi'e zvati lo korbi be le namcu
    #   .i se ki'u bo le porsi be lo valsi cu mintu le porsi be lo stuzi
    check "€5".startsRead == some(@[3, 3, 3, 3, 3, 4, 4])
    check "€5".widthsRead == some(@[0, 0, 0, 0, 1, 0, 0])
    check "5€".startsRead == some(@[0, 0, 0, 0, 0, 1, 1])
    check "5€".widthsRead == some(@[0, 0, 0, 0, 1, 0, 0])
    check "mi ponse ci ¥5".startsRead == some(@[0, 3, 9, 14, 14, 14, 14, 14, 14, 14, 14, 15, 15])
    for (sign, _) in SIGNS_RULED:
      for text in [sign & "5", "5" & sign, "mi ponse " & sign & "1,000.5 .e " & sign & "2"]:
        checkpoint text
        check text.isSpanned  # le flalu pe lo stuzi


  test "Stream refuses as Sign, at its byte, sign that touches no number, two, or signed number":
    # `Architect` jdice lo du'u lo jdini sinxa poi pencu no namcu .a re namcu cu se to'e curmi
    #     bu'u `#1003` ta'i `D3 a`
    #   .i ji'a ro namcu cu ponse su'e pa jdini sinxa ki'u lo nu lo jdini klani cu vasru lo valsi
    #       pe pa sinxa po'o to `D2 a` toi
    for (text, at) in [
        ("€", 0), ("li €", 3), ("5 €", 2), ("€ 5", 0), ("5€6", 1), ("$5$", 2), ("€$5", 0),
        ("5€$", 4), ("€a5", 0), ("£", 0), ("¢ 5", 0), ("5¥5", 1), ("mi $a", 3), ("moi€", 3),
        ("5a€", 2), ("€.5", 0), ("5.€", 2)]:
      checkpoint text
      check text.refusalNamed == some(("Sign", at))
    # slaka bu poi na mapti `D1 a` pe `#991` cu se to'e curmi pu le jdini sinxa
    check "5,€".refusalRead == some((Refusal.Comma, 1))  # `CLL 3.3`


  test "Each text of digits, letters, signs and spaces reads as rulings D1 a, D2 a and D3 a read":
    # `Architect` jdice `D1 a` .e `D2 a` .e `D3 a` bu'u `#1003`
    #   .i le flalu cu tcidu ro selci'a poi `MARKS_SIGNED` cu zbasu ke'a
    #   .i `signedRead` cu ciska le javni gi'e pilno no fancu pe `stream.nim`
    var
      count = 0
      # ro selci'a poi le flalu cu tcidu ke'a ja'i le ni ke'a cu clani
      written = @[newSeq[string]()]
    while written.len > 0:
      var longer: seq[seq[string]]
      for pieces in written:
        let
          text = pieces.join
          (words, refused) = pieces.signedRead
        checkpoint text
        if refused.isSome: check text.refusalNamed == some(("Sign", refused.get))
        else:
          check text.cmavoRead == some(words)
          check text.isSignNamed  # ro valsi cu sinxa le lerfu .a le sinxa poi sinxa ke'a
        inc count
        if pieces.len < LENGTH_SIGNED_MOST:
          for mark in MARKS_SIGNED: longer.add pieces & mark
      written = longer
    check count == COUNT_SIGNED  # `IX.3`


  test "Sign before a number reads as ma'u, ni'u or ji'i where its number follows, no digit before":
    # `Architect` jdice `D4 b` bu'u `#1003`
    #   .i `Architect` jdice `D7 c` bu'u `#1003` to le sinxa cu ka'e lidne lo sinxa pe le namcu .a
    #       lo jdini sinxa toi
    #   .i lo sinxa cu pagbu le namcu poi le sinxa cu lidne ke'a to `CLL 18.3` .e `CLL 18.9` toi
    #   .i lo mupli po'u `CLL 18.15` du lo'u ma'u ci'i le'u
    for (sign, word) in PREFIXES_RULED:
      for (text, cmavo) in [
          ("li " & sign & "5", @["li", word, "mu"]),
          ("li " & sign & "1,000.5", @["li", word, "pa", "ki'o", "no", "no", "no", "pi", "mu"]),
          ("mi" & sign & "5", @["mi", word, "mu"]), ("5 " & sign & "5", @["mu", word, "mu"]),
          ("li " & sign & "π", @["li", word, "pai"]), ("li " & sign & "∞", @["li", word, "ci'i"]),
          ("li " & sign & "½", @["li", word, "pa", "fi'u", "re"]),
          (sign & "$5", @["lo", "rupnu", "be", "li", word, "mu", "be'o", "ku"]),
          ("€" & sign & "5", @["lo", "ronru'u", "be", "li", word, "mu", "be'o", "ku"]),
          (sign & "€∞", @["lo", "ronru'u", "be", "li", word, "ci'i", "be'o", "ku"])]:
        checkpoint text
        check text.cmavoRead == some(cmavo)
        check text.isSpanned  # le flalu pe lo stuzi
      # le valsi cu vasru ro stuzi pe le sinxa
      check ("li " & sign & "5").widthsRead == some(@[2, sign.len, 1])
      # le sinxa poi na lidne lo namcu ku'o .a le sinxa poi se lidne lo lerfu pe `0` bi'o `9` cu se
      #     to'e curmi
      #   .i le tcila cu du le sinxa poi cfari bu'u le stuzi
      for (text, at) in [
          (sign, 0), ("li " & sign, 3), (sign & " 5", 0), ("5" & sign & "5", 1), ("5" & sign, 1),
          (sign & sign & "5", 0), (sign & "a5", 0), (sign & ".5", 0), (sign & "€", 0),
          (sign & "€-5", 0), (sign & "€€5", 0), ("5" & sign & "π", 1)]:
        checkpoint text
        check text.refusalSigned == some((at, text.character(at)))
      # lo kutle'u .e denpa bu poi na zvati lo jbini be re lerfu cu na fendi lo namcu
      #   .i se ki'u bo le valsi cu jorne le namcu poi lidne ke'a to `CLL 18.6` toi
      for (text, cmavo) in [
          ("li 5 " & sign & "3", @["li", "mu", word, "ci"]),
          ("li 5." & sign & "3", @["li", "mu", word, "ci"]),
          ("li 5%" & sign & "3", @["li", "mu", "ce'i", word, "ci"])]:
        checkpoint text
        check text.cmavoRead == some(cmavo)


  test "Percent sign reads as ce'i right after a digit, where no digit follows":
    # `Architect` jdice zo ce'i bu'u `#1003` ta'i `D4 b`
    #   .i `Architect` jdice le stuzi pe le sinxa bu'u `#1003` ta'i `D6 b`
    #   .i lo mupli po'u `CLL 18.10` cu pilno zo ce'i ba lo namcu
    for (text, cmavo) in [
        ("li 35%", @["li", "ci", "mu", "ce'i"]),
        ("li -2.5%", @["li", "ni'u", "re", "pi", "mu", "ce'i"]),
        ("le 35%moi", @["le", "ci", "mu", "ce'i", "moi"])]:
      checkpoint text
      check text.cmavoRead == some(cmavo)
      check text.isSpanned  # le flalu pe lo stuzi
    check "li 35%".widthsRead == some(@[2, 1, 1, 1])
    for (text, at) in [
        ("%", 0), ("li %", 3), ("5 %", 2), ("5%5", 1), ("%5", 0), ("5%%", 2), ("a%", 1),
        ("5.%", 2)]:
      checkpoint text
      check text.refusalSigned == some((at, text.character(at)))
    # lo kutle'u na fendi lo namcu to `CLL 18.6` toi
    check "li 5% 5".cmavoRead == some(@["li", "mu", "ce'i", "mu"])


  test "Constant sign reads as its words where no digit touches it, and only signs of its number":
    # `Architect` jdice le cmavo bu'u `#1003` ta'i `D4 b`
    #   .i `Architect` jdice le stuzi pe le sinxa bu'u `#1003` ta'i `D6 b` .e `D7 c`
    #   .i lo mupli po'u `CLL 18.7` .e `CLL 18.15` .e `CLL 18.18` cu pilno le cmavo
    for (sign, words) in CONSTANTS_RULED:
      for (text, cmavo) in [
          ("li " & sign, @["li"] & words), ("mi" & sign, @["mi"] & words),
          (sign & "moi", words & @["moi"])]:
        checkpoint text
        check text.cmavoRead == some(cmavo)
        check text.isSpanned  # le flalu pe lo stuzi
      # ro jdini sinxa cu ka'e pencu le sinxa to `D7 c` toi
      for (currency, names) in SIGNS_RULED:
        let (opening, closing) = (@["lo"] & names & @["be", "li"], @["be'o", "ku"])
        for (text, cmavo) in [
            (currency & sign, opening & words & closing),
            (sign & currency, opening & words & closing),
            ("-" & sign & currency, opening & @["ni'u"] & words & closing),
            (currency & "-" & sign, opening & @["ni'u"] & words & closing)]:
          checkpoint text
          check text.cmavoRead == some(cmavo)
          check text.isSpanned  # le flalu pe lo stuzi
      # le pamoi valsi cu vasru ro stuzi pe le sinxa
      #   .i ro drata valsi cu vasru no stuzi gi'e cfari bu'u le stuzi poi se lidne le sinxa
      check ("li " & sign).startsRead == some(@[0, 3] & (3 + sign.len).repeat(words.len - 1))
      check ("li " & sign).widthsRead == some(@[2, sign.len] & 0.repeat(words.len - 1))
      for (text, at) in [
          ("2" & sign, 1), (sign & "2", 0), (sign & sign, 0), ("5%" & sign, 2),
          (sign & "-5", 0), (sign & "%", 0), ("5€" & sign, 1), (sign & "€5", sign.len),
          ("€" & sign & "€", 3 + sign.len)]:
        checkpoint text
        check text.refusalSigned == some((at, text.character(at)))
    # lo kutle'u .e denpa bu poi na zvati lo jbini be re lerfu cu na fendi lo namcu to
    #     `CLL 18.6` toi
    #   .i se ki'u bo lo'u ci pa fi'u re le'u cu sinxa li 31 fi'u re lo'o to `CLL 18.3` toi
    check "li 3 ½".cmavoRead == some(@["li", "ci", "pa", "fi'u", "re"])
    check "li 5.π".cmavoRead == some(@["li", "mu", "pai"])


  test "Each word that a digit or a sign stands for names bytes of that digit or sign":
    # le ctuca pe la rictaigau cu jarco le smuni be ro valsi poi pa lerfu .a pa sinxa cu sinxa ke'a
    #   .i `Architect` jdice la'e di'u bu'u `#1101` ta'i `D3 a`
    #   .i ro valsi pe le jdini klani poi na valsi pe le sinxa cu sinxa no da
    for (text, signs) in [
        ("mi klama", @["", ""]), ("10", @["1", "0"]), ("1.5", @["1", ".", "5"]),
        ("1.2.3", @["1", ".", "2", ".", "3"]), ("1,000", @["1", ",", "0", "0", "0"]),
        ("50%", @["5", "0", "%"]), ("-3", @["-", "3"]), ("½", @["½", "½", "½"]),
        ("li π", @["", "π"]), ("$5", @["", "$", "", "", "5", "", ""]),
        ("5€", @["", "€", "", "", "5", "", ""]),
        ("¥5", @["", "¥", "¥", "¥", "¥", "", "", "5", "", ""]),
        ("-$5", @["", "$", "", "", "-", "5", "", ""]),
        ("$-5", @["", "$", "", "", "-", "5", "", ""]),
        ("$½", @["", "$", "", "", "½", "½", "½", "", ""])]:
      checkpoint text
      check text.signsRead == some(signs)
      check text.isSignNamed
    for words in STREAMS_RANDOM:
      let text = words.join(" ")
      checkpoint text
      if text.readStream.is_read: check text.isSignNamed  # lo valsi pe lo jbole'u cu sinxa no da


  test "Amount opens before the sign of its number":
    # `Architect` jdice `D2 a` bu'u `#1003` to le jdini klani cu vasru le namcu toi
    #   .i lo sinxa cu pagbu le namcu poi le sinxa cu lidne ke'a to `CLL 18.3` toi
    let amount = @["lo", "ronru'u", "be", "li", "ni'u", "mu", "be'o", "ku"]
    for (text, cmavo) in [
        ("-5€", amount), ("−5€", amount),
        ("mi ponse ~5¥", @["mi", "ponse", "lo", "ponjo", "ja", "jungo", "rupnu", "be", "li", "ji'i",
          "mu", "be'o", "ku"]),
        # le jdini sinxa cu pencu lo sinxa pe le namcu to `D7 c` toi
        ("€-5", amount), ("-€5", amount),
        ("$-5", @["lo", "rupnu", "be", "li", "ni'u", "mu", "be'o", "ku"])]:
      checkpoint text
      check text.cmavoRead == some(cmavo)
      check text.isSpanned  # le flalu pe lo stuzi
    check "-5€".startsRead == some(@[0, 0, 0, 0, 0, 1, 2, 2])
    check "-5€".widthsRead == some(@[0, 0, 0, 0, 1, 1, 0, 0])
    # le stuzi pe le jdini sinxa poi zvati le namcu cu zvati no valsi
    check "-€5".startsRead == some(@[0, 0, 0, 0, 0, 4, 5, 5])
    check "-€5".widthsRead == some(@[0, 0, 0, 0, 1, 1, 0, 0])
    check "€-5".startsRead == some(@[3, 3, 3, 3, 3, 4, 5, 5])
    # le jdini sinxa cu pencu pa namcu po'o to `D3 a` toi
    #   .i ro namcu cu ponse su'e pa jdini sinxa to `D2 a` toi
    #   .i ji'a le jdini sinxa poi pencu lo sinxa pe lo namcu cu pencu le namcu to `D7 c` toi
    for (text, at) in [
        ("5€-5", 1), ("5%€5", 2), ("-€-5", 0), ("€-€5", 4), ("-5€€", 5), ("€-", 0)]:
      checkpoint text
      check text.refusalSigned == some((at, text.character(at)))
    # lo jdini sinxa poi le namcu pe ke'a cu vasru zoi gy. % .gy. cu se to'e curmi to `D9 b` toi
    #   .i le stuzi pe le jdini sinxa cu se to'e curmi
    for (text, at) in [
        ("€5%", 0), ("$5%", 0), ("5%€", 2), ("-5%€", 3), ("-€5%", 1), ("€-5%", 0),
        ("€5%€5", 0), ("€5.5%", 0), ("€1,000%", 0), ("€5,00%", 0)]:
      checkpoint text
      check text.refusalSigned == some((at, text.character(at)))
    # lo jdini klani be li 0.05 cu se ciska ta'i lo lerfu po'o
    check "$0.05".cmavoRead ==
        some(@["lo", "rupnu", "be", "li", "no", "pi", "no", "mu", "be'o", "ku"])
    # lo kutle'u cu fendi re namcu
    check "5€ -5".cmavoRead ==
        some(@["lo", "ronru'u", "be", "li", "mu", "be'o", "ku", "ni'u", "mu"])
    check "5% €5".cmavoRead ==
        some(@["mu", "ce'i", "lo", "ronru'u", "be", "li", "mu", "be'o", "ku"])


  test "Each text of digits, letters, number signs and spaces reads as prefixedRead reads it":
    # `Architect` jdice `D4 b` .e `D2 a` .e `D3 a` .e `D9 b` bu'u `#1003`
    #   .i `Architect` jdice le stuzi pe zoi gy. % .gy. .e zoi gy. π .gy. .e zoi gy. ½ .gy. ta'i
    #       `D6 b`
    #   .i `Architect` jdice `D7 c` bu'u `#1003` to lo sinxa cu ka'e pencu lo drata sinxa pe le
    #       namcu toi
    #   .i le flalu cu tcidu ro selci'a poi `MARKS_PREFIXED` cu zbasu ke'a
    #   .i `prefixedRead` cu ciska le javni gi'e pilno no fancu pe `stream.nim`
    var
      count = 0
      # ro selci'a poi le flalu cu tcidu ke'a ja'i le ni ke'a cu clani
      written = @[newSeq[string]()]
    while written.len > 0:
      var longer: seq[seq[string]]
      for pieces in written:
        let
          text = pieces.join
          (words, refused) = pieces.prefixedRead
        checkpoint text
        if refused.isSome:
          check text.refusalSigned == some((refused.get, text.character(refused.get)))
        else:
          check text.cmavoRead == some(words)
          check text.isSpanned  # le flalu pe lo stuzi
          check text.isSignNamed  # ro valsi cu sinxa le lerfu .a le sinxa poi sinxa ke'a
        inc count
        if pieces.len < LENGTH_PREFIXED_MOST:
          for mark in MARKS_PREFIXED: longer.add pieces & mark
      written = longer
    check count == COUNT_PREFIXED  # `IX.3`


  test "Each quote mark and bracket reads as its cmavo, after a gap and after a word":
    # `D1` .e `D3` pe `#1427`
    for (sign, opening, other) in CMAVO_MARKED:
      checkpoint sign
      check (sign & "mi").cmavoRead == some(@[opening, "mi"])
      check ("mi " & sign & "mi").cmavoRead == some(@["mi", opening, "mi"])
      check ("mi" & sign & " mi").cmavoRead == some(@["mi", other, "mi"])
      # le sinxa cu fendi lo selci'avla
      check ("mi" & sign & "mi").cmavoRead == some(@["mi", other, "mi"])
      # lo lerfu .e lo namcu .e lo cmene cu pencu le sinxa
      check (sign & "5.5" & sign).cmavoRead == some(@[opening, "mu", "pi", "mu", other])
      check ("djan" & sign & "€5").cmavoRead.get[0 .. 2] == @["djan", other, "lo"]
      # ro kutle'u cu kalri
      for gap in Whitespace: check ("mi" & gap & sign).cmavoRead == some(@["mi", opening])
      # lo sinxa poi fanmo cu na kalri
      for closer in ["»", "”", ")", "]"]:
        check ("mi" & closer & sign).cmavoRead.get[2] == other


  test "Each text of marks, periods, spaces, words and digits reads as markedRead reads it":
    # `D3` pe `#1427`
    #   .i le flalu cu tcidu ro selci'a poi `MARKS_MARKED` cu zbasu ke'a
    #   .i `markedRead` cu ciska le javni gi'e pilno no fancu pe `stream.nim`
    var
      count = 0
      # ro selci'a poi le flalu cu tcidu ke'a ja'i le ni ke'a cu clani
      written = @[newSeq[string]()]
    while written.len > 0:
      var longer: seq[seq[string]]
      for pieces in written:
        let
          text = pieces.join
          spelled = pieces.markedRead
        checkpoint text
        check text.cmavoRead == spelled.cmavoRead
        check text.pausesRead == spelled.pausesRead  # `CLL 4.9`
        check text.isSignNamed  # ro valsi cu sinxa le lerfu .a le sinxa poi sinxa ke'a
        inc count
        if pieces.len < LENGTH_MARKED_MOST:
          for mark in MARKS_MARKED: longer.add pieces & mark
      written = longer
    check count == COUNT_MARKED  # `IX.3`


  test "Mark inside text that zoi quotes stays text, and mark at first end word of zoi is refused":
    # `D6` pe `#1427`
    check "zoi gy. \"a\" (b) .gy.".wordsRead == some(@["zoi", "gy", "\"a\" (b)", "gy"])
    check "la'o gy. \"a .gy. \"mi\"".cmavoRead ==
        some(@["la'o", "gy", "\"a", "gy", "lu", "mi", "li'u"])
    # le sinxa poi pencu le romoi koivla cu du le bavla'i valsi
    check "\"zoi gy. a gy\"".cmavoRead == some(@["lu", "zoi", "gy", "a", "gy", "li'u"])
    # le pamoi koivla cu nitcu lo denpa to le zemoi javni pe `CLL 4.9` toi
    check "zoi gy\"a\" gy".refusalRead == some((Refusal.Quotation, 4))
    # lo sinxa cu na koivla
    for text in ["zoi \"a\"", "zoi \" a \"", "zoi “ a ”", "la'o ( a )"]:
      check text.refusalRead == some((Refusal.Quotation, 1 + text.find(' ')))
    # zo zo .e zo lo'u sitna le cmavo poi le sinxa cu sinxa ke'a
    check "zo \" lo'u (mi) le'u".cmavoRead ==
        some(@["zo", "lu", "lo'u", "to", "mi", "toi", "le'u"])


  test "Reading goes on past each refused word as reading again from first byte does":
    # ro nu tcidu poi cfari bu'u le pamoi lerfu cu jicmu le nu karbi
    privateAccess(ProgressStream)
    var
      rng = initRand(SEED_RESUMED)
      texts = TEXTS_RESUMED.toSeq
      kept: WordsKept
      count = 0
    for k in 0 ..< SAMPLES_RESUMED: texts.add rng.textMarked
    for text in texts:
      checkpoint text
      var
        blanked = text
        progress = initProgressStream(is_lohu = false)
      while true:
        var fresh = initProgressStream(is_lohu = false)
        let
          resumed = progress.advance(kept, blanked, text)
          repeated = fresh.advance(kept, blanked, text)
        check resumed.isSome == repeated.isSome
        if resumed.isNone or repeated.isNone:
          check $progress.occurrences == $fresh.occurrences  # `Reading` ponse no nu karbi
          break
        check resumed.get.refusal == repeated.get.refusal
        check resumed.get.start == repeated.get.start and resumed.get.detail == repeated.get.detail
        for i in blanked.writtenAt(resumed.get.start): blanked[i] = ' '
        inc count
    check count >= FLOOR_RESUMED  # `IX.3`


  test "Bytes read grow with length of text, past every refused word":
    # le nu tcidu cu cfari bu'u lo stuzi poi le pu nu tcidu cu sisti bu'u ke'a
    #   .i le te kancu cu te kancu ro lerfu poi zvati lo jbini be le re stuzi
    privateAccess(ProgressStream)
    privateAccess(PlaceStream)
    var kept: WordsKept
    for unit in UNITS_REFUSED:
      let text = unit.repeat(COUNT_UNITS_REFUSED)
      var
        blanked = text
        progress = initProgressStream(is_lohu = false)
        count = 0
      while true:
        let
          first = progress.place.at
          refused = progress.advance(kept, blanked, text)
        if refused.isNone: break
        count += refused.get.start - first
        for i in blanked.writtenAt(refused.get.start): blanked[i] = ' '
      checkpoint unit
      # lo lerfu poi se to'e curmi cu ka'e romoi le pagbu poi le bavla'i nu tcidu cu cfari bu'u ke'a
      check count <= 2 * text.len  # `advance` pe `stream.nim`


  test "Words joined by spaces read as readWord reads each, at byte where each opens":
    var count = 0
    for words in STREAMS_RANDOM:
      let text = words.join(" ")
      # ja'i `CLL 3.3` lo kutle'u cu fendi lo valsi
      #   .i lo se tcidu cu mintu lo selci'a
      check text.wordsRead == some(words)  # `CLL 3.3`
      var
        starts: seq[int]
        at = 0
      for word in words:
        starts.add at
        at += word.len + 1
      check text.startsRead == some(starts)  # `CLL 3.3` to lo stuzi be ro valsi toi
      let reading = text.readStream
      if not reading.is_read: continue
      for i, occurrence in reading.occurrences:
        # `CLL 4.2` bi'o `CLL 4.6`
        #   .i lo klesi pe le girzu
        check occurrence.reading.kind == LUT_KIND_BY_WORD[words[i]]  # `CLL 4.2`
        if occurrence.reading.kind != Kind.Cmavo: continue
        # `CLL 20`
        #   .i lo selma'o poi le ma'oste cu dunda ke'a
        check occurrence.reading.selmaho ==
            some(LUT_SELMAHO_BY_CMAVO[words[i]])  # `CLL 20`
      inc count
    check count == SAMPLES  # `Article IX.3` to le bandu cu ralte ro porsi toi


  test "Written word read before gives words that it gives when read anew, at its new place":
    # `readStream` cu ralte lo valsi va'o pa selci'a po'o
    privateAccess(ProgressStream)
    var
      kept: WordsKept
      count = 0
    for round in 0 .. 1:
      for words in STREAMS_RANDOM:
        for joint in [" ", ""]:
          let
            text = words.join(joint)
            reading = text.readStream
          var progress = initProgressStream(is_lohu = false)
          let refused = progress.advance(kept, text, text)
          checkpoint text
          check refused.isNone == reading.is_read  # `addWordsKept`
          if not reading.is_read: continue
          check $progress.occurrences == $reading.occurrences  # `addWordsKept`
          for occurrence in progress.occurrences:
            check text[occurrence.start ..< occurrence.finish] == occurrence.text  # `CLL 3.3`
          inc count
    check count >= SAMPLES  # `Article IX.3`


  test "List of written words empties at its limit, and each word reads on as when read anew":
    # no selci'a pe le selci'agri cu vasru so'i valsi banzu lo nu klama le jimte
    privateAccess(WordsKept)
    var
      kept: WordsKept
      occurrences: seq[Occurrence]
      refused: ReadingStream
    for n in 0 .. WORDS_KEPT_MOST:
      let name = nameBuilt(n)
      check occurrences.addWordsKept(kept, refused, name, 0, name.len)  # `WORDS_KEPT_MOST`
      if kept.words.len == WORDS_KEPT_MOST: check n == WORDS_KEPT_MOST - 1  # `WORDS_KEPT_MOST`
    check kept.words.len == 1 and kept.places.len == 1  # `WORDS_KEPT_MOST`
    for n in [WORDS_KEPT_MOST, 0]:
      let name = nameBuilt(n)
      var anew: seq[Occurrence]
      occurrences.setLen(0)
      check occurrences.addWordsKept(kept, refused, name, 0, name.len)  # `addWordsKept`
      check anew.addWordsWritten(refused, name, 0, name.len)  # `addWordsWritten`
      check $occurrences == $anew  # `addWordsKept`


  test "Each word ends past its last letter, and bytes it spans spell it":
    for words in STREAMS_RANDOM:
      for joint in [" ", ".", " . "]:
        # ja'i `CLL 3.3` lo sinxa cu fendi lo valsi gi'e zvati no valsi
        check words.join(joint).isSpanned  # `CLL 3.3`
    for text in WRITTEN_SPANNED:
      checkpoint text
      # `WRITTEN_SPANNED`
      #   .i slaka bu .e lo brale'u poi zvati lo valsi ku'o .e lo nu sitna
      check text.isSpanned  # `WRITTEN_SPANNED`


  test "Period between words reads as space, and writes pause before each":
    var count = 0
    for words in STREAMS_RANDOM:
      for joint in [".", " .", ". ", " . "]:
        let text = words.join(joint)
        # ja'i `CLL 3.3` no kutle'u cu seltcu va'o lo nu denpa bu cu zvati
        check text.wordsRead == some(words)  # `CLL 3.3`
        let pauses = text.pausesRead
        if pauses.isNone: continue
        # ja'i `CLL 3.3` denpa bu cu sinxa lo denpa
        check pauses.get[1 .. ^1].allIt(it == Pause.Written)  # `CLL 3.3`
        inc count
    check count == 4 * SAMPLES  # `Article IX.3` to le bandu cu ralte ro porsi pe ro jorne toi


  test "Pause is inferred where rule of 4.9 needs one, and absent elsewhere":
    for words in STREAMS_RANDOM:
      # le cimoi javni .e le xamoi javni pe `CLL 4.9`
      #   .i `CLL 4.2`
      check words.join(" ").pausesRead == some(words.pausesNeeded)  # `CLL 4.9`


  test "Stressed last syllable takes pause before brivla, or before stressed first syllable":
    var count = 0
    for words in STREAMS_RANDOM:
      var
        written: seq[string]
        is_stressed_last: seq[bool]
      for word in words:
        let is_marked =
          LUT_KIND_BY_WORD[word] == Kind.Cmavo and word[word.syllables[^1].a] != 'y'
        written.add(if is_marked: word.capitalized(word.syllables[^1]) else: word)
        is_stressed_last.add is_marked
      var pauses = words.pausesNeeded
      for i in 1 .. words.high:
        let
          is_brivla = LUT_KIND_BY_WORD[words[i]] in {Kind.Gismu, Kind.Lujvo}
          is_stressed_first = is_stressed_last[i] and words[i].syllables.len == 1
        if not is_stressed_last[i - 1] or not (is_brivla or is_stressed_first): continue
        if pauses[i] == Pause.Absent: inc count
        pauses[i] = Pause.Inferred
      # le mumoi javni pe `CLL 4.9`
      #   .i ja'i `CLL 4.2` re nu basna cu penmi
      check written.join(" ").pausesRead == some(pauses)  # `CLL 4.9`
    # le bandu cu ralte lo nu le javni cu se cipra
    check count >= FLOOR_STRESS  # `Article IX.3`


  test "Comma breaking syllables changes no word, and other comma is refused at its byte":
    var count_read, count_refused = 0
    for word in wordsEach():
      for at in 1 ..< word.len:
        let text = word[0 ..< at] & "," & word[at .. ^1]
        if word.isCommaAdmitted(at):
          # ja'i `CLL 3.3` slaka bu po'o na ka'e rinka lo nu re valsi cu frica
          check text.wordsRead == some(@[word])  # `CLL 3.3`
          inc count_read
        else:
          check text.refusalRead == some((Refusal.Comma, at))  # `CLL 3.3` .e `CLL 3.4`
          inc count_refused
    check count_read >= FLOOR_COMMA_READ  # `Article IX.3` to le bandu cu ralte so'e lo selcu'a toi
    # `Article IX.3`
    #   .i le bandu cu ralte lo nu lo nu to'e curmi cu se cipra
    check count_refused >= FLOOR_COMMA_REFUSED  # `Article IX.3`


  test "Without capital, comma changes no word that text without it reads":
    var count, count_kept = 0
    for word in @WORDS_BORROWED & @WORDS_NAMED:
      let texts = word.wordsRead
      if texts.isNone: continue
      for at in 1 ..< word.len:
        if '\'' in [word[at - 1], word[at]]: continue
        let words = (word[0 ..< at] & "," & word[at .. ^1]).wordsRead
        # ja'i `CLL 3.3` lo valsi no roi frica ki'u slaka bu po'o
        #   .i `CLL 3.3` cusku zoi gy. differ solely because of .gy.
        check words.isNone or words == texts  # `CLL 3.3`
        inc count
        if words.isSome: inc count_kept
    # `Article IX.3`
    #   .i le bandu cu ralte ro lerfu po'u slaka bu pe ro valsi
    check count == COUNT_COMMA_MARKED  # `Article IX.3`
    # `Article IX.3`
    #   .i le bandu cu ralte lo nu slaka bu poi se tcidu cu se cipra
    check count_kept >= FLOOR_COMMA_KEPT  # `Article IX.3`


  test "Comma grouping vowels of cmene, with capital on each syllable, reads that cmene so":
    var count = 0
    for word in WORDS_GROUPED:
      for at in 1 ..< word.len:
        if word[at - 1] notin VOWELS_SYLLABLE or word[at] notin VOWELS_SYLLABLE: continue
        for k, span in word.syllables(is_name = true, breaks = [at]):
          let
            marked = word.capitalized(span)
            text = marked[0 ..< at] & "," & marked[at .. ^1]
          # ja'i `CLL 3.5` slaka bu cu fendi lo karsna pe pa cmene
          check text.wordsRead == some(@[word])  # `CLL 3.5`
          # ja'i `CLL 4.8` lo brale'u cu ralte lo nu basna
          #   .i `CLL 4.8` cusku zoi gy. to preserve .gy.
          check text.stressesRead == some(@[some(k)])  # `CLL 4.8`
          inc count
    check count == COUNT_GROUPED  # `Article IX.3` to le bandu cu ralte ro slaka pe ro nu fendi toi


  test "Stress comma leaves penultimate takes no pause before brivla after it":
    var count = 0
    for word in WORDS_BORROWED:
      for at in 1 ..< word.len:
        if word[at - 1] notin VOWELS_SYLLABLE or word[at] notin VOWELS_SYLLABLE: continue
        let spans = word.syllables(is_borrowing = true, breaks = [at])
        if spans.len < 2: continue
        let
          marked = word.capitalized(spans[^2])
          text = marked[0 ..< at] & "," & marked[at .. ^1] & " broda"
          pauses = text.pausesRead
        if pauses.isNone: continue  # slaka bu cu fendi no slaka poi lo fu'ivla cu curmi ke'a
        # le mumoi javni pe `CLL 4.9` nitcu lo romoi slaka poi se basna
        check pauses.get[1] == Pause.Absent  # `CLL 4.9`
        inc count
    # `Article IX.3`
    #   .i le bandu cu ralte lo nu lo fu'ivla poi se basna cu se cipra
    check count >= FLOOR_COMMA_STRESS  # `Article IX.3`


  test "Comma between two cmavo that need pause is refused at comma":
    var count = 0
    randomize(4)
    for _ in 1 .. SAMPLES_COMMA_PAUSE:
      let words = @[WORDS_CMAVO.sample, WORDS_CMAVO.sample]
      if words.pausesNeeded[1] == Pause.Absent or words.anyIt('.' in it): continue
      # ja'i `CLL 3.3` slaka bu na ka'e selba'u ta'i lo denpa
      #   .i `CLL 3.3` cusku zoi gy. cannot be pronounced as pause .gy.
      check (words[0] & "," & words[1]).refusalRead ==
          some((Refusal.Comma, words[0].len))  # `CLL 3.3`
      inc count
    # `Article IX.3`
    #   .i le bandu cu ralte lo nu lo denpa cu se cipra
    check count >= FLOOR_COMMA_PAUSE  # `Article IX.3`


  test "Capital on penultimate syllable of brivla reads, and on any other never reads as it":
    var count_read, count_refused, count_other = 0
    for word in concat(WORDS_GISMU, WORDS_LUJVO):  # ro gismu .e ro cunjvo
      let
        spans = word.syllables
        counted = toSeq(0 .. spans.high).filterIt(word[spans[it].a] != 'y')
      for k, span in spans:
        let text = word.capitalized(span)
        if k == counted[^2]:
          # ja'i `CLL 3.9` le slaka poi lidne le romoi slaka
          #   .i `y` na se kancu
          check text.stressesRead == some(@[some(k)])  # `CLL 3.9`
          inc count_read
          continue
        let reading = text.readStream
        if not reading.is_read:
          # ja'i `CLL 3.9` le nu to'e curmi cu zvati le brale'u
          #   .i ja ja'i `CLL 4.1` lo datyvelfendi cu mintu
          check (reading.refusal == Refusal.Stress and reading.start == span.a) or
              reading.refusal == Refusal.Split  # `CLL 3.9`
          inc count_refused
          continue
        let texts = reading.occurrences.mapIt(it.text)
        # ja'i `CLL 3.9` lo nu basna poi na drani cu rinka lo srera
        #   .i `CLL 3.9` cusku zoi gy. errors in word resolution .gy.
        check texts != @[word]  # `CLL 3.9`
        check texts.join("") == word  # ja'i `CLL 4.1` lo datyvla cu fendi lo lerfu pe le valsi
        for occurrence in reading.occurrences:
          if occurrence.stress.isNone or occurrence.reading.kind notin KINDS_BRIVLA: continue
          let is_borrowing = occurrence.reading.kind == Kind.Fuhivla
          # ja'i `CLL 3.9` le brale'u cu mapti le brivla poi se tcidu
          check occurrence.stress ==
              some(occurrence.text.penultimate(is_borrowing))  # `CLL 3.9`
        inc count_other
    # `Article IX.3`
    #   .i ne'i ro valsi pa nu basna cu se tcidu
    check count_read == WORDS_GISMU.len + WORDS_LUJVO.len  # `Article IX.3`
    # `Article IX.3`
    #   .i le bandu cu ralte lo nu lo nu to'e curmi cu se cipra
    check count_refused >= FLOOR_STRESS_REFUSED  # `Article IX.3`
    # `Article IX.3`
    #   .i le bandu cu ralte lo nu lo datyvla cu se cipra
    check count_other >= FLOOR_STRESS_OTHER  # `Article IX.3`


  test "Capital on syllable of word holding on-glide reads one brivla on penultimate alone":
    var count, count_read = 0
    for pair in DIPHTHONGS_ON:
      for frame in FRAMES_GLIDE:
        let
          word = frame.replace("_", pair)
          spans = word.syllables(is_borrowing = true)
        for k, span in spans:
          let reading = word.capitalized(span).readStream
          inc count
          if not reading.is_read or reading.occurrences.len != 1: continue
          if reading.occurrences[0].reading.kind notin KINDS_BRIVLA: continue
          # ja'i `CLL 3.4` lo karsna gunma cu du pa slaka
          #   .i ja'i `CLL 3.9` le slaka poi lidne le romoi slaka
          check k == spans.len - 2  # `CLL 3.4`
          inc count_read
    # le bandu cu ralte ro slaka pe ro greku
    check count == COUNT_GLIDE_CAPITALS  # `Article IX.3`
    # `Article IX.3`
    #   .i le bandu cu ralte lo nu lo brivla cu se cipra
    check count_read >= FLOOR_GLIDE_READ  # `Article IX.3`


  test "Capital on each syllable of cmene holding iy or uy stresses that syllable":
    var count = 0
    for pair in DIPHTHONGS_NAME:
      for frame in FRAMES_NAME:
        let word = frame.replace("_", pair)
        for k, span in word.syllables(is_name = true):
          # `CLL 3.4`
          #   .i ja'i `CLL 3.9` ro slaka cu ka'e se basna
          check word.capitalized(span).stressesRead == some(@[some(k)])  # `CLL 3.4`
          inc count
    # le bandu cu ralte ro slaka pe ro greku
    check count == COUNT_NAME_CAPITALS  # `Article IX.3`


  test "Capital on any vowel of cmavo stresses that syllable, and capital on y is refused":
    for word in WORDS_CMAVO:
      for k, span in word.syllables:
        let text = word.capitalized(span)
        if word[span.a] == 'y':
          # ja'i `CLL 3.9` zoi gy. y .gy. no roi se basna
          check text.refusalRead == some((Refusal.Stress, span.a))  # `CLL 3.9`
        else:
          # ja'i `CLL 3.9` ro slaka pe lo cmavo cu ka'e se basna
          check text.stressesRead == some(@[some(k)])  # `CLL 3.9`


  test "Words needing no pause, written together, read back as them where brivla stands last":
    var count_joined, count_other = 0
    randomize(2)
    for _ in 1 .. SAMPLES_JOINED:
      var words: seq[string]
      for i in 1 .. rand(2 .. 3):
        words.add(if i == 1 or rand(1) == 0: WORDS_CMAVO.sample else: WORDS_GISMU.sample)
      if words.pausesNeeded[1 .. ^1].anyIt(it != Pause.Absent): continue
      let
        text = words.join("")
        texts = text.wordsRead
      if words.isStressFit(words.mapIt(LUT_KIND_BY_WORD[it])):
        # `D3 a` pe `#811`
        #   .i ja'i `CLL 4.1` pa ve fendi po'o
        check texts == some(words) or texts == some(@[text])  # `#811`
        if texts == some(words): inc count_joined
      else:
        # `D3 a` pe `#811`
        #   .i lo brivla poi lidne lo fanmo cu nitcu lo brale'u
        check texts != some(words)  # `#811`
        inc count_other

      # lo brale'u pe ro brivla cu sinxa ro nu basna
      #   .i se ki'u bo le genturfa'i cu raptcidu le valsi
      var marked: seq[string]
      for word in words:
        if LUT_KIND_BY_WORD[word] == Kind.Cmavo:
          marked.add word
          continue
        marked.add word.capitalized(word.syllables[word.penultimate(false)])
      # `D3 a` pe `#811`
      #   .i ja'i `CLL 3.9` lo brale'u cu sinxa lo nu basna
      check marked.join("").wordsRead == some(words)  # `#811`
    # `Article IX.3`
    #   .i le bandu cu ralte lo porsi poi selraptcidu
    check count_joined >= FLOOR_JOINED  # `Article IX.3`
    # `Article IX.3`
    #   .i le bandu cu ralte lo nu lo brivla poi lidne lo fanmo cu se cipra
    check count_other >= FLOOR_JOINED_OTHER  # `Article IX.3`


  test "Stream of marks alone reads as no words":
    for text in ["", " ", ".", " .\t. \n"]:
      # ja'i `CLL 3.3` lo sinxa cu fendi lo valsi gi'e na valsi
      check text.wordsRead == some(newSeq[string]())  # `CLL 3.3`


  test "Refusal names byte where offending word opens":
    # le cimoi javni pe `CLL 4.9`
    #   .i lo ve fendi cu mintu
    #   .i le mupli cu selfi'i
    check "mi klama iai".refusalRead == some((Refusal.Split, 9))  # `CLL 4.9`
    # `CLL 4.7`
    #   .i le mupli cu selfi'i
    check "mi klama ktraile".refusalRead == some((Refusal.Cluster, 9))  # `CLL 4.7`
    # ja'i `CLL 3.4` le valsi cu vasru no slaka
    #   .i le mupli cu selfi'i
    check "mi klama c".refusalRead == some((Refusal.Shape, 9))  # `CLL 3.4`


  test "Written word splits where one split needs fewest pauses, and tie is refused as Split":
    # ja'i `CLL 4.1` pa ve fendi po'o
    #   .i le mupli cu selkra `Tatoeba`
    check "secusku".wordsRead == some(@["se", "cusku"])  # `CLL 4.1`
    # ja'i `CLL 3.3` le genturfa'i cu facki le denpa poi denpa bu cu sinxa ke'a ne'i `Example 4.3`
    check "ki'eu'e".wordsRead == some(@["ki'e", "u'e"])  # `CLL 3.3`
    # le cimoi javni pe `CLL 4.9`
    check "ki'eu'e".pausesRead == some(@[Pause.Absent, Pause.Inferred])  # `CLL 4.9`
    # ja'i `CLL 3.3` le genturfa'i cu facki lo denpa poi denpa bu na sinxa ke'a
    #   .i le mupli cu selfi'i
    check "cia".wordsRead == some(@["ci", "a"])  # `CLL 3.3`
    # le mumoi pagbu be le tadji pe `CLL 4.11`
    #   .i `CLL 4.11` cusku zoi gy. will break up .gy.
    check "tosmabru".wordsRead == some(@["to", "smabru"])  # `CLL 4.11`
    # ja'i `CLL 3.9` lo nu basna cu jdice le stuzi be le brivla
    check "miBROda".wordsRead == some(@["mi", "broda"])  # `CLL 3.9`
    # ja'i `CLL 3.9` lo nu basna pe le gismu po'u `mibro`
    check "MIbroda".wordsRead == some(@["mibro", "da"])  # `CLL 3.9`
    # ja'i `CLL 3.9` lo nu basna cu mapti zo klama po'o
    check "KLAmaku".wordsRead == some(@["klama", "ku"])  # `CLL 3.9`
    # ja'i `CLL 4.7` pa fu'ivla
    #   .i le mupli cu selfi'i
    check "klamaku".wordsRead == some(@["klamaku"])  # `CLL 4.7`
    # `D3 a` pe `#811`
    #   .i le slaka po'o poi lidne le romoi slaka pe le selci'avla
    check "mibroda".wordsRead == some(@["mi", "broda"])  # `#811`
    check "lonubroda".wordsRead == some(@["lo", "nu", "broda"])  # `D3 a` pe `#811`
    # `CLL 4.1` .e `Example 19.78`
    #   .i zoi gy. breaks up .gy.
    check ".esperanto".wordsRead == some(@["e", "speranto"])  # `CLL 4.1`
    # le cimoi javni pe `CLL 4.9`
    #   .i `.i.ai` .a `.ia.i`
    check "iai".refusalRead == some((Refusal.Split, 0))  # `CLL 4.9`
    # ja'i `CLL 3.3` slaka bu na sinxa lo denpa
    #   .i le mupli cu selfi'i
    check "ka,i".refusalRead == some((Refusal.Comma, 2))  # `CLL 3.3`
