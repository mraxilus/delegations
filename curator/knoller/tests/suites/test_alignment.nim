## Replicate Article I.4: columns of table in comment align.
##   Plain row holds ASCII alone, so its cells fill their columns by count of characters.
##   Row with symbol passes, and table that holds one is never written.
##   Fix keeps separator widths, widens column only where text does not fit, and settles.

{.experimental: "strictFuncs".}

import std/[random, sequtils, strutils, unittest]
import ../../src/knoller/[alignment, reports]
import ./readings

const SAMPLES = 400  ## Count random tables of law; none holds cell with bar.


func fixed(source: string): string =
  ## Fix tables of source, as `koch fix` does.
  fixAlignment("a.nim", source).source


func found(source: string): seq[(int, string)] =
  ## Read line and short text of each finding.
  checkAlignment("a.nim", source).mapIt (it.line, it.brief)


func isSettled(source: string): bool =
  ## Decide whether source reports no uneven row and fixes to itself again.
  source.isSettledBy(checkAlignment("a.nim", source), fixAlignment("a.nim", source))



suite "Article I.4":
  test "plain row whose cell stands past its column is reported, and padded or trimmed":
    # Case held: table of `src/desktop/image.nim` of `pga_visualiser`, lines 8 to 14.
    let source = "## Write PNG.\n##\n" &
        "##   |----------|----------------------------|\n" &
        "##   | Chunk    | Carries                    |\n" &
        "##   |----------|----------------------------|\n" &
        "##   | IHDR     | Width, height, no gap.      |\n" &
        "##   | IDAT     | Zlib stream of scanlines. |\n" &
        "##   | IEND     | Nothing; marks end.        |\n" &
        "##   |----------|----------------------------|\n"
    check source.found == @[
      (6, "cell of plain row fills its column of table; got `29`; expect `28`; help: end cell in " &
        "spaces up to bar of its column, or widen column in each row"),
      (7, "cell of plain row fills its column of table; got `27`; expect `28`; help: end cell in " &
        "spaces up to bar of its column, or widen column in each row"),
    ]
    let wanted = source.replace("no gap.      |", "no gap.     |").replace("lines. |", "lines.  |")
    check source.fixed == wanted
    check wanted.isSettled
    check fixAlignment("a.nim", source).fixed.mapIt(it.line) == @[6, 7]


  test "column widens to text that does not fit, and to one space where cell holds one":
    # Case held: table of `capture/sessions.nim` of `dance_ontology`, whose row `tell` is too long.
    let source = "## |------|--------|\n## | tell | abcdefg |\n## | take | ab     |\n" &
        "## |------|--------|\n"
    check source.found.mapIt(it[0]) == @[2]
    check source.fixed == "## |------|---------|\n## | tell | abcdefg |\n## | take | ab      |\n" &
        "## |------|---------|\n"
    check source.fixed.isSettled
    check "## |--|\n## |abc|\n".fixed == "## |---|\n## |abc|\n"  # Text stands at bar, as written.
    check "## |:-|-:|:-:|\n## |abcd|abcd|abcd|\n".fixed ==
        "## |:---|---:|:--:|\n## |abcd|abcd|abcd|\n"  # Separator keeps its colons.
    check "## |-|\n## |a|\n## |:-:|\n".fixed == "## |---|\n## |a  |\n## |:-:|\n"  # It needs room.


  test "row with symbol passes, and table that holds one stays as written":
    # Case held: `attractor.nim` of `teacher`, lines 4 to 7, and `camera.nim` of `pga_visualiser`,
    #     whose plain row `pivot` alone is uneven.
    let kept = "## |----|----------|\n## | 𝑥′ | sin(𝑎𝑦) |\n## |----|----------|\n"
    check kept.isSettled
    let mixed = "## |-------|----------|\n## | eye   | 𝐐 ⟇ 𝐨 ⟇ ~∘𝐐 |\n" &
        "## | pivot | eye +     |\n## |-------|----------|\n"
    check mixed.found.mapIt(it[0]) == @[3]
    check mixed.fixed == mixed


  test "row with other count of cells reads by its length alone, and stays for hand":
    let ragged = "## |---|---|\n## | a | b | c |\n## | abcdef |\n## | abcde |\n"
    check ragged.found.mapIt(it[0]) == @[2, 3]  # Last row is as long as separator row.
    check ragged.fixed == ragged


  test "text that is no table stays as written":
    for kept in [
      "## | a | b |\n## | cd |\n",  # no separator row, as norm `|𝐦|` or union on its line
      "## |𝐦| is norm |\n",
      "let s = \"\"\"\n## |---|\n## | a  |\n\"\"\"\n",  # string, never comment
      "x = 1  ## |---|\ny = 2  ## | a  |\n",  # comment that trails code
      "## |---|\n#  | a |\n##   | ab |\n",  # Each prefix opens table of its own.
      "## |---|\n\n## | a  |\n",  # Blank line ends table.
      "##\n#\n\n",
      "## |-:-|::-|\n## | a  | b |\n",  # `:` stands at end of separator cell alone.
      "## |---|\n## |\ta |\n",  # Tab takes no fixed width, and `tab` rule reports it.
    ]:
      checkpoint kept
      check kept.isSettled


  test "string on line before comment stays, since row is read only where comment is whole line":
    # Case held: fixer took view that blanks each string for source, and deleted string it wrote.
    #   Review of this rule found it; no line of tree stood so.
    for kept in [
      "const NAMES = [\n  \"a\",\n  \"b\"  ## |-----|-----|\n       ## | one | two |\n]\n",
      "const TEXT =\n  \"beta\"  ## |-----|\n          ## | one |\n",
      "const TEXT = \"\"\"\nbeta\n\"\"\"  ## |---|\n     ## | a |\n",
      "const TEXT = \"\"\"\nbeta\n\"\"\"  ## |---|\n",
      "const LETTERS = [\n  'a'  ## |---|\n       ## | a |\n]\n",
    ]:
      checkpoint kept
      check kept.isSettled


  test "table whose row would pass width of line stays for hand, and check reports it":
    let wide = "## |-|\n## | " & "x".repeat(97) & " |\n"
    check wide.fixed == wide
    check wide.found.mapIt(it[0]) == @[2]
    let address = "## |-|-|\n## | a |https://" & "x".repeat(120) & "|\n"
    check address.fixed == address  # Row that no break shortens counts too.
    check address.found.mapIt(it[0]) == @[2]


  test "separator row that is short is filled with `-`, and its help says so":
    let short = "## |-----|\n## | a   |\n## |---|\n"
    check short.found == @[
      (3, "cell of plain row fills its column of table; got `3`; expect `5`; help: fill cell " &
          "with `-` up to bar of its column, or widen column in each row"),
    ]
    check short.fixed == "## |-----|\n## | a   |\n## |-----|\n"


  test "law: fix gives each random plain table rows of one length, with text of each cell kept":
    randomize(0)
    for _ in 1..SAMPLES:
      let
        columns = rand(1..4)
        widths = newSeqWith(columns, rand(1..9))
        prefix = "  ".repeat(rand(0..2)) & sample(["#", "##"]) & " ".repeat(rand(0..4))
      var lines = @[prefix & "|" & widths.mapIt('-'.repeat(it)).join("|") & "|"]
      for _ in 1..rand(1..6):
        var cells: seq[string]
        let is_separator = rand(1.0) < 0.2
        for _ in 1..columns:
          cells.add(
            if is_separator: sample(["", ":"]) & '-'.repeat(rand(1..9)) & sample(["", ":"])
            else: " ".repeat(rand(0..2)) & "ab".repeat(rand(0..5)) & " ".repeat(rand(0..3))
          )
        lines.add prefix & "|" & cells.join("|") & "|"
      let
        source = lines.join("\n") & "\n"
        after = source.fixed.splitLines[0..^2]
      checkpoint source
      check after.allIt(it.len == after[0].len)
      check source.fixed.isSettled
      for k, line in after:
        if '-' in line: check line.multiReplace(("-", "")) == lines[k].multiReplace(("-", ""))
        else:
          check line.split('|').mapIt(it.strip(leading = false)) ==
              lines[k].split('|').mapIt(it.strip(leading = false))
