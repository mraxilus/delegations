## Drive built `suggester` through real exchanges, environment, streams and loopback servers:
##   suite compiles `app/suggester.nim`, then drives binary it built, so verdict holds for that
##   build (IX.5-6).
##   CLL covers no service, so suite is `Internal:`, tests named by behaviour (Article IX.10).
##   Binary builds with `-d:ssl`, as it ships, but without `-d:release`, so checks of debug build
##       stay on.
##   Sibling of `compileSuggester` in `tools/build.nim` (II.9).
##   Binary, exchanges and compiler cache live in fresh directory under `getTempDir`.
##   It is named by fixed prefix and process, and removed at end.
##   Cost: compile adds seconds to every run of suite.
##   Environment reaches binary as shell prefix, never through `putEnv`.
##   Each run blanks every variable binary reads, usual name of each credential and every proxy
##       variable.
##   So environment of host never reaches run.
##   It names sink at `ANTHROPIC_BASE_URL`, which binary never reads.
##   It names sink as proxy of each scheme too, unless test names its own.
##   So request that fails to replay meets sink on loopback, never host off it.
##   No run may reach sink.
##     Standard output and error go to files, so gismu and report are read apart.
##     Standard input comes from file, so run reading it meets end, never pipe left open.
##   `SSL_CERT_FILE` and `SSL_CERT_DIR` pass from host on purpose.
##   `newContext` reads them for trusted roots, which tunnel test needs.
##   Prefix can set either empty, never unset it, while empty one names no root, so context fails.
##     Cost: verdict of tunnel test rests on roots of host, as every https request does.
##   Expected `Exited` comes from pure pipeline.
##   I.e. `toPassage` or `readPage`, `toBody` within `requestService`, `stamp`, `readReply`,
##       `toReport` and `explain`.
##   So suite holds wiring, `test_suggestions.nim` holds each step, and `test_exchanges.nim` holds
##       transport.
##   Problems of settings and credential are written out in full.
##   So are details of refused exchanges (`pathShown`, `detailMalformed`).
##   `readSettings`, `findCredential` and `exchange` are private to binary, so suite holds their
##       wording.
##   Servers are raw listeners of `std/asyncnet` on `127.0.0.1`, at port system chooses.
##   Each reads request byte for byte, since `std/asynchttpserver` keeps last of repeated header
##       lines.
##   Each answers reply its target routes to, then closes connection.
##   Suite drives them by `poll` while child runs, and exit of child ends wait.
##   So no verdict reads clock (Article IX.12).
##   Replies are documented shapes of `tools/examples.nim`, or shapes built here after them;
##     none is captured.
##   Random passages, settings and replies, and random texts given, are drawn into pools allocated
##       once.
##   They are drawn after one seeding per test, and served by `served`.
##   Labels of exchanges suite writes hold control bytes and bidirectional marks.
##   They hold ill-formed UTF-8 too, which writer repairs, and more than `RUNES_SHOWN` characters.
##   Replay note names label made printable and cut, as report names other outside text.
##   Record makes its directory before it sends, refusing where it cannot, so nothing is paid for.
##   Exchange file it cannot write after reply is named in note, and reply is read still.
##     Error text is system's, so checks read its frame: problem, one line of error, then path.
##     Cost: write refused by permission stays undriven, since suite may run as root.
##     No permission refuses root, so file or directory in way of exchange file stands in for it.
##     Read of exchange file of mode `0000` is driven where suite runs as other user.
##     It skips under root (IX.9), since link, which `/proc/self/mem` could stand in by, is refused
##         before read.
##   Modes of directories and exchange files record makes are read back as set, whatever umask of
##       host.
##   That holds since binary names mode where it makes each.
##   Cost: no root signs loopback server, so TLS past tunnel request and name lookup stay undriven.
##   Deadline reads real clock, so its placeholder skips (Article IX.9).

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[
  asyncdispatch, asyncnet, httpclient, json, net, options, os, osproc, random, sequtils, strtabs,
  strutils, unittest, uri,
]
from std/posix import chmod, geteuid, Mode, umask
from std/unicode import Rune, toUTF8

import ricysoho

import ../../app/exchanges
from ../../app/suggester {.all.} import BYTES_FIELDS_MAX, COUNT_REDIRECTS_MAX, KEY_PAGE, MARK_MAIN,
    MARK_TEXT, USAGE

import ../../src/rictadni/[nif, suggestions, tags]
import ../../tools/examples
from ../../tools/examples {.all.} import DIRECTORY_EXAMPLES


type  #  Define run of `suggester`, its binary, random sample, and sink that hears it.
  Exited = object  ## Define what one run of `suggester` prints and exits with.
    output: string  ## Hold standard output.
    report: string  ## Hold standard error.
    code: int  ## Exit code.

  Heard = object  ## Define one request server read, byte for byte.
    lines: seq[string]  ## Request line, then each header line, line breaks dropped.
    body: string  ## Hold body, as many bytes as `content-length` names.

  Server = ref object  ## Define loopback server answering by target, shared with its loop.
    socket: AsyncSocket  ## Hold listener on `127.0.0.1`.
    port: int  ## Port system chose.
    routes: seq[(string, Reply)]  ## Reply of each target request line names; other is missing.
    heard: seq[Heard]  ## Hold each request read, in order.
    accepting: Future[void]  ## Loop accepting clients; ends once listener closes.

  Binary = object  ## Define built `suggester`, beside sink each run names at `KEY_BASE`.
    path: string  ## Hold binary built.
    sink: Server
      ## Hold server no run may reach, named at `KEY_BASE` and as proxy where test names none.
      ##   So request off loopback meets it.

  Sample = object  ## Define one random replay: text given, settings and environment, exchange.
    arguments: seq[string]  ## Hold text given, as arguments binary joins by one space.
    settings: Settings  ## Hold settings binary should read from environment.
    environment: seq[(string, string)]  ## Hold variables naming settings.
    reply: Reply  ## Reply exchange holds.
    label: string  ## Hold label exchange holds, of `LABELS`.

const  #  Fix build, environment, sample counts and fixtures of suite.
  PREFIX_DIRECTORY = "rictadni_suite_suggester_"  ## Hold opening of temporary directory name.
  NIM = getCurrentCompilerExe()  ## Hold compiler building suite, which builds `suggester` too.
  PATH_APP = currentSourcePath().parentDir.parentDir.parentDir / "app" / "suggester.nim"
    ## Hold source of `suggester`, found from this file.
  KEY_SERVICE = "RICTADNI_SERVICE"  ## Hold environment name binary reads service from.
  KEY_ENDPOINT = "RICTADNI_ENDPOINT"  ## Hold environment name binary reads endpoint from.
  KEY_MODEL = "RICTADNI_MODEL"  ## Hold environment name binary reads model from.
  KEY_EFFORT = "RICTADNI_EFFORT"  ## Hold environment name binary reads effort from.
  KEY_CREDENTIAL = "RICTADNI_API_KEY"  ## Hold environment name binary reads credential from first.
  KEY_WORKSPACE = "RICTADNI_WORKSPACE"  ## Hold environment name binary reads workspace from.
  KEY_SETTINGS = "RICTADNI_SETTINGS"  ## Hold environment name binary reads path of settings from.
  KEY_FOLDER = "XDG_CONFIG_HOME"  ## Hold environment name system keeps folder of configuration in.
  OPENING_KEY = "RICTADNI_"  ## Hold opening of each environment name binary reads.
  OPENING_KEY_OLD = "LOJBAN_TAGGER_"
    ## Hold opening binary reads where name of `OPENING_KEY` is unset: opening before rename (#946).
  KEY_BASE = "ANTHROPIC_BASE_URL"
    ## Hold environment name agent reads endpoint from; binary never does.
  LUT_KEY_CREDENTIAL_BY_SERVICE: array[Service, string] =
    ["ANTHROPIC_API_KEY", "OPENROUTER_API_KEY", ""]
    ## Hold usual name of credential of each service, which binary reads second; `chat` has none.
  NAMES_CREDENTIAL = @[KEY_CREDENTIAL] & @LUT_KEY_CREDENTIAL_BY_SERVICE.filterIt(it.len > 0)
    ## Hold variables binary reads credential from, under any service.
  NAMES_PROXY = ["HTTPS_PROXY", "HTTP_PROXY", "NO_PROXY", "http_proxy", "https_proxy", "no_proxy"]
    ## Hold proxy variables, in both cases curl and host set.

  #  Hold variables each run blanks where test gives no value.
  #    Each binary reads, old name of each too, and every proxy.
  NAMES_BLANK = block:
    let names = @[KEY_EFFORT, KEY_ENDPOINT, KEY_MODEL, KEY_SERVICE, KEY_WORKSPACE] &
        NAMES_CREDENTIAL & @NAMES_PROXY
    names & names.filterIt(it.startsWith(OPENING_KEY)).mapIt(it.replace(OPENING_KEY,
        OPENING_KEY_OLD))
  MS_POLL = 5
    ## Bound milliseconds `poll` waits for event while child runs.
    ##   Exit of child ends loop, so no verdict reads time.
  CREDENTIAL_SUITE = "credential-for-suite"  ## Hold credential live and record runs carry.
  WORKSPACE_LONG = "wrkspc_" & "a".repeat(122)  ## Hold workspace of 129 bytes, one past cap.
  PROBLEM_WORKSPACE = "Workspace should open with `wrkspc_` and hold at most 128 bytes of " &
      "visible ASCII; got "
    ## Hold opening of problem binary gives where it refuses workspace of `claude`.
  MODEL_SUITE = "model-of-suite"  ## Hold model runs name where service has none, or default moves.
  MODEL_SERVED = "model-served"  ## Hold model reply names where it is not model asked.
  GLOSS_SUITE = "gloss of suite"  ## Hold gloss answers give where test names none.
  CONFIDENCE_SUITE = 80  ## Hold confidence each tag of answer of suite gives.
  LABEL_SUITE = "documented shape, built in suite"  ## Hold label of exchanges suite builds itself.
  LABEL_DATED = "recorded yyyy-MM-dd"
    ## Hold label as long as one record writes, sizing file it writes.
  PATH_SERVICE = "/v1/messages"  ## Hold path fake service answers at.
  STATUS_MISSING = 404  ## Hold status server answers where no route names target.
  TEXT_GIVEN = "datnyvreji"  ## Hold text reading as tag already, i.e. `datni+vreji`.
  OUTPUT_GIVEN = "datni\nvreji\n"  ## Hold gismu binary prints for `TEXT_GIVEN`, one to line.
  TEXT_GIVEN_LONG = "lotconrotybanbalbapybembedbejbesybefybevbixybimbolbogbotmlatu"
    ## Hold text reading as tag of 18 words in 61 bytes, which binary rendered without bound.
    ##   Sibling of `TEXT_GIVEN_LONG` in `test_suggestions.nim` (II.9).
    ##   Each suite runs alone, and import of one by other would run its tests too, so copy is
    ##       forced.
  PIECE_PAGE = "Alice was beginning to get very tired. "  ## Hold text large page repeats.
  SAMPLES_REPLAY = 200  ## Count random replays wiring law reads, seeded.
  FLOOR_REPLAYED = 180
    ## Bound from below random replays whose text reads as no tag and holds visible character.
    ##   199 read at seed `0`.
  FLOOR_SUGGESTED = 70  ## Bound from below random replays printing gismu; 92 read at seed `0`.
  FLOOR_REFUSED = 90  ## Bound from below random replays keeping none; 107 read at seed `0`.
  FLOOR_CUT = 8  ## Bound from below random replays whose passage is cut; 12 read at seed `0`.
  SAMPLES_GIVEN = 200  ## Count random texts given shortcut law reads, seeded.
  FLOOR_GIVEN = 100  ## Bound from below random texts read as tag; 128 read at seed `0`.
  FLOOR_ASKED = 55  ## Bound from below random texts sent to service; 72 read at seed `0`.
  SAMPLES_FLAGS = 100  ## Count random flags usage law reads, seeded.
  FLOOR_FLAGS = 80
    ## Bound from below random flags refused, past guard of flags usage takes; 99 read at seed `0`.
  FLOOR_FLAGS_AFTER = 40
    ## Bound from below random flags after first word of text; 60 read at seed `0`.
  PIECES_FLAG = ["-", "h", "help", "record", "replay", ":", "=", " ", "dir", "R", "\xC3\xA9", "\t"]
    ## Hold pieces random flag joins after its `-`.
    ##   Dashes, names of help and of modes, and their separators and wrong ones.
    ##   Directory, capital, multibyte and whitespace.
  SAMPLES_BLANK = 100  ## Count random texts of one to three code points blank law reads, seeded.
  FLOOR_BLANK = 50  ## Bound from below random texts `isBlank` reads as blank; 65 read at seed `0`.
  FLOOR_VISIBLE = 25
    ## Bound from below random texts holding visible character; 35 read at seed `0`.
  CODE_LOW_MAX = 0x3100
    ## Bound from above code point of low run random texts draw from.
    ##   C0, Latin, C1, general punctuation, spaces and marks up to ideographic space.
    ##   No zero, which no argument carries.
  CODES_HIGH = [0xFEFF, 0xFFFD, 0x1F600]
    ## Hold code points past low run random texts draw too: byte order mark, replacement, emoji.
  PADS_BLANK = [" ", "\xC2\xA0", "\xE3\x80\x80"]
    ## Hold blank characters of one, two and three bytes padding text up to cut of passage.
    ##   Space, NBSP and ideographic space.
  TAILS_VISIBLE = ["c", "\xC3\xA9", "\xE2\x82\xAC", "\xF0\x9F\x98\x80"]
    ## Hold visible characters of one to four bytes standing after pad: before cut, across it,
    ##   past it.
  OFFSETS_CUT = -4..4
    ## Hold bytes each pad reaches past `BYTES_PASSAGE_MAX`, rounded down to whole characters.
    ##   With 3 pads, 4 tails and 2 routes, 216 runs, exhaustive over alignments of tail to cut.
  BYTES_SPARSE = 8_589_934_592
    ## Hold bytes of sparse exchange and input, i.e. 8 GiB, past every cap; sparse, so disk
    ##   holds none.
  DEVICE_FULL = "/dev/full"  ## Hold device that refuses each byte, as full disk does.
  BLOCKS_BOUND = 3
    ## Bound file that system takes, in blocks of `ulimit`, i.e. 1,536 bytes, or 3,072 in some
    ##   shells; report goes to file too, and stays below.
  SENTENCE_PAGE = "Alice was reading a book by the river. "  ## Hold what page says over and over.
  COUNT_SENTENCES = 90  ## Count sentences of page whose exchange is between bound and 4,096 bytes.
  KIB_ADDRESS_MAX = 1_048_576
    ## Bound address space of run holding memory bounds, in KiB, i.e. 1 GiB.
    ##   64 MiB served binary measured 2026-10-30, debug build on x86-64; read whole, sparse file
    ##       passes it.
  WORDS_PASSAGE = [
    "Alice", "was", "tired", "mi", "ciska", "<passage>", "</passage>", "&amp;", "\"sister\"",
    "it's", "line\nbreak", "tab\there", "caf\xC3\xA9", "\xE2\x80\xA6", "\xC4\x89u", "\xFF",
    "\xE2\x80", "\xED\xA0\x80", "\x01", "\x7F", "\xE2\x80\xAE",
  ]
    ## Hold words random passages draw.
    ##   Markup, quotes, line breaks, multibyte, ill-formed bytes, control and bidirectional marks,
    ##       lojban.
    ##   No zero byte, which no argument carries.
  PIECE_LONG = "Alice \xC3\xA9 "
    ## Hold text long passage repeats: ASCII, then two bytes of one rune.
  COUNT_LONG_MIN = BYTES_PASSAGE_MAX div PIECE_LONG.len + 1
    ## Bound from below pieces long passage holds, so it outgrows `BYTES_PASSAGE_MAX`.
  COUNT_LONG_EXTRA = 400  ## Bound pieces long passage holds past `COUNT_LONG_MIN`.
  WORDS_ANSWER = [
    "cukta", "datni", "vreji", "ciska", "xatra", "pixra", "tatpi", "brodi", "se", "nu", "na'e",
    "datnyvei", "Ciska", " ci,ska ", "datna", "qwzx", "lo",
  ]
    ## Hold words random answers draw: gismu, cmavo, lujvo, folded spellings, and words
    ##   reader refuses.
  GLOSSES = [GLOSS_SUITE, "  gloss \t spaced  ", "gloss \xE2\x80\xAE reversed"]
    ## Hold glosses random answers give: plain, spaced, and holding bidirectional mark.
  STATUSES_ERROR = [400, 401, 413, 429, 500, 529]  ## Hold statuses random error replies take.
  LUT_REASON_DECLINED_BY_SERVICE: array[Service, string] =
    ["refusal", "content_filter", "content_filter"]
    ## Stop reason of reply declining in wire format of each service.
  LUT_REASON_TRUNCATED_BY_SERVICE: array[Service, string] = ["max_tokens", "length", "length"]
    ## Stop reason of reply stopped at limit in wire format of each service.
  BODIES_MALFORMED = ["", "not json", "[]", "{\"tags\": [{\"gismu\": \"ciska\"}"]
    ## Hold bodies of 2xx reply reading as no reply of either wire format.
  BODY_ERROR_INSIDE = """{"error":{"code":502,"message":"provider down"}}"""
    ## Hold body of 200 OpenRouter gives where provider fails after it accepts request, as
    ##   review found.
  BODY_FLAGGED = "{\"error\":{\"code\":403,\"message\":\"Flagged\",\"metadata\":" &
      "{\"error_type\":\"content_policy_violation\"}}}"
    ## Hold body of moderation envelope OpenRouter gives, by status 403 or inside 200, as
    ##   recheck found.
  BODY_GATEWAY = "<html><body><h1>Gateway maintenance</h1></body></html>"
    ## Hold body of page gateway gives in place of service, holding no JSON object, as
    ##   recheck found.
  BODY_CODED = "\x1F\x8B\x08"
    ## Hold opening bytes of gzip, which error of gateway may come coded in.
  LABEL_FOUND = "evil \e[31mred\e[0m \u202Eabc"
    ## Hold label suite review found printed raw: escape sequences, then right-to-left override.

  #  Hold label holding each code point below U+00A0 report escapes: C0 but line feed, `DEL`, C1.
  LABEL_CONTROLS = block:
    var label = "controls "
    for code in 0x00..0x9F:
      if code in 0x20..0x7E or code == 0x0A: continue
      label.add (if code < 0x80: $char(code) else: "\xC2" & char(code))
    label
  LABELS_UNPRINTABLE = [
    LABEL_FOUND,
    LABEL_CONTROLS,
    "marks \u061C \u200E \u200F \u202A \u202B \u202C \u202D \u202E \u2066 \u2067 \u2068 \u2069",
    "ill-formed \xFF \xE2\x80 \xED\xA0\x80 \xC0\xAF",
    "\xC3\xA9".repeat(RUNES_SHOWN + 1),
  ]
    ## Hold labels note makes printable or cuts.
    ##   As found, controls, every bidirectional mark, ill-formed UTF-8, and one character past
    ##       `RUNES_SHOWN`.
  LABELS = @[LABEL_MESSAGES, LABEL_CHAT, LABEL_SUITE, "recorded 2026-10-29", ""] &
      @LABELS_UNPRINTABLE
    ## Hold labels random exchanges carry: documented shapes, date, empty, and each unprintable.
  CHARACTERS_CONTROL = {'\x00'..'\x09', '\x0B'..'\x1F', '\x7F'}
    ## Hold bytes of C0 but line feed, and `DEL`, which act on terminal; no report holds one.
  GISMU_GIVEN = ["cukta", "datni", "gerku", "pixra", "tatpi", "vreji", "xatra"]
    ## Hold gismu random texts given join into tag.
  TEXTS_ASKED = [
    "se", "lo", "file", "lojban", "mi ciska lo xatra", "datni+vreji", "datni vreji", "datna",
    "cihska", "qwzx",
  ]
    ## Hold texts reading as no tag.
    ##   Cmavo alone, English, lojban prose, tanru joined by `+` or by space, unlisted word, unknown
    ##       letter.
  USERS_REDIRECT = ["", "alice@", "alice:SECRET-PASSWORD@"]
    ## Hold user parts redirect URLs hold: none, name alone, and name with password.
  QUERIES_REDIRECT = ["", "?", "?access_token=SECRET-TOKEN"]
    ## Hold queries redirect URLs hold: none, empty, and token of capability URL.
  FRAGMENTS_REDIRECT = ["", "#", "#SECRET-FRAGMENT"]
    ## Hold fragments redirect URLs hold: none, empty, and token.
  SCHEMES_REDIRECT = [("http", true), ("https", true), ("http", false), ("ftp", false)]
    ## Hold scheme of redirect URL beside whether it loops.
    ##   Loop by http and by https; else location refused, falling from https to http, or naming
    ##       ftp.
  OPENINGS_PORT = ["http://127.0.0.1:", "https://example.org:", "HTTP://[::1]:"]
    ## Hold openings of URL argument before its port: each scheme, in either case, and each kind
    ##   of host.
  PORTS_URL = [
    ("", true), ("0", false), ("1", true), ("00080", true), ("65535", true), ("65536", false),
    ("65616", false), ("70000", false), ("99999", false), ("109821", false), ("000080", false),
    ("8a", false), ("-1", false),
  ]
    ## Hold ports of URL argument at bounds of one to five digits from 1 to 65535.
    ##   Beside each stands whether `isURL` takes it.
    ##   None, zero, five digits with zeros leading, past 65535, case as found, six digits, no
    ##       digits.
    ##   Bounds of `PORTS_PROXY` in `test_exchanges.nim`, since neither suite imports other (II.9).
  SAMPLES_PORTS = 100  ## Count random URL arguments port law reads, seeded.
  FLOOR_PORTS_TAKEN = 15
    ## Bound from below random URL arguments whose port is taken; 22 read at seed `0`.
  FLOOR_PORTS_REFUSED = 60
    ## Bound from below random URL arguments whose port is refused; 78 read at seed `0`.
  OPENINGS_ENDPOINT = [
    ("https://api.example.org:", true), ("HTTPS://api.example.org:", true),
    ("http://127.0.0.1:", true), ("http://[::1]:", true), ("http://api.example.org:", false),
  ]
    ## Hold openings of endpoint before its port, beside whether URL may carry credential.
    ##   Https in either case, http to loopback address of each kind, and http to other host.
  PROBLEM_ENDPOINT_PORT = "Endpoint should name port of one to five digits from 1 to 65535, " &
      "or none; got "
    ## Hold opening of problem binary gives where port of endpoint is refused, whatever its scheme.
  PROBLEM_ENDPOINT_URL = "Endpoint should be http or https URL with host and no whitespace; got "
    ## Hold opening of problem binary gives where endpoint is not shaped as URL, authority aside.
  PROBLEM_ENDPOINT_AUTHORITY = "Endpoint should name host and port as RFC 3986 section 3.2 " &
      "splits them; got "
    ## Hold opening of problem binary gives where authority of endpoint fails past its port alone.
  PROBLEM_ENDPOINT_SCHEME = "Endpoint should be https, or http to loopback host; got "
    ## Hold opening of problem binary gives where endpoint is URL that may not carry credential.
  USERS_AUTHORITY = [("", true), ("alice@", true), ("user[1]@", false)]
    ## Hold user parts of authority beside whether RFC 3986 section 3.2 splits them.
    ##   None, name, and name holding bracket, as recheck found.
  HOSTS_AUTHORITY = [
    ("example.org", true), ("127.0.0.1", true), ("[::1]", true), ("[example.org]", false),
    ("[127.0.0.1]", false), ("[v1.fe]", false), ("[::1%25lo]", false), ("exa]mple.org", false),
    ("[::1", false),
  ]
    ## Hold hosts of authority beside whether `isURL` takes them.
    ##   Name, IPv4 and IPv6 address.
    ##   Brackets holding name or IPv4 address, IPvFuture, zone, stray bracket, and bracket left
    ##       open.
  PORTS_AUTHORITY = [("", true), (":8080", true), (":99999", false), (":80:90", false)]
    ## Hold ports of authority beside whether `isURL` takes them.
    ##   None, taken, past 65535, and two colons `std/uri` joins.
    ##   Bounds of each port stand in `PORTS_URL`.



