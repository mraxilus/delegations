## cipra lo stuzi poi ro sumti cu zvati ke'a ne'i lo selbri to `places.nim` toi
##   .i ro xusra cu fendi pa mupli poi `CLL` dunda ke'a gi'e cusku lo stuzi poi `CLL` cusku ke'a
##   .i pa stuzi cu selci'a ta'i lo sumti .e lo pagbu .e lo stuzi pe le brivla .e lo stuzi pe le
##       selbri .e lo krinu
##   .i ro selci'a pe le selci'agri cu selpli ji'a to `corpora.nim` toi

{.experimental: "strictFuncs".}

import std/[algorithm, sequtils, strutils, tables, unittest]

import ../../src/ricysoho/[places, prose, terms]
import ../cll/examples
import ./corpora


const  # lo stodi pe le cipra pe lo stuzi
  PLACES_BRIDI = [
    ("2.11", @["`mi` fills x1 of `tavla`, by order", "`do` fills x2 of `tavla`, by order",
        "`zo'e` fills x3 of `tavla`, by order", "`zo'e` fills x4 of `tavla`, by order"]),
    ("2.17", @["`mi` fills x1 of `vecnu`, by order", "`ti` fills x2 of `vecnu`, by order",
        "`ta` fills x3 of `vecnu`, by order"]),
    ("2.18", @["`mi` fills x1 of `vecnu`, by order", "`ti` fills x2 of `vecnu`, by order",
        "`ta` fills x3 of `vecnu`, by order"]),
    ("2.20", newSeq[string]()),
    ("2.22", @["`do` fills x1 of `se tavla`, x2 of `tavla`, by order",
        "`mi` fills x2 of `se tavla`, x1 of `tavla`, by order",
        "`ti` fills x3 of `se tavla`, x3 of `tavla`, by order"]),
    ("2.24", @["`ti` fills x1 of `te tavla`, x3 of `tavla`, by order",
        "`do` fills x2 of `te tavla`, x2 of `tavla`, by order",
        "`mi` fills x3 of `te tavla`, x1 of `tavla`, by order"]),
    ("5.64", @["`ti` fills x1 of `zdani`, by order", "`do` fills x2 of `xamgu`, after `be`",
        "`mi` fills x3 of `xamgu`, after `be`"]),
    ("5.66", @["`mi` fills x1 of `klama`, by order", "`le zarci` fills x2 of `klama`, after `be`",
        "`le zdani` fills x3 of `klama`, after `be`"]),
    ("5.69", @["`ti` fills x1 of `zdani`, by order", "`mi` fills x3 of `xamgu`, after `be`",
        "`do` fills x2 of `xamgu`, after `be`"]),
    ("5.71", @["`ta` fills x1 of `zdani`, by order"]),
    ("5.79", @["`mi` fills x1 of `troci`, by order", "`le zarci` fills x2 of `klama`, by order",
        "`le zdani` fills x3 of `klama`, by order"]),
    ("5.80", @["`ta` fills x1 of `ckule`, by order"]),
    ("5.88", @["`mi` fills x1 of `klama`, by order", "`le zarci` fills x2 of `klama`, after `be`"]),
    ("5.112", @["`le zarci` fills x1 of `se ke cadzu klama ke'e`, x2 of `klama`, by order",
        "`la alis` fills x2 of `se ke cadzu klama ke'e`, x1 of `klama`, by order"]),
    ("5.113", @["`le zarci` fills x1 of `klama`, by order",
        "`la alis` fills x2 of `klama`, by order"]),
    ("5.114", @["`le zarci` fills x1 of `se klama`, x2 of `klama`, by order",
        "`la alis` fills x2 of `se klama`, x1 of `klama`, by order"]),
    ("7.69", @["`mi` fills x1 of `catlu`, by order",
        "`lo mlatu poi zo'e zbasu ke'a lei slasi` fills x2 of `catlu`, by order",
        "`zo'e` fills x1 of `zbasu`, by order", "`ke'a` fills x2 of `zbasu`, by order",
        "`lo mlatu poi zo'e zbasu ke'a lei slasi` fills x2 of `zbasu`, through `ke'a`",
        "`lei slasi` fills x3 of `zbasu`, by order"]),
    ("8.7", @["`ti poi nazbi` fills x1 of `barda`, by order",
        "`ti poi nazbi` fills x1 of `nazbi`, through a presumed `ke'a`"]),
    ("8.8", @["`tu poi le mlatu pu lacpu` fills x1 of `ratcu`, by order",
        "`le mlatu` fills x1 of `lacpu`, by order"]),
    ("8.82", @[
        "`le prenu poi zvati le kumfa poi ke'a xi re zbasu ke'a` fills x1 of `masno`, by order",
        "`le kumfa poi ke'a xi re zbasu ke'a` fills x2 of `zvati`, by order",
        "`le prenu poi zvati le kumfa poi ke'a xi re zbasu ke'a` fills x1 of `zvati`, " &
          "through a presumed `ke'a`",
        "`ke'a xi re` fills x1 of `zbasu`, by order", "`ke'a` fills x2 of `zbasu`, by order",
        "`le kumfa poi ke'a xi re zbasu ke'a` fills x2 of `zbasu`, through `ke'a`"]),
    ("9.4", @["`la bastn` fills x2 of `klama`, by order",
        "`la atlantas` fills x3 of `klama`, by order", "`le dargu` fills x4 of `klama`, by order",
        "`le karce` fills x5 of `klama`, by order"]),
    ("9.8", @["`mi` fills x1 of `klama`, by its `FA` tag",
        "`la bastn` fills x2 of `klama`, by its `FA` tag",
        "`la atlantas` fills x3 of `klama`, by its `FA` tag",
        "`le dargu` fills x4 of `klama`, by its `FA` tag",
        "`le karce` fills x5 of `klama`, by its `FA` tag"]),
    ("9.12", @["`le karce` fills x1 of `klama`, by order",
        "`le dargu` fills x2 of `klama`, by order", "`la atlantas` fills x3 of `klama`, by order",
        "`la bastn` fills x4 of `klama`, by order", "`mi` fills x5 of `klama`, by order"]),
    ("9.13", @["`la atlantas` fills x3 of `klama`, by its `FA` tag",
        "`la bastn` fills x2 of `klama`, by its `FA` tag",
        "`le karce` fills x5 of `klama`, by its `FA` tag"]),
    ("9.14", @["`mi` fills x1 of `klama`, by its `FA` tag",
        "`la bastn` fills x2 of `klama`, by order", "`la atlantas` fills x3 of `klama`, by order",
        "`le dargu` fills x4 of `klama`, by order", "`le karce` fills x5 of `klama`, by order"]),
    ("9.15", @["`mi` fills x1 of `klama`, by order",
        "`la atlantas` fills x3 of `klama`, by its `FA` tag",
        "`le dargu` fills x4 of `klama`, by order",
        "`la bastn` fills x2 of `klama`, by its `FA` tag",
        "`le karce` fills x5 of `klama`, by order"]),
    ("9.16", @["`la rik` fills x1 of `klama`, by its `FA` tag",
        "`la djein` fills x1 of `klama`, by its `FA` tag",
        "`le skina` fills x2 of `klama`, by its `FA` tag",
        "`le zdani` fills x2 of `klama`, by its `FA` tag",
        "`le zarci` fills x2 of `klama`, by its `FA` tag"]),
    ("9.17", @["`le vi rozgu` fills x2 of `dunda`, by its `FA` tag"]),
    ("9.18", @["`la bastn` fills x1 of `se klama`, x2 of `klama`, by order",
        "`mi` fills x2 of `se klama`, x1 of `klama`, by order"]),
    ("9.19", @["`la bastn` fills x2 of `klama`, by its `FA` tag",
        "`mi` fills x1 of `klama`, by its `FA` tag"]),
    ("9.25", @["`mi` fills x1 of `se ke blanu zdani ke'e`, x2 of `zdani`, by order",
        "`ti` fills x2 of `se ke blanu zdani ke'e`, x1 of `zdani`, by order"]),
    ("14.53", @["`do` fills x3 of `dunda`, by its `FA` tag",
        "`mi` fills x1 of `dunda`, by its `FA` tag", "`le cukta` fills x2 of `dunda`, by order",
        "`do` fills x3 of `lebna`, by its `FA` tag", "`mi` fills x1 of `lebna`, by its `FA` tag",
        "`lo rupnu` fills x2 of `lebna`, by order"]),
    ("14.54", @["`mi` fills x1 of `dunda`, by order", "`le cukta` fills x2 of `dunda`, by order",
        "`do` fills x3 of `dunda`, by order", "`mi` fills x1 of `lebna`, by order",
        "`lo rupnu` fills x2 of `lebna`, by order", "`do` fills x3 of `lebna`, by order"]),
    ("14.57", @["`le zarci` fills x2 of `klama`, by order",
        "`le briju` fills x2 of `dzukla`, by order"]),
    ("14.65", @["`mi` fills x1 of `klama`, by order", "`le zarci` fills x2 of `klama`, by order",
        "`mi` fills x1 of `nelci`, by order", "`la djan` fills x2 of `nelci`, by order"]),
    ("14.66", @["`mi` fills x1 of `klama`, by order", "`le zarci` fills x2 of `klama`, by order",
        "`mi` fills x1 of `dzukla`, by order", "`le zdani` fills x2 of `dzukla`, by order",
        "`mi` fills x1 of `nelci`, by order", "`la djan` fills x2 of `nelci`, by order"]),
    ("14.67", @["`mi` fills x1 of `klama`, by order", "`le zarci` fills x2 of `klama`, by order",
        "`mi` fills x1 of `dzukla`, by order", "`le zdani` fills x2 of `dzukla`, by order"]),
    ("14.68", @["`mi` fills x1 of `dunda`, by order", "`le cukta` fills x2 of `dunda`, by order",
        "`do` fills x3 of `dunda`, by order", "`mi` fills x1 of `lebna`, by order",
        "`lo rupnu` fills x2 of `lebna`, by order", "`do` fills x3 of `lebna`, by order"]),
    ("14.69", @["`le zarci` fills x2 of `klama`, by order",
        "`le briju` fills x2 of `dzukla`, by order"]),
  ]
    ## lo stuzi poi na krinu lo nu skicu ja'i pa mupli pe `CLL`
    ##   .i `8.8` cu ponse no stuzi pe le sumti poi le jufra cu skicu ke'a
    ##   .i ki'u bo le pamoi stuzi na kunti
    ##   .ije lo te tcidu cu facki le stuzi to `CLL 8.1` toi
  PLACES_DESCRIBED = [
    ("5.73", @["`le xamgu be do noi barda` fills x1 of `xamgu`, as a description"]),
    ("6.24", newSeq[string]()),
    ("9.20", @["`le klama` fills x1 of `klama`, as a description"]),
    ("9.21", @["`le se klama` fills x1 of `se klama`, x2 of `klama`, as a description"]),
    ("9.22", @["`le te klama` fills x1 of `te klama`, x3 of `klama`, as a description"]),
    ("9.23", @["`le ve klama` fills x1 of `ve klama`, x4 of `klama`, as a description"]),
    ("9.24", @["`le xe klama` fills x1 of `xe klama`, x5 of `klama`, as a description"]),
  ]
    ## lo stuzi poi krinu lo nu skicu ja'i pa mupli pe `CLL`
  PLACES_OWN = [
    ("ca ku klama do", @["`do` fills x2 of `klama`, by order"]),
    ("fe ku do klama mi", @["`do` fills x3 of `klama`, by order",
        "`mi` fills x4 of `klama`, by order"]),
    ("klama fe ku fa mi do", @["`mi` fills x1 of `klama`, by its `FA` tag",
        "`do` fills x3 of `klama`, by order"]),
  ]
    ## lo stuzi poi na krinu lo nu skicu ja'i lo selci'a pe le vi cipra
    ##   .i `CLL 9.2` cusku lo javni va'o lo nu le selbri cu pamoi po'o
    ##   .i ku'i le pamoi selci'a cu ponse lo kunti pamoi stuzi
    ##   .i lo cmavo be `FA` jo'u zo ku cu rinka lo nu le stuzi cu kunti
  PLACES_CLAUSE = [
    ("le prenu poi viska ke'a cu masno",
        @["`le prenu poi viska ke'a` fills x1 of `masno`, by order",
        "`le prenu poi viska ke'a` fills x2 of `viska`, through `ke'a`",
        "`ke'a` fills x2 of `viska`, by order"]),
    ("le prenu poi djuno lo du'u ke'a klama cu masno",
        @["`le prenu poi djuno lo du'u ke'a klama` fills x1 of `masno`, by order",
        "`le prenu poi djuno lo du'u ke'a klama` fills x1 of `klama`, through `ke'a`",
        "`lo du'u ke'a klama` fills x2 of `djuno`, by order",
        "`ke'a` fills x1 of `klama`, by order"]),
    ("le prenu poi zvati le kumfa ne ke'a cu masno",
        @["`le prenu poi zvati le kumfa ne ke'a` fills x1 of `masno`, by order",
        "`le kumfa ne ke'a` fills x2 of `zvati`, by order"]),
    ("le prenu poi zvati le kumfa poi se zbasu ke'a xi re cu masno",
        @["`le prenu poi zvati le kumfa poi se zbasu ke'a xi re` fills x1 of `masno`, by order",
        "`le kumfa poi se zbasu ke'a xi re` fills x2 of `zvati`, by order",
        "`le prenu poi zvati le kumfa poi se zbasu ke'a xi re` fills x1 of `zvati`, " &
          "through a presumed `ke'a`",
        "`ke'a xi re` fills x2 of `se zbasu`, x1 of `zbasu`, by order",
        "`le kumfa poi se zbasu ke'a xi re` fills x1 of `se zbasu`, x2 of `zbasu`, " &
          "through a presumed `ke'a`"]),
    ("le kumfa poi se zbasu ke'a xi pa re cu barda",
        @["`le kumfa poi se zbasu ke'a xi pa re` fills x1 of `barda`, by order",
        "`ke'a xi pa re` fills x2 of `se zbasu`, x1 of `zbasu`, by order",
        "`le kumfa poi se zbasu ke'a xi pa re` fills x1 of `se zbasu`, x2 of `zbasu`, " &
          "through a presumed `ke'a`"]),
    ("le kumfa poi ke'a xi pa blanu cu barda",
        @["`le kumfa poi ke'a xi pa blanu` fills x1 of `barda`, by order",
        "`ke'a xi pa` fills x1 of `blanu`, by order"]),
  ]
    ## lo stuzi pe lo jufra poi zo ke'a zvati ke'a
    ##   .i zo ke'a ka'e nenri pa sumti pe le jufra
    ##   .i lu ke'a xi re li'u cu sinxa pa bartu sumti po'o
  PHRASES: array[Basis, string] = ["by order", "by its `FA` tag", "after `be`",
      "as a description", "through `ke'a`", "through a presumed `ke'a`"]
    ## le glico selci'a pe ro krinu
  COUNT_CONVERTED_LEAST = 400
    ## lo klani be lo stuzi poi lo cmavo be `SE` cu galfi ke'a ne'i le selci'agri
    ##   .i ca lo nu le cipra cu se jmina kei le klani cu du li 437
  COUNT_PLACES_LEAST = 7000
    ## lo klani be lo stuzi poi le cipra cu facki ke'a ne'i le selci'agri
    ##   .i ca lo nu le cipra cu se jmina kei le klani cu du li 7459


