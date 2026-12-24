discard """
action: run
cmd: "nim c --hints:off -d:testing -d:nimUnittestAbortOnError:on $options $file"
"""
## Hold name of project to rules of CLL that build it, and to folder that carries it.
##   Section 4.6 gives each short form that word can have, so test derives them all.
##     Name then takes one of them, and never form that book cannot give.
##   Not covered: whether list of rafsi assigns that form to its word, which parser alone knows.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[os, strutils, unittest]

import ../src/rictaigau


const  #  List letters of lojban, and short forms of word by its shape.
  VOWELS = {'a', 'e', 'i', 'o', 'u'}  ## List vowels that end word, so `y` stays out.
  DIPHTHONGS = ["ai", "ei", "oi", "au"]  ## List vowel pairs of rafsi that holds no apostrophe.
  PAIRS_INITIAL = ["bl", "kl", "sk", "sn", "tr"]
    ## List consonant pairs that open rafsi, of those that words below can give (CLL 3.7).
  FORMS_CVCCV = ["123", "124", "12'5", "125", "345", "132"]
    ## List short forms of word such as `tarmi`, each by number of its letters.
  FORMS_CCVCV = ["134", "234", "13'5", "135", "23'5", "235", "123"]
    ## List short forms of word such as `tricu`, each by number of its letters.


func isAllowed(rafsi: string): bool =
  ## Decide whether short form keeps both restrictions of CLL 4.6.
  ##   Consonant pair can open word, and vowel pair with no apostrophe is diphthong.
  if rafsi[1] notin VOWELS: rafsi[0..1] in PAIRS_INITIAL
  elif rafsi[2] in VOWELS: rafsi[1..2] in DIPHTHONGS
  else: true


func rafsiShort(word: string): seq[string] =
  ## List each short form that CLL 4.6 allows word, by its shape.
  let forms = if word[1] in VOWELS: @FORMS_CVCCV else: @FORMS_CCVCV
  for form in forms:
    var rafsi: string
    for digit in form:
      rafsi.add (if digit == '\'': digit else: word[digit.ord - '1'.ord])
    if rafsi.isAllowed: result.add rafsi


func isClustered(word: string): bool =
  ## Decide whether two consonants stand together in first five letters of word.
  ##   `y` and apostrophe count as no letter there (CLL 4.3).
  let letters = word.multiReplace(("y", ""), ("'", ""))
  for i in 0 ..< min(letters.len, 5) - 1:
    if letters[i] notin VOWELS and letters[i+1] notin VOWELS: return true



suite "Chapter 4":
  test "Section 4.3":
    check "bisycla".isClustered and "ro'inre'o".isClustered  # 4.3
    check not "da'amei".isClustered  # 4.3
    check NAME[^1] in VOWELS  # 4.3
    check NAME.isClustered  # 4.3


  test "Section 4.6":
    check "sakli".rafsiShort == ["sak", "sal", "sa'i", "sai", "kli", "ska"]  # 4.6
    check "blaci".rafsiShort == ["bac", "lac", "ba'i", "bai", "la'i", "lai", "bla"]  # 4.6
    check "mamta".rafsiShort == ["mam", "mat", "ma'a"]  # 4.6
    for part, rafsi in LUT_RAFSI_BY_PART: check rafsi in rafsiShort($part)  # 4.6



suite "Internal: Name":
  test "folder and package of project carry its name":
    let folder = currentSourcePath().parentDir.parentDir
    check folder.lastPathPart == NAME
    check fileExists(folder / NAME & ".nimble")
