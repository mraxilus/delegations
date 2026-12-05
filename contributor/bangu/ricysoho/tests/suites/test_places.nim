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
    ("5.64", @["ti > zdani 1/1 Order", "do > xamgu 2/2 Linked", "mi > xamgu 3/3 Linked"]),
    ("5.66", @["mi > klama 1/1 Order", "le zarci > klama 2/2 Linked",
        "le zdani > klama 3/3 Linked"]),
    ("5.69", @["ti > zdani 1/1 Order", "mi > xamgu 3/3 Linked", "do > xamgu 2/2 Linked"]),
    ("5.71", @["ta > zdani 1/1 Order"]),
    ("5.112", @["le zarci > klama 2/1 Order", "la alis > klama 1/2 Order"]),
    ("5.113", @["le zarci > klama 1/1 Order", "la alis > klama 2/2 Order"]),
    ("5.114", @["le zarci > klama 2/1 Order", "la alis > klama 1/2 Order"]),
    ("14.53", @["do > dunda 3/3 Tag", "mi > dunda 1/1 Tag", "le cukta > dunda 2/2 Order",
        "do > lebna 3/3 Tag", "mi > lebna 1/1 Tag", "lo rupnu > lebna 2/2 Order"]),
    ("14.54", @["mi > dunda 1/1 Order", "le cukta > dunda 2/2 Order", "do > dunda 3/3 Order",
        "mi > lebna 1/1 Order", "lo rupnu > lebna 2/2 Order", "do > lebna 3/3 Order"]),
    ("14.57", @["le zarci > klama 2/2 Order", "le briju > dzukla 2/2 Order"]),
    ("7.69", @["mi > catlu 1/1 Order", "lo mlatu poi zo'e zbasu ke'a lei slasi > catlu 2/2 Order",
        "zo'e > zbasu 1/1 Order", "ke'a > zbasu 2/2 Order",
        "lo mlatu poi zo'e zbasu ke'a lei slasi > zbasu 2/2 Clause",
        "lei slasi > zbasu 3/3 Order"]),
    ("8.7", @["ti poi nazbi > barda 1/1 Order", "ti poi nazbi > nazbi 1/1 Presumed"]),
    ("8.8", @["tu poi le mlatu pu lacpu > ratcu 1/1 Order", "le mlatu > lacpu 1/1 Order"]),
  ]
    ## lo stuzi poi na krinu lo nu skicu ja'i pa mupli pe `CLL`
    ##   .i `8.8` cu ponse no stuzi pe le sumti poi le jufra cu skicu ke'a
    ##   .i ki'u bo le pamoi stuzi na kunti
    ##   .ije lo te tcidu cu facki le stuzi to `CLL 8.1` toi
  PLACES_DESCRIBED = [
    ("9.20", @["le klama > klama 1/1 Description"]),
    ("9.21", @["le se klama > klama 2/1 Description"]),
    ("9.22", @["le te klama > klama 3/1 Description"]),
    ("9.23", @["le ve klama > klama 4/1 Description"]),
    ("9.24", @["le xe klama > klama 5/1 Description"]),
    ("5.73", @["le xamgu be do noi barda > xamgu 1/1 Description"]),
  ]
    ## lo stuzi poi krinu lo nu skicu ja'i pa mupli pe `CLL`
  COUNT_PLACES_LEAST = 7000
    ## lo klani be lo stuzi poi le cipra cu facki ke'a ne'i le selci'agri
    ##   .i ca lo nu le cipra cu se jmina kei le klani cu du li 7441


func words(reading: ReadingMarked, first, last: int): string =
  ## le lerfu pe lo valsi poi zvati `first` bi'o `last`
  (first .. last).mapIt(reading.occurrences[it].text).join(" ")


func shown(reading: ReadingMarked, place: Place): string =
  ## pa stuzi ta'i lo selci'a mu'u `la bastn > klama 2/1 Order`
  reading.words(place.first, place.last) & " > " & reading.occurrences[place.head].text & " " &
      $place.place & "/" & $place.position & " " & $place.basis


func textsCll(): Table[string, string] =
  ## le selci'a pe ro mupli pe `CLL` ta'i le namcu pe le mupli
  for example in EXAMPLES_CLL:
    result[example.number] = example.rows.join(" ").multiReplace(("[", ""), ("]", ""))


suite "Places of sumti":
  let texts = textsCll()

  test "Each sumti fills the place that CLL gives it":
    for (number, expected) in PLACES_BRIDI:
      let
        reading = texts[number].readTextMarked
        found = reading.toPlaces.filterIt(it.basis != Basis.Description).mapIt(reading.shown(it))
      check found.sorted == expected.sorted
      if found.sorted != expected.sorted: checkpoint "CLL " & number & ": " & texts[number]

  test "Each description fills the first place of its selbri":
    for (number, expected) in PLACES_DESCRIBED:
      let
        reading = texts[number].readTextMarked
        found = reading.toPlaces.filterIt(it.basis == Basis.Description).mapIt(reading.shown(it))
      check found == expected
      if found != expected: checkpoint "CLL " & number & ": " & texts[number]

  test "No two untagged sumti fill one place, and each place lies inside its text":
    var count = 0
    for (name, text) in textsCorpora():
      let reading = text.readTextMarked
      var seen: CountTable[(int, int)]
      for place in reading.toPlaces:
        inc count
        check place.first <= place.last and place.last < reading.occurrences.len
        check place.head < reading.occurrences.len
        check place.place >= 1 and place.position >= 1
        if place.basis == Basis.Order: seen.inc (place.head, place.position)
      for key, times in seen:
        check times == 1
        if times != 1: checkpoint name & ": " & text
    check count >= COUNT_PLACES_LEAST