func words(reading: ReadingMarked, first, last: int): string =
  ## le lerfu pe lo valsi poi zvati `first` bi'o `last`
  (first .. last).mapIt(reading.occurrences[it].text).join(" ")


func shown(reading: ReadingMarked, place: Place): string =
  ## pa stuzi ta'i lo glico selci'a
  ##   .i le stuzi pe le brivla cu se ciska va'o lo nu le pagbu cu drata le brivla
  let (sumti, unit, head) = (reading.words(place.first, place.last),
      reading.words(place.unit.first, place.unit.last), reading.occurrences[place.head].text)
  result = "`" & sumti & "` fills x" & $place.position & " of `" & unit & "`"
  if unit != head: result.add ", x" & $place.place & " of `" & head & "`"
  result.add ", " & PHRASES[place.basis]


func placed(text: string, is_described: bool): seq[string] =
  ## ro stuzi pe `text` ta'i lo selci'a poi porsi
  ##   .i va'o lo nu `is_described` jetnu kei lo stuzi pe lo sumti poi skicu po'o
  let reading = text.readTextMarked
  for place in reading.toPlaces:
    if (place.basis == Basis.Description) == is_described: result.add reading.shown(place)
  result.sort


func converted(text: string): seq[string] =
  ## ro brivla poi lo cmavo be `SE` cu galfi ke'a .e le stuzi poi ri galfi ke'a mu'u `klama 2`
  let reading = text.readTextMarked
  for found in reading.toConverted:
    result.add "`" & reading.occurrences[found.head].text & "` " & found.conversions.join(" ")


