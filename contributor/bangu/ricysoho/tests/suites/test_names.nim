## cipra lo cmene be lo stuzi be ro gismu to `names.nim` toi
##   .i ro xusra pe `CLL` cu fendi pa gismu poi `CLL` cusku lo cmene be lo stuzi be ke'a
##   .i pa gismu cu selci'a ta'i lo stuzi .e lo cmene be ro stuzi be ri
##   .i lo cipra pe le liste poi selpu'i cu na zukte va'o lo nu `lojban-common` na zvati gi'a na
##       mapti le stosni to `Article IX.9` toi

{.experimental: "strictFuncs".}

import std/[algorithm, options, os, sequtils, strutils, tables, unittest]

import ../../src/ricysoho/[names, places, prose]
import ../../tools/lists
import ../cll/examples


const  # lo stodi pe le cipra pe lo cmene
  NAMES_CLL = [
    ("vecnu", "x1 seller, x2 goods, x3 buyer, x4 price"),
    ("tavla", "x1 talker, x2 audience, x3 topic, x4 language"),
    ("sutra", "x1 agent, x2 action"),
    ("melbi", "x1 object, x2 observer, x3 aspect, x4 standard"),
      # `CLL 2.4` cusku ci stuzi
      #   .i ku'i `gismu.txt` cusku vo stuzi gi'e jmina `aspect`
    ("cutci", "x1 shoe, x2 foot, x3 material"),
    ("bajra", "x1 runner, x2 surface, x3 limbs, x4 gait"),
    ("pluka", "x1 pleaser, x2 experiencer, x3 conditions"),
    ("zarci", "x1 market, x2 products, x3 storekeeper"),
  ]
    ## lo cmene be lo stuzi poi `CLL 2.4` cusku ke'a ne'i lo jbini be `()`
    ##   .i le pamoi stuzi be zo cutci .e zo bajra .e zo pluka .e zo zarci cu se cmene ja'i le
    ##       javni pe `names.nim`
  NAMES_KLAMA = "x1 goer, x2 destination, x3 origin, x4 route, x5 means"
    ## lo cmene be lo stuzi be zo klama poi `CLL 9.2` .e `CLL 9.20` cusku ke'a
  PLACES_NAMED = @["`la bastn` fills x2 of `klama`, the destination",
      "`mi` fills x1 of `klama`, the goer"]
    ## lo stuzi .e lo cmene pe `CLL 9.18` noi vasru lo'u la bastn. cu se klama mi le'u
  NAMES_FIXED = [("by standard", "standard"), ("under conditions", "conditions"),
      ("of material", "material"), ("made of", "material"), ("in aspect", "aspect"),
      ("in property", "property"), ("in dimension", "dimension"), ("of species", "species"),
      ("from source", "source"), ("at location", "location"), ("at locus", "locus"),
      ("for purpose", "purpose"), ("about subject", "subject"), ("to audience", "audience"),
      ("for audience", "audience"), ("intended audience", "audience"),
      ("to observer", "observer"), ("by observer", "observer"), ("of type", "type"),
      ("of body", "body"), ("in direction", "direction"), ("by method", "method"),
      ("on surface", "surface"), ("in medium", "medium"), ("in language", "language"),
      ("by author", "author"), ("by amount", "amount"), ("on scale", "scale"),
      ("of contents", "contents"), ("for contents", "contents"), ("propelled by", "propulsion"),
      ("of reference", "frame of reference"), ("which faces", "frame of reference"),
      ("of set", "set"), ("at temperature", "temperature"), ("via route", "route"),
      ("using means", "means"), ("by means", "means"), ("using limbs", "limbs"),
      ("in function", "function"), ("performing function", "function")]
    ## lo valsi pe lo smuni poi lidne lo stuzi ku'o .e lo cmene be le stuzi
    ##   .i lo pamoi valsi pe pa porsi pe `/` cu se karbi
  PLACES_OWN = [("tavla", 3), ("fonmo", 3), ("tubnu", 3), ("jinsa", 2), ("farna", 3),
      ("pinta", 2)]
    ## lo stuzi poi ponse lo cmene poi drata le cmene pe `NAMES_FIXED`
    ##   .i `CLL 2.4` cusku le cmene be le cimoi stuzi be zo tavla
    ##   .i le cimoi stuzi be zo fonmo .e zo tubnu cu remoi stuzi be lo marji ne'i pa smuni
    ##   .i le remoi stuzi be zo jinsa cu marji gi'e se cmene zoi gy. contaminant .gy.
    ##   .i le stuzi be zo farna .e zo pinta cu se cmene le pamoi valsi pe le smuni
  COUNT_NAMES = 3533
    ## lo klani be lo cmene be ro stuzi be ro gismu ja'i `gismu.txt`
  LENGTH_NAME = 24  ## lo traji klani be lo lerfu be pa cmene
  COLUMNS_WORD = (2, 6)  ## le stuzi be le valsi ne'i ro linji pe `gismu.txt`
  COLUMNS_DEFINITION = (63, 158)  ## le stuzi be le smuni ne'i ro linji pe `gismu.txt`


func shown(word: string): string =
  ## ro stuzi .e lo cmene be ri ta'i lo glico selci'a
  let names = namesPlaces(word)
  (0 ..< names.len).mapIt("x" & $(it + 1) & " " & names[it]).join(", ")


