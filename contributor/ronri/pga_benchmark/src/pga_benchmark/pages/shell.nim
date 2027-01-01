## Assemble page from committed shell: title, body and font faces filled in, nothing else.
##   Every page this project publishes is one shell and one body. Shell is hand-written HTML in
##     `pages/shell.html`, committed and checked as any file is. Body is rendered here from
##     committed files, so page says only what they say. Built page is one long line
##     under ignored `build/` (CONTRIBUTOR.md, "Pages and assets").
##   Shell carries tokens: `@TITLE@`, `@LANGUAGE@`, `@BODY@`, and one `@EMBED:<file>@` per font
##     face it draws with. Font faces are named here and fetched by `koch fetch-assets`. Fetch
##     checks each digest against repository's store (`curator/overseer/src/assets.nim`). Bytes are
##     inlined, so page names no font face viewer may lack (Article X.8).
##   Page names its language twice (XIII.6): on root of skeleton, and on one element of shell that
##     holds whole body. Second one stands where host writes root of its own.
##   Built page holds no document skeleton. `hosted` wraps it in one, and that copy goes up, since
##     host asks for whole document. So `drive` renders document viewer receives.
##   Page holds no byte past ASCII: `toAscii` spells each other one as escape of its context.
##     Host declares UTF-8, yet Architect saw page read as Latin-1 on 2026-12-18 (#1481D8).
##     Cause lies past page, so escapes hold for any decoding that keeps ASCII.
##     Cost: each such character takes 6 to 12 bytes in place of 2 to 4.
##   Interaction is CSS: tabs, filters and toggles are inputs that rules read, rows open as
##     `details`. Rule reads input as sibling, or by `:has()` on small part that holds it, since
##     browser walks whole part for each such rule (PROVENANCE.md, Costs of pages).
##     Docket's search box and library map alone run script. So build stays deterministic, and
##     digest of page is digest of what those files say.
##   Bar marks on bold maths letters, as `𝐜̱` and `𝐞̄`, are drawn by markup. Architect ruled so
##     on 2026-10-04. Noto Sans Math gives those letters no anchor for mark above or below. So
##     font leaves mark beside letter (`PROVENANCE.md`, Pages). `htmlMarked` boxes each such letter
##     with its marks. Shell draws bar where font draws its own, and clips mark font left beside.
##
##   Cost: whole Noto font faces inlined as base64 weigh about 4.4 MB in each page.
##     Published page may hold sixteen megabytes.

{.experimental: "strictFuncs".}

import std/[base64, json, sequtils, strutils, tables]
from std/strbasics import add  # Adds open array to text as one block.
from std/unicode import runeAt, runeLenAt

import ../[changes, markdown]
import ./words


type DataUrl* = distinct string
  ## Define font face as page holds it, i.e. URL that carries its bytes in Base64.
  ##   Type of its own, since `assemble` would embed raw bytes as gladly.