func expected(rows: openArray[(string, seq[string])], key: string): seq[string] =
  ## lo stuzi pe `key` ne'i `rows` ta'i lo selci'a poi porsi
  for (number, places) in rows:
    if number == key: return places.sorted


func textsCll(): Table[string, string] =
  ## le selci'a pe ro mupli pe `CLL` ta'i le namcu pe le mupli
  for example in EXAMPLES_CLL:
    result[example.number] = example.rows.join(" ").multiReplace(("[", ""), ("]", ""))


let TEXTS = textsCll()  ## le selci'a pe ro mupli pe `CLL`


suite "Chapter 2":
  test "Section 2.5":
    checkpoint "`CLL 2.11`: " & TEXTS["2.11"]
    check TEXTS["2.11"].placed(false) == PLACES_BRIDI.expected("2.11")  # `CLL 2.5`

  test "Section 2.6":
    for number in ["2.17", "2.18", "2.20"]:
      checkpoint "`CLL " & number & "`: " & TEXTS[number]
      check TEXTS[number].placed(false) == PLACES_BRIDI.expected(number)  # `CLL 2.6`

  test "Section 2.7":
    for number in ["2.22", "2.24"]:
      checkpoint "`CLL " & number & "`: " & TEXTS[number]
      check TEXTS[number].placed(false) == PLACES_BRIDI.expected(number)  # `CLL 2.7`


