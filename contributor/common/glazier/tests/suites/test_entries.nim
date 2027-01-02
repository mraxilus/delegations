## Hold which entry keys and letters lead to, by rows of what list of browser did.
##   Authority is Chromium 159 on Linux. Each row was run there on 2027-01-01, by its keys.
##   900 random keys and letters on 150 random lists were compared then, and none parted. Rows here
##       are 40 of those lists.

{.experimental: "strictFuncs".}

import std/[options, random, sequtils, strutils, unittest]

import ../../src/glazier/entries {.all.}


const ROWS: seq[(seq[string], string, int, string, seq[int])] = @[  #!fix off
    # Names, which ones are grey, chosen one, keys, and entry after each of them.
    #   `wait` is time after which next letter begins word of its own. Letters come one by one.
    (@["bean", "120", "ss", "blue moon", "ñandu", "10"],
      "100000", 0, "z ArrowDown End PageUp 5 u", @[0, 1, 5, 2, 2, 2]),
    (@["ab", "(x)", "ss", "∧ wedge", "cherry", "Élan", "bean", "apple", "apple", "apple", "ab"],
      "00010000000", 2, "5 End PageUp 2 ArrowUp ss", @[2, 10, 7, 7, 6, 6]),
    (@["bean", "elm", "ab", "elm", "bean", "ß", "über", "blue moon", "cherry"],
      "000010100", 5, "End a wait Home Home z", @[8, 2, 2, 0, 0, 0]),
    (@["ñandu"],
      "0", 0, "ArrowUp ArrowUp ArrowUp ArrowUp ArrowDown ArrowUp", @[0, 0, 0, 0, 0, 0]),
    (@["ß", "bean", "∧ wedge", "(x)", "(x)", "über", "ñandu", "blue moon", "-5", "Blue", "elm",
      "cherry"],
      "000010000000", 0, "5 PageDown l Home End el", @[0, 3, 3, 0, 11, 11]),
    (@["10", "Apricot", "-5"],
      "101", 0, "b ArrowUp Home End Home ArrowDown", @[0, 0, 1, 1, 1, 1]),
    (@["12", "(x)", "120", "apple", "ab", "über", "(x)"],
      "0001000", 6, "ab aa ArrowUp PageDown zz PageUp", @[4, 4, 2, 5, 5, 2]),
    (@["-5", "Apricot", "cherry", "ı", "Zebra", "elm", "120"],
      "0100100", 3, "Home ArrowDown aa PageDown ab ArrowDown", @[0, 2, 2, 5, 5, 6]),
    (@["-5", "cherry"],
      "00", 0, "n ArrowDown wait PageUp PageDown bl", @[0, 1, 1, 0, 1, 1]),
    (@["Élan", "cherry", "über", "ı", "a b", "über", "blue moon", "İ", "İ", "Blue"],
      "0001000000", 9, "ArrowDown ArrowDown a - 5 ArrowDown", @[9, 9, 4, 4, 4, 5]),
    (@["10", "∧ wedge", "∧ wedge", "Apricot", "ß"],
      "00000", 1, "PageUp ArrowDown 1 PageUp ArrowUp el", @[0, 1, 0, 0, 0, 0]),
    (@["∧ wedge", "Élan", "10", "blue moon", "ss", "apple", "Blue", "über", "Zebra", "-5", "(x)",
      "(x)"],
      "010000100100", 11, "PageUp ArrowUp ArrowDown PageUp ArrowUp End", @[8, 7, 8, 5, 4, 11]),
    (@["∧ wedge", "10"],
      "00", 0, "0 5 5 End PageUp ArrowDown", @[0, 0, 0, 1, 0, 1]),
    (@["a b", "İ", "no", "ss"],
      "1000", 1, "ArrowUp 1 ab ArrowUp End ss", @[1, 1, 1, 1, 3, 3]),
    (@["120", "∧ wedge", "elm", "ab", "120", "120"],
      "010000", 5, "ArrowDown a c End 12 0", @[5, 3, 3, 5, 5, 5]),
    (@["Apricot", "blue moon", "-5", "120"],
      "0000", 3, "ArrowDown bl ArrowUp PageDown PageDown ArrowUp", @[3, 1, 0, 3, 3, 2]),
    (@["elm", "a b", "ß", "zoo", "Apricot", "cherry"],
      "000000", 3, "u ArrowUp ArrowDown aa Home ArrowUp", @[3, 2, 3, 3, 0, 0]),
    (@["blue moon"],
      "0", 0, "e ArrowDown ArrowDown n bl u", @[0, 0, 0, 0, 0, 0]),
    (@["Apricot", "Zebra", "cherry", "∧ wedge", "a b", "elm"],
      "000010", 1, "ArrowUp ss b ArrowDown z End", @[0, 0, 0, 1, 1, 5]),
    (@["-5", "-5", "Zebra", "Blue", "İ", "∧ wedge", "Apricot", "10", "Zebra", "12"],
      "0000101000", 5, "ArrowDown ArrowDown ArrowDown b ArrowUp ArrowUp", @[7, 8, 9, 3, 2, 1]),
    (@["cherry", "a b", "cherry", " ember", "İ", "blue moon", "blue moon", " ember"],
      "00000100", 3, "0 5 z ArrowDown bl z", @[3, 3, 3, 4, 4, 4]),
    (@[" ember", "İ", "∧ wedge", "zoo", "ñandu"],
      "00000", 2, "12 12 zz - - ArrowUp", @[2, 2, 2, 2, 2, 1]),
    (@["blue moon"],
      "0", 0, "PageUp n 5 ss ArrowDown ArrowDown", @[0, 0, 0, 0, 0, 0]),
    (@["zoo", "Blue", "120", "no", "über", "10", "İ"],
      "0111000", 6, "c ArrowDown ab zz ab 2", @[6, 6, 6, 6, 6, 6]),
    (@["İ", " ember"],
      "00", 1, "bl PageDown ArrowUp ArrowDown u e", @[1, 1, 0, 1, 1, 1]),
    (@["cherry", "a b", "12", "10", "(x)", "ss", "120"],
      "1000000", 3, "End Home z bl 1 ArrowDown", @[6, 1, 1, 1, 1, 2]),
    (@["İ", "ñandu", "ı"],
      "000", 0, "End el ArrowUp c b ArrowDown", @[2, 2, 1, 1, 1, 2]),
    (@["cherry", "Apricot"],
      "10", 0, "Home PageDown u End bl el", @[1, 1, 1, 1, 1, 1]),
    (@[" ember", "apple", "Élan", " ember", "Blue", "ab", "Élan", "ñandu", "(x)", "İ"],
      "0000000101", 7, "( c c e ab e", @[8, 8, 8, 8, 8, 8]),
    (@["über", "12", "İ", "no", "no", "10"],
      "000010", 4, "u ArrowUp Home ( c PageUp", @[0, 0, 0, 0, 0, 0]),
    (@["bean", "über", "Apricot", "10", "bean", "no", "Blue"],
      "1000010", 0, "ArrowUp PageDown n ArrowDown PageUp ArrowDown", @[0, 3, 3, 4, 1, 2]),
    (@["ß", "ı"],
      "00", 0, "e ArrowDown PageDown ArrowUp ArrowUp u", @[0, 1, 1, 0, 0, 0]),
    (@["(x)", "bean", "apple", "zoo", "ab", "ß", "blue moon"],
      "0110110", 3, "ArrowUp End End zz PageUp End", @[0, 6, 6, 3, 0, 6]),
    (@["12", "∧ wedge", "no", "cherry", "apple", "blue moon", "cherry"],
      "0100001", 1, "ab ab b n Home el", @[4, 4, 4, 4, 0, 0]),
    (@["ab", "ab", "∧ wedge", " ember", "Apricot", "Apricot", "120", "-5", "İ"],
      "011000010", 7, "ab - b 1 z PageDown", @[0, 0, 0, 0, 0, 3]),
    (@["Apricot", "(x)", "bean", "über", "Zebra"],
      "01000", 4, "PageUp ArrowDown Home PageDown ArrowUp End", @[0, 2, 0, 3, 2, 4]),
    (@["blue moon", "120", "Élan", "10", "Zebra"],
      "00000", 1, "c b ArrowUp 5 ArrowDown End", @[1, 1, 0, 0, 1, 4]),
    (@["İ", "no", "12", "bean", "bean"],
      "00011", 3, "ArrowUp Home End PageDown e ArrowUp", @[2, 0, 2, 2, 2, 1]),
    (@["cherry", " ember", "ab", "-5", "(x)", "-5", "Apricot"],
      "0110000", 0, "End 0 ArrowUp bl l End", @[6, 6, 5, 5, 5, 6]),
    (@["-5", "ñandu", "über", "12", "ß", "Apricot"],
      "100000", 0, "PageUp PageDown wait ArrowUp ArrowUp 0", @[0, 3, 3, 2, 1, 1]),
  ]  #!fix on
  ## Hold what browser did.

