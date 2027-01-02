## Hold `suggestions.nim` to its laws.
##   Answer gives gismu only as lists allow them.
##   Request bodies stay stable and fence passage.
##   Replies of both wire formats read to gismu or named failure.
##   Pages read to text, and every report stays printable.
##   CLL covers no service, so suites are `Internal:`, tests named by behaviour (Article IX.10).
##     `Chapter 4` holds pattern of schema to shape of gismu, 4.4.
##   Replies are documented shapes with illustrative values, each citing its published page:
##     Message object of Messages API, chat completion of OpenRouter.
##     Two keyless 401 bodies alone are captures, taken 2026-10-28.
##   Tables of authorities are data here, written apart from library.
##     Table 3-7 of Unicode Standard, index-windows-1252 and labels of WHATWG Encoding Standard.
##     Named references of HTML, fields of each request body, models asking fallback with page
##         of each.
##     Project choices among them say so.
##     Body of `chat` is one.
##       It holds standard fields of Chat Completions as OpenRouter reference gives them.
##       That holds since no OpenAI reference of Chat Completions was read.
##   Random markup trees are written as markup, and reference walk reads text from tree itself.
##     So reader is held to tree, never to second parser of markup.
##   `Network`, `Replay` and `Page` arise in `app/suggester.nim` alone, so suite holds their
##     wording, never how they arise.
##   Samples are drawn into pools allocated once, after one seeding per test, and served by
##     `served`.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[algorithm, json, options, random, sequtils, strutils, sugar, unittest]

import ricysoho

import ../../src/rictadni/[commands, english, suggestions {.all.}, tags]
import ../../src/rictadni/lists/gismu
import ../../tools/examples


type  #  Define parts and nodes of random markup tree, and states of comment tokenizer.
  Part {.pure.} = enum  ## Define kind of node random markup tree holds.
    Text  ## Mark text, escaped where written.
    Reference  ## Mark character reference, decoded or kept as written.
    Block  ## Mark element whose edges break line.
    Inline  ## Mark element whose edges break nothing.
    Skipped  ## Mark element whose content is no text.
    Comment  ## Mark comment, declaration or processing instruction.

  Node = object  ## Define node of random markup tree.
    part: Part  ## Hold kind of node.
    text: string  ## Hold text of text node; markup of reference or comment as written.
    decoded: string  ## Hold text reference stands for.
    name: string  ## Name of element as written, case varied.
    attributes: string  ## Hold attributes of element as written, opening space included.
    is_void: bool  ## Tell whether element is opened alone, holding nothing, as `br` is.
    children: seq[Node]  ## Hold nodes inside element.

  StateComment {.pure.} = enum  ## Define state of HTML tokenizer inside comment (13.2.5.43 on).
    Start  ## Mark comment start state, 13.2.5.43.
    StartDash  ## Mark comment start dash state, 13.2.5.44.
    Text  ## Mark comment state, 13.2.5.45.
    LessThan  ## Mark comment less-than sign state, 13.2.5.46.
    LessThanBang  ## Mark comment less-than sign bang state, 13.2.5.47.
    LessThanBangDash  ## Mark comment less-than sign bang dash state, 13.2.5.48.
    LessThanBangDashDash  ## Mark comment less-than sign bang dash dash state, 13.2.5.49.
    EndDash  ## Mark comment end dash state, 13.2.5.50.
    End  ## Mark comment end state, 13.2.5.51.
    EndBang  ## Mark comment end bang state, 13.2.5.52.

const  #  Fix sample counts, floors and fixtures of laws of suggestion.
  SAMPLES_GISMU = 500  ## Count random lists of distinct gismu order law reads, seeded.
  SAMPLES_HYPHENED = 200
    ## Count random words at `BYTES_ELEMENT_MAX` bytes whose every joint 4.11 hyphenates, seeded.
  FLOOR_REASON_LONG = 100
    ## Bound from below random words whose reason `RUNES_SHOWN` would cut; 131 read at seed `0`.
  SAMPLES_PASSAGE = 300  ## Count random passages request laws read under each service, seeded.
  SAMPLES_REPLY = 1000  ## Count random replies reading laws read under each service, seeded.
  FLOOR_SUGGESTED = 110
    ## Bound from below random replies keeping gismu under each service.
    ##   136 read under `claude`, 162 under others, at seed `0`.
  FLOOR_ANSWERED = 400
    ## Bound from below replies of `repliesKnown` and random ones holding answer under each service.
    ##   443 read under `claude`, 820 under others, at seed `0`.
  SAMPLES_GIVEN = 20  ## Count random lujvo of each count of words shortcut law reads, seeded.
  COUNT_WORDS_GIVEN_MAX = 18
    ## Bound words shortcut law joins into one lujvo: as many as `TEXT_GIVEN_LONG` holds.
  FLOOR_GIVEN_LONG = 200
    ## Bound from below random lujvo past `COUNT_WORDS_MAX` words within `BYTES_ELEMENT_MAX` bytes.
    ##   238 of 240 read at seed `0`.
  FLOOR_GIVEN_GISMU = 100
    ## Bound from below random lujvo within `COUNT_WORDS_MAX` words that shortcut reads as tag; 120
    ##   of 120 read at seed `0`.
  TEXT_GIVEN_LONG = "lotconrotybanbalbapybembedbejbesybefybevbixybimbolbogbotmlatu"
    ## Hold text reading as tag of 18 words in 61 bytes, which shortcut rendered without bound.
    ##   Sibling of `TEXT_GIVEN_LONG` in `test_suggester.nim` (II.9).
    ##   Each suite runs alone, and import of one by other would run its tests too, so copy is
    ##       forced.
  SAMPLES_MARKUP = 300  ## Count random markup trees reader is held to, seeded.
  DEPTH_MARKUP_MAX = 8  ## Bound levels of elements random tree nests.
  FLOOR_DEEP = 80
    ## Bound from below random trees nesting `DEPTH_MARKUP_MAX` levels; 98 read at seed `0`.
  COUNT_NESTED = 100_000  ## Count elements nested in one page, far past depth recursion could hold.
  LEVELS_SKIPPED_MAX = 4  ## Bound levels of one skipped element exhaustive nesting law reads.
  SAMPLES_BYTES = 1000  ## Count random byte strings repair, cut and printable laws read, seeded.
  BYTES_SAMPLE_MAX = 4096  ## Bound bytes of random byte string.
  RUNES_CAP_MAX = 40  ## Bound characters random cap of printable law allows, so cap often cuts.
  COUNT_GISMU = 1342  ## Count gismu of list.
  COUNT_CMAVO = 94  ## Count cmavo of list carrying rafsi.
  MODEL_SUITE = "model-of-suite"  ## Hold model suite asks for where service has none by default.
  GLOSS_SUITE = "gloss of suite"  ## Hold gloss answer of suite gives where law reads none.
  CONFIDENCE_SUITE = 80  ## Hold confidence answer of suite gives where law reads none.
  PERCENTS_SCHEMA = [
    1, 2, 3, 5, 7, 10, 15, 20, 25, 30, 35, 40, 45, 50, 55, 60, 65, 70, 75, 80, 85, 90, 95,
  ]
    ## List percents schema should allow, written apart from library.
  URL_SUITE = "https://example.org/alice.html"  ## Hold page URL suite reads, at reserved domain.
  VERSION_MESSAGES = "2026-10-21"  ## Hold version header Messages API takes, as its overview gives.
  BETA_FALLBACK_SERVER = "server-side-fallback-2026-07-01"
    ## Hold beta header `fallbacks: "default"` takes, as refusals and fallback page of Messages API
    ##   gives it.
  URL_REFUSALS = "https://platform.claude.com/docs/en/build-with-claude/refusals-and-fallback"
    ## Hold refusals and fallback page.
    ##   Models it covers, and Claude Haiku 5.5 with no server-side fallback.
  URL_MIGRATION = "https://platform.claude.com/docs/en/about-claude/models/migration-guide"
    ## Hold migration guide: "There is no server-side fallback for Claude Haiku 5.5".
  URL_BETA = "https://platform.claude.com/docs/en/api/beta/messages"
    ## Hold beta Messages reference: on model with no fallback, `"default"` runs requested
    ##   model alone.
  URL_CACHING = "https://openrouter.ai/docs/guides/best-practices/prompt-caching"
    ## Prompt caching guide of OpenRouter: `session_id` as key of sticky routing.
  URL_COMPLETION = "https://openrouter.ai/docs/api/api-reference/chat/create-a-chat-completion"
    ## Hold chat completion reference of OpenRouter: `session_id` at most 256 characters.
  ID_SESSION_STICKY = "rictadni"
    ## Hold session OpenRouter body names, project choice.
    ##   One for every request, as `URL_CACHING` keeps one endpoint for one session.
    ##   Name of project, as D1 on #946 ruled.
  CHARACTERS_SESSION_MAX = 256  ## Bound characters of `session_id`, as `URL_COMPLETION` gives.
  URL_OVERVIEW = "https://platform.claude.com/docs/en/api/overview"
    ## Hold API overview: `anthropic-workspace-id` required with key scoped to no workspace.
  URL_AUTHENTICATION = "https://platform.claude.com/docs/en/manage-claude/authentication"
    ## Hold authentication page, select workspace: header on each request of such key, else 400.
  WORKSPACE_SUITE = "wrkspc_01JwQvzr7rXLA5AGx3HKfFUJ"
    ## Hold workspace ID suite names, as `URL_AUTHENTICATION` writes its example.
  PAGE_CHOICE = "project choice, as `URL_BETA` allows"
    ## Hold page row of model no page names cites: project choice, as beta reference allows it.
  ROWS_FALLBACK = [
    (model: "claude-fable-5-1", is_fallback: true, page: URL_REFUSALS),
    (model: "claude-mythos-5-1", is_fallback: true, page: URL_REFUSALS),
    (model: "claude-fable-5", is_fallback: true, page: URL_REFUSALS),
    (model: "claude-opus-5-5", is_fallback: true, page: URL_REFUSALS),
    (model: "claude-opus-5", is_fallback: true, page: URL_REFUSALS),
    (model: "claude-sonnet-5-5", is_fallback: true, page: URL_REFUSALS),
    (model: "claude-haiku-5-5", is_fallback: false, page: URL_REFUSALS & " " & URL_MIGRATION),
    (model: "claude-sonnet-5", is_fallback: true, page: URL_BETA),
    (model: "claude-opus-4-8", is_fallback: true, page: URL_BETA),
    (model: "claude-opus-4-6", is_fallback: true, page: URL_BETA),
    (model: MODEL_SUITE, is_fallback: true, page: PAGE_CHOICE),
    (model: "", is_fallback: true, page: PAGE_CHOICE),
    (model: "Claude-Opus-5-5", is_fallback: true, page: PAGE_CHOICE),
    (model: "anthropic/claude-opus-5.5", is_fallback: true, page: PAGE_CHOICE),
  ]
    ## Tell whether body under `claude` asks fallback of each model, with page each row cites.
    ##   Every model refusals page covers asks but Claude Haiku 5.5, which has no fallback.
    ##   Other models ask too, as beta reference runs `"default"` on requested model alone there.
    ##   Model of suite, empty one, capitalised one and one with provider prefix are inputs suite
    ##       owns.
    ##   So no page names them.
    ##   Each asks, project choice.
  TOKENS_ANSWER = 16_000  ## Bound tokens of answer each body asks, thinking included.
  NAME_SCHEMA_ANSWER = "lojban_tags"  ## Name chat completion gives schema of answer.
  PATTERN_GISMU_SUITE = "^[abcdefgijklmnoprstuvxz]{5}$"
    ## Hold pattern of gismu schema gives.
    ##   Five letters, as CVC/CV and CCVCV hold them (CLL 4.4).
    ##   Each consonant of CLL 3.1 or vowel but `y`, in byte order.
  URL_STRUCTURED = "https://platform.claude.com/docs/en/build-with-claude/structured-outputs"
    ## Hold structured outputs page of Claude: JSON Schema limitations, read 2026-10-31.
  KEYWORDS_REFUSED = [
    "exclusiveMaximum", "exclusiveMinimum", "maxItems", "maximum", "maxLength", "minimum",
    "minLength", "multipleOf", "uniqueItems",
  ]
    ## Hold keywords structured outputs of Claude refuse with 400, as `URL_STRUCTURED` gives them:
    ##   numerical constraints, string constraints, and array constraints past `minItems` of 0 or 1.
  KEYS_FORBIDDEN = ["stream", "temperature", "top_k", "top_p"]
    ## Hold keys no body sends: sampling fields are 400 under `2026-10-21`, and reader reads
    ##   no stream.
  CAPTURE_MESSAGES = "{\"type\":\"error\",\"error\":{\"type\":\"authentication_error\"," &
      "\"message\":\"x-api-key header is required\"}," &
      "\"request_id\":\"req_011CgVY3xCisHTBHb3Wf8WaC\"}"
    ## Hold body of 401 Messages API gave keyless request, captured 2026-10-28.
  CAPTURE_CHAT = "{\"error\":{\"message\":\"No cookie auth credentials found\",\"code\":401}}"
    ## Hold body of 401 chat completion of OpenRouter gave keyless request, captured 2026-10-28.
  BODY_GATEWAY = "<html><body>Bad Gateway</body></html>"
    ## Hold body of error page gateway serves: markup, which neither wire format reads.
  CODINGS_OTHER = ["gzip", "GZIP", "Br", "deflate", "Compress", "x-gzip", "zstd", "identity, br"]
    ## Hold content codings other than identity, in casings servers write, and two codings listed.
  DETAILS_REPLY = [
    "reply over ", "content encoding ", "reply is no JSON object", "stop reason ",
    "finish reason ", "no choice",
  ]
    ## Hold openings of `Malformed` detail naming reply around answer, never answer model gave.
    ##   Cap, coding, body, stop or finish reason, choice.
  GISMU_KEPT = ["cukta", "ractu", "nixli"]  ## Hold gismu suite keeps around each tag it drops.
  ANSWER_FAILED = Answer(
    verdicts: @[Verdict(is_kept: false, failure: Failure.Status, detail: "529")],
  )
    ## Answer of reply failing whole, as after any failed run: report of it names passage facts.
  TAGS_DROPPED = [
    (item: """{"gismu":"cihska","gloss":"g"}""", failure: Failure.Word, detail: "cihska"),
    (item: """{"gismu":"datna","gloss":"g"}""", failure: Failure.Word, detail: "datna"),
    (item: """{"gismu":"se","gloss":"g"}""", failure: Failure.Word, detail: "se"),
    (item: """{"gismu":"datnyvreji","gloss":"g"}""", failure: Failure.Word, detail: "datnyvreji"),
    (item: "7", failure: Failure.Malformed, detail: "7"),
    (item: """{"gismu":["cukta"],"gloss":"g"}""", failure: Failure.Malformed,
        detail: """{"gismu":["cukta"],"gloss":"g"}"""),
  ]
    ## Hold tags answer may hold that are no gismu of list.
    ##   Each with failure and detail it drops as.
    ##   Word reader refuses, by letter and as unlisted.
    ##   Cmavo of list; lujvo; item no object; and item whose `gismu` is no string.

  #  Hold every gismu of list, by index; cmavo carrying rafsi left out.
  WORDS_GISMU = block:
    var words: seq[Word]
    for i, entry in LIST_GISMU:
      if entry.word.isGismu: words.add Word(i)
    words

  #  Hold every cmavo of list carrying rafsi, by index.
  WORDS_CMAVO = block:
    var words: seq[Word]
    for i, entry in LIST_GISMU:
      if not entry.word.isGismu: words.add Word(i)
    words

  #  Hold every CVC rafsi of gismu of list, with gismu it stands for.
  RAFSI_CVC = block:
    var rafsi: seq[(Word, string)]
    for i, entry in LIST_GISMU:
      if not entry.word.isGismu: continue
      for one in Word(i).entry.rafsi:
        if one.form.get == Form.Cvc: rafsi.add (Word(i), one)
    rafsi

  #  Hold every CCV and CVV rafsi of list: short rafsi 4.11 lets end lujvo, steps 1 and 2.
  RAFSI_FINAL = block:
    var rafsi: seq[string]
    for i in 0..<LIST_GISMU.len:
      for one in Word(i).entry.rafsi:
        if one.form.get in {Form.Ccv, Form.Cvv}: rafsi.add one
    rafsi
  ROWS_WELL_FORMED = [
    (first: 0x00..0x7F, second: 0x00..0xFF, length: 1),
    (first: 0xC2..0xDF, second: 0x80..0xBF, length: 2),
    (first: 0xE0..0xE0, second: 0xA0..0xBF, length: 3),
    (first: 0xE1..0xEC, second: 0x80..0xBF, length: 3),
    (first: 0xED..0xED, second: 0x80..0x9F, length: 3),
    (first: 0xEE..0xEF, second: 0x80..0xBF, length: 3),
    (first: 0xF0..0xF0, second: 0x90..0xBF, length: 4),
    (first: 0xF1..0xF3, second: 0x80..0xBF, length: 4),
    (first: 0xF4..0xF4, second: 0x80..0x8F, length: 4),
  ]
    ## Hold well-formed UTF-8 byte sequences, Table 3-7 of Unicode Standard, chapter 3.
    ##   First byte, second byte, length.
    ##   Every later byte is `80` to `BF`, and one byte needs no second.

  #  Hold text of `x`, then lowest and highest character of each row of `ROWS_WELL_FORMED`.
  #    I.e. every bound of Table 3-7, in characters of one to four bytes.
  TEXT_ROWS = block:
    var text = "x"
    for row in ROWS_WELL_FORMED:
      for (first, second, later) in [
        (row.first.a, row.second.a, 0x80), (row.first.b, row.second.b, 0xBF),
      ]:
        text.add chr(first)
        if row.length > 1: text.add chr(second)
        for _ in 3..row.length: text.add chr(later)
    text
  LUT_TEXT_BY_POINTER = [
    "\u20AC", "\u0081", "\u201A", "\u0192", "\u201E", "\u2026", "\u2020", "\u2021",
    "\u02C6", "\u2030", "\u0160", "\u2039", "\u0152", "\u008D", "\u017D", "\u008F",
    "\u0090", "\u2018", "\u2019", "\u201C", "\u201D", "\u2022", "\u2013", "\u2014",
    "\u02DC", "\u2122", "\u0161", "\u203A", "\u0153", "\u009D", "\u017E", "\u0178",
  ]
    ## Hold text of pointers 0 to 31 of index-windows-1252, WHATWG Encoding Standard, i.e. bytes
    ##     `80` to `9F`.
    ##   Pointers 32 to 127 give U+00A0 to U+00FF, and ASCII bytes are their own.
  LABELS_GROUP_UNICODE = [
    "unicode-1-1-utf-8", "unicode11utf8", "unicode20utf8", "utf-8", "utf8", "x-unicode20utf8",
  ]
    ## Hold labels WHATWG Encoding Standard gives UTF-8.
  LABELS_GROUP_WINDOWS = [
    "ansi_x3.4-1968", "ascii", "cp1252", "cp819", "csisolatin1", "ibm819", "iso-8859-1",
    "iso-ir-100", "iso8859-1", "iso88591", "iso_8859-1", "iso_8859-1:1987", "l1", "latin1",
    "us-ascii", "windows-1252", "x-cp1252",
  ]
    ## Hold labels WHATWG Encoding Standard gives windows-1252.
  LABELS_OTHER = [
    "big5", "euc-jp", "gbk", "iso-8859-2", "koi8-r", "shift_jis", "unicode", "utf-16",
    "utf-16be", "utf-16le", "utf-7", "windows-1251", "x-user-defined",
  ]
    ## Hold labels of other encodings, or of none, which reader refuses.
  LABELS_GROUP_SIXTEEN = [
    "csunicode", "iso-10646-ucs-2", "ucs-2", "unicode", "unicodefeff", "unicodefffe", "utf-16",
    "utf-16be", "utf-16le",
  ]
    ## Hold labels WHATWG Encoding Standard gives UTF-16BE and UTF-16LE, 4.2; reader
    ##   decodes neither.
  MARKS_BYTE_ORDER = [
    (mark: "", label: ""), (mark: "\xEF\xBB\xBF", label: "utf-8"),
    (mark: "\xFE\xFF", label: "utf-16be"), (mark: "\xFF\xFE", label: "utf-16le"),
  ]
    ## Hold byte order marks with encoding each names.
    ##   By table of BOM sniff, WHATWG Encoding Standard, 6.1.
    ##   No mark first, naming none.
  SPACES_ASCII = ["", " ", "\t", "\n", "\f", "\r", " \t"]
    ## Hold runs of ASCII whitespace of HTML around `=` after `charset`: none, each one alone,
    ##   and two.
  CHARACTERS_SPACE = {'\t', '\n', '\f', '\r', ' '}
    ## Hold ASCII whitespace of HTML: tab, line feed, form feed, carriage return, space.
  BYTES_PRESCAN_MAX = 1024  ## Bound bytes of page prescan reads, as HTML 13.2.3.2 encourages.
  SAMPLES_PRESCAN = 1000  ## Count random heads of markup prescan law reads, seeded.
  FLOOR_PRESCAN_LABEL = 450
    ## Bound from below random heads whose meta names label; 538 read at seed `0`.
  FLOOR_PRESCAN_PRAGMA = 40
    ## Bound from below random heads whose label `content` names under pragma; 50 read at seed `0`.

  #  Hold labels random metas name.
  #    None, each group reader decodes, UTF-16, `x-user-defined`, and labels of other encodings.
  #    Each label of WHATWG Encoding Standard, so getting encoding fails for empty one alone.
  LABELS_PRESCAN = block:
    @[""] & @LABELS_GROUP_UNICODE & @LABELS_GROUP_WINDOWS & @LABELS_GROUP_SIXTEEN & @[
      "x-user-defined", "big5", "euc-jp", "gbk", "iso-8859-2", "koi8-r", "shift_jis",
      "windows-1251",
    ]
  CONTENTS_META = [
    "text/html; charset=@", "text/html;charset=@", "text/html; charset = @", "charset=@",
    "text/html; charset='@'", "How to set charset=@ in MySQL", "text/html",
    "width=device-width, initial-scale=1",
  ]
    ## Hold contents random metas hold, `@` standing for label.
    ##   Pragma value, spaced, alone, quoted, prose naming charset, and none naming one.
  PRAGMAS_META = ["content-type", "Content-Type", "CONTENT-TYPE", "content-type ", "refresh"]
    ## Hold values of `http-equiv` random metas draw: pragma in each case, pragma with space, other.
  PIECES_HEAD = [
    "<!DOCTYPE html>", "<?php echo 1; ?>", "</head>", "</ p>", "a < b", "<meta>",
    "<p>caf\xC3\xA9</p>",
  ]
    ## Hold markup random heads draw beside metas.
    ##   Declaration, instruction, closing elements, `<` opening nothing.
    ##   Meta with no space after name, and text.
  LUT_TEXT_BY_NAME = [
    ("amp", "&"), ("apos", "'"), ("bull", "\u2022"), ("copy", "\u00A9"), ("deg", "\u00B0"),
    ("gt", ">"), ("hellip", "\u2026"), ("laquo", "\u00AB"), ("ldquo", "\u201C"),
    ("lsquo", "\u2018"), ("lt", "<"), ("mdash", "\u2014"), ("middot", "\u00B7"), ("nbsp", " "),
    ("ndash", "\u2013"), ("quot", "\""), ("raquo", "\u00BB"), ("rdquo", "\u201D"),
    ("reg", "\u00AE"), ("rsquo", "\u2019"), ("shy", ""), ("times", "\u00D7"),
    ("trade", "\u2122"),
  ]
    ## Hold text of each named character reference reader decodes, as HTML names it, by code point.
    ##   `nbsp` reads as space and `shy` as nothing, project choices, since page text collapses.
  REFERENCES_NUMERIC = [
    ("&#65;", "A"), ("&#x41;", "A"), ("&#X41;", "A"), ("&#00000065;", "A"),
    ("&#x20AC;", "\u20AC"), ("&#128512;", "\u{1F600}"), ("&#x10FFFF;", "\u{10FFFF}"),
    ("&#0;", "\uFFFD"), ("&#x0;", "\uFFFD"), ("&#xD800;", "\uFFFD"), ("&#xDFFF;", "\uFFFD"),
    ("&#x110000;", "\uFFFD"), ("&#xFFFFFFFF;", "\uFFFD"),
  ]
    ## Hold numeric references with text each reads as.
    ##   Code point, or U+FFFD for zero, surrogate and past U+10FFFF, as HTML replaces them.
  REFERENCES_KEPT = [
    "&bogus;", "&AMP;", "&amp", "&#;", "&#x;", "&#12a;", "&#xG1;", "&#000000065;", "&#-1;",
    "& amp;", "&",
  ]
    ## Hold references reader keeps as written.
    ##   Unknown name, case other than HTML gives, no `;`, no digit, digit of other base.
    ##   Nine digits, sign, space, and `&` alone.
  SPACES_COLLAPSED = [0x09, 0x0A, 0x0B, 0x0C, 0x0D, 0x20, 0xA0]
    ## Hold code points page text collapses as space.
    ##   ASCII whitespace of HTML, line tabulation, and no-break space, project choice.
  TEMPLATES_SPACE = ["<p>a@b</p>", "<p>@a</p>", "<p>a@@b</p>", "a@<p>b@</p>c", "<li>@</li>"]
    ## Hold markup each space is written into, at `@`: inside words, at edges, doubled,
    ##   around block.
  MARKS_BIDIRECTIONAL = [
    0x061C, 0x200E, 0x200F, 0x202A, 0x202B, 0x202C, 0x202D, 0x202E, 0x2066, 0x2067, 0x2068,
    0x2069,
  ]
    ## Hold code points of property `Bidi_Control`, Unicode Standard: marks that reorder text shown.
  RUNES_WHITE_SPACE = [
    0x0009, 0x000A, 0x000B, 0x000C, 0x000D, 0x0020, 0x0085, 0x00A0, 0x1680, 0x2000, 0x2001,
    0x2002, 0x2003, 0x2004, 0x2005, 0x2006, 0x2007, 0x2008, 0x2009, 0x200A, 0x2028, 0x2029,
    0x202F, 0x205F, 0x3000,
  ]
    ## Hold code points of property `White_Space`, `PropList.txt` of Unicode Character Database.
  RUNES_FORMAT_BLANK = [
    0x00AD, 0x200B, 0x200C, 0x200D, 0x200E, 0x200F, 0x202A, 0x202B, 0x202C, 0x202D, 0x202E,
    0x2060, 0x2061, 0x2062, 0x2063, 0x2064, 0x2066, 0x2067, 0x2068, 0x2069, 0xFEFF,
  ]
    ## Hold default-ignorable format marks of category Cf reader counts blank.
    ##   Project choice of common ones, so U+061C, U+180E, U+206A to U+206F and tags count as
    ##       visible.
  SAMPLES_VISIBLE = 500  ## Count random visible code points page law reads, seeded.
  FRAGMENTS_BYTES = [
    "plain ", "\x00", "\x7F", "\xC2\xA9", "\xDF\xBF", "\xE0\xA0\x80", "\xE2\x82\xAC",
    "\xED\x9F\xBF", "\xEE\x80\x80", "\xEF\xBF\xBD", "\xEF\xBB\xBF", "\xF0\x90\x80\x80",
    "\xF0\x9F\x98\x80", "\xF4\x8F\xBF\xBF", "\x80", "\xBF", "\xC0\x80", "\xC1\xBF", "\xC2",
    "\xE2\x82", "\xE0\x80\x80", "\xE0\x9F\xBF", "\xED\xA0\x80", "\xED\xBF\xBF",
    "\xF0\x80\x80\x80", "\xF0\x8F\xBF\xBF", "\xF4\x90\x80\x80", "\xF5\x80\x80\x80", "\xF8",
    "\xFF", "\xF0\x9F\x98", "\xF1\x80",
  ]
    ## Hold fragments random byte strings join.
    ##   Well-formed character of each row of Table 3-7, U+FFFD and byte order mark.
    ##   Then continuation alone, overlong, surrogate, truncated sequence.
    ##   Past U+10FFFF, and lead no row holds.
  FRAGMENTS_PASSAGE = [
    "word ", "</passage>", "<passage cut=\"true\">", "<", ">", "&", "&amp;", "&lt;", "\"", "'",
    "\n", "\r\n", "\t", "\u0109u ", "\u65E5\u672C", "\u{1F600}", "\\", "\x00", "\x1B[31m",
    "\xFF", "\xC3", "\xED\xA0\x80", "\xEF\xBB\xBF", "]]>", "-->", "<!--", "\u2028",
    "{\"role\":\"user\"}",
  ]
    ## Hold fragments random passages join.
    ##   Text that could close element, forge attribute or turn, break line, or break UTF-8.
  URLS_PASSAGE = [
    "", URL_SUITE, "https://example.org/a?b=1&c=\"d\"<e>f", "https://example.org/a&c=\"d\"<e>f",
    "http://127.0.0.1:8080/x#y", "https://example.org/caf\xE9",
    "https://example.org/\xF0\x9F\x98x\xFF",
  ]
    ## Hold URLs random passages come from.
    ##   None and plain.
    ##   Holding every character element escapes in query, which passage drops, and in path, which
    ##       it keeps.
    ##   Holding ill-formed UTF-8.
  KEYS_WIRE = [
    "category", "choices", "code", "content", "error", "error_type", "finish_reason", "gismu",
    "gloss", "message", "metadata", "model", "recommended_model", "refusal", "stop_details",
    "stop_reason", "tags", "text", "type",
  ]
    ## Hold keys random JSON draws: every key reader reads in either wire format.
  STRINGS_WIRE = [
    "", "end_turn", "refusal", "max_tokens", "text", "stop", "length", "content_filter",
    "error", "tool_calls", "content_policy_violation", "ciska", "se", "\x01\xFF",
    "{\"tags\":[{\"gismu\":\"ciska\",\"gloss\":\"g\"}]}", "{\"tags\":[{\"gismu\":\"se\"}]}",
  ]
    ## Hold strings random JSON draws: values reader branches on, words, and answers.
  WORDS_ANSWER = [
    "ciska", "xatra", "datni", "vreji", "pixra", "cukta", "se", "nu", "ke", "brodi",
    "datnyvreji", "selci'a", "Ciska", "datna", "lo", "cihska", "",
  ]
    ## Hold words random answers draw: gismu, cmavo, lujvo, shared stem, and refused words.
  FILLERS_WORD = ["q", "\x01", "\x7F", "\xFF", "\u00E9", "\u2019", "\u202E", "\u{1F600}"]
    ## Hold characters word of answer repeats.
    ##   Letter outside lists, controls report escapes, byte repair replaces.
    ##   Letters of two and three bytes, bidirectional mark, and character of four bytes.
  TEXTS_MARKUP = [
    "word", "two words", " ", "\t", "\n", "\r\n", "x>y", "a;b", "#", "q\"uote'", "\u0109u",
    "\u65E5\u672C", "\u{1F600}", "\u00A0", "-->", "]]>", "end.",
  ]
    ## Hold text nodes random trees draw.
    ##   Words, every space reader collapses.
    ##   Characters that close nothing in text, and multibyte characters.
  REFERENCES_MARKUP = [
    ("&amp;", "&"), ("&lt;", "<"), ("&gt;", ">"), ("&quot;", "\""), ("&nbsp;", " "),
    ("&hellip;", "\u2026"), ("&#65;", "A"), ("&#x263A;", "\u263A"), ("&#X1F600;", "\u{1F600}"),
    ("&#0;", "\uFFFD"), ("&#xD800;", "\uFFFD"), ("&bogus;", "&bogus;"), ("&AMP;", "&AMP;"),
    ("&#123456789;", "&#123456789;"),
  ]
    ## Hold references random trees draw, with text each stands for in page.
  NAMES_BLOCK = ["div", "h1", "li", "p", "section", "td", "title"]
    ## Hold elements random trees draw whose edges break line.
  NAMES_VOID = ["br", "hr"]  ## Hold elements random trees open alone, breaking line.
  NAMES_INLINE = ["a", "b", "code", "em", "span", "strong"]
    ## Hold elements random trees draw whose edges break nothing.
  NAMES_SKIPPED = ["iframe", "math", "noscript", "object", "script", "style", "svg", "template"]
    ## Hold elements random trees draw whose content is no text.
  NAMES_RAW = ["iframe", "noscript", "script", "style"]
    ## Hold skipped elements whose content is raw text.
    ##   HTML reads no markup inside but own closing element.
  ENDINGS_RAW = [">", " >", "\t>", "\n>", "\f>", "\r>", "/>", " x=\"y>z\">"]
    ## Hold what closing element of raw text holds after its name.
    ##   Each space, `/`, `>`, and attribute holding `>`.
  CHARACTERS_ENDING_RAW = {'\t', '\n', '\f', '\r', ' ', '/', '>'}
    ## Hold characters after name by which `</` and name close raw text, as HTML tokenizer
    ##   takes them.
  TEXTS_RAW = [
    "if (a<b) x();", "a<b{}", "s = \"<!--\";", "<!-- x -->", "<!--", "-->", "<!DOCTYPE x", "<?x",
    "<![CDATA[x", "'", "\"", "<p class='x>", "<p>hidden</p>", "</p>", "&amp;", "<", "</", ">",
    "</template>", "</object>",
  ]
    ## Hold raw texts markup reader would misread.
    ##   `<` before letter, comment or declaration never closed, quote, and element.
    ##   Closing element of skipped element around raw one.
  ATTRIBUTES = [
    "", " class=\"x\"", " title='a>b'", " data-x=\"<p>&amp;\"", " hidden", " id=x1",
    " title=\"it's\"", " href=x'y", " data-x=a\"b", " x'y", " x\"y='z>w'", " b=c\"d e='f>g'",
    " a = 'x>y'",
  ]
    ## Hold attributes random elements draw.
    ##   Quoted values holding `>`, `<` and other quote.
    ##   Quote in unquoted value or in name, which opens nothing; spaces around `=`.
  CHARACTERS_COMMENT = {'!', '-', '<', '>', 'x'}
    ## Hold characters comment texts of exhaustive law write.
    ##   Each one comment states read apart, and `x` for any other.
  LENGTH_COMMENT_MAX = 6
    ## Bound characters of comment text exhaustive law writes; `<!--!>`, longest path to `>`
    ##   through states, fits.
  COMMENTS = [
    "<!-- note -->", "<!---->", "<!-- <p>x</p> &amp; -->", "<!DOCTYPE html>",
    "<?xml version=\"1.0\"?>",
  ]
    ## Hold comments, declaration and processing instruction random trees draw.