suite "Chapter 5":
  test "Section 5.7":
    for number in ["5.64", "5.66", "5.69", "5.71"]:
      checkpoint "`CLL " & number & "`: " & TEXTS[number]
      check TEXTS[number].placed(false) == PLACES_BRIDI.expected(number)  # `CLL 5.7`
    checkpoint "`CLL 5.73`: " & TEXTS["5.73"]
    check TEXTS["5.73"].placed(true) == PLACES_DESCRIBED.expected("5.73")  # `CLL 5.7`

  test "Section 5.8":
    for number in ["5.79", "5.80", "5.88"]:
      checkpoint "`CLL " & number & "`: " & TEXTS[number]
      check TEXTS[number].placed(false) == PLACES_BRIDI.expected(number)  # `CLL 5.8`

  test "Section 5.11":
    for number in ["5.112", "5.113", "5.114"]:
      checkpoint "`CLL " & number & "`: " & TEXTS[number]
      check TEXTS[number].placed(false) == PLACES_BRIDI.expected(number)  # `CLL 5.11`
    # zo se cu galfi le stuzi be le pagbu poi zo ke krasi ke'a po'o
    #   .i se ki'u bo zo se cu galfi zo klama gi'e na galfi zo cadzu
    check TEXTS["5.112"].converted == @["`klama` 2"]  # `CLL 5.11`


