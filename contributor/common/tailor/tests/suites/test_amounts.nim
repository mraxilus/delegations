## Test amounts: text that reads back whole, and steps that leave no tail.
##   Same samples run in C and in JavaScript, so both write one text (`TEXTS_KNOWN`).

{.experimental: "strictFuncs".}

import std/[math, options, random, strutils, unittest]

import ../../src/tailor/amounts


const
  SAMPLES = 20_000  #  Count random amounts of each law.
  TEXTS_KNOWN = [
    (0.0, "0"), (-0.0, "0"), (26.0, "26"), (-2.5, "-2.5"), (0.1, "0.1"), (0.0001, "0.0001"),
    (0.00001, "1E-5"), (1.5e-7, "1.5E-7"), (1e-13, "1E-13"), (5e8, "500000000"),
    (123456789.125, "123456789.125"), (1e14, "100000000000000"), (1e15, "1E15"),
    (-2.5e21, "-2.5E21"), (5e-324, "5E-324"), (1.7976931348623157e308, "1.7976931348623157E308"),
    (0.1 + 0.2, "0.30000000000000004")
  ]
    #  Hold one amount of each form, and each end of double.
  SCALES = [
    Scale(low: -100, high: 100, step: 0.1), Scale(low: 0, high: 3, step: 0.25),
    Scale(low: -20, high: 20, step: 2), Scale(low: 14, high: 40), Scale(low: 1, high: 19, step: 2),
    Scale(low: 0.05, high: 0.95, step: 0.3), Scale(low: -1e-6, high: 1e-6, step: 1e-9)
  ]
    #  Hold scales whose steps end in fraction, start off zero, and go below it.
  DISTANCE = Scale(low: 1e-13, high: 5e8, step: 0.5, is_smooth: true)
    #  Hold widest field of `contributor/ronri/pga_visualiser`.


proc amountAny(generator: var Rand): float =
  ## Give random amount of any size, out of decimal that C and JavaScript read alike.
  var text = if generator.rand(1) == 0: "-" else: ""
  text.add $generator.rand(1..9) & "."
  for _ in 0..generator.rand(17): text.add $generator.rand(9)
  text.add "E" & $generator.rand(-300..300)
  text.toAmount.get