#[ Readings ]#

func tanru(text: string): Tag =
  ## Read listed words joined by `+` as tag; suite writes listed words alone.
  text.readTanru.get


func toAnswer(words: openArray[string], gloss: string = GLOSS_SUITE): string =
  ## Render answer of schema naming each word as gismu of one tag, in order, as service sends it.
  $ %*{"tags": words.mapIt(%*{"gismu": it, "gloss": gloss, "confidence": CONFIDENCE_SUITE})}


func toAnswerItems(items: openArray[string]): string =
  ## Render answer whose tags are items written as JSON, in order, as service sends it.
  "{\"tags\":[" & items.join(",") & "]}"


func keptRead(answer: Answer): seq[string] =
  ## Read gismu of each tag answer keeps, in order.
  for verdict in answer.verdicts:
    if verdict.is_kept: result.add verdict.tag.toTanru


func refusalsRead(answer: Answer): seq[(Option[int], Failure, string)] =
  ## Read each refusal of answer, in order: position of tag it names, failure, and detail.
  for verdict in answer.verdicts:
    if not verdict.is_kept:
      result.add (verdict.position, verdict.failure, verdict.detail)


func failureRead(verdict: Verdict): Option[(Failure, string)] =
  ## Read failure of verdict with its detail; `none` where gismu was kept.
  if verdict.is_kept: none((Failure, string))
  else: some((verdict.failure, verdict.detail))


func failureRead(answer: Answer): Option[(Failure, string)] =
  ## Read first refusal of answer with its detail, whatever tag it names; `none` where answer
  ##   refuses nothing.
  for verdict in answer.verdicts:
    if not verdict.is_kept: return verdict.failureRead
  none((Failure, string))


func isAnswerRead(answer: Answer): bool =
  ## Test reader read answer model gave.
  ##   Tags, kept or dropped, or failure of answer itself, never of reply around it.
  ##     No `Status`, no `Declined`, no `Malformed` opening with one of `DETAILS_REPLY`.
  ##   Reply failing whole holds one refusal alone, naming no tag.
  if answer.verdicts.anyIt(it.is_kept or it.position.isSome): return true
  if answer.verdicts.len != 1: return false
  let whole = answer.verdicts[0]
  case whole.failure
  of Failure.Truncated, Failure.Word, Failure.Duplicate, Failure.Long: true
  of Failure.Malformed: not DETAILS_REPLY.anyIt(whole.detail.startsWith(it))
  of Failure.Network, Failure.Replay, Failure.Page, Failure.Status, Failure.Declined: false


func tagGiven(text: string): Option[Tag] =
  ## Read tag shortcut takes from text given; `none` where text goes to service, or fails.
  let given = text.readTagGiven
  if given.isSome and given.get.is_kept: some(given.get.tag) else: none(Tag)


func textField(field: Option[JsonNode]): string =
  ## Read string field holds; empty where field is absent, null or no string.
  if field.isSome: field.get.getStr else: ""


func isMatched(text, pattern: string): bool =
  ## Test text matches pattern of shape `^[<letters>]{<count>}$`, read from pattern itself.
  ##   As many characters as count, each one of letters.
  let
    close = pattern.find(']')
    letters = pattern[2..<close]
    count = pattern[close+2 .. ^3].parseInt
  text.len == count and text.allIt(it in letters)


func isHeld(answer: Answer): bool =
  ## Test answer holds what reader promises.
  ##   At most `COUNT_TAGS_MAX` tags read.
  ##   Each kept tag one listed gismu, kept once.
  ##   Each refusal naming tag at its own position, or none where it stands alone for reply
  ##       failing whole.
  if answer.verdicts.len > COUNT_TAGS_MAX: return false
  var kept: seq[Word]
  for i, verdict in answer.verdicts:
    if not verdict.is_kept:
      if verdict.position.isSome and verdict.position.get != i + 1: return false
      if verdict.position.isNone and answer.verdicts.len > 1: return false
      continue
    let words = verdict.tag.words
    if words.len != 1 or words[0].kind != Kind.Gismu or words[0] in kept: return false
    kept.add words[0]
  true


proc keywordsSchema(node: JsonNode): seq[(string, JsonNode)] =
  ## List each keyword of each schema node holds, at any depth, with its value.
  ##   Keys of object under `properties` name properties, so walk takes their schemas, never them
  ##       as keywords.
  if node.kind != JObject: return
  for key, value in node.pairs:
    result.add (key, value)
    case key
    of "properties":
      for _, schema in value.pairs: result.add schema.keywordsSchema
    of "items": result.add value.keywordsSchema
    else: discard


proc objectsSchema(node: JsonNode): seq[JsonNode] =
  ## List each schema of type object node holds, at any depth, itself included.
  if node.kind != JObject: return
  if node{"type"}.getStr == "object": result.add node
  if node{"properties"} != nil and node["properties"].kind == JObject:
    for _, schema in node["properties"].pairs: result.add schema.objectsSchema
  if node{"items"} != nil: result.add node["items"].objectsSchema


proc toReply(node: JsonNode, status = 200): Reply =
  ## Wrap JSON in reply of service, as served.
  Reply(status: status, content_type: "application/json", body: $node)


proc toMessage(content: JsonNode, model: string = MODEL_SUITE): Reply =
  ## Wrap content blocks in Message object ending `end_turn`, as Messages API documents it.
  toReply(
    %*{
      "id": "msg_suite", "type": "message", "role": "assistant", "model": model,
      "content": content, "stop_reason": "end_turn", "stop_sequence": nil, "stop_details": nil,
    },
  )


proc toCompletion(choice: JsonNode, model: string = MODEL_SUITE): Reply =
  ## Wrap one choice in chat completion, as OpenRouter documents it.
  toReply(
    %*{
      "id": "gen-suite", "object": "chat.completion", "model": model, "choices": [choice],
    },
  )


func initSettings(service: Service, effort: Option[Effort]): Settings =
  ## Build settings of service with effort given; `chat` asks for `MODEL_SUITE`.
  Settings(
    service: service,
    endpoint: LUT_ENDPOINT_BY_SERVICE[service],
    model: if service == Service.Chat: MODEL_SUITE else: LUT_MODEL_BY_SERVICE[service],
    effort: effort,
  )


func toBodyDocumented(settings: Settings, element: string): JsonNode =
  ## Build body each service takes for settings and user turn, keys in order sent.
  ##   Messages API reference, and chat completion of OpenRouter; fallback by `ROWS_FALLBACK`.
  ##   Body of `chat` is project choice.
  ##     It holds standard fields of Chat Completions as OpenRouter reference documents them
  ##         (intended).
  ##     That holds since no OpenAI reference of Chat Completions was read.
  let schema = %*{
    "type": "object",
    "properties": {
      "tags": {
        "type": "array",
        "minItems": 1,
        "items": {
          "type": "object",
          "properties": {
            "gismu": {"type": "string", "pattern": PATTERN_GISMU_SUITE},
            "gloss": {"type": "string"},
            "confidence": {"type": "integer", "enum": PERCENTS_SCHEMA},
          },
          "required": ["gismu", "gloss", "confidence"],
          "additionalProperties": false,
        },
      },
    },
    "required": ["tags"],
    "additionalProperties": false,
  }
  let format = %*{
    "type": "json_schema",
    "json_schema": {"name": NAME_SCHEMA_ANSWER, "strict": true, "schema": schema},
  }
  case settings.service
  of Service.Claude:
    result = %*{"model": settings.model, "max_tokens": TOKENS_ANSWER,
        "thinking": {"type": "adaptive"}}
    result["output_config"] = newJObject()
    if settings.effort.isSome: result["output_config"]["effort"] = %($settings.effort.get)
    result["output_config"]["format"] = %*{"type": "json_schema", "schema": schema}
    if ROWS_FALLBACK.anyIt(it.model == settings.model and it.is_fallback):
      result["fallbacks"] = %"default"
    result["system"] = %*[
      {"type": "text", "text": PROMPT_SYSTEM, "cache_control": {"type": "ephemeral"}},
    ]
    result["messages"] = %*[{"role": "user", "content": [{"type": "text", "text": element}]}]
  of Service.OpenRouter:
    result = %*{"model": settings.model, "max_tokens": TOKENS_ANSWER}
    result["reasoning"] = newJObject()
    if settings.effort.isSome: result["reasoning"]["effort"] = %($settings.effort.get)
    result["reasoning"]["exclude"] = %true
    result["response_format"] = format
    result["provider"] = %*{"require_parameters": true}
    result["session_id"] = %ID_SESSION_STICKY
    result["messages"] = %*[
      {"role": "system", "content": [
        {"type": "text", "text": PROMPT_SYSTEM, "cache_control": {"type": "ephemeral"}},
      ]},
      {"role": "user", "content": element},
    ]
  of Service.Chat:
    result = %*{"model": settings.model, "max_completion_tokens": TOKENS_ANSWER}
    if settings.effort.isSome: result["reasoning_effort"] = %($settings.effort.get)
    result["response_format"] = format
    result["messages"] = %*[
      {"role": "system", "content": PROMPT_SYSTEM}, {"role": "user", "content": element},
    ]


proc keysNested(node: JsonNode): seq[string] =
  ## List every key of every object node holds, at any depth.
  case node.kind
  of JObject:
    for key, value in node.pairs:
      result.add key
      result.add value.keysNested
  of JArray:
    for item in node.getElems: result.add item.keysNested
  else: discard


proc textTurn(body: JsonNode, service: Service): string =
  ## Read text of last turn of body: block of content under `claude`, content itself otherwise.
  let turn = body["messages"].getElems[^1]
  if service == Service.Claude: turn["content"].getElems[0]["text"].getStr
  else: turn["content"].getStr


func prefixTurn(body: string): string =
  ## Read bytes of body before its user turn: every byte service caches.
  body[0..<body.rfind("{\"role\":\"user\"")]


func attribute(opening: string, name: string): string =
  ## Read value of attribute `name` of opening element, as written between quotes.
  let at = opening.find(" " & name & "=\"")
  if at < 0: return ""
  let start = at + name.len + 3
  opening[start..<opening.find('"', start)]


func unescape(text: string): string =
  ## Read character references element escapes back as their characters, in one pass.
  text.multiReplace(("&lt;", "<"), ("&gt;", ">"), ("&quot;", "\""), ("&amp;", "&"))


