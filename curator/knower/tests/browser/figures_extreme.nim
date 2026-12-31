## Give figures at ends that logs can reach, for page that drive alone reads.
##   Logs change each day, so page of today shows few of its widest values (#2012).
##   This page shows them all at once: least and greatest value of each trait, most claims, longest
##       name of role, and more weeks than page has room for.
##     So fault that new claims would bring fails drive before they come.
##   Cost: no log holds such figures together, so page reads as nonsense.

{.experimental: "strictFuncs".}

import std/[options, times]

import ../../src/knower/[claims_measures, claims_page]


const  #  Fix ends of figures.
  CLAIMS_MOST* = 99_999
    ## Hold count of claims of one role, which build looks for on this page.
  GAIN_LEAST = -999.0
    ## Hold least gain over past share: claim that says 99.9% and misses loses 997 points to share
    ##     of 100%.
  WEEKS_MOST = 60  ## Hold count of weeks: logs that nobody rolls for one year hold 53.
  DOTS_MOST = 10  ## Hold count of marks of curve: steps of 5% from 50% to 100%.
  CLAIMS_SMALL = CLAIMS_MEASURE_MIN - 1  ## Hold most claims of role that takes no row.
  MONDAY_FIRST = "2026-11-16"  ## Hold Monday of first claim of tree.


func measure(low, value, high: float; is_thin = false): Option[Measure] =
  ## Write measure with its band.
  some(Measure(count: CLAIMS_MOST, value: value, low: low, high: high, is_thin: is_thin))


func dots(share: float): seq[Dot] =
  ## Write curve with as many marks as its steps allow, from one end of its axis to other.
  ##   Each mark holds twice claims of mark before it, and bars reach from none to all.
  for i in 0..<DOTS_MOST:
    result.add Dot(count: 20 shl i, figure: 0.5 + 0.5 * (i / (DOTS_MOST - 1)), share: share, low: 0,
      high: 1, beyond: 0.1)


func group(name: string; gap, order, gain, coverage: Option[Measure]; share: float): FiguresGroup =
  ## Write role with its measures, all of whose claims held at one share.
  FiguresGroup(name: name, count: CLAIMS_MOST, count_ranges: CLAIMS_MOST, held: share, stated: 1,
    gap: gap, order: order, gain: gain, coverage: coverage, dots: share.dots)


proc weeks(): seq[FiguresWeek] =
  ## Write weeks whose bands reach each end of their axis, up to first and last value.
  ##   Each of those is widest, but for first range, whose value stands on line of goal.
  let monday = MONDAY_FIRST.parse("yyyy-MM-dd", utc())
  for i in 0..<WEEKS_MOST:
    let is_high = i mod 2 == 0 or i == WEEKS_MOST - 1
    result.add FiguresWeek(
      monday: (monday + i.weeks).format("yyyy-MM-dd"),
      count: CLAIMS_MOST,
      gap: (if is_high: measure(-0.5, -0.5, 0.5) else: measure(-0.5, 0.5, 0.5)),
      order: (if is_high: measure(0, 1, 1) else: measure(0, 0, 1, is_thin = true)),
      coverage: (
        if i mod 12 == 0: measure(0.7, 0.75, 0.8)  # Plot marks last 12, so it opens with this one.
        elif is_high: measure(1, 1, 1)
        else: measure(0, 0, 1)
      ),
    )


proc figuresExtreme*(): FiguresPage =
  ## Give page of figures at their ends.
  let
    least = group("curator/reference_dictionary", measure(-0.99, -0.99, -0.99), measure(0, 0, 0),
      measure(GAIN_LEAST, GAIN_LEAST, GAIN_LEAST), measure(0, 0, 0), 0)
    greatest = group("contributor/ronri/pga_visualiser", measure(0.5, 0.5, 0.5), measure(1, 1, 1),
      measure(99, 99, 99), measure(1, 1, 1), 1)
    widest = group("curator", measure(-0.99, 0, 0.5), measure(0, 0.5, 1),
      measure(GAIN_LEAST, 0, 99), measure(0, 0.9, 1), 0.5)
    own = weeks()
  FiguresPage(
    first: MONDAY_FIRST,
    last: own[^1].monday,
    count_rolled: CLAIMS_MOST,
    last_rolled: own[^2].monday,
    all: FiguresGroup(count: 3 * CLAIMS_MOST + CLAIMS_SMALL, count_ranges: 3 * CLAIMS_MOST,
      held: 0.875, stated: 1, gap: measure(-0.135, -0.125, -0.115), order: measure(1, 1, 1),
      gain: measure(-10.9, -10.5, -10.1), coverage: measure(1, 1, 1), dots: 0.5.dots),
    roles: @[least, greatest, widest],
    count_small: 1,
    count_claims_small: CLAIMS_SMALL,
    weeks: own,
    marks: MarksChecked(count: CLAIMS_MOST, hits: CLAIMS_MOST, hits_refused: CLAIMS_MOST),
  )