func named(text: string): seq[string] =
  ## ro stuzi pe `text` .e lo cmene be ri ta'i lo glico selci'a
  let reading = text.readTextMarked
  for place in reading.toPlaces:
    let head = reading.occurrences[place.head].text
    result.add "`" & (place.first .. place.last).mapIt(reading.occurrences[it].text).join(" ") &
        "` fills x" & $place.place & " of `" & head & "`, the " &
        namePlace(head, place.place).get("unnamed place")
  result.sort


func isNameForm(name: string): bool =
  ## jdice lo du'u pa cmene cu vasru su'o pa glico valsi gi'e vasru su'e ci glico valsi
  ##   .i ro le valsi cu vasru lo cmalu lerfu po'o
  ##   .i le pamoi valsi na du lo glico valsi po'u `a` .a `an` .a `the`
  let words = name.split({' ', '-'})
  name.len <= LENGTH_NAME and words.len in 1 .. 3 and words[0] notin ["a", "an", "the"] and
      words.allIt(it.len > 0 and it.allCharsInSet({'a' .. 'z'}))


func keyword(definition: string, place: int): string =
  ## re valsi poi lidne lo sinxa po'u `xN` ne'i lo smuni
  ##   .i lo pamoi valsi pe pa porsi pe `/` po'o cu stali
  let at = definition.find("x" & $place)
  if at < 0: return ""
  let words = definition[0 ..< at].splitWhitespace
  if words.len >= 2: words[^2] & " " & words[^1].split('/')[0] else: ""


func countPlaces(definition: string): int =
  ## le traji namcu pe lo sinxa po'u `xN` ne'i lo smuni
  for place in 1 .. 9:
    if ("x" & $place) in definition: result = place


proc isInstalled(): bool =
  ## jdice lo du'u `lojban-common` cu zvati gi'e ponse lo liste poi mapti le stosni
  fileExists(getEnv(KEY_LISTS, DIRECTORY_LISTS) / "gismu.txt") and
      readSource("gismu.txt").digest == DIGEST_GISMU


proc definitions(): Table[string, string] =
  ## le smuni be ro gismu pe `gismu.txt`
  ##   .i le sedli'i cu na se tcidu
  for line in readSource("gismu.txt").text.splitLines[1 .. ^1]:
    let word = line.field(COLUMNS_WORD[0], COLUMNS_WORD[1])
    if word.len > 0: result[word] = line.field(COLUMNS_DEFINITION[0], COLUMNS_DEFINITION[1])


func textsCll(): Table[string, string] =
  ## le selci'a pe ro mupli pe `CLL` ta'i le namcu pe le mupli
  for example in EXAMPLES_CLL:
    result[example.number] = example.rows.join(" ").multiReplace(("[", ""), ("]", ""))


let TEXTS = textsCll()  ## le selci'a pe ro mupli pe `CLL`


suite "Chapter 2":
  test "Section 2.4":
    for (word, names) in NAMES_CLL:
      checkpoint "`CLL 2.4`: " & word
      check word.shown == names  # `CLL 2.4`


suite "Chapter 9":
  test "Section 9.2":
    check "klama".shown == NAMES_KLAMA  # `CLL 9.2` .e `CLL 9.20`

  test "Section 9.4":
    checkpoint "`CLL 9.18`: " & TEXTS["9.18"]
    check TEXTS["9.18"].named == PLACES_NAMED  # `CLL 9.4`


suite "Internal: Names":
  test "Lookup finds names of each gismu of table":
    for row in LIST_NAMES:  # lo cipra ca lo nu fanva cu jdice lo porsi be le liste
      if namesPlaces(row.word) != row.names:
        checkpoint row.word
        check false

  test "Each name is one to three lowercase words, and differs from other names of its gismu":
    var count = 0
    for row in LIST_NAMES:
      for name in row.names:
        if not name.isNameForm or row.names.count(name) > 1:
          checkpoint row.word & ": " & name
          check false
      count += row.names.len
    check count == COUNT_NAMES

  test "Word outside table, and place outside its word, take no name":
    check namePlace("klama", 0).isNone
    check namePlace("klama", 6).isNone
    check namePlace("broda", 1).isNone  # lo vanbi cu jdice le stuzi
    check namePlace("mi", 1).isNone  # zo mi na gismu
    check namesPlaces("mi").len == 0

  test "Each gismu takes one name per place of its definition in installed list":
    if not isInstalled():
      # `lojban-common` na zvati gi'a na ponse lo liste poi mapti le stosni
      skip()
    else:
      let found = definitions()
      for row in LIST_NAMES:
        if row.names.len != found[row.word].countPlaces:
          checkpoint row.word & ": " & found[row.word]
          check false

  test "Each frequent keyword of a definition gives its place one fixed name":
    if not isInstalled():
      # `lojban-common` na zvati gi'a na ponse lo liste poi mapti le stosni
      skip()
    else:
      let found = definitions()
      for row in LIST_NAMES:
        let definition = found[row.word]
        for place in 1 .. row.names.len:
          if (row.word, place) in PLACES_OWN: continue
          for (words, name) in NAMES_FIXED:
            if definition.keyword(place) == words and row.names[place - 1] != name:
              checkpoint "le " & $place & " moi stuzi pe `" & row.word &
                  "` cu bilga lo ka se cmene `" & name & "` .i ku'i `" & row.names[place - 1] & "`"
              check false
