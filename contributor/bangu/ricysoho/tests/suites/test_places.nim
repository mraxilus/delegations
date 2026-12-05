## cipra lo stuzi poi ro sumti cu zvati ke'a ne'i lo selbri to `places.nim` toi
##   .i ro xusra cu fendi pa mupli poi `CLL` dunda ke'a gi'e cusku lo stuzi poi `CLL` cusku ke'a
##   .i pa stuzi cu selci'a ta'i lo sumti .e lo pagbu .e lo stuzi pe le brivla .e lo stuzi pe le
##       selbri .e lo krinu
##   .i ro selci'a pe le selci'agri cu selpli ji'a to `corpora.nim` toi

{.experimental: "strictFuncs".}

import std/[algorithm, sequtils, strutils, tables, unittest]

import ../../src/ricysoho/[places, prose]
import ../cll/examples
import ./corpora


const  # lo stodi pe le cipra pe lo stuzi
  PLACES_BRIDI = [
    ("2.11", @["mi > tavla 1/1 Order", "do > tavla 2/2 Order", "zo'e > tavla 3/3 Order",
        "zo'e > tavla 4/4 Order"]),
    ("2.17", @["mi > vecnu 1/1 Order", "ti > vecnu 2/2 Order", "ta > vecnu 3/3 Order"]),
    ("2.18", @["mi > vecnu 1/1 Order", "ti > vecnu 2/2 Order", "ta > vecnu 3/3 Order"]),
    ("2.20", newSeq[string]()),
    ("2.22", @["do > tavla 2/1 Order", "mi > tavla 1/2 Order", "ti > tavla 3/3 Order"]),
    ("2.24", @["ti > tavla 3/1 Order", "do > tavla 2/2 Order", "mi > tavla 1/3 Order"]),
    ("5.64", @["ti > zdani 1/1 Order", "do > xamgu 2/2 Linked", "mi > xamgu 3/3 Linked"]),
    ("5.66", @["mi > klama 1/1 Order", "le zarci > klama 2/2 Linked",
        "le zdani > klama 3/3 Linked"]),
    ("5.69", @["ti > zdani 1/1 Order", "mi > xamgu 3/3 Linked", "do > xamgu 2/2 Linked"]),
    ("5.71", @["ta > zdani 1/1 Order"]),
    ("5.79", @["mi > troci 1/1 Order", "le zarci > klama 2/2 Order",
        "le zdani > klama 3/3 Order"]),
    ("5.80", @["ta > ckule 1/1 Order"]),
    ("5.88", @["mi > klama 1/1 Order", "le zarci > klama 2/2 Linked"]),
    ("5.112", @["le zarci > klama 2/1 Order", "la alis > klama 1/2 Order"]),
    ("5.113", @["le zarci > klama 1/1 Order", "la alis > klama 2/2 Order"]),
    ("5.114", @["le zarci > klama 2/1 Order", "la alis > klama 1/2 Order"]),
    ("7.69", @["mi > catlu 1/1 Order", "lo mlatu poi zo'e zbasu ke'a lei slasi > catlu 2/2 Order",
        "zo'e > zbasu 1/1 Order", "ke'a > zbasu 2/2 Order",
        "lo mlatu poi zo'e zbasu ke'a lei slasi > zbasu 2/2 Clause",
        "lei slasi > zbasu 3/3 Order"]),
    ("8.7", @["ti poi nazbi > barda 1/1 Order", "ti poi nazbi > nazbi 1/1 Presumed"]),
    ("8.8", @["tu poi le mlatu pu lacpu > ratcu 1/1 Order", "le mlatu > lacpu 1/1 Order"]),
    ("9.4", @["la bastn > klama 2/2 Order", "la atlantas > klama 3/3 Order",
        "le dargu > klama 4/4 Order", "le karce > klama 5/5 Order"]),
    ("9.8", @["mi > klama 1/1 Tag", "la bastn > klama 2/2 Tag", "la atlantas > klama 3/3 Tag",
        "le dargu > klama 4/4 Tag", "le karce > klama 5/5 Tag"]),
    ("9.12", @["le karce > klama 1/1 Order", "le dargu > klama 2/2 Order",
        "la atlantas > klama 3/3 Order", "la bastn > klama 4/4 Order", "mi > klama 5/5 Order"]),
    ("9.13", @["la atlantas > klama 3/3 Tag", "la bastn > klama 2/2 Tag",
        "le karce > klama 5/5 Tag"]),
    ("9.14", @["mi > klama 1/1 Tag", "la bastn > klama 2/2 Order", "la atlantas > klama 3/3 Order",
        "le dargu > klama 4/4 Order", "le karce > klama 5/5 Order"]),
    ("9.15", @["mi > klama 1/1 Order", "la atlantas > klama 3/3 Tag", "le dargu > klama 4/4 Order",
        "la bastn > klama 2/2 Tag", "le karce > klama 5/5 Order"]),
    ("9.16", @["la rik > klama 1/1 Tag", "la djein > klama 1/1 Tag", "le skina > klama 2/2 Tag",
        "le zdani > klama 2/2 Tag", "le zarci > klama 2/2 Tag"]),
    ("9.17", @["le vi rozgu > dunda 2/2 Tag"]),
    ("9.18", @["la bastn > klama 2/1 Order", "mi > klama 1/2 Order"]),
    ("9.19", @["la bastn > klama 2/2 Tag", "mi > klama 1/1 Tag"]),
    ("9.25", @["mi > zdani 2/1 Order", "ti > zdani 1/2 Order"]),
    ("14.53", @["do > dunda 3/3 Tag", "mi > dunda 1/1 Tag", "le cukta > dunda 2/2 Order",
        "do > lebna 3/3 Tag", "mi > lebna 1/1 Tag", "lo rupnu > lebna 2/2 Order"]),
    ("14.54", @["mi > dunda 1/1 Order", "le cukta > dunda 2/2 Order", "do > dunda 3/3 Order",
        "mi > lebna 1/1 Order", "lo rupnu > lebna 2/2 Order", "do > lebna 3/3 Order"]),
    ("14.57", @["le zarci > klama 2/2 Order", "le briju > dzukla 2/2 Order"]),
    ("14.65", @["mi > klama 1/1 Order", "le zarci > klama 2/2 Order", "mi > nelci 1/1 Order",
        "la djan > nelci 2/2 Order"]),
    ("14.66", @["mi > klama 1/1 Order", "le zarci > klama 2/2 Order", "mi > dzukla 1/1 Order",
        "le zdani > dzukla 2/2 Order", "mi > nelci 1/1 Order", "la djan > nelci 2/2 Order"]),
    ("14.67", @["mi > klama 1/1 Order", "le zarci > klama 2/2 Order", "mi > dzukla 1/1 Order",
        "le zdani > dzukla 2/2 Order"]),
    ("14.68", @["mi > dunda 1/1 Order", "le cukta > dunda 2/2 Order", "do > dunda 3/3 Order",
        "mi > lebna 1/1 Order", "lo rupnu > lebna 2/2 Order", "do > lebna 3/3 Order"]),
    ("14.69", @["le zarci > klama 2/2 Order", "le briju > dzukla 2/2 Order"]),
  ]
    ## lo stuzi poi na krinu lo nu skicu ja'i pa mupli pe `CLL`
    ##   .i `8.8` cu ponse no stuzi pe le sumti poi le jufra cu skicu ke'a
    ##   .i ki'u bo le pamoi stuzi na kunti
    ##   .ije lo te tcidu cu facki le stuzi to `CLL 8.1` toi
  PLACES_DESCRIBED = [
    ("5.73", @["le xamgu be do noi barda > xamgu 1/1 Description"]),
    ("6.24", newSeq[string]()),
    ("9.20", @["le klama > klama 1/1 Description"]),
    ("9.21", @["le se klama > klama 2/1 Description"]),
    ("9.22", @["le te klama > klama 3/1 Description"]),
    ("9.23", @["le ve klama > klama 4/1 Description"]),
    ("9.24", @["le xe klama > klama 5/1 Description"]),
  ]
    ## lo stuzi poi krinu lo nu skicu ja'i pa mupli pe `CLL`
  PLACES_OWN = [
    ("ca ku klama do", @["do > klama 2/2 Order"]),
    ("fe ku do klama mi", @["do > klama 3/3 Order", "mi > klama 4/4 Order"]),
    ("klama fe ku fa mi do", @["mi > klama 1/1 Tag", "do > klama 3/3 Order"]),
  ]
    ## lo stuzi poi na krinu lo nu skicu ja'i lo selci'a pe le vi cipra
    ##   .i `CLL 9.2` cusku lo javni va'o lo nu le selbri cu pamoi po'o
    ##   .i ku'i le pamoi selci'a cu ponse lo kunti pamoi stuzi
    ##   .i lo cmavo be `FA` jo'u zo ku cu rinka lo nu le stuzi cu kunti
  COUNT_PLACES_LEAST = 7000
    ## lo klani be lo stuzi poi le cipra cu facki ke'a ne'i le selci'agri
    ##   .i ca lo nu le cipra cu se jmina kei le klani cu du li 7459


