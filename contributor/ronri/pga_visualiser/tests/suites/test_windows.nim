## Run `Windows` suite: one module of shared suite, which `../suites.nim` imports in order.

{.experimental: "strictFuncs".}

import ./fixtures
import ../../src/desktop/outside
import ../../tools/[alike, windows]


const PACKAGE = """
# Package description; its version = "9.9.9" is no line of its own.

version = "0.1.30"
author = "Somebody"
"""  ## Hold package description, with word that search for version could take first.



suite "Windows":
  test "a version is read from its own line of the package description":
    check versionPackage(PACKAGE) == "0.1.30"
    check versionPackage("author = \"Somebody\"") == ""  # Nothing stands in for missing one.


  test "each scale of screen that the walks ask for is one that Windows offers":
    # Windows offers steps of 25%, and its registry holds each in dots to inch.
    for (_, scale, _) in WALKS_ALIKE: check densityScreen(scale) mod 24 == 0
    check densityScreen("1") == 96
    check densityScreen("1.5") == 144


  test "the text beside the program names its version and source, in lines of Windows":
    let text = readme("0.1.30", "commit 0123")
    check "PGA Visualiser 0.1.30 for Windows" in text
    check "Source: commit 0123" in text
    check text.count('\n') == text.count("\r\n")  # No line ends as those of Linux do.
    for line in text.splitLines: check line.len <= 80


  test "a place on the screen that the mouse is sent to falls back to its own pixel":
    # Windows gives pixel that holds share, i.e. share * extent div 65536.
    for extent in [768, 1024, 1900, 3000, 3840]:
      for pixel in 0..<extent: check pixel.toShare(extent) * extent div SHARES_SCREEN == pixel
