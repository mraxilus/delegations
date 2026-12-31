## Read, write and step amounts, so that each one is short decimal in C and in JavaScript alike.
##   Amount is double, so coefficient below zero and distance of 1E-13 fit as size of 26 does.
##   Amount that nobody changed keeps each of its bits, since its text reads back whole.
##   Step counts whole units of last decimal place and divides once, so no tail grows.
##     0.1 added ten times gives 0.9999999999999999, and tenth step here gives 1.
##
##   |---------------|---------------------------------|------------------------------------|
##   | Text          | Where amount can be below zero  | Where it cannot                    |
##   |---------------|---------------------------------|------------------------------------|
##   | `2.5`         | value                           | value                              |
##   | `-2`          | value                           | step down by 2                     |
##   | `+2`          | value                           | step up by 2                       |
##   | `+=2`, `-=2`  | step                            | step                               |
##   |---------------|---------------------------------|------------------------------------|
##
##   Exponent takes `E`, as NIF writes it; reader takes `e` too, since people type that.
##   Cost: scale that its steps part holds at most 1E14 of them (`faults`).

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[math, options, parseutils, strutils]


type Scale* = object  ## Define which amounts one parameter takes.
  low*, high*: float
  step*: float = 1
  is_smooth*: bool
    ## Tell whether amount can stand between two steps; step then goes to next multiple of it.


const  #  Bound doubt of quotients, and forms of text.
  SLACK = 1e-6
    ## Hold part of step that amount can miss it by, since tenth of double misses by its last bit.
    ##   Same as number field of `contributor/ronri/pga_visualiser`; chosen there by hand.
  DRIFT = 4.5e-16
    ## Hold part of amount that it can miss step by, i.e. two of its last bits.
    ##   These grow with amount, and pass slack once it stands about 1E9 steps from zero.
  STEPS_MOST = 1e14
    ## Bound steps to largest amount, so that rounding their quotient finds nearest one.
    ##   Quotient misses by at most four parts in 2^53, so by 0.05 of step here.
  WHOLE_MOST = 9_007_199_254_740_992.0  ## Bound whole numbers that double holds each of.
  PLACES_PLAIN = -3..15  ## Bound place of decimal point that text writes without exponent.
  LETTERS_AMOUNT = 40  ## Bound text of amount; longest one that `toText` writes has 24 letters.



#[ Text ]#

func toText*(amount: float): string =
  ## Write amount by fewest digits that read back to same bits.
  ##   C and JavaScript choose same digits and other forms, as `0.0000001` and `1e-7`.
  ##   Text grows letter by letter, since slice breaks at compile time once Nim 2.4.4 made
  ##       JavaScript of it; `tests/test_suites_javascript.nim` trips on that.
  let raw = $abs(amount)
  var
    digits = ""
    place = 0  # Where point stands, counted from first digit that is no zero.
    at = 0
    is_past = false

  # Collect digits, and find place of point among them.
  while at < raw.len and raw[at] != 'e':
    if raw[at] == '.': is_past = true
    else:
      if digits.len > 0 or raw[at] != '0': digits.add raw[at]
      if not is_past: place += ord(digits.len > 0)
      elif digits.len == 0: dec place
    inc at
  var shift = 0
  if at < raw.len: discard raw.parseInt(shift, at + 1)
  place += shift
  while digits.len > 0 and digits[^1] == '0': digits.setLen digits.len - 1
  if digits.len == 0: return "0"

  # Write them around point, with exponent where zeros would be many.
  let
    is_plain = place in PLACES_PLAIN
    point = if is_plain: place else: 1
  if amount < 0: result.add '-'
  if point <= 0: result.add "0."
  for _ in point ..< 0: result.add '0'
  for i, digit in digits:
    if i > 0 and i == point: result.add '.'
    result.add digit
  for _ in digits.len ..< point: result.add '0'
  if not is_plain: result.add "E" & $(place - 1)


func pastDigits(text: string, first: int): int =
  ## Skip each digit from there on.
  ##   Nested in `numberStop` it captured text, and Nim 2.4.4 then stopped as `lamps.nim` checked
  ##       its table at compile time beside other suites; `tests/test_suites.nim` trips on it.
  result = first
  while result < text.len and text[result] in Digits: inc result


func numberStop*(text: string, first: int): int =
  ## Find where decimal that opens there ends, with its point and exponent; `first` where none does.
  ##   Decimal can open with point here, as people type `.5`.
  result = text.pastDigits(first)
  if result < text.len and text[result] == '.':
    let stop = text.pastDigits(result + 1)
    if stop > result + 1: result = stop
  if result == first or result >= text.len or text[result] notin {'e', 'E'}: return
  let
    digit = result + 1 + ord(result + 1 < text.len and text[result + 1] in {'-', '+'})
    stop = text.pastDigits(digit)
  if stop > digit: result = stop