func words(reading: ReadingMarked, first, last: int): string =
  ## le lerfu pe lo valsi poi zvati `first` bi'o `last`
  (first .. last).mapIt(reading.occurrences[it].text).join(" ")


func shown(reading: ReadingMarked, place: Place): string =
  ## pa stuzi ta'i lo selci'a mu'u `la bastn > klama 2/1 Order`
  reading.words(place.first, place.last) & " > " & reading.occurrences[place.head].text & " " &
      $place.place & "/" & $place.position & " " & $place.basis


func placed(text: string, is_described: bool): seq[string] =
  ## ro stuzi pe `text` ta'i lo selci'a poi porsi
  ##   .i va'o lo nu `is_described` jetnu kei lo stuzi pe lo sumti poi skicu po'o
  let reading = text.readTextMarked
  for place in reading.toPlaces:
    if (place.basis == Basis.Description) == is_described: result.add reading.shown(place)
  result.sort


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
    checkpoint "CLL 2.11: " & TEXTS["2.11"]
    check TEXTS["2.11"].placed(false) == PLACES_BRIDI.expected("2.11")  # `CLL 2.5`

  test "Section 2.6":
    for number in ["2.17", "2.18", "2.20"]:
      checkpoint "CLL " & number & ": " & TEXTS[number]
      check TEXTS[number].placed(false) == PLACES_BRIDI.expected(number)  # `CLL 2.6`

  test "Section 2.7":
    for number in ["2.22", "2.24"]:
      checkpoint "CLL " & number & ": " & TEXTS[number]
      check TEXTS[number].placed(false) == PLACES_BRIDI.expected(number)  # `CLL 2.7`