suite "Chapter 6":
  test "Section 6.4":
    checkpoint "`CLL 6.24`: " & TEXTS["6.24"]
    check TEXTS["6.24"].placed(true) == PLACES_DESCRIBED.expected("6.24")  # `CLL 6.4`


suite "Chapter 7":
  test "Section 7.10":
    checkpoint "`CLL 7.69`: " & TEXTS["7.69"]
    check TEXTS["7.69"].placed(false) == PLACES_BRIDI.expected("7.69")  # `CLL 7.10`


suite "Chapter 8":
  test "Section 8.1":
    for number in ["8.7", "8.8"]:
      checkpoint "`CLL " & number & "`: " & TEXTS[number]
      check TEXTS[number].placed(false) == PLACES_BRIDI.expected(number)  # `CLL 8.1`


  test "Section 8.10":
    checkpoint "`CLL 8.82`: " & TEXTS["8.82"]
    # zo ke'a ne'i le nenri jufra na tisna le stuzi pe le bartu jufra
    check TEXTS["8.82"].placed(false) == PLACES_BRIDI.expected("8.82")  # `CLL 8.10`


suite "Chapter 9":
  test "Section 9.2":
    checkpoint "`CLL 9.4`: " & TEXTS["9.4"]
    check TEXTS["9.4"].placed(false) == PLACES_BRIDI.expected("9.4")  # `CLL 9.2`

  test "Section 9.3":
    for number in ["9.8", "9.12", "9.13", "9.14", "9.15", "9.16", "9.17"]:
      checkpoint "`CLL " & number & "`: " & TEXTS[number]
      check TEXTS[number].placed(false) == PLACES_BRIDI.expected(number)  # `CLL 9.3`

  test "Section 9.4":
    for number in ["9.18", "9.19", "9.25"]:
      checkpoint "`CLL " & number & "`: " & TEXTS[number]
      check TEXTS[number].placed(false) == PLACES_BRIDI.expected(number)  # `CLL 9.4`
    for number in ["9.20", "9.21", "9.22", "9.23", "9.24"]:
      checkpoint "`CLL " & number & "`: " & TEXTS[number]
      check TEXTS[number].placed(true) == PLACES_DESCRIBED.expected(number)  # `CLL 9.4`
    check TEXTS["9.18"].converted == @["`klama` 2"]  # `CLL 9.4`
    check TEXTS["9.25"].converted == @["`zdani` 2"]  # `CLL 9.4`
    for (position, place) in [(1, 2), (2, 1), (3, 3)]:
      check position.toPlace(@[2]) == place  # `CLL 9.4`
    for (position, place) in [(1, 3), (2, 2), (3, 1), (4, 4)]:
      check position.toPlace(@[3]) == place  # `CLL 9.4`

  test "Section 9.12":
    # lo selbri poi zo jai cu galfi cu ponse no stuzi ne'i `places.nim`
    skip()