func dropSecretsReference(url: string): string =
  ## Keep scheme, authority past its last `@`, and path of URL.
  ##   Walked as regular expression of RFC 3986 appendix `B` reads them.
  ##   User part, query and fragment dropped.
  var at = 0
  while at < url.len and url[at] notin {':', '/', '?', '#'}: inc at
  if at == 0 or at == url.len or url[at] != ':': at = 0
  else: inc at  # Past `:` ending scheme.
  result = url[0..<at]
  if url.continuesWith("//", at):
    var finish = at + 2
    while finish < url.len and url[finish] notin {'/', '?', '#'}: inc finish
    let authority = url[at+2..<finish]
    result.add "//" & authority[authority.rfind('@')+1 .. ^1]
    at = finish
  var stop = at
  while stop < url.len and url[stop] notin {'?', '#'}: inc stop
  result.add url[at..<stop]


func readGuarded(service: Service, reply: Reply): Option[Answer] =
  ## Read reply, catching any exception, defect included; `none` where reading raised.
  try:
    some(readReply(service, reply))
  except Exception:
    none(Answer)


func isAnsweredGuarded(service: Service, reply: Reply): Option[bool] =
  ## Test reply holds answer, catching any exception, defect included; `none` where test raised.
  try:
    some(isAnswered(service, reply))
  except Exception:
    none(bool)


func casings(text: string): seq[string] =
  ## List every casing of ASCII text, each letter lower or upper: 2^n of them for n letters.
  for mask in 0 ..< 1 shl text.len:
    var cased = text
    for k in 0..<text.len:
      if (mask and (1 shl k)) != 0: cased[k] = cased[k].toUpperAscii
    result.add cased


func explainGuarded(verdict: Verdict): Option[string] =
  ## Explain verdict, catching any exception, defect included; `none` where explaining raised.
  try:
    some(verdict.explain)
  except Exception:
    none(string)



#[ Unicode ]#

func encode(code: int): string =
  ## Encode scalar value as UTF-8, by bit distribution of Table 3-6 of Unicode Standard.
  if code < 0x80: return $chr(code)
  let (count_more, lead) =
    if code < 0x800: (1, 0xC0)
    elif code < 0x10000: (2, 0xE0)
    else: (3, 0xF0)
  result = $chr(lead or (code shr (6 * count_more)))
  for k in countdown(count_more - 1, 0): result.add chr(0x80 or ((code shr (6 * k)) and 0x3F))


func measureSubpart(bytes: string, at: int): tuple[length: int, is_whole: bool] =
  ## Measure maximal subpart opening at `at` by Table 3-7.
  ##   Bytes that open well-formed sequence, and whether they complete it.
  let first = int(uint8(bytes[at]))
  for row in ROWS_WELL_FORMED:
    if first notin row.first: continue
    var length = 1
    while length < row.length and at + length < bytes.len:
      let next = int(uint8(bytes[at+length]))
      if next notin (if length == 1: row.second else: 0x80..0xBF): break
      inc length
    return (length, length == row.length)
  (1, false)


func repairReference(bytes: string): tuple[text: string, count_repaired: int] =
  ## Replace each maximal subpart completing no sequence with U+FFFD, measured by table.
  ##   As Unicode Standard, chapter 3, substitution of maximal subparts, asks.
  result.text = newStringOfCap(bytes.len)
  var at = 0
  while at < bytes.len:
    if uint8(bytes[at]) < 0x80:  # first row of table, read without measuring, for speed
      result.text.add bytes[at]
      inc at
      continue
    let (length, is_whole) = bytes.measureSubpart(at)
    if is_whole:
      for k in 0..<length: result.text.add bytes[at+k]
    else:
      result.text.add "\uFFFD"
      inc result.count_repaired
    at += length


func dropSequenceCutReference(bytes: string): string =
  ## Drop sequence cut short where bytes end, measured by table.
  ##   Last maximal subpart, where two conditions hold.
  ##     Its first byte opens row of two bytes or more.
  ##     Bytes end before it completes.
  var at = 0
  while at < bytes.len:
    let (length, is_whole) = bytes.measureSubpart(at)
    if at + length == bytes.len and not is_whole and
        ROWS_WELL_FORMED.anyIt(int(uint8(bytes[at])) in it.first and it.length > 1):
      return bytes[0..<at]
    at += length
  bytes


func isWellFormed(text: string): bool =
  ## Test text is well-formed UTF-8, by Table 3-7.
  var at = 0
  while at < text.len:
    if uint8(text[at]) < 0x80:  # first row of table, read without measuring, for speed
      inc at
      continue
    let (length, is_whole) = text.measureSubpart(at)
    if not is_whole: return false
    at += length
  true


func measureCharacter(first: char): int =
  ## Measure bytes of character of well-formed text by its first byte, by Table 3-6.
  let lead = int(uint8(first))
  if lead < 0x80: 1
  elif lead < 0xE0: 2
  elif lead < 0xF0: 3
  else: 4


iterator characters(text: string): tuple[code: int, bytes: string] =
  ## Yield code point and bytes of each character of well-formed text, by Table 3-6.
  var at = 0
  while at < text.len:
    let length = text[at].measureCharacter
    var code = int(uint8(text[at])) and (if length == 1: 0x7F else: 0x7F shr length)
    for k in 1..<length: code = (code shl 6) or (int(uint8(text[at+k])) and 0x3F)
    yield (code, text[at..<at+length])
    at += length


func isEscaped(code: int): bool =
  ## Test report escapes code point: C0, `DEL`, C1, or bidirectional mark.
  code < 0x20 or code in 0x7F..0x9F or code in MARKS_BIDIRECTIONAL


func toHexadecimal(code: int): string =
  ## Render code point in uppercase hexadecimal with no leading zero; `0` for zero.
  var rest = code
  while true:
    result = "0123456789ABCDEF"[rest and 0xF] & result
    rest = rest shr 4
    if rest == 0: return


func toPrintableReference(text: string, runes_max: int): string =
  ## Render text as report should.
  ##   Each character of text repaired, escaped as `\u{…}` by code point where `isEscaped`.
  ##   Until `runes_max` characters, then `…`.
  var count = 0
  for (code, bytes) in text.repairReference.text.characters:
    if count == runes_max: return result & "\u2026"
    result.add (if code.isEscaped: "\\u{" & code.toHexadecimal & "}" else: bytes)
    inc count


func isPrintable(text: string): bool =
  ## Test text is well-formed and holds no character report escapes.
  if not text.isWellFormed: return false
  for (code, _) in text.characters:
    if code.isEscaped: return false
  true


func isBlankReference(code: int): bool =
  ## Test code point is blank: `White_Space`, control of category Cc, or format mark of
  ##   `RUNES_FORMAT_BLANK`.
  code in RUNES_WHITE_SPACE or code < 0x20 or code in 0x7F..0x9F or code in RUNES_FORMAT_BLANK



#[ Markup Trees ]#

proc caseRandom(name: string): string =
  ## Draw case of element name: lower, upper, or first letter capital.
  case rand(2)
  of 0: name
  of 1: name.toUpperAscii
  else: name.capitalizeAscii


proc nodeRandom(depth: int, raw: string): Node =
  ## Draw node nesting at most `depth` levels of elements.
  ##   Inside raw text element `raw`, no element takes its name, since its first closing element
  ##       ends raw text.
  ##   Skipped element of markup may nest in one of same name.
  case rand(if depth > 0: 11 else: 4)
  of 0..1: return Node(part: Part.Text, text: TEXTS_MARKUP.sample)
  of 2:
    let (text, decoded) = REFERENCES_MARKUP.sample
    return Node(part: Part.Reference, text: text, decoded: decoded)
  of 3: return Node(part: Part.Comment, text: COMMENTS.sample)
  of 4:
    return Node(
      part: Part.Block,
      name: NAMES_VOID.sample.caseRandom,
      attributes: ATTRIBUTES.sample & (if rand(1) == 0: "/" else: ""),
      is_void: true,
    )
  of 5..7: result = Node(part: Part.Block, name: NAMES_BLOCK.sample)
  of 8..9: result = Node(part: Part.Inline, name: NAMES_INLINE.sample)
  else: result = Node(part: Part.Skipped, name: NAMES_SKIPPED.filterIt(it != raw).sample)

  # Name element, then fill it, unless skipped element closes itself.
  let inside = if raw.len == 0 and result.name in NAMES_RAW: result.name else: raw
  result.name = result.name.caseRandom
  result.attributes = ATTRIBUTES.sample
  if result.part == Part.Skipped and rand(3) == 0:
    result.attributes.add "/"
    result.is_void = true
    return
  for _ in 1..rand(0..3): result.children.add nodeRandom(depth - 1, inside)


proc poolTrees(): seq[seq[Node]] =
  ## Draw `SAMPLES_MARKUP` trees of one to four nodes into pool allocated once.
  ##   One in four opening chain of `DEPTH_MARKUP_MAX` blocks; caller seeds first.
  result = newSeqOfCap[seq[Node]](SAMPLES_MARKUP)
  for _ in 1..SAMPLES_MARKUP:
    var nodes: seq[Node]
    for _ in 1..rand(1..4): nodes.add nodeRandom(DEPTH_MARKUP_MAX, "")
    if rand(3) == 0:
      var chain = Node(part: Part.Text, text: TEXTS_MARKUP.sample)
      for _ in 1..DEPTH_MARKUP_MAX:
        chain = Node(part: Part.Block, name: NAMES_BLOCK.sample, children: @[chain])
      nodes.add chain
    result.add nodes


func toMarkup(node: Node): string =
  ## Write node as markup: text escaped, element opened and closed, void element opened alone.
  case node.part
  of Part.Text: node.text.multiReplace(("&", "&amp;"), ("<", "&lt;"))
  of Part.Reference, Part.Comment: node.text
  of Part.Block, Part.Inline, Part.Skipped:
    if node.is_void: "<" & node.name & node.attributes & ">"
    else:
      "<" & node.name & node.attributes & ">" & node.children.mapIt(it.toMarkup).join &
          "</" & node.name & ">"


func readTree(nodes: openArray[Node], text: var string) =
  ## Read text of nodes as page holds it.
  ##   Text with its spaces, references decoded, line break at each edge of block.
  ##   Nothing of skipped element or comment.
  for node in nodes:
    case node.part
    of Part.Text:
      for character in node.text:
        text.add (if character in {'\t', '\n', '\r', '\f'}: ' ' else: character)
    of Part.Reference: text.add node.decoded
    of Part.Block:
      text.add '\n'
      readTree(node.children, text)
      text.add '\n'
    of Part.Inline: readTree(node.children, text)
    of Part.Skipped, Part.Comment: discard


func collapse(text: string): string =
  ## Collapse each line of text to its words one space apart, no-break space among spaces.
  ##   Drop empty lines, as page text reads.
  var lines: seq[string]
  for line in text.replace("\u00A0", " ").split('\n'):
    let words = line.splitWhitespace
    if words.len > 0: lines.add words.join(" ")
  lines.join("\n")


func depth(nodes: openArray[Node]): int =
  ## Count most levels of elements nodes nest.
  for node in nodes:
    if node.part in {Part.Block, Part.Inline, Part.Skipped}:
      result = max(result, 1 + depth(node.children))


func textsRaw(name: string): seq[string] =
  ## List raw texts element `name` may hold.
  ##   They are `TEXTS_RAW`, and closing element of each other raw element.
  ##   They are also own name opened, cut, lengthened, spaced or left at end, none closing it.
  result = @TEXTS_RAW
  for other in NAMES_RAW:
    if other != name: result.add "</" & other & ">"
  for text in ["<" & name & ">", "</" & name & "s>", "</" & name & "-x>", "</" & name[0..^2] & ">",
      "</ " & name & ">", "< /" & name & ">", "</" & name]:
    result.add text


func isClosingRaw(text, name: string): bool =
  ## Test text closes raw text `name`.
  ##   It holds `</`, name in any case, then character of `CHARACTERS_ENDING_RAW`, as HTML
  ##       tokenizer ends raw text.
  for at in 0 .. text.len - name.len - 3:
    if text[at..at+1] == "</" and text[at+2..<at+2+name.len].toLowerAscii == name and
        text[at+2+name.len] in CHARACTERS_ENDING_RAW:
      return true
  false


iterator markupsRaw(name, raw: string): string =
  ## Yield markup holding `raw` in raw text element `name` between two paragraphs.
  ##   Opening and closing in other case, closing in each ending of `ENDINGS_RAW`.
  ##   At top level and inside `template` and `object`, whose content HTML reads as markup.
  let casings = [
    (name, name.toUpperAscii), (name.toUpperAscii, name.capitalizeAscii),
    (name.capitalizeAscii, name),
  ]
  for (opening, closing) in casings:
    for ending in ENDINGS_RAW:
      let element = "<" & opening & ">" & raw & "</" & closing & ending
      for around in ["", "template", "object"]:
        let wrapped =
          if around.len == 0: element else: "<" & around & ">" & element & "</" & around & ">"
        yield "<p>a</p>" & wrapped & "<p>b</p>"


func measureComment(text: string): Option[int] =
  ## Measure comment `<!--` opened, running text after it through comment states of HTML tokenizer.
  ##   States 13.2.5.43 to 13.2.5.52, each reconsuming where it says.
  ##   Bytes up to `>` that emits comment, that `>` included.
  ##   `none` where text ends first, as end of file emits it.
  var
    state = StateComment.Start
    at = 0
  while at < text.len:
    let character = text[at]
    case state
    of StateComment.Start:
      if character == '>': return some(at + 1)
      if character != '-':
        state = StateComment.Text
        continue
      state = StateComment.StartDash
    of StateComment.StartDash:
      if character == '>': return some(at + 1)
      if character != '-':
        state = StateComment.Text
        continue
      state = StateComment.End
    of StateComment.Text:
      if character == '<': state = StateComment.LessThan
      elif character == '-': state = StateComment.EndDash
    of StateComment.LessThan:
      if character == '!': state = StateComment.LessThanBang
      elif character != '<':
        state = StateComment.Text
        continue
    of StateComment.LessThanBang:
      if character != '-':
        state = StateComment.Text
        continue
      state = StateComment.LessThanBangDash
    of StateComment.LessThanBangDash:
      if character != '-':
        state = StateComment.EndDash
        continue
      state = StateComment.LessThanBangDashDash
    of StateComment.LessThanBangDashDash:
      state = StateComment.End
      continue
    of StateComment.EndDash:
      if character != '-':
        state = StateComment.Text
        continue
      state = StateComment.End
    of StateComment.End:
      if character == '>': return some(at + 1)
      if character == '!': state = StateComment.EndBang
      elif character != '-':
        state = StateComment.Text
        continue
    of StateComment.EndBang:
      if character == '>': return some(at + 1)
      if character != '-':
        state = StateComment.Text
        continue
      state = StateComment.EndDash
    inc at
  none(int)



#[ Prescan ]#

func isPrefixed(bytes: string, at: int, prefix: string): bool =
  ## Test bytes from `at` open with lowercase `prefix`, ASCII letters of bytes lowered first.
  if at + prefix.len > bytes.len: return false
  for k in 0..<prefix.len:
    if bytes[at+k].toLowerAscii != prefix[k]: return false
  true


func readAttributeReference(bytes: string, at: var int): Option[(string, string)] =
  ## Read attribute from `at` as HTML 13.2.3.2 gets attribute, steps 1 to 12.
  ##   Uppercase ASCII lowered in name and value.
  ##   `none` where `>` ends tag first, or where bytes run out, `at` then past `bytes`.
  var (name, value) = ("", "")

  # Pass spaces and `/`; `>` ends tag with no attribute (steps 1 and 2).
  while at < bytes.len and bytes[at] in CHARACTERS_SPACE + {'/'}: inc at
  if at >= bytes.len or bytes[at] == '>': return none((string, string))

  # Read name to `=` after its first byte, or to space, `/` or `>` (steps 3 to 5).
  while at < bytes.len and not (bytes[at] == '=' and name.len > 0) and
      bytes[at] notin CHARACTERS_SPACE + {'/', '>'}:
    name.add bytes[at].toLowerAscii
    inc at
  if at >= bytes.len: return none((string, string))
  if bytes[at] in {'/', '>'}: return some((name, ""))
  if bytes[at] in CHARACTERS_SPACE:
    while at < bytes.len and bytes[at] in CHARACTERS_SPACE: inc at  # Spaces, step 6.
    if at >= bytes.len: return none((string, string))
    if bytes[at] != '=': return some((name, ""))  # Step 7.
  inc at  # Past `=`, step 4 or 8.

  # Read value: quoted to its own quote, else to space or `>` (steps 9 to 12).
  while at < bytes.len and bytes[at] in CHARACTERS_SPACE: inc at
  if at >= bytes.len: return none((string, string))
  if bytes[at] == '>': return some((name, ""))
  if bytes[at] in {'"', '\''}:
    let quote = bytes[at]
    inc at
    while at < bytes.len and bytes[at] != quote:
      value.add bytes[at].toLowerAscii
      inc at
    if at >= bytes.len: return none((string, string))
    inc at
    return some((name, value))
  while at < bytes.len and bytes[at] notin CHARACTERS_SPACE + {'>'}:
    value.add bytes[at].toLowerAscii
    inc at
  if at >= bytes.len: return none((string, string))
  some((name, value))


func readLabelReference(text: string): string =
  ## Read label from value of `content` as extracting character encoding from meta element does.
  ##   HTML 2.5.3, steps 1 to 6.
  ##   Empty where none, as getting encoding fails for empty label alone among labels drawn.
  var at = 0
  while true:
    let found = text.find("charset", at)
    if found < 0: return ""
    at = found + "charset".len
    while at < text.len and text[at] in CHARACTERS_SPACE: inc at
    if at < text.len and text[at] == '=': break
  inc at
  while at < text.len and text[at] in CHARACTERS_SPACE: inc at
  if at >= text.len: return ""
  if text[at] in {'"', '\''}:
    let close = text.find(text[at], at + 1)
    if close < 0: return ""
    return text[at+1..<close].strip(chars = CHARACTERS_SPACE)
  var finish = at
  while finish < text.len and text[finish] notin CHARACTERS_SPACE + {';'}: inc finish
  text[at..<finish]


func prescanReference(bytes: string): tuple[label: string, is_pragma: bool] =
  ## Run prescan of first `BYTES_PRESCAN_MAX` bytes as HTML 13.2.3.2 does, steps 1, 3 and 4.
  ##   Label meta names, and whether `content` named it under pragma.
  ##   Empty where none does, or where bytes run out first.
  ##   Getting encoding strips spaces and fails for empty label alone.
  ##   That holds since every label drawn is one of WHATWG Encoding Standard.
  ##   No UTF-16 declaration (step 2) and no XML encoding read, as library reads neither.
  let head = bytes[0..<min(bytes.len, BYTES_PRESCAN_MAX)]
  var at = 0
  while at < head.len:
    if head.isPrefixed(at, "<!--"):  # Comment: to `>` after two dashes, `<!--` holding them too.
      at += 2
      while at + 2 < head.len and not head.isPrefixed(at, "-->"): inc at
      if at + 2 >= head.len: return ("", false)
      at += 2
    elif head.isPrefixed(at, "<meta") and at + 5 < head.len and
        head[at+5] in CHARACTERS_SPACE + {'/'}:  # Meta, steps 1 to 16 of its branch.
      at += 5
      var
        names: seq[string]
        charset = none(string)  # Empty label stands for failure, distinct from none (step 5).
        is_pragma_needed = none(bool)  # Need pragma of HTML.
        found_pragma = false  # Got pragma of HTML.
      while true:
        let attribute = head.readAttributeReference(at)
        if attribute.isNone:
          if at >= head.len: return ("", false)
          break
        let (name, value) = attribute.get
        if name in names: continue
        names.add name
        if name == "http-equiv" and value == "content-type": found_pragma = true
        elif name == "content" and charset.isNone and value.readLabelReference.len > 0:
          (charset, is_pragma_needed) = (some(value.readLabelReference), some(true))
        elif name == "charset":
          (charset, is_pragma_needed) =
            (some(value.strip(chars = CHARACTERS_SPACE)), some(false))
      if is_pragma_needed.isSome and (found_pragma or not is_pragma_needed.get) and
          charset.get.len > 0:
        let label =
          if charset.get in LABELS_GROUP_SIXTEEN: "utf-8"
          elif charset.get == "x-user-defined": "windows-1252"
          else: charset.get
        return (label, is_pragma_needed.get)
    elif head.isPrefixed(at, "<") and at + 1 < head.len and (head[at+1] in strutils.Letters or
        (head[at+1] == '/' and at + 2 < head.len and head[at+2] in strutils.Letters)):  # Tag.
      while at < head.len and head[at] notin CHARACTERS_SPACE + {'>'}: inc at
      while head.readAttributeReference(at).isSome: discard
      if at >= head.len: return ("", false)
    elif head.isPrefixed(at, "<!") or head.isPrefixed(at, "</") or head.isPrefixed(at, "<?"):
      at = head.find('>', at + 1)
      if at < 0: return ("", false)
    inc at  # Next byte, step 4.
  ("", false)



#[ Replies ]#

func bodyAnswer(service: Service): string =
  ## Render body of reply answering `ciska`, as wire format of service documents it.
  let answer = toAnswer(["ciska"])
  if service == Service.Claude: toMessage(%*[{"type": "text", "text": answer}]).body
  else: toCompletion(%*{"finish_reason": "stop", "message": {"content": answer}}).body


func envelopeServer(service: Service): string =
  ## Render envelope of server error, as wire format of service documents it.
  if service == Service.Claude:
    $ %*{"type": "error", "error": {"type": "api_error", "message": "Internal error"}}
  else:
    $ %*{"error": {"code": 500, "message": "Internal error", "metadata": {
      "error_type": "server"}}}


func bodiesError(): array[3, string] =
  ## List bodies naming error: envelope of each wire format, and choice ending in error.
  [
    envelopeServer(Service.Claude),
    $ %*{"error": {"code": 502, "message": "Provider down", "metadata": {
        "error_type": "provider_unavailable"}}},
    toCompletion(
      %*{"finish_reason": "error", "message": {"content": "partial"},
          "error": {"code": 502, "message": "Provider disconnected mid-stream"}},
    ).body,
  ]


