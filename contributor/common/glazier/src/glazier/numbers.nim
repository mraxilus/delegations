## Read, step and write number as field of numbers does, on page and in window alike.
##   Browser gives page its field, which takes letters and steps by itself. Window has neither.
##     So `fields.nim` asks these rules in window, and page asks those that its field lacks.
##   Authority is Chromium 159 on Linux, whose page suite compares row by row.
##     Each rule was measured there on 2027-01-01, or read in its source where line says so.
##   Number is decimal there, where float holds no tenth. So step is counted in whole steps here,
##       and written in figures that multiple of that step can have.
##   Difference: number that is so many steps from zero that no figure tells next one stays, where
##       browser goes on. Page that wants both alike takes key away there.
##   Difference: text of step keeps figures past fifteenth, which browser rounds off where there is
##       point among them. So 771,876,000,000,000 less 12.5 says multiple of 12.5 here alone.
##   Difference: `+3e7` is number here, and none in browser, which takes both `+3` and `3e7`.

{.experimental: "strictFuncs".}

import std/[math, options, sequtils, strutils, unicode]


const  #  Fix how far number field lets number and its text part, and how drag moves it.
  STEPS_NUMBER_MOST* = 1e15
    ## Step number until it is so many steps from zero.
    ##   Float tells fifteen figures apart, so further on two steps can be one number.
  SHARE_TEXT_APART = 1e-7
    ## Take text for number where two part by no more than this share.
    ##   Program that keeps its number in single precision parts them by 6e-8 at most.
  FIGURES_MOST = 17  ## Write no more figures than this, since float holds none past them.
  POWER_PLAIN_LEAST = -6  ## Write number plainly from this power of ten on, as browser does.
  POWER_PLAIN_MOST = 17
    ## Write it so up to this one, which fills eighteen figures of `Decimal` of browser.
  PIXELS_DRAG_LEAST* = 6.0
    ## Take press for drag once pointer went so far across.
    ##   Number fields of `pga_visualiser` do so, and its users know it from there.
  PIXELS_STEP_DRAG* = 10.0
    ## Move number by one step for so many pixels of drag, as those fields do.

  DIGITS = {'0'..'9'}
  POWERS = {'e', 'E'}
  SIGNS = {'+', '-'}
  WIDES = 0xFF0D..0xFF19
    ## Name wide minus, point and digits, which Chinese, Japanese and Korean keyboards type.
    ##   Wide slash stands among them, and no number takes it.
  WIDE_APART = 0xFEE0  ## Find plain letter so far before its wide one.



#[ Text and Number ]#

func toNumber*(text: openArray[char]): Option[float] =
  ## Read number that text of field says; none where it says none, or one that no float holds.
  ##   Text says it by digits, with sign before them, point among them, and power of ten after.
  ##   Browser takes point with no digit on one side of it too, and so does this.
  var
    at = 0
    count_digits = 0

  template skip(letters: set[char]): int =
    ## Go past each of these letters, and count them.
    let first = at
    while at < text.len and text[at] in letters: inc at
    at - first

  template skipSign() =
    ## Go past one sign, where it stands here.
    if at < text.len and text[at] in SIGNS: inc at

  # Hold text to form of number, since routine that reads it takes other forms too.
  skipSign
  count_digits = skip(DIGITS)
  if at < text.len and text[at] == '.':
    inc at
    count_digits += skip(DIGITS)
  if count_digits == 0: return
  if at < text.len and text[at] in POWERS:
    inc at
    skipSign
    if skip(DIGITS) == 0: return
  if at < text.len: return

  # Read it, and leave out what is too large for float. Sum takes sign off zero.
  let number = parseFloat(text.substr)
  if abs(number) < Inf: result = some(number + 0.0)


func toDigits(number: float): tuple[digits: string, power: int] =
  ## Split number that is over zero into digits that tell it from each other float, and power of ten
  ##     that first one counts.
  let
    text = $number
    at_power = text.find(POWERS)
    plain = if at_power < 0: text else: text[0..<at_power]
    at_point = plain.find('.')
  result.digits = plain.replace(".", "")
  result.power = (if at_point < 0: plain.len else: at_point) - 1
  if at_power >= 0: result.power += parseInt(text[at_power+1..^1])
  while result.digits.len > 1 and result.digits[0] == '0':
    result.digits.delete 0..0
    dec result.power
  while result.digits.len > 1 and result.digits[^1] == '0':
    result.digits.setLen(result.digits.high)