suite "Chapter 14":
  test "Section 14.9":
    for number in ["14.53", "14.54", "14.57"]:
      checkpoint "`CLL " & number & "`: " & TEXTS[number]
      check TEXTS[number].placed(false) == PLACES_BRIDI.expected(number)  # `CLL 14.9`

  test "Section 14.10":
    for number in ["14.65", "14.66", "14.67", "14.68", "14.69"]:
      checkpoint "`CLL " & number & "`: " & TEXTS[number]
      check TEXTS[number].placed(false) == PLACES_BRIDI.expected(number)  # `CLL 14.10`

  test "Section 14.11":
    # lo sumti pe `termset` cu ponse no stuzi ne'i `places.nim`
    skip()


suite "Internal: Places":
  test "Bridi with only tags before its selbri leaves x1 empty, and FA KU empties its place":
    for (text, places) in PLACES_OWN:
      checkpoint text
      check text.placed(false) == places.sorted

  test "Clause that holds ke'a at any depth of its own presumes none":
    for (text, places) in PLACES_CLAUSE:
      checkpoint text
      check text.placed(false) == places.sorted  # `CLL 8.10`

  test "SE before seltau converts that seltau alone, and two SE words compose from outside in":
    check "lo se klama zdani cu barda".converted == @["`klama` 2"]  # `CLL 5.7`
    check "mi se te klama".converted == @["`klama` 2 3"]  # `CLL 9.4`
    # le pamoi stuzi be lu se te klama li'u cu du le remoi stuzi be lu te klama li'u
    #   .i ri du le remoi stuzi be zo klama
    for (position, place) in [(1, 2), (2, 3), (3, 1), (4, 4)]:
      check position.toPlace(@[2, 3]) == place  # `CLL 9.4`
    check "mi klama".converted.len == 0  # `CLL 9.4`


  test "Reason for text nested too deep says that one part contains too many parts":
    # va'o lo nu zo dukse bavla'i zo vasru kei zo dukse cu ralju le tanru
    #   .i ba bo le jufra cu cusku lo du'u le gensu'a cu dukse
    check REASONS_UNIT[RefusalText.Depth][Language.Lojban].placed(false) == @[
      "`du'e gensu'a` fills x2 of `vasru`, by order", "`pa gensu'a` fills x1 of `vasru`, by order",
    ]  # `CLL 18.8`


  test "Conversions of each head match the conversions that its places took, over corpora":
    var count = 0
    for (name, text) in textsCorpora():
      let
        reading = text.readTextMarked
        converted = reading.toConverted
      for place in reading.toPlaces:
        let
          found = converted.filterIt(it.head == place.head)
          conversions = if found.len > 0: found[0].conversions else: @[]
        if place.position.toPlace(conversions) != place.place:
          checkpoint name & ": " & text & ", " & reading.shown(place)
        check place.position.toPlace(conversions) == place.place
        if place.place != place.position: inc count
    check count >= COUNT_CONVERTED_LEAST

  test "No two untagged sumti fill one place, and each place lies inside its text":
    var count = 0
    for (name, text) in textsCorpora():
      let reading = text.readTextMarked
      var
        seen: CountTable[(int, int)]
        is_inside = true
      for place in reading.toPlaces:
        inc count
        is_inside = is_inside and place.first <= place.last and
            place.last < reading.occurrences.len and place.head < reading.occurrences.len and
            place.place >= 1 and place.position >= 1
        if place.basis == Basis.Order: seen.inc (place.head, place.position)
      let is_single = toSeq(seen.values).allIt(it == 1)
      if not (is_inside and is_single): checkpoint name & ": " & text
      check is_inside and is_single
    check count >= COUNT_PLACES_LEAST
