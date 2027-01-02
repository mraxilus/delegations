## Hold what field of numbers answers as browser does, by tables of what its field did.
##   Authority is Chromium 159 on Linux. Each row of tables was run there on 2027-01-01, by its
##       keys and its clipboard; random ones were drawn first, then run.
##   1,300 random steps and 260 random pastes were compared then. Each row here is one of those, or
##       was chosen for its edge.
##   14 of them part, by two differences that test of its own holds.

{.experimental: "strictFuncs".}

import std/[math, options, random, unittest]

import ../../src/glazier/numbers


const  #  Hold what field of numbers of browser did.
  NOT = NaN  ## Stand for number where browser said that text holds none.
  PASTES: seq[(string, int, int, string, string, float)] = @[  #!fix off
    # Text before, ends of what is marked in it, text that comes, text after and number it says.
    ("", 0, 0, "1.2.3", "1.23", 1.23),
    ("", 0, 0, "a1b2", "12", 12.0),
    ("", 0, 0, "1,5", "15", 15.0),
    ("", 0, 0, "1 000", "1000", 1000.0),
    ("", 0, 0, "--5", "--5", NOT),
    ("", 0, 0, "1e5e6", "1e56", 1e56),
    ("", 0, 0, "0x10", "010", 10.0),
    ("", 0, 0, "Infinity", "", NOT),
    ("", 0, 0, "１２．５", "12.5", 12.5),
    ("", 0, 0, "－３", "-3", -3.0),
    ("", 0, 0, "＋1", "1", 1.0),
    ("", 0, 0, "١٢", "", NOT),
    ("", 0, 0, "5-5", "5-5", NOT),
    ("", 0, 0, "1e+-3", "1e+3", 1000.0),
    ("1234", 2, 2, ".5", "12.534", 12.534),
    ("1234", 2, 2, "1.2.3", "121.2334", 121.2334),
    ("1234", 1, 3, "abc", "14", 14.0),
    ("-1.5", 2, 4, "3-9", "-13-9", NOT),
    ("12", 0, 0, "e", "e12", NOT),
    (".5", 2, 2, "+4", ".5+4", NOT),
    (".5", 0, 0, "5.-.", "5-.5", NOT),
    ("1e5", 1, 1, "80", "180e5", 18000000.0),
    ("+7", 1, 2, "x.5.1", "+.51", 0.51),
    ("-1.5", 1, 4, "5+e.3", "-5+e3", NOT),
    ("1e5", 0, 3, "9e0", "9e0", 9.0),
    ("-2e-3", 4, 4, "6", "-2e-63", -2e-63),
    ("1e5", 3, 3, "3", "1e53", 1e53),
    ("-1.5", 4, 4, "-97.", "-1.5-97", NOT),
    ("-2e-3", 3, 3, "2+E5e", "-2e-3", -0.002),
    ("-2e-3", 3, 4, "1-04+,", "-2e1043", NOT),
    ("120.75", 3, 3, "E3.9", "12039.75", 12039.75),
    ("+7", 1, 2, "+", "++", NOT),
    ("5.", 0, 2, ".9e8-", ".9e8", 90000000.0),
    ("-2e-3", 2, 4, "eEE ,", "-2e3", -2000.0),
    ("-1.5", 2, 4, "-8x9+-", "-1-89", NOT),
    ("5.", 0, 1, "9-9 9", "9-99.", NOT),
    ("+7", 0, 2, "ee1-57", "e157", NOT),
    ("-1.5", 0, 1, "e3 x.", "31.5", 31.5),
    ("+7", 0, 0, "x", "+7", 7.0),
    ("", 0, 0, ",-2.", "-2.", -2.0),
    ("1e5", 2, 2, "-0.0e.", "1e-005", 0.00001),
    ("-1.5", 1, 1, "48e0", "-4801.5", -4801.5),
  ]  #!fix on
  TEXTS: seq[(string, float)] = @[  #!fix off
    # Text that was typed, and number that browser read from it.
    ("5", 5.0), ("5.", 5.0), (".5", 0.5), ("+5", 5.0), ("+.5", 0.5), ("-.5", -0.5),
    ("00.10", 0.1), ("5.e3", 5000.0), ("1e-400", 0.0), ("1e39", 1e39),
    ("1.0000000000000000000001", 1.0), ("3.4028236e38", 3.4028236e38), ("-0", 0.0),
    ("", NOT), (".", NOT), ("-", NOT), ("+", NOT), ("-.", NOT), (".e3", NOT), (".5e", NOT),
    ("1e", NOT), ("1e-", NOT), ("e5", NOT), ("-e5", NOT), ("1e400", NOT), ("-1e400", NOT),
    ("1.7976931348623159e308", NOT),
  ]  #!fix on
  STEPS: seq[(float, float, bool, string)] = @[  #!fix off
    # Number before, step, whether arrow went up, and text after.
    (1.0, 0.1, true, "1.1"),
    (1.0, 0.1, false, "0.9"),
    (1.05, 0.1, true, "1.1"),
    (1.05, 0.1, false, "1"),
    (-0.05, 0.1, true, "0"),
    (-0.1, 0.1, true, "0"),
    (5.3, 0.5, true, "5.5"),
    (0.1, 0.3, true, "0.3"),
    (1000.0, 0.1, true, "1000.1"),
    (999999.9, 0.1, true, "1000000"),
    (123456.789, 1000.0, true, "124000"),
    (1e14, 1.0, true, "100000000000001"),
    (123456789012345.0, 1.0, true, "123456789012346"),
    (2e15, 4.0, true, "2000000000000004"),
    (1e17, 1000.0, true, "100000000000001000"),
    (1e20, 1e7, true, "1.0000000000001e+20"),
    (1e21, 1e8, true, "1.0000000000001e+21"),
    (5e21, 1e21, true, "6e+21"),
    (1e22, 1e21, true, "1.1e+22"),
    (1e300, 1e299, true, "1.1e+300"),
    (0.0, 1e16, true, "10000000000000000"),
    (0.0, 2.5e20, true, "2.5e+20"),
    (0.0, 1e-6, true, "0.000001"),
    (0.0, 1e-7, true, "1e-7"),
    (0.0, 3e-7, true, "3e-7"),
    (0.0, 0.000123456, true, "0.000123456"),
    (1e-7, 1e-9, true, "1.01e-7"),
    (0.1, 1e-10, true, "0.1000000001"),
    (-37022.1, 0.05, false, "-37022.15"),
    (-41248060.0, 7.0, true, "-41248053"),
    (1.214, 0.1, true, "1.3"),
    (-56494000.0, 0.125, false, "-56494000.125"),
    (-277715900000000.0, 7.0, true, "-277715899999993"),
    (96987100000000000000.0, 1e6, false, "9.6987099999999e+19"),
    (-27.75, 0.05, false, "-27.8"),
    (0.0000392, 1e-7, true, "0.0000393"),
    (-35752000.0, 0.1, true, "-35751999.9"),
    (-693.333, 1e-9, false, "-693.333000001"),
    (67.2271, 1e-9, false, "67.227099999"),
    (-2400000000.0, 0.1, true, "-2399999999.9"),
    (-270095600000.0, 4.0, true, "-270095599996"),
    (0.00850602, 0.1, true, "0.1"),
    (46797875000000.0, 12.5, true, "46797875000012.5"),
    (0.0004, 0.25, false, "0"),
    (-6900000000000000000.0, 1e6, true, "-6.899999999999e+18"),
  ]  #!fix on