suite "Internal: Amounts":
  test "amount has one text in each language":
    for (amount, text) in TEXTS_KNOWN:
      checkpoint text
      check amount.toText == text


  test "text of amount gives each of its bits back":
    var generator = initRand(0)
    for (amount, text) in TEXTS_KNOWN: check text.toAmount == some(amount + 0.0)
    for _ in 1..SAMPLES:
      let amount = generator.amountAny
      checkpoint amount.toText
      check amount.toText.toAmount == some(amount)


  test "text that is no amount gives none":
    for text in ["", "-", "+", ".", ".5", "5.", "1e", "1E-", "1e+", "--2", "+-2", "1.2.3", "1e400",
        "nan", "inf", "0x1", "1_0", "1e2e3", "1 2", "1,5", "+=2", "9".repeat(41)]:
      checkpoint text
      check text.toAmount.isNone
    check "1e-13".toAmount == "1E-13".toAmount and "+2".toAmount == some(2.0)


  test "steps go up and down over same amounts, and each one is short":
    for scale in SCALES:
      check scale.faults.len == 0
      let count = int(round((scale.high - scale.low) / scale.step))
      var seen = @[scale.low]
      for _ in 1..count: seen.add scale.stepped(seen[^1], scale.step).get
      check seen[^1] == scale.high and scale.stepped(scale.high, scale.step) == some(scale.high)
      for i in countdown(seen.high, 1):
        check seen[i - 1] < seen[i] and scale.stepped(seen[i], -scale.step) == some(seen[i - 1])
        check scale.fitted(seen[i]) == some(seen[i])

        # Text of low bound and of step together bound how long text of any amount is.
        check seen[i].toText.len <= scale.low.toText.len + scale.step.toText.len + 2


  test "several steps at once are as many single ones":
    for scale in SCALES:
      for by in [2, 3, 5]:
        var now = scale.low
        for _ in 1..by: now = scale.stepped(now, scale.step).get
        check scale.stepped(scale.low, scale.step * float(by)) == some(now)


  test "amount between two steps is refused, save where scale is smooth":
    var generator = initRand(1)
    for scale in SCALES:
      check scale.fitted(scale.low + scale.step / 2).isNone
      check scale.fitted(scale.low - scale.step).isNone
      check scale.fitted(scale.high + scale.step).isNone and scale.fitted(NaN).isNone
    check Scale(low: 0, high: 1, step: 0.1).fitted(0.1 + 0.2) == some(0.3)
    for _ in 1..SAMPLES:
      let amount = pow(10.0, generator.rand(-12.9..8.6))
      check DISTANCE.fitted(amount) == some(amount)
    for amount in [0.0, 1e-14, 5.1e8, -1.0, Inf, NaN]: check DISTANCE.fitted(amount).isNone


  test "step of smooth amount goes to next multiple, and stops at its bounds":
    for (now, by, goal) in [
      (0.37, 0.5, 0.5), (0.37, -0.5, 1e-13), (1.0, 0.5, 1.5), (1.0, -0.5, 0.5), (1.2, 1.0, 2.0),
      (1.2, -1.0, 0.5), (1e-13, 0.5, 0.5), (0.5, -0.5, 1e-13), (1e-13, -0.5, 1e-13),
      (5e8, 0.5, 5e8), (499_999_999.7, 0.5, 5e8)
    ]:
      checkpoint now.toText & " " & by.toText
      check DISTANCE.stepped(now, by) == some(goal)
    for by in [0.0, 0.3, 0.7, NaN, Inf]: check DISTANCE.stepped(1, by).isNone


  test "each scale without fault steps up and back from any of its amounts":
    var
      generator = initRand(2)
      count = 0
    for _ in 1..SAMPLES:
      let
        step = float(generator.sample([1, 2, 5, 25])) / generator.sample([1.0, 10.0, 1e3, 1e6])
        low = float(generator.rand(-3_000_000..3_000_000)) / generator.sample([1.0, 1e3, 1e6])
        is_smooth = generator.rand(1) == 0
        most = float(generator.rand(1..1000)) * generator.sample([1.0, 1e3, 1e6])
        whole = Scale(low: low, high: low + most, step: step, is_smooth: true)
      if whole.faults.len > 0: continue
      let scale = Scale(low: low, high: whole.nth(floor(whole.high / step)), step: step,
          is_smooth: is_smooth)
      if scale.faults.len > 0 or scale.high - scale.low < 2 * step: continue
      inc count
      let
        steps = floor((scale.high - scale.low) / step)
        now = if is_smooth: generator.rand(low .. scale.high - step)
          else: scale.nth(float(generator.rand(int(steps) - 1)))
        next = scale.stepped(now, step).get
      checkpoint $scale & " " & now.toText
      check next > now and next - now <= step * 1.00001
      check (if is_smooth: scale.stepped(next, -step).get < next
        else: scale.stepped(next, -step) == some(now))
    check count >= SAMPLES div 10  # Fewer would mean that hardly any random scale was whole.


  test "short list holds each amount, and long or smooth one holds none":
    check Scale(low: -1, high: 1, step: 0.5).listed(9) == @[-1.0, -0.5, 0.0, 0.5, 1.0]
    check Scale(low: 1, high: 9).listed(9).len == 9 and Scale(low: 0, high: 9).listed(9).len == 0
    check Scale(low: 0, high: 1, is_smooth: true).listed(9).len == 0


  test "scale that double cannot count is named":
    check DISTANCE.faults.len == 0
    for scale in [
      Scale(low: 0, high: 0), Scale(low: 1, high: 0), Scale(low: 0, high: 1, step: 0),
      Scale(low: 0, high: 1, step: -1), Scale(low: 0, high: 1, step: 0.3),
      Scale(low: 0, high: 5e8, step: 0.01), Scale(low: 0, high: 1e18, step: 1e10),
      Scale(low: 0, high: 1e18, step: 1e8), Scale(low: 1000, high: 1001, step: 1e-8),
      Scale(low: 2_451_545, high: 2_488_070, step: 0.0001),
      Scale(low: 2_451_545, high: 2_488_070, step: 0.0001, is_smooth: true),
      Scale(low: 0, high: NaN)
    ]:
      checkpoint $scale
      check scale.faults.len == 1