const  # Name tokens, marks, letters and font faces shell fills page with, and its views.
  TOKEN_TITLE* = "@TITLE@"  ## Mark token page's title replaces.
  TOKEN_LANGUAGE* = "@LANGUAGE@"  ## Mark token tag of language that page shows replaces.
  TOKEN_BODY* = "@BODY@"  ## Mark token rendered body replaces.
  TOKEN_EMBED* = "@EMBED:"  ## Mark token one font face replaces, closed by `@`.
  MARKS_UNDER = [0x0331, 0x0332]  ## List bar marks font draws under base: macron below, low line.
  MARKS_OVER = [0x0304, 0x0305]  ## List bar marks font draws over base: macron, overline.
  BOLD_FIRST = 0x1D400  ## Mark first mathematical bold Latin letter, `𝐀`.
  BOLD_LAST = 0x1D433  ## Mark last mathematical bold Latin letter, `𝐳`.
  BOLD_LOWER = 0x1D41A  ## Mark mathematical bold small `𝐚`; capitals stand before it.
  LETTERS_TALL = "bdfhijklt"  ## List small letters whose ascender or dot rises over x-height.
  ELEMENTS_KEPT = ["svg", "script", "style"]  ## List elements whose content passes unmarked.
  FONT_FACES* = [
    "commit-mono-latin-400-normal.woff2",
    "NotoSans-Regular.ttf",
    "NotoSans-SemiBold.ttf",
    "NotoSansMath-Regular.ttf",
    "NotoSansSymbols2-Regular.ttf",
    "NotoSerif-SemiBold.ttf",
  ]
    ## List font faces pages draw with: Article X.8's three families, plus maths and symbols.
    ##   Maths and symbols are what notation needs (`𝐆`, `⟑`, `★`).
    ##   Each Noto font face ships whole, as TrueType of its own release, never as subset (X.8).
    ##     Commit Mono is no Noto, so its Latin subset stays.
    ##   Same six as `pga_visualiser` page, from same store.
  VIEWS* = [
    ("progress", Message.ViewProgress),
    ("docket", Message.ViewPerformance),
    ("proposals", Message.ViewProposals),
  ]
    ## Pair page name with title for each view, in order bar shows them.
    ##   Performance keeps page name `docket`, and Proposals keeps `proposals`, so URLs stay.
  TITLES_PATH* = [Message.ViewRepository, Message.Domain, Message.ViewHome]
    ## List titles that path of every page opens with: repository, domain, then project.
  SEPARATOR = " › "  ## Separate names in path, as koch does.
  URL_DOMAIN* = "https://claude.ai/artifact/1L8RmVJu8Aua2FbFCFyt3U"
    ## Locate page of domain, which shows card of each project there (#2008).
    ##   Copies first address of `contributor/ronri/README.md`. Hook of koch reads that one, and
    ##     refuses call that publishes page without it.
  URL_REPOSITORY* = "https://claude.ai/artifact/6GF2uGVac5PPzAhY5Cnf1c"
    ## Locate page of repository, which links page of each domain (#2008).
    ##   Copies address that #2008 gives. No check compares both, since tests read this one alone.
  SKELETON_HOST* = (
    "<!doctype html><html lang=\"" & $LANGUAGE_SHOWN & "\"><head><meta charset=\"utf-8\">" &
    "<meta name=\"viewport\" content=\"width=device-width, initial-scale=1\">" &
    "<meta name=\"claude:search\" content=\"" & words(Message.SearchHost) & "\"></head><body>",
    "</body></html>",
  )
    ## Document skeleton each page goes up in: opening, then closing.
    ##   Host asks each page for `claude:search`, text its search reads. One text serves every
    ##     page, since title tells them apart. Cost: search finds page by its title alone.
    ##   Built page carries none of its own (`pages/shell.html`). So page put up alone would reach
    ##     viewer with no doctype, no charset and no viewport.



#[ Assembly ]#

iterator tokensEmbed(shell: string): string =
  ## Walk each embed token of shell, by name of font face it asks for.
  var at = shell.find(TOKEN_EMBED)
  while at >= 0:
    let close = shell.find('@', at + TOKEN_EMBED.len)
    if close < 0: break
    yield shell[at+TOKEN_EMBED.len..<close]
    at = shell.find(TOKEN_EMBED, close + 1)


func fontFacesAsked*(shell: string): seq[string] =
  ## List font faces shell's embed tokens name, in order of first use.
  for font_face in shell.tokensEmbed:
    if font_face notin result: result.add font_face


func toDataUrl*(bytes, font_face: string): DataUrl =
  ## Encode font face as data URL, so page can hold it.
  ##   Media type is read off extension of `font_face`. It matches `format()` beside it in shell,
  ##     so two never disagree about one file.
  ##   Encoding costs more than rest of page, so caller does it once for all pages.
  let media_type =
    if font_face.endsWith(".ttf"): "font/ttf"
    elif font_face.endsWith(".woff2"): "font/woff2"
    else:
      raise newException(ValueError, "Font face is TrueType or WOFF2; got `" & font_face & "`.")
  DataUrl("data:" & media_type & ";base64," & encode(bytes))