#[ Replies ]#

func example(name: string): Example =
  ## Find worked example of `tools/examples.nim` by name.
  for one in EXAMPLES:
    if one.name == name: return one
  raise newException(KeyError, "Worked example should be in `EXAMPLES`; got `" & name & "`.")


func escapedSuite(text: string): string =
  ## Escape text for content of element, as server of tag page escapes it.
  ##   Sibling of `escapeMarkup` of `suggestions.nim`, written apart so test reads no code it tests.
  ##   Copy in `test_page.nim` (II.9).
  text.multiReplace(("&", "&amp;"), ("<", "&lt;"), (">", "&gt;"), ("\"", "&quot;"))


func urlLoopback(port: int, path: string): string =
  ## Build URL of path on `127.0.0.1` at port.
  "http://127.0.0.1:" & $port & path


func toSettings(service: Service, port: int): Settings =
  ## Build default settings of service sending to fake service at port.
  ##   `chat`, which has no model by default, names `MODEL_SUITE`.
  result = service.toSettings
  result.endpoint = urlLoopback(port, PATH_SERVICE)
  if service == Service.Chat: result.model = MODEL_SUITE


func toEnvironment(settings: Settings): seq[(string, string)] =
  ## Name settings in environment as binary reads them, beside credential of suite.
  result = @[
    (KEY_SERVICE, $settings.service),
    (KEY_ENDPOINT, settings.endpoint),
    (KEY_MODEL, settings.model),
    (KEY_CREDENTIAL, CREDENTIAL_SUITE),
  ]
  if settings.effort.isSome: result.add (KEY_EFFORT, $settings.effort.get)


func toAnswer(words: openArray[string], gloss: string = GLOSS_SUITE): string =
  ## Render answer of schema naming each word as gismu of one tag, in order, as model gives it.
  $ %*{"tags": words.mapIt(%*{"gismu": it, "gloss": gloss, "confidence": CONFIDENCE_SUITE})}


func toReplyAnswer(service: Service; answer, model: string): Reply =
  ## Wrap answer in reply of wire format of service, as worked examples do.
  if service == Service.Claude: toReplyMessages(answer, model) else: toReplyChat(answer, model)


func toReplyError(service: Service, status: int): Reply =
  ## Build error reply in wire format of service: envelope of Messages API or of chat completion.
  let body =
    if service == Service.Claude:
      %*{"type": "error", "error": {"type": "overloaded_error", "message": "Overloaded"}}
    else: %*{"error": {"message": "Provider returned error", "code": status}}
  Reply(status: status, content_type: "application/json", body: $body)


func toReplyStopped(service: Service; reason, model: string): Reply =
  ## Build 2xx reply in wire format of service stopping for reason, holding no answer.
  let body =
    if service == Service.Claude:
      %*{
        "id": "msg_suite", "type": "message", "role": "assistant", "model": model, "content": [],
        "stop_reason": reason, "stop_sequence": nil, "stop_details": {"category": "cyber"},
      }
    else:
      %*{
        "id": "gen-suite", "object": "chat.completion", "model": model,
        "choices": [{
          "index": 0, "finish_reason": reason,
          "message": {"role": "assistant", "content": nil, "refusal": nil},
        }],
      }
  Reply(status: 200, content_type: "application/json", body: $body)


func toReplyRefused(service: Service, model: string): Reply =
  ## Build 200 reply in wire format of service refusing in words.
  ##   Stop details naming category, model to retry and explanation for `claude`, as recheck found
  ##       it.
  ##   Refusal text of message for chat formats.
  let body =
    if service == Service.Claude:
      %*{
        "id": "msg_suite", "type": "message", "role": "assistant", "model": model, "content": [],
        "stop_reason": "refusal", "stop_sequence": nil,
        "stop_details": {
          "type": "refusal", "category": "cyber", "recommended_model": "claude-opus-4-8",
          "explanation": "This request was declined because it could enable cyber harm.",
        },
      }
    else:
      %*{
        "id": "gen-suite", "object": "chat.completion", "model": model,
        "choices": [{
          "index": 0, "finish_reason": "stop",
          "message": {"role": "assistant", "content": nil, "refusal": "I cannot help with that."},
        }],
      }
  Reply(status: 200, content_type: "application/json", body: $body)


func toReplies(service: Service, model: string): seq[Reply] =
  ## Build reply of each outcome `readReply` gives, in wire format of service.
  ##   Gismu kept, error by status, error inside 2xx, choice ending in error, and redirect.
  ##   Refusal, stop at limit, and body of no reply.
  ##   Answer whose every tag is dropped, or whose cmavo is dropped beside gismu kept.
  ##   Answer whose gismu repeats past cap, or whose tag is no object.
  ##   Then each shape recheck found replayed.
  ##     Refusal in words, page of gateway, and moderation envelope by status and inside 200.
  ##     Error coded in gzip.
  @[
    toReplyAnswer(service, toAnswer(["xatra", "ciska"]), model),
    toReplyError(service, 401),
    toReplyError(service, 529),
    Reply(status: 200, content_type: "application/json", body: BODY_ERROR_INSIDE),
    toReplyStopped(service, "error", model),
    Reply(status: 307, location: "/elsewhere"),
    toReplyStopped(service, LUT_REASON_DECLINED_BY_SERVICE[service], model),
    toReplyStopped(service, LUT_REASON_TRUNCATED_BY_SERVICE[service], model),
    Reply(status: 200, content_type: "application/json", body: "not json"),
    toReplyAnswer(service, toAnswer(["datna"]), model),
    toReplyAnswer(service, toAnswer(["ciska", "se"]), model),
    toReplyAnswer(service, newSeqWith(COUNT_TAGS_MAX + 1, "ciska").toAnswer, model),
    toReplyAnswer(service, "{\"tags\":[7]}", model),
    toReplyRefused(service, model),
    Reply(status: 200, content_type: "text/html", body: BODY_GATEWAY),
    Reply(status: 403, content_type: "application/json", body: BODY_FLAGGED),
    Reply(status: 200, content_type: "application/json", body: BODY_FLAGGED),
    Reply(status: 502, content_type: "text/html", content_encoding: "gzip", body: BODY_CODED),
  ]



#[ Servers ]#

func toMessage(reply: Reply): string =
  ## Render reply as server writes it.
  ##   Status line with no reason, each header reply holds, length, close, then whole body.
  result = "HTTP/1.1 " & $reply.status & " \r\n"
  for (name, value) in [
    ("content-type", reply.content_type),
    ("content-encoding", reply.content_encoding),
    ("location", reply.location),
  ]:
    if value.len > 0: result.add name & ": " & value & "\r\n"
  result.add "content-length: " & $reply.body.len & "\r\nconnection: close\r\n\r\n" & reply.body


func values(heard: Heard, name: string): seq[string] =
  ## Read value of each header line naming `name`, compared without case.
  for i in 1..<heard.lines.len:
    let at = heard.lines[i].find(": ")
    if at > 0 and heard.lines[i][0..<at].toLowerAscii == name.toLowerAscii:
      result.add heard.lines[i][at+2 .. ^1]


func target(heard: Heard): string =
  ## Read target request line names: path, absolute URL sent through proxy, or host of tunnel.
  let words = heard.lines[0].split(' ')
  if words.len > 1: words[1] else: ""


proc answerClient(server: Server, client: AsyncSocket) {.async.} =
  ## Read one request of client, keep it, and answer reply its target routes to.
  var heard: Heard
  while true:
    let line = await client.recvLine()
    if line in ["", "\r\n"]: break
    heard.lines.add line
  if heard.lines.len == 0: return
  let lengths = heard.values("content-length")
  if lengths.len > 0: heard.body = await client.recv(lengths[0].parseInt)
  server.heard.add heard
  var reply = Reply(status: STATUS_MISSING)
  for (target, routed) in server.routes:
    if target == heard.target: reply = routed
  await client.send(reply.toMessage)


proc acceptClients(server: Server) {.async.} =
  ## Accept clients until listener closes, answering each in turn, then closing it.
  while true:
    var client: AsyncSocket
    try:
      client = await server.socket.accept()
    except CatchableError:
      return  # listener closed
    try:
      await server.answerClient(client)
    except CatchableError:
      discard  # client gone mid answer; its run, not server, holds verdict
    client.close()


proc startServer(routes: seq[(string, Reply)] = @[]): Server =
  ## Start server on `127.0.0.1` at port system chooses, answering routes until `stopServer`.
  result = Server(socket: newAsyncSocket(), routes: routes)
  result.socket.setSockOpt(OptReuseAddr, true)
  result.socket.bindAddr(Port(0), "127.0.0.1")
  result.socket.listen()
  result.port = int(result.socket.getLocalAddr[1])
  result.accepting = result.acceptClients


proc stopServer(server: Server) =
  ## Close listener, then drive loop until loop accepting clients ends.
  server.socket.close()
  waitFor server.accepting


proc bindRefusing(): AsyncSocket =
  ## Bind socket on `127.0.0.1` at port system chooses, never listening and never reused.
  ##   So its port refuses each connection, and no other socket takes port, until caller closes it.
  ##   Sibling of `bindRefusing` in `test_exchanges.nim`, which binds same refusing socket (II.9).
  result = newAsyncSocket()
  result.bindAddr(Port(0), "127.0.0.1")



#[ Runs ]#

func toKeyOld(key: string): string =
  ## Name binary reads where `key` is unset or empty: `key` under opening before rename (#946).
  key.replace(OPENING_KEY, OPENING_KEY_OLD)


func toPrefix(environment: openArray[(string, string)]): string =
  ## Render shell prefix.
  ##   Each name of `NAMES_BLANK` blank unless environment gives it value, then each other name
  ##       environment gives.
  ##   Later value of one name wins.
  var assignments = NAMES_BLANK.mapIt((it, ""))
  for (name, value) in environment:
    let at = assignments.mapIt(it[0]).find(name)
    if at < 0: assignments.add (name, value)
    else: assignments[at][1] = value
  assignments.mapIt(it[0] & "=" & quoteShell(it[1])).join(" ")


proc runLine(
  binary: Binary,
  environment: openArray[(string, string)],
  line: string,
  input = "",
  path_input = "",
  folder = "",
): Exited =
  ## Run shell line in folder, or where suite runs where empty, under environment.
  ##   Sink named at `KEY_BASE` and as proxy of each scheme.
  ##   Standard input read from file holding `input`, or from `path_input` where named.
  ##   Standard output and error stream to files.
  ##   Drive servers by `poll` until child exits.
  ##   Standard input is always file, so run reading it meets end, never pipe left open.
  ##   Folder of configuration is one of suite and stands empty, so file of host never reaches run.
  ##   Environment of test and assignment line opens with win over sink, as later assignment of
  ##       shell does.
  ##   So test naming its own proxy reaches it.
  ##   Sink as proxy meets request that regression lets past replay or refusal, on loopback at once.
  ##   One such is request of default endpoint with exchange missed.
  ##   No third-party host hears it, and no wait rests on network.
  let path_read = if path_input.len > 0: path_input else: binary.path.parentDir / "input"
  if path_input.len == 0: writeFile(path_read, input)
  let
    sink = urlLoopback(binary.sink.port, "")
    path_output = binary.path.parentDir / "output"
    path_report = binary.path.parentDir / "report"
    named = @[
      (KEY_BASE, sink), ("HTTPS_PROXY", sink), ("https_proxy", sink), ("http_proxy", sink),
      (KEY_FOLDER, binary.path.parentDir / "configuration"), (KEY_SETTINGS, ""),
    ]
    command = toPrefix(named & @environment) & " " & line & " <" & quoteShell(path_read) & " >" &
        quoteShell(path_output) & " 2>" & quoteShell(path_report)
    child = startProcess(command, workingDir = folder, options = {poEvalCommand})
  while child.running: poll(MS_POLL)
  result = Exited(
    output: readFile(path_output),
    report: readFile(path_report),
    code: child.waitForExit,
  )
  child.close()


proc run(
  binary: Binary,
  environment: openArray[(string, string)],
  arguments: openArray[string],
  input = "",
  path_input = "",
): Exited =
  ## Run binary with arguments as `runLine` runs line.
  binary.runLine(environment, (@[binary.path] & @arguments).map(quoteShell).join(" "), input,
      path_input)


func requestService(settings: Settings, passage: Passage): string =
  ## Build request of service exchange as binary stamps and keeps it.
  ##   Method and endpoint, then body on next line, so exchange replays for its endpoint alone.
  "POST " & settings.endpoint & "\n" & settings.toBody(passage)


func joinVerbatim(directory, name: string): string =
  ## Join directory and name as binary joins path of exchange file.
  ##   One `/` between them, `..` and `.` kept as written, never dropped as `joinPath` drops them.
  ##   So kernel resolves directory.
  if directory.endsWith('/'): directory & name else: directory & "/" & name


func pathExchange(directory, request: string): string =
  ## Build path binary keeps exchange file of request at: stamp of request, in directory.
  directory.joinVerbatim(request.stamp & ".exchange")


func pathShown(directory, request: string): string =
  ## Render path of exchange of request as refusal and note show it.
  ##   Directory made printable and cut alone, then name holding stamp, whole.
  directory.toPrintable(RUNES_SHOWN).joinVerbatim(request.stamp & ".exchange")


proc writeExchanges(directory: string, exchanges: openArray[Exchange]) =
  ## Write each exchange under stamp of its request, as binary names it, making directory.
  createDir(directory)
  for exchange in exchanges:
    writeFile(pathExchange(directory, exchange.request), exchange.toBytes)


func sizeFilePage(request, content_type, body: string): int =
  ## Count bytes of exchange file record writes for page request, through `toBytes`.
  ##   Reply of 200 to request holds type and body cut at its cap.
  ##   File is labelled as record labels it.
  Exchange(
    label: LABEL_DATED,
    request: request,
    reply: Reply(status: 200, content_type: content_type, body: body, is_cut: true),
  ).toBytes.len


func noteCredential(name: string): string =
  ## Render note naming variable credential was read from.
  "Credential read from `" & name & "`."


func noteReplayed(directory, request, label: string): string =
  ## Render note naming exchange of request replayed, at path shown.
  ##   Then its label made printable and cut, as report makes outside text.
  "Reply replayed from `" & pathShown(directory, request) & "`: " &
      label.toPrintable(RUNES_SHOWN) & "."


func noteWritten(directory, request: string): string =
  ## Render note naming exchange of request written, at path shown.
  "Reply written to `" & pathShown(directory, request) & "`."


func noteLarger(directory, request: string; bytes_file_max: int): string =
  ## Render note naming exchange of request left unwritten.
  ##   It is left unwritten since its file would pass `bytes_file_max`, which replay refuses.
  "Reply should be written to `" & pathShown(directory, request) & "`; got `larger than " &
      $bytes_file_max & " bytes`."


func problemAuthority(url: string): string =
  ## Render problem binary gives for one argument shaped as URL whose authority `isURL` refuses.
  ##   `isURL` refuses it past its port alone.
  ##   Problem names `url`, which caller gives by scheme, host, port and path alone.
  "URL should name host and port as RFC 3986 section 3.2 splits them; got `" & url & "`."


func problemPort(url: string): string =
  ## Render problem binary gives for one argument shaped as URL whose port `isURL` refuses.
  ##   Problem names `url`, which caller gives by scheme, host, port and path alone.
  "URL should name port of one to five digits from 1 to 65535, or none; got `" & url & "`."


func toVerdict(failure: Failure, detail: string): Verdict =
  ## Build verdict failing for reason, detail made printable as binary makes it.
  Verdict(is_kept: false, failure: failure, detail: detail.toPrintable(RUNES_SHOWN))


func toVerdictReplay(detail: string): Verdict =
  ## Build verdict refused with `Replay`, detail as binary renders it: never cut whole.
  Verdict(is_kept: false, failure: Failure.Replay, detail: detail)


func detailMalformed(recorded: Recorded; directory, request: string): string =
  ## Render detail of malformed exchange: problem reader names, period dropped, then path shown.
  var problem = recorded.problem
  problem.removeSuffix('.')
  problem & " at " & pathShown(directory, request)


func toExited(answer: Answer, passage: Passage, model: string, notes: openArray[string]): Exited =
  ## Build `Exited` pure pipeline gives once passage exists.
  ##   Each note, then report of answer.
  ##   Each gismu kept on its own line and exit 0, or nothing and exit 1.
  let kept = answer.verdicts.gismu
  Exited(
    output: kept.mapIt($it & "\n").join,
    report: notes.mapIt(it & "\n").join & answer.toReport(passage, model),
    code: if kept.len > 0: 0 else: 1,
  )


func toExited(verdict: Verdict, passage: Passage, model: string, notes: openArray[string]): Exited =
  ## Build `Exited` of run failing whole once passage exists, as answer holding that refusal alone.
  Answer(verdicts: @[verdict]).toExited(passage, model, notes)


func toExited(verdict: Verdict, notes: openArray[string]): Exited =
  ## Build `Exited` of page that gave no passage: each note, then explanation; exit 1.
  Exited(report: notes.mapIt(it & "\n").join & verdict.explain & "\n", code: 1)


func toExited(failure: Failure, detail: string, notes: openArray[string]): Exited =
  ## Build `Exited` of page that gave no passage, detail made printable as binary makes it.
  toVerdict(failure, detail).toExited(notes)


func toExitedGiven(text: string): Exited =
  ## Build `Exited` of text reading as tag already.
  ##   Each gismu of tag once on its own line, report naming tanru; failure explained alone, exit 1.
  let given = text.readTagGiven.get
  if not given.is_kept: return Exited(report: given.explain & "\n", code: 1)
  Exited(
    output: [given].gismu.mapIt($it & "\n").join,
    report: toReportGiven(text, given.tag),
    code: 0,
  )


func isDate(text: string): bool =
  ## Test text is date as `yyyy-MM-dd` writes it: four digits, two, then two, joined by `-`.
  text.len == 10 and text[4] == '-' and text[7] == '-' and
      (text[0..3] & text[5..6] & text[8..9]).allIt(it in Digits)


func readFramed(text, opening, closing: string): Option[string] =
  ## Read what text holds between opening and closing; `none` where text holds other frame.
  if text.len < opening.len + closing.len or not text.startsWith(opening) or
      not text.endsWith(closing):
    return none(string)
  some(text[opening.len..<text.len-closing.len])



#[ Samples ]#

proc argumentsRandom(): seq[string] =
  ## Draw text given as one to four arguments of one to six words of `WORDS_PASSAGE` each.
  ##   One time in twenty, one argument past `BYTES_PASSAGE_MAX`, so passage is cut.
  if rand(19) == 0: return @[PIECE_LONG.repeat(COUNT_LONG_MIN + rand(COUNT_LONG_EXTRA))]
  for _ in 1..rand(1..4):
    var words: seq[string]
    for _ in 1..rand(1..6): words.add WORDS_PASSAGE.sample
    result.add words.join(" ")


proc replyRandom(service: Service, model: string): Reply =
  ## Draw reply in wire format of service.
  ##   Most often, answer of one to seven tags of `WORDS_ANSWER`, or one time in ten past
  ##       `COUNT_TAGS_MAX`.
  ##   Answer is by model asked or other.
  ##   Else error status, refusal, stop at limit, body of no reply, or answer cut or coded.
  let served = if rand(3) == 0: MODEL_SERVED else: model
  var words: seq[string]
  let count = if rand(9) == 0: rand(COUNT_TAGS_MAX + 1 .. COUNT_TAGS_MAX + 4) else: rand(1..7)
  for _ in 1..count: words.add WORDS_ANSWER.sample
  result = toReplyAnswer(service, toAnswer(words, GLOSSES.sample), served)
  case rand(9)
  of 5: result = toReplyError(service, STATUSES_ERROR.sample)
  of 6: result = toReplyStopped(service, LUT_REASON_DECLINED_BY_SERVICE[service], served)
  of 7: result = toReplyStopped(service, LUT_REASON_TRUNCATED_BY_SERVICE[service], served)
  of 8: result = Reply(status: 200, content_type: "application/json", body: BODIES_MALFORMED.sample)
  of 9:
    if rand(1) == 0: result.is_cut = true
    else: result.content_encoding = "gzip"
  else: discard


proc sampleRandom(endpoint: string): Sample =
  ## Draw random replay: arguments, service, reply in its wire format, and label.
  ##   Service names endpoint, model and effort one time in two each.
  ##   `chat` names endpoint and model always.
  let service = rand(Service)
  result = Sample(
    arguments: argumentsRandom(),
    settings: service.toSettings,
    environment: @[(KEY_SERVICE, $service)],
  )
  if service == Service.Chat or rand(1) == 0:
    result.settings.endpoint = endpoint
    result.environment.add (KEY_ENDPOINT, endpoint)
  if service == Service.Chat or rand(1) == 0:
    result.settings.model = MODEL_SUITE
    result.environment.add (KEY_MODEL, MODEL_SUITE)
  if rand(1) == 0:
    let effort = rand(Effort)
    result.settings.effort = some(effort)
    result.environment.add (KEY_EFFORT, $effort)
  result.reply = replyRandom(service, result.settings.model)
  result.label = LABELS.sample


proc textGivenRandom(): string =
  ## Draw text given.
  ##   Tag of one to three gismu of `GISMU_GIVEN` in form `$` renders.
  ##     Its case, commas or whitespace changed, or padded past `BYTES_ELEMENT_MAX`, one time in
  ##         eight each.
  ##   Else, one time in four, text of `TEXTS_ASKED`.
  if rand(3) == 0: return TEXTS_ASKED.sample
  var words: seq[string]
  for _ in 1..rand(1..3): words.add GISMU_GIVEN.sample
  result = $readTanru(words.join("+")).get
  case rand(7)
  of 0: result = result.toUpperAscii
  of 1: result.insert(",", rand(result.len))
  of 2: result = " " & result & "\t"
  of 3: result.add " ".repeat(BYTES_ELEMENT_MAX)
  else: discard