func rowsMessages(): seq[(Reply, (Failure, string))] =
  ## List reply table of Messages API.
  ##   Each reply with first failure and detail it reads as under `claude`.
  ##   So every failure reply alone can name is reached, tag of answer included.
  let answer = bodyAnswer(Service.Claude)
  @[
    (Reply(status: 200, body: answer, is_cut: true),
        (Failure.Malformed, "reply over 1048576 bytes")),
    (Reply(status: 200, content_encoding: "gzip", body: answer),
        (Failure.Malformed, "content encoding gzip")),
    (Reply(status: 302, location: "https://example.org/v1"),
        (Failure.Status, "302 to https://example.org/v1")),
    (Reply(status: 200, body: "[]"), (Failure.Malformed, "reply is no JSON object")),
    (Reply(status: 200, body: "<html>"), (Failure.Malformed, "reply is no JSON object")),
    (Reply(status: 200, body: "[".repeat(COUNT_NESTED)),
        (Failure.Malformed, "reply is no JSON object")),
    (toReply(%*{"type": "error", "error": {"type": "overloaded_error",
        "message": "Overloaded"}}, 529), (Failure.Status, "529 overloaded_error: Overloaded")),
    (Reply(status: 413, body: "<html>Request Entity Too Large</html>"), (Failure.Status, "413")),
    (toReply(%*{"content": [], "stop_reason": "refusal", "stop_details": nil}),
        (Failure.Declined, "none")),
    (toReply(%*{"content": [], "stop_reason": "refusal", "stop_details": {"type": "refusal",
        "category": "cyber", "recommended_model": "claude-opus-4-8"}}),
        (Failure.Declined, "cyber, recommended model claude-opus-4-8")),
    (toReply(%*{"content": [], "stop_reason": "refusal", "stop_details": {"type": "refusal",
        "category": "bio", "recommended_model": nil}}), (Failure.Declined, "bio")),
    (toReply(%*{"content": [], "stop_reason": "max_tokens"}),
        (Failure.Truncated, "max_tokens")),
    (toReply(%*{"content": [], "stop_reason": "model_context_window_exceeded"}),
        (Failure.Truncated, "model_context_window_exceeded")),
    (toReply(%*{"content": [], "stop_reason": "tool_use"}),
        (Failure.Malformed, "stop reason tool_use")),
    (toReply(%*{"content": [], "stop_reason": "pause_turn"}),
        (Failure.Malformed, "stop reason pause_turn")),
    (toReply(%*{"content": [], "stop_reason": "stop_sequence"}),
        (Failure.Malformed, "stop reason stop_sequence")),
    (toReply(%*{"content": [], "stop_reason": "unforeseen"}),
        (Failure.Malformed, "stop reason unforeseen")),
    (toReply(%*{"content": []}), (Failure.Malformed, "stop reason absent")),
    (toMessage(%*[{"type": "thinking", "thinking": "", "signature": "x"}]),
        (Failure.Malformed, "no text block")),
    (toMessage(%*[{"type": "text", "text": "I cannot help."}]),
        (Failure.Malformed, "answer is no JSON object: I cannot help.")),
    (toMessage(%*[{"type": "text", "text": toAnswer(["datna"])}]), (Failure.Word, "datna")),
    (toMessage(%*[{"type": "text", "text": toAnswer(["ciska", "ciska"])}]),
        (Failure.Duplicate, "ciska")),
    (toMessage(%*[{"type": "text", "text": toAnswerItems(["7"])}]), (Failure.Malformed, "7")),
  ]


func rowsRefusal(): seq[(Reply, string)] =
  ## List refusal of every composition of `stop_details`, each field absent, null or given, with
  ##     detail each reads as.
  ##   Category, then recommended model, then explanation.
  let fields = [
    ("category", "bio"), ("recommended_model", "claude-opus-4-8"),
    ("explanation", "This request was declined because it could enable biological harm."),
  ]
  for category in [none(JsonNode), some(newJNull()), some(%fields[0][1])]:
    for model in [none(JsonNode), some(newJNull()), some(%fields[1][1])]:
      for explanation in [none(JsonNode), some(newJNull()), some(%fields[2][1])]:
        let details = %*{"type": "refusal"}
        for (key, field) in [(fields[0][0], category), (fields[1][0], model),
            (fields[2][0], explanation)]:
          if field.isSome: details[key] = field.get
        let
          reply = toReply(%*{"content": [], "stop_reason": "refusal", "stop_details": details})
          detail =
              (if category.textField.len > 0: category.textField else: "none") &
              (if model.textField.len > 0: ", recommended model " & model.textField else: "") &
              (if explanation.textField.len > 0: ": " & explanation.textField else: "")
        result.add (reply, detail)


func rowsCompletion(): seq[(Reply, (Failure, string))] =
  ## List reply table of chat completion.
  ##   Each reply with first failure and detail it reads as under either chat format.
  ##   So every failure reply alone can name is reached, tag of answer included.
  @[
    (Reply(status: 200, body: "{}", is_cut: true),
        (Failure.Malformed, "reply over 1048576 bytes")),
    (Reply(status: 200, content_encoding: "br", body: "{}"),
        (Failure.Malformed, "content encoding br")),
    (Reply(status: 307, location: "/v1"), (Failure.Status, "307 to /v1")),
    (Reply(status: 200, body: "\"text\""), (Failure.Malformed, "reply is no JSON object")),
    (toReply(%*{"error": {"code": 403, "message": "Flagged", "metadata": {
        "error_type": "refusal"}}}, 403), (Failure.Declined, "Flagged")),
    (toReply(%*{"error": {"code": 403, "message": "Flagged", "metadata": {
        "error_type": "content_policy_violation"}}}, 403), (Failure.Declined, "Flagged")),
    (toReply(%*{"error": {"code": 429, "message": "Rate limit exceeded", "metadata": {
        "error_type": "rate_limit_exceeded"}}}, 429),
        (Failure.Status, "429 rate_limit_exceeded: Rate limit exceeded")),
    (Reply(status: 502, body: "Bad Gateway"), (Failure.Status, "502")),
    (toReply(%*{"id": "gen-suite", "error": {"code": 502, "message": "Provider down",
        "metadata": {"error_type": "provider_unavailable"}}}),
        (Failure.Status, "502 provider_unavailable: Provider down")),
    (toReply(%*{"id": "gen-suite", "error": {"code": 403, "message": "Declined",
        "metadata": {"error_type": "refusal"}}}), (Failure.Declined, "Declined")),
    (toReply(%*{"id": "gen-suite"}), (Failure.Malformed, "no choice")),
    (toReply(%*{"choices": []}), (Failure.Malformed, "no choice")),
    (toCompletion(%*{"finish_reason": "error", "message": {"content": "partial"},
        "error": {"code": 502, "message": "Provider disconnected mid-stream"}}),
        (Failure.Status, "502: Provider disconnected mid-stream")),
    (toCompletion(%*{"finish_reason": "error", "message": {"content": "partial"}}),
        (Failure.Status, "200: ")),
    (toCompletion(%*{"finish_reason": "content_filter", "message": {"content": nil,
        "refusal": "I cannot help."}}), (Failure.Declined, "I cannot help.")),
    (toCompletion(%*{"finish_reason": "content_filter", "message": {"content": nil,
        "refusal": nil}}), (Failure.Declined, "content_filter")),
    (toCompletion(%*{"finish_reason": "length", "message": {"content": ""}}),
        (Failure.Truncated, "length")),
    (toCompletion(%*{"finish_reason": "tool_calls", "message": {"content": nil}}),
        (Failure.Malformed, "finish reason tool_calls")),
    (toCompletion(%*{"finish_reason": nil, "message": {"content": "x"}}),
        (Failure.Malformed, "finish reason absent")),
    (toCompletion(%*{"finish_reason": "unforeseen", "message": {"content": "x"}}),
        (Failure.Malformed, "finish reason unforeseen")),
    (toCompletion(%*{"finish_reason": "stop", "message": {"content": nil}}),
        (Failure.Malformed, "content is no string")),
    (toCompletion(%*{"finish_reason": "stop", "message": {"content": [{"type": "text",
        "text": "x"}]}}), (Failure.Malformed, "content is no string")),
    (toCompletion(%*{"finish_reason": "stop", "message": {"content": toAnswer(["datna"])}}),
        (Failure.Word, "datna")),
    (toCompletion(%*{"finish_reason": "stop", "message": {"content": toAnswer(["ciska",
        "Ciska"])}}), (Failure.Duplicate, "Ciska")),
    (toCompletion(%*{"finish_reason": "stop", "message": {"content": toAnswerItems(
        ["{\"gloss\":\"x\"}"])}}), (Failure.Malformed, "{\"gloss\":\"x\"}")),
  ]


func rowsEnvelope(service: Service): seq[(Reply, string)] =
  ## List error envelope of wire format of service, with detail each reads as.
  ##   Client and server errors both formats document, type and message each present or absent.
  ##   Chat formats serve each by status, then inside 2xx by code.
  for status in [400, 401, 429, 500, 529]:
    for (kind, message) in [("", ""), ("", "Overloaded"), ("x_error", ""),
        ("x_error", "Overloaded")]:
      let detail = $status & (if kind.len > 0: " " & kind else: "") & ": " & message
      if service == Service.Claude:
        let error = %*{"message": message}
        if kind.len > 0: error["type"] = %kind
        result.add (toReply(%*{"type": "error", "error": error}, status), detail)
        continue
      let error = %*{"code": status, "message": message}
      if kind.len > 0: error["metadata"] = %*{"error_type": kind}
      for status_served in [status, 200]:
        result.add (toReply(%*{"error": error}, status_served), detail)


func repliesFields(): seq[Reply] =
  ## List reply of every combination of fields answer law reads, each answering `ciska`.
  ##   Status at each bound of 2xx, coding absent, identity or other, body whole or cut.
  ##   Stop reason of Messages API, each one documented, other or absent.
  ##   Error of chat completion absent, object or other kind, choices absent, empty or first one
  ##       no object.
  ##   First choice holding error, refusal and finish reason, each in every kind reader tells apart.
  let answer = toAnswer(["ciska"])
  var bodies: seq[string]

  # Write body of Messages API ending at each stop reason.
  for reason in ["end_turn", "max_tokens", "model_context_window_exceeded", "refusal",
      "pause_turn", "stop_sequence", "tool_use", "unforeseen", ""]:
    let body = %*{"content": [{"type": "text", "text": answer}]}
    if reason.len > 0: body["stop_reason"] = %reason
    bodies.add $body

  # Write chat completion under each error, with each value of `choices`.
  let errors = [none(JsonNode), some(%*{"code": 502, "message": "Provider down"}), some(%"down")]
  for error in errors:
    var values_choices = @[none(JsonNode), some(newJArray()), some(%*["choice"])]
    for error_choice in errors:
      for refusal in [none(JsonNode), some(newJNull()), some(%""), some(%"I cannot help.")]:
        for reason in ["stop", "length", "content_filter", "error", "tool_calls", ""]:
          let choice = %*{"message": {"content": answer}}
          if error_choice.isSome: choice["error"] = error_choice.get
          if refusal.isSome: choice["message"]["refusal"] = refusal.get
          if reason.len > 0: choice["finish_reason"] = %reason
          values_choices.add some(%*[choice])
    for value in values_choices:
      let body = newJObject()
      if error.isSome: body["error"] = error.get
      if value.isSome: body["choices"] = value.get
      bodies.add $body

  # Serve each body under each status, coding and cut.
  for status in [199, 200, 299, 300]:
    for coding in ["", "identity", "gzip"]:
      for is_cut in [false, true]:
        for body in bodies:
          result.add Reply(status: status, content_encoding: coding, body: body, is_cut: is_cut)


func repliesKnown(): seq[Reply] =
  ## List every reply suite reads through `readReply` but random ones.
  ##   Rows of each table, refusals, envelopes, bodies of error and of no answer at every status.
  ##   Captures, worked examples, answer under each coding.
  ##   Every combination of fields answer law reads (`repliesFields`).
  ##   Reply built for one check alone stays in its test: each is of kind corpus holds.
  for (reply, _) in rowsMessages(): result.add reply
  for (reply, _) in rowsRefusal(): result.add reply
  for (reply, _) in rowsCompletion(): result.add reply
  for service in Service:
    for (reply, _) in rowsEnvelope(service): result.add reply
    for coding in "identity".casings & @CODINGS_OTHER:
      result.add Reply(status: 200, content_encoding: coding, body: bodyAnswer(service))
  for status in 100..599:
    for body in @(bodiesError()) & @[envelopeServer(Service.Chat), "", BODY_GATEWAY]:
      result.add Reply(status: status, body: body)
  result.add Reply(status: 401, content_type: "application/json", body: CAPTURE_MESSAGES)
  result.add Reply(status: 401, body: CAPTURE_CHAT)
  for example in EXAMPLES:
    for service in [Service.Claude, Service.OpenRouter]:
      result.add example.toExchanges(service)[^1].reply
    result.add toReplyChat(example.answer, MODEL_SUITE)
  result.add repliesFields()



#[ Pools ]#

proc poolGismu(): seq[seq[string]] =
  ## Draw `SAMPLES_GISMU` lists of distinct gismu into pool allocated once.
  ##   One to `COUNT_TAGS_MAX` gismu of list, each drawn again where list holds it; caller seeds
  ##       first.
  result = newSeqOfCap[seq[string]](SAMPLES_GISMU)
  for _ in 1..SAMPLES_GISMU:
    var words: seq[string]
    for _ in 1..rand(1..COUNT_TAGS_MAX):
      var word = $WORDS_GISMU.sample
      while word in words: word = $WORDS_GISMU.sample
      words.add word
    result.add words


proc poolLujvo(): seq[(seq[Word], string)] =
  ## Draw `SAMPLES_GIVEN` lujvo of each count of words, one to `COUNT_WORDS_GIVEN_MAX`, into pool
  ##     allocated once.
  ##   CVC rafsi of random gismu before head, head random gismu whole, joined as 4.11 joins them.
  ##   Gismu alone for one word; caller seeds first.
  result = newSeqOfCap[(seq[Word], string)](SAMPLES_GIVEN * COUNT_WORDS_GIVEN_MAX)
  for count in 1..COUNT_WORDS_GIVEN_MAX:
    for _ in 1..SAMPLES_GIVEN:
      var
        words: seq[Word]
        rafsi: seq[string]
      for _ in 1..<count:
        let (w, one) = RAFSI_CVC.sample
        words.add w
        rafsi.add one
      let head = WORDS_GISMU.sample
      words.add head
      result.add (words, if count == 1: $head else: joinRafsi(rafsi & @[$head]))


proc poolHyphened(): seq[string] =
  ## Draw `SAMPLES_HYPHENED` words into pool allocated once.
  ##   CVC rafsi joined with no hyphen, while room stays for one more and final.
  ##     Each after first opening with consonant one before closes, so 4.11 step 4b puts `y` at
  ##         every joint.
  ##   Then final of `RAFSI_FINAL` filling cap, opening with that consonant too where one fits;
  ##       caller seeds first.
  result = newSeqOfCap[string](SAMPLES_HYPHENED)
  for _ in 1..SAMPLES_HYPHENED:
    var word = RAFSI_CVC.sample[1]
    while word.len + 3 + 4 <= BYTES_ELEMENT_MAX:  # CVC rafsi, then final of up to four letters
      let next = RAFSI_CVC.filterIt(it[1][0] == word[^1])
      if next.len == 0: break
      word.add next.sample[1]
    let
      fitting = RAFSI_FINAL.filterIt(word.len + it.len <= BYTES_ELEMENT_MAX)
      doubled = fitting.filterIt(it[0] == word[^1])
    word.add (if doubled.len > 0: doubled else: fitting).sample
    result.add word


proc metaRandom(): string =
  ## Draw meta of one to four attributes in random order, names repeating among them.
  ##   Names and labels in random case, values quoted, single-quoted or bare.
  ##   `SPACES_ASCII` around `=`, space after each, so bare value never meets `/` of `/>`.
  ##   Empty value always quoted.
  result = "<meta".caseRandom & [" ", "\t", "\n", "/"].sample
  for _ in 1..rand(1..4):
    let
      (name, value) =
        case rand(3)
        of 0: ("charset", LABELS_PRESCAN.sample.caseRandom)
        of 1: ("content", CONTENTS_META.sample.replace("@", LABELS_PRESCAN[1 .. ^1].sample))
        of 2: ("http-equiv", PRAGMAS_META.sample)
        else: (["name", "property"].sample, ["description", "viewport"].sample)
      quote = if value.len == 0: ["\"", "'"].sample else: ["\"", "'", ""].sample
    result.add name.caseRandom & SPACES_ASCII.sample & "=" & SPACES_ASCII.sample & quote & value &
        quote & [" ", "\t", "\n"].sample
  result.add [">", "/>"].sample


proc headRandom(): string =
  ## Draw head of markup: one to six pieces.
  ##   Each meta, meta in comment, meta after comment that closes at once or at `--!>`.
  ##   Meta in attribute of other element, other markup, or spaces putting what follows near or
  ##       past `BYTES_PRESCAN_MAX`.
  for _ in 1..rand(1..6):
    result.add (
      case rand(9)
      of 0..3: metaRandom()
      of 4: "<!--" & metaRandom() & "-->"
      of 5: ["<!-->", "<!--->", "<!-- x --!>"].sample & metaRandom()
      of 6: "<div title=\"" & metaRandom() & "\">"
      of 7: PIECES_HEAD.sample
      else: " ".repeat(rand(0..BYTES_PRESCAN_MAX))
    )


proc poolHeads(): seq[string] =
  ## Draw `SAMPLES_PRESCAN` heads of markup into pool allocated once; caller seeds first.
  result = newSeqOfCap[string](SAMPLES_PRESCAN)
  for _ in 1..SAMPLES_PRESCAN: result.add headRandom()


proc poolPassages(): seq[Passage] =
  ## Draw `SAMPLES_PASSAGE` passages into pool allocated once.
  ##   From fragments of `FRAGMENTS_PASSAGE`, with URL and page cut drawn too; caller seeds first.
  result = newSeqOfCap[Passage](SAMPLES_PASSAGE)
  for _ in 1..SAMPLES_PASSAGE:
    var text = ""
    for _ in 1..rand(0..24): text.add FRAGMENTS_PASSAGE.sample
    result.add toPassage(text, URLS_PASSAGE.sample, is_page_cut = rand(3) == 0)


proc bytesRandom(bytes_max: int): string =
  ## Draw byte string of at most `bytes_max` bytes.
  ##   Fragments of `FRAGMENTS_BYTES`, one draw in four any single byte instead.
  ##   Last fragment may be cut.
  let target = rand(0..bytes_max)
  while result.len < target:
    if rand(3) == 0: result.add chr(rand(255))
    else: result.add FRAGMENTS_BYTES.sample
  result.setLen(target)


proc poolBytes(): seq[string] =
  ## Draw `SAMPLES_BYTES` byte strings into pool allocated once; caller seeds first.
  result = newSeqOfCap[string](SAMPLES_BYTES)
  for _ in 1..SAMPLES_BYTES: result.add bytesRandom(BYTES_SAMPLE_MAX)


proc poolPrintable(): seq[(string, int)] =
  ## Draw `SAMPLES_BYTES` texts, each with cap of up to `RUNES_CAP_MAX` characters, into pool
  ##     allocated once.
  ##   Words, spaces, `…`, ill-formed bytes, and every code point report escapes; caller seeds
  ##       first.
  var fragments = @[
    "word", " ", "  ", "\t", "\u2026", "\u65E5\u672C", "\u{1F600}", "\\u{1}", "\xFF", "\xE2\x82",
  ]
  for code in 0x00..0x9F:
    if code.isEscaped: fragments.add code.encode
  for code in MARKS_BIDIRECTIONAL: fragments.add code.encode
  result = newSeqOfCap[(string, int)](SAMPLES_BYTES)
  for _ in 1..SAMPLES_BYTES:
    var text = ""
    for _ in 1..rand(0..RUNES_CAP_MAX): text.add fragments.sample
    result.add (text, rand(0..RUNES_CAP_MAX))


proc jsonRandom(depth: int): JsonNode =
  ## Draw JSON value of at most `depth` levels, keys and strings of both wire formats.
  ##   So reader meets every field it reads holding every kind.
  case rand(if depth > 0: 7 else: 4)
  of 0: result = newJNull()
  of 1: result = newJBool(rand(1) == 0)
  of 2: result = newJInt(rand(-1..1000))
  of 3: result = newJFloat(rand(2.0))
  of 4: result = newJString(STRINGS_WIRE.sample)
  of 5, 6:
    result = newJObject()
    for _ in 1..rand(0..4): result[KEYS_WIRE.sample] = jsonRandom(depth - 1)
  else:
    result = newJArray()
    for _ in 1..rand(0..3): result.add jsonRandom(depth - 1)


proc answerRandom(): string =
  ## Draw answer of schema: zero to eight tags, or one time in ten past `COUNT_TAGS_MAX`.
  ##   Gismu of list alone half time, else words of `WORDS_ANSWER`.
  ##   With one tag in ten no object and one gismu in ten no string.
  ##   Gloss of any kind one time in four.
  let
    tags = newJArray()
    is_gismu = rand(1) == 0
    count = if rand(9) == 0: rand(COUNT_TAGS_MAX + 1 .. COUNT_TAGS_MAX + 8) else: rand(0..8)
  for _ in 1..count:
    if rand(9) == 0:
      tags.add jsonRandom(1)
      continue
    let gismu =
      if is_gismu: newJString($WORDS_GISMU.sample)
      elif rand(9) == 0: newJInt(rand(9))
      else: newJString(WORDS_ANSWER.sample)
    tags.add %*{"gismu": gismu, "gloss": (if rand(3) == 0: jsonRandom(1) else: %GLOSS_SUITE),
        "confidence": (if rand(3) == 0: jsonRandom(1) else: %rand(-5..105))}
  $ %*{"tags": tags}