func htmlMarked*(html: string): string =
  ## Box each bold maths letter that carries bar marks, so shell draws bars where font cannot.
  ##   Letter and its marks go in one `mark` box, classed `under`, `over` and `tall`. Mark stays
  ##     in text, so copy and search read what source says.
  ##   Word holding such letter goes in one `word` box, so no line breaks inside it.
  ##   Tags, attributes, and content of `svg`, `script` and `style` pass as they are.

  func isMark(code: int): bool =
    ## Tell whether code point is bar mark shell draws.
    code in MARKS_UNDER or code in MARKS_OVER

  func wordMarked(word: string): string =
    ## Box each marked bold letter of one word, and word itself where any is boxed.
    var
      at = 0
      is_boxed = false
    while at < word.len:
      let
        base = int(word.runeAt(at))
        base_end = at + word.runeLenAt(at)
      var marks_end = base_end
      while marks_end < word.len and int(word.runeAt(marks_end)).isMark:
        marks_end += word.runeLenAt(marks_end)
      if base in BOLD_FIRST..BOLD_LAST and marks_end > base_end:
        var
          classes = "mark"
          scan = base_end
          is_under, is_over = false
        while scan < marks_end:
          let mark = int(word.runeAt(scan))
          if mark in MARKS_UNDER: is_under = true else: is_over = true
          scan += word.runeLenAt(scan)
        if is_under: classes.add " under"
        if is_over: classes.add " over"
        if base < BOLD_LOWER or char(ord('a') + base - BOLD_LOWER) in LETTERS_TALL:
          classes.add " tall"
        result.add "<span class=\"" & classes & "\">" & word[at..<marks_end] & "</span>"
        is_boxed = true
      else:
        result.add word[at..<marks_end]
      at = marks_end
    if is_boxed: result = "<span class=\"word\">" & result & "</span>"

  func textMarked(text: string): string =
    ## Mark each word of text between tags; whitespace passes as it is.
    var at = 0
    while at < text.len:
      if text[at] in Whitespace:
        result.add text[at]
        inc at
        continue
      var word_end = at
      while word_end < text.len and text[word_end] notin Whitespace: inc word_end
      result.add wordMarked(text[at..<word_end])
      at = word_end

  var at = 0
  while at < html.len:
    let open = html.find('<', at)
    if open < 0:
      result.add textMarked(html[at .. ^1])
      break
    result.add textMarked(html[at..<open])
    let close = html.find('>', open)
    if close < 0:
      result.add html[open .. ^1]
      break
    result.add html[open..close]
    at = close + 1
    for element in ELEMENTS_KEPT:
      if html.continuesWith("<" & element, open) and
          html[open+element.len+1] in Whitespace + {'>'}:
        let ending = html.find("</" & element, at)
        if ending >= 0:
          result.add html[at..<ending]
          at = ending
        break


func toAscii(page: string): string =
  ## Spell each character past ASCII as escape of its context, so page reads alike in any decoding.
  ##   Text and attributes take character reference, `&#183;`.
  ##   Raw text of `style` takes CSS escape, `\0000B7 `, whose space ends it and is eaten.
  ##   Raw text of `script` takes JavaScript escape of each UTF-16 unit, `\u00B7`.

  func isTagAt(page: string; at: int; tag: string): bool =
    ## Tell whether `tag` opens at `at`, any case, and ends there by space, `>` or `/`.
    if at + tag.len >= page.len: return false
    for i, c in tag:
      if page[at+i].toLowerAscii != c: return false
    page[at+tag.len] in Whitespace + {'>', '/'}

  var
    at = 0
    opening, raw = ""  # Element whose start tag holds `at`, and whose raw text does; else empty.
  while at < page.len:
    let c = page[at]

    # Escape character past ASCII by context it stands in.
    if ord(c) >= 0x80:
      let code = int(page.runeAt(at))
      case raw
      of "style": result.add "\\" & toHex(code, 6) & " "
      of "script":
        if code < 0x10000: result.add "\\u" & toHex(code, 4)
        else:
          let offset = code - 0x10000
          result.add "\\u" & toHex(0xD800 + offset shr 10, 4) & "\\u" &
              toHex(0xDC00 + (offset and 0x3FF), 4)
      else: result.add "&#" & $code & ";"
      at += page.runeLenAt(at)
      continue

    # Track raw text of `style` and `script`, from end of start tag to end tag.
    if c == '<' and raw.len > 0 and isTagAt(page, at, "</" & raw): raw = ""
    elif c == '<' and raw.len == 0 and opening.len == 0:
      for element in ["style", "script"]:
        if isTagAt(page, at, "<" & element): opening = element
    elif c == '>' and opening.len > 0: (opening, raw) = ("", opening)
    result.add c
    inc at