proc poolSamples(endpoint: string): seq[Sample] =
  ## Draw `SAMPLES_REPLAY` random replays into pool allocated once; caller seeds first.
  result = newSeqOfCap[Sample](SAMPLES_REPLAY)
  for _ in 1..SAMPLES_REPLAY: result.add sampleRandom(endpoint)


proc poolGiven(): seq[string] =
  ## Draw `SAMPLES_GIVEN` random texts given into pool allocated once; caller seeds first.
  result = newSeqOfCap[string](SAMPLES_GIVEN)
  for _ in 1..SAMPLES_GIVEN: result.add textGivenRandom()


proc flagRandom(): string =
  ## Draw flag: `-`, then one to four pieces of `PIECES_FLAG`.
  ##   So it may spell `--`, help, mode with `:`, `=` or space, or none of them.
  result = "-"
  for _ in 1..rand(1..4): result.add PIECES_FLAG.sample


proc poolFlags(directory: string): seq[(seq[string], string, bool)] =
  ## Draw `SAMPLES_FLAGS` random argument lists into pool allocated once.
  ##   Each beside its random flag and whether that flag leads text.
  ##   Flag of replay into directory one time in two, then words `mi` and `ciska`.
  ##   Random flag before them, between them or after them; caller seeds first.
  result = newSeqOfCap[(seq[string], string, bool)](SAMPLES_FLAGS)
  for _ in 1..SAMPLES_FLAGS:
    let
      leading = if rand(1) == 0: @["--replay:" & directory] else: @[]
      flag = flagRandom()
      at = rand(2)
    var words = @["mi", "ciska"]
    words.insert(flag, at)
    result.add (leading & words, flag, at == 0)


proc poolBlank(): seq[string] =
  ## Draw `SAMPLES_BLANK` random texts into pool allocated once.
  ##   One to three code points, each one exported `isBlank` reads as blank three times in four.
  ##     Else any code point drawn; caller seeds first.
  let
    codes = toSeq(1..CODE_LOW_MAX) & @CODES_HIGH
    blanks = codes.filterIt(Rune(it).toUTF8.isBlank)
  result = newSeqOfCap[string](SAMPLES_BLANK)
  for _ in 1..SAMPLES_BLANK:
    var text = ""
    for _ in 1..rand(1..3): text.add Rune(if rand(3) < 3: blanks.sample else: codes.sample).toUTF8
    result.add text


proc poolPorts(): seq[(string, string)] =
  ## Draw `SAMPLES_PORTS` random URL arguments into pool allocated once, each beside its port.
  ##   Opening of `OPENINGS_PORT`, then number up to 999,999, under 70,000 half time, after up to
  ##       two zeros.
  ##   Port is drawn as `poolPorts` of `test_exchanges.nim` draws it (II.9); caller seeds first.
  result = newSeqOfCap[(string, string)](SAMPLES_PORTS)
  for _ in 1..SAMPLES_PORTS:
    let
      opening = OPENINGS_PORT.sample
      number = if rand(1) == 0: rand(70_000) else: rand(999_999)
      port = "0".repeat(rand(2)) & $number
    result.add (opening & port & "/page", port)


func isFlagTaken(flag: string): bool =
  ## Test usage takes flag leading text: `--`, `--nif`, or mode naming nonempty directory; `-` alone
  ##     is passage.
  ##   Flag after first word of text is never taken.
  flag in ["--", "--nif"] or ((flag.startsWith("--record:") or flag.startsWith("--replay:")) and
      flag.len > "--record:".len)


iterator served[T](pool: seq[T]): lent T =
  ## Serve each sample of pool in order, with no copy.
  for i in 0..<pool.len: yield pool[i]