proc replyRandom(): Reply =
  ## Draw reply.
  ##   Bytes, JSON of wire vocabulary, or envelope of either format around answer or around
  ##       random fields.
  ##   Status 200 three times in four, else any of 0 to 999.
  ##   Encoding, cut and location drawn too.
  let body =
    case rand(9)
    of 0: bytesRandom(200)
    of 1: $jsonRandom(4)
    of 2..4: toMessage(%*[{"type": "text", "text": answerRandom()}]).body
    of 5..7:
      toCompletion(%*{"finish_reason": "stop", "message": {"content": answerRandom()}}).body
    of 8:
      $ %*{"content": jsonRandom(2), "stop_reason": STRINGS_WIRE.sample,
          "stop_details": jsonRandom(2)}
    else: $ %*{"choices": [jsonRandom(3)], "error": jsonRandom(1)}
  Reply(
    status: if rand(3) > 0: 200 else: rand(0..999),
    content_encoding: ["", "", "", "identity", "gzip"].sample,
    location: ["", "https://example.org/moved"].sample,
    body: body,
    is_cut: rand(49) == 0,
  )


proc poolReplies(): seq[Reply] =
  ## Draw `SAMPLES_REPLY` replies into pool allocated once; caller seeds first.
  result = newSeqOfCap[Reply](SAMPLES_REPLY)
  for _ in 1..SAMPLES_REPLY: result.add replyRandom()


iterator served[T](pool: seq[T]): lent T =
  ## Serve each sample of pool in order, with no copy.
  for i in 0..<pool.len: yield pool[i]



suite "Chapter 4":
  test "Section 4.4":
    check PATTERN_GISMU == PATTERN_GISMU_SUITE  # five letters, `LETTERS` less `y` and apostrophe
    check WORDS_GISMU.len == COUNT_GISMU  # every gismu of list
    for w in WORDS_GISMU:  # 1342 gismu, exhaustive
      check ($w).isMatched(PATTERN_GISMU_SUITE)  # 4.4, gismu is CVC/CV or CCVCV



suite "Internal: Answer":
  test "each gismu of list alone suggests itself":
    check WORDS_GISMU.len == COUNT_GISMU  # every gismu of list
    for w in WORDS_GISMU:  # 1342 gismu, exhaustive
      check readAnswer(toAnswer([$w]), MODEL_SUITE).keptRead == @[$w]  # listed gismu is own tag
    let answer = readAnswer(toAnswer(["ciska"], "writing"), MODEL_SUITE)
    check answer.verdicts[0].is_kept and
        answer.verdicts[0].gloss == "writing"  # gloss as model gave it
    check answer.keptRead == @["ciska"] and answer.model == MODEL_SUITE  # model reply names


  test "word is folded as reader folds it: case, commas, spaces at ends":
    for text in ["Ciska", "CISKA", "ci,ska", ",ciska,", " ciska ", "\tciska\n", "Ci,Ska "]:
      check readAnswer(toAnswer([text]), MODEL_SUITE).keptRead ==
          @["ciska"]  # folding of `tags.nim`, project choice
    let folded = readAnswer(toAnswer(["Se", "CI,SKA"]), MODEL_SUITE)
    check folded.refusalsRead == @[(some(1), Failure.Word, "Se")]  # cmavo folds too, no gismu
    check folded.verdicts[0].explain == "Element 1 should be one gismu of list; " &
        "got `Se`."  # folds to listed cmavo; no reader reason
    check folded.keptRead == @["ciska"]  # gismu after it folds and stays


  test "several gismu are kept in order of answer, each with its gloss":
    randomize(0)
    let pool = poolGismu()
    for words in served(pool):  # `SAMPLES_GISMU` lists of 1 to 32 distinct gismu, seeded
      let answer = readAnswer(words.toAnswer, MODEL_SUITE)
      check answer.keptRead == words  # every gismu kept, in order of answer
      check answer.verdicts.allIt(it.is_kept and it.gloss == GLOSS_SUITE)  # each glossed
      check answer.count_cut == 0  # within cap, none cut
    let glossed = readAnswer(
      $ %*{"tags": [{"gismu": "cukta", "gloss": "book"},
          {"gismu": "ractu", "gloss": "rabbit"}]},
      MODEL_SUITE
    )
    check glossed.verdicts.mapIt(it.gloss) == @["book", "rabbit"]  # gloss of each tag own


  test "tag that is no gismu of list is dropped alone, named by position, and rest kept":
    for (item, failure, detail) in TAGS_DROPPED:  # 6 kinds of tag that is no gismu, exhaustive
      for at in 0..GISMU_KEPT.len:  # each position among gismu kept, exhaustive
        var items = GISMU_KEPT.mapIt("{\"gismu\":\"" & it & "\",\"gloss\":\"g\"}")
        items.insert(item, at)
        let
          answer = readAnswer(items.toAnswerItems, MODEL_SUITE)
          heading = "Element " & $(at + 1)
          is_refused = failure == Failure.Word and not detail.readTag.is_tag and
              detail.word.isNone  # Reader refuses word, and list holds no such cmavo.
          explained =
            if failure == Failure.Malformed:
              heading & " should be object holding string `gismu`; got `" & detail & "`."
            elif is_refused: heading & " should be one gismu of list. " & detail.readTag.explain
            else: heading & " should be one gismu of list; got `" & detail & "`."
        check answer.keptRead == @GISMU_KEPT  # rest kept, in order
        check answer.refusalsRead == @[(some(at + 1), failure, detail)]  # dropped, at position
        check answer.verdicts[at].explain == explained  # named by position, with reason
        check answer.verdicts.gismu.mapIt($it) == @GISMU_KEPT  # printed: rest alone
    for at in 1..GISMU_KEPT.len:  # each position after gismu it repeats, exhaustive
      var words = @GISMU_KEPT
      words.insert(GISMU_KEPT[0].toUpperAscii, at)  # Folded, so equal once read.
      let answer = readAnswer(words.toAnswer, MODEL_SUITE)
      check answer.keptRead == @GISMU_KEPT  # first kept, repeat dropped
      check answer.refusalsRead == @[(some(at + 1), Failure.Duplicate,
          GISMU_KEPT[0].toUpperAscii)]  # dropped as `Duplicate`, at its position
      check answer.verdicts[at].explain == "Element " & $(at + 1) & " should name gismu no " &
          "earlier tag kept; got `" & GISMU_KEPT[0].toUpperAscii & "`."  # named as answered


  test "every cmavo of list is dropped as no gismu of list, gismu around it kept":
    check WORDS_CMAVO.len == COUNT_CMAVO  # every cmavo of list carrying rafsi
    for w in WORDS_CMAVO:  # 94 cmavo, exhaustive
      let answer = readAnswer(toAnswer(["cukta", $w, "ractu"]), MODEL_SUITE)
      check answer.keptRead == @["cukta", "ractu"]  # gismu around cmavo kept
      check answer.refusalsRead == @[(some(2), Failure.Word, $w)]  # cmavo dropped at position
      check answer.verdicts[1].explain ==
          "Element 2 should be one gismu of list; got `" & $w & "`."  # listed, yet no gismu


  test "every tag refused gives no gismu, and names each refusal in order":
    var count_sequences = 0
    for length in 1..3:  # one to three tags
      var total = 1
      for _ in 1..length: total *= TAGS_DROPPED.len
      for code in 0..<total:  # every sequence of kinds of `TAGS_DROPPED`, exhaustive
        var (rest, kinds) = (code, newSeq[int]())
        for _ in 1..length:
          kinds.add rest mod TAGS_DROPPED.len
          rest = rest div TAGS_DROPPED.len
        let
          answer = readAnswer(kinds.mapIt(TAGS_DROPPED[it].item).toAnswerItems, MODEL_SUITE)
          expected = toSeq(0..<length).mapIt(
              (some(it + 1), TAGS_DROPPED[kinds[it]].failure, TAGS_DROPPED[kinds[it]].detail))
        check answer.keptRead.len == 0  # no gismu kept
        check answer.verdicts.gismu.len == 0  # nothing to print, so run exits 1
        check answer.refusalsRead == expected  # each refusal, in order, none `Duplicate`
        inc count_sequences
    check count_sequences == 258  # 6 + 36 + 216 sequences of kinds


  test "unlisted word, letter outside lists, word of no shape and long element give Word":
    for element in ["datna", "cihska", "lo", "qwzx", "zbadoi", "ciska+se", "two words", ""]:
      let answer = readAnswer(toAnswer([element, "ciska"]), MODEL_SUITE)
      check answer.failureRead == some((Failure.Word, element))  # element named as given
      check answer.verdicts[0].explain == "Element 1 should be one gismu of list. " &
          element.readTag.explain  # reason of reader, worded once in `commands.nim`
    let (edge, long) = ("a".repeat(BYTES_ELEMENT_MAX), "a".repeat(BYTES_ELEMENT_MAX + 1))
    check readAnswer(toAnswer([edge]), MODEL_SUITE).verdicts[0].explain ==
        "Element 1 should be one gismu of list. " & edge.readTag.explain  # cap reaches reader
    let refused = readAnswer(toAnswer([long]), MODEL_SUITE)
    check refused.failureRead == some((Failure.Word, long))  # past cap, element named
    check refused.verdicts[0].explain == "Element 1 should hold at most 64 bytes; got `" & long &
        "`."  # reader never runs past cap


  test "explain judges and explains word as answered, never by detail that escapes change":
    let found = "\x01".repeat(13)  # case as found in suite review: 13 bytes judged past cap
    check readAnswer(toAnswer([found]), MODEL_SUITE).verdicts[0].explain ==
        "Element 1 should be one gismu of list. " &
        found.readTag.explain.toPrintableReference(high(int))  # judged by bytes as answered
    check readAnswer(toAnswer(["café"]), MODEL_SUITE).verdicts[0].explain == "Element 1 " &
        "should be one gismu of list. Tag should hold lojban letters alone; got `é` in " &
        "`café`."  # review finding logic-6, 2026-10-29: named byte `C3` alone
    check readAnswer(toAnswer(["ci\x01ska"]), MODEL_SUITE).verdicts[0].explain == "Element 1 " &
        "should be one gismu of list. Tag should hold lojban letters alone; got `\\u{1}` in " &
        "`ci\\u{1}ska`."  # review finding logic-6, 2026-10-29: named `\`, never answered
    for filler in FILLERS_WORD:  # 8 characters, one of each kind it names, not every character
      for count in 1 .. BYTES_ELEMENT_MAX + 1:  # each length to cap and past it, exhaustive
        let
          element = filler.repeat(count)
          answer = readAnswer(toAnswer([element]), MODEL_SUITE)
          detail = element.toPrintableReference(RUNES_SHOWN)
          explained =
            if element.len > BYTES_ELEMENT_MAX:
              "Element 1 should hold at most 64 bytes; got `" & detail & "`."
            else:
              "Element 1 should be one gismu of list. " &
                  element.readTag.explain.toPrintableReference(high(int))
        check answer.failureRead == some((Failure.Word, detail))  # word named, printable
        check answer.verdicts[0].explain == explained  # judged and explained as answered
        check answer.verdicts[0].explain.isPrintable  # whole characters, none report escapes


  test "reason of word within cap is kept whole, so explanation ends in its value":
    let found = "bab".repeat(20) & "ba'i"  # case as found: form 4.11 gives holds 84 letters
    check found.len == BYTES_ELEMENT_MAX  # at cap, so reader reads it
    let explained = readAnswer(toAnswer([found]), MODEL_SUITE).verdicts[0].explain
    check explained == "Element 1 should be one gismu of list. " &
        found.readTag.explain  # recheck claim regressions-src-1, 2026-10-29: ended in `…`
    check explained.endsWith("`.")  # IV.4, message ends in its value, never in cut
    randomize(0)
    let pool = poolHyphened()
    var count_long = 0
    for word in served(pool):  # `SAMPLES_HYPHENED` words, seeded
      let
        reason = word.readTag.explain.toPrintableReference(high(int))
        explained = readAnswer(toAnswer([word]), MODEL_SUITE).verdicts[0].explain
      check explained == "Element 1 should be one gismu of list. " &
          reason  # reason of reader kept whole, made printable
      check explained.endsWith("`.")  # IV.4, message ends in its value
      if reason != word.readTag.explain.toPrintableReference(RUNES_SHOWN): inc count_long
    check count_long >= FLOOR_REASON_LONG  # corpus reaches reasons display cap would cut


  test "count of tags: none is Malformed, first `COUNT_TAGS_MAX` read, rest counted unread":
    for count in 0 .. 2 * COUNT_TAGS_MAX:  # 0 to 64, exhaustive
      let
        words = WORDS_GISMU[0..<count].mapIt($it)
        listed = readAnswer(words.toAnswer, MODEL_SUITE)
        unlisted = readAnswer(newSeqWith(count, "datna").toAnswer, MODEL_SUITE)
        read = min(count, COUNT_TAGS_MAX)
      if count == 0:
        check listed.failureRead == some((Failure.Malformed, "answer holds empty tags"))  # none
        check unlisted.failureRead == listed.failureRead  # nothing to read
        continue
      check listed.keptRead == words[0..<read]  # first tags read, in order
      check listed.count_cut == count - read  # rest counted, never read
      check unlisted.refusalsRead ==
          toSeq(1..read).mapIt((some(it), Failure.Word, "datna"))  # each read, none past cap
      check unlisted.count_cut == listed.count_cut  # count read before any word


  test "gloss collapses its spaces and is made printable, as model is":
    for (raw, gloss) in [
      ("  picture \t book\n", "picture book"),
      ("a\x01b", "a\\u{1}b"),
      ("\u202Eevil", "\\u{202E}evil"),
      ("\u65E5\u672C \u8A9E", "\u65E5\u672C \u8A9E"),
      ("bad \xFF byte", "bad \uFFFD byte"),
      ("x".repeat(RUNES_SHOWN + 1), "x".repeat(RUNES_SHOWN) & "\u2026"),
    ]:
      let verdict = readAnswer(toAnswer(["ciska"], raw), MODEL_SUITE).verdicts[0]
      check verdict.is_kept and verdict.gloss == gloss  # collapsed, then printable
    for answer in ["{\"tags\":[{\"gismu\":\"ciska\"}]}",
        "{\"tags\":[{\"gismu\":\"ciska\",\"gloss\":7}]}"]:
      let verdict = readAnswer(answer, MODEL_SUITE).verdicts[0]
      check verdict.is_kept and verdict.gloss == ""  # gloss never changes tag
    let named = readAnswer(toAnswer(["ciska"]), "claude\x1B[2J")
    check named.keptRead == @["ciska"] and named.model == "claude\\u{1B}[2J"  # model printable
    randomize(0)
    let pool = poolPrintable()
    for (text, _) in served(pool):  # `SAMPLES_BYTES` texts, seeded
      let verdict = readAnswer(toAnswer(["ciska"], text), MODEL_SUITE).verdicts[0]
      check verdict.is_kept and verdict.gloss.isPrintable  # no control or mark
      check verdict.is_kept and verdict.gloss == verdict.gloss.strip and
          "  " notin verdict.gloss  # spaces collapsed


  test "confidence is whole percent from 1 to 99, and any other leaves gismu without one":

    func confidence(written: string): Option[int] =
      ## Read confidence of one tag that holds it as written in JSON; tag is kept each time.
      let verdict = readAnswer("{\"tags\":[{\"gismu\":\"ciska\",\"gloss\":\"g\"" & written & "}]}",
          MODEL_SUITE).verdicts[0]
      doAssert verdict.is_kept, "Confidence should never drop gismu; got `" & written & "`."
      verdict.confidence

    for percent in -5..105:  # each whole number, past both ends
      let read = confidence(",\"confidence\":" & $percent)
      check read == (if percent in 1..99: some(percent) else: none(int))  # 0 and 100 leave no error
      check confidence(",\"confidence\":" & $percent & ".0") == read  # same number, other spelling
    for percent in PERCENTS_SCHEMA:
      check confidence(",\"confidence\":" & $percent).isSome  # reader takes all schema allows
    for written in ["", ",\"confidence\":null", ",\"confidence\":\"80\"", ",\"confidence\":0.8",
        ",\"confidence\":79.5", ",\"confidence\":[80]", ",\"confidence\":{\"percent\":80}",
        ",\"confidence\":true", ",\"confidence\":1e99", ",\"confidence\":-1e99",
        ",\"confidence\":99999999999999999999"]:
      check confidence(written) == none(int)  # absent, other type, fraction, or past any percent


  test "each suggestion holds gismu, gloss and confidence of its own tag, in order of answer":
    let answer = readAnswer($ %*{"tags": [
      {"gismu": "cukta", "gloss": "book", "confidence": 40},
      {"gismu": "datna", "gloss": "none", "confidence": 90},
      {"gismu": "ractu", "gloss": "rabbit", "confidence": 75},
      {"gismu": "cukta", "gloss": "again", "confidence": 95},
      {"gismu": "nixli", "gloss": "girl"},
    ]}, MODEL_SUITE)
    check answer.verdicts.suggestions.mapIt(($it.gismu, it.gloss, it.confidence)) == @[
      ("cukta", "book", some(40)), ("ractu", "rabbit", some(75)), ("nixli", "girl", none(int)),
    ]  # dropped tags take their numbers along, and order stays, though 75 stands past 40
    check answer.verdicts.gismu == answer.verdicts.suggestions.mapIt(it.gismu)  # what tool prints
    let given = readTagGiven("datnyvreji").get
    check [given].suggestions.mapIt(($it.gismu, it.gloss, it.confidence)) ==
        @[("datni", "", none(int)), ("vreji", "", none(int))]  # no service, so no number


  test "answer of other shape is Malformed, naming what is missing":
    for (text, detail) in [
      ("ciska", "answer is no JSON object: ciska"),
      ("[\"ciska\"]", "answer is no JSON object: [\"ciska\"]"),
      ("", "answer is no JSON object: "),
      ("{\"gloss\":\"x\"}", "answer holds no tags array"),
      ("{\"tags\":\"ciska\"}", "answer holds no tags array"),
      ("{\"tags\":null}", "answer holds no tags array"),
      ("{\"tags\":[]}", "answer holds empty tags"),
      ("x".repeat(100), "answer is no JSON object: " & "x".repeat(80) & "\u2026"),
      ("[".repeat(COUNT_NESTED), "answer is no JSON object: " & "[".repeat(80) & "\u2026"),
    ]:
      check readAnswer(text, MODEL_SUITE).refusalsRead ==
          @[(none(int), Failure.Malformed, detail)]  # schema of `toSchema`, cut at 80 characters
    for (text, detail) in [
      ("{\"tags\":[\"ciska\"]}", "\"ciska\""),
      ("{\"tags\":[7]}", "7"),
      ("{\"tags\":[[\"ciska\"]]}", "[\"ciska\"]"),
      ("{\"tags\":[{\"gloss\":\"x\"}]}", "{\"gloss\":\"x\"}"),
      ("{\"tags\":[{\"gismu\":7}]}", "{\"gismu\":7}"),
      ("{\"tags\":[{\"gismu\":null}]}", "{\"gismu\":null}"),
      ("{\"tags\":[[\"" & "x".repeat(100) & "\"]]}", "[\"" & "x".repeat(78) & "…"),
    ]:
      check readAnswer(text, MODEL_SUITE).refusalsRead ==
          @[(some(1), Failure.Malformed, detail)]  # tag holds no string `gismu`; cut at 80



