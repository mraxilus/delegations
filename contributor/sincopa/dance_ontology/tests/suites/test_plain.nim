## Hold reader of prose to markup pages are really written in.
##   `plain.nim` reads prose off markup by line forms.
##     So it must step over every element whose name opens same way as `p` or `li`.
##     They are `path`, `polyline`, `pattern` and `polygon` for `p`, and `line` for `li`.
##     Drawn page carries hundreds of them.
##   Read of that kind went wrong once in way no page could show.
##     Reader stepped over drawn element by jumping to next closing tag of kind it wanted.
##     That is closing tag of next real paragraph, so paragraph after any drawing was never read.
##     Sign page held 24 blocks of prose and reader saw 14.
##     Law then passed pages it had never read.
##   So bound is held here on markup written for test, where count is known.
##     On pages alone, nothing says how many blocks there should be.

{.experimental: "strictFuncs".}

import std/[sequtils, strutils, unittest]

import ../../design/plain



suite "Internal: Prose off markup":
  test "paragraph after drawn path is read":
    # Figure between two paragraphs is what every page does.
    let markup = """
      <p>First paragraph.</p>
      <svg><path d="M 0 0 L 1 1"/><polyline points="0,0 1,1"/></svg>
      <p>Second paragraph.</p>
    """
    check markup.prose == @["First paragraph.", "Second paragraph."]


  test "item after drawn line is read":
    # `line` opens same two letters as `li`.
    let markup = """
      <ul><li>First item.</li></ul>
      <svg><line x1="0" y1="0" x2="1" y2="1"/></svg>
      <ul><li>Second item.</li></ul>
    """
    check markup.prose == @["First item.", "Second item."]


  test "prose is text of paragraph and item alone":
    let markup = """
      <h2>Heading that is no sentence</h2>
      <p>Paragraph.</p>
      <figcaption>Caption that is no sentence</figcaption>
      <li>Item.</li>
      <script>var said = "<p>Not prose.</p>";</script>
      <style>p { color: red; }</style>
    """
    check markup.prose == @["Paragraph.", "Item."]


  test "sentence at the bound holds, and one word past it fails":
    let
      ok = "<p>" & "word ".repeat(WORDS - 1) & "end.</p>"
      over = "<p>" & "word ".repeat(WORDS) & "end.</p>"
    check ok.longSentences.len == 0
    check over.longSentences.len == 1


  test "paragraph at the bound holds, and one sentence past it fails":
    let
      ok = "<p>" & "Sentence. ".repeat(SENTENCES) & "</p>"
      over = "<p>" & "Sentence. ".repeat(SENTENCES + 1) & "</p>"
    check ok.longParagraphs.len == 0
    check over.longParagraphs.len == 1


  test "sentence ends at stop, and its words are counted whole":
    let markup = "<p>One sentence here. Two sentences now!  Three?</p>"
    check markup.prose[0].sentences == @["One sentence here.", "Two sentences now!", "Three?"]
    check markup.prose[0].sentences.mapIt(it.splitWhitespace.len) == @[3, 3, 1]



suite "Internal: Prose off Markdown":
  #  Hold reader to repository's `english` check, copied rather than imported (`markdownProse`).
  #    So each way it could part from that check is pinned here.
  #    Checked against that check on nine documents of repository, every one same.
  #      That is 1158 blocks and 2746 sentences.
  test "fenced code is not read, however long its lines":
    let document = "Before.\n\n```\n" & "word ".repeat(WORDS + 10) & "\n```\n\nAfter."
    check document.markdownProse == @["Before.", "After."]


  test "quotation, table row, heading and rule carry no prose":
    let document = "# Heading\n\n> Quoted words of somebody else.\n\n| a | b |\n\n---\n\nProse."
    check document.markdownProse == @["Prose."]


  test "line that number of issue opens is prose, since space follows marks of heading":
    check "Plan waits on\n#795. Next one.".markdownProse == @["Plan waits on #795. Next one."]
    check "### Heading\n#\nText.".markdownProse == @["Text."]


  test "each list item is its own block, and blank line ends one":
    let document = "- First item.\n- Second item,\n  wrapped.\n\nPlain line one.\nPlain line two."
    check document.markdownProse ==
        @["First item.", "Second item, wrapped.", "Plain line one. Plain line two."]


  test "numbered item loses its number and keeps its words":
    check "12. Twelfth item.".markdownProse == @["Twelfth item."]


  test "backticked span is one word, however many it holds":
    let said = "Run `nim r tools/build.nim pages` now.".markdownProse[0]
    check said.splitWhitespace.len == 3


  test "sentence ends inside closing quote and emphasis, on page as in Markdown":
    #  Read `**"Stop here."** Next.` as two sentences, and quoted rule on page likewise.
    #    Red with page reader that closed at bare stop alone, read 2026-12-07.
    #      It read page's quoted rule and next sentence as one, so seven sentences passed as six.
    check "**\"Stop here.\"** Next one.".sentences.len == 2
    check "<p>Sign reads \"Stop here.\" Couple stops.</p>".prose[0].sentences.len == 2


  test "tag of element inside line reads as no space, and any other tag as space":
    # Stop after inline tag closes word it follows; `br` parts two words, as browser lays them out.
    #   Names pages put in prose are listed apart from `INLINE`, read off built pages 2026-12-07.
    #     So list cut short fails.
    for name in @["b", "code", "i", "span"] & @INLINE:
      check ("<p>Stops after <" & name & ">it</" & name & ">.</p>").prose[0] == "Stops after it."
    check "<p>Stops after <b>bold</b>. Then on.</p>".prose[0].sentences ==
        @["Stops after bold.", "Then on."]
    check "<p>One<br>two.</p>".prose[0] == "One two."