func toAmount*(text: string): Option[float] =
  ## Read amount out of decimal, with sign and exponent where it has them.
  if text.len notin 1..LETTERS_AMOUNT: return
  let first = ord(text[0] in {'-', '+'})
  if first >= text.len or text[first] notin Digits or text.numberStop(first) < text.len: return
  let amount = text.parseFloat + 0.0  # Zero below zero becomes plain one.
  if abs(amount) < Inf: some(amount) else: none(float)



#[ Steps ]#

func places(amount: float): int =
  ## Count decimal places that amount takes.
  if amount == round(amount): return 0  # Most scales are whole, and text costs more than this.
  let text = amount.toText
  var is_past = false
  for i, letter in text:
    if letter == 'E':
      var shift = 0
      discard text.parseInt(shift, i + 1)
      return max(0, result - shift)
    result += ord(is_past)
    if letter == '.': is_past = true


func base(scale: Scale): float = (if scale.is_smooth: 0.0 else: scale.low)
  ## Read amount that steps count from.


func isNear(goal, amount, step: float): bool =
  ## Tell whether amount stands on that step, save for error of sums that led to it.
  abs(goal - amount) <= max(SLACK * step, DRIFT * abs(amount))


func nth*(scale: Scale, count: float): float =
  ## Give amount that stands whole count of steps from base.
  ##   Units of last place are whole and power of ten is exact, so quotient is nearest double.
  ##     Past `WHOLE_MOST` units, as smooth amount can stand, last bit of it can miss.
  let places = max(scale.step.places, scale.base.places)
  var power = 1.0
  for _ in 1..places: power *= 10
  (round(scale.base * power) + count * round(scale.step * power)) / power


func fitted*(scale: Scale, amount: float): Option[float] =
  ## Give amount as scale holds it; none past its bounds, or between two steps that part it.
  let goal =
    if scale.is_smooth: amount + 0.0  # Zero below zero becomes plain one.
    else: scale.nth(round((amount - scale.base) / scale.step))
  if goal >= scale.low and goal <= scale.high and isNear(goal, amount, scale.step):
    result = some(goal)


func stepped*(scale: Scale, now, by: float): Option[float] =
  ## Go by whole count of steps, up to last amount; amount between two steps goes to next one first.
  ##   None where `by` is no such count.
  ##   Smooth amount past `STEPS_MOST` goes to double nearest to sum, since doubles lie wide there.
  let count = round(by / scale.step)
  if count == 0 or not isNear(count * scale.step, by, scale.step): return
  let nearest = round((now - scale.base) / scale.step)
  var goal = now + by
  if abs(nearest) <= STEPS_MOST:

    # Compare amounts, since quotient of wide amount misses by more than its fraction tells.
    let
      at = scale.nth(nearest)
      start =
        if isNear(at, now, scale.step): nearest
        elif count > 0 and at > now: nearest - 1
        elif count < 0 and at < now: nearest + 1
        else: nearest
    goal = scale.nth(start + count)
  some(max(scale.low, min(scale.high, goal)))


func listed*(scale: Scale, most: int): seq[float] =
  ## List each amount that stands on step; none where they are more than that, or lie close.
  let count = (scale.high - scale.low) / scale.step
  if scale.is_smooth or count >= float(most): return
  for i in 0..int(round(count)): result.add scale.nth(float(i))


func faults*(scale: Scale): seq[string] =
  ## Say what is wrong with scale, for program that checks its table as it compiles.
  ##   Smooth one can reach past amounts that its steps move, so its amount next to zero counts.
  template expect(is_so: bool, fault: string) =
    ## Name fault where scale breaks rule.
    if not is_so: result.add fault
  expect(scale.step > 0 and scale.low < scale.high, "bounds hold no step")
  if result.len > 0: return
  let
    (low, high) = (abs(scale.low), abs(scale.high))
    most =
      if not scale.is_smooth: max(max(low, high), scale.high - scale.low)
      elif scale.low <= 0 and scale.high >= 0: 0.0
      else: min(low, high)
    power = pow(10.0, float(max(scale.step.places, scale.base.places)))
  expect(most / scale.step <= STEPS_MOST and most * power <= WHOLE_MOST,
    "steps are too small beside their amounts")
  if result.len > 0: return
  expect(scale.is_smooth or scale.fitted(scale.high) == some(scale.high),
    "steps miss one of two bounds")
