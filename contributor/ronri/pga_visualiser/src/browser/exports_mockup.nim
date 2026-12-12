## Export four calls comparison panel makes, in page built with `-d:mockup` alone.
##   One home for their signatures whatever comparison is open.
##     So `tools/build.nim declare` derives `build/bridge_mockup.d.ts` from here.
##     `tsc` then checks `src/mockup/panel.ts` while no comparison is open (repository issue 47).
##   Each export forwards to routine of same job that open comparison's `mockup.nim` defines.
##     Comparison lacking one fails to compile, naming it.
##     Cost: comparison writes four plain routines rather than four exports.
##   JSON each export returns is declared by hand in panel, so `tsc` checks no field of it.
##     Comparison renaming field fails in browser alone.
##   Rejected: declarations written by hand in panel.
##     Renamed export passes them, and browser alone then fails.
##   Included by `bridge.nim`, so comparison reads page's own camera, scene and overlay.

{.experimental: "strictFuncs".}

include mockup



#[ Panel ]#

proc nimMockupSpec(): cstring {.exportc.} =
  ## Describe open comparison to panel, as JSON.
  ##   It holds title, question, options, scenarios, how to compare, and factor of one wheel notch.
  cstring(describeMockup())


proc nimMockupSetOption(key: cstring) {.exportc.} =
  ## Pick option of open comparison by its key.
  pickOptionMockup($key)


proc nimMockupSetUp(index, width, height: cint): cstring {.exportc.} =
  ## Build scene of scenario `index`, and report its values as JSON; or error alone.
  ##   Values are pixels to aim at, drag from each, and home's distance.
  ##   `width` x `height` is canvas's frame in CSS pixels, as pointer reports cursor.
  cstring(setUpMockup(int(index), int(width), int(height)))


proc nimMockupReadout(): cstring {.exportc.} =
  ## Report what panel measures, as JSON.
  ##   It holds eye's distance to Sol, distance to pivot, and local scale.
  ##   It holds distance to point last zoom took, and pixel focus stands on, or empty for none.
  ##   Round trip's measure also reads eye's distance from where scenario set it up.
  cstring(readMockup())