suite "Internal: Request":
  test "body is same bytes twice, fields of each body in order, no sampling, user turn last":
    let passage = toPassage("Alice & her sister <sat> \"by\" the bank", URL_SUITE)
    var efforts = @[none(Effort)]
    for effort in Effort: efforts.add some(effort)
    for service in Service:  # 3 services, exhaustive
      for effort in efforts:  # 5 efforts and none, exhaustive
        let
          settings = initSettings(service, effort)
          body = settings.toBody(passage)
          parsed = parseJson(body)
        check body == settings.toBody(passage)  # same bytes for same passage
        check $parsed == body  # compact, keys in order sent
        check body == $settings.toBodyDocumented(passage.toElement)  # fields of each, in order
        check parsed.keysNested.allIt(it notin KEYS_FORBIDDEN)  # no sampling field, no stream
        check parsed["messages"].getElems[^1]["role"].getStr == "user"  # no prefill; user turn last


  test "system text lists each gismu with keyword and hint, no cmavo, and states rulings and cap":
    for w in WORDS_GISMU:  # 1342 gismu, exhaustive
      let entry = w.english
      var line = entry.word & ": " & entry.keyword
      if entry.hint.len > 0: line.add "; " & entry.hint
      check ("\n" & line & "\n") in PROMPT_SYSTEM  # system text grounds model in list
    let gismu = PROMPT_SYSTEM.find("\nGismu, one to a line")
    check gismu > 0 and "Cmavo that carry rafsi" notin PROMPT_SYSTEM  # one heading: gismu
    for w in WORDS_GISMU:
      check PROMPT_SYSTEM.find("\n" & $w & ": ") > gismu  # gismu under its heading
    for w in WORDS_CMAVO:  # 94 cmavo, exhaustive
      check ("\n" & $w & ": ") notin PROMPT_SYSTEM  # no cmavo, which no tag may be
      check not ($w).isMatched(PATTERN_GISMU)  # schema admits no cmavo of list
    check ("Never give more than " & $COUNT_TAGS_MAX & " tags.") in
        PROMPT_SYSTEM  # cap prompt states
    check "You decide how many" in PROMPT_SYSTEM  # cap, never target: model decides
    let prose = PROMPT_SYSTEM[0..<gismu].replace('\n', ' ')  # instructions, lines joined
    check ("search by to find this passage again, even one who forgets its title or the " &
        "names in it") in prose  # ruling: each tag person might search by, title forgotten
    check "what the passage is, such as a book, a film or an article" in
        prose  # ruling: word of form, as book, counts
    check "the most likely search first" in prose  # ruling: model orders, so cut keeps likeliest
    check ("one of the numbers " & PERCENTS_SCHEMA.join(", ") & ".") in
        prose  # percents of schema, since page sends none
    check ("The confidence is how many of those 100 searches hold the word of the gismu, or " &
        "another word for the same thing.") in prose  # event that confidence counts (#1673)
    check "Each of them types one search of one to three words." in
        prose  # search is short, so few gismu stand in it
    check "the numbers of all your tags together stay well below 300" in
        prose  # bound on sum, which chance of each tag alone broke (#1042)
    check ("So 50 or more is for what every second search names, which few passages have more " &
        "than once, and 2 is for what one search in fifty names.") in
        prose  # high and low end of scale, each by its share of searches
    check ("Where the passage names or describes a work that you know well, tag what you know " &
        "of that work as well") in prose  # ruling: what person knows of work counts
    check "A tag holds no name, so give the gismu of what a name names" in
        prose  # tag is gismu, never name
    check "Where one idea needs two or more gismu, give each of them" in
        prose  # ruling: gismu alone, so idea of several tags each, as search meets them
    check "so that a person can find it again by search" in prose  # ruling: tags serve search
    check "A tag is one gismu, a root word of lojban: never a lujvo, a cmavo or a name" in
        prose  # ruling: suggester gives gismu alone, while tagger still reads lujvo
    check ("Give every gismu that a person might plausibly search by, and stop where the next " &
        "one would be a guess") in prose  # ruling: each gismu search might use; model stops


  test "prompt of page, which takes no schema, asks in words for each field schema holds":
    let alone = "x".toPassage.toPromptAlone
    check alone.startsWith(PROMPT_SYSTEM)  # system text whole, since page has no system role
    let shape = alone[alone.rfind("</passage>")..^1]
    for field in toSchema()["properties"]["tags"]["items"]["properties"].keys:
      check ("\"" & field & "\": ") in shape  # each field named, after passage
    check "\"confidence\": whole number" in shape  # its kind too, since reader drops fraction


  test "schema holds no keyword structured outputs of Claude refuse, and is same in each body":
    let schema = toSchema()
    for (keyword, value) in schema.keywordsSchema:  # every keyword, at every depth
      check keyword notin KEYWORDS_REFUSED  # `URL_STRUCTURED`: 400 for each
      if keyword == "minItems": check value.getInt in 0..1  # `URL_STRUCTURED`: 0 or 1 alone
    let objects = schema.objectsSchema
    check objects.len == 2  # answer, and each tag
    for node in objects:
      check node{"additionalProperties"} == %false  # `URL_STRUCTURED`: object closed, else 400
      check node["required"].getElems.mapIt(it.getStr).sorted ==
          node["properties"].keys.toSeq.sorted  # every property required, as strict mode needs
    for service in Service:  # 3 services, exhaustive
      let
        body = parseJson(initSettings(service, some(EFFORT_DEFAULT)).toBody(toPassage("x")))
        found =
          if service == Service.Claude: body["output_config"]["format"]["schema"]
          else: body["response_format"]["json_schema"]["schema"]
      check found == schema  # one schema, under every service


  test "every byte before user turn is same for every passage, so service caches it":
    randomize(0)
    let pool = poolPassages()
    for service in Service:  # 3 services, exhaustive
      let
        settings = initSettings(service, some(EFFORT_DEFAULT))
        prefix = settings.toBody(toPassage("")).prefixTurn
      check escapeJson(PROMPT_SYSTEM) in prefix  # system text stands before user turn
      for passage in served(pool):  # `SAMPLES_PASSAGE` passages, seeded
        check settings.toBody(passage).prefixTurn == prefix  # cache law: prefix never moves


  test "OpenRouter body names one session for every passage, so routing keeps its cache":
    let found = initSettings(Service.OpenRouter, some(EFFORT_DEFAULT)).toBody(toPassage("x"))
    check parseJson(found){"session_id"}.getStr ==
        ID_SESSION_STICKY  # review finding wire-3, 2026-10-29: none, so passage set endpoint
    randomize(0)
    let pool = poolPassages()
    for service in Service:  # 3 services, exhaustive
      for passage in served(pool):  # `SAMPLES_PASSAGE` passages, seeded
        let
          body = parseJson(initSettings(service, some(EFFORT_DEFAULT)).toBody(passage))
          session = body{"session_id"}.getStr
          is_routed = service == Service.OpenRouter
        check (service, body.hasKey("session_id")) == (service, is_routed)  # OpenRouter alone
        check (service, session) ==
            (service, if is_routed: ID_SESSION_STICKY else: "")  # `URL_CACHING`, never passage
        check session.len <= CHARACTERS_SESSION_MAX  # `URL_COMPLETION`, at most 256 characters


  test "passage element closes once and reads back as passage text and URL":
    randomize(0)
    var pool = poolPassages()
    pool.add toPassage("a".repeat(BYTES_PASSAGE_MAX + 1))
    pool.add toPassage("x", URL_SUITE, is_page_cut = true)
    for passage in served(pool):  # `SAMPLES_PASSAGE` passages, seeded, then two cut
      for service in Service:  # 3 services, exhaustive
        let
          body = initSettings(service, some(EFFORT_DEFAULT)).toBody(passage)
          element = parseJson(body).textTurn(service)
          opening = element[0..element.find('>')]
          inner = element[opening.len+1..^("\n</passage>".len+1)]
        check body.isWellFormed  # repaired passage keeps body UTF-8
        check element.count("</passage>") == 1  # passage can never close element
        check element.endsWith("\n</passage>") and element[opening.len] == '\n'  # own lines
        check element.count('<') == 2  # no other element opens
        check opening.startsWith("<passage")  # one element
        check opening.attribute("url").unescape == passage.url  # URL kept, escaped
        check opening.attribute("cut") ==
            $(passage.is_cut or passage.is_page_cut)  # cut named where either cap cut
        check inner.unescape == passage.text  # unescaping gives passage back
        check inner.multiReplace(("&amp;", ""), ("&lt;", ""), ("&gt;", ""), ("&quot;", "")).
            allIt(it notin {'&', '<', '>', '"'})  # every reference is one of four


  test "headers by table, credential never among them; fallback for each model but those without":
    let found = Settings(service: Service.Claude, endpoint: URL_SUITE, model: "claude-fable-5",
        effort: some(EFFORT_DEFAULT))
    check parseJson(found.toBody(toPassage("x"))){"fallbacks"}.getStr ==
        "default"  # review finding wire-5, 2026-10-29: model of refusals page example asked none
    for service in Service:  # 3 services, exhaustive
      for row in ROWS_FALLBACK:  # 14 models, each with page it cites, exhaustive
        let
          settings = Settings(service: service, endpoint: URL_SUITE, model: row.model,
              effort: some(EFFORT_DEFAULT))
          headers = settings.toHeaders
          is_fallback = service == Service.Claude and row.is_fallback
          body = parseJson(settings.toBody(toPassage("x")))
        var expected: seq[(string, string)]
        if is_fallback: expected.add ("anthropic-beta", BETA_FALLBACK_SERVER)
        if service == Service.Claude: expected.add ("anthropic-version", VERSION_MESSAGES)
        expected.add ("content-type", "application/json")
        check (row.model, headers) == (row.model, expected)  # Messages API overview, page of row
        check headers.mapIt(it[0]) == headers.mapIt(it[0]).sorted  # sorted by name
        check headers.allIt(it[0] notin ["authorization", "x-api-key"])  # `send` adds credential
        check (row.model, body.hasKey("fallbacks"), body{"fallbacks"}.getStr) == (row.model,
            is_fallback, if is_fallback: "default" else: "")  # page of row, `ROWS_FALLBACK`


  test "workspace named is header of `claude` alone, sorted among others, and never in body":
    let found = Settings(service: Service.Claude, endpoint: URL_SUITE, model: "claude-opus-5-5",
        effort: some(EFFORT_DEFAULT), workspace: WORKSPACE_SUITE)
    check ("anthropic-workspace-id", WORKSPACE_SUITE) in
        found.toHeaders  # review finding wire-2, 2026-10-29: key of no workspace got 400 always
    for service in Service:  # 3 services, exhaustive
      for row in ROWS_FALLBACK:  # 14 models, with beta and without, exhaustive
        for workspace in ["", WORKSPACE_SUITE]:  # none and one, exhaustive
          let
            settings = Settings(service: service, endpoint: URL_SUITE, model: row.model,
                effort: some(EFFORT_DEFAULT), workspace: workspace)
            unnamed = Settings(service: service, endpoint: URL_SUITE, model: row.model,
                effort: some(EFFORT_DEFAULT))
            is_claude = service == Service.Claude
          var expected: seq[(string, string)]
          if is_claude and row.is_fallback: expected.add ("anthropic-beta", BETA_FALLBACK_SERVER)
          if is_claude: expected.add ("anthropic-version", VERSION_MESSAGES)
          if is_claude and workspace.len > 0: expected.add ("anthropic-workspace-id", workspace)
          expected.add ("content-type", "application/json")
          check (row.model, settings.toHeaders) ==
              (row.model, expected)  # `URL_OVERVIEW`: workspace sent where named, names sorted
          check settings.toBody(toPassage("x")) ==
              unnamed.toBody(toPassage("x"))  # body, so stamp of request, never holds workspace



suite "Internal: Reply":
  test "each row of reply table of Messages API gives its result":
    var covered: set[Failure]
    for (reply, failure) in rowsMessages():
      check readReply(Service.Claude, reply).failureRead ==
          some(failure)  # Messages API reference: Message object, errors
      covered.incl failure[0]
    check covered == {Failure.Status..Failure.Duplicate}  # every failure reply alone can name
    let joined = readReply(
      Service.Claude,
      toMessage(
        %*[
          {"type": "thinking", "thinking": "", "signature": "x"},
          {"type": "redacted_thinking", "data": "x"},
          {"type": "fallback", "from": {"model": "claude-opus-5-5"},
              "to": {"model": "claude-opus-4-8"}},
          {"type": "unforeseen", "text": "{\"tags\":[{\"gismu\":\"datna\"}]}"},
          {"type": "text", "text": "{\"tags\":[{\"gismu\":\"pixra\",\"gloss\":\"picture\"},"},
          {"type": "text", "text": "{\"gismu\":\"cukta\",\"gloss\":\"book\"}]}"},
        ],
        "claude-opus-4-8",
      ),
    )
    check joined.keptRead == @["pixra", "cukta"]  # text blocks joined, others skipped
    check joined.refusalsRead.len == 0 and joined.model == "claude-opus-4-8"  # model served named
    check readReply(
      Service.Claude,
      Reply(status: 200, content_encoding: "identity", body: bodyAnswer(Service.Claude)),
    ).keptRead == @["ciska"]  # identity is no encoding


  test "refusal names category, then recommended model, then explanation, each where given":
    # Read refusal as example of refusals and fallback page gives it, at
    #   `https://platform.claude.com/docs/en/build-with-claude/refusals-and-fallback`.
    let
      cyber = "This request was declined because it could enable cyber harm."
      found = toReply(
        %*{
          "id": "msg_01XFUDYJgAACzvnptvVoYEL", "type": "message", "role": "assistant",
          "model": "claude-fable-5", "content": [], "stop_reason": "refusal",
          "stop_details": {"type": "refusal", "category": "cyber", "explanation": cyber},
          "usage": {"input_tokens": 412, "output_tokens": 0},
        },
      )
    # Regression, found in review (wire-6, 2026-10-29).
    # Detail was `cyber` alone, so explanation that refusals page asks to display was dropped.
    check readReply(Service.Claude, found).failureRead ==
        some((Failure.Declined, "cyber: " & cyber))  # case as found

    # Read detail of every refusal, each field absent, null or given.
    for (reply, detail) in rowsRefusal():  # 27, all
      check readReply(Service.Claude, reply).failureRead ==
          some((Failure.Declined, detail))  # refusals and fallback page, `stop_details`
    let
      long = "Declined \x1B[2J" & "x".repeat(RUNES_SHOWN)
      reply_long = toReply(
        %*{"content": [], "stop_reason": "refusal",
            "stop_details": {"category": "bio", "explanation": long}},
      )
    check readReply(Service.Claude, reply_long).failureRead == some((Failure.Declined,
        toPrintableReference("bio: " & long, RUNES_SHOWN)))  # displayed: printable and cut


  test "each row of reply table of chat completion gives its result":
    for service in [Service.OpenRouter, Service.Chat]:  # both readers of format, exhaustive
      var covered: set[Failure]
      for (reply, failure) in rowsCompletion():
        check readReply(service, reply).failureRead ==
            some(failure)  # chat completion of OpenRouter: errors, choices, finish reasons
        covered.incl failure[0]
      check covered == {Failure.Status..Failure.Duplicate}  # every failure reply alone can name
      let answered = readReply(
        service,
        toCompletion(
          %*{"finish_reason": "stop", "message": {
            "role": "assistant", "content": toAnswer(["pixra", "cukta"]), "refusal": nil}},
          "anthropic/claude-opus-4.8",
        ),
      )
      check answered.keptRead == @["pixra", "cukta"]  # content of first choice is answer
      check answered.refusalsRead.len == 0 and
          answered.model == "anthropic/claude-opus-4.8"  # model named


  test "no status gives tag with error envelope, empty body or markup body":
    for service in Service:  # 3 services, exhaustive
      let envelope = envelopeServer(service)
      for status in 100..599:  # 500 statuses, exhaustive
        for body in [envelope, "", BODY_GATEWAY]:
          let
            failure = readReply(service, Reply(status: status, body: body)).failureRead
            expected =
              if status notin 200..299 or (service != Service.Claude and body == envelope):
                Failure.Status
              else: Failure.Malformed
          check failure.isSome and failure.get[0] == expected  # no tag without answer
          if status in 200..299: continue
          check failure.isSome and failure.get[1].startsWith($status)  # status named first


  test "error is named as error, so error inside 2xx never reads as status other than 2xx":
    let found = readReply(
      Service.OpenRouter,
      toReply(
        %*{"error": {"code": 429, "message": "Rate limit exceeded",
            "metadata": {"error_type": "rate_limit_exceeded"}}},
      ),
    )
    # Regression, found in review (logic-4, 2026-10-29).
    # `explain` said status should be 2xx, though OpenRouter answered 200 and put error inside body.
    check found.verdicts[0].explain == "Service should answer without error; got `429 " &
        "rate_limit_exceeded: Rate limit exceeded`."  # case as found
    var count_inside = 0
    for service in Service:  # 3 services, exhaustive
      for status in 100..599:  # 500 statuses, exhaustive
        for body in bodiesError():  # error of each format, and of choice
          let verdict = readReply(service, Reply(status: status, body: body)).verdicts[0]
          if verdict.is_kept or verdict.failure != Failure.Status: continue
          check verdict.explain == "Service should answer without error; got `" &
              verdict.detail & "`."  # error named, status claimed never
          if status in 200..299: inc count_inside
    check count_inside == 600  # chat formats read each error in 2xx: 2 services, 3 bodies, 100


  test "random bodies with random statuses never raise, and any gismu keeps its promise":
    randomize(0)
    let pool = poolReplies()
    for service in Service:  # 3 services, exhaustive
      var count_suggested = 0
      for reply in served(pool):  # `SAMPLES_REPLY` replies, seeded
        let read = readGuarded(service, reply)
        check read.isSome  # reader never raises, defect included
        if read.isNone: continue
        let answer = read.get
        check answer.isHeld  # each gismu listed, kept once; each refusal at its own position
        if answer.keptRead.len > 0: inc count_suggested
        for verdict in answer.verdicts:
          if verdict.is_kept: continue
          check verdict.failure in Failure.Status..Failure.Duplicate  # reply names no transport
          check verdict.detail.isPrintable  # detail made printable
          check verdict.explainGuarded.isSome  # explain never raises
      check count_suggested >= FLOOR_SUGGESTED  # corpus reaches answers that read


  test "keyless 401 bodies captured 2026-10-28 give Status":
    check readReply(Service.Claude, Reply(status: 401, content_type: "application/json",
        body: CAPTURE_MESSAGES)).failureRead == some((Failure.Status,
        "401 authentication_error: x-api-key header is required"))  # captured, Messages API
    for service in [Service.OpenRouter, Service.Chat]:
      check readReply(service, Reply(status: 401, body: CAPTURE_CHAT)).failureRead ==
          some((Failure.Status, "401: No cookie auth credentials found"))  # captured, no type


  test "error envelope names status, then type where it has one, then message":
    for (reply, detail) in rowsEnvelope(Service.Claude):  # 5 statuses, type and message each
      check readReply(Service.Claude, reply).failureRead ==
          some((Failure.Status, detail))  # Messages API, errors
    for service in [Service.OpenRouter, Service.Chat]:
      for (reply, detail) in rowsEnvelope(service):  # by status, then inside 2xx by code
        check readReply(service, reply).failureRead ==
            some((Failure.Status, detail))  # chat completion, errors


  test "each worked example reads to its gismu under every service":
    for example in EXAMPLES:  # 3 examples, exhaustive
      let (gismu, glosses) = (example.tags.mapIt(it.gismu), example.tags.mapIt(it.gloss))
      for service in [Service.Claude, Service.OpenRouter]:
        let answer = readReply(service, example.toExchanges(service)[^1].reply)
        check answer.keptRead == gismu  # exchange replays to gismu, in order
        check answer.verdicts.allIt(it.is_kept) and
            answer.verdicts.mapIt(it.gloss) == glosses  # gloss as answer gives
        check answer.verdicts.mapIt(it.confidence) == example.tags.mapIt(some(it.confidence))
        check example.tags.allIt(it.confidence in PERCENTS_SCHEMA)  # example keeps to schema
        check answer.model == LUT_MODEL_BY_SERVICE[service]  # model of service named
      check readReply(Service.Chat, toReplyChat(example.answer, MODEL_SUITE)).keptRead ==
          gismu  # `chat` reads chat completion as `openrouter` does


  test "content coding is read without case, so every casing of identity is no coding":
    let lut_body_by_service: array[Service, string] =
      [bodyAnswer(Service.Claude), bodyAnswer(Service.OpenRouter), bodyAnswer(Service.Chat)]
    var page = Reply(status: 200, content_type: "text/plain", content_encoding: "Identity",
        body: "x")
    check readPage(URL_SUITE, page).is_read  # case as found in suite review: refused
    check readReply(
      Service.Claude,
      Reply(status: 200, content_encoding: "IDENTITY", body: lut_body_by_service[Service.Claude]),
    ).keptRead ==
        @["ciska"]  # case as found in suite review: refused
    for coding in "identity".casings:  # 256 casings, exhaustive
      page.content_encoding = coding
      check readPage(URL_SUITE, page).is_read  # RFC 9110 8.4.1, codings are case-insensitive
      for service in Service:  # 3 services, exhaustive
        check readReply(service, Reply(status: 200, content_encoding: coding,
            body: lut_body_by_service[service])).keptRead == @["ciska"]  # 8.4.1
    for coding in CODINGS_OTHER:
      page.content_encoding = coding
      let paged = readPage(URL_SUITE, page)
      check not paged.is_read and paged.detail == "content encoding " & coding  # named as given
      for service in Service:  # 3 services, exhaustive
        check readReply(
          service,
          Reply(status: 200, content_encoding: coding, body: lut_body_by_service[service]),
        ).failureRead ==
            some((Failure.Malformed, "content encoding " & coding))  # named as given


  test "reply holds answer exactly where reader reads tags or failure of answer itself":
    let
      refusal = toReply(
        %*{
          "id": "msg_suite", "type": "message", "role": "assistant", "model": "claude-opus-5-5",
          "content": [], "stop_reason": "refusal",
          "stop_details": {"type": "refusal", "category": "cyber",
              "recommended_model": "claude-opus-4-8",
              "explanation": "This request was declined because it could enable cyber harm."},
          "usage": {"input_tokens": 412, "output_tokens": 0},
        },
      )
      gateway = Reply(status: 200, content_type: "text/html",
          body: "<html><body><h1>Gateway maintenance</h1></body></html>")
      flagged = %*{"error": {"code": 403, "message": "Flagged",
          "metadata": {"error_type": "content_policy_violation"}}}
    # Recheck claims completeness-1 and regressions-cli-1, 2026-10-29.
    # Record mode replayed each reply below on every later run,
    #     `Reply replayed from …: recorded 2026-10-29.`.
    # It never asked service again, since it replayed every reply but one reading as `Status`.
    check not isAnswered(Service.Claude, refusal)  # case as found: refusal naming model to retry
    for service in Service:  # 3 services, exhaustive
      check not isAnswered(service, gateway)  # case as found: page of gateway, no JSON object
    for status in [403, 200]:  # moderation envelope by status, then inside 2xx
      check not isAnswered(Service.OpenRouter, toReply(flagged, status))  # cases as found
    check not isAnswered(Service.Chat, Reply(status: 503, body: "x".repeat(BYTES_REPLY_MAX),
        is_cut: true))  # case as found: error past cap
    check not isAnswered(Service.Chat, Reply(status: 502, content_encoding: "gzip",
        body: "\x1F\x8B\x08"))  # case as found: error in coding gzip

    # Hold law over every reply of `repliesKnown` and random ones, under each service.
    randomize(0)
    let replies = repliesKnown() & poolReplies()
    for service in Service:  # 3 services, exhaustive
      var count_answered = 0
      for reply in served(replies):  # every shape of `repliesKnown`, then `SAMPLES_REPLY` drawn
        let outcome = isAnsweredGuarded(service, reply)
        check outcome.isSome  # never raises, defect included
        if outcome.isNone: continue
        check outcome.get ==
            readReply(service, reply).isAnswerRead  # doc of `isAnswered`: tags or failure of answer
        if outcome.get: inc count_answered
      check count_answered >= FLOOR_ANSWERED  # corpus reaches answers under each service