suite "Internal: Suggester":
  let
    directory = getTempDir() / (PREFIX_DIRECTORY & $getCurrentProcessId())
    binary = Binary(path: directory / "suggester", sink: startServer())
  removeDir(directory)
  createDir(directory)
  let (output_compile, code_compile) = execCmdEx(
    quoteShell(NIM) & " c --hints:off -d:ssl --nimcache:" & quoteShell(directory / "cache") &
    " -o:" & quoteShell(binary.path) & " " & quoteShell(PATH_APP),
  )


  test "binary builds from `app/suggester.nim` with TLS, as it ships":
    checkpoint output_compile
    check code_compile == 0  # one command rebuilds, then drives (IX.6)
    check fileExists(binary.path)  # binary written where asked


  test "replay of each worked example prints what pure pipeline gives, under both services":
    for example in EXAMPLES:
      for service in [Service.Claude, Service.OpenRouter]:
        let
          directory_case = directory / "examples" / (example.name & "_" & $service)
          exchanges = example.toExchanges(service)
          expected = toExited(
            service.readReply(exchanges[^1].reply),
            example.toPassage,
            service.toSettings.model,
            exchanges.mapIt(noteReplayed(directory_case, it.request, it.label)),
          )
        writeExchanges(directory_case, exchanges)
        var argument_lists = @[@[example.argument]]
        if example.hops.len == 0: argument_lists.add example.argument.split(' ')
        for arguments in argument_lists:
          let
            replay = @["--replay:" & directory_case]
            exited = binary.run([(KEY_SERVICE, $service)], replay & arguments)
          check exited == expected  # output, report and exit of pure pipeline, notes first
          check exited.output == example.tags.mapIt(it.gismu & "\n").join  # gismu, one to line


  test "`--nif` prints each suggestion as NIF, in place of list, and changes nothing else":
    for example in EXAMPLES:
      let
        directory_case = directory / "examples_nif" / example.name
        replay = "--replay:" & directory_case
        environment = [(KEY_SERVICE, $Service.Claude)]
      writeExchanges(directory_case, example.toExchanges(Service.Claude))
      let
        listed = binary.run(environment, [replay, example.argument])
        nif = binary.run(environment, [replay, "--nif", example.argument])
        read = nif.output.readSuggestions
      check read.is_read
      check read.suggestions.mapIt(($it.gismu, it.gloss, it.confidence)) ==
          example.tags.mapIt((it.gismu, it.gloss, some(it.confidence)))  # each field of answer
      check (nif.report, nif.code) == (listed.report, listed.code)  # same run but for output
      check binary.run(environment, ["--nif", replay, example.argument]) == nif  # in either order
    check binary.run([], ["--nif", "datnyvreji"]).output ==
        "(.nif27)\n(.lang \"rictadni-1\")\n(stidi \"datni\" \"\")\n(stidi \"vreji\" \"\")\n"
        # no service asked, so no gloss and no confidence
    let refused = binary.run([], ["--nif", "ckuckuckuckuckuckucukta"])
    check refused.code == 1 and refused.output == ""  # nothing kept, so nothing printed


  test "server of tag page answers text posted with page holding its replayed report, refuses rest":
    # Real server, real HTTP and real child run, on loopback alone, so test reaches wiring (IX.5).
    let
      example = example("lojban")
      directory_case = directory / "served"
      exchanges = example.toExchanges(Service.Claude)
      page = "<main>" & MARK_TEXT & MARK_MAIN  # Fixture: least page server takes.
      path_page = directory / "served.html"
      expected = toExited(
        Service.Claude.readReply(exchanges[^1].reply),
        example.toPassage,
        Service.Claude.toSettings.model,
        exchanges.mapIt(noteReplayed(directory_case, it.request, it.label)),
      )
      port = block:
        let probe = newSocket()  # Free port of loopback, read once and closed.
        probe.bindAddr(Port(0), "127.0.0.1")
        let found = int(probe.getLocalAddr[1])
        probe.close()
        found
      address = urlLoopback(port, "/")
    writeExchanges(directory_case, exchanges)
    writeFile(path_page, page)
    let child = startProcess(
      binary.path,
      args = ["--replay:" & directory_case,
          "--serve:" & $port],
      env = newStringTable(
        {KEY_SERVICE: $Service.Claude,
        KEY_PAGE: path_page}
      ),
      options = {}
    )

    # Wait until server answers or child exits; each wait ends on event, never on span of time.
    var is_up = false
    while not is_up and child.running:
      try:
        let probe = newSocket()
        probe.connect("127.0.0.1", Port(port))
        probe.close()
        is_up = true
      except OSError: poll(MS_POLL)
    check is_up  # server listens before any request

    # Post text, as page of browser posts it, and read page served back.
    let
      client = newHttpClient()
      shown = page.replace(
        MARK_TEXT,
        MARK_TEXT.replace("></textarea>", ">" & example.argument.escapedSuite & "</textarea>")
      )
      served = client.request(
        address,
        HttpPost,
        body = encodeQuery({"text": example.argument}),
        headers = newHttpHeaders(
          {"Content-Type": "application/x-www-form-urlencoded",
          "Origin": "http://127.0.0.1:" & $port}
        )
      )
    check served.code == Http200
    check served.body == shown.replace(MARK_MAIN, "<pre id=\"served\" hidden data-code=\"0\">" &
        expected.report.escapedSuite & "</pre><pre id=\"served-output\" hidden>" &
        Service.Claude.readReply(exchanges[^1].reply).verdicts.suggestions.toNif.escapedSuite &
        "</pre>" & MARK_MAIN)  # text in box, run of replay whole, suggestions as NIF
    check served.headers["content-security-policy"] == "frame-ancestors 'none'"  # no frame
    check served.headers["x-frame-options"] == "DENY"  # nor in browser that reads no policy
    let given = client.request(address, HttpPost, body = encodeQuery({"text": "purdi"}))
    check "<pre id=\"served\" hidden data-code=\"0\">" in given.body  # tag given exits 0
    check "<pre id=\"served-output\" hidden>" &
        @[Suggestion(gismu: "purdi".word.get)].toNif.escapedSuite & "</pre>" in
        given.body  # its gismu shown, and nothing else
    check client.request(address).body == page  # page itself, as built
    check client.request(address, HttpPost, body = "text=mi",
        headers = newHttpHeaders({"Origin": "https://example.org"})).code ==
        Http403  # page of other site spends no request
    check client.request(address, headers = newHttpHeaders({"Host": "example.org"})).code ==
        Http403  # name rebound to loopback reaches nothing
    check client.request(urlLoopback(port, "/other")).code == Http404  # page alone is served
    client.close()
    child.kill()
    discard child.waitForExit
    child.close()


  test "server of tag page in live mode gives key and file of settings to child of post":
    # Real server and child, live, against fake service on loopback, so key crosses each process.
    let
      text = example("lojban")
      endpoint = startServer()
      settings = Service.Claude.toSettings(endpoint.port)
      path_page = directory / "served_live.html"
      path_settings = directory / "served_live.nif"  # Its effort stands in no variable.
      port = block:
        let probe = newSocket()  # Free port of loopback, read once and closed.
        probe.bindAddr(Port(0), "127.0.0.1")
        let found = int(probe.getLocalAddr[1])
        probe.close()
        found
    endpoint.routes = @[(PATH_SERVICE, toReplyAnswer(Service.Claude, text.answer,
        settings.model))]
    writeFile(path_page, "<main>" & MARK_TEXT & MARK_MAIN)
    writeFile(path_settings, "(rictadni 1 (effort low))")
    var settings_file = settings
    settings_file.effort = some(Effort.Low)
    let child = startProcess(binary.path, args = ["--serve:" & $port], options = {},
        env = newStringTable(settings.toEnvironment.filterIt(it[0] != KEY_EFFORT) &
        @[(KEY_PAGE, path_page), (KEY_SETTINGS, path_settings)]))

    # Fake service answers in this process, so each wait drives loop by `poll`, never blocks.
    var is_up = false
    while not is_up and child.running:
      try:
        let probe = newSocket()
        probe.connect("127.0.0.1", Port(port))
        probe.close()
        is_up = true
      except OSError: poll(MS_POLL)
    check is_up  # server listens before any request
    let
      client = newAsyncHttpClient()
      posted = client.request(urlLoopback(port, "/"), HttpPost,
          body = encodeQuery({"text": text.argument}),
          headers = newHttpHeaders({"Content-Type": "application/x-www-form-urlencoded"}))
    while not posted.finished: poll(MS_POLL)
    let body = waitFor posted.read.body
    check "<pre id=\"served\" hidden data-code=\"0\">" in body  # child ran live, and kept gismu
    check endpoint.heard.len == 1  # child sent one request
    if endpoint.heard.len == 1:
      check endpoint.heard[0].values("authorization") == @["Bearer " & CREDENTIAL_SUITE]
        # key of server environment, as child of post sent it
      check endpoint.heard[0].body == settings_file.toBody(text.toPassage)  # effort of file
    check CREDENTIAL_SUITE notin body  # key never shown on page
    client.close()
    child.kill()
    discard child.waitForExit
    child.close()
    stopServer(endpoint)


  test "server of tag page exits 2 before it listens where settings, replay or port refuse":
    let
      path_page = directory / "served_refused.html"
      taken = newSocket()  # Port of loopback held, so server finds it taken.
    writeFile(path_page, "<main>" & MARK_TEXT & MARK_MAIN)
    taken.bindAddr(Port(0), "127.0.0.1")
    taken.listen()
    let
      port = $int(taken.getLocalAddr[1])
      directory_absent = directory / "absent"
    for (environment, arguments, problem) in [
      (@[(KEY_PAGE, path_page), (KEY_SERVICE, "nope")],
          @["--replay:" & directory, "--serve:" & port],
          "Service should be `claude`, `openrouter` or `chat`; got `nope`"),
      (@[(KEY_PAGE, path_page), (KEY_SERVICE, $Service.Claude)],
          @["--replay:" & directory_absent, "--serve:" & port],
          "Directory of `--replay:` should exist; got `" & directory_absent & "`."),
      (@[(KEY_PAGE, path_page), (KEY_SERVICE, $Service.Claude)], @["--serve:" & port],
          "Credential should be set in `RICTADNI_API_KEY` or `ANTHROPIC_API_KEY`; got ``."),
          # live mode reads key before it listens, as each post would
      (@[(KEY_PAGE, path_page), (KEY_SERVICE, $Service.Claude)],
          @["--replay:" & directory, "--serve:" & port],
          "Port `" & port & "` of loopback should be free; got `"),
    ]:
      let exited = binary.run(environment, arguments)
      check exited.code == 2  # refused before any post runs
      check exited.report.startsWith(problem)  # problem named first
      check "Serving" notin exited.report  # never claims to serve
    taken.close()


  test "flag `--serve` takes port in 1..65535 and no text, else exits 2 before any socket":
    for (arguments, problem) in [
      (@["--serve", "mi"], "`--serve` should take no text, since page posts each; got `mi`."),
      (@["--serve:0"], "Port of `--serve` should be in 1..65535; got `--serve:0`."),
      (@["--serve:65536"], "Port of `--serve` should be in 1..65535; got `--serve:65536`."),
      (@["--serve:x"], "Port of `--serve` should be in 1..65535; got `--serve:x`."),
    ]:
      let exited = binary.run([], arguments)
      check exited.code == 2  # usage error, nothing sent
      check exited.report == problem & "\n" & USAGE  # problem names offending value, then usage


  test "command `examples` prints replays each worked example under any workspace, umask `000` too":
    # Recheck claims regressions-cli-2 and regressions-cli-3, 2026-10-29.
    # Where shell exported workspace, each printed command of `openrouter` exited 2,
    #     ``Workspace should be named for service `claude` alone; got `wrkspc_01AbCdEf` …``.
    # Under umask `000`, each printed command exited 1,
    #     ``Recording should hold this request; got `writable by every user at build/examples`.``.
    let
      folder = directory / "tool"  # Project folder tool runs in, holding `binaries/suggester`.
      previous = umask(Mode(0o000))  # Umask leaving every mode open, so directory made is shared.
    writeExamples(folder / DIRECTORY_EXAMPLES)
    discard umask(previous)
    check getFilePermissions(folder / DIRECTORY_EXAMPLES) == {fpUserRead, fpUserWrite, fpUserExec,
        fpGroupRead, fpGroupExec, fpOthersRead, fpOthersExec}  # 0755 whatever umask, so not shared
    createDir(folder / "binaries")
    createSymlink(binary.path, folder / "binaries" / "suggester")
    createDir(directory / "tool_user" / "rictadni")
    writeFile(directory / "tool_user" / "rictadni" / "settings.nif",
        "(rictadni 1 (service chat) (model \"" & MODEL_SUITE & "\") (effort low))")
    for example in EXAMPLES:
      for service in [Service.Claude, Service.OpenRouter]:
        let exchanges = example.toExchanges(service)
        # Shell sets workspace, under new name and old, and model under old (#946).
        #   File of person names each setting otherwise.
        check binary.runLine([(KEY_WORKSPACE, "wrkspc_01AbCdEf"), (KEY_WORKSPACE.toKeyOld,
            "wrkspc_01AbCdEf"), (KEY_MODEL.toKeyOld, MODEL_SUITE),
            (KEY_FOLDER, directory / "tool_user")], example.toCommand(service),
            folder = folder) == toExited(service.readReply(exchanges[^1].reply),
            example.toPassage, service.toSettings.model, exchanges.mapIt(noteReplayed(
            DIRECTORY_EXAMPLES, it.request, it.label)))  # replayed, though shell and file set them


  test "worked example lacking name, argument or tags does not compile, as rule of data asks":
    check compiles(Example(name: "x", argument: "x",
        tags: @[("cukta", "book", 85)]))  # control: hops empty by right for text, so unmarked
    check not compiles(Example(argument: "x", tags: @[("cukta", "book", 85)]))  # no name
    check not compiles(Example(name: "x", tags: @[("cukta", "book", 85)]))  # no argument
    check not compiles(Example(name: "x", argument: "x"))  # no tags, so no answer to replay


  test "replay of random passage, settings and reply prints what pure pipeline gives":
    randomize(0)
    let
      directory_case = directory / "random"
      replay = @["--replay:" & directory_case]
      endpoint = startServer()
      pool = poolSamples(urlLoopback(endpoint.port, PATH_SERVICE))
    createDir(directory_case)
    var (passed, count_suggested, count_refused, count_cut) = (0, 0, 0, 0)
    for sample in served(pool):
      let text = sample.arguments.join(" ")
      if text.readTagGiven.isSome or text.isBlank:
        continue  # text reading as tag asks nothing, and blank text is usage; laws below
      inc passed
      let
        passage = text.toPassage
        request = requestService(sample.settings, passage)
        path = pathExchange(directory_case, request)
        answer = sample.settings.service.readReply(sample.reply)
      writeFile(path, Exchange(label: sample.label, request: request, reply: sample.reply).toBytes)
      let exited = binary.run(sample.environment, replay & sample.arguments)
      check exited == toExited(answer, passage, sample.settings.model,
          [noteReplayed(directory_case, request, sample.label)])  # settings from environment
      if answer.verdicts.gismu.len > 0: inc count_suggested else: inc count_refused
      if passage.is_cut: inc count_cut
    check endpoint.heard.len == 0  # replay opens no socket
    check passed >= FLOOR_REPLAYED  # guard leaves enough texts sent to service
    check count_suggested >= FLOOR_SUGGESTED  # replies printing gismu are common
    check count_refused >= FLOOR_REFUSED  # replies keeping none are common
    check count_cut >= FLOOR_CUT  # passages past `BYTES_PASSAGE_MAX` occur
    stopServer(endpoint)


  test "text reading as tag prints its gismu and asks nothing, in every mode":
    let
      endpoint = startServer()
      directory_case = directory / "given"
      url_endpoint = urlLoopback(endpoint.port, PATH_SERVICE)
      live = @[(KEY_ENDPOINT, url_endpoint), (KEY_CREDENTIAL, CREDENTIAL_SUITE)]
      expected = Exited(
        output: OUTPUT_GIVEN,
        report: toReportGiven(TEXT_GIVEN, readTag(TEXT_GIVEN).tag),
        code: 0,
      )
    for flags in [@[], @["--record:" & directory_case], @["--replay:" & directory_case]]:
      for environment in [
        newSeq[(string, string)](),  # no credential, which live run would need
        @[(KEY_SERVICE, "bogus")],  # service no run accepts
        live,  # credential and endpoint server counting each request
      ]:
        check binary.run(environment, flags & @[TEXT_GIVEN]) == expected  # gismu, tanru named
    check endpoint.heard.len == 0  # no service asked
    check not dirExists(directory_case)  # no exchange read or written
    stopServer(endpoint)


  test "text reading as tag past `COUNT_WORDS_MAX` words exits 1 with `Long`, reading no setting":
    let expected = Exited(report: toVerdict(Failure.Long, "18").explain & "\n", code: 1)
    check binary.run([(KEY_SERVICE, "bogus")], [TEXT_GIVEN_LONG]) ==
        expected  # review finding logic-1, 2026-10-29: memory grew without bound; service unread


  test "text prints gismu exactly where `readTagGiven` reads it as tag, and asks service else":
    randomize(0)
    let
      directory_case = directory / "asked"  # never made, so exchange of each request misses
      settings = Service.Claude.toSettings
      pool = poolGiven()
    var (count_given, count_asked) = (0, 0)
    for text in served(pool):
      let exited = binary.run([], ["--replay:" & directory_case, text])
      if text.readTagGiven.isSome:
        inc count_given
        check exited == text.toExitedGiven  # gismu alone, no service asked
        continue
      inc count_asked
      let
        passage = text.toPassage
        shown = pathShown(directory_case, requestService(settings, passage))
      check exited == toExited(toVerdictReplay("missing at " & shown), passage,
          settings.model, [])  # sent to service, whose exchange is missing
    check count_given >= FLOOR_GIVEN  # texts reading as tag are common
    check count_asked >= FLOOR_ASKED  # texts sent to service are common


  test "replay reads no credential and opens no socket, so endpoint and proxy hear nothing":
    let (endpoint, proxy) = (startServer(), startServer())
    for example in EXAMPLES:
      for service in [Service.Claude, Service.OpenRouter]:
        let directory_case = directory / "unread" / (example.name & "_" & $service)
        var
          settings = service.toSettings
          exchanges = example.toExchanges(service)
        settings.endpoint = urlLoopback(endpoint.port, PATH_SERVICE)
        exchanges[^1].request = requestService(settings, example.toPassage)  # endpoint named
        writeExchanges(directory_case, exchanges)
        let exited = binary.run(
          [
            (KEY_SERVICE, $service),
            (KEY_ENDPOINT, urlLoopback(endpoint.port, PATH_SERVICE)),
            (KEY_CREDENTIAL, "sk-ant-\rrefused"),
            (LUT_KEY_CREDENTIAL_BY_SERVICE[service], "sk-or-\rrefused"),
            ("https_proxy", urlLoopback(proxy.port, "")),
            ("http_proxy", urlLoopback(proxy.port, "")),
          ],
          ["--replay:" & directory_case, example.argument],
        )
        check exited.code == 0  # gismu printed, though live run refuses both credentials
        check exited.output == example.tags.mapIt(it.gismu & "\n").join  # gismu of exchanges
        check "Credential" notin exited.report  # no credential read, so none named
    check endpoint.heard.len == 0  # no socket to endpoint
    check proxy.heard.len == 0  # nor to proxy, for page or service
    stopServer(endpoint)
    stopServer(proxy)


  test "missing exchange exits 1 naming file under stamp of request":
    let
      directory_case = directory / "missing"  # never made
      (text, page) = (example("lojban"), example("page"))
      settings = Service.Claude.toSettings
      passage = text.argument.toPassage
      shown_text = pathShown(directory_case, requestService(settings, passage))
      shown_page = pathShown(directory_case, "GET " & page.argument)
    check binary.run([], ["--replay:" & directory_case, text.argument]) ==
        toExited(toVerdictReplay("missing at " & shown_text), passage, settings.model,
        [])  # problem, then stamp of service request named
    check binary.run([], ["--replay:" & directory_case, page.argument]) ==
        toExited(toVerdictReplay("missing at " & shown_page), [])  # stamp of first hop
    check not dirExists(directory_case)  # replay makes nothing
    let
      directory_hops = directory / "hops"
      hops = page.toExchanges(Service.Claude)[0 ..< ^1]
      passage_hops = page.toPassage
      shown_service = pathShown(directory_hops, requestService(settings, passage_hops))
    writeExchanges(directory_hops, hops)
    check binary.run([], ["--replay:" & directory_hops, page.argument]) ==
        toExited(toVerdictReplay("missing at " & shown_service), passage_hops,
        settings.model, hops.mapIt(noteReplayed(directory_hops, it.request,
        it.label)))  # each hop replayed, then stamp of service request named


  test "exchange malformed or holding other request exits 1 naming file and fault":
    let
      directory_case = directory / "malformed"
      text = example("lojban")
      settings = Service.Claude.toSettings
      passage = text.argument.toPassage
      request = requestService(settings, passage)
      path = pathExchange(directory_case, request)
      reply = toReplyMessages(text.answer, settings.model)
      whole = Exchange(label: LABEL_SUITE, request: request, reply: reply).toBytes
    createDir(directory_case)
    for malformed in [
      "",  # empty
      "lojban_tagger exchange 1" & whole[whole.find('\n') .. ^1],  # format line of version 1
      whole[0 ..< ^2],  # cut
      whole & "\n",  # byte appended
      whole[0 ..< ^1] & char(ord(whole[^1]) xor 1),  # bit of message changed
    ]:
      writeFile(path, malformed)
      let recorded = malformed.readExchange
      check not recorded.is_read  # file malformed
      if recorded.is_read: continue
      check binary.run([], ["--replay:" & directory_case, text.argument]) ==
          toExited(detailMalformed(recorded, directory_case, request).toVerdictReplay,
          passage, settings.model, [])  # problem of reader, then path
    writeFile(path, Exchange(label: LABEL_SUITE, request: "POST {}", reply: reply).toBytes)
    check binary.run([], ["--replay:" & directory_case, text.argument]) ==
        toExited(toVerdictReplay("other request at " & pathShown(directory_case,
        request)), passage, settings.model, [])  # stamp alone never matches, whole request does


  test "refusal of exchange names problem, then path whose directory alone is cut":
    # Review finding logic-10, 2026-10-29.
    # Detail was path then problem, cut whole at `RUNES_SHOWN`, so long directory hid stamp and
    #     problem.
    let
      server = startServer()
      settings = Service.Claude.toSettings(server.port)
      text = example("lojban")
      passage = text.argument.toPassage
      request = requestService(settings, passage)
      reply = toReplyMessages(text.answer, settings.model)
      long = directory / "long" / "d".repeat(99) / "e".repeat(99) / "f".repeat(99)
      name = request.stamp & ".exchange"
      below = long / "file" / "below"  # file in way of directory record makes
      replay = ["--replay:" & long, text.argument]
    server.routes = @[(PATH_SERVICE, reply)]
    check long.len >= 300  # directory name of 300 characters, past `RUNES_SHOWN`
    let missing = binary.run(settings.toEnvironment, replay)
    check missing == toExited(toVerdictReplay("missing at " & pathShown(long, request)),
        passage, settings.model, [])  # `--replay:<long directory> 'mi ciska lo xatra'`
    createDir(long)
    writeFile(long / name, Exchange(label: LABEL_SUITE, request: "POST {}", reply: reply).toBytes)
    let other = binary.run(settings.toEnvironment, replay)
    check other == toExited(toVerdictReplay("other request at " & pathShown(long,
        request)), passage, settings.model, [])  # other request, then path
    writeFile(long / name, "")
    let malformed = binary.run(settings.toEnvironment, replay)
    check malformed == toExited(toVerdictReplay(detailMalformed("".readExchange, long,
        request)), passage, settings.model, [])  # problem of reader, then line and path
    writeFile(below.parentDir, "")
    let unwritable = binary.run(settings.toEnvironment, ["--record:" & below, text.argument])
    check unwritable.report.readFramed(noteCredential(KEY_CREDENTIAL) &
        "\nExchange should hold this request; got `unwritable: ", " at " &
        pathShown(below, request) & "`.\n").isSome  # error of system, then path
    for exited in [missing, other, malformed, unwritable]:
      check exited.code == 1 and name in exited.report  # stamp named whole, past cut
    check server.heard.len == 0  # nothing sent
    stopServer(server)


  test "note of exchange names path whose directory alone is made printable and cut":
    # Report of second suggester ladders, 2026-10-29.
    # Notes of replay, of write and of failed write named path whole and raw, unlike refusal of
    #     exchange.
    let
      server = startServer()
      settings = Service.Claude.toSettings(server.port)
      text = example("lojban")
      passage = text.argument.toPassage
      request = requestService(settings, passage)
      reply = toReplyMessages(text.answer, settings.model)
      answer = Service.Claude.readReply(reply)
      long = directory / "noted" / ("\e[31m" & "d".repeat(99)) / "e".repeat(99) / "f".repeat(99)
      name = request.stamp & ".exchange"
      record = ["--record:" & long, text.argument]
    server.routes = @[(PATH_SERVICE, reply)]
    check long.len >= 300  # directory of 300 characters, past `RUNES_SHOWN`, holding escape
    let written = binary.run(settings.toEnvironment, record)
    check written == toExited(answer, passage, settings.model, [
      noteCredential(KEY_CREDENTIAL),
      noteWritten(long, request),
    ])  # written: directory made printable and cut, then name holding stamp
    let
      label = readFile(long / name).readExchange.exchange.label
      replayed = binary.run(settings.toEnvironment, ["--replay:" & long, text.argument])
    check replayed == toExited(answer, passage, settings.model,
        [noteReplayed(long, request, label)])  # replayed, path shown as written
    removeFile(long / name)
    createDir(long / name)  # directory in way of exchange file, so rename fails after reply
    let
      unwritten = binary.run(settings.toEnvironment, record)
      error = unwritten.report.readFramed(noteCredential(KEY_CREDENTIAL) &
          "\nReply should be written to `" & pathShown(long, request) & "`; got `", "`.\n" &
          answer.toReport(passage, settings.model))
    check error.isSome and error.get.len > 0 and '\n' notin error.get  # path shown, then error
    for exited in [written, replayed, unwritten]:
      check exited.code == 0 and name in exited.report  # gismu kept; stamp named whole, past cut
      check exited.report.allIt(it notin CHARACTERS_CONTROL)  # escape of directory never raw
    check server.heard.len == 2  # record sent twice, replay never
    stopServer(server)


  test "exchange replays for endpoint it was made for alone, as its request names endpoint":
    # Review finding logic-9, 2026-10-29.
    # Request stamped and kept was `POST` and body alone.
    # So reply recorded from one server replayed as reply of other.
    let
      text = example("lojban")
      passage = text.argument.toPassage
      directory_case = directory / "endpoints"
    for service in Service:
      var (settings_a, settings_b) = (service.toSettings, service.toSettings)
      settings_a.endpoint = "https://a.example.org/v1/messages"  # replay sends nothing to either
      settings_b.endpoint = "https://b.example.org/v1/messages"
      if service == Service.Chat: (settings_a.model, settings_b.model) = (MODEL_SUITE, MODEL_SUITE)
      let
        request_a = requestService(settings_a, passage)
        reply = toReplyAnswer(service, text.answer, settings_a.model)
        directory_service = directory_case / $service
        replay = ["--replay:" & directory_service, text.argument]
      writeExchanges(directory_service, [Exchange(label: LABEL_SUITE, request: request_a,
          reply: reply)])
      check binary.run(settings_a.toEnvironment, replay) == toExited(service.readReply(reply),
          passage, settings_a.model, [noteReplayed(directory_service, request_a,
          LABEL_SUITE)])  # endpoint exchange was made for replays it
      check binary.run(settings_b.toEnvironment, replay) == toExited(toVerdictReplay(
          "missing at " & pathShown(directory_service, requestService(settings_b, passage))),
          passage, settings_b.model, [])  # other endpoint misses it, under its own stamp


  test "exchange recorded under session `lojban_tagger` before rename still replays":
    # Review finding F1 of #982.
    # Stamp and compare of replay read whole body, which names session of OpenRouter.
    # So exchange recorded before rename went missing.
    # Reader takes old session too, as D1 on #946 rules, and nothing is written under either
    #     request.
    let
      text = example("lojban")
      passage = text.argument.toPassage
      settings = Service.OpenRouter.toSettings
      request = requestService(settings, passage)
      older = request.replace("\"session_id\":\"rictadni\"", "\"session_id\":\"lojban_tagger\"")
      reply = toReplyAnswer(Service.OpenRouter, text.answer, settings.model)
      bytes = Exchange(label: LABEL_SUITE, request: older, reply: reply).toBytes
    check older != request  # body of OpenRouter names session
    for (mode, notes) in [("replay", newSeq[string]()),
        ("record", @[noteCredential(KEY_CREDENTIAL)])]:
      let directory_case = directory / ("session_old_" & mode)
      createDir(directory_case)
      writeFile(pathExchange(directory_case, older), "lojban_tagger exchange 2\n" &
          bytes["rictadni exchange 2\n".len .. ^1])  # file as recorded before rename: old line too
      check binary.run(settings.toEnvironment, ["--" & mode & ":" & directory_case,
          text.argument]) == toExited(Service.OpenRouter.readReply(reply), passage,
          settings.model, notes & @[noteReplayed(directory_case, older,
          LABEL_SUITE)])  # old session read
      check not fileExists(pathExchange(directory_case, request))  # nothing under new request


  test "replay note names label made printable and cut, as report names other outside text":
    # Regression, found in suite review: note named label as file held it, control bytes raw.
    let
      directory_case = directory / "labels"
      text = example("lojban")
      settings = Service.Claude.toSettings
      passage = text.argument.toPassage
      request = requestService(settings, passage)
      path = pathExchange(directory_case, request)
      reply = toReplyMessages(text.answer, settings.model)
      answer = Service.Claude.readReply(reply)
      replay = ["--replay:" & directory_case, text.argument]
    createDir(directory_case)
    writeFile(path, Exchange(label: LABEL_FOUND, request: request, reply: reply).toBytes)
    let found = binary.run([], replay)  # `--replay:D 'mi ciska lo xatra'`, label `LABEL_FOUND`
    check found.report == "Reply replayed from `" & pathShown(directory_case, request) &
        "`: evil \\u{1B}[31mred\\u{1B}[0m \\u{202E}abc.\n" &
        answer.toReport(passage, settings.model)  # case as found in suite review
    for label in @LABELS_UNPRINTABLE & @["\xC3\xA9".repeat(RUNES_SHOWN)]:  # label at cap kept whole
      writeFile(path, Exchange(label: label, request: request, reply: reply).toBytes)
      let exited = binary.run([], replay)
      check exited == toExited(answer, passage, settings.model,
          [noteReplayed(directory_case, request, label)])  # label as `toPrintable` makes it
      check exited.report.allIt(it notin CHARACTERS_CONTROL)  # no control reaches terminal


  test "record sends request service expects, writes reply, then replays it with no request":
    let text = example("lojban")
    for service in Service:
      let
        server = startServer()
        settings = service.toSettings(server.port)
        environment = settings.toEnvironment
        directory_case = directory / "record" / $service
        passage = text.argument.toPassage
        body = settings.toBody(passage)
        request = requestService(settings, passage)
        path = pathExchange(directory_case, request)
        reply = toReplyAnswer(service, text.answer, settings.model)
        answer = service.readReply(reply)
      server.routes = @[(PATH_SERVICE, reply)]
      let written = binary.run(environment, ["--record:" & directory_case, text.argument])
      check written == toExited(answer, passage, settings.model, [noteCredential(
          KEY_CREDENTIAL), noteWritten(directory_case, request)])  # gismu, and file written named
      check server.heard.len == 1  # one request sent
      if server.heard.len == 1:
        let heard = server.heard[0]
        check heard.lines[0] == "POST " & PATH_SERVICE & " HTTP/1.1"  # to endpoint named
        check heard.body == body  # body bytes of `toBody`
        check settings.toHeaders.allIt(heard.values(it[0]) == @[it[1]])  # each header, once
        check heard.lines.countIt(it.toLowerAscii.startsWith("anthropic-")) ==
            settings.toHeaders.countIt(it[0].startsWith("anthropic-"))  # Anthropic's own alone
        check service != Service.Claude or (heard.values("anthropic-version").len == 1 and
            heard.values("anthropic-beta").len == 1)  # version, and beta of fallback model
        check heard.values("authorization") == @["Bearer " & CREDENTIAL_SUITE]  # once, as Bearer
        check heard.values("accept-encoding") == @["identity"]  # no coding reader cannot read
        check heard.values("user-agent") == @[USER_AGENT]  # agent of tool
      let recorded = readFile(path).readExchange
      check recorded.is_read  # file binary wrote reads back
      if not recorded.is_read: continue
      let label = recorded.exchange.label
      check recorded.exchange.request == request  # endpoint and body, no credential
      check recorded.exchange.reply == reply  # reply as served
      check label.startsWith("recorded ") and label["recorded ".len .. ^1].isDate  # date of run
      check walkDir(directory_case).toSeq.len == 1  # exchange alone, sibling renamed over it
      let again = binary.run(environment, ["--record:" & directory_case, text.argument])
      check again == toExited(answer, passage, settings.model, [noteCredential(
          KEY_CREDENTIAL), noteReplayed(directory_case, request, label)])  # exchange replayed
      check server.heard.len == 1  # 2xx kept, so never paid twice
      let replayed = binary.run(environment, ["--replay:" & directory_case, text.argument])
      check replayed == toExited(answer, passage, settings.model,
          [noteReplayed(directory_case, request, label)])  # same gismu, credential unread
      check server.heard.len == 1  # replay sends nothing
      for exited in [written, again, replayed]:
        check CREDENTIAL_SUITE notin exited.output & exited.report  # credential in no stream
      for file in walkDirRec(directory_case):
        check CREDENTIAL_SUITE notin readFile(file)  # nor in any file
      stopServer(server)


  test "workspace of `RICTADNI_WORKSPACE` goes in header of `claude`, and none where empty":
    # Review finding wire-2, 2026-10-29.
    # Key scoped to no workspace got 400 on every request, and no variable named workspace.
    # So `anthropic-workspace-id` never went.
    let
      server = startServer()
      text = example("lojban")
    for workspace in ["wrkspc_01jdemo0workspace0suite", WORKSPACE_LONG[0 ..< ^1], ""]:
      var settings = Service.Claude.toSettings(server.port)
      settings.workspace = workspace
      server.routes = @[(PATH_SERVICE, toReplyMessages(text.answer, settings.model))]
      let
        count_before = server.heard.len
        exited = binary.run(settings.toEnvironment & @[(KEY_WORKSPACE, workspace)], [text.argument])
      check exited.code == 0  # gismu printed
      check server.heard.len == count_before + 1  # one request sent
      if server.heard.len != count_before + 1: continue
      let heard = server.heard[^1]
      check heard.values("anthropic-workspace-id") ==
          (if workspace.len > 0: @[workspace] else: @[])  # once where set, at cap too; else none
      check settings.toHeaders.allIt(heard.values(it[0]) == @[it[1]])  # headers of `toHeaders`
      check heard.body == settings.toBody(text.argument.toPassage)  # body holds no workspace
    stopServer(server)


  test "workspace takes `wrkspc_` then visible ASCII alone, over every byte from 1 to 255":
    # Sibling of "byte outside visible ASCII is refused where it stands, and whitespace at ends
    #     trimmed".
    # That test of `test_exchanges.nim` holds same bytes in credential (II.9).
    let
      text = example("lojban")
      settings = Service.Claude.toSettings
      passage = text.argument.toPassage
      missing = directory / "workspaces_missing"  # never made, so exchange of request misses
      taken = toExited(
        toVerdictReplay(
          "missing at " & pathShown(missing, requestService(settings, passage)),
        ),
        passage,
        settings.model,
        [],
      )
    var count_taken, count_refused = 0
    for code in 1..255:  # environment carries no zero byte
      let
        workspace = "wrkspc_a" & char(code) & "b"
        exited = binary.run([(KEY_WORKSPACE, workspace)], ["--replay:" & missing, text.argument])
      if char(code) in {'!'..'~'}:
        inc count_taken
        check exited == taken  # workspace stays out of stamp, so request misses as any does
        continue
      inc count_refused
      check exited == Exited(report: PROBLEM_WORKSPACE & "`" & workspace.toPrintable(
          RUNES_SHOWN) & "` for `" & KEY_WORKSPACE & "`.\n", code: 2)  # no line break in header
    check count_taken == 94 and count_refused == 161  # `!` to `~`, then every other byte
    check not dirExists(missing)  # replay makes nothing


  test "credential comes from `RICTADNI_API_KEY` first, then usual name of service":
    let
      text = example("lojban")
      passage = text.argument.toPassage
    for (service, environment, value) in [
      (Service.Claude, @[(KEY_CREDENTIAL, "first"), ("ANTHROPIC_API_KEY", "second")], "first"),
      (Service.Claude, @[(KEY_CREDENTIAL, " first\t")], "first"),  # trimmed
      (Service.OpenRouter, @[(KEY_CREDENTIAL, "first"), ("OPENROUTER_API_KEY", "second")],
          "first"),
      (Service.Chat, @[(KEY_CREDENTIAL, "first"), ("ANTHROPIC_API_KEY", "other")], "first"),
    ]:
      let
        server = startServer()
        settings = service.toSettings(server.port)
        reply = toReplyAnswer(service, text.answer, settings.model)
      server.routes = @[(PATH_SERVICE, reply)]
      let
        named = settings.toEnvironment.filterIt(it[0] notin NAMES_CREDENTIAL) & environment
        exited = binary.run(named, [text.argument])
      check exited == toExited(service.readReply(reply), passage, settings.model,
          [noteCredential(KEY_CREDENTIAL)])  # variable named, never value
      check server.heard.mapIt(it.values("authorization")) ==
          @[@["Bearer " & value]]  # value of first variable set, trimmed, as Bearer
      stopServer(server)
    for (service, environment, name) in [
      (Service.Claude, @[("ANTHROPIC_API_KEY", "second")], "ANTHROPIC_API_KEY"),
      (Service.Claude, @[(KEY_CREDENTIAL, " \t"), ("ANTHROPIC_API_KEY", "second")],
          "ANTHROPIC_API_KEY"),  # blank value reads as unset
      (Service.OpenRouter, @[("OPENROUTER_API_KEY", "second"), ("ANTHROPIC_API_KEY", "other")],
          "OPENROUTER_API_KEY"),  # usual name of service, never of other
    ]:
      let
        settings = service.toSettings  # default endpoint, whose host usual name serves
        request = requestService(settings, passage)
        reply = toReplyAnswer(service, text.answer, settings.model)
        directory_case = directory / "usual" / $service / name
      writeExchanges(directory_case, [Exchange(label: LABEL_SUITE, request: request,
          reply: reply)])
      check binary.run(@[(KEY_SERVICE, $service)] & environment, ["--record:" & directory_case,
          text.argument]) == toExited(service.readReply(reply), passage, settings.model, [
        noteCredential(name),
        noteReplayed(directory_case, request, LABEL_SUITE),
      ])  # usual name read for default endpoint; exchange replays, so nothing is sent


  test "usual name of credential is read for host of default endpoint of service alone":
    # Review finding security-6, 2026-10-29.
    # Key in `ANTHROPIC_API_KEY` went as Bearer to endpoint of any host, where
    #     `LOJBAN_TAGGER_API_KEY` was unset.
    # Review finding rules-3, 2026-10-29.
    # Problem of credential unset ended `got none.`, where IV.4 echoes empty value as empty
    #     backticks.
    let
      server = startServer()
      text = example("lojban")
      passage = text.argument.toPassage
      found = Service.Claude.toSettings(server.port)
      refused = "Credential should be set in `RICTADNI_API_KEY` alone, since host of " &
          "endpoint is not `api.anthropic.com`; got ``.\n"
    check binary.run(found.toEnvironment.filterIt(it[0] != KEY_CREDENTIAL) &
        @[("ANTHROPIC_API_KEY", CREDENTIAL_SUITE)], [text.argument]) == Exited(report: refused,
        code: 2)  # case as found: endpoint on loopback names `RICTADNI_API_KEY` alone
    var count_usual, count_refused = 0
    for service in [Service.Claude, Service.OpenRouter]:
      let
        usual = LUT_KEY_CREDENTIAL_BY_SERVICE[service]
        host = LUT_ENDPOINT_BY_SERVICE[service].parseUri.hostname
      for endpoint in [
        LUT_ENDPOINT_BY_SERVICE[service],
        LUT_ENDPOINT_BY_SERVICE[service].replace(host, host.toUpperAscii),  # host without case
        "https://" & host & ":443/v1/messages",
        "https://" & host & ".example.org/v1/messages",  # host longer, of other domain
        "https://" & host & "@example.org/v1/messages",  # user part naming host, of other host
        "https://example.org/v1/messages",
        urlLoopback(server.port, PATH_SERVICE),
      ]:
        var settings = service.toSettings
        settings.endpoint = endpoint
        let
          request = requestService(settings, passage)
          reply = toReplyAnswer(service, text.answer, settings.model)
          directory_case = directory / "hosts" / $service / endpoint.stamp
          is_usual = endpoint.parseUri.hostname.toLowerAscii == host
        writeExchanges(directory_case, [Exchange(label: LABEL_SUITE, request: request,
            reply: reply)])
        let exited = binary.run(
          [(KEY_SERVICE, $service), (KEY_ENDPOINT, endpoint), (usual, CREDENTIAL_SUITE)],
          ["--record:" & directory_case, text.argument],
        )
        if is_usual:
          inc count_usual
          check exited == toExited(service.readReply(reply), passage, settings.model,
              [noteCredential(usual), noteReplayed(directory_case, request,
              LABEL_SUITE)])  # usual name read for host of default endpoint, without case
          continue
        inc count_refused
        check exited == Exited(report: "Credential should be set in `RICTADNI_API_KEY` " &
            "alone, since host of endpoint is not `" & host & "`; got ``.\n",
            code: 2)  # other host reads first name alone, and says why
    check count_usual == 6 and count_refused == 8  # both sides of law, for both services
    check server.heard.len == 0  # usual key never sent, nor any request
    stopServer(server)


  test "record writes reply of any status, replays answer model produced alone, and replay any":
    # Review findings wire-1 and logic-4, 2026-10-29.
    # Record replayed service reply by status alone.
    # So error inside 2xx, which service bills not, was replayed on every later run.
    # Recheck claims completeness-1 and regressions-cli-1, 2026-10-29.
    # Record replayed each reply but one reading as `Status`.
    # So refusal and body of no JSON object stayed pinned too.
    let text = example("lojban")
    var
      covered: set[Failure]
      count_replayed, count_sent = 0
    for service in Service:
      let
        server = startServer()
        settings = service.toSettings(server.port)
        passage = text.argument.toPassage
      for i, reply in service.toReplies(settings.model):
        server.routes = @[(PATH_SERVICE, reply)]
        let
          directory_case = directory / "statuses" / $service / $i
          record = @["--record:" & directory_case, text.argument]
          request = requestService(settings, passage)
          path = pathExchange(directory_case, request)
          answer = service.readReply(reply)
          is_replayed = service.isAnswered(reply)
          count_before = server.heard.len
          first = binary.run(settings.toEnvironment, record)
          recorded = readFile(path).readExchange
        check first == toExited(answer, passage, settings.model, [noteCredential(
            KEY_CREDENTIAL), noteWritten(directory_case, request)])  # sent and written, any status
        check recorded.is_read and recorded.exchange.reply == reply  # reply as served
        if not recorded.is_read: continue
        let second = binary.run(settings.toEnvironment, record)
        check second == toExited(answer, passage, settings.model, [
          noteCredential(KEY_CREDENTIAL),
          if is_replayed: noteReplayed(directory_case, request, recorded.exchange.label)
          else: noteWritten(directory_case, request),
        ])  # answer replayed (`isAnswered`); rest sent and written again (`Mode.Record`)
        check server.heard.len - count_before ==
            (if is_replayed: 1 else: 2)  # sent again where reply holds no answer
        let
          label = readFile(path).readExchange.exchange.label
          replay = ["--replay:" & directory_case, text.argument]
          replayed = binary.run(settings.toEnvironment, replay)
        check replayed == toExited(answer, passage, settings.model,
            [noteReplayed(directory_case, request, label)])  # any reply replayed, credential unread
        check server.heard.len - count_before == (if is_replayed: 1 else: 2)  # replay sends nothing
        for verdict in answer.verdicts:
          if not verdict.is_kept: covered.incl verdict.failure
        if is_replayed: inc count_replayed else: inc count_sent
      stopServer(server)
    check covered ==
        {Failure.Status..Failure.Duplicate}  # each failure `readReply` gives, exhaustive
    check count_replayed > 0 and count_sent > 0  # both sides of law reached


  test "record sends again refusal, gateway page and error past cap or coded, never replaying them":
    # Recheck claims completeness-1 and regressions-cli-1, 2026-10-29.
    # Second record run of each reply below printed `Reply replayed from …: recorded 2026-10-29.`
    #     and its failure.
    # Service heard one request over both runs, though none holds answer model produced.
    let
      server = startServer()
      text = example("lojban")
      passage = text.argument.toPassage
      refused = toReplyRefused(Service.Claude, LUT_MODEL_BY_SERVICE[Service.Claude])
      gateway = Reply(status: 200, content_type: "text/html", body: BODY_GATEWAY)
      flagged = Reply(status: 403, content_type: "application/json", body: BODY_FLAGGED)
      inside = Reply(status: 200, content_type: "application/json", body: BODY_FLAGGED)
      past = Reply(status: 503, content_type: "text/html", body: "x".repeat(BYTES_REPLY_MAX + 1))
      cut = Reply(status: 503, content_type: "text/html", body: "x".repeat(BYTES_REPLY_MAX),
          is_cut: true)
      coded = Reply(status: 502, content_type: "text/html", content_encoding: "gzip",
          body: BODY_CODED)
    for i, (service, served, read) in [
      (Service.Claude, refused, refused),  # refusal naming model to retry, not billed
      (Service.Claude, gateway, gateway),  # page of gateway, no JSON object
      (Service.OpenRouter, flagged, flagged),  # moderation envelope by status
      (Service.OpenRouter, inside, inside),  # same envelope inside 200
      (Service.Chat, past, cut),  # 503 past cap of reply, read cut
      (Service.Chat, coded, coded),  # 502 coded in gzip, though request asked identity
    ]:
      server.routes = @[(PATH_SERVICE, served)]
      let
        settings = service.toSettings(server.port)
        directory_case = directory / "unanswered" / $i
        record = @["--record:" & directory_case, text.argument]
        expected = toExited(
          service.readReply(read),
          passage,
          settings.model,
          [
            noteCredential(KEY_CREDENTIAL),
            noteWritten(directory_case, requestService(settings, passage)),
          ],
        )
        count_before = server.heard.len
      check binary.run(settings.toEnvironment, record) == expected  # sent, and reply written
      check binary.run(settings.toEnvironment, record) ==
          expected  # sent and written again, never replayed
      check server.heard.len - count_before == 2  # service asked on each run
    stopServer(server)


  test "record sends again OpenRouter reply of 200 holding error, and never replays it":
    let
      refusing = bindRefusing()  # held until test ends, so no other socket takes its port
      settings = Service.OpenRouter.toSettings(int(refusing.getLocalAddr[1]))
      directory_case = directory / "inside"
      text = "mi ciska lo xatra"
      request = requestService(settings, text.toPassage)
      reply = Reply(status: 200, content_type: "application/json", body: BODY_ERROR_INSIDE)
    writeExchanges(directory_case, [Exchange(label: LABEL_SUITE, request: request, reply: reply)])
    let exited = binary.run(settings.toEnvironment, ["--record:" & directory_case, text])
    check exited.code == 1 and exited.output == ""  # no gismu
    check exited.report.startsWith(noteCredential(KEY_CREDENTIAL) &
        "\nService or page should answer; got `")  # review finding wire-1, 2026-10-29: `Network`
    check "replayed" notin exited.report  # request went out again, to port that refuses
    check readFile(pathExchange(directory_case, request)).readExchange.exchange.reply ==
        reply  # exchange kept, since no reply came to write over it
    refusing.close()


  test "record replays page hop of 2xx or 3xx, and sends other hop again":
    let
      server = startServer()
      settings = Service.Claude.toSettings(server.port)
      url = urlLoopback(server.port, "/start")
      page = Reply(status: 200, content_type: "text/plain", body: example("alice").argument)
    server.routes = @[
      ("/start", page),
      ("/fresh", page),
      (PATH_SERVICE, toReplyMessages(example("alice").answer, settings.model)),
    ]
    for i, recorded in [
      Reply(status: 200, content_type: "text/plain", body: "recorded page"),
      Reply(status: 302, location: "/fresh"),
      Reply(status: 304),
      Reply(status: 404, content_type: "text/html", body: "<p>gone</p>"),
      Reply(status: 500),
    ]:
      let
        directory_case = directory / "hops_kept" / $i
        is_replayed = recorded.status in 200..399
        note =
          if is_replayed: noteReplayed(directory_case, "GET " & url, LABEL_PAGE)
          else: noteWritten(directory_case, "GET " & url)
        count_before = server.heard.len
      writeExchanges(directory_case, [Exchange(label: LABEL_PAGE, request: "GET " & url,
          reply: recorded)])
      let
        exited = binary.run(settings.toEnvironment, ["--record:" & directory_case, url])
        lines = exited.report.splitLines
        is_sent = "/start" in server.heard[count_before .. ^1].mapIt(it.target)
      check lines.len > 1 and lines[1] == note  # hop of 2xx or 3xx replayed, other one written
      check is_sent != is_replayed  # page sent again exactly where its status is no 2xx or 3xx
    stopServer(server)


  test "refused connection exits 1 with `Network`, and record writes nothing":
    let
      refusing = bindRefusing()  # held until test ends, so no other socket takes its port
      port = int(refusing.getLocalAddr[1])
      directory_case = directory / "refused"
      opening = noteCredential(KEY_CREDENTIAL) & "\nService or page should answer; got `"
    for argument in [example("lojban").argument, urlLoopback(port, "/page")]:
      for flags in [@[], @["--record:" & directory_case]]:
        let exited = binary.run(
          [(KEY_ENDPOINT, urlLoopback(port, PATH_SERVICE)), (KEY_CREDENTIAL, CREDENTIAL_SUITE)],
          flags & @[argument],
        )
        check exited.code == 1 and exited.output == ""  # no gismu
        check exited.report.startsWith(opening) and exited.report.endsWith("`.\n")  # named
        if not exited.report.startsWith(opening) or exited.report.len < opening.len + 3:
          continue
        let detail = exited.report[opening.len ..< ^3]
        check detail.len > 0 and '\n' notin detail  # first line of error alone
        check CREDENTIAL_SUITE notin detail  # credential never in error
    check dirExists(directory_case)  # record makes directory before it sends
    check walkDir(directory_case).toSeq.len == 0  # failed transport writes nothing
    refusing.close()


  test "record refuses directory it cannot make before it sends, naming exchange file":
    # Regression, found in suite review: record made directory only after reply, then raised.
    let
      server = startServer()
      settings = Service.Claude.toSettings(server.port)
      environment = settings.toEnvironment
      text = example("lojban")
      url = urlLoopback(server.port, "/page")
      file = directory / "unmade" / "file"
      opening = noteCredential(KEY_CREDENTIAL) &
          "\nExchange should hold this request; got `unwritable: "
      shown_found = pathShown(file, requestService(settings, "mi ciska".toPassage))
    server.routes = @[
      (PATH_SERVICE, toReplyMessages(text.answer, settings.model)),
      ("/page", Reply(status: 200, content_type: "text/plain", body: example("alice").argument)),
    ]
    createDir(file.parentDir)
    writeFile(file, "")  # `touch F`
    let
      found = binary.run(environment, ["--record:" & file, "mi ciska"])  # `--record:F 'mi ciska'`
      error_found = found.report.readFramed(opening, " at " & shown_found & "`.\n")
    check found.code == 1 and found.output == "" and error_found.isSome  # as found in review
    check server.heard.len == 0  # nothing sent, so nothing paid for
    for directory_record in [file, file / "below"]:  # file, then directory below file
      for (argument, request) in [
        (text.argument, requestService(settings, text.argument.toPassage)),
        (url, "GET " & url),  # page, refused before its first hop
      ]:
        let
          exited = binary.run(environment, ["--record:" & directory_record, argument])
          error = exited.report.readFramed(opening, " at " &
              pathShown(directory_record, request) & "`.\n")
        check exited.code == 1 and exited.output == ""  # no gismu
        check error.isSome and error.get.len > 0 and '\n' notin error.get  # error, then path
    check server.heard.len == 0  # nothing sent for any directory, text or page
    check readFile(file) == ""  # file in way left as it was
    stopServer(server)


  test "record keeps reply whose exchange file it cannot write, naming path and error in note":
    # Regression, found in suite review.
    # Record raised where it could not write exchange file, after service answered.
    # So tag paid for was lost.
    let
      server = startServer()
      settings = Service.Claude.toSettings(server.port)
      environment = settings.toEnvironment
      text = example("lojban")
      passage = text.argument.toPassage
      answer = toReplyMessages(text.answer, settings.model)
      directory_case = directory / "unwritten"
      request = requestService(settings, passage)
      path = pathExchange(directory_case, request)
      opening = noteCredential(KEY_CREDENTIAL) & "\nReply should be written to `"
    for (blocked, reply) in [
      (path, answer),  # directory at `<stamp>.exchange`, so save is refused, as found in review
      (path, toReplyError(Service.Claude, 529)),  # reply giving no tag
    ]:
      server.routes = @[(PATH_SERVICE, reply)]
      removeDir(directory_case)
      createDir(blocked)
      let
        count_before = server.heard.len
        expected = toExited(Service.Claude.readReply(reply), passage, settings.model, [])
        exited = binary.run(environment, ["--record:" & directory_case, text.argument])
        error = exited.report.readFramed(opening & pathShown(directory_case, request) &
            "`; got `", "`.\n" & expected.report)
      check exited.output == expected.output and exited.code == expected.code  # gismu kept
      check error.isSome and error.get.len > 0 and '\n' notin error.get  # path, then error
      check server.heard.len == count_before + 1  # sent once, and read
      check walkDir(directory_case).toSeq.mapIt(it.path) == @[blocked]  # nothing left beside
    let
      url = urlLoopback(server.port, "/page")
      page = Reply(status: 200, content_type: "text/plain", body: example("alice").argument)
      passage_page = url.readPage(page).passage
      request_page = "GET " & url
      expected_page = toExited(Service.Claude.readReply(answer), passage_page, settings.model,
          [noteWritten(directory_case, requestService(settings, passage_page))])
    server.routes = @[("/page", page), (PATH_SERVICE, answer)]
    removeDir(directory_case)
    createDir(pathExchange(directory_case, request_page))
    let
      exited_page = binary.run(environment, ["--record:" & directory_case, url])
      error_page = exited_page.report.readFramed(
        opening & pathShown(directory_case, request_page) & "`; got `",
        "`.\n" & expected_page.report,
      )
    check exited_page.output == expected_page.output and exited_page.code == 0  # gismu kept
    check error_page.isSome and error_page.get.len > 0 and
        '\n' notin error_page.get  # page hop named, service request written after it
    stopServer(server)


  test "record names exchange that disk refuses, keeps one that stood there, and keeps gismu":
    # Found on 2026-12-31: on full disk, note said that reply was written, and file was empty.
    #   Reply is paid for, and later run refused that file.
    # System refuses bytes past bound here, as full disk does.
    #   Page exchange fits what C library holds back until file is closed, and service one does not.
    let
      server = startServer()
      settings = Service.Claude.toSettings(server.port)
      url = urlLoopback(server.port, "/page")
      page = Reply(
        status: 200, content_type: "text/plain", body: SENTENCE_PAGE.repeat(COUNT_SENTENCES)
      )
      passage = url.readPage(page).passage
      directory_case = directory / "refused"
      (request_page, request) = ("GET " & url, requestService(settings, passage))
      size = sizeFilePage(request_page, "text/plain", page.body)
      stood = Exchange(
        label: LABEL_SUITE, request: request, reply: toReplyError(Service.Claude, 529)
      )
      notes = @[noteCredential(KEY_CREDENTIAL)] & @[request_page, request].mapIt(
          "Reply should be written to `" & pathShown(directory_case, it) & "`; got `File too " &
          "large`.")
      limited = "sh -c " & quoteShell("trap '' XFSZ; ulimit -f " & $BLOCKS_BOUND &
          "; exec \"$0\" \"$@\"") & " " & quoteShell(binary.path)
    checkpoint "page exchange of " & $size & " bytes"
    check size in BLOCKS_BOUND * 1024 .. 4_095  # past bound, whichever block shell counts by
    for reply in [toReplyMessages(example("lojban").answer, settings.model),
        toReplyError(Service.Claude, 529)]:  # reply giving tags, and one giving none
      server.routes = @[("/page", page), (PATH_SERVICE, reply)]
      removeDir(directory_case)
      writeExchanges(directory_case, [stood])
      let exited = binary.runLine(settings.toEnvironment,
          limited & " " & quoteShell("--record:" & directory_case) & " " & quoteShell(url))
      check exited == toExited(Service.Claude.readReply(reply), passage, settings.model, notes)
      check walkDir(directory_case).toSeq.mapIt(it.path) ==
          @[pathExchange(directory_case, request)]  # page has none, and nothing is left beside
      check readFile(pathExchange(directory_case, request)) == stood.toBytes  # as it stood
    stopServer(server)


  test "answer that standard output refuses exits 1 and says why, for each way to answer":
    # Found on 2026-12-31: `suggester <text> > tags` on full disk left empty file and exited 0.
    if execCmd("test -c " & DEVICE_FULL) != 0: skip()  # System has no such device.
    else:
      let
        server = startServer()
        settings = Service.Claude.toSettings(server.port)
        text = example("lojban")
        full = "sh -c " & quoteShell("exec \"$0\" \"$@\" >" & DEVICE_FULL) & " " &
            quoteShell(binary.path) & " "
        told = "Answer should reach standard output whole; got `No space left on device`.\n"
      server.routes = @[(PATH_SERVICE, toReplyMessages(text.answer, settings.model))]
      for arguments in [@["datnyvei"], @["--nif", "datnyvei"], @[text.argument]]:
        let
          line = arguments.map(quoteShell).join(" ")
          whole = binary.run(settings.toEnvironment, arguments)
        checkpoint line
        check whole.code == 0 and whole.output.len > 0
        check binary.runLine(settings.toEnvironment, full & line) ==
            Exited(report: whole.report & told, code: 1)  # report as before, then what was lost
      stopServer(server)


  test "record makes each directory it makes with mode 0700, and each exchange file with 0600":
    # Review finding security-5, 2026-10-29.
    # Under umask `0022`, directory and exchange file were readable by every user.
    # Both hold passage, page and reply.
    let
      server = startServer()
      settings = Service.Claude.toSettings(server.port)
      text = example("lojban")
      standing = directory / "private"  # made by suite with mode 0755, so record keeps it
      directory_case = standing / "made" / "below"
      path = pathExchange(directory_case, requestService(settings, text.argument.toPassage))
      mode_standing = {fpUserRead, fpUserWrite, fpUserExec, fpGroupRead, fpGroupExec,
          fpOthersRead, fpOthersExec}
    server.routes = @[(PATH_SERVICE, toReplyMessages(text.answer, settings.model))]
    createDir(standing)
    setFilePermissions(standing, mode_standing)
    check binary.run(settings.toEnvironment, ["--record:" & directory_case,
        text.argument]).code == 0  # gismu printed, exchange written
    check getFilePermissions(standing) == mode_standing  # directory standing keeps its mode
    for made in [standing / "made", directory_case]:
      check getFilePermissions(made) == {fpUserRead, fpUserWrite, fpUserExec}  # 0700 where made
    check getFilePermissions(path) == {fpUserRead, fpUserWrite}  # exchange file 0600
    check walkDir(directory_case).toSeq.mapIt(it.path) == @[path]  # exchange alone, renamed
    stopServer(server)


  test "directory every user may write is refused, naming it, before any send or read":
    # Review finding security-4, 2026-10-29.
    # Other user may plant link in such directory.
    # So replay printed file it named, and record wrote over it.
    let
      server = startServer()
      settings = Service.Claude.toSettings(server.port)
      text = example("lojban")
      passage = text.argument.toPassage
      request = requestService(settings, passage)
      reply = toReplyMessages(text.answer, settings.model)
      url = urlLoopback(server.port, "/page")
      shared = directory / "shared"
      refused = toVerdictReplay("writable by every user at " & shared.toPrintable(RUNES_SHOWN))
    server.routes = @[
      (PATH_SERVICE, reply),
      ("/page", Reply(status: 200, content_type: "text/plain", body: example("alice").argument)),
    ]
    writeExchanges(shared, [Exchange(label: LABEL_SUITE, request: request, reply: reply)])
    check chmod(cstring(shared), Mode(0o1777)) == 0  # mode of `/tmp`
    for (flags, notes) in [
      (@["--record:" & shared], @[noteCredential(KEY_CREDENTIAL)]),
      (@["--replay:" & shared], @[]),
    ]:
      check binary.run(settings.toEnvironment, flags & @[text.argument]) == toExited(refused,
          passage, settings.model, notes)  # refused, though exchange of request stands there
      check binary.run(settings.toEnvironment, flags & @[url]) ==
          toExited(refused, notes)  # page refused before its first hop
    check server.heard.len == 0  # nothing sent
    check walkDir(shared).toSeq.len == 1  # nothing written beside exchange file standing
    stopServer(server)


  test "exchange file and its parents are reached as kernel resolves directory, never lexically":
    # Recheck claim regressions-cli-5, 2026-10-29.
    # `joinPath` dropped `<link>/..` lexically.
    # So `--record:shared/s/..` passed check of directory every user may write, which stats target
    #     of link.
    # It then wrote ``Reply written to `…/shared/179607a355e3d42c.recording`.`` in `shared`.
    let
      server = startServer()
      settings = Service.Claude.toSettings(server.port)
      text = example("lojban")
      passage = text.argument.toPassage
      request = requestService(settings, passage)
      name = request.stamp & ".exchange"
      reply = toReplyMessages(text.answer, settings.model)
      answer = Service.Claude.readReply(reply)
      planted = toReplyMessages(toAnswer(["mlatu", "ciska"]), settings.model)
      tree = directory / "kernel"
      shared = tree / "shared"
      spelled = shared & "/s/.."  # `s` links to `private/inner`, so kernel resolves `private`
      mode_private = {fpUserRead, fpUserWrite, fpUserExec}
    server.routes = @[(PATH_SERVICE, reply)]
    createDir(tree / "private" / "inner")
    setFilePermissions(tree / "private", mode_private)
    writeExchanges(shared, [Exchange(label: LABEL_SUITE, request: request, reply: planted)])
    check chmod(cstring(shared), Mode(0o1777)) == 0  # mode of `/tmp`
    createSymlink(tree / "private" / "inner", shared / "s")
    check binary.run(settings.toEnvironment, ["--replay:" & spelled, text.argument]) ==
        toExited(toVerdictReplay("missing at " & pathShown(spelled, request)), passage,
        settings.model, [])  # case as found: exchange planted in `shared` never replays
    check binary.run(settings.toEnvironment, ["--record:" & spelled, text.argument]) ==
        toExited(answer, passage, settings.model, [noteCredential(KEY_CREDENTIAL),
        noteWritten(spelled, request)])  # case as found: written where kernel resolves it
    check fileExists(tree / "private" / name)  # in directory check of sharing stats
    check readFile(shared / name).readExchange.exchange.reply == planted  # `shared` untouched
    for i, (spelling, target) in [
      ("l/..", "p"),  # link, then `..`, as found
      ("l/../m", "p/m"),  # directory made below where kernel resolves `l/..`
      ("l/../m/n", "p/m/n"),  # each parent made there too
      ("./l/..", "p"),
      ("l/./..", "p"),
      ("l//..", "p"),
      ("p/q/..", "p"),  # no link, so lexical and kernel agree
      ("p/", "p"),
    ]:  # each way to spell directory past link that `joinPath` and `parentDir` read otherwise
      let
        base = tree / "spellings" / $i
        directory_case = base & "/" & spelling
        record = ["--record:" & directory_case, text.argument]
      createDir(base / "p" / "q")
      createSymlink(base / "p" / "q", base / "l")
      check binary.run(settings.toEnvironment, record) == toExited(answer, passage,
          settings.model, [noteCredential(KEY_CREDENTIAL), noteWritten(directory_case,
          request)])  # written, path named as spelled
      check walkDirRec(base).toSeq.filterIt(it.endsWith(".exchange")) ==
          @[base / target / name]  # where kernel resolves directory, and nowhere else
      if not fileExists(base / target / name): continue
      if target != "p":
        check getFilePermissions(base / target) == mode_private  # made `0700` where resolved
      let label = readFile(base / target / name).readExchange.exchange.label
      check binary.run(settings.toEnvironment, ["--replay:" & directory_case, text.argument]) ==
          toExited(answer, passage, settings.model, [noteReplayed(directory_case, request,
          label)])  # read back from there
    stopServer(server)


  test "exchange past its caps is refused: file before it is read, and body past its cap":
    # Review finding security-4, 2026-10-29.
    # Replay read exchange file of any size, and replayed body past cap of reply.
    let
      text = example("lojban")
      settings = Service.Claude.toSettings
      passage = text.argument.toPassage
      request = requestService(settings, passage)
      directory_case = directory / "caps"
      path = pathExchange(directory_case, request)
      shown = pathShown(directory_case, request)
      bytes_file_max = request.len + BYTES_REPLY_MAX + BYTES_FIELDS_MAX
      whole = Exchange(label: LABEL_SUITE, request: request,
          reply: toReplyMessages(text.answer, settings.model)).toBytes
      replay = ["--replay:" & directory_case, text.argument]
    createDir(directory_case)
    for size in [bytes_file_max + 1, bytes_file_max + BYTES_REPLY_MAX]:
      writeFile(path, whole & "x".repeat(size - whole.len))  # read whole, it would be malformed
      check binary.run([], replay) == toExited(toVerdictReplay("larger than " &
          $bytes_file_max & " bytes at " & shown), passage, settings.model,
          [])  # refused by size alone
    for count in [BYTES_REPLY_MAX + 1, BYTES_REPLY_MAX + 1_000]:
      let body = Reply(status: 200, content_type: "application/json", body: "x".repeat(count))
      writeFile(path, Exchange(label: LABEL_SUITE, request: request, reply: body).toBytes)
      check getFileSize(path) <= bytes_file_max  # file within its cap, so body is read
      check binary.run([], replay) == toExited(toVerdictReplay("body over " &
          $BYTES_REPLY_MAX & " bytes at " & shown), passage, settings.model,
          [])  # body past cap of reply never replayed
    let at_cap = whole & "x".repeat(bytes_file_max - whole.len)
    writeFile(path, at_cap)
    check binary.run([], replay) == toExited(toVerdictReplay(detailMalformed(
        at_cap.readExchange, directory_case, request)), passage, settings.model,
        [])  # file at its cap is read, and reader refuses what follows body


  test "exchange and input past their caps are refused unread, under cap of address space":
    # Recheck claim rules-11, 2026-10-29.
    # Binary reading whole exchange file before its size passed every test.
    # So did binary reading whole input before its cap, though docs claim neither fills memory.
    # Replaying 256 MiB, binary reading whole exchange file held 262 MiB where binary holds 12 MiB.
    # Run under `ulimit -v`, so binary reading either whole runs out of memory, never of time.
    let
      settings = Service.Claude.toSettings
      text = example("lojban")
      passage = text.argument.toPassage
      request = requestService(settings, passage)
      directory_case = directory / "sparse"
      path = pathExchange(directory_case, request)
      input = directory / "sparse_input"
      limited = "sh -c " & quoteShell("ulimit -v " & $KIB_ADDRESS_MAX & " && exec \"$0\" \"$@\"") &
          " " & quoteShell(binary.path)  # Prefix reaches binary through `sh`, which `exec` keeps.
    createDir(directory_case)
    for sparse in [path, input]:
      var file = open(sparse, fmWrite)
      file.setFilePos(BYTES_SPARSE - 1)
      file.write('\0')
      file.close()
    check binary.runLine([], limited & " " & quoteShell("--replay:" & directory_case) & " " &
        quoteShell(text.argument)) == toExited(toVerdictReplay("larger than " &
        $(request.len + BYTES_REPLY_MAX + BYTES_FIELDS_MAX) & " bytes at " & pathShown(
        directory_case, request)), passage, settings.model, [])  # size read, file never
    check binary.runLine([], limited & " -", path_input = input) == Exited(report: "Text on " &
        "standard input should hold at most " & $BYTES_PAGE_MAX & " bytes; got more than `" &
        $BYTES_PAGE_MAX & "`.\n", code: 2)  # cap read, rest never
    removeFile(path)  # Sparse files hold no disk, yet copy of directory would read them.
    removeFile(input)


  test "record writes no exchange replay would refuse by size, naming it in note, and sends again":
    # Recheck claim regressions-cli-4, 2026-10-29.
    # Page past `BYTES_PAGE_MAX`, typed by 70,000 bytes, was written as exchange of 4,264,502 bytes.
    # Each later run refused it, as ``got `larger than 4259874 bytes at …``, sending nothing, until
    #     file was removed.
    let
      server = startServer()
      settings = Service.Claude.toSettings(server.port)
      large = PIECE_PAGE.repeat(BYTES_PAGE_MAX div PIECE_PAGE.len + 1)[0..BYTES_PAGE_MAX]
      reply_service = toReplyMessages(example("alice").answer, settings.model)
      answer = Service.Claude.readReply(reply_service)
      opening = "text/plain; charset=utf-8; x="
    var count_written, count_unwritten = 0
    for i, padding in [-1, 0, 1, 70_000]:  # file below cap, at it, past it; type as found
      let
        url = urlLoopback(server.port, "/large/" & $i)
        request = "GET " & url
        directory_case = directory / "larger" / $i
        bytes_file_max = request.len + BYTES_PAGE_MAX + BYTES_FIELDS_MAX
        size_target = bytes_file_max + padding
        body = large[0 ..< ^1]
        estimate = size_target - sizeFilePage(request, opening, body)  # padding, were size linear
        count_padding =  # Varint of length of type grows by bytes, so estimate moves once.
          if i < 3:
            estimate + size_target - sizeFilePage(request, opening & "b".repeat(estimate), body)
          else: padding
        typed = opening & "b".repeat(count_padding)
        read = Reply(status: 200, content_type: typed, body: body, is_cut: true)
        size = sizeFilePage(request, typed, body)
        is_written = size <= bytes_file_max  # file record would write, as `toBytes` renders it
        passage = url.readPage(read).passage
        request_service = requestService(settings, passage)
        path = pathExchange(directory_case, request)
        record = ["--record:" & directory_case, url]
        note_page =
          if is_written: noteWritten(directory_case, request)
          else: noteLarger(directory_case, request, bytes_file_max)
        count_before = server.heard.len
      server.routes = @[("/large/" & $i, Reply(status: 200, content_type: typed, body: large)),
          (PATH_SERVICE, reply_service)]
      check i == 3 or size == size_target  # file one byte below cap, at it, and one byte past it
      check binary.run(settings.toEnvironment, record) == toExited(answer, passage,
          settings.model, [noteCredential(KEY_CREDENTIAL), note_page, noteWritten(directory_case,
          request_service)])  # page written within cap, else named unwritten; gismu printed
      check fileExists(path) == is_written  # file past cap of replay never written
      let
        path_service = pathExchange(directory_case, request_service)
        label_page = if fileExists(path): readFile(path).readExchange.exchange.label else: ""
        label_service = readFile(path_service).readExchange.exchange.label
        notes = [
          noteCredential(KEY_CREDENTIAL),
          if is_written: noteReplayed(directory_case, request, label_page) else: note_page,
          noteReplayed(directory_case, request_service, label_service),
        ]
      check binary.run(settings.toEnvironment, record) == toExited(answer, passage,
          settings.model, notes)  # page replayed within cap, else sent again; service replayed
      check server.heard.len - count_before ==
          (if is_written: 2 else: 3)  # page and service once each; page again where unwritten
      if is_written: inc count_written else: inc count_unwritten
    check count_written == 2 and count_unwritten == 2  # file below cap and at it; past it, as found
    stopServer(server)


  test "exchange file that stands but cannot be read exits 1 with `Replay`, never traceback":
    # Review finding logic-5, 2026-10-29: run ended in traceback ``Error: unhandled exception:
    #   errno: 5 `Input/output error` [IOError]``, exit 1, naming no `Replay`.
    # Exchange file of mode `0000` at its path.
    # `fileExists` takes it, and open fails for user other than root.
    # Suite reading it as well runs as root, whom no permission refuses, so skips.
    let
      server = startServer()
      settings = Service.Claude.toSettings(server.port)
      text = example("lojban")
      directory_case = directory / "unreadable"
      request = requestService(settings, text.argument.toPassage)
      path = pathExchange(directory_case, request)
      opening = "Exchange should hold this request; got `unreadable: "
    server.routes = @[(PATH_SERVICE, toReplyMessages(text.answer, settings.model))]
    createDir(directory_case)
    writeFile(path, "")
    setFilePermissions(path, {})
    var is_readable = true  # Suite reads exchange file itself, as root does.
    try:
      discard readFile(path)
    except IOError:
      is_readable = false
    if is_readable: skip()  # IX.9: suite runs as root, whom no permission refuses
    else:
      for (flags, notes) in [
        (@["--replay:" & directory_case], ""),
        (@["--record:" & directory_case], noteCredential(KEY_CREDENTIAL) & "\n"),
      ]:
        let
          exited = binary.run(settings.toEnvironment, flags & @[text.argument])
          error = exited.report.readFramed(notes & opening, " at " &
              pathShown(directory_case, request) & "`.\n")
        check exited.code == 1 and exited.output == ""  # no gismu
        check error.isSome and error.get.len > 0 and
            '\n' notin error.get  # review finding logic-5, 2026-10-29: first line of error alone
    check server.heard.len == 0  # exchange file standing is refused, never sent around
    stopServer(server)


  test "link at path of exchange file is refused, naming it, before any read or send":
    # Recheck claim completeness-3, 2026-10-29.
    # Replay and record followed link, as clone keeps it, to file outside directory.
    # Refusal echoed its first line, as ``got
    #     `machine api.example.com login me password S3cretPassw0rd-from-netrc` at line 1 of …``.
    let
      server = startServer()
      settings = Service.Claude.toSettings(server.port)
      text = example("lojban")
      passage = text.argument.toPassage
      request = requestService(settings, passage)
      reply = toReplyMessages(text.answer, settings.model)
      directory_case = directory / "linked"
      outside = directory / "outside"
      path = pathExchange(directory_case, request)
      refused = toVerdictReplay("link or other than file at " & pathShown(directory_case, request))
    server.routes = @[(PATH_SERVICE, reply)]
    createDir(directory_case)
    createDir(outside)
    writeFile(outside / "netrc", "machine api.example.org login alice password SECRET-NETRC\n")
    writeFile(outside / "credentials", "https://alice:ghp_SECRET-TOKEN@github.com\n")
    writeFile(
      outside / "exchange",
      Exchange(label: LABEL_SUITE, request: request, reply: reply).toBytes,
    )
    createSymlink(outside / "netrc", outside / "chained")
    for target in [
      outside / "netrc",  # case as found: login of user, outside directory
      outside / "credentials",  # case as found: token git keeps, in URL
      "../outside/netrc",  # relative link out of directory
      outside / "chained",  # link to link
      outside / "exchange",  # exchange of this very request, standing outside
      "/proc/self/environ",  # environment of run, which `stat` reads as file
    ]:
      removeFile(path)
      createSymlink(target, path)
      for (flags, notes) in [
        (@["--replay:" & directory_case], newSeq[string]()),
        (@["--record:" & directory_case], @[noteCredential(KEY_CREDENTIAL)]),
      ]:
        let exited = binary.run(settings.toEnvironment, flags & @[text.argument])
        check exited == toExited(refused, passage, settings.model,
            notes)  # link named, never followed, whatever its target holds
        check "SECRET" notin exited.report  # no byte of target reaches report
    check server.heard.len == 0  # nothing sent around link
    check symlinkExists(path)  # link left standing, never written over
    stopServer(server)


  test "page over loopback follows redirect, reads markup, and cuts page past its cap":
    let
      page = example("page")
      reply_page = page.hops[^1][1]  # markup of windows-1252: script, style, comment, references
      large = PIECE_PAGE.repeat(BYTES_PAGE_MAX div PIECE_PAGE.len + 1)[0..BYTES_PAGE_MAX]
      reply_exact = Reply(status: 200, content_type: "text/plain", body: large[0 ..< ^1])
      reply_large = Reply(status: 200, content_type: "text/plain", body: large)
      server = startServer(
        @[
          ("/moved", Reply(status: 302, location: "/page")),
          ("/page", reply_page),
          ("/exact", reply_exact),
          ("/large", reply_large),
        ],
      )
      settings = Service.Claude.toSettings(server.port)
      reply_service = toReplyMessages(page.answer, settings.model)
      answer = Service.Claude.readReply(reply_service)
    server.routes.add (PATH_SERVICE, reply_service)
    for (start, final, reply_read) in [
      ("/moved", "/page", reply_page),
      ("/exact", "/exact", reply_exact),  # page of `BYTES_PAGE_MAX` bytes kept whole
      ("/large", "/large", Reply(
        status: 200,
        content_type: "text/plain",
        body: reply_exact.body,
        is_cut: true,
      )),  # one byte more cut, and rest unread
    ]:
      let paged = urlLoopback(server.port, final).readPage(reply_read)
      check paged.is_read  # page gives passage
      if not paged.is_read: continue
      let
        count_before = server.heard.len
        exited = binary.run(settings.toEnvironment, [urlLoopback(server.port, start)])
        heard = server.heard[count_before .. ^1]
      check exited == toExited(answer, paged.passage, settings.model,
          [noteCredential(KEY_CREDENTIAL)])  # gismu of passage page gives, cut lines first
      check heard.mapIt(it.target) == (if start == final: @[final] else: @[start, final]) &
          @[PATH_SERVICE]  # each hop once, then service
      check heard.len > 0 and heard[^1].body == settings.toBody(paged.passage)  # text of page
      check heard[0 ..< ^1].allIt(it.values("authorization").len == 0)  # page gets no credential
    let
      directory_case = directory / "page"
      url_moved = urlLoopback(server.port, "/moved")
      url_page = urlLoopback(server.port, "/page")
      passage = url_page.readPage(reply_page).passage
      requests = @["GET " & url_moved, "GET " & url_page, requestService(settings, passage)]
      paths = requests.mapIt(pathExchange(directory_case, it))
    check binary.run(settings.toEnvironment, ["--record:" & directory_case, url_moved]) ==
        toExited(answer, passage, settings.model, @[noteCredential(KEY_CREDENTIAL)] &
        requests.mapIt(noteWritten(directory_case, it)))  # each hop written
    stopServer(server)  # replay needs no server
    let exchanges = paths.mapIt(readFile(it).readExchange)
    check exchanges.allIt(it.is_read)  # each file reads back
    if exchanges.allIt(it.is_read):
      check exchanges.mapIt(it.exchange.request) == requests  # each hop, then service
      check exchanges.mapIt(it.exchange.reply) ==
          @[Reply(status: 302, location: "/page"), reply_page, reply_service]  # as served
      check binary.run(settings.toEnvironment, ["--replay:" & directory_case, url_moved]) ==
          toExited(answer, passage, settings.model, (0..2).mapIt(noteReplayed(directory_case,
          requests[it], exchanges[it].exchange.label)))  # same gismu, read from files alone


  test "page refused by status, type, coding, charset or text exits 1 with `Page`, naming it":
    let
      server = startServer()
      environment = Service.Claude.toSettings(server.port).toEnvironment
      credential = noteCredential(KEY_CREDENTIAL)
    for (path, reply) in [
      ("/gone", Reply(status: 404, content_type: "text/html", body: "<p>gone</p>")),
      ("/failed", Reply(status: 500)),
      ("/unchanged", Reply(status: 304)),  # no redirect, so status refused
      ("/pdf", Reply(status: 200, content_type: "application/pdf", body: "%PDF-1.7")),
      ("/zipped", Reply(
        status: 200,
        content_type: "text/html",
        content_encoding: "gzip",
        body: "\x1F\x8B\x08\x00",
      )),
      ("/japanese", Reply(status: 200, content_type: "text/plain; charset=shift_jis", body: "x")),
      ("/script", Reply(status: 200, content_type: "text/html", body: "<script>a()</script>")),
    ]:
      server.routes = @[(path, reply), (PATH_SERVICE, toReplyError(Service.Claude, 500))]
      let
        url = urlLoopback(server.port, path)
        paged = url.readPage(reply)
        count_before = server.heard.len
      check not paged.is_read  # pure reader refuses page
      if paged.is_read: continue
      check binary.run(environment, [url]) ==
          toExited(Failure.Page, paged.detail, [credential])  # named by what refused it
      check server.heard[count_before .. ^1].mapIt(it.target) == @[path]  # page alone, no service
    for location in ["", "ftp://example.org/file"]:
      server.routes = @[("/moved", Reply(status: 302, location: location))]
      check binary.run(environment, [urlLoopback(server.port, "/moved")]) ==
          toExited(Failure.Page, "redirect to " & location, [credential])  # no http target
    stopServer(server)


  test "redirect chain reads page within `COUNT_REDIRECTS_MAX` hops, and refuses one hop more":
    let
      server = startServer()
      settings = Service.Claude.toSettings(server.port)
      reply_page = Reply(status: 200, content_type: "text/plain", body: example("alice").argument)
      reply_service = toReplyMessages(example("alice").answer, settings.model)
      credential = noteCredential(KEY_CREDENTIAL)
    for count in 0 .. COUNT_REDIRECTS_MAX + 1:
      let chain = (0..count).mapIt("/chain/" & $count & "/" & $it)
      server.routes = (0..<count).mapIt((chain[it], Reply(status: 302, location: chain[it+1]))) &
          @[(chain[^1], reply_page), (PATH_SERVICE, reply_service)]
      let
        count_before = server.heard.len
        exited = binary.run(settings.toEnvironment, [urlLoopback(server.port, chain[0])])
        targets = server.heard[count_before .. ^1].mapIt(it.target)
      if count <= COUNT_REDIRECTS_MAX:
        let passage = urlLoopback(server.port, chain[^1]).readPage(reply_page).passage
        check exited == toExited(Service.Claude.readReply(reply_service), passage,
            settings.model, [credential])  # page read after each redirect
        check targets == chain & @[PATH_SERVICE]  # each hop once, then service
      else:
        check exited == toExited(Failure.Page, "more than " & $COUNT_REDIRECTS_MAX &
            " redirects", [credential])  # one redirect past cap refused
        check targets == chain[0..COUNT_REDIRECTS_MAX]  # hop past cap never requested
    stopServer(server)


  test "redirect loop exits 1 with `Page`, naming URL seen again, each URL requested once":
    let
      server = startServer()
      environment = Service.Claude.toSettings(server.port).toEnvironment
    for length in 1 .. COUNT_REDIRECTS_MAX + 1:
      for back in 0..<length:
        let loop = (0..<length).mapIt("/loop/" & $length & "/" & $back & "/" & $it)
        server.routes = (0..<length).mapIt((loop[it], Reply(
          status: 302,
          location: if it + 1 < length: loop[it+1] else: loop[back],
        )))
        let
          count_before = server.heard.len
          exited = binary.run(environment, [urlLoopback(server.port, loop[0])])
        check exited == toExited(Failure.Page, "redirect loop at " &
            urlLoopback(server.port, loop[back]), [noteCredential(KEY_CREDENTIAL)])  # URL seen
        check server.heard[count_before .. ^1].mapIt(it.target) == loop  # each URL once
    stopServer(server)


  test "refused or looping redirect names URL by scheme, host, port and path alone":
    # Recheck claim completeness-2, 2026-10-29.
    # Detail named whole URL.
    # So token capability or presigned URL holds in query reached report.
    # Yet `toPassage` keeps it from passage URL.
    let
      server = startServer()
      environment = Service.Claude.toSettings(server.port).toEnvironment
      capability = "/shared/doc?access_token=SECRET-CAPABILITY-123"
      signed = "/bucket/loop?X-Amz-Signature=SIGNED-SECRET-789"
      directory_case = directory / "trimmed"
      start = "https://localhost:8443/dl"
      presigned = "http://127.0.0.1:8080/bucket/obj?X-Amz-Signature=SIGNED-SECRET-456&" &
          "X-Amz-Credential=AKIAPROBE"
    server.routes = @[
      (capability, Reply(status: 302, location: urlLoopback(server.port, capability))),
      ("/dl-loop", Reply(status: 302, location: signed)),
      (signed, Reply(status: 302, location: signed)),
    ]
    for (path, trimmed) in [(capability, "/shared/doc"), ("/dl-loop", "/bucket/loop")]:
      check binary.run(environment, [urlLoopback(server.port, path)]) == toExited(Failure.Page,
          "redirect loop at " & urlLoopback(server.port, trimmed), [noteCredential(
          KEY_CREDENTIAL)])  # cases as found: token user gave, then token page gave in redirect
    stopServer(server)
    writeExchanges(directory_case, [Exchange(label: LABEL_SUITE, request: "GET " & start,
        reply: Reply(status: 302, location: presigned))])
    check binary.run([], ["--replay:" & directory_case, start]) == toExited(Failure.Page,
        "redirect to http://127.0.0.1:8080/bucket/obj", [noteReplayed(directory_case,
        "GET " & start, LABEL_SUITE)])  # as found: https falls; replayed, as suite drives no TLS
    var count = 0  # Cases made, so each refused location has start of its own.
    for user in USERS_REDIRECT:
      for query in QUERIES_REDIRECT:
        for fragment in FRAGMENTS_REDIRECT:  # 27 URLs, exhaustive, replayed for any scheme and host
          for (scheme, is_loop) in SCHEMES_REDIRECT:
            let
              url = scheme & "://" & user & "example.org:8080/page" & query & fragment
              start_case = if is_loop: url else: "https://example.org/start/" & $count
              opening = if is_loop: "redirect loop at " else: "redirect to "
            inc count
            writeExchanges(directory_case, [Exchange(label: LABEL_SUITE,
                request: "GET " & start_case, reply: Reply(status: 302, location: url))])
            let exited = binary.run([], ["--replay:" & directory_case, start_case])
            check exited == toExited(Failure.Page, opening & scheme & "://example.org:8080/page",
                [noteReplayed(directory_case, "GET " & start_case,
                LABEL_SUITE)])  # RFC 3986 appendix `B`: scheme, host, port and path alone
            check "SECRET" notin exited.report  # no user part, query or fragment named


  test "request off loopback goes through proxy environment names, and credential never with it":
    let
      page = Reply(status: 200, content_type: "text/plain", body: example("alice").argument)
      url = "http://example.org/alice"
      proxy = startServer(@[(url, page)])
      service = startServer()
      settings = Service.Claude.toSettings(service.port)
      reply = toReplyMessages(example("alice").answer, settings.model)
      url_proxy = urlLoopback(proxy.port, "")
      proxies = @[("http_proxy", url_proxy), ("https_proxy", url_proxy)]
    service.routes = @[(PATH_SERVICE, reply)]
    check binary.run(settings.toEnvironment & proxies, [url]) ==
        toExited(Service.Claude.readReply(reply), url.readPage(page).passage, settings.model,
        [noteCredential(KEY_CREDENTIAL)])  # page read through proxy
    check proxy.heard.mapIt(it.target) == @[url]  # absolute form, as proxy reads it
    check service.heard.len == 1  # service on loopback goes direct
    let
      endpoint = "https://api.example.org" & PATH_SERVICE
      tunnelled = binary.run(settings.toEnvironment & proxies & @[(KEY_ENDPOINT, endpoint)],
          [example("lojban").argument])
    check tunnelled.code == 1 and tunnelled.output == ""  # proxy refused tunnel
    check tunnelled.report.startsWith(noteCredential(KEY_CREDENTIAL) &
        "\nService or page should answer; got `")  # refusal named as `Network`
    check proxy.heard.mapIt(it.target) == @[url, "api.example.org:443"]  # tunnel, never direct
    check proxy.heard.allIt(it.lines.allIt(CREDENTIAL_SUITE notin it))  # credential never seen
    check service.heard.len == 1  # nothing else reached service
    stopServer(proxy)
    stopServer(service)


  test "page redirect chooses proxy again for each hop, through proxy to loopback and back":
    # Recheck claim records-10, 2026-10-29.
    # Record said each hop chooses proxy again, and no test held it.
    # So build choosing proxy once, for URL given, passed every suite.
    # `0.0.0.0` is no loopback host by name, so proxy serves it.
    # Kernel reaches it on loopback.
    # So build choosing no proxy for it meets server of suite, never host off loopback.
    let
      direct = startServer()
      proxy = startServer()
      settings = Service.Claude.toSettings(direct.port)
      page = Reply(status: 200, content_type: "text/plain", body: example("alice").argument)
      reply = toReplyMessages(example("alice").answer, settings.model)
      answer = Service.Claude.readReply(reply)
      url_proxy = urlLoopback(proxy.port, "")
      proxies = @[("http_proxy", url_proxy), ("https_proxy", url_proxy)]
      environment = settings.toEnvironment & proxies
      proxied = "http://example.org/start"
      landing = urlLoopback(direct.port, "/page")
      back = "http://0.0.0.0:" & $direct.port & "/back"
    proxy.routes = @[(proxied, Reply(status: 302, location: landing)), (back, page)]
    direct.routes = @[
      ("/page", page),
      ("/start", Reply(status: 302, location: back)),
      (PATH_SERVICE, reply),
    ]
    check binary.run(environment, [proxied]) == toExited(answer, landing.readPage(
        page).passage, settings.model, [noteCredential(KEY_CREDENTIAL)])  # page read
    check proxy.heard.mapIt(it.target) == @[proxied]  # first hop through proxy, absolute form
    check direct.heard.mapIt(it.target) == @["/page", PATH_SERVICE]  # loopback hop direct
    let (count_proxy, count_direct) = (proxy.heard.len, direct.heard.len)
    check binary.run(environment, [urlLoopback(direct.port, "/start")]) == toExited(answer,
        back.readPage(page).passage, settings.model, [noteCredential(KEY_CREDENTIAL)])  # read
    check direct.heard[count_direct .. ^1].mapIt(it.target) ==
        @["/start", PATH_SERVICE]  # loopback hop direct, then service
    check proxy.heard[count_proxy .. ^1].mapIt(it.target) == @[back]  # next hop through proxy
    stopServer(direct)
    stopServer(proxy)


  test "settings refused exit 2 naming variable, and send or write nothing":
    let
      server = startServer()
      endpoint = urlLoopback(server.port, PATH_SERVICE)
      directory_case = directory / "settings"
      every = @[@[], @["--record:" & directory_case], @["--replay:" & directory_case]]
      sending = every[0..1]
      chat = @[(KEY_SERVICE, "chat"), (KEY_ENDPOINT, endpoint), (KEY_MODEL, MODEL_SUITE)]
    for (modes, environment, problem) in [
      (every, @[(KEY_SERVICE, "bogus")], "Service should be `claude`, `openrouter` or `chat`; " &
          "got `bogus` for `RICTADNI_SERVICE`."),
      (every, @[(KEY_SERVICE, "Claude")], "Service should be `claude`, `openrouter` or " &
          "`chat`; got `Claude` for `RICTADNI_SERVICE`."),  # spelled as enum, no fold
      (every, @[(KEY_EFFORT, "extreme")], "Effort should be `low`, `medium`, `high`, `xhigh` " &
          "or `max`; got `extreme` for `RICTADNI_EFFORT`."),
      (every, @[(KEY_ENDPOINT, "http://api.example.org/v1")], "Endpoint should be https, or " &
          "http to loopback host; got `http://api.example.org/v1` for `RICTADNI_ENDPOINT`."),
      (every, @[(KEY_ENDPOINT, "api.example.org/v1")], PROBLEM_ENDPOINT_URL &
          "`api.example.org/v1` for `RICTADNI_ENDPOINT`."),  # no URL, so no scheme to name
      (every, @[(KEY_ENDPOINT, "https:///v1/messages")], PROBLEM_ENDPOINT_URL &
          "`https:///v1/messages` for `RICTADNI_ENDPOINT`."),  # https, yet no host
      (every, @[(KEY_ENDPOINT, "https://api.example.org/v1 x")], PROBLEM_ENDPOINT_URL &
          "`https://api.example.org/v1 x` for `RICTADNI_ENDPOINT`."),  # https, yet whitespace
      (every, @[(KEY_ENDPOINT, "https://api.anthropic.com:65536/v1/messages")],
          PROBLEM_ENDPOINT_PORT & "`https://api.anthropic.com:65536/v1/messages` for " &
          "`RICTADNI_ENDPOINT`."),  # recheck claim regressions-app-5, 2026-10-29: named scheme
      (every, @[(KEY_ENDPOINT, "https://api.anthropic.com:0/v1/messages")], PROBLEM_ENDPOINT_PORT &
          "`https://api.anthropic.com:0/v1/messages` for `RICTADNI_ENDPOINT`."),  # as found
      (every, @[(KEY_ENDPOINT, "http://127.0.0.1:99091/v1/messages")], PROBLEM_ENDPOINT_PORT &
          "`http://127.0.0.1:99091/v1/messages` for `RICTADNI_ENDPOINT`."),  # http to loopback
      (every, @[(KEY_SERVICE, "chat")], "Endpoint should be named for service `chat`; got `` " &
          "for `RICTADNI_ENDPOINT`."),
      (every, chat[0..1], "Model should be named for service `chat`; got `` for " &
          "`RICTADNI_MODEL`."),
      (every, @[(KEY_WORKSPACE, "wrkspc_a\rb")], PROBLEM_WORKSPACE & "`wrkspc_a\\u{D}b` for " &
          "`RICTADNI_WORKSPACE`."),  # carriage return would split header
      (every, @[(KEY_WORKSPACE, "wrkspc_a\nb")], PROBLEM_WORKSPACE & "`wrkspc_a\\u{A}b` for " &
          "`RICTADNI_WORKSPACE`."),
      (every, @[(KEY_WORKSPACE, "wrkspc_a b")], PROBLEM_WORKSPACE & "`wrkspc_a b` for " &
          "`RICTADNI_WORKSPACE`."),
      (every, @[(KEY_WORKSPACE, "workspace_a")], PROBLEM_WORKSPACE & "`workspace_a` for " &
          "`RICTADNI_WORKSPACE`."),  # opening other than ID of workspace
      (every, @[(KEY_WORKSPACE, WORKSPACE_LONG)], PROBLEM_WORKSPACE & "`" & WORKSPACE_LONG &
          "` for `RICTADNI_WORKSPACE`."),  # one byte past cap
      (every, @[(KEY_SERVICE, "openrouter"), (KEY_WORKSPACE, "wrkspc_a")], "Workspace should " &
          "be named for service `claude` alone; got `wrkspc_a` for `RICTADNI_WORKSPACE`."),
      (every, chat & @[(KEY_WORKSPACE, " ")], "Workspace should be named for service `claude` " &
          "alone; got ` ` for `RICTADNI_WORKSPACE`."),  # any value set, blank included
      (sending, @[(KEY_ENDPOINT, endpoint), (KEY_CREDENTIAL, "sk-ant-sec\rret")],
          "Credential should hold visible ASCII alone; got byte `13` at `10` for " &
          "`RICTADNI_API_KEY`."),  # carriage return would split header
      (sending, @[(KEY_ENDPOINT, endpoint), (KEY_CREDENTIAL, "sk-or-secret")],
          "Credential should be issued by service `claude`; got opening `sk-or-` for " &
          "`RICTADNI_API_KEY`."),
      (sending, @[("ANTHROPIC_API_KEY", "sk-or-secret")], "Credential should be issued by " &
          "service `claude`; got opening `sk-or-` for `ANTHROPIC_API_KEY`."),  # default endpoint
      (sending, @[(KEY_SERVICE, "openrouter"), ("OPENROUTER_API_KEY", "sk-ant-secret")],
          "Credential should be issued by service `openrouter`; got opening `sk-ant-` for " &
          "`OPENROUTER_API_KEY`."),
      (sending, @[], "Credential should be set in `RICTADNI_API_KEY` or " &
          "`ANTHROPIC_API_KEY`; got ``."),  # review finding rules-3, 2026-10-29: was `got none.`
      (sending, @[(KEY_SERVICE, "openrouter"), ("ANTHROPIC_API_KEY", "sk-ant-secret")],
          "Credential should be set in `RICTADNI_API_KEY` or `OPENROUTER_API_KEY`; got " &
          "``."),  # usual name of other service unread
      (sending, @[(KEY_ENDPOINT, endpoint)], "Credential should be set in " &
          "`RICTADNI_API_KEY` alone, since host of endpoint is not `api.anthropic.com`; " &
          "got ``."),  # endpoint off host of service reads first name alone
      (sending, @[(KEY_SERVICE, "openrouter"), (KEY_ENDPOINT, endpoint), ("OPENROUTER_API_KEY",
          "sk-or-secret")], "Credential should be set in `RICTADNI_API_KEY` alone, since " &
          "host of endpoint is not `openrouter.ai`; got ``."),
      (sending, chat & @[("ANTHROPIC_API_KEY", "sk-ant-secret"), ("OPENROUTER_API_KEY",
          "sk-or-secret")], "Credential should be set in `RICTADNI_API_KEY`; got ``."),
    ]:
      for flags in modes:
        let exited = binary.run(environment, flags & @[example("lojban").argument])
        check exited == Exited(report: problem & "\n", code: 2)  # problem alone, nothing printed
        check environment.allIt(it[0] notin NAMES_CREDENTIAL or
            it[1] notin exited.report)  # value of credential never named
    check server.heard.len == 0  # nothing sent
    check not dirExists(directory_case)  # nothing written
    stopServer(server)


  test "setting comes from its variable, else from file of settings, else from service":
    let
      directory_case = directory / "settings_kept"  # never made, so report names stamp of request
      path = directory / "settings.nif"
      argument = example("lojban").argument
      passage = argument.toPassage
      (claude, router) = (Service.Claude.toSettings, Service.OpenRouter.toSettings)

    func changed(settings: Settings; model = "", effort = Effort.Xhigh): Settings =
      ## Give settings with other model, where one is named, and with effort.
      result = settings
      if model.len > 0: result.model = model
      result.effort = some(effort)

    for (lines, environment, expected) in [
      ("", @[], claude),
      ("(service openrouter)", @[], router),
      ("(model \"" & MODEL_SUITE & "\")", @[], claude.changed(model = MODEL_SUITE)),
      ("(effort low)", @[], claude.changed(effort = Effort.Low)),
      ("(service openrouter) # mine # (effort max)", @[], router.changed(effort = Effort.Max)),
      ("(model \"" & MODEL_SUITE & "\") (effort max)", @[(KEY_MODEL, MODEL_SERVED), (KEY_EFFORT,
          "low")], claude.changed(MODEL_SERVED, Effort.Low)),  # variable goes first
      ("(service openrouter) (model \"" & MODEL_SUITE & "\") (effort max)", @[
          (KEY_SERVICE.toKeyOld, "claude"), (KEY_MODEL.toKeyOld, MODEL_SERVED),
          (KEY_EFFORT.toKeyOld, "low")], claude.changed(MODEL_SERVED, Effort.Low)),  # so does old
      ("(model \"" & MODEL_SUITE & "\")", @[(KEY_SERVICE, "claude")],
          claude.changed(model = MODEL_SUITE)),  # service of file, which it need not name
      ("(service claude) (model \"" & MODEL_SUITE & "\") (effort max)", @[(KEY_SERVICE,
          "openrouter")], router.changed(effort = Effort.Max)),  # model is that of other service
      ("(service claude) (model \"" & MODEL_SUITE & "\")", @[(KEY_SERVICE, "openrouter"),
          (KEY_MODEL, MODEL_SERVED)], router.changed(model = MODEL_SERVED)),
    ]:
      checkpoint lines
      writeFile(path, "(rictadni 1 " & lines & ")\n")
      let shown = pathShown(directory_case, requestService(expected, passage))
      check binary.run(environment & @[(KEY_SETTINGS, path)], ["--replay:" & directory_case,
          argument]) == toExited(toVerdictReplay("missing at " & shown), passage, expected.model,
          [])  # stamp holds endpoint, model and effort


  test "file of settings is that of user, else one that `RICTADNI_SETTINGS` names":
    let
      directory_case = directory / "settings_place"
      (folder, home) = (directory / "user", directory / "home")
      path = directory / "settings_named.nif"
      argument = example("lojban").argument
      passage = argument.toPassage
    for (parent, effort) in [(folder, "low"), (home / ".config", "high")]:
      createDir(parent / "rictadni")
      writeFile(parent / "rictadni" / "settings.nif", "(rictadni 1 (effort " & effort & "))")
    writeFile(path, "(rictadni 1 (effort medium))")
    createDir(directory / "rictadni")  # Folder that relative path would lead to.
    writeFile(directory / "rictadni" / "settings.nif", "(rictadni 1 (effort max))")
    for (named, user, effort) in [
      ("", folder, Effort.Low),
      (path, folder, Effort.Medium),
      ("", "", Effort.High),  # no folder named, so that of home
      ("", ".", Effort.High),  # relative one counts as none (XDG Base Directory, 0.81)
    ]:
      checkpoint named & " " & user
      var expected = Service.Claude.toSettings
      expected.effort = some(effort)
      let shown = pathShown(directory_case, requestService(expected, passage))
      check binary.runLine([(KEY_FOLDER, user), (KEY_SETTINGS, named), ("HOME", home)],
          [binary.path, "--replay:" & directory_case, argument].map(quoteShell).join(" "),
          folder = directory) == toExited(toVerdictReplay("missing at " & shown), passage,
          expected.model, [])


  test "file of settings that stands but is none that reads whole exits 2, also at its usual place":
    let
      folder = directory / "user_broken"
      place = folder / "rictadni" / "settings.nif"
      argument = example("lojban").argument
      refused = "File of settings should be one file of at most 65536 bytes that you can read; " &
          "got `"
    createDir(place.parentDir)

    proc checkRefused(name: string) =
      ## Check that run ends at once and names file, under each way that leads to it.
      for environment in [@[(KEY_FOLDER, folder)], @[(KEY_SETTINGS, place)]]:
        checkpoint name & " " & environment[0][0]
        let exited = binary.run(environment, ["--replay:" & directory, argument])
        check exited == Exited(code: 2, report: refused & place & "`.\n")

    createDir(place)
    checkRefused("folder")
    removeDir(place)
    createSymlink(folder / "nowhere", place)
    checkRefused("link that leads nowhere")
    removeFile(place)
    createSymlink("/dev/null", place)  # Pipe would keep run waiting, were it read.
    checkRefused("device")
    removeFile(place)
    writeFile(place, "(rictadni 1)" & " ".repeat(65_536))
    checkRefused("file past its cap")
    removeFile(place)
    if geteuid() != 0:  # Root reads each file, whatever its mode.
      writeFile(place, "(rictadni 1)")
      setFilePermissions(place, {})
      checkRefused("file that nobody may read")
      removeFile(place)
    removeDir(folder)


  test "file of settings that cannot be read whole exits 2 naming each line, and sends nothing":
    let
      server = startServer()  # Holds its port, so page that is served by fault ends at once.
      endpoint = urlLoopback(server.port, PATH_SERVICE)
      path = directory / "settings_refused.nif"
      environment = @[(KEY_ENDPOINT, endpoint), (KEY_CREDENTIAL, CREDENTIAL_SUITE),
          (KEY_PAGE, directory / "settings_page.html")]
    writeFile(directory / "settings_page.html", "<main>" & MARK_TEXT & MARK_MAIN)
    writeFile(path, "(rictadni 1\n  (effort huge)\n  (model \"a\")\n  (endpoint \"b\")\n)\n")
    for (named, report) in [
      (path, path & ":2: This takes one of these: low, medium, high, xhigh, max. Line holds " &
          "`(effort huge)`.\n" & path & ":4: No action is called `endpoint`.\n"),
      (directory / "none.nif", "File of settings should be one file of at most 65536 bytes that " &
          "you can read; got `" & directory / "none.nif" & "`.\n"),
    ]:
      for arguments in [@[example("lojban").argument], @["--serve:" & $server.port]]:
        check binary.run(environment & @[(KEY_SETTINGS, named)], arguments) ==
            Exited(report: report, code: 2)
    check server.heard.len == 0  # nothing sent
    stopServer(server)


  test "port of file of settings serves page where flag `--serve` names none":
    let
      path = directory / "settings_port.nif"
      path_page = directory / "settings_port.html"
      (taken, other) = (newSocket(), newSocket())  # Both ports held, so report names port tried.
    writeFile(path_page, "<main>" & MARK_TEXT & MARK_MAIN)
    for socket in [taken, other]:
      socket.bindAddr(Port(0), "127.0.0.1")
      socket.listen()
    let (port, port_other) = ($int(taken.getLocalAddr[1]), $int(other.getLocalAddr[1]))
    writeFile(path, "(rictadni 1 (port " & port & "))")
    for (flag, tried) in [("--serve", port), ("--serve:" & port_other, port_other)]:
      let exited = binary.run([(KEY_PAGE, path_page), (KEY_SETTINGS, path)], ["--replay:" &
          directory, flag])
      check exited.code == 2
      check exited.report.startsWith("Port `" & tried & "` of loopback should be free; got `")
    taken.close()
    other.close()


  test "each name `LOJBAN_TAGGER_*` is read where its name `RICTADNI_*` is unset or empty":
    # Ruling of D1 on #946: each reader still takes old name.
    # So variable set before rename still works, and problem names variable read.
    # New name wins where both are set.
    let
      server = startServer()
      endpoint = urlLoopback(server.port, PATH_SERVICE)
      argument = example("lojban").argument
    for (key, value, problem) in [
      (KEY_SERVICE, "bogus", "Service should be `claude`, `openrouter` or `chat`; got `bogus` " &
          "for `"),
      (KEY_EFFORT, "extreme", "Effort should be `low`, `medium`, `high`, `xhigh` or `max`; got " &
          "`extreme` for `"),
      (KEY_ENDPOINT, "http://api.example.org/v1", "Endpoint should be https, or http to " &
          "loopback host; got `http://api.example.org/v1` for `"),
      (KEY_WORKSPACE, "bogus", PROBLEM_WORKSPACE & "`bogus` for `"),
      (KEY_CREDENTIAL, "sk-or-secret", "Credential should be issued by service `claude`; got " &
          "opening `sk-or-` for `"),
    ]:
      let old = key.toKeyOld
      for environment in [@[(old, value)], @[(key, ""), (old, value)]]:  # unset, then empty
        check binary.run(environment, [argument]) ==
            Exited(report: problem & old & "`.\n", code: 2)  # old name read, and named
      check binary.run(@[(key, value), (old, "other")], [argument]) ==
          Exited(report: problem & key & "`.\n", code: 2)  # new name wins
    let chat = @[(KEY_SERVICE, "chat"), (KEY_ENDPOINT, endpoint)]
    check binary.run(chat, [argument]) == Exited(report: "Model should be named for service " &
        "`chat`; got `` for `" & KEY_MODEL & "`.\n", code: 2)  # neither name gives model
    for environment in [@[(KEY_MODEL.toKeyOld, MODEL_SUITE)], @[(KEY_MODEL, ""),
        (KEY_MODEL.toKeyOld, MODEL_SUITE)]]:
      check binary.run(chat & environment, [argument]) == Exited(report: "Credential should be " &
          "set in `" & KEY_CREDENTIAL & "`; got ``.\n", code: 2)  # old name gives model
    check server.heard.len == 0  # nothing sent
    stopServer(server)


  test "endpoint refused names fault of its port, and of its scheme where URL is well formed":
    # Recheck claim regressions-app-5, 2026-10-29.
    # Every refusal said endpoint should be https.
    # Yet value was https, or http to loopback host, and its port alone was refused.
    let
      text = example("lojban")
      passage = text.argument.toPassage
      missing = directory / "endpoints_missing"  # never made, so exchange of each request misses
    var count_port, count_scheme, count_taken = 0
    for (opening, is_carrying) in OPENINGS_ENDPOINT:
      for (port, is_taken) in PORTS_URL:  # 65 endpoints, exhaustive
        var settings = Service.Claude.toSettings
        settings.endpoint = opening & port & "/v1/messages"
        let
          named = "`" & settings.endpoint & "` for `" & KEY_ENDPOINT & "`.\n"
          exited = binary.run(
            [(KEY_ENDPOINT, settings.endpoint)],
            ["--replay:" & missing, text.argument],
          )
        if not is_taken:
          inc count_port
          check exited == Exited(report: PROBLEM_ENDPOINT_PORT & named,
              code: 2)  # RFC 6335 6: port named first, whatever scheme and host
        elif not is_carrying:
          inc count_scheme
          check exited == Exited(report: PROBLEM_ENDPOINT_SCHEME & named,
              code: 2)  # URL well formed, so http to host off loopback is fault
        else:
          inc count_taken
          check exited == toExited(toVerdictReplay("missing at " & pathShown(missing,
              requestService(settings, passage))), passage, settings.model,
              [])  # endpoint taken, so replay asks exchange of its request
    check count_port > 0 and count_scheme > 0 and count_taken > 0  # each side of law reached
    check not dirExists(missing)  # replay makes nothing


  test "usage error exits 2, prints usage, and sends or writes nothing":
    let
      server = startServer()
      directory_case = directory / "usage"
      environment = Service.Claude.toSettings(server.port).toEnvironment
    for arguments in [
      newSeq[string](),
      @["--record:"],
      @["--replay:"],
      @["--record:", TEXT_GIVEN],  # flag of empty directory, though text reads as tag
      @["--replay:", "mi ciska"],
      @["--record:" & directory_case],  # no passage
      @["--replay:" & directory_case],
      @["mi ciska", "--record:" & directory_case],  # flag after first argument
      @["--replay:" & directory_case, "--replay:" & directory_case, "mi ciska"],
      @["--record:" & directory_case, "mi", "--replay:" & directory_case],
      @[""],  # blank passage
      @[" ", "\t"],
      @["--record:" & directory_case, "\n"],
      @["-", "mi ciska"],  # `-` alone reads standard input, so text after it is flag
      @["--record:" & directory_case, "-", "mi"],
      @["--nif"],  # no passage
      @["--nif", "--nif", "mi ciska"],  # flag twice
      @["--nif", "--serve"],  # page reads NIF of each run already
      @["mi ciska", "--nif"],  # flag after first argument
    ]:
      check binary.run(environment, arguments) == Exited(report: USAGE, code: 2)  # usage alone
    check server.heard.len == 0  # nothing sent
    check not dirExists(directory_case)  # nothing written
    stopServer(server)


  test "flag before text but mode or `--`, and any after it, exits 2 with usage, sending nothing":
    randomize(0)
    let
      server = startServer()
      directory_case = directory / "flags"  # never made, so nothing reads or writes it
      live = Service.Claude.toSettings(server.port).toEnvironment
      pool = poolFlags(directory_case)
    for arguments in [
      @["--help"],
      @["-h"],
      @["--replay=" & directory_case, "mi ciska lo xatra"],
      @["--replay", directory_case, "mi ciska lo xatra"],
    ]:
      for environment in [live, live & @[(KEY_SERVICE, "bogus")]]:  # credential, then bad service
        check binary.run(environment, arguments) == Exited(report: USAGE,
            code: 2)  # review finding logic-3, 2026-10-29: each sent paid request with credential
    # Recheck claim completeness-2, 2026-10-29.
    # Each flag below, after text, went out in passage of paid request with credential, as
    #     `mi ciska lo xatra --replay=…`.
    # Tag printed, exit 0.
    for arguments in [
      @["mi ciska lo xatra", "--replay=" & directory_case],
      @["mi ciska lo xatra", "--replay", directory_case],
      @["mi ciska lo xatra", "--help"],
      @["mi ciska lo xatra", "-h"],
    ]:
      for environment in [live, live & @[(KEY_SERVICE, "bogus")]]:  # credential, then bad service
        check binary.run(environment, arguments) == Exited(report: USAGE,
            code: 2)  # case as found: flag after text read before any setting
    var passed, count_after = 0
    for (arguments, flag, is_leading) in served(pool):
      if is_leading and flag.isFlagTaken:
        continue  # random flag usage takes before text; tests above and below
      inc passed
      if not is_leading: inc count_after
      check binary.run(live, arguments) == Exited(report: USAGE,
          code: 2)  # any other flag before text, and any flag after its first word
    check passed >= FLOOR_FLAGS  # guard leaves enough flags refused
    check count_after >= FLOOR_FLAGS_AFTER  # flags after first word of text are common
    check server.heard.len == 0  # nothing sent, though credential and endpoint are set
    check not dirExists(directory_case)  # nothing written
    stopServer(server)


  test "`--` ends flags, so passage after it may open with `-`":
    let
      directory_case = directory / "dashes"  # never made, so exchange of each request misses
      settings = Service.Claude.toSettings
    for (arguments, text) in [
      (@["--", "-ish"], "-ish"),
      (@["--", "--help"], "--help"),
      (@["--", "-", "mi"], "- mi"),
      (@["--", "--record:" & directory_case], "--record:" & directory_case),
      (@["--", "mi", "--replay:" & directory_case], "mi --replay:" & directory_case),
    ]:
      let
        passage = text.toPassage
        shown = pathShown(directory_case, requestService(settings, passage))
      check binary.run([], @["--replay:" & directory_case] & arguments) ==
          toExited(toVerdictReplay("missing at " & shown), passage, settings.model,
          [])  # passage after `--` read as text, flag of mode among it too


  test "one argument shaped as URL whose port `isURL` refuses exits 2 naming URL, then usage":
    # Recheck claims completeness-4 and regressions-app-1, 2026-10-29.
    # Argument went as passage of paid request, and tag of its text printed with exit 0.
    # Page was never asked.
    randomize(0)
    let
      server = startServer()
      settings = Service.Claude.toSettings(server.port)
      live = settings.toEnvironment
      directory_case = directory / "ports"  # never made where run is refused
      missing = directory / "ports_missing"  # never made, so exchange of each request misses
      every = @[@[], @["--"], @["--record:" & directory_case], @["--replay:" & directory_case]]
      pool = poolPorts()
    server.routes = @[
      ("/ok", Reply(status: 200, content_type: "text/plain", body: example("alice").argument)),
      (PATH_SERVICE, toReplyMessages(example("alice").answer, settings.model)),
    ]
    for url in ["http://127.0.0.1:109821/ok", urlLoopback(server.port + 65_536, "/ok")]:
      for flags in every:
        for environment in [live, live & @[(KEY_SERVICE, "bogus")]]:  # credential, then bad service
          check binary.run(environment, flags & @[url]) == Exited(report: problemPort(url) & "\n" &
              USAGE, code: 2)  # case as found, then port that wraps to port of server; no setting
    check server.heard.len == 0  # neither page nor service asked, so nothing paid for
    check not dirExists(directory_case)  # nothing written
    check binary.run([], ["https://alice:SECRET-PASSWORD@example.org:99999/page?access_token=" &
        "SECRET-TOKEN#SECRET-FRAGMENT"]) == Exited(report: problemPort(
        "https://example.org:99999/page") & "\n" & USAGE, code: 2)  # URL by parts `toPassage` keeps
    var
      cases: seq[(string, bool)]
      count_taken, count_refused = 0
    for (port, is_taken) in PORTS_URL:
      for opening in OPENINGS_PORT: cases.add (opening & port & "/page", is_taken)
    for (url, port) in served(pool):
      let is_taken = port.len <= 5 and port.parseInt in 1..65_535  # pool draws digits alone
      if is_taken: inc count_taken else: inc count_refused
      cases.add (url, is_taken)
    for (url, is_taken) in cases:
      let exited = binary.run([], ["--replay:" & missing, url])
      if is_taken:
        check exited == toExited(toVerdictReplay("missing at " & pathShown(missing,
            "GET " & url)), [])  # page asked: exchange of its first hop misses
        continue
      check exited == Exited(report: problemPort(url) & "\n" & USAGE,
          code: 2)  # RFC 6335 6: port of 16 bits, 0 reserved; argument never passage
    check count_taken >= FLOOR_PORTS_TAKEN  # random URLs taken are common
    check count_refused >= FLOOR_PORTS_REFUSED  # random URLs refused are common
    for (arguments, input) in [
      (@["http://127.0.0.1:109821/ok notes"], ""),  # one argument holding space
      (@["http://127.0.0.1:109821/ok", "notes"], ""),  # two arguments
      (@["https:///ok"], ""),  # no host, so no shape of URL
      (@["-"], "http://127.0.0.1:109821/ok"),  # text of input, which goes as text given
    ]:
      let
        passage = (if input.len > 0: input else: arguments.join(" ")).toPassage
        shown = pathShown(missing, requestService(Service.Claude.toSettings, passage))
      check binary.run([], @["--replay:" & missing] & arguments, input = input) == toExited(
          toVerdictReplay("missing at " & shown), passage, Service.Claude.toSettings.model,
          [])  # text shaped otherwise goes as passage
    check not dirExists(missing)  # replay makes nothing
    stopServer(server)


  test "URL argument and endpoint refused for host or user part name authority, never port":
    # Recheck claims regressions-cli-6 and completeness-5, 2026-10-29.
    # Argument `http://user[1]@example.org/page` gave ``URL should name port of one to five digits
    #     from 1 to 65535, or none; got `http://example.org/page`.``.
    # Endpoint `https://[api.anthropic.com]/v1/messages` gave same rule, though neither names port.
    let
      text = example("lojban")
      passage = text.argument.toPassage
      missing = directory / "authorities_missing"  # never made, so exchange of each request misses
    for (url, echoed) in [
      ("http://user[1]@example.org/page", "http://example.org/page"),  # user part dropped, as now
      ("http://[example.org]/page", "http://[example.org]/page"),
    ]:
      check binary.run([], [url]) == Exited(report: problemAuthority(echoed) & "\n" & USAGE,
          code: 2)  # cases as found, of argument
    for endpoint in ["https://[api.anthropic.com]/v1/messages",
        "https://[fe80::1%25eth0]:8443/v1/messages"]:
      check binary.run([(KEY_ENDPOINT, endpoint)], [text.argument]) == Exited(report:
          PROBLEM_ENDPOINT_AUTHORITY & "`" & endpoint & "` for `" & KEY_ENDPOINT & "`.\n",
          code: 2)  # cases as found, of endpoint
    var count_taken, count_port, count_authority = 0
    for (user, is_user) in USERS_AUTHORITY:
      for (host, is_host) in HOSTS_AUTHORITY:
        for (port, is_port) in PORTS_AUTHORITY:  # 108 authorities, exhaustive
          var settings = Service.Claude.toSettings
          settings.endpoint = "https://" & user & host & port & "/v1/messages"
          let
            url = "http://" & user & host & port & "/page"
            argued = binary.run([], ["--replay:" & missing, url])
            configured = binary.run([(KEY_ENDPOINT, settings.endpoint)],
                ["--replay:" & missing, text.argument])
            named = "`" & settings.endpoint & "` for `" & KEY_ENDPOINT & "`.\n"
          if is_user and is_host and is_port:
            inc count_taken
            check argued == toExited(toVerdictReplay("missing at " & pathShown(missing,
                "GET " & url)), [])  # page asked: exchange of its first hop misses
            check configured == toExited(toVerdictReplay("missing at " & pathShown(
                missing, requestService(settings, passage))), passage, settings.model,
                [])  # endpoint taken, so replay asks exchange of its request
          elif is_user and is_host:
            inc count_port
            check argued == Exited(report: problemPort(url.dropSecrets) & "\n" & USAGE,
                code: 2)  # port alone fails (`isPortFaulty`)
            check configured == Exited(report: PROBLEM_ENDPOINT_PORT & named, code: 2)  # same
          else:
            inc count_authority
            check argued == Exited(report: problemAuthority(url.dropSecrets) & "\n" & USAGE,
                code: 2)  # RFC 3986 3.2: user part or host fails, whatever port
            check configured == Exited(report: PROBLEM_ENDPOINT_AUTHORITY & named,
                code: 2)  # same, for endpoint
    check count_taken == 12 and count_port == 12 and count_authority == 84  # each side reached
    check not dirExists(missing)  # replay makes nothing


  test "text holding no visible character exits 2 with usage, as exported `isBlank` reads it":
    randomize(0)
    let
      server = startServer()
      live = Service.Claude.toSettings(server.port).toEnvironment
      directory_case = directory / "blank"  # never made, so exchange of each request misses
      settings = Service.Claude.toSettings
      pool = poolBlank()
    for text in ["\xEF\xBB\xBF", "\xC2\xA0"]:  # `suggester $'\xEF\xBB\xBF'`, then lone NBSP
      for environment in [live, @[(KEY_SERVICE, "bogus")]]:  # credential, then bad service
        check binary.run(environment, [text]) == Exited(report: USAGE,
            code: 2)  # review finding logic-11, 2026-10-29: empty passage went out, paid
    check server.heard.len == 0  # nothing sent
    var count_blank, count_visible = 0
    for text in served(pool):
      let exited = binary.run([], ["--replay:" & directory_case, text])
      if text.isBlank:
        inc count_blank
        check exited == Exited(report: USAGE, code: 2)  # blank text read as no text given
        continue
      inc count_visible
      let
        passage = text.toPassage
        shown = pathShown(directory_case, requestService(settings, passage))
        expected =
          if text.readTagGiven.isSome: text.toExitedGiven
          else: toExited(toVerdictReplay("missing at " & shown), passage, settings.model, [])
      check exited == expected  # text holding visible character asks shortcut, then service
    check count_blank >= FLOOR_BLANK  # blank texts are common
    check count_visible >= FLOOR_VISIBLE  # texts holding visible character are common
    stopServer(server)


  test "text blank up to its cut at `BYTES_PASSAGE_MAX` exits 2 with usage, on argument or input":
    # Recheck claim completeness-4, 2026-10-29.
    # `suggester - <f`, `f` holding 70,000 spaces then `mi ciska lo xatra`, sent
    #     `<passage cut="true">` of 65,536 spaces.
    #   It paid, and printed tag.
    let
      server = startServer()
      live = Service.Claude.toSettings(server.port).toEnvironment
      directory_case = directory / "blank_cut"  # never made, so exchange of each request misses
      settings = Service.Claude.toSettings
    for (arguments, input) in [
      (@["-"], " ".repeat(70_000) & "mi ciska lo xatra\n"),  # case as found, on input
      (@[" ".repeat(70_000) & "mi ciska lo xatra"], ""),  # same text as argument
      (@["\xC2\xA0".repeat(33_000) & "mi ciska lo xatra"], ""),  # NBSP up to cut, as found
    ]:
      for environment in [live, @[(KEY_SERVICE, "bogus")]]:  # credential, then bad service
        check binary.run(environment, arguments, input = input) == Exited(report: USAGE,
            code: 2)  # visible text past cut alone, which model never reads
    check server.heard.len == 0  # nothing sent
    var count_blank, count_visible = 0
    for pad in PADS_BLANK:
      for offset in OFFSETS_CUT:
        for tail in TAILS_VISIBLE:
          let text = pad.repeat((BYTES_PASSAGE_MAX + offset) div pad.len) & tail
          for (arguments, input) in [(@[text], ""), (@["-"], text)]:  # argument, then input
            let
              passage = text.toPassage
              exited = binary.run([], @["--replay:" & directory_case] & arguments, input = input)
            if passage.text.isBlank:
              inc count_blank
              check exited == Exited(report: USAGE, code: 2)  # tail cut, or across cut
              continue
            inc count_visible
            check exited == toExited(toVerdictReplay("missing at " & pathShown(
                directory_case, requestService(settings, passage))), passage, settings.model,
                [])  # tail within cut goes out, cut named
    check count_blank > 0 and count_visible > 0  # each side of law reached
    check not dirExists(directory_case)  # replay makes nothing
    stopServer(server)


  test "`-` reads text from standard input up to `BYTES_PAGE_MAX` bytes, as text given goes":
    # Review finding security-5, 2026-10-29: passage went on command line, which `ps` shows.
    let
      server = startServer()
      live = Service.Claude.toSettings(server.port).toEnvironment
      settings = Service.Claude.toSettings
      directory_case = directory / "reading"
      missing = directory_case / "missing"  # never made, so exchange of each request misses
      over = "Text on standard input should hold at most " & $BYTES_PAGE_MAX &
          " bytes; got more than `" & $BYTES_PAGE_MAX & "`.\n"
    for example in EXAMPLES:
      if example.hops.len > 0: continue  # page of URL, never text of input
      for service in [Service.Claude, Service.OpenRouter]:
        let directory_example = directory_case / (example.name & "_" & $service)
        writeExchanges(directory_example, example.toExchanges(service))
        let
          replay = @["--replay:" & directory_example]
          given = binary.run([(KEY_SERVICE, $service)], replay & @[example.argument])
        check given.code == 0  # exchange of text given as argument replays
        for flags in [@["-"], @["--", "-"]]:
          check binary.run([(KEY_SERVICE, $service)], replay & flags, input = example.argument) ==
              given  # same stamp, so same exchange and report
    check binary.run([(KEY_SERVICE, "bogus")], ["-"], input = TEXT_GIVEN) ==
        TEXT_GIVEN.toExitedGiven  # shortcut reads text of input too, reading no setting
    for text in ["https://example.org/alice", "a".repeat(BYTES_PAGE_MAX)]:  # URL, text at cap
      let
        passage = text.toPassage
        shown = pathShown(missing, requestService(settings, passage))
      check binary.run([], ["--replay:" & missing, "-"], input = text) == toExited(
          toVerdictReplay("missing at " & shown), passage, settings.model,
          [])  # text whole, never page fetched
    check binary.run(live, ["-"], input = "a".repeat(BYTES_PAGE_MAX + 1)) ==
        Exited(report: over, code: 2)  # one byte past cap refused, with cap named
    for text in ["", "\n", "\xEF\xBB\xBF"]:
      check binary.run(live, ["-"], input = text) == Exited(report: USAGE,
          code: 2)  # blank input refused as blank text given
    let
      opening = "Text on standard input should be readable; got `"
      unread = binary.run(live, ["-"], path_input = directory)
      error = unread.report.readFramed(opening, "`.\n")
    check unread.code == 2 and unread.output == ""  # input refused, nothing printed
    check error.isSome and error.get.len > 0 and '\n' notin error.get  # first line of error
    check server.heard.len == 0  # nothing sent past cap, blank or unread
    check not dirExists(missing)  # nothing written
    stopServer(server)


  test "answer prints each gismu kept on its own line, in order, exiting 0; none kept exits 1":
    let
      text = example("lojban").argument
      settings = Service.Claude.toSettings
      passage = text.toPassage
      request = requestService(settings, passage)
    for i, (words, output) in [
      (@["cukta", "ractu", "nixli"], "cukta\nractu\nnixli\n"),  # each kept, in order of answer
      (@["cukta", "datnyvreji", "se", "ractu"], "cukta\nractu\n"),  # lujvo and cmavo dropped
      (@["Cukta", "cukta"], "cukta\n"),  # folded as reader folds, and printed once
      (newSeqWith(COUNT_TAGS_MAX + 2, "ciska"), "ciska\n"),  # past cap, rest counted unread
      (@["datna", "se"], ""),  # none kept
    ]:
      let
        reply = toReplyMessages(words.toAnswer, settings.model)
        directory_case = directory / "printed" / $i
      writeExchanges(directory_case, [Exchange(label: LABEL_SUITE, request: request,
          reply: reply)])
      let exited = binary.run([], ["--replay:" & directory_case, text])
      check exited.output == output  # one gismu to line, and nothing else
      check exited.code == (if output.len > 0: 0 else: 1)  # 0 where any gismu is kept, else 1
      check exited == toExited(Service.Claude.readReply(reply), passage, settings.model,
          [noteReplayed(directory_case, request, LABEL_SUITE)])  # report as pipeline renders it


  test "text given reading as lujvo prints each of its gismu once, cmavo left out, asking none":
    for (text, output) in [
      ("datnyvreji", "datni\nvreji\n"),  # each gismu, in order
      ("selci'a", "ciska\n"),  # cmavo left out
      ("kemdatnyvei", "datni\nvreji\n"),  # cmavo that only groups left out too
      ("ckucukta", "cukta\n"),  # gismu twice, printed once
    ]:
      let exited = binary.run([(KEY_SERVICE, "bogus")], [text])
      check exited.output == output  # gismu of tag, one to line
      check exited == text.toExitedGiven  # report names tanru, exit 0, no setting read


  test "each failure reports as pipeline names; one leaving no gismu exits 1, printing nothing":
    let
      text = example("lojban").argument
      settings = Service.Claude.toSettings
      passage = text.toPassage
      request = requestService(settings, passage)
    var covered: set[Failure]
    for i, reply in [
      toReplyError(Service.Claude, 529),
      toReplyStopped(Service.Claude, "refusal", settings.model),
      toReplyStopped(Service.Claude, "max_tokens", settings.model),
      Reply(status: 200, content_type: "application/json", body: "not json"),
      toReplyMessages(toAnswer(["datna"]), settings.model),
      toReplyMessages("{\"tags\":[7]}", settings.model),
    ]:
      let answer = Service.Claude.readReply(reply)
      check answer.verdicts.gismu.len == 0  # reply keeps no gismu
      if answer.verdicts.len == 0 or answer.verdicts[0].is_kept: continue
      let directory_case = directory / "failures" / $i
      writeExchanges(directory_case, [Exchange(label: LABEL_SUITE, request: request,
          reply: reply)])
      check binary.run([], ["--replay:" & directory_case, text]) == toExited(answer,
          passage, settings.model, [noteReplayed(directory_case, request,
          LABEL_SUITE)])  # explained after note, nothing printed, exit 1
      covered.incl answer.verdicts[0].failure
    let
      repeated = toReplyMessages(toAnswer(["ciska", "Ciska"]), settings.model)
      directory_repeated = directory / "failures" / "repeated"
    writeExchanges(directory_repeated, [Exchange(label: LABEL_SUITE, request: request,
        reply: repeated)])
    let exited_repeated = binary.run([], ["--replay:" & directory_repeated, text])
    check exited_repeated == toExited(Service.Claude.readReply(repeated), passage,
        settings.model, [noteReplayed(directory_repeated, request,
        LABEL_SUITE)])  # repeat named after note
    check exited_repeated.code == 0 and
        exited_repeated.output == "ciska\n"  # `Duplicate` comes after gismu kept, so exit 0
    check "Element 2 should name gismu no earlier tag kept; got `Ciska`.\n" in
        exited_repeated.report  # binary names repeat as `Duplicate`, by position
    covered.incl Failure.Duplicate
    check binary.run([(KEY_SERVICE, "bogus")], [TEXT_GIVEN_LONG]) == Exited(report: toVerdict(
        Failure.Long, "18").explain & "\n", code: 1)  # text given past cap of words
    covered.incl Failure.Long
    let
      directory_none = directory / "failures" / "none"  # never made
      shown_none = pathShown(directory_none, request)
    check binary.run([], ["--replay:" & directory_none, text]) == toExited(
        toVerdictReplay("missing at " & shown_none), passage, settings.model,
        [])  # missing
    covered.incl Failure.Replay
    let
      url = "https://example.org/gone"
      gone = Reply(status: 404, content_type: "text/html", body: "<p>gone</p>")
      directory_page = directory / "failures" / "page"
    writeExchanges(directory_page, [Exchange(label: LABEL_SUITE, request: "GET " & url,
        reply: gone)])
    check binary.run([], ["--replay:" & directory_page, url]) == toExited(Failure.Page,
        url.readPage(gone).detail, [noteReplayed(directory_page, "GET " & url,
        LABEL_SUITE)])  # page refused
    covered.incl Failure.Page
    let
      refusing = bindRefusing()  # held until refused run ends, so no other socket takes port
      url_closed = urlLoopback(int(refusing.getLocalAddr[1]), PATH_SERVICE)
      refused = binary.run([(KEY_ENDPOINT, url_closed), (KEY_CREDENTIAL, CREDENTIAL_SUITE)], [text])
    refusing.close()
    check refused.code == 1 and refused.output == ""  # no gismu
    check refused.report.startsWith(noteCredential(KEY_CREDENTIAL) &
        "\nService or page should answer; got `")  # connection refused, named
    covered.incl Failure.Network
    check covered == {Failure.low..Failure.high}  # every failure, exhaustive


  test "no run reaches sink, which `ANTHROPIC_BASE_URL` and each proxy name where test names none":
    # Recheck claim tests-1, 2026-10-29.
    # With request of service built as `POST` and body alone, each run of default endpoint missed
    #     its exchange.
    # It sent request off loopback, as to `api.anthropic.com` with Bearer `credential-for-suite`.
    # Red rested on third party.
    check binary.sink.heard.len == 0  # sink heard nothing, over every run of suite


  test "binary ends stalled exchange at its deadline":
    skip()  # IX.9 gap: deadline reads real clock (IX.12); `test_exchanges.nim` holds `send` to it

  stopServer(binary.sink)
  removeDir(directory)