func toFloat(text: openArray[char]): float = text.toNumber.get(NOT)
  ## Read number of text, and say `NOT` where it holds none, as tables do.

func isSame(a, b: float): bool = a == b or (a.isNaN and b.isNaN)
  ## Tell whether two rows say one number, or none.



suite "Internal: Numbers":
  test "text that comes at once loses each letter that no number goes on with there":
    for (text, first, last, comes, after, number) in PASTES:
      let (left, right) = (text[0..<first], text[last..^1])
      check left & left.lettersTaken(right, comes) & right == after
      check after.toFloat.isSame(number)


  test "text says number that browser reads from it, or none":
    for (text, number) in TEXTS:
      check text.toFloat.isSame(number)
    check 1 / toFloat("-0") == Inf  # Zero has no sign, so program writes none.
    # Text of program can hold anything.
    for text in ["abc", "5 cm", "1,5", " 5", "5 ", "nan", "inf", "1_000", "0x10", "5-5", "١"]:
      check text.toNumber.isNone


  test "arrow moves number to next multiple of step, and text holds each figure of that":
    for (number, step, is_up, text) in STEPS:
      let next = number.stepped(step, is_up)
      check next.toFigures(step) == text
      check text.toFloat.isStanding(next)


  test "number keeps what browser drops: figures past fifteenth, and power after plus":
    # Browser says 771875999999988 here, which is no multiple, and none for text.
    check stepped(771876000000000.0, 12.5, is_up = false).toFigures(12.5) == "771875999999987.5"
    check stepped(1184925000000.0, 0.125, is_up = false).toFigures(0.125) == "1184924999999.875"
    check "+3e7".toNumber == some(3e7)


  test "arrow other way comes back from each multiple, and out of each gap to its nearer end":
    const
      samples_scale = 200  # Take this many numbers of each size and step, on both sides of zero.
      exponents = -3..14  # Take sizes up to 10^14 steps, last whole power under bound of them.
      steps = [0.1, 1.0, 0.25, 5.0, 1e-4, 30.0]
      count_parted_least = 500
    var
      random = initRand(2063)
      count_parted = 0  # Count numbers whose text and product part, where naive rule fails.
    for step in steps:
      for exponent in exponents:
        for _ in 1..samples_scale:
          let
            multiple = round(random.rand(-1.0..1.0) * pow(10.0, float(exponent)))
            number = toFigures(step * multiple, step).toFloat
            (up, down) = (number.stepped(step, is_up = true), number.stepped(step, is_up = false))
          check up == step * (multiple + 1)
          check down == step * (multiple - 1)
          check up.toFigures(step).toFloat.stepped(step, is_up = false) == step * multiple
          if number != step * multiple: inc count_parted
          let between = step * (multiple + random.rand(0.1..0.9))
          if exponent > 12: continue  # Tenth of step is under last bit of larger number.
          check between.stepped(step, is_up = true) == step * (multiple + 1)
          check between.stepped(step, is_up = false) == step * multiple
    check count_parted > count_parted_least


  test "many steps at once come where as many single ones do, and no further than last number":
    const samples_walk = 2000
    var random = initRand(20270102)
    for _ in 1..samples_walk:
      let
        step = random.sample([0.1, 1.0, 0.25, 5.0, 1e-4, 30.0])
        count = random.rand(1..40)
        is_up = random.rand(1) == 0
        number = step * random.rand(-100.0..100.0)
      var walked = number
      for _ in 1..count: walked = walked.stepped(step, is_up)
      checkpoint $(number, step, count, is_up)
      check number.stepped(step, is_up, float(count)).toFigures(step) == walked.toFigures(step)
    for is_up in [false, true]:
      let most = if is_up: STEPS_NUMBER_MOST else: -STEPS_NUMBER_MOST
      check stepped(3.0, 0.5, is_up, count = 1e18) == 0.5 * most
      check stepped(3.0, 1e307, is_up, count = 1e18) == 3.0  # No float holds that one.


  test "number stays where no figure tells it from next one, and so does what is none":
    for number in [1e14, 1e60, -1e60, Inf, -Inf]:
      for is_up in [false, true]: check number.stepped(0.1, is_up) == number
    check NOT.stepped(0.1, is_up = true).isNaN
    for is_up in [false, true]:  # No float holds next one.
      let number = if is_up: 1.7e308 else: -1.7e308
      check number.stepped(1e307, is_up) == number
    # Step that goes nowhere moves nothing.
    for step in [0.0, -1.0, NOT, Inf]: check stepped(5.0, step, is_up = true) == 5.0


  test "text of number without step, and of one that is none, keeps what it is":
    for (number, step, text) in [(0.1, 0.0, "0.1"), (1 / 3, NOT, "0.3333333333333333"),
        (1 / 3, 0.0, "0.3333333333333333"), (1 / 3, Inf, "0.3333333333333333"),
        (-2.5, -1.0, "-2.5"), (1e22, Inf, "1e+22"), (9.99999, 0.001, "10"), (99.96, 0.1, "100"),
        (-0.0, 0.1, "0"), (5e-324, 5e-324, "5e-324"), (123.0, 1000.0, "100")]:
      check number.toFigures(step) == text
    check NOT.toFigures(0.1) == "nan"
    check (toFigures(Inf, 0.1), toFigures(-Inf, 0.1)) == ("inf", "-inf")


  test "field takes each letter that number can go on with, and no other":
    func typed(text: string): string = "".lettersTaken("", text)
      ## Give what empty field takes of letters that are typed one after other.
    # Whatever number is written can be typed again.
    var random = initRand(20630)
    const samples = 500
    for _ in 1..samples:
      let shown = $(random.rand(-1.0..1.0) * pow(10.0, random.rand(-300.0..300.0)))
      check typed(shown) == shown
    for letter in char.low..char.high:
      check isLetterTaken("", "", letter) == (letter in {'0'..'9', '.', 'e', 'E', '+', '-'})
    # One point, one power, and one sign beside each.
    check typed("6-1*2/3.4.5e2e") == "6-123.45e2"
    check typed("1e-5.5") == "1e-55"
    check typed("1e+5-") == "1e+5"
    check typed("---1") == "--1"
    # Letter lands between two parts of text too.
    for (left, right, letter) in [("", "1e5", '-'), ("1e", "5", '+'), ("1", "e5", '.'),
        ("-", "5", '1'), ("1.5", "", 'e'), ("1e-", "5", '1'), ("", "2e-5", '.')]:
      check isLetterTaken(left, right, letter)
    for (left, right, letter) in [("", "1e5", '+'), ("1", "e5", '-'), ("", "-5", '1'),
        ("", "-5", '-'), ("1e", "-5", '2'), ("", "1.5", 'e'), ("", "-5", '.'), ("1e", "5", '.'),
        ("1.5", "2", '.'), ("1", "2e5", 'E'), ("-", "5-3", '-'), ("-", "5-3", '+'),
        ("-5-", "3", '-'), ("5", "-3", '-')]:
      check not isLetterTaken(left, right, letter)


  test "text that holds bytes of no letter loses them, and field stays whole":
    var random = initRand(20631)
    const samples = 2000
    for _ in 1..samples:
      var comes = ""
      for _ in 1..random.rand(1..12): comes.add char(random.rand(0..255))
      for letter in "".lettersTaken("", comes):
        check letter in {'0'..'9', '.', 'e', 'E', '+', '-'}
    # Wide letter that end cuts is none.
    check "".lettersTaken("", "1\xEF\xBC") == "1"
    check "".lettersTaken("", "1\xEF") == "1"


  test "text stands for number that program holds of it, and for no other number":
    for (said, number) in [(0.0, 0.0), (1000.1, 1000.1), (45.123, 45.12300109863281),
        (1235.5, 1235.5000000000002), (-2.5, -2.5), (1e60, 1e60)]:
      check said.isStanding(number)
    for (said, number) in [(1235.0, 1234.56), (0.0, 1e-20), (1e-9, 0.0), (2.5, -2.5),
        (NOT, 0.0), (0.0, NOT), (NOT, NOT), (1000.1, 1000.2), (1.0, 1.0 + 2e-7)]:
      check not said.isStanding(number)