suite "Internal: Page":
  test "markup reads as text reference walk reads from random tree":
    randomize(0)
    let pool = poolTrees()
    var count_deep = 0
    for nodes in served(pool):  # `SAMPLES_MARKUP` trees, seeded
      var text = ""
      readTree(nodes, text)
      check readMarkup(nodes.mapIt(it.toMarkup).join) ==
          text.collapse  # text of tree, one pass, spaces collapsed
      if nodes.depth >= DEPTH_MARKUP_MAX: inc count_deep
    check count_deep >= FLOOR_DEEP  # corpus reaches deepest nesting often


  test "raw text of script, style, iframe and noscript ends only at its own closing element":
    check readMarkup("<script>if (a<b) x();</script><p>Hello</p>") ==
        "Hello"  # case as found in suite review: `<` before letter lost rest of page
    check readMarkup("<style>a<b{}</style><p>Hello</p>") == "Hello"  # case as found, in style
    check readMarkup("<script>s = \"<!--\";</script><p>Hello</p>") ==
        "Hello"  # case as found in suite review: `<!--` never closed lost rest of page
    for name in NAMES_RAW:  # 4 elements, exhaustive
      for raw in name.textsRaw:  # each raw text, exhaustive
        check not raw.isClosingRaw(name)  # corpus never closes raw text early
        for markup in markupsRaw(name, raw):
          check readMarkup(markup) == "a\nb"  # HTML tokenizer, end tag name state of raw text
      check readMarkup("<p>a</p><" & name & ">x<b") == "a"  # raw text never closed runs to end


  test "skipped element nested in one of same name is skipped whole":
    check readMarkup("<template><template></template>secret</template><p>Hello</p>") ==
        "Hello"  # case as found in suite review: inner closing element ended skip
    for name in NAMES_SKIPPED:
      if name in NAMES_RAW: continue  # raw text nests nothing; test above holds it
      for levels in 1..LEVELS_SKIPPED_MAX:  # 1 to 4 levels, exhaustive
        for (opening, closing) in [(name, name.toUpperAscii), (name.capitalizeAscii, name)]:
          let markup = "<p>a</p>" & ("<" & opening & ">x").repeat(levels) &
              ("</" & closing & ">y").repeat(levels) & "<p>b</p>"
          check readMarkup(markup) == "a\ny\nb"  # text after outermost closing element alone
      check readMarkup("<p>a</p><" & name & "><" & name & "/>x</" & name & "><p>b</p>") ==
          "a\nb"  # element closing itself opens no level
      let deep = ("<" & name & ">").repeat(COUNT_NESTED) &
          ("</" & name & ">hidden").repeat(COUNT_NESTED - 1) & "</" & name & "><p>deep</p>"
      check readMarkup(deep) == "deep"  # levels counted, not recursed, so nesting overflows nothing


  test "quote opens attribute value alone, so quote in name or unquoted value closes nothing":
    check readMarkup("<a href=x'y>text</a><p>Hello</p>") ==
        "text\nHello"  # case as found in suite review: quote in unquoted value lost rest of page
    for attribute in ATTRIBUTES:  # 13 attributes, exhaustive
      for (name, text) in [
        ("p", "a\nx\nb"), ("span", "a\nx\nb"), ("template", "a\nb"), ("script", "a\nb"),
      ]:
        let markup = "<p>a</p><" & name & attribute & ">x</" & name & attribute & "><p>b</p>"
        check readMarkup(markup) == text  # HTML tokenizer, before attribute value state
    check readMarkup("<p>a</p><span =\"x>\">y</span>") ==
        "a\n\">y"  # `=` opening name is no assignment, so quote after it opens nothing
    check readMarkup("<p>a</p><span title='x>y") == "a"  # quoted value never closed runs to end


  test "comment ends where HTML tokenizer ends it: `-->`, also `<!-->`, `<!--->` and `--!>`":
    for markup in ["<p>before</p><!--><p>after comment</p>",
        "<p>before</p><!---><p>after comment</p>", "<p>before</p><!-- x --!><p>after comment</p>"]:
      check readMarkup(markup) ==
          "before\nafter comment"  # review finding logic-13, 2026-10-29: read `before` alone
    check readMarkup("<p>before</p><!--[if !IE]><!--><p>after comment</p><!--<![endif]-->") ==
        "before\nafter comment"  # control of review finding logic-13: conditional comments
    var
      texts = @[""]
      level = @[""]
    for _ in 1..LENGTH_COMMENT_MAX:
      var longer: seq[string]
      for text in level:
        for character in CHARACTERS_COMMENT: longer.add text & character
      texts.add longer
      level = longer
    var wrong: seq[string]
    for text in texts:  # every text of 0 to `LENGTH_COMMENT_MAX` characters, exhaustive
      let
        rest = text & "<p>b</p>"
        length = rest.measureComment
        expected = if length.isNone: "a" else: readMarkup("<p>a</p>" & rest[length.get .. ^1])
      if readMarkup("<p>a</p><!--" & rest) != expected: wrong.add text
    check wrong == newSeq[string]()  # 13.2.5.43 to 13.2.5.52: comment reads as nothing, to end


  test "100,000 nested elements read in one pass":
    for (opening, closing) in [("<div>", "</div>"), ("<span class=\"x\">", "</span>"),
        ("<p>", "")]:
      let markup = opening.repeat(COUNT_NESTED) & "deep" & closing.repeat(COUNT_NESTED)
      check readMarkup(markup) == "deep"  # no recursion, so nesting overflows nothing
    let paged = readPage(
      URL_SUITE,
      Reply(status: 200, content_type: "text/html", body: "<div>".repeat(COUNT_NESTED) & "deep"),
    )
    check paged.is_read and paged.passage.text == "deep"  # page of unclosed nesting reads


  test "character references by table: named, decimal, hexadecimal, invalid, unknown":
    for (name, text) in LUT_TEXT_BY_NAME:  # 23 names, exhaustive
      let reference = "&" & name & ";"
      check readReference(reference, 0) == (text, reference.len)  # HTML named references
    for (reference, text) in REFERENCES_NUMERIC:
      check readReference(reference, 0) == (text, reference.len)  # HTML numeric references
    for reference in REFERENCES_KEPT:
      check readReference(reference, 0) == ("&", 1)  # unknown or malformed: `&` alone
      check readMarkup("x" & reference & "y") == "x" & reference & "y"  # kept as written
    check readMarkup("a&amp;lt;b") == "a&lt;b"  # decoded once, never again
    check readMarkup("&lt;p&gt;x&lt;/p&gt;") == "<p>x</p>"  # decoded text opens no element


  test "space written as reference collapses as space written raw does":
    check readMarkup("<p>a&#10;b</p>") == "a b"  # case as found in suite review: `&#10;` broke line
    for code in SPACES_COLLAPSED:  # 7 spaces, exhaustive
      let hexadecimal = code.toHex(2)
      for reference in ["&#" & $code & ";", "&#x" & hexadecimal.toLowerAscii & ";",
          "&#X" & hexadecimal & ";", "&#000" & $code & ";"]:
        for markup in TEMPLATES_SPACE:  # 5 places, exhaustive
          check readMarkup(markup.replace("@", reference)) ==
              readMarkup(markup.replace("@", code.encode))  # reference stands for its character


  test "numeric references 128 to 159 read through windows-1252, as HTML maps them":
    check readMarkup("a&#150;b") == "a\u2013b"  # case as found in suite review: read as C1 control
    for code in 0x80..0x9F:  # 32 numbers, exhaustive
      for reference in ["&#" & $code & ";", "&#x" & code.toHex(2) & ";"]:
        check readReference(reference, 0) == (LUT_TEXT_BY_POINTER[code-0x80],
            reference.len)  # HTML numeric reference end state, table of index-windows-1252


  test "repair keeps first sequence or replaces its lead alone, by Table 3-7, for every pair":
    var wrong: seq[(int, int)]
    for first in 0..255:
      for second in 0..255:  # 65,536 pairs, exhaustive
        let bytes = chr(first) & chr(second) & "\x80\x80"
        var length = 0
        for row in ROWS_WELL_FORMED:
          if first in row.first and (row.length == 1 or second in row.second): length = row.length
        let
          tail = repairEncoding(bytes[max(length, 1)..^1])
          expected =
            if length > 0: (bytes[0..<length] & tail.text, tail.count_repaired)
            else: ("\uFFFD" & tail.text, tail.count_repaired + 1)
        if repairEncoding(bytes) != expected: wrong.add (first, second)
    check wrong == newSeq[(int, int)]()  # Table 3-7 of Unicode Standard, chapter 3


  test "repair matches maximal subparts, gives well-formed text, is idempotent, counts each":
    randomize(0)
    let pool = poolBytes()
    for bytes in served(pool):  # `SAMPLES_BYTES` strings, seeded
      let repaired = repairEncoding(bytes)
      check repaired == bytes.repairReference  # substitution of maximal subparts, chapter 3
      check repaired.text.isWellFormed  # Table 3-7
      check repairEncoding(repaired.text) == (repaired.text, 0)  # idempotent
      check repaired.count_repaired ==
          repaired.text.count("\uFFFD") - bytes.count("\uFFFD")  # count is replacements made
      check not bytes.isWellFormed or repaired == (bytes, 0)  # well-formed text unchanged


  test "windows-1252 decodes every byte as index of WHATWG Encoding Standard gives it":
    var bytes, expected: string
    for code in 0..255:  # 256 bytes, exhaustive
      let text = if code in 0x80..0x9F: LUT_TEXT_BY_POINTER[code-0x80] else: code.encode
      check decode($chr(code), "windows-1252") == some(text)  # index-windows-1252
      bytes.add chr(code)
      expected.add text
    for label in LABELS_GROUP_WINDOWS:  # 17 labels, exhaustive
      check decode(bytes, label) == some(expected)  # every label names one decoder
    for label in LABELS_GROUP_UNICODE:  # 6 labels, exhaustive
      check decode(bytes, label) == some(bytes)  # UTF-8 kept as is; repair follows
    for label in LABELS_OTHER:
      check decode(bytes, label).isNone  # no other encoding is read


  test "charset label by table: header, meta, default, aliases":
    for (content_type, body, is_markup, label) in [
      ("text/html; charset=UTF-8", "", true, "utf-8"),
      ("text/html; charset=\"ISO-8859-1\"", "", true, "iso-8859-1"),
      ("text/html;charset='latin1'", "", true, "latin1"),
      ("text/plain; charset=us-ascii; format=flowed", "", false, "us-ascii"),
      ("text/html", "<meta charset=\"windows-1252\">", true, "windows-1252"),
      ("text/html", "<META CHARSET=WINDOWS-1252>", true, "windows-1252"),
      ("text/html", "<meta http-equiv=\"Content-Type\" content=\"text/html; charset=Shift_JIS\">",
          true, "shift_jis"),
      ("text/html", "<meta name=\"viewport\" content=\"x\"><meta charset=latin1/>", true,
          "latin1"),
      ("text/html; charset=utf-8", "<meta charset=\"windows-1252\">", true, "utf-8"),
      ("text/plain", "<meta charset=\"windows-1252\">", false, "utf-8"),
      ("text/html", " ".repeat(1024) & "<meta charset=\"latin1\">", true, "utf-8"),
      ("text/html", "", true, "utf-8"),
      ("", "", false, "utf-8"),
    ]:
      check readCharset(content_type, body, is_markup) ==
          label  # header first, then `<meta>` of first 1,024 bytes of markup, else UTF-8
    let paged = readPage(
      URL_SUITE,
      Reply(status: 200, content_type: "text/html",
          body: "<meta charset=\"windows-1252\"><p>\x93caf\xE9\x94</p>"),
    )
    check paged.is_read and paged.passage.text == "\u201Ccaf\u00E9\u201D"  # label of meta read


  test "byte order mark names encoding before any label, and mark of UTF-16 is refused":
    let
      little = readPage(
        URL_SUITE,
        Reply(status: 200, content_type: "text/html",
            body: "\xFF\xFE<\x00h\x00t\x00m\x00l\x00>\x00"),
      )
      big = readPage(
        URL_SUITE,
        Reply(status: 200, content_type: "text/plain", body: "\xFE\xFF\x00H\x00e\x00l\x00l\x00o"),
      )
      labelled = readPage(
        URL_SUITE,
        Reply(status: 200,
            content_type: "text/plain; charset=windows-1252", body: "\xEF\xBB\xBFcaf\xC3\xA9"),
      )
    check not little.is_read and
        little.detail == "charset utf-16"  # review finding logic-7, 2026-10-29: NULs were sent
    check not big.is_read and
        big.detail == "charset utf-16"  # review finding logic-7, 2026-10-29: NULs were sent
    check labelled.is_read and labelled.passage.text ==
        "caf\u00E9"  # review finding logic-7, 2026-10-29: read `caf\u00C3\u00A9`
    let labels = deduplicate(
      @[""] & @LABELS_GROUP_UNICODE & @LABELS_GROUP_WINDOWS & @LABELS_OTHER & @LABELS_GROUP_SIXTEEN,
    )
    var wrong: seq[(string, string, string, string)]
    for (mark, marked) in MARKS_BYTE_ORDER:  # 3 marks and none, exhaustive
      for header in labels:  # each label and none, exhaustive
        for meta in labels:
          for kind in ["", "text/html", "application/xhtml+xml", "text/plain"]:

            # Read label as encoding sniffing of HTML, 13.2.3.2, reads it: mark, header, prescan.
            let
              opening = if meta.len > 0: "<meta charset=\"" & meta & "\">" else: ""
              is_markup = kind != "text/plain"
              label =
                if marked.len > 0: marked
                elif header.len > 0: header
                elif is_markup and meta in LABELS_GROUP_SIXTEEN: "utf-8"
                elif is_markup and meta == "x-user-defined": "windows-1252"
                elif is_markup and meta.len > 0: meta
                else: "utf-8"
              word =
                if label in LABELS_GROUP_UNICODE: "caf\u00E9"
                elif label in LABELS_GROUP_WINDOWS: "caf\u00C3\u00A9"
                else: ""

            # Hold page to label: UTF-16 refused, other unread labels refused, else word decoded.
            let
              paged = readPage(URL_SUITE, Reply(
                status: 200,
                content_type: kind & (if header.len > 0: "; charset=" & header else: ""),
                body: mark & opening & "<p>caf\xC3\xA9</p>",
              ))
              is_held =
                if marked in LABELS_GROUP_SIXTEEN:
                  not paged.is_read and paged.detail == "charset utf-16"
                elif word.len == 0: not paged.is_read and paged.detail == "charset " & label
                elif is_markup: paged.is_read and paged.passage.text == word
                else: paged.is_read and paged.passage.text == opening & "<p>" & word & "</p>"
            if not is_held: wrong.add (mark, header, meta, kind)
    check wrong == newSeq[(string, string, string, string)]()  # WHATWG 6.1, decode: mark first


  test "meta naming UTF-16 reads as UTF-8, and spaces may stand around `=` after charset":
    let
      sixteen = readPage(
        URL_SUITE,
        Reply(status: 200, content_type: "text/html",
            body: "<meta charset=\"utf-16\"><p>caf\xC3\xA9</p>"),
      )
      spaced = readPage(
        URL_SUITE,
        Reply(status: 200, content_type: "text/html",
            body: "<meta charset = \"windows-1252\"><p>caf\xE9</p>"),
      )
    check sixteen.is_read and
        sixteen.passage.text == "caf\u00E9"  # review finding logic-7, 2026-10-29: refused
    check spaced.is_read and
        spaced.passage.text == "caf\u00E9"  # review finding logic-7, 2026-10-29: read `caf\uFFFD`
    for label in LABELS_GROUP_SIXTEEN:  # 9 labels, exhaustive
      for markup in ["<meta charset=\"" & label & "\">",
          "<meta http-equiv=\"Content-Type\" content=\"text/html; charset=" & label & "\">"]:
        check readCharset("text/html", markup, true) ==
            "utf-8"  # HTML 13.2.3.2, prescan, step 14: UTF-16BE/LE set to UTF-8
      check readCharset("text/html; charset=" & label, "", true) ==
          label  # header label kept, so decode refuses it
    for before in SPACES_ASCII:
      for after in SPACES_ASCII:  # 7 runs before `=` by 7 after, exhaustive
        let assignment = "charset" & before & "=" & after
        for (content_type, body) in [
          ("text/html; " & assignment & "windows-1252", ""),
          ("text/html", "<meta " & assignment & "\"windows-1252\">"),
          ("text/html", "<meta http-equiv=\"Content-Type\" content=\"text/html; " & assignment &
              "windows-1252\">"),
        ]:
          check readCharset(content_type, body, true) ==
              "windows-1252"  # HTML 2.5.3, steps 3 and 5: spaces after `charset` and `=` skipped
    check readCharset("text/html; charset x; charset=latin1", "", true) ==
        "latin1"  # HTML 2.5.3, step 4: `charset` with no `=` after it is passed by


  test "meta is read as prescan of HTML 13.2.3.2 reads it, past comments and other tags":
    for (body, label, text) in [
      ("<meta name=\"description\" content=\"How to set charset=latin1 in MySQL\">" &
          "<meta charset=\"utf-8\"><p>caf\xC3\xA9 na\xC3\xAFve</p>", "utf-8",
          "café naïve"),
      ("<!--<meta http-equiv=\"Content-Type\" content=\"text/html; charset=iso-8859-1\">-->" &
          "<meta charset=\"utf-8\"><p>caf\xC3\xA9</p>", "utf-8", "café"),
      ("<meta charset=\"x-user-defined\"><p>caf\xE9</p>", "windows-1252", "café"),
    ]:
      let paged = readPage(URL_SUITE, Reply(status: 200, content_type: "text/html", body: body))
      check readCharset("text/html", body, true) ==
          label  # recheck claim completeness-3, 2026-10-29: `latin1`, `iso-8859-1`, refused
      check paged.is_read and paged.passage.text ==
          text  # recheck claim completeness-3, 2026-10-29: `cafÃ©`, then refused
    randomize(0)
    let pool = poolHeads()
    var (count_label, count_pragma) = (0, 0)
    for head in served(pool):  # `SAMPLES_PRESCAN` heads, seeded
      let (label, is_pragma) = head.prescanReference
      check readCharset("text/html", head, true) ==
          (if label.len > 0: label else: "utf-8")  # HTML 13.2.3.2, prescan, steps 1, 3 and 4
      if label.len > 0: inc count_label
      if is_pragma: inc count_pragma
    check count_label >= FLOOR_PRESCAN_LABEL  # corpus reaches meta naming label often
    check count_pragma >= FLOOR_PRESCAN_PRAGMA  # corpus reaches label of `content` under pragma


  test "cut keeps longest prefix within cap on character boundary":
    randomize(0)
    let pool = poolBytes()
    for bytes in served(pool):  # `SAMPLES_BYTES` strings, seeded
      let text = repairEncoding(bytes).text
      for bytes_max in [0, 1, 2, 3, 4, text.len div 3, text.len div 2, text.len - 3,
          text.len - 2, text.len - 1, text.len, text.len + 1]:
        if bytes_max < 0: continue
        let kept = text.cut(bytes_max)
        check text.startsWith(kept)  # prefix
        check kept.len <= bytes_max or text.len <= bytes_max  # within cap
        check text.len > bytes_max or kept == text  # nothing cut where text fits
        check kept.len == text.len or
            (uint8(text[kept.len]) and 0xC0) != 0x80  # on character boundary
        check kept.len == text.len or
            kept.len + text[kept.len].measureCharacter > bytes_max  # longest such prefix


  test "passage drops byte order mark, repairs and counts, and cuts at its cap":
    let
      marked = toPassage("\xEF\xBB\xBFabc")
      inner = toPassage("a\xEF\xBB\xBFb")
      repaired = toPassage("\xFFa\xC3")
      fitting = toPassage("a".repeat(BYTES_PASSAGE_MAX))
      over = toPassage("a".repeat(BYTES_PASSAGE_MAX + 1))
      straddling = toPassage("a".repeat(BYTES_PASSAGE_MAX - 1) & "\u20AC")
      paged = toPassage("x", URL_SUITE, is_page_cut = true)
    check marked.text == "abc" and marked.count_bytes == 3  # leading mark dropped
    check inner.text == "a\uFEFFb"  # mark inside is text
    check repaired.text == "\uFFFDa\uFFFD" and repaired.count_repaired == 2  # each subpart
    check repaired.count_bytes == 7  # bytes after repair
    check not fitting.is_cut and fitting.text.len == BYTES_PASSAGE_MAX  # cap holds whole text
    check over.is_cut and over.text.len == BYTES_PASSAGE_MAX  # cut at cap
    check over.count_bytes == BYTES_PASSAGE_MAX + 1  # bytes before cut kept
    check straddling.is_cut and straddling.text == "a".repeat(BYTES_PASSAGE_MAX - 1)  # boundary
    check paged.url == URL_SUITE and paged.is_page_cut and not paged.is_cut  # page facts kept


  test "URL of passage is repaired as text is, so every body stays UTF-8":
    let found = toPassage("x", url = "https://example.org/caf\xE9")
    check found.url == "https://example.org/caf\uFFFD"  # case as found in suite review: kept raw
    for service in Service:  # 3 services, exhaustive
      let body = initSettings(service, some(EFFORT_DEFAULT)).toBody(found)
      check body.isWellFormed  # case as found in suite review: body held byte `E9`
    let paged = readPage("https://example.org/caf\xE9",
        Reply(status: 200, content_type: "text/plain", body: "x"))
    check paged.is_read and
        paged.passage.url == "https://example.org/caf\uFFFD"  # page repairs URL as passage does
    randomize(0)
    let pool = poolBytes()
    for bytes in served(pool):  # `SAMPLES_BYTES` strings, seeded
      check toPassage("x", bytes).url ==
          bytes.dropSecretsReference.repairReference.text  # RFC 3986 appendix `B`, then repair


  test "URL of passage drops user part, query and fragment, which reach neither service nor report":
    let
      found = toPassage("x", "http://127.0.0.1:8080/shared/doc?access_token=SECRET-CAPABILITY-123")
      signed = readPage(
        "http://127.0.0.1:8080/bucket/obj?X-Amz-Signature=SIGNED-SECRET-456&" &
        "X-Amz-Credential=AKIAPROBE",
        Reply(status: 200, content_type: "text/plain", body: "x"),
      )
      failed = ANSWER_FAILED
    check found.url ==
        "http://127.0.0.1:8080/shared/doc"  # review finding security-7, 2026-10-29: token sent
    check signed.is_read and signed.passage.url ==
        "http://127.0.0.1:8080/bucket/obj"  # review finding security-7, 2026-10-29: signature sent
    for service in Service:  # 3 services, exhaustive
      check "SECRET" notin
          initSettings(service, some(EFFORT_DEFAULT)).toBody(found)  # token reaches no service
    check signed.is_read and "SECRET" notin
        failed.toReport(signed.passage, MODEL_SUITE)  # report names no signature
    var wrong: seq[string]
    for scheme in ["http://", "HTTPS://"]:
      for user in ["", "alice@", "alice:SECRET-PASSWORD@", "a@b:SECRET-PASSWORD@"]:
        for host in ["example.org", "127.0.0.1", "[::1]"]:
          for port in ["", ":8080"]:
            for path in ["", "/", "/shared/doc", "/a@b", "/caf\xE9", "/s/PATH-TOKEN/doc"]:
              for query in ["", "?", "?access_token=SECRET-TOKEN", "?a=/b@c"]:
                for fragment in ["", "#", "#SECRET-FRAGMENT", "#/a?b@c"]:  # 4,608 URLs, exhaustive
                  let
                    url = scheme & user & host & port & path & query & fragment
                    passage = toPassage("x", url)
                    (element, report) = (passage.toElement, failed.toReport(passage, MODEL_SUITE))
                    is_path_token = "PATH-TOKEN" in path
                  if passage.url != repairReference(scheme & host & port & path).text or
                      "SECRET" in element or "SECRET" in report or
                      ("PATH-TOKEN" in element) != is_path_token or
                      ("PATH-TOKEN" in report) != is_path_token:
                    wrong.add url
    check wrong == newSeq[string]()  # RFC 3986 appendix `B`: user part, query, fragment dropped


  test "URL of passage keeps token held in path, and pages its query alone names read as one":
    let
      shared = toPassage("x", "https://example.org/s/PATH-TOKEN/notes.txt?dl=0")
      lojban = toPassage("x", "https://example.org/w/index.php?title=lojban")
      esperanto = toPassage("x", "https://example.org/w/index.php?title=Esperanto")
      failed = ANSWER_FAILED
    check shared.url == "https://example.org/s/PATH-TOKEN/notes.txt"  # cost of `dropSecrets`
    for service in Service:  # 3 services, exhaustive
      let body = initSettings(service, some(EFFORT_DEFAULT)).toBody(shared)
      check "PATH-TOKEN" in body  # recheck claim regressions-src-2, 2026-10-29: reaches service
    check "PATH-TOKEN" in failed.toReport(shared, MODEL_SUITE)  # and report, as `toPassage` says
    check lojban.url == esperanto.url  # recheck claim rules-3, 2026-10-29: one URL for two pages
    check failed.toReport(lojban, MODEL_SUITE) ==
        failed.toReport(esperanto, MODEL_SUITE)  # report names neither page apart


  test "page refusals by table: status, encoding, type, charset, no text":
    for (reply, detail) in [
      (Reply(status: 404, content_type: "text/html", body: "<p>x</p>"), "status 404"),
      (Reply(status: 199, body: "x"), "status 199"),
      (Reply(status: 301, location: "/alice.html"), "status 301"),
      (Reply(status: 503, body: "x"), "status 503"),
      (Reply(status: 200, content_encoding: "gzip", body: "x"), "content encoding gzip"),
      (Reply(status: 200, content_encoding: "br", body: "x"), "content encoding br"),
      (Reply(status: 200, content_type: "application/pdf", body: "%PDF"), "type application/pdf"),
      (Reply(status: 200, content_type: "Image/PNG; x=y", body: "x"), "type image/png"),
      (Reply(status: 200, content_type: "application/json", body: "{}"), "type application/json"),
      (Reply(status: 200, content_type: "\x1B[31mtext/html", body: "x"),
          "type \\u{1B}[31mtext/html"),
      (Reply(status: 200, content_type: "text/html; charset=shift_jis", body: "x"),
          "charset shift_jis"),
      (Reply(status: 200, content_type: "text/plain; charset=utf-16le", body: "x"),
          "charset utf-16le"),
      (Reply(status: 200, content_type: "text/html", body: "<meta charset=koi8-r><p>x</p>"),
          "charset koi8-r"),
      (Reply(status: 200, content_type: "text/html", body: ""), "no text"),
      (Reply(status: 200, content_type: "text/plain", body: " \n\t "), "no text"),
      (Reply(status: 200, content_type: "text/html", body: "<script>x</script><!-- y -->"),
          "no text"),
      (Reply(status: 200, content_type: "text/html", body: "<p>&nbsp;</p>"), "no text"),
      (Reply(status: 200, content_type: "text/html", body: "\xEF\xBB\xBF"), "no text"),
    ]:
      let paged = readPage(URL_SUITE, reply)
      check not paged.is_read and paged.detail == detail  # refusal names what is wrong
    for (reply, text) in [
      (Reply(status: 200, content_type: "text/plain", body: "a <b>c</b> &amp;"),
          "a <b>c</b> &amp;"),
      (Reply(status: 200, content_type: "text/html", body: "<p>a</p><p>b &amp; c</p>"),
          "a\nb & c"),
      (Reply(status: 200, content_type: "application/xhtml+xml", body: "<p>a</p>"), "a"),
      (Reply(status: 200, content_type: "TEXT/HTML; Charset=ISO-8859-1", body: "<p>caf\xE9</p>"),
          "caf\u00E9"),
      (Reply(status: 200, body: "  <p>a</p>"), "a"),
      (Reply(status: 200, body: "a <p>"), "a <p>"),
      (Reply(status: 203, content_type: "text/css", body: "p { }"), "p { }"),
      (Reply(status: 299, content_encoding: "identity", content_type: "text/plain", body: "x"),
          "x"),
      (Reply(status: 200, content_type: "text/plain", body: "\xEF\xBB\xBFx\xFFy"), "x\uFFFDy"),
    ]:
      let paged = readPage(URL_SUITE, reply)
      check paged.is_read and paged.passage.text == text  # type, charset and markup read
      check paged.is_read and paged.passage.url == URL_SUITE  # final URL kept
    let cut = readPage(
      URL_SUITE,
      Reply(status: 200, content_type: "text/plain", body: "x", is_cut: true),
    )
    check cut.is_read and cut.passage.is_page_cut  # page cut reaches passage


  test "text of blank code points alone is blank, so page holding nothing else gives no text":
    let found = readPage(
      URL_SUITE,
      Reply(status: 200, content_type: "text/plain", body: "\xC2\xA0"),
    )
    check not found.is_read and
        found.detail == "no text"  # review finding logic-11, 2026-10-29: NBSP alone was sent
    var wrong: seq[int]
    for code in 0..0xFFFF:  # 63,488 scalar values of plane 0, which holds every blank one
      if code in 0xD800..0xDFFF: continue  # surrogate, which no text holds
      if code.encode.isBlank != code.isBlankReference: wrong.add code
    check wrong == newSeq[int]()  # `White_Space`, Cc, and format marks of `RUNES_FORMAT_BLANK`
    check isBlank("")  # no character is no visible one
    for bytes in ["\xFF", "\xC2", "\x85", "\xE2\x80"]:
      check not bytes.isBlank  # ill-formed bytes repair to visible U+FFFD, `85` alone among them

    # Read pages of blank code points: each alone, as text and markup, and each pair.
    let blanks = toSeq(0..0xFFFF).filterIt(it.isBlankReference)
    var bodies, bodies_read: seq[string]
    for a in blanks:  # 105 blank code points, exhaustive
      bodies.add a.encode
      for b in blanks: bodies.add a.encode & b.encode  # 105 by 105 pairs, exhaustive
    for body in bodies:
      for (kind, opening, closing) in [("text/plain", "", ""), ("text/html", "<p>", "</p>")]:
        let paged = readPage(
          URL_SUITE,
          Reply(status: 200, content_type: kind, body: opening & body & closing),
        )
        if paged.is_read or paged.detail != "no text": bodies_read.add body
    check bodies_read == newSeq[string]()  # page of blank code points alone gives no text

    # Read text and page of one visible code point of any plane, seeded, between two blank ones.
    randomize(0)
    var visibles = newSeqOfCap[int](SAMPLES_VISIBLE)
    while visibles.len < SAMPLES_VISIBLE:
      let code = rand(0..0x10FFFF)
      if code notin 0xD800..0xDFFF and not code.isBlankReference: visibles.add code
    for code in visibles:  # `SAMPLES_VISIBLE` code points, seeded, mostly past plane 0
      let
        text = blanks.sample.encode & code.encode & blanks.sample.encode
        paged = readPage(URL_SUITE, Reply(status: 200, content_type: "text/plain", body: text))
      check not code.encode.isBlank and not text.isBlank  # one visible character makes text
      check paged.is_read  # one visible character makes page text


  test "byte order mark is no text, so page reads as page without it":
    let marked = readPage(URL_SUITE, Reply(status: 200, body: "\xEF\xBB\xBF<p>Hello</p>"))
    check marked.is_read and marked.passage.text == "Hello"  # case as found in suite review
    for content_type in ["", "text/html", "application/xhtml+xml", "text/plain"]:
      for body in ["<p>Hello</p>", " \n<p>a</p><p>b</p>", "plain <b>x</b>", "a <p>",
          "<!DOCTYPE html><title>t</title>", "x\xFFy", ""]:
        let
          plain = readPage(URL_SUITE, Reply(status: 200, content_type: content_type, body: body))
          paged = readPage(
            URL_SUITE,
            Reply(status: 200, content_type: content_type, body: "\xEF\xBB\xBF" & body),
          )
        check paged.is_read == plain.is_read  # WHATWG Encoding Standard, decode: mark dropped
        if paged.is_read and plain.is_read:
          check paged.passage == plain.passage  # mark changes no text, count or type read
        elif not paged.is_read and not plain.is_read:
          check paged.detail == plain.detail  # mark changes no refusal


  test "page cut inside character drops it uncounted; ill-formed bytes cap never cut count":
    let
      found = ("<p>" & "é".repeat(BYTES_PAGE_MAX div 2))[0..<BYTES_PAGE_MAX]
      paged = readPage(
        URL_SUITE,
        Reply(status: 200, content_type: "text/html", body: found, is_cut: true),
      )
      failed = ANSWER_FAILED
    check found[^1] == '\xC3'  # cap ends page inside last `é`, after its lead
    check paged.is_read and
        paged.passage.count_repaired == 0  # review finding logic-12, 2026-10-29: counted `1`
    check paged.is_read and "ill-formed" notin
        failed.toReport(paged.passage, MODEL_SUITE)  # review finding logic-12: repair reported
    for cut in 1..TEXT_ROWS.len:  # every cut point inside and between characters, exhaustive
      for is_cut in [true, false]:
        let
          body = TEXT_ROWS[0..<cut]
          read = readPage(
            URL_SUITE,
            Reply(status: 200, content_type: "text/plain", body: body, is_cut: is_cut),
          )
          expected = (if is_cut: body.dropSequenceCutReference else: body).repairReference
        check read.is_read and read.passage.text == expected.text and
            read.passage.count_repaired ==
            expected.count_repaired  # cut body has no end: UTF-8 decoder waits on cut sequence
    randomize(0)
    let pool = poolBytes()
    var bodies = FRAGMENTS_BYTES.mapIt("x" & it)
    for bytes in served(pool): bodies.add "x" & bytes
    for body in bodies:  # each fragment as ending, then `SAMPLES_BYTES` strings, seeded
      let
        read = readPage(
          URL_SUITE,
          Reply(status: 200, content_type: "text/plain", body: body, is_cut: true),
        )
        expected = body.dropSequenceCutReference.repairReference
      check read.is_read and read.passage.text == expected.text and
          read.passage.count_repaired ==
          expected.count_repaired  # every ill-formed subpart cap never cut is counted
    let latin = readPage(
      URL_SUITE,
      Reply(status: 200, content_type: "text/plain; charset=windows-1252", body: "x\xC3",
          is_cut: true),
    )
    check latin.is_read and latin.passage.text == "xÃ"  # windows-1252 byte is whole character


  test "sample page of worked examples reads as text its paragraph gives":
    let
      names = collect(for one in EXAMPLES: one.name)
      page = EXAMPLES[names.find("page")]
      alice = EXAMPLES[names.find("alice")]
      (url, reply) = page.hops[^1]
      paged = url.readPage(reply)
    check paged.is_read and paged.passage.text == "Alice & her sister\nDown the Rabbit-Hole\n" &
        alice.argument & "\nSo she was considering in her own mind\u2026"  # windows-1252 read
    check page.toPassage == paged.passage  # example builds passage `suggester` builds