func toGreys(marks: string): seq[bool] = marks.mapIt(it == '1')
  ## Read which entries are grey.


func act(
  word: var Word, names: seq[string], greys: seq[bool], entry: int, key: string, now: var float
): int =
  ## Do what key does to shut list.
  now += 0.01
  case key
  of "ArrowUp", "ArrowDown": entryBeside(names.len, entry, greys, key == "ArrowUp")
  of "PageUp", "PageDown":
    entryBeside(names.len, entry, greys, key == "PageUp", ENTRIES_PAGE)
  of "Home", "End": entryAtEnd(names.len, entry, greys, is_last = key == "End")
  of "wait":
    now += 1
    entry
  else:
    var found = entry
    for letter in key: found = word.seek(names, names.len, found, greys, $letter, now).get(found)
    found



suite "Internal: Entries":
  test "keys and letters lead where those of page did":
    for (names, marks, entry, keys, left) in ROWS:
      let pressed = keys.split(' ')
      var
        word: Word
        (now, at) = (100.0, entry)
      for i, key in pressed:
        at = word.act(names, marks.toGreys, at, key, now)
        check (names, keys, i, at) == (names, keys, i, left[i])


  test "no key and no letter leads to grey entry, past end of list, or out of list with none":
    var random = initRand(2027)
    const samples = 2000
    for _ in 1..samples:
      let
        names = newSeqWith(random.rand(0..6), $char(random.rand(ord('a')..ord('c'))))
        greys = newSeqWith(random.rand(0..6), random.rand(3) == 0)
        entry = if names.len == 0: 0 else: random.rand(names.high)
      var (word, now) = (Word(), 1.0)
      for key in [
        "ArrowUp", "ArrowDown", "PageUp", "PageDown", "Home", "End", "a", "b", "ab"
      ]:
        let at = word.act(names, greys, entry, key, now)
        check at == entry or (at in 0..names.high and not (at < greys.len and greys[at]))


  test "letter is found with mark and without, whatever its case, and blank before name counts not":
    for (names, letters, found) in [
      (@["x", "Élan"], "e", 1), (@["x", "Élan"], "É", 1), (@["x", "elan"], "é", 1),
      (@["x", "Straße"], "s", 1), (@["x", "ßa"], "s", 1), (@["x", "  blank"], "b", 1),
      (@["x", "žaba"], "Z", 1), (@["x", "∧ wedge"], "∧", 1), (@["x", "Ørn"], "o", -1),
      (@["x", "Ørn"], "ø", 1), (@["x", "y"], "z", -1), (@["x"], "x", 0),
    ]:
      var word: Word
      check (names, letters, word.seek(names, names.len, 0, [], letters, 9).get(-1)) ==
          (names, letters, found)


  test "a name is begun by the letters that it is begun by once all of it is folded":
    const
      samples = 20_000
      found_least = 6000  #  Expect so many names that letters begin.
      pieces = ["a", "B", "ß", "É", "ñ", "İ", "ı", "∧", " ", "\t", "s", "S", "1", "\xff", "🎵"]
    var
      random = initRand(2027)
      count_found = 0
    for _ in 1..samples:
      let
        name = newSeqWith(random.rand(0..5), random.sample(pieces)).join
        whole = name.strip(trailing = false).folded
        # Seek other letters in half of them, and letters that it begins with in other half.
        sought =
          if random.rand(1) == 0: newSeqWith(random.rand(0..3), random.sample(pieces)).join.folded
          else: whole[0..<random.rand(0..whole.len)]
        is_begun = whole.startsWith(sought)
      check (name, sought, name.isBegunBy(sought)) == (name, sought, is_begun)
      count_found += int(is_begun and sought.len > 0)
    check count_found >= found_least


  test "letters join for one second, and same one walks each name by it":
    let names = @["a", "ab", "b", "aa", "a"]
    for (letters, pauses, left) in [
      ("ab", @[0.0, 1.0], @[1, 1]), ("ab", @[0.0, 1.001], @[1, 2]),
      ("aaaa", @[0.0, 0.1, 0.1, 0.1], @[1, 3, 4, 0]),
      ("aaaa", @[0.0, 2.0, 2.0, 2.0], @[1, 3, 4, 0]),
      ("aba", @[0.0, 0.1, 0.1], @[1, 1, 1]), ("bab", @[0.0, 0.1, 2.0], @[2, 2, 2]),
    ]:
      var
        word: Word
        (now, at) = (5.0, 0)
      for i, letter in letters:
        now += pauses[i]
        at = word.seek(names, names.len, at, [], $letter, now).get(at)
        check (letters, pauses, i, at) == (letters, pauses, i, left[i])