suite "Chapter 5":
  test "Section 5.7":
    for number in ["5.64", "5.66", "5.69", "5.71"]:
      checkpoint "CLL " & number & ": " & TEXTS[number]
      check TEXTS[number].placed(false) == PLACES_BRIDI.expected(number)  # `CLL 5.7`
    checkpoint "CLL 5.73: " & TEXTS["5.73"]
    check TEXTS["5.73"].placed(true) == PLACES_DESCRIBED.expected("5.73")  # `CLL 5.7`

  test "Section 5.8":
    for number in ["5.79", "5.80", "5.88"]:
      checkpoint "CLL " & number & ": " & TEXTS[number]
      check TEXTS[number].placed(false) == PLACES_BRIDI.expected(number)  # `CLL 5.8`

  test "Section 5.11":
    for number in ["5.112", "5.113", "5.114"]:
      checkpoint "CLL " & number & ": " & TEXTS[number]
      check TEXTS[number].placed(false) == PLACES_BRIDI.expected(number)  # `CLL 5.11`


suite "Chapter 6":
  test "Section 6.4":
    checkpoint "CLL 6.24: " & TEXTS["6.24"]
    check TEXTS["6.24"].placed(true) == PLACES_DESCRIBED.expected("6.24")  # `CLL 6.4`


suite "Chapter 7":
  test "Section 7.10":
    checkpoint "CLL 7.69: " & TEXTS["7.69"]
    check TEXTS["7.69"].placed(false) == PLACES_BRIDI.expected("7.69")  # `CLL 7.10`


suite "Chapter 8":
  test "Section 8.1":
    for number in ["8.7", "8.8"]:
      checkpoint "CLL " & number & ": " & TEXTS[number]
      check TEXTS[number].placed(false) == PLACES_BRIDI.expected(number)  # `CLL 8.1`


suite "Chapter 9":
  test "Section 9.2":
    checkpoint "CLL 9.4: " & TEXTS["9.4"]
    check TEXTS["9.4"].placed(false) == PLACES_BRIDI.expected("9.4")  # `CLL 9.2`

  test "Section 9.3":
    for number in ["9.8", "9.12", "9.13", "9.14", "9.15", "9.16", "9.17"]:
      checkpoint "CLL " & number & ": " & TEXTS[number]
      check TEXTS[number].placed(false) == PLACES_BRIDI.expected(number)  # `CLL 9.3`

  test "Section 9.4":
    for number in ["9.18", "9.19", "9.25"]:
      checkpoint "CLL " & number & ": " & TEXTS[number]
      check TEXTS[number].placed(false) == PLACES_BRIDI.expected(number)  # `CLL 9.4`
    for number in ["9.20", "9.21", "9.22", "9.23", "9.24"]:
      checkpoint "CLL " & number & ": " & TEXTS[number]
      check TEXTS[number].placed(true) == PLACES_DESCRIBED.expected(number)  # `CLL 9.4`

  test "Section 9.12":
    # lo selbri poi zo jai cu galfi cu ponse no stuzi ne'i `places.nim`
    skip()


suite "Chapter 14":
  test "Section 14.9":
    for number in ["14.53", "14.54", "14.57"]:
      checkpoint "CLL " & number & ": " & TEXTS[number]
      check TEXTS[number].placed(false) == PLACES_BRIDI.expected(number)  # `CLL 14.9`

  test "Section 14.10":
    for number in ["14.65", "14.66", "14.67", "14.68", "14.69"]:
      checkpoint "CLL " & number & ": " & TEXTS[number]
      check TEXTS[number].placed(false) == PLACES_BRIDI.expected(number)  # `CLL 14.10`

  test "Section 14.11":
    # lo sumti pe `termset` cu ponse no stuzi ne'i `places.nim`
    skip()


suite "Internal: Places":
  test "Bridi with only tags before its selbri leaves x1 empty, and FA KU empties its place":
    for (text, places) in PLACES_OWN:
      checkpoint text
      check text.placed(false) == places.sorted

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