suite "Internal: Report":
  test "printable text holds no control or bidirectional mark, and stays within its cap":
    check toPrintable("\x00", 10) == "\\u{0}"  # case as found in suite review: escape held no digit
    for code in 0x00..0x9F:
      if not code.isEscaped: continue
      check toPrintable(code.encode, 1) == "\\u{" & code.toHexadecimal & "}"  # C0, DEL, C1
    for code in MARKS_BIDIRECTIONAL:  # 12 marks, exhaustive
      check toPrintable(code.encode, 1) == "\\u{" & code.toHexadecimal & "}"  # `Bidi_Control`
    var ascii = ""
    for character in ' '..'~': ascii.add character
    check toPrintable(ascii, ascii.len) == ascii  # printable ASCII unchanged
    check toPrintable(ascii, 3) == " !\"\u2026"  # cut with `…` past cap
    check toPrintable("\xFF", 5) == "\uFFFD"  # repaired first
    randomize(0)
    let pool = poolPrintable()
    for (text, runes_max) in served(pool):  # `SAMPLES_BYTES` texts, seeded
      let printable = text.toPrintable(runes_max)
      check printable.isPrintable  # no C0, C1, `DEL` or bidirectional mark
      check printable == text.toPrintableReference(runes_max)  # each character until cap


  test "each failure explains itself, ending in its detail in backticks":
    for failure in Failure:  # 10 members, exhaustive
      for position in [none(int), some(1), some(COUNT_TAGS_MAX)]:  # whole, first and last tag
        for detail in ["", "x", "two words", "datna", "brodyci'a", "ciska+se", "7", "ciska",
            "datnyvreji", "selci'a"]:
          let explained = Verdict(
            is_kept: false,
            failure: failure,
            detail: detail,
            position: position,
          ).explainGuarded
          check explained.isSome  # explain never raises, detail reading as tag included
          if explained.isNone: continue
          check explained.get.endsWith("`" & detail & "`.")  # IV.4, message ends in its value
          check explained.get[0] in {'A'..'Z'}  # sentence
    check Verdict(is_kept: false, failure: Failure.Truncated,
        detail: "max_tokens").explain == "Answer should end before its limit; lower effort or " &
        "shorten passage; got `max_tokens`."  # remedy named


  test "each failure naming position names element of answer, never tag":
    let found = Verdict(is_kept: false, failure: Failure.Word, detail: "Se", position: some(1))
    check found.explain == "Element 1 should be one gismu of list; " &
        "got `Se`."  # ruling D6 of Architect, 2026-11-03: was `Tag 1 should be one gismu of list`
    for failure in Failure:  # 10 members, exhaustive
      for position in 1..COUNT_TAGS_MAX:  # each position reader reads, exhaustive
        for is_past_cap in [false, true]:  # word read, and word past cap
          let explained = Verdict(is_kept: false, failure: failure, detail: "x",
              position: some(position), is_past_cap: is_past_cap).explain
          check ("Tag " & $position) notin explained  # element never named as tag
          if failure notin {Failure.Malformed, Failure.Word, Failure.Duplicate}: continue
          check explained.startsWith("Element " & $position & " should ")  # named by position


  test "report and system text write lojban in lowercase, outside list data":
    let passage = Passage(text: "x", url: URL_SUITE, count_bytes: 70_000, count_repaired: 1,
        is_cut: true, is_page_cut: true)
    for refusal in RefusalTag:  # 8 members, exhaustive
      let reason = ReadingTag(is_tag: false, text: "x", refusal: refusal, detail: "x").explain
      check "Lojban" notin reason  # ruling of Architect, 2026-11-03: reader wrote `Lojban letters`
      for failure in Failure:  # 10 members, exhaustive
        for position in [none(int), some(1)]:  # whole, and element of answer
          let answer = Answer(
            verdicts: @[
              Verdict(is_kept: false, failure: failure, detail: "x", position: position,
                  reason: reason),
              Verdict(is_kept: true, tag: tanru("ciska"), gloss: "g"),
            ],
            count_cut: 1,
            model: "m",
          )
          check "Lojban" notin answer.toReport(passage, "asked")  # every line report writes
    check "Lojban" notin toReportGiven("x", tanru("ciska"))  # report of text given
    var listed: seq[string]
    for w in WORDS_GISMU:  # 1342 gismu, exhaustive
      let entry = w.english
      listed.add entry.word & ": " & entry.keyword
      if entry.hint.len > 0: listed[^1].add "; " & entry.hint
    for line in PROMPT_SYSTEM.splitLines:  # every line; system text wrote `root word of Lojban`
      check "Lojban" notin line or line in listed  # capital in list data alone: keyword of `lojbo`


  test "report names page, cuts and repair, then elements dropped and cut, gismu kept, model":
    let
      dropped = Verdict(is_kept: false, failure: Failure.Word, detail: "datna",
          position: some(2), reason: "datna".readTag.explain)
      suggested = Answer(
        verdicts: @[
          Verdict(is_kept: true, tag: tanru("cukta"), gloss: "book", confidence: some(85)),
          dropped,
          Verdict(is_kept: true, tag: tanru("ractu"), gloss: "rabbit"),
        ],
        count_cut: 3,
        model: "served-model",
      )
      gismu = Answer(
        verdicts: @[Verdict(is_kept: true, tag: tanru("ciska"), gloss: "writing")],
        model: "served-model",
      )
      refused = Answer(verdicts: @[dropped], model: "served-model")
      failed = ANSWER_FAILED
    for flags in 0..15:  # 16 combinations of four facts, exhaustive
      let passage = Passage(
        text: "x",
        url: if (flags and 1) != 0: URL_SUITE else: "",
        is_page_cut: (flags and 2) != 0,
        count_repaired: if (flags and 4) != 0: 3 else: 0,
        is_cut: (flags and 8) != 0,
        count_bytes: 70_000,
      )
      var lines = ""
      if (flags and 1) != 0: lines.add "Page came from `" & URL_SUITE & "`.\n"
      if (flags and 2) != 0: lines.add "Page held more than `4194304` bytes; rest never read.\n"
      if (flags and 4) != 0:
        lines.add "Passage held `3` ill-formed UTF-8 subparts; each became U+FFFD.\n"
      if (flags and 8) != 0: lines.add "Passage held `70000` bytes; model read first `65536`.\n"
      let kept = lines & "Element 2 should be one gismu of list. Gismu should be in gismu list; " &
          "got `datna`.\nAnswer held `3` elements past first `32`; tool never read them.\n" &
          "Service suggests `cukta`, glossed `book`, at 85%.\nService suggests `ractu`, glossed " &
          "`rabbit`, with no confidence.\n"
      check failed.toReport(passage, "served-model") ==
          lines & failed.verdicts[0].explain & "\n"  # facts first, then failure
      check suggested.toReport(passage, "served-model") == kept &
          "Answer came from `served-model`.\n"  # drops, cut, each gismu, model once
      check suggested.toReport(passage, "asked-model") == kept & "Answer came from " &
          "`served-model`, where `asked-model` was asked.\n"  # served model differing is named
      check gismu.toReport(passage, "served-model") == lines & "Service suggests `ciska`, " &
          "glossed `writing`, with no confidence.\nAnswer came from `served-model`.\n"
          # one gismu, model once
      check refused.toReport(passage, "served-model") ==
          lines & dropped.explain & "\n"  # none kept, so drop alone, and no model named
    check failed.toReport(toPassage("x", "https://example.org/\x1B[2J"), "m") ==
        "Page came from `https://example.org/\\u{1B}[2J`.\n" & failed.verdicts[0].explain &
        "\n"  # URL made printable


  test "text reading as tag already takes shortcut; prose, cmavo alone and long text do not":
    check tagGiven("datnyvreji") == some(tanru("datni+vreji"))  # reads as tag, no service
    check tagGiven(" Datnyvreji\n") == some(tanru("datni+vreji"))  # folded as reader folds
    check tagGiven("ciska") == some(tanru("ciska"))  # gismu is tag
    let given = readTagGiven("datnyvreji")
    check given.isSome and given.get.is_kept and given.get.gloss == "" and
        "came from" notin toReportGiven("datnyvreji",
        given.get.tag)  # no service asked, so none glosses or is named
    for text in ["mi nelci lo nu tcidu lo cukta", "lojban", "se", "lo", "", "datni+vreji",
        "picture book"]:
      check readTagGiven(text).isNone  # prose, English, cmavo alone, tanru go to service
    let padded = " ".repeat(BYTES_ELEMENT_MAX - 5) & "ciska"
    check tagGiven(padded) == some(tanru("ciska"))  # 64 bytes reach reader
    check readTagGiven(" " & padded).isNone  # 65 bytes never reach it
    check toReportGiven(" datnyvreji\n", tanru("datni+vreji")) == "`datnyvreji` reads as tag " &
        "`datni+vreji` already, so no service is asked.\n"  # text given, trimmed, and its tanru


  test "text given as tag past `COUNT_WORDS_MAX` words is Long, named by count":
    let found = readTagGiven(TEXT_GIVEN_LONG)
    check found.isSome and found.get.failureRead ==
        some((Failure.Long, "18"))  # review finding logic-1, 2026-10-29: rendered without bound
    check found.isSome and found.get.explain ==
        "Tag should hold at most 6 words; got `18`."  # cap named from `COUNT_WORDS_MAX`
    randomize(0)
    let pool = poolLujvo()
    var count_long = 0
    for (words, text) in served(pool):  # `SAMPLES_GIVEN` lujvo of each count, 1 to 18, seeded
      let given = readTagGiven(text)
      if text.len > BYTES_ELEMENT_MAX:
        check given.isNone  # past cap of bytes, sent to service unread
      elif words.len > COUNT_WORDS_MAX:
        check given.isSome and given.get.failureRead ==
            some((Failure.Long, $words.len))  # count named; cap is project choice (open question)
        inc count_long
      else:
        check given.isSome and given.get.is_kept and
            given.get.tag == Tag(words: words)  # within cap, tag
    check count_long >= FLOOR_GIVEN_LONG  # corpus reaches lujvo past cap often


  test "gismu printed are each gismu kept, in order, each once, cmavo left out, as given gives":
    for (text, gismu) in [
      ("datnyvreji", @["datni", "vreji"]),  # each gismu of lujvo, in order
      ("selci'a", @["ciska"]),  # cmavo left out
      ("kemdatnyvei", @["datni", "vreji"]),  # cmavo that only groups left out too
      ("ckucukta", @["cukta"]),  # gismu twice, printed once
      ("ciska", @["ciska"]),  # gismu alone
    ]:
      let given = readTagGiven(text)
      check given.isSome and [given.get].gismu.mapIt($it) == gismu  # what shortcut prints
    let long = readTagGiven(TEXT_GIVEN_LONG)
    check long.isSome and [long.get].gismu.len == 0  # refused, so nothing printed
    check readAnswer(toAnswer(["cukta", "datna", "ractu"]), MODEL_SUITE).verdicts.gismu.mapIt(
        $it) == @["cukta", "ractu"]  # answer prints gismu it keeps, in order
    randomize(0)
    let pool = poolLujvo()
    var count_given = 0
    for (words, text) in served(pool):  # `SAMPLES_GIVEN` lujvo of each count, 1 to 18, seeded
      let given = readTagGiven(text)
      if given.isNone or not given.get.is_kept: continue
      check [given.get].gismu == words.deduplicate  # each gismu of tag, in order, each once
      inc count_given
    check count_given >= FLOOR_GIVEN_GISMU  # guard keeps every lujvo within cap