func assemble*(shell, title, body: string; font_faces: Table[string, DataUrl]): string =
  ## Fill shell: title escaped, body as rendered with marks boxed, each font face as data URL.
  ##   Every character beyond ASCII is escaped before font faces go in, which are ASCII already.
  ##   Font faces go in with one pass, since they are nearly whole weight of page.
  ##     Walk is that of shell, so long body is never searched. Token of font face that table
  ##       lacks stays as it is.
  ##     Title holds no embed token, since walk would take that one for first of shell.
  ##     Pieces are added as open arrays, since slice of string copies byte by byte.
  let page = toAscii(
    shell.replace(TOKEN_TITLE, escapeHtml(title)).replace(TOKEN_LANGUAGE, $LANGUAGE_SHOWN)
      .replace(TOKEN_BODY, htmlMarked(body))
  )
  var at = 0
  for font_face in shell.tokensEmbed:
    if font_face notin font_faces: continue
    let
      token = TOKEN_EMBED & font_face & "@"
      start = page.find(token, at)
    doAssert start >= 0, "Page keeps each embed token of its shell; got none of `" & token & "`."
    result.add page.toOpenArray(at, start - 1)
    result.add string(font_faces[font_face])
    at = start + token.len
  result.add page.toOpenArray(at, page.high)


func hosted*(page: string): string =
  ## Wrap built page in skeleton it goes up in, as `drive` renders it.
  SKELETON_HOST[0] & page & SKELETON_HOST[1]


func digestPage*(page: string): string =
  ## Digest built page as it goes up, as publications hold it once page is published.
  ##   Skeleton counts, so change to it asks for every page again.
  digest(hosted(page))



func titlePath*(title = ""): string =
  ## Name page by its whole path, as list of published pages and tab of browser show it.
  ##   `title` is short title of page, as markup of message or datum; home takes none.
  ##   Same rule as `titlePath` of `curator/overseer/src/homes.nim`. Hook of koch refuses call that
  ##     publishes page under another title.
  result = TITLES_PATH.mapIt(words(it)).join(SEPARATOR)
  if title.len > 0: result.add SEPARATOR & title


func htmlBar*(urls: Table[string, string], current: string, is_view = true): string =
  ## Render bar every page opens with: path to page, then each view, linked where published.
  ##   Path stands above heading and leaves page itself out, since heading names it (#2008).
  ##   `current` names view page belongs to, or home. Page that is view itself marks it as current
  ##     page, and proposal page marks its view alone.
  const separator = "<span aria-hidden=\"true\">" & SEPARATOR & "</span>"
  result = "<div class=\"masthead\"><nav aria-label=\"" & words(Message.PathNamed) & "\">" &
      "<a href=\"" & URL_REPOSITORY & "\">" & words(Message.ViewRepository) & "</a>" & separator &
      "<a href=\"" & URL_DOMAIN & "\">" & words(Message.Domain) & "</a>"
  if current != "home":
    let (title, url) = (words(Message.ViewHome), urls.getOrDefault("home"))
    result.add separator & (
      if url.len > 0: "<a href=\"" & escapeHtml(url) & "\">" & title & "</a>" else: title
    )
  result.add "</nav><nav class=\"views\" aria-label=\"" & words(Message.ViewsNamed) & "\">"
  for (name, message) in VIEWS:
    let
      title = words(message)
      url = urls.getOrDefault(name)
      mark =
        if name != current: ""
        elif is_view: " class=\"here\" aria-current=\"page\""
        else: " class=\"here\""
    result.add(
      if url.len > 0: "<a" & mark & " href=\"" & escapeHtml(url) & "\">" & title & "</a>"
      else: "<span" & mark & ">" & title & "</span>"
    )
  result.add "</nav></div>"



#[ Formatting ]#

func fixed*(value: float, places = 2): string =
  ## Format float to fixed places, as style sheet reads it in every language.
  ##   Person reads value through `decimal` of `words.nim`.
  formatFloat(value, ffDecimal, places)


func code*(text: string): string =
  ## Render text as inline code.
  "<code>" & escapeHtml(text) & "</code>"


func pinMeasured*(taken: JsonNode): string =
  ## Render commit figures were measured at, where their stamp moved since (`head.nim`).
  ##   Render empty string where figures were measured at commit stamp names.
  let commit = if taken.isNil: "" else: taken{"measured_at"}.getStr
  if commit.len == 0: "" else: code(commit[0..<min(7, commit.len)])


func htmlPin*(commit: string): string =
  ## Render pin of library, as name of library and short commit; both are names, no words.
  toData("pga " & code(commit[0..<min(7, commit.len)]))


func htmlNone*(message: Message): string =
  ## Render mark of empty list, in words of message that names what is absent there.
  "<span class=\"none\">" & words(message) & "</span>"


func chip*(text, kind: string): string =
  ## Render short verdict as chip of kind: `pass`, `fail` or `status`.
  "<span class=\"chip " & kind & "\">" & escapeHtml(text) & "</span>"