func toFigures*(multiple, step: float): string =
  ## Write multiple of step with each figure that it has, and with no other one.
  ##   Product of floats misses multiple by last bits, as 0.30000000000000004 does. Multiple has no
  ##       figure under last one of its step, so text ends there and loses those.
  ##   Large and small numbers take power of ten, as in browser.
  ##   Number with no step over zero keeps each figure.
  if multiple == 0: return "0"
  if multiple.isNaN or abs(multiple) == Inf: return $multiple
  let
    (digits_step, power_step) = step.toDigits
    power_last = power_step - digits_step.len + 1
    power_first = multiple.abs.toDigits.power
    count =
      if step > 0 and step < Inf: clamp(power_first - power_last + 1, 1, FIGURES_MOST)
      else: FIGURES_MOST
    text = formatFloat(multiple.abs, ffScientific, count - 1)
  # Read digits back, since rounding can carry into next power.
  let (digits, power) = text.parseFloat.toDigits
  if multiple < 0: result = "-"
  if power > POWER_PLAIN_MOST or power < POWER_PLAIN_LEAST:
    result.add digits[0]
    if digits.len > 1: result.add "." & digits[1..^1]
    result.add (if power < 0: "e-" else: "e+") & $abs(power)
  elif power < 0: result.add "0." & '0'.repeat(-power - 1) & digits
  elif digits.len <= power + 1: result.add digits & '0'.repeat(power + 1 - digits.len)
  else: result.add digits[0..power] & "." & digits[power+1..^1]

func isStanding*(said, number: float): bool = abs(said - number) <= SHARE_TEXT_APART * abs(said)
  ## Tell whether text of field that says one number still stands for number that program holds.
  ##   Text of no number is not-a-number, and stands for none.



#[ Steps ]#

func stepped*(number, step: float; is_up: bool; count = 1.0): float =
  ## Find next multiple of `step` over `number`, or under it, as arrow of field does.
  ##   `count` takes so many such steps at once, and no more than to last number that steps reach.
  ##   Number that misses multiple by last bits alone goes to neighbour of that one.
  ##     No float holds tenth, so 1000.1 off text and off product part there.
  ##   Past `STEPS_NUMBER_MOST` steps number stays, and so it does where step is not over zero, or
  ##       where no float holds multiple.
  if not (step > 0 and abs(number) < STEPS_NUMBER_MOST * step and step < Inf): return number
  let
    steps = number / step
    nearest = round(steps)
    slack = abs(number) / STEPS_NUMBER_MOST
    way = if is_up: 1.0 else: -1.0
    first =
      if abs(nearest * step - number) <= slack: nearest + way
      elif is_up: ceil(steps)
      else: floor(steps)
  result = step * clamp(first + way * (count - 1), -STEPS_NUMBER_MOST, STEPS_NUMBER_MOST)
  if abs(result) == Inf: result = number



#[ Letters ]#

func isLetterTaken*(left, right: openArray[char]; letter: char): bool =
  ## Tell whether field takes `letter` where these parts of its text stand beside caret.
  ##   Rule is `FilterBeforeTextInserted` in `number_input_type.cc`, read on 2026-12-28.
  let
    has_point = '.' in left or '.' in right
    has_power = left.anyIt(it in POWERS) or right.anyIt(it in POWERS)
    is_after_power = left.len > 0 and left[^1] in POWERS
    is_before_sign = right.len > 0 and right[0] in SIGNS
  case letter
  of '0'..'9': not (is_before_sign and (left.len == 0 or is_after_power))
  of 'e', 'E': not has_power and '.' notin right
  of '.':
    var has_sign_right = false
    for i, one in right:
      if one in SIGNS and (i == 0 or right[i-1] notin POWERS): has_sign_right = true
    not (has_point or has_sign_right or left.anyIt(it in POWERS))
  of '+', '-':
    let count_signs = left.countIt(it in SIGNS) + right.countIt(it in SIGNS)
    count_signs < 2 and not is_before_sign and
        (not has_power or is_after_power or (left.len == 0 and letter == '-'))
  else: false


func lettersTaken*(left, right, letters: openArray[char]): string =
  ## Leave of these letters those that field takes, each one after those before it.
  ##   Text that is pasted goes so too: 1.2.3 lands as 1.23.
  ##   Wide digit, point and minus count as plain ones, as in browser. Wide plus does not there.
  var text = left.substr
  for rune in letters.substr.runes:
    let code = if int(rune) in WIDES: int(rune) - WIDE_APART else: int(rune)
    if code < 128 and text.isLetterTaken(right, char(code)): text.add char(code)
  text[left.len..^1]
