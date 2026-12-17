## Hold transport of `exchanges.nim` to its laws.
##   Stamp, exchange file, URL tests, proxy, redirect and credential are held by table and sample.
##   `send` is held over loopback, TLS included.
##   CLL covers no transport, so suites are `Internal:`, tests named by behaviour (Article IX.10).
##   Stamp meets published vectors of FNV-1a 64, and one law of its arithmetic.
##   Each step maps state one to one.
##   So requests of one length that differ in one byte never share stamp.
##   Random exchanges hold label, request and reply of any bytes.
##   They hold line breaks often and last often, and bytes of other exchange file.
##   Label reads back as `repairEncoding` makes it, every other field byte for byte.
##   Every status of one to three digits reads back.
##   Checksum meets vectors of RFC 3720 appendix B.4 and check value of CRC-32C.
##   It also meets reference written apart here, bit by bit, over random bytes.
##   Frame meets reference written apart here (`frameReference`), and writer meets `protoc`.
##   Suite encodes text format file `app/exchanges_example.txtpb` with `protoc --encode` at compile
##       time into `build/`.
##   It then reads binary with `staticRead`, as STYLE.md section 4 gives.
##   Writer gives those bytes, and reader reads them back.
##     Cost: suite needs `protoc` to compile, which `system` of `tools/build.nim` declares.
##     Under `nim check`, Nim runs no `gorgeEx`, so read takes guard `nimcheck` of that section.
##     It reads nothing there, rather than binary that last compile left in `build/`.
##   Faulty files take worked example, each byte of it, and random exchanges.
##   Faults are each cut, bytes appended, and each change of one bit and of one byte.
##   Faults are also runs of up to 32 bits and odd counts of bits changed within message.
##   Each is refused naming part fault falls in, whose problem suite builds apart.
##   Messages frame takes hold each fault of decoder.
##   They hold label ill-formed in each way Table 3-7 of Unicode Standard names.
##   They hold status past three digits too.
##   Each is refused naming it, as `protoc` refuses it.
##   Random messages read or refuse, never raising, and field of newer version is skipped.
##     Page exchanges whose URL holds user part, query or fragment take same faults.
##     Problem shows URL as `dropSecrets` keeps it, words of secrets spelled so any leaking shows.
##   Port of URL is held by table of its bounds and by random ports with zeros before them.
##   It is held through `isURL`, `isEndpoint` and `redirect`.
##   Scheme of URL and of proxy takes every spelling of `http` and `https` in any case.
##     Authority split law takes each user part, host and port, with each other.
##     It holds shaped URL port faulty where user part and host split and port alone fails.
##     URL `std/uri` reads no host of is shaped by no reading, so guard skips it, counted against
##         floor.
##   Proxy URL is held through `send`, port by table of its bounds and by random ports.
##   Each opening, host, port and user part with each other is refused.
##   Problem names first part failing of host, scheme, port and user part, which https URL refuses.
##   User part is spelled from symbols no problem holds, so any byte of it leaking into problem
##       shows.
##   Proxy `send` takes meets pin, which refuses https URL for want of context, so laws open no
##       socket.
##   Loopback proxy shows what wraps and what is taken.
##     Port `std/uri` joins from colons is named as RFC 3986 section 3.2 splits it from host.
##     Authority is named where no port splits from host.
##     Each user part, empty or holding user, password or both, goes with each spelling of `http`
##         and `https`.
##     Each goes through tunnel to TLS server.
##     Where proxy holds user or password, https URL is refused, else tunnelled, server reading no
##         login.
##     Each http URL is taken, proxy reading login.
##   Redirect resolves every example of RFC 3986 section 5.4.
##   `http:g` keeps its scheme, as strict parser reads it, so has no host and gives no redirect.
##   References of one to three path segments, dot segments among them, hold laws.
##   Dot segments are removed, target resolves to itself, and `./` before relative path names same
##       place.
##     `removeDotSegments` meets examples of section 5.2.4.
##     It meets reference written apart here too, which slices buffer as section 5.2.4 writes it.
##     Comparison runs over every path of up to eight bytes of `/`, `.` and `a`.
##     It runs too over random paths of up to forty segments.
##   URL holding whitespace or control character is refused by `redirect` and by `send`.
##   Each such byte stands at start, middle and end.
##   `send` meets live server, so refusal shows nothing went out.
##   Credential laws take every byte at start, middle and end of value.
##   Random secrets are spelled from symbols no problem text holds.
##   So any byte of value leaking into problem shows.
##   `send` meets servers of `std/asynchttpserver` in same process, on `127.0.0.1` at port system
##       chooses.
##   Raw listener of `std/asyncnet` reads request head byte for byte, since server keeps last of
##       repeated header lines.
##   It gives answers server never writes: folded header lines, and status `099`.
##   Futures are driven by `waitFor` and `poll`.
##   Test completes deadline itself once server holds request, so no test reads clock (Article
##       IX.12).
##     Test waits on future of its own beside `send`, never by `or` on deadline.
##     `or` of `std/asyncdispatch` replaces callbacks of futures it waits on, so it would unhook
##         `send`.
##     Waiters that keep callbacks, `addCallback` and `await`, share deadline with sends, and every
##         one wakes.
##     Deadline finished before `send` leaves server with no connection.
##     Refused port is held by bound socket that never listens, open for whole test.
##     So no other socket takes port.
##   TLS runs in same process.
##   Suite makes test root and four leaves with `openssl` command at run time.
##   It makes them in fresh directory it removes at end, so no key is committed.
##   It serves each leaf on `127.0.0.1`.
##   Tunnel is raw proxy of `std/asyncnet` answering `CONNECT` and relaying bytes.
##   It answers other request itself, as proxy of http URL does.
##   Each leaf goes to name and to address after every other case, on one context.
##   So pin of one send never decides next.
##   Refused handshake shows server read no byte.
##   Listeners close once `send` ends, so send refused before any connection shows nothing read,
##       never waits.
##     Cost: suite needs `openssl` command, which `system` of `tools/build.nim` declares.
##     Each certificate holds one day from its making, as OpenSSL checks it against clock of
##         machine.
##     Cost: `localhost` resolves through host file, so name lookup runs for it.
##     Socket of other process on `::1` at same port would answer first.
##     Cost: TLS needs `-d:ssl`, which stub gives; suite run alone without it skips TLS tests
##     (Article IX.9).
##   Samples are drawn into pools allocated once, after one seeding per test, and served by
##     `served`.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[
  asyncdispatch, asynchttpserver, asyncnet, base64, bitops, net, options, os, osproc, random,
  sequtils, streams, strutils, tempfiles, unittest, uri,
]

import ../../app/exchanges
from ../../app/exchanges {.all.} import
  AT_CHECKSUM, AT_LENGTH, AT_MESSAGE, checksum, dropSecretsText, LINE_FORMAT_EXCHANGE,
  removeDotSegments
import ../../src/rictadni/suggestions
import ../../tools/examples


type  #  Define part of exchange file, and fixtures of servers and authorities.
  Part {.pure.} = enum  ## Define part of exchange file, in order file holds them.
    LineFormat  ## Format line: format and version, then line break.
    Length  ## Mark length of message, four bytes, least significant first.
    Checksum  ## Mark CRC-32C of message, four bytes, least significant first.
    Message  ## Mark message of `exchanges.proto`.

  Stamped = object  ## Define one random request, beside copy holding one byte changed.
    request: string  ## Hold request.
    changed: string  ## Request with one byte changed; empty where request is.

  Head = object  ## Define request as raw listener read it, byte for byte.
    lines: seq[string]  ## Hold request line, then each header line, line breaks dropped.
    body: string  ## Hold body, as many bytes as `content-length` names.

  Server = ref object  ## Define loopback server answering by path, shared with its handlers.
    listener: AsyncHttpServer  ## Hold server of `std/asynchttpserver`, bound to `127.0.0.1`.
    port: int  ## Hold port system chose.
    body: string  ## Hold bytes routes `/sized/<n>` and `/chunked/<n>` serve first `n` of.
    location: string  ## Hold location route `/moved/<status>` names.
    held: Future[void]  ## Hold future route `/held` completes once it holds request unanswered.
    targets: seq[string]  ## Hold target of each request read, as its request line names it.
    count_connections: int  ## Count connections accepted.
    accepting: Future[void]  ## Loop accepting connections; ends once listener closes.

  Shared = object  ## Define how sends sharing one deadline, and other waiters on it, ended.
    is_held: bool  ## Tell whether each server held its request while no send had ended.
    problems: seq[string]
      ## Hold problem of each send once deadline completed; `unfinished` where none.
    count_called: int  ## Count callbacks caller put on deadline that ran.
    is_awaited: bool  ## Tell whether coroutine of caller awaiting deadline ended.

  Leaf {.pure.} = enum  ## Define leaf certificate test root signs, by hosts it names.
    Both  ## Mark leaf naming `localhost` and `127.0.0.1`.
    Name  ## Mark leaf naming `localhost` alone.
    Address  ## Mark leaf naming `127.0.0.1` alone.
    Wrong  ## Mark leaf naming `wrong.example` alone, as leaf review found accepted.

  Authority = object  ## Define test root and leaves it signs, made at run time in fresh directory.
    directory: string  ## Hold directory holding keys and certificates; suite removes it at end.
    problem: string
      ## Hold command that failed, its exit code and output; empty where every one ran.
    client: SslContext  ## Hold context `send` takes: verifies peer against test root alone.
    servers: array[Leaf, SslContext]  ## Hold context of server presenting each leaf.

  Secured = object  ## Define what each side saw of one request sent with credential over TLS.
    port: int  ## Hold port server listened on, which URL names.
    sent: Sent  ## Hold outcome `send` gave.
    head: Head  ## Request server read; no line where handshake was refused or none connected.
    connect: seq[string]  ## Hold head proxy read where tunnel carried request; else none.

const  #  Fix sample counts, floors and fixtures of laws of exchanges.
  SAMPLES_STAMPS = 500  ## Count random requests each stamp law is checked over.
  SAMPLES_EXCHANGES = 300  ## Count random exchanges round trip is checked over.
  SAMPLES_CREDENTIALS = 400
    ## Count random values credential law is checked over, under each service.
  SAMPLES_BODIES = 20  ## Count random bodies `send` is checked to carry byte for byte.
  SAMPLES_PORTS = 1_000  ## Count random ports URL tests are checked over.
  USERS_AUTHORITY = [
    ("", true), ("a@", true), ("a:b@", true), ("a:b:c@", true), ("@", true), ("a[b@", false),
    ("a]b@", false),
  ]
    ## Hold user parts of authority, beside whether `isURL` takes each.
    ##   None, user, user and password, password holding colon, and empty (RFC 3986 section
    ##       3.2.1).
    ##   Brackets, which IP literal alone holds.
  HOSTS_AUTHORITY = [
    ("example.org", true), ("127.0.0.1", true), ("[::1]", true), ("[2001:db8::7]", true),
    ("[example.org]", false), ("[127.0.0.1]", false), ("[v1.x]", false), ("[]", false),
    ("[::1", false), ("::1]", false), ("[[::1]]", false), ("exa[mple.org", false),
  ]
    ## Hold hosts of authority, beside whether `isURL` takes each.
    ##   Name, IPv4 address, and IPv6 address in brackets (RFC 3986 section 3.2.2).
    ##   In brackets, name, IPv4 address, IPvFuture and nothing, which URL Standard of WHATWG
    ##       refuses too.
    ##   Brackets unclosed, unopened, doubled, and inside name.
  PORTS_AUTHORITY = [
    ("", true), (":", true), (":80", true), (":8080", true), (":80:90", false), ("::80", false),
    (":6:5535", false), (":80:", false), (":1:2:3:4:5", false), (":8a", false), (":0", false),
    (":65536", false), (":000080", false),
  ]
    ## Hold ports of authority, beside whether `isURL` takes each.
    ##   None, empty (RFC 3986 section 3.2.3), and two named.
    ##   Colons that `std/uri` joins into ports 8090, 80, 65535, 80 and 12345.
    ##   Letter; zero and past 65535, which RFC 6335 section 6 refuses; and six digits.
  COUNT_AUTHORITIES = 1_092
    ## Count authorities split law reads.
    ##   Each of `USERS_AUTHORITY`, `HOSTS_AUTHORITY` and `PORTS_AUTHORITY` with each other.
  FLOOR_SHAPED = 900
    ## Bound from below authorities of split law whose URL `std/uri` reads host of, so shaped.
    ##   923 read, as `[]` and `::1]` name none but after user part holding `[`.
  TEXTS_SHAPED = [
    ("https://example.org:0/page", true, true), ("HTTP://example.org:99999/", true, true),
    ("https://example.org/page", true, false), ("", false, false),
    ("ftp://example.org:0/", false, false), ("http:example.org:0", false, false),
    ("//example.org:0/", false, false), ("example.org:0", false, false),
    ("http://exa mple.org:0/", false, false), ("http://:0/", false, false),
  ]
    ## Hold texts beside whether each is shaped as URL, and port faulty.
    ##   Faulty port under scheme in either case.
    ##   URL `isURL` takes.
    ##   Empty, other scheme, no `//`, no scheme, whitespace, and no host before port.
  FLOOR_CHANGED = 400  ## Bound from below requests holding byte to change; 449 read at seed `0`.
  FLOOR_READ = 350
    ## Bound from below values read as credential, over every service; 446 read at seed `0`.
  FLOOR_REFUSED = 600  ## Bound from below values refused, over every service; 754 read at seed `0`.
  FLOOR_KEPT = 160
    ## Bound from below random labels well-formed, so read back as written; 196 read at seed `0`.
  FLOOR_REPAIRED = 80
    ## Bound from below random labels ill-formed, so read back repaired; 104 read at seed `0`.
  FLOOR_MESSAGE = 270
    ## Bound from below random exchanges whose message holds bit to change; 300 read at seed `0`.
  FLOOR_DECODED = 25  ## Bound from below random messages read; 36 read at seed `0`.
  FLOOR_UNDECODED = 850  ## Bound from below random messages refused; 964 read at seed `0`.
  BYTES_SAMPLE_MAX = 4_096  ## Bound bytes of random request or body.
  BYTES_CAP = 10_000  ## Bound bytes of body `send` reads.
  BYTES_CHUNK = 1_000
    ## Hold bytes of each chunk chunked route serves.
    ##   It divides `BYTES_CAP`, so piece of stream ends at cap.
    ##   But length route reads pieces of `BufferSize`, 4,000 bytes, one spanning cap.
  CREDENTIAL_SUITE = "credential-for-suite"  ## Hold credential requests here carry, where one does.
  CREDENTIAL_GIVEN = some(Credential(CREDENTIAL_SUITE))
    ## Hold `CREDENTIAL_SUITE`, as `send` takes it.
  NAME_CREDENTIAL = "RICTADNI_API_KEY"  ## Hold variable each credential here is read from first.
  SYMBOLS_SECRET = "!#$%&*+=?@^|~"
    ## Hold bytes random secrets are spelled from; no problem holds one.
  DIGITS_STAMP = {'0'..'9', 'a'..'f'}  ## Hold digits stamp is written in.
  TEXT_PASSAGE = "Alice <b>&amp;</b> \"her sister\"\non bank\xE2\x80\xA6"
    ## Hold passage service requests here carry: markup, quotes, line break and multibyte.
  EXCHANGE_BASE = Exchange(
    label: "documented shape",
    request: "POST {\"a\":\n1}",
    reply: Reply(status: 200, content_type: "application/json", body: "{\n}"),
  )
    ## Exchange whose file random request and body hold; request and body span two lines each.
  RUNES_LABEL = [
    "a", "Z", " ", "\n", "\t", "\xC3\xA9", "\xE2\x80\xA6", "\xEF\xBF\xBD", "\xF0\x9F\x98\x80",
    "\xF4\x8F\xBF\xBF",
  ]
    ## Hold characters well-formed random labels join.
    ##   ASCII, line break and tab, then runes of two, three and four bytes, U+FFFD and U+10FFFF
    ##       among them.
  SAMPLES_BYTES = 300  ## Count random bytes checksum meets its reference over.
  SAMPLES_MESSAGES = 1_000
    ## Count random messages framed, which reader reads or refuses, never raising.
  BYTES_MESSAGE_MAX = 48  ## Bound bytes of random message.
  KEYS_MESSAGE = ['\x08', '\x0A', '\x10', '\x12', '\x18', '\x1A']
    ## Hold keys random messages draw.
    ##   Fields 1, 2 and 3, each of wire type varint and of length.
    ##   So each key meets field of its wire type and of other.
  POLYNOMIAL_CASTAGNOLI = 0x1EDC_6F41'u32
    ## Hold polynomial of CRC-32C as RFC 3720 section 12.1 gives it, `x^32` left out.
  POLYNOMIAL_REFERENCE = 0x82F6_3B78'u32
    ## Hold `POLYNOMIAL_CASTAGNOLI`, bits reversed, as reference divides lowest bit first; written
    ##   apart from `exchanges.nim`.
  COMMAND_READ = "\x01\xC0\x00\x00" & "\x00".repeat(12) & "\x14\x00\x00\x00\x00\x00\x04\x00" &
      "\x00\x00\x00\x14\x00\x00\x00\x18\x28\x00\x00\x00" & "\x00".repeat(4) &
      "\x02\x00\x00\x00" & "\x00".repeat(4)
    ## Hold SCSI Read (10) command PDU of RFC 3720 appendix B.4, 48 bytes.
  CASES_DECODER = [
    ("\x0A\x05abc", "Missing bytes: 5"), ("\x1A\x02\x08", "Missing bytes: 2"),
    ("\x0F", "Invalid wire type 7"), ("\x1A\x01\x0F", "Invalid wire type 7"),
    ("\x0B", "Unsupported wire type 3"), ("\x0C", "Unsupported wire type 4"),
    ("\x00", "Invalid field number: 0"), ("\x08", "Cannot read varint from stream"),
    ("\x0A\x80", "Cannot read varint from stream"),
  ]
    ## Hold messages decoder refuses, beside error it gives.
    ##   Length past end of message, and of reply inside it.
    ##   Wire type no field takes, there and inside reply.
    ##   Group opening and closing, which proto3 holds none of.
    ##   Field number zero.
    ##   Varint cut after its key, and inside length.
  LABELS_DECODER = ["\x80", "\xC0\xAF", "\xE2\x82", "\xFF", "\xFF".repeat(11)]
    ## Hold labels decoder of Nim refuses as ill-formed UTF-8.
    ##   Continuation alone, overlong of two bytes, sequence cut, byte no sequence opens, and run
    ##       of it.
  LABELS_READER = [
    "\xE0\x80\xAF", "\xF0\x80\x80\xAF", "\xED\xA0\x80", "\xF4\x90\x80\x80", "\xF5\x80\x80\x80",
  ]
    ## Hold labels decoder of Nim takes, which Table 3-7 of Unicode Standard refuses, as `protoc`
    ##     does.
    ##   Overlong of three and of four bytes, surrogate, code point past U+10FFFF, and lead past
    ##       `F4`.
  STATUSES_PAST = [-1, 1_000, int(int32.high), int(int32.low)]
    ## Hold statuses past three digits reader refuses: below zero, one past 999, and bounds
    ##   of `int32`.
  PATH_PROJECT = currentSourcePath().parentDir.parentDir.parentDir
    ## Hold folder of project, found from this file.
  PATH_EXAMPLE = PATH_PROJECT / "app" / "exchanges_example.txtpb"
    ## Hold text format file: first hop of example `page`.
  PATH_EXAMPLE_ENCODED = PATH_PROJECT / "build" / "exchanges_example.binpb"
    ## Hold binary `protoc --encode` writes of worked example, under `build/` of project, which git
    ##   ignores.
  ENCODED_EXAMPLE = gorgeEx("mkdir -p " & quoteShell(PATH_EXAMPLE_ENCODED.parentDir) &
      " && protoc --proto_path=" & quoteShell(PATH_EXAMPLE.parentDir) &
      " --encode=rictadni.Exchange " &
      quoteShell(PATH_EXAMPLE.parentDir / "exchanges.proto") & " < " & quoteShell(PATH_EXAMPLE) &
      " > " & quoteShell(PATH_EXAMPLE_ENCODED))
    ## Hold output and exit code of `protoc --encode` of worked example, run at compile time, as
    ##     STYLE.md section 4 gives.
    ##   Never binary itself, which `staticExec` cuts.
  URLS_PAGE = [
    ("https://docs.example.org/report", "https://docs.example.org/report"),
    ("https://docs.example.org/report?token=TOKEN", "https://docs.example.org/report"),
    ("https://docs.example.org/report#FRAGMENT", "https://docs.example.org/report"),
    ("https://alice@docs.example.org/report", "https://docs.example.org/report"),
    ("https://alice:hunter2@docs.example.org/report", "https://docs.example.org/report"),
    ("https://alice:hunter2@TOKEN@docs.example.org/", "https://docs.example.org/"),
    ("HTTP://alice:hunter2@example.org:8080/a?TOKEN#FRAGMENT", "HTTP://example.org:8080/a"),
  ]
    ## Hold URLs of page exchanges malformed files hold, beside URL reader shows of each.
    ##   Reader shows scheme, host, port and path, as `dropSecrets` keeps them.
    ##   None to drop, query, fragment, user, user and password, and password holding `@`.
    ##   Each also with port and scheme in capitals.
  SECRETS_PAGE = ["alice", "hunter2", "TOKEN", "FRAGMENT"]
    ## Hold words user part, query and fragment of `URLS_PAGE` are spelled from; no problem
    ##   holds one.
  LABELS_PAGE = ["recorded 2026-10-29", ""]
    ## Hold labels of page exchanges secret law writes.
    ##   As record mode writes one, and none, so message opens with request.
    ##   First line of file then holds it where format line runs on.
  ANSWER_RAW = "HTTP/1.1 201 Created\r\ncontent-type: text/plain; charset=utf-8\r\n" &
      "content-encoding: identity\r\nlocation: /next\r\ncontent-length: 5\r\n" &
      "connection: close\r\n\r\nhello"
    ## Answer raw listener gives each request.
  REPLY_RAW = Reply(
    status: 201,
    content_type: "text/plain; charset=utf-8",
    content_encoding: "identity",
    location: "/next",
    body: "hello",
  )
    ## Reply `send` should read from `ANSWER_RAW`.
  ANSWER_FOLDED = "HTTP/1.1 302 Found\r\nlocation: /a\r\n /b\r\ncontent-length: 0\r\n" &
      "connection: close\r\n\r\n"
    ## Answer raw listener gives where redirect folds its location onto second line.
  ANSWER_ODD = "HTTP/1.1 099 Odd\r\ncontent-type: text/html;\r\n\tcharset=utf-8\r\n" &
      "location: /a\r\n /b\r\ncontent-length: 2\r\nconnection: close\r\n\r\nhi"
    ## Answer raw listener gives as found: status `099`, and header values folded.
  REPLY_ODD = Reply(
    status: 99,
    content_type: "text/html; charset=utf-8",
    location: "/a /b",
    body: "hi",
  )
    ## Reply `send` should read from `ANSWER_ODD`: each fold one space.
  FOLDS = [" ", "\t", " \t  "]  ## Hold spaces and tabs opening continuation line of folded header.
  URL_BASE = "http://a/b/c/d;p?q"  ## Hold URL examples of RFC 3986 section 5.4 resolve against.
  SEGMENTS_DOT = ["", ".", "..", "g", "g.", ".g", "..g", ";x"]
    ## Hold path segments references are built from: empty, dot segments, and names dots stand in.
  COUNT_REFERENCES = 2_175
    ## Count references of one to three `SEGMENTS_DOT`.
    ##   Relative or absolute, with or without query and fragment.
    ##   But none empty and none opening with `//`, which names authority.
  BYTES_PATHS_MAX = 8  ## Bound bytes of path dot segment law enumerates over `/`, `.` and `a`.
  COUNT_PATHS = 9_841  ## Count paths dot segment law enumerates: sum of 3^k for k from 0 to 8.
  SAMPLES_PATHS = 2_000
    ## Count random paths dot segment law reads past enumerated ones: one to forty
    ##   of `SEGMENTS_DOT`.
  CHARACTERS_CONTROL = {'\0'..'\x1F', '\x7F'}  ## Hold control characters of ASCII: C0 set and DEL.
  LUT_HOSTS_BY_LEAF: array[Leaf, seq[string]] = [
    @["localhost", "127.0.0.1"], @["localhost"], @["127.0.0.1"], @["wrong.example"],
  ]
    ## Hold hosts each leaf names as subject alternative names: address as `IP`, name as `DNS`.
  HOSTS_SECURED = ["localhost", "127.0.0.1"]
    ## Hold hosts TLS requests here name: name, then address.
  HOSTS_DOTTED = [
    ".", "..", ".example", ".EXAMPLE", ".wrong.example", "..wrong.example", ".localhost",
    ".127.0.0.1",
  ]
    ## Hold hosts opening with dot.
    ##   Dot alone, two, and parent of name leaf `Wrong` holds in two cases.
    ##   That name itself behind one dot and two, name of other leaves, and address.
  COUNT_DOTTED = 64
    ## Count sends dot law makes: each of `HOSTS_DOTTED` with each leaf, directly and
    ##   through tunnel.
  HOSTS_CLOSED = [
    ("localhost.", "localhost"), ("wrong.example.", "wrong.example"), ("localhost..", ""),
    ("wrong.example..", ""),
  ]
    ## Hold names closing with dot, beside name pin should hold.
    ##   One dot dropped, as certificate names host without it.
    ##   Of two, one kept, so no leaf names it.
  COUNT_CLOSED = 20
    ## Count sends closing law makes.
    ##   Each of `HOSTS_CLOSED` with each leaf through tunnel, and `localhost.` with each leaf
    ##       directly.
  COUNT_ADDRESS_CLOSED = 8
    ## Count sends address law makes: each leaf, directly and through tunnel.
  COUNT_SECURED = 256
    ## Count sends TLS law makes.
    ##   Each of eight cases of leaf and host after each, two sends to pair, directly and through
    ##       tunnel.
  CONFIGURATION_OPENSSL = "[req]\ndistinguished_name = name\n[name]\n"
    ## Hold configuration `openssl req` reads: bare but for what it demands, so no default of
    ##   machine adds extension.
  EXTENSIONS_LEAF = "basicConstraints = critical,CA:FALSE\n" &
      "keyUsage = critical,digitalSignature\nextendedKeyUsage = serverAuth\n"
    ## Hold extensions each leaf holds beside its names: no authority, and server of TLS alone.
  ANSWER_TUNNEL = "HTTP/1.1 200 Connection established\r\n\r\n"  ## Answer tunnel gives `CONNECT`.
  BYTES_RELAY = 4_096  ## Bound bytes tunnel copies at once.
  PROBLEM_VERIFY = "certificate verify failed"  ## Hold text OpenSSL gives where peer fails check.
  PROBLEM_CONTEXT = "TLS context should exist for https URL; got ``."
    ## Hold problem `send` gives for https URL with no context.
  COUNT_SPELLINGS_PLAIN = 16  ## Count spellings of `http` in any case, i.e. 2^4.
  COUNT_SPELLINGS_SECURED = 32  ## Count spellings of `https` in any case, i.e. 2^5.
  PROBLEM_PROXY_HOST = "Proxy should name host after `//`; got ``."
    ## Hold problem `send` gives for proxy URL naming no host after `//`.
  SYMBOLS_USER = "!$&*+=~"
    ## Hold bytes user part of proxy URL here is spelled from.
    ##   RFC 3986 takes each there, no problem holds one, and `+` reads as scheme where `//` is
    ##       absent.
  USERS_PROXY = [("+", "!$&*=~"), ("!$&*", "+=~"), ("~", "")]
    ## Hold user and password each proxy URL of leak law holds.
    ##   User of scheme characters alone, user of other symbols, and password empty.
  OPENINGS_PROXY = ["http://", "HTTP://", "https://", "socks5h://", "//", ""]
    ## Hold openings of proxy URL before its user part.
    ##   Scheme `send` takes, in two cases; schemes it refuses; none before `//`.
    ##   No `//`, so curl reads text as `user:password@host`.
  HOSTS_PROXY = ["127.0.0.1", ""]  ## Hold hosts of proxy URL: address, and none.
  PORTS_PROXY = [
    ("", true), ("0", false), ("1", true), ("00080", true), ("65535", true), ("65536", false),
    ("65616", false), ("70000", false), ("99999", false), ("000080", false), ("8a", false),
    ("-1", false),
  ]
    ## Hold ports of proxy URL at bounds of one to five digits, beside whether `send` takes each.
    ##   Ports: none, zero, five digits with zeros leading, past 65535, six digits, no digits.
    ##   Sibling of `PORTS_URL` in `test_suggester.nim`, since neither suite imports other (II.9).
  COUNT_PROXIES = 432
    ## Count proxy URLs leak law sends.
    ##   Each of `OPENINGS_PROXY`, `HOSTS_PROXY`, `PORTS_PROXY` and `USERS_PROXY` with each other.
  PORTS_JOINED = ["65536", "70000", "99999", "123456", "8a0"]
    ## Hold ports whose colons, put between their digits by `splitsPort`, `std/uri` joins into port
    ##     `isPort` refuses.
    ##   Past 65535, six digits, and letter.
  HOSTS_JOINED = [("127.0.0.1", true), ("[::1]", true), ("[v1.x]", false), ("exa]mple.org", false)]
    ## Hold hosts of proxy URL joined port law sends.
    ##   Beside each stands whether RFC 3986 section 3.2 splits port from it.
    ##   IPv4 address, IPv6 address in brackets; IPvFuture, and bracket inside name.
  COUNT_JOINED = 576
    ## Count proxy URLs joined port law sends.
    ##   Each split of `PORTS_JOINED` with each of `HOSTS_JOINED` and `USERS_PROXY`.
  PROBLEM_PROXY_SPILLED = "Proxy should percent-encode `/`, `?` and `#` in user part; got ``."
    ## Hold problem `send` gives for proxy URL holding `@` past its authority, which user part
    ##   ran past.
  BYTES_SPILLING = ['/', '?', '#']  ## Hold bytes ending authority, which user part holds unencoded.
  PASSWORDS_SPILLED = ["!$", "12", "1:2", "", "+@~:12"]
    ## Hold bytes of password before byte of `BYTES_SPILLING`, each reaching check whose problem
    ##     echoed it.
    ##   Port `std/uri` refuses; port taken, so client dialed user as host; port split refuses.
    ##   None, taken too; and `@`, so user part refusal named rest as host.
  COUNT_SPILLED = 540
    ## Count proxy URLs spill law sends.
    ##   Each of `OPENINGS_PROXY`, `PASSWORDS_SPILLED`, `BYTES_SPILLING`, users of `USERS_PROXY` and
    ##       `HOSTS_PROXY`.
    ##   Law sends them with each other.
  LOGINS_PROXY = [
    ("", "", ""), ("@", "", ""), (":@", "", ""), (":+=~@", "", "+=~"), ("!$&*@", "!$&*", ""),
    ("!$&*:@", "!$&*", ""), ("!$&*:+=~@", "!$&*", "+=~"),
  ]
    ## Hold user part opening authority of proxy URL login law sends through.
    ##   Each stands beside user and password it holds.
    ##   None, empty, empty pair, password alone, user alone, user with empty password, and both.
    ##   Each is spelled from `SYMBOLS_USER`, so any byte leaking into problem shows.
  COUNT_LOGINS = 336
    ## Count sends login law makes: each of `LOGINS_PROXY` with each spelling of `http` and `https`.
  OPENINGS_VALUE = ["", "http://", "HTTP://", "socks5h://"]
    ## Hold openings of proxy value port law reads.
    ##   None, which `proxy` reads as `http://`, scheme in two cases, and other scheme.
  USERS_VALUE = ["", "alice@", "alice:secret@", ":secret@", "a:b:c@"]
    ## Hold user parts of proxy value: none, user, both, password alone, and password holding colon.
  HOSTS_VALUE = ["proxy.example", "203.0.113.7", "[2001:db8::7]"]
    ## Hold hosts of proxy value: name, IPv4 address, and IPv6 address, whose colons are no port.
  PORTS_VALUE = ["", ":", ":3128", ":1080", ":65535"]
    ## Hold ports of proxy value: none, empty, and three named, 1080 among them.
  CLOSINGS_VALUE = ["", "/"]  ## Hold closings of proxy value: none, and path.
  COUNT_VALUES = 600
    ## Count proxy values port law reads.
    ##   Each of `OPENINGS_VALUE`, `USERS_VALUE`, `HOSTS_VALUE`, `PORTS_VALUE` and `CLOSINGS_VALUE`
    ##       with each other.
  PORT_CURL = "1080"
    ## Port curl assumes where proxy string specifies none (curl manual, option `--proxy`).
  COUNT_VALUES_SPLIT = 4_368
    ## Count proxy values split law reads.
    ##   Each authority `COUNT_AUTHORITIES` counts, with no scheme and with `http://`, and with each
    ##       of `CLOSINGS_VALUE`.


static:
  doAssert ENCODED_EXAMPLE.exitCode == 0,
      "Text format file refused; got `" & ENCODED_EXAMPLE.output & "`."

const MESSAGE_EXAMPLE = when defined(nimcheck): "" else: staticRead(PATH_EXAMPLE_ENCODED)
  ## Hold message worked example holds, as `protoc` encodes it: bytes writer and reader are held to.


func example(name: string): Example =
  ## Find worked example of `tools/examples.nim` by name.
  ##   Sibling of `example` in `test_suggester.nim`, since neither suite imports other (II.9).
  for one in EXAMPLES:
    if one.name == name: return one
  raise newException(KeyError, "Worked example should be in `EXAMPLES`; got `" & name & "`.")


func bytesCounted(first, last: int): string =
  ## Build bytes from `first` to `last`, counting up or down by one.
  if first <= last:
    for code in first..last: result.add char(code)
  else:
    for code in countdown(first, last): result.add char(code)


func checksumReference(bytes: string): uint32 =
  ## Compute CRC-32C bit by bit, dividing by `POLYNOMIAL_REFERENCE` lowest bit first, as RFC 3720
  ##     section 12.1 defines it.
  ##   Reference sharing no table with `checksum`.
  var register = 0xFFFF_FFFF'u32
  for character in bytes:
    register = register xor uint32(ord(character))
    for _ in 1..8:
      register = (register shr 1) xor (if (register and 1) == 1: POLYNOMIAL_REFERENCE else: 0)
  not register


func toFixedReference(value: uint32): string =
  ## Render value as four bytes, least significant first; written apart from `toFixed`.
  for shift in countup(0, 24, 8): result.add char((value shr shift) and 0xFF)


func readFixedReference(bytes: string, at: int): uint32 =
  ## Read four bytes from `at`, least significant first; written apart from `readFixed`.
  for i in 0..3: result = result or (uint32(ord(bytes[at+i])) shl (8 * i))


func frameReference(message: string): string =
  ## Build frame of message as exchange file holds it, built apart from `toBytes`.
  ##   Format line, length, and checksum of `checksumReference`, then message.
  LINE_FORMAT_EXCHANGE & uint32(message.len).toFixedReference &
      checksumReference(message).toFixedReference & message


func toVarint(value: uint64): string =
  ## Render value as varint of protobuf.
  ##   Seven bits to byte, lowest first, high bit set on each byte but last.
  var rest = value
  while rest >= 0x80:
    result.add char((rest and 0x7F) or 0x80)
    rest = rest shr 7
  result.add char(rest)


func toFieldBytes(number: int, bytes: string): string =
  ## Render field of wire type 2, length: key, length, then bytes.
  uint64(number shl 3 or 2).toVarint & uint64(bytes.len).toVarint & bytes


func toFieldVarint(number: int, value: int64): string =
  ## Render field of wire type 0, varint: key, then value.
  ##   Negative one takes ten bytes, as protobuf writes `int32`.
  uint64(number shl 3).toVarint & toVarint(cast[uint64](value))


func part(at: int): Part =
  ## Read part of exchange file holding byte `at`.
  if at < AT_LENGTH: Part.LineFormat
  elif at < AT_CHECKSUM: Part.Length
  elif at < AT_MESSAGE: Part.Checksum
  else: Part.Message


func flipBit(bytes: string, at: int): string =
  ## Change bit `at` of bytes, counted from lowest bit of first byte, as CRC-32C reads them.
  result = bytes
  result[at div 8] = char(ord(result[at div 8]) xor (1 shl (at mod 8)))


func toEcho(text: string): string =
  ## Show text as reader echoes it.
  ##   Each URL shows by scheme, host, port and path alone, wherever it stands (`dropSecretsText`).
  ##   Text is then made printable and cut at `RUNES_ANSWER_SHOWN`.
  text.dropSecretsText.toPrintable(RUNES_ANSWER_SHOWN)


func problemLineFormat(bytes: string): string =
  ## Build problem reader gives for file whose format line differs.
  ##   First line file holds, line break included, as `toEcho` shows it.
  let close = bytes.find('\n')
  "Exchange should open with `rictadni exchange 2\\u{A}`; got `" &
      bytes[0..(if close<0: bytes.high else: close)].toEcho & "`."


func problemFrame(count: int): string =
  ## Build problem reader gives for file holding `count` bytes after format line, fewer than frame.
  "Exchange should hold 8 bytes of length and checksum after format line; got `" & $count & "`."


func problemLength(named: uint32, held: int): string =
  ## Build problem reader gives for message holding `held` bytes where length names other count.
  "Message should hold `" & $named & "` bytes, as its length counts; got `" & $held & "`."


func problemChecksum(named, held: uint32): string =
  ## Build problem reader gives for message whose CRC-32C is `held` where frame names other.
  "Message should hold checksum `" & named.toHex.toLowerAscii & "` its frame names; got `" &
      held.toHex.toLowerAscii & "`."


func problemMessage(error: string): string =
  ## Build problem reader gives for message decoder refuses, naming its error.
  "Message should decode as `rictadni.Exchange`; got `" & error & "`."


func problemLabel(label: string): string =
  ## Build problem reader gives for label ill-formed by Table 3-7, as `toEcho` shows it.
  "Label should be well-formed UTF-8; got `" & label.toEcho & "`."


func problemStatus(status: int): string =
  ## Build problem reader gives for status past three digits.
  "Status should be from 0 to 999; got `" & $status & "`."


func problemCut(bytes: string, count: int): string =
  ## Build problem reader gives for first `count` bytes of whole file `bytes`.
  ##   Format line where cut falls before line break closing it, frame before message, else length.
  if count < AT_LENGTH: problemLineFormat(bytes[0..<count])
  elif count < AT_MESSAGE: problemFrame(count - AT_LENGTH)
  else: problemLength(bytes.readFixedReference(AT_LENGTH), count - AT_MESSAGE)


func problemChanged(bytes: string, at: int): string =
  ## Build problem reader gives for file whose byte `at` alone changed, by part holding it.
  ##   Change within message shows as checksum message no longer holds.
  case part(at)
  of Part.LineFormat: problemLineFormat(bytes)
  of Part.Length: problemLength(bytes.readFixedReference(AT_LENGTH), bytes.len - AT_MESSAGE)
  of Part.Checksum, Part.Message:
    problemChecksum(bytes.readFixedReference(AT_CHECKSUM),
        checksumReference(bytes[AT_MESSAGE .. ^1]))


func referencesDotted(): seq[string] =
  ## Build each reference of one to three `SEGMENTS_DOT` joined by `/`, relative or absolute.
  ##   With or without query and fragment holding dot segments; none empty, none opening `//`.
  var paths: seq[string]
  for a in SEGMENTS_DOT:
    paths.add a
    for b in SEGMENTS_DOT:
      paths.add a & "/" & b
      for c in SEGMENTS_DOT: paths.add a & "/" & b & "/" & c
  for path in paths:
    for opening in ["", "/"]:
      for closing in ["", "?y/../x#s/./x"]:
        let reference = opening & path & closing
        if reference.len > 0 and not reference.startsWith("//"): result.add reference


func pathsEnumerated(): seq[string] =
  ## Build every path of up to `BYTES_PATHS_MAX` bytes over `/`, `.` and `a`, shortest first.
  var last = @[""]
  result = last
  for _ in 1..BYTES_PATHS_MAX:
    var grown: seq[string]
    for path in last:
      for character in "/.a": grown.add path & character
    result.add grown
    last = grown


func removeDotSegmentsReference(path: string): string =
  ## Remove dot segments as RFC 3986 section 5.2.4 writes it.
  ##   Input buffer sliced by each of steps `A` to `E`, prefix replaced where step says so.
  ##   Output buffer losing last segment and `/` before it at `..`.
  var input = path
  while input.len > 0:
    if input.startsWith("../"): input = input[3 .. ^1]  # 5.2.4 `A`
    elif input.startsWith("./"): input = input[2 .. ^1]  # 5.2.4 `A`
    elif input.startsWith("/./"): input = "/" & input[3 .. ^1]  # 5.2.4 `B`
    elif input == "/.": input = "/"  # 5.2.4 `B`
    elif input.startsWith("/../") or input == "/..":  # 5.2.4 `C`
      input = "/" & input[min(4, input.len) .. ^1]
      result.setLen max(result.rfind('/'), 0)
    elif input == "." or input == "..": input = ""  # 5.2.4 `D`
    else:  # 5.2.4 `E`
      let stop = if input.find('/', 1) < 0: input.len else: input.find('/', 1)
      result.add input[0..<stop]
      input = input[stop .. ^1]


proc textRandom(length_max: int): string =
  ## Draw bytes of header value: empty one time in four, else up to `length_max` of any byte.
  if rand(3) == 0: return ""
  result = newString(rand(1..length_max))
  for character in result.mitems: character = char(rand(255))


proc labelRandom(): string =
  ## Draw label.
  ##   Well-formed one time in two, up to twenty of `RUNES_LABEL`, line breaks among them.
  ##   Else bytes of `textRandom`, mostly ill-formed.
  if rand(1) == 0: return textRandom(40)
  for _ in 1..rand(20): result.add RUNES_LABEL.sample


proc bytesRandom(): string =
  ## Draw bytes of request or body.
  ##   Empty, line breaks alone, bytes of other exchange file, or up to `BYTES_SAMPLE_MAX` of any
  ##       byte.
  ##   Line break one time in eight and last one time in four.
  case rand(7)
  of 0: return ""
  of 1: return "\n".repeat(rand(1..3))
  of 2: return EXCHANGE_BASE.toBytes
  else: discard
  result = newString(rand(1..BYTES_SAMPLE_MAX))
  for character in result.mitems: character = (if rand(7) == 0: '\n' else: char(rand(255)))
  if rand(3) == 0: result[^1] = '\n'


proc exchangeRandom(): Exchange =
  ## Draw exchange.
  ##   Label of `labelRandom`, header values of `textRandom`, status of one to three digits.
  ##   Request and body of any bytes, cut half time.
  Exchange(
    label: labelRandom(),
    request: bytesRandom(),
    reply: Reply(
      status: rand(0..999),
      content_type: textRandom(80),
      content_encoding: textRandom(16),
      location: textRandom(200),
      body: bytesRandom(),
      is_cut: rand(1) == 0,
    ),
  )


proc messageRandom(): string =
  ## Draw message: up to `BYTES_MESSAGE_MAX` bytes, each key of `KEYS_MESSAGE` one time in two,
  ##   else any byte.
  for _ in 1..rand(BYTES_MESSAGE_MAX):
    result.add (if rand(1) == 0: KEYS_MESSAGE.sample else: char(rand(255)))


proc valueRandom(): string =
  ## Draw credential value: empty one time in sixteen.
  ##   Else opening of random service, then eight to forty bytes of `SYMBOLS_SECRET`.
  ##   They hold byte outside visible ASCII one time in three.
  ##   Then whitespace at either end one time in four.
  if rand(15) == 0: return ""
  var secret = newString(rand(8..40))
  for character in secret.mitems: character = SYMBOLS_SECRET.sample
  if rand(2) == 0:
    secret.insert($char(if rand(1) == 0: rand(0..32) else: rand(127..255)), rand(secret.len))
  result = LUT_OPENING_BY_SERVICE[rand(Service)] & secret
  if rand(3) == 0: result = [" ", "\t", "\v", "\f"].sample & result & "\r\n"


proc poolStamps(): seq[Stamped] =
  ## Draw `SAMPLES_STAMPS` random requests into pool allocated once.
  ##   Each beside copy with one byte changed to other byte; caller seeds first.
  result = newSeqOfCap[Stamped](SAMPLES_STAMPS)
  for _ in 1..SAMPLES_STAMPS:
    var sample = Stamped(request: bytesRandom())
    if sample.request.len > 0:
      sample.changed = sample.request
      let at = rand(sample.changed.high)
      sample.changed[at] = char((ord(sample.changed[at]) + rand(1..255)) mod 256)
    result.add sample


proc poolExchanges(): seq[Exchange] =
  ## Draw `SAMPLES_EXCHANGES` random exchanges into pool allocated once; caller seeds first.
  result = newSeqOfCap[Exchange](SAMPLES_EXCHANGES)
  for _ in 1..SAMPLES_EXCHANGES: result.add exchangeRandom()


proc poolBytes(): seq[string] =
  ## Draw `SAMPLES_BYTES` random bytes of `bytesRandom` into pool allocated once; caller seeds
  ##   first.
  result = newSeqOfCap[string](SAMPLES_BYTES)
  for _ in 1..SAMPLES_BYTES: result.add bytesRandom()


proc poolMessages(): seq[string] =
  ## Draw `SAMPLES_MESSAGES` random messages into pool allocated once; caller seeds first.
  result = newSeqOfCap[string](SAMPLES_MESSAGES)
  for _ in 1..SAMPLES_MESSAGES: result.add messageRandom()


proc poolValues(): seq[string] =
  ## Draw `SAMPLES_CREDENTIALS` random credential values into pool allocated once; caller seeds
  ##   first.
  result = newSeqOfCap[string](SAMPLES_CREDENTIALS)
  for _ in 1..SAMPLES_CREDENTIALS: result.add valueRandom()


proc poolBodies(): seq[string] =
  ## Draw `SAMPLES_BODIES` random bodies into pool allocated once; caller seeds first.
  result = newSeqOfCap[string](SAMPLES_BODIES)
  for _ in 1..SAMPLES_BODIES: result.add bytesRandom()


proc poolPaths(): seq[string] =
  ## Draw `SAMPLES_PATHS` random paths into pool allocated once.
  ##   One to forty of `SEGMENTS_DOT` joined by `/`, after `/` half time; caller seeds first.
  result = newSeqOfCap[string](SAMPLES_PATHS)
  for _ in 1..SAMPLES_PATHS:
    var path = if rand(1) == 0: "/" else: ""
    for i in 0..rand(39):
      if i > 0: path.add '/'
      path.add SEGMENTS_DOT.sample
    result.add path


proc poolPorts(): seq[string] =
  ## Draw `SAMPLES_PORTS` random ports into pool allocated once.
  ##   Number up to 999,999, under 70,000 half time, after up to two zeros; caller seeds first.
  ##   Sibling of `poolPorts` in `test_suggester.nim`, which draws port same way (II.9).
  result = newSeqOfCap[string](SAMPLES_PORTS)
  for _ in 1..SAMPLES_PORTS:
    let number = if rand(1) == 0: rand(70_000) else: rand(999_999)
    result.add "0".repeat(rand(2)) & $number


iterator served[T](pool: seq[T]): lent T =
  ## Serve each sample of pool in order, with no copy.
  for i in 0..<pool.len: yield pool[i]


func urlLoopback(port: int, path: string): string =
  ## Build URL of path on `127.0.0.1` at port.
  "http://127.0.0.1:" & $port & path


func problemURL(code, at: int): string =
  ## Build problem `send` gives for URL holding byte `code` at `at`.
  "URL should hold no whitespace or control character; got byte `" & $code & "` at `" & $at &
      "`."


func problemHost(host: string): string =
  ## Build problem `send` gives for https URL whose host TLS cannot pin.
  "Host should be name or address TLS can pin; got `" & host & "`."


func outcome(sent: Sent): string =
  ## Read outcome of `send` as text: problem it gave, or `replied`, so check names either.
  if sent.is_replied: "replied" else: sent.problem


func isEchoing(problem: string): bool =
  ## Test problem has form Article IV.4 gives.
  ##   What should be, then `; got`, ending in value in backticks.
  ##   Empty backticks where value is absent, as `readCredential` writes it.
  let at = problem.find("; got ")
  at > 0 and " should " in problem[0..<at] and problem.endsWith("`.")


func problemProxy(scheme: string): string =
  ## Build problem `send` gives for proxy URL whose scheme is other than `http`.
  "Proxy should be `http://`; got `" & scheme & "`."


func problemProxyUser(host: string): string =
  ## Build problem `send` gives for https URL through proxy URL holding user or password.
  ##   It names host of proxy, never its user part.
  "Proxy should hold no user part for https URL, since client repeats `Proxy-Authorization` " &
      "inside tunnel; got user part for `" & host & "`."


func problemProxyPort(port: string): string =
  ## Build problem `send` gives for proxy URL whose port client would read as other port.
  "Proxy should name port of one to five digits from 1 to 65535, or none; got `" & port & "`."


func problemProxyAuthority(hosted: string): string =
  ## Build problem `send` gives for proxy URL whose host and port RFC 3986 section 3.2 refuses:
  ##   names text after user part, never user part itself.
  "Proxy should name host and port as RFC 3986 section 3.2 splits them; got `" & hosted & "`."


func splitsPort(digits: string): seq[string] =
  ## Build port text with one or two colons put between its digits, each way.
  ##   `C(n-1, 1)` and `C(n-1, 2)` of them for `n` digits.
  for first in 1..<digits.len:
    result.add digits[0..<first] & ":" & digits[first .. ^1]
    for second in first + 1 ..< digits.len:
      result.add digits[0..<first] & ":" & digits[first..<second] & ":" & digits[second .. ^1]


func spellingsCase(word: string): seq[string] =
  ## Build every spelling of word in any case, each letter lower or upper: 2^n for n letters.
  result = @[""]
  for character in word:
    var grown: seq[string]
    for spelled in result: grown.add @[spelled & character.toLowerAscii,
        spelled & character.toUpperAscii]
    result = grown


func casesSecured(): seq[tuple[leaf: Leaf, host: string, should_tunnel: bool]] =
  ## Build each leaf with each host of `HOSTS_SECURED`, every case after every case.
  ##   Directly then through tunnel, so each ordered pair stands next to each other once in each
  ##       way.
  var cases: seq[(Leaf, string)]
  for leaf in Leaf:
    for host in HOSTS_SECURED: cases.add (leaf, host)
  for should_tunnel in [false, true]:
    for (leaf_before, host_before) in cases:
      for (leaf, host) in cases:
        result.add @[(leaf_before, host_before, should_tunnel), (leaf, host, should_tunnel)]


func casesProxy(): seq[tuple[url, problem: string]] =
  ## Build proxy URL of each opening, host, port and user part with each other.
  ##   Beside it stands outcome `sendProxied` should give.
  ##   First part failing of host, scheme, port and user part named.
  ##   User part failing for https URL `sendProxied` sends, as each of `USERS_PROXY` holds user.
  for opening in OPENINGS_PROXY:
    let scheme = if "://" in opening: opening[0..<opening.find("://")] else: ""
    for host in HOSTS_PROXY:
      for (port, is_taken) in PORTS_PROXY:
        let problem =
          if opening.len == 0 or host.len == 0: PROBLEM_PROXY_HOST
          elif scheme.toLowerAscii != "http": problemProxy(scheme)
          elif not is_taken: problemProxyPort(port)
          else: problemProxyUser(host)
        for (user, password) in USERS_PROXY:
          result.add (opening & user & ":" & password & "@" & host & ":" & port, problem)


func casesAuthority(): seq[tuple[value, expected: string]] =
  ## Build proxy value of each user part, host and port of `USERS_AUTHORITY`, `HOSTS_AUTHORITY`
  ##     and `PORTS_AUTHORITY`.
  ##   With no scheme and with `http://`, and each of `CLOSINGS_VALUE`.
  ##   Beside value `proxy` should give: `http://` added where no scheme stands.
  ##   Port 1080 added where user part and host split as RFC 3986 section 3.2 splits them and port
  ##       is none.
  var authorities: seq[tuple[text, added: string]]
  for (user_part, is_user) in USERS_AUTHORITY:
    for (host, is_host) in HOSTS_AUTHORITY:
      for (port, _) in PORTS_AUTHORITY:
        let added =
          if not is_user or not is_host or port.len > 1: ""
          elif port == ":": PORT_CURL
          else: ":" & PORT_CURL
        authorities.add (user_part & host & port, added)
  for opening in ["", "http://"]:
    for (authority, added) in authorities:
      for closing in CLOSINGS_VALUE:
        result.add (opening & authority & closing, "http://" & authority & added & closing)


func casesSpilled(): seq[tuple[url, problem: string]] =
  ## Build proxy URL of each opening, user, password and host with each other.
  ##   Password closes in byte of `BYTES_SPILLING` then `~`, so `@` and host stand past authority.
  ##   Beside problem `sendProxied` should give: first part failing of host and scheme, else spill.
  var passwords: seq[string]
  for before in PASSWORDS_SPILLED:
    for spilling in BYTES_SPILLING: passwords.add before & spilling & "~"
  for opening in OPENINGS_PROXY:
    let
      scheme = if "://" in opening: opening[0..<opening.find("://")] else: ""
      problem =
        if opening.len == 0: PROBLEM_PROXY_HOST
        elif scheme.toLowerAscii != "http": problemProxy(scheme)
        else: PROBLEM_PROXY_SPILLED
    for (user, _) in USERS_PROXY:
      for password in passwords:
        for host in HOSTS_PROXY:
          result.add (opening & user & ":" & password & "@" & host & ":3128", problem)


func casesJoined(): seq[tuple[url, problem: string]] =
  ## Build proxy URL of each split of `PORTS_JOINED` with each of `HOSTS_JOINED` and
  ##     `USERS_PROXY`.
  ##   Beside problem `sendProxied` should give: port as RFC 3986 section 3.2 splits it from host.
  ##   Or authority past user part where no port splits from host.
  for split in PORTS_JOINED.mapIt(splitsPort(it)).concat:
    for (host, is_host) in HOSTS_JOINED:
      let
        hosted = host & ":" & split
        problem = if is_host: problemProxyPort(split) else: problemProxyAuthority(hosted)
      for (user, password) in USERS_PROXY:
        result.add ("http://" & user & ":" & password & "@" & hosted, problem)


func values(head: Head, name: string): seq[string] =
  ## Read value of each header line naming `name`, compared without case, as `send` writes it.
  for i in 1..<head.lines.len:
    let at = head.lines[i].find(": ")
    if at > 0 and head.lines[i][0..<at].toLowerAscii == name.toLowerAscii:
      result.add head.lines[i][at+2 .. ^1]


func toChunked(bytes: string): string =
  ## Render answer `200` carrying bytes in chunks of `BYTES_CHUNK`, as chunked coding frames them.
  result = "HTTP/1.1 200 OK\r\ntransfer-encoding: chunked\r\n\r\n"
  var at = 0
  while at < bytes.len:
    let piece = bytes[at..<min(at+BYTES_CHUNK, bytes.len)]
    result.add piece.len.toHex & "\r\n" & piece & "\r\n"
    at += BYTES_CHUNK
  result.add "0\r\n\r\n"


proc listenRaw(is_buffered = true): AsyncSocket =
  ## Open listener of `std/asyncnet` on `127.0.0.1` at port system chooses.
  ##   Connection it accepts unbuffered gives each read what arrived.
  ##   Buffered one instead waits for every byte asked.
  result = newAsyncSocket(buffered = is_buffered)
  result.setSockOpt(OptReuseAddr, true)
  result.bindAddr(Port(0), "127.0.0.1")
  result.listen()


proc readHead(
  listener: AsyncSocket, answer: string = ANSWER_RAW, context: SslContext = nil
): Future[Head] {.async.} =
  ## Accept one connection, as server of TLS where `context` is given.
  ##   Read its request byte for byte, give it `answer`, then close.
  ##   Connection ending before any line, as refused handshake ends it, gets no answer.
  let client = await listener.accept()
  when defined(ssl):
    if not context.isNil: context.wrapConnectedSocket(client, handshakeAsServer)
  var head: Head
  while true:
    let line = await client.recvLine()
    if line in ["", "\r\n"]: break
    head.lines.add line
  if head.lines.len > 0:
    let lengths = head.values("content-length")
    if lengths.len > 0: head.body = await client.recv(lengths[0].parseInt)
    await client.send(answer)
  client.close()
  return head


proc readHeads(listener: AsyncSocket): Future[seq[Head]] {.async.} =
  ## Read head of each connection listener accepts, one at time, answering each `ANSWER_RAW`,
  ##     until listener closes.
  ##   Give heads in order, so count shows each connection.
  var heads: seq[Head]
  while true:
    try:
      heads.add await listener.readHead
    except CatchableError:
      return heads


proc closeEach(listener: AsyncSocket): Future[int] {.async.} =
  ## Accept each connection and close it at once, reading nothing, until listener closes.
  ##   Give count accepted, so any connection shows, and no client waits on answer that never comes.
  var count = 0
  while true:
    try:
      let client = await listener.accept()
      client.close()
      inc count
    except CatchableError:
      return count


proc relay(source, sink: AsyncSocket) {.async.} =
  ## Copy bytes from source to sink until source ends, or either side fails as tunnel closes it.
  while true:
    var data = ""
    try:
      data = await source.recv(BYTES_RELAY)
      if data.len > 0: await sink.send(data)
    except CatchableError:
      return
    if data.len == 0: return


proc tunnel(listener: AsyncSocket): Future[seq[string]] {.async.} =
  ## Accept one connection of unbuffered listener and read its head.
  ##   For `CONNECT`, connect to `127.0.0.1` at port it names, whatever host it names, and answer
  ##       `200`.
  ##   Then relay bytes both ways until either way ends.
  ##   For other request, as proxy takes http URL, read body `content-length` names and answer
  ##       `ANSWER_RAW`.
  ##   Give head read.
  let client = await listener.accept()
  var lines: seq[string]
  while true:
    let line = await client.recvLine()
    if line in ["", "\r\n"]: break
    lines.add line
  if lines.len == 0:
    client.close()
    return lines
  if not lines[0].startsWith("CONNECT "):
    let lengths = Head(lines: lines).values("content-length")
    var body = ""
    while lengths.len > 0 and body.len < lengths[0].parseInt:
      let data = await client.recv(lengths[0].parseInt - body.len)
      if data.len == 0: break
      body.add data
    await client.send(ANSWER_RAW)
    client.close()
    return lines
  let
    port = lines[0].split(' ')[1].rsplit(':', maxsplit = 1)[^1].parseInt
    upstream = await asyncnet.dial("127.0.0.1", Port(port), buffered = false)
    ended = newFuture[void]("ended")
  await client.send(ANSWER_TUNNEL)
  for relaying in [relay(client, upstream), relay(upstream, client)]:
    relaying.addCallback proc() =
      if not ended.finished: ended.complete()
  await ended
  client.close()
  upstream.close()
  return lines


proc answer(server: Server, request: Request) {.async.} =
  ## Answer request by its path: `/moved/<status>`, `/sized/<n>`, `/chunked/<n>` and `/held`,
  ##     else `204`.
  ##   Keep target its request line names.
  server.targets.add $request.url
  let parts = request.url.path.split('/')
  case parts[1]
  of "moved":
    let headers = newHttpHeaders({"location": server.location})
    await request.respond(HttpCode(parts[2].parseInt), "", headers)
  of "sized": await request.respond(Http200, server.body[0..<parts[2].parseInt])
  of "chunked": await request.client.send(server.body[0..<parts[2].parseInt].toChunked)
  of "held":
    server.held.complete()
    discard await request.client.recv(1)  # hold until client closes, never answering
  else: await request.respond(Http204, "")


proc acceptConnections(server: Server) {.async.} =
  ## Accept connections until listener closes, counting each, and answer each request.

  proc answerServer(request: Request): Future[void] {.closure, gcsafe.} = server.answer(request)
    ## Answer request as `server` does, in shape `acceptRequest` takes.

  while true:
    try:
      await server.listener.acceptRequest(answerServer)
    except CatchableError:
      return
    inc server.count_connections


proc startServer(body = ""): Server =
  ## Start server on `127.0.0.1` at port system chooses, accepting until `stopServer`.
  result = Server(listener: newAsyncHttpServer(), body: body, held: newFuture[void]("held"))
  result.listener.listen(Port(0), "127.0.0.1")
  result.port = int(result.listener.getPort)
  result.accepting = result.acceptConnections


proc stopServer(server: Server) =
  ## Close listener, then drive loop until loop accepting connections ends.
  server.listener.close()
  waitFor server.accepting


proc bindRefusing(): AsyncSocket =
  ## Bind socket on `127.0.0.1` at port system chooses, never listening and never reused.
  ##   So its port refuses each connection, and no other socket takes port, until caller closes it.
  ##   Sibling of copy in `test_suggester.nim`, which binds same refusing socket (II.9).
  result = newAsyncSocket()
  result.bindAddr(Port(0), "127.0.0.1")


proc awaitDeadline(deadline: Future[void]) {.async.} =
  ## Await deadline, as coroutine of caller beside `send` does.
  await deadline


proc sendSharing(count: int): Shared =
  ## Hold `count` sends, each at server of its own, sharing one deadline with waiters of caller.
  ##   Callback put on it before sends, callback put on it after them, and coroutine awaiting it.
  ##   Then complete deadline, and run callbacks it queues once.
  let deadline = newFuture[void]("deadline")
  var
    servers: seq[Server]
    sendings: seq[Future[Sent]]
    count_called = 0
  deadline.addCallback proc() = inc count_called
  for _ in 1..count:
    servers.add startServer()
    sendings.add send(
      urlLoopback(servers[^1].port, "/held"),
      "{}",
      @[],
      CREDENTIAL_GIVEN,
      none(string),
      nil,
      BYTES_CAP,
      deadline,
    )
  deadline.addCallback proc() = inc count_called
  let awaiting = awaitDeadline(deadline)
  while not (servers.allIt(it.held.finished) or sendings.anyIt(it.finished)): poll()
  result.is_held = servers.allIt(it.held.finished) and not sendings.anyIt(it.finished)
  deadline.complete()
  poll()  # run callbacks completed deadline queued
  for sending in sendings:
    result.problems.add(
      if not sending.finished: "unfinished"
      elif sending.read.is_replied: "replied"
      else: sending.read.problem
    )
  (result.count_called, result.is_awaited) = (count_called, awaiting.finished)
  for server in servers: stopServer(server)


proc sendLoopback(
  url, body: string;
  headers: seq[(string, string)] = @[];
  credential = none(Credential);
  proxy_url = none(string);
): Sent =
  ## Send through `send` with cap `BYTES_CAP` and deadline no one completes, driving loop until
  ##     it ends.
  ##   Problem goes to checkpoint, so failing check names it.
  result = waitFor send(
    url,
    body,
    headers,
    credential,
    proxy_url,
    nil,
    BYTES_CAP,
    newFuture[void]("deadline"),
  )
  if not result.is_replied: checkpoint "Problem: " & result.problem


when defined(ssl):
  proc makeAuthority(): Authority =
    ## Make test root and each leaf it signs, by `openssl` in fresh directory at run time, so no
    ##     key is committed.
    ##   Keys on curve P-256, each certificate valid one day.
    ##   First command that fails names problem, and no context is made.

    proc run(directory: string, arguments: seq[string]): string =
      ## Run `openssl` in directory with arguments as list, so no shell reads them.
      ##   Command, exit code and output, each in backticks, where it fails, else empty.
      try:
        let process = startProcess(
          "openssl",
          workingDir = directory,
          args = arguments,
          options = {poStdErrToStdOut, poUsePath},
        )
        let
          output = process.outputStream.readAll
          code = process.waitForExit
        process.close()
        if code != 0:
          result = "Command `openssl " & arguments.join(" ") & "` should exit 0; got `" & $code &
              "` with output `" & output.strip & "`."
      except OSError as error:
        result = "Command `openssl` should run; got `" & error.msg & "`."

    result.directory = createTempDir("rictadni_tls_", "")
    writeFile(result.directory / "openssl.cnf", CONFIGURATION_OPENSSL)
    var commands = @[
      @["genpkey", "-algorithm", "EC", "-pkeyopt", "ec_paramgen_curve:prime256v1", "-out",
          "root.key"],
      @["req", "-config", "openssl.cnf", "-x509", "-new", "-key", "root.key", "-sha256",
          "-days", "1", "-subj", "/CN=rictadni test root", "-addext",
          "basicConstraints=critical,CA:TRUE", "-addext", "keyUsage=critical,keyCertSign",
          "-out", "root.crt"],
    ]
    for leaf in Leaf:
      let
        name = $leaf
        names = LUT_HOSTS_BY_LEAF[leaf].mapIt((if it.isIpAddress: "IP:" else: "DNS:") & it)
      writeFile(result.directory / (name & ".ext"),
          "subjectAltName = " & names.join(",") & "\n" & EXTENSIONS_LEAF)
      commands.add @["genpkey", "-algorithm", "EC", "-pkeyopt", "ec_paramgen_curve:prime256v1",
          "-out", name & ".key"]
      commands.add @["req", "-config", "openssl.cnf", "-new", "-key", name & ".key", "-subj",
          "/CN=rictadni test leaf", "-out", name & ".csr"]
      commands.add @["x509", "-req", "-in", name & ".csr", "-CA", "root.crt", "-CAkey",
          "root.key", "-set_serial", $(ord(leaf) + 2), "-days", "1", "-sha256", "-extfile",
          name & ".ext", "-out", name & ".crt"]
    for command in commands:
      result.problem = run(result.directory, command)
      if result.problem.len > 0: return
    result.client = newContext(verifyMode = CVerifyPeer, caFile = result.directory / "root.crt")
    for leaf in Leaf:
      result.servers[leaf] = newContext(
        verifyMode = CVerifyNone,
        certFile = result.directory / ($leaf & ".crt"),
        keyFile = result.directory / ($leaf & ".key"),
      )


  proc sendSecured(
    authority: Authority,
    leaf: Leaf,
    host: string,
    should_tunnel = false,
    scheme = "https",
    user_part = "",
  ): Secured =
    ## Send request with credential to server presenting `leaf` at `<scheme>://<host>:<port>`.
    ##   Directly or through tunnel of `CONNECT` proxy whose URL opens authority with `user_part`.
    ##   Send takes context every call shares.
    ##   Close listeners once `send` ends, then drive loop until server and tunnel end.
    ##   Server and tunnel accept before `send` ends, as handshake and tunnel need them, or never.
    ##   Closing listener fails accept still waiting, which reads as nothing read.
    ##   So refusal before any connection ends red, never waiting on connection that never comes.
    let listener = listenRaw()
    result.port = int(listener.getLocalAddr[1])
    let
      url = scheme & "://" & host & ":" & $result.port & "/v1/messages"
      reading = listener.readHead(context = authority.servers[leaf])
    var
      proxy: AsyncSocket
      tunnelling: Future[seq[string]]
      proxy_url = none(string)
    if should_tunnel:
      proxy = listenRaw(is_buffered = false)
      tunnelling = proxy.tunnel
      proxy_url = some("http://" & user_part & "127.0.0.1:" & $int(proxy.getLocalAddr[1]))
    result.sent = waitFor send(
      url,
      "{}",
      @[],
      CREDENTIAL_GIVEN,
      proxy_url,
      authority.client,
      BYTES_CAP,
      newFuture[void]("deadline"),
    )
    listener.close()
    if should_tunnel: proxy.close()
    try: result.head = waitFor reading
    except CatchableError: discard  # Accept failed as listener closed: server read nothing.
    if should_tunnel:
      try: result.connect = waitFor tunnelling
      except CatchableError: discard  # Accept failed as proxy closed: proxy read nothing.


  proc sendProxied(proxy_url: string): Sent =
    ## Send request with credential to https URL through `proxy_url`, with no TLS context.
    ##   So proxy `send` takes meets pin, which refuses for want of context, and no socket opens.
    waitFor send(
      "https://api.example.test/v1/messages",
      "{}",
      @[],
      CREDENTIAL_GIVEN,
      some(proxy_url),
      nil,
      BYTES_CAP,
      newFuture[void]("deadline"),
    )



suite "Internal: Exchange":
  test "stamp gives published vectors of FNV-1a 64, as sixteen lowercase hexadecimal digits":
    check stamp("") == "cbf29ce484222325"  # FNV-1a 64 of empty text, i.e. offset basis
    check stamp("a") == "af63dc4c8601ec8c"  # FNV-1a 64 test vector
    check stamp("foobar") == "85944171f73967e8"  # FNV-1a 64 test vector
    randomize(0)
    let pool = poolStamps()
    for sample in served(pool):
      let stamped = stamp(sample.request)
      check stamped.len == 16 and stamped.allIt(it in DIGITS_STAMP)  # sixteen lowercase digits
      check stamp(sample.request) == stamped  # same request, same stamp


  test "stamp changes wherever one byte of request changes":
    randomize(0)
    let pool = poolStamps()
    var passed = 0
    for sample in served(pool):
      if sample.request.len == 0: continue
      inc passed
      check stamp(sample.changed) != stamp(sample.request)  # each step maps state one to one
    check passed >= FLOOR_CHANGED  # guard leaves enough requests holding byte to change


  test "checksum gives CRC-32C vectors of RFC 3720 appendix B.4, and meets reference bit by bit":
    check checksum("123456789") == 0xE306_9283'u32  # check value of CRC-32C
    check checksum("\x00".repeat(32)) == 0x8A91_36AA'u32  # B.4: 32 bytes of zeroes
    check checksum("\xFF".repeat(32)) == 0x62A8_AB43'u32  # B.4: 32 bytes of ones
    check checksum(bytesCounted(0x00, 0x1F)) == 0x46DD_794E'u32  # B.4: incrementing `00..1f`
    check checksum(bytesCounted(0x1F, 0x00)) == 0x113F_DB5C'u32  # B.4: decrementing `1f..00`
    check checksum(COMMAND_READ) == 0xD996_3A56'u32  # B.4: SCSI Read (10) command PDU
    check checksum("") == 0'u32  # empty message: register inverted, then inverted back
    check reverseBits(POLYNOMIAL_CASTAGNOLI) == POLYNOMIAL_REFERENCE  # 12.1: bits reversed
    randomize(0)
    let pool = poolBytes()
    for bytes in served(pool):
      check checksum(bytes) == checksumReference(bytes)  # domain: table steps as division does


  test "each run of up to 32 bits, and each odd count of bits, changed within message is refused":
    check (countSetBits(POLYNOMIAL_CASTAGNOLI) + 1) mod 2 == 0  # 18 terms, so `x + 1` divides
    randomize(0)
    let pool = poolExchanges()
    var passed = 0
    for exchange in served(pool):
      let
        bytes = exchange.toBytes
        count_bits = 8 * (bytes.len - AT_MESSAGE)
        held = checksumReference(bytes[AT_MESSAGE .. ^1])
      if count_bits == 0: continue  # message empty, so it holds no bit to change
      inc passed

      # Change run: up to 32 bits from first changed to last, any between them.
      let
        start = 8 * AT_MESSAGE + rand(count_bits - 1)
        span = rand(1..min(32, 8 * bytes.len - start))
      var run = bytes.flipBit(start)
      if span > 1: run = run.flipBit(start + span - 1)
      for offset in 1 ..< span - 1:
        if rand(1) == 0: run = run.flipBit(start + offset)
      check checksumReference(run[AT_MESSAGE .. ^1]) != held  # domain: every run up to 32 bits
      check run.readExchange.problem == problemChanged(run, AT_MESSAGE)  # refused at checksum

      # Change odd count of bits, one to seven, anywhere in message.
      var positions: seq[int]
      let count_odd = [1, 3, 5, 7].sample
      while positions.len < count_odd:
        let position = 8 * AT_MESSAGE + rand(count_bits - 1)
        if position notin positions: positions.add position
      var odd = bytes
      for position in positions: odd = odd.flipBit(position)
      check checksumReference(odd[AT_MESSAGE .. ^1]) != held  # domain: every odd count of bits
      check odd.readExchange.problem == problemChanged(odd, AT_MESSAGE)  # refused at checksum
    check passed >= FLOOR_MESSAGE  # guard leaves enough messages holding bit to change


  test "exchange reads back as written: request and reply of any bytes, label well-formed":
    # Cases of regression of text format, found in review.
    # Label holding line break, and status of two digits, which text reader refused.
    # Message of schema holds both as written.
    let
      folded = Exchange(label: "a\nb", reply: Reply(status: 200)).toBytes.readExchange
      short = Exchange(reply: Reply(status: 99)).toBytes.readExchange
    check folded.is_read and folded.exchange.label == "a\nb"  # case as found: line break kept
    check short.is_read and short.exchange.reply.status == 99  # case as found: two digits
    randomize(0)
    let pool = poolExchanges()
    var count_kept, count_repaired = 0
    for exchange in served(pool):
      let
        bytes = exchange.toBytes
        recorded = bytes.readExchange
        message = bytes[AT_MESSAGE .. ^1]
      check bytes.startsWith(LINE_FORMAT_EXCHANGE)  # format line names format and version
      check bytes.readFixedReference(AT_LENGTH) == uint32(message.len)  # length counts message
      check bytes.readFixedReference(AT_CHECKSUM) == checksumReference(message)  # its CRC-32C
      check recorded.is_read  # domain: file of any exchange reads
      if not recorded.is_read:
        checkpoint recorded.problem
        continue
      let back = recorded.exchange
      check back.request == exchange.request  # domain: request back, byte for byte
      check back.reply == exchange.reply  # domain: reply back, byte for byte
      check back.label == repairEncoding(exchange.label).text  # domain: label well-formed
      check back.toBytes == bytes  # domain: file written again holds same bytes
      if back.label == exchange.label: inc count_kept else: inc count_repaired
    check count_kept >= FLOOR_KEPT  # guard leaves enough labels well-formed, read as written
    check count_repaired >= FLOOR_REPAIRED  # and enough ill-formed, read back repaired
    for status in 0..999:
      let
        recorded = Exchange(reply: Reply(status: status)).toBytes.readExchange
        named = $status & ": "
      check named & $recorded.is_read == named & "true"  # domain: one to three digits read
      if recorded.is_read:
        check recorded.exchange.reply.status == status  # domain: status back as written


  test "writer gives bytes `protoc` encodes of text format file, and reader reads them back":
    let
      hop = example("page").toExchanges(Service.Claude)[0]  # first hop: redirect of page
      written = hop.toBytes
      recorded = frameReference(MESSAGE_EXAMPLE).readExchange
    check written[AT_MESSAGE .. ^1] == MESSAGE_EXAMPLE  # writer encodes message as `protoc` does
    check written == frameReference(MESSAGE_EXAMPLE)  # frame as reference lays it out
    check recorded.is_read and recorded.exchange == hop  # reader reads bytes of `protoc` back


  test "file is refused at its format line, echoing its first line: version 1, line ends rewritten":
    let
      file = frameReference(MESSAGE_EXAMPLE)
      older = "lojban_tagger exchange 1\nlabel recorded 2026-10-29\nrequest 7\nGET /a\n"
    check "".readExchange.problem == "Exchange should open with `rictadni exchange " &
        "2\\u{A}`; got ``."  # empty file, value visible as empty
    check older.readExchange.problem == "Exchange should open with `rictadni exchange " &
        "2\\u{A}`; got `lojban_tagger exchange 1\\u{A}`."  # text format of version 1: first line
    check file.replace("\n", "\r\n").readExchange.problem == "Exchange should open with " &
        "`rictadni exchange 2\\u{A}`; got `rictadni exchange 2\\u{D}\\u{A}`."  # line ends
    for text in ["{\"label\": \"x\"}", "Rictadni exchange 2\n", "rictadni exchange 2",
        "Lojban_tagger exchange 2\n", "lojban_tagger exchange 2", "rictadni exchange 1\n"]:
      check text.readExchange.problem == problemLineFormat(text)  # JSON, capital, no line break


  test "writer opens file with `rictadni exchange 2`, and reader takes `lojban_tagger exchange 2`":
    # Ruling of D1 on #946: tools write new name alone, and each reader still takes old one.
    # So exchange recorded before rename still replays.
    # Frame past old line is read as whole.
    let
      hop = example("page").toExchanges(Service.Claude)[0]
      line_old = "lojban_tagger exchange 2\n"
      older = line_old & uint32(MESSAGE_EXAMPLE.len).toFixedReference &
          checksumReference(MESSAGE_EXAMPLE).toFixedReference & MESSAGE_EXAMPLE
      recorded = older.readExchange
    check LINE_FORMAT_EXCHANGE == "rictadni exchange 2\n"  # new name written
    check hop.toBytes.startsWith("rictadni exchange 2\n")  # writer opens file with it
    check recorded.is_read  # old line read
    if recorded.is_read:
      check recorded.exchange == hop  # message past old line read whole
      check recorded.exchange.toBytes == frameReference(MESSAGE_EXAMPLE)  # written back as new
    check older[0..<line_old.len+4].readExchange.problem ==
        problemFrame(4)  # frame past old line counts from its end
    check (older & "x").readExchange.problem ==
        problemLength(uint32(MESSAGE_EXAMPLE.len), MESSAGE_EXAMPLE.len + 1)  # byte appended
    let changed = older[0..<line_old.len+4] & toFixedReference(0) &
        older[line_old.len+8 .. ^1]
    check changed.readExchange.problem == problemChecksum(0,
        checksumReference(MESSAGE_EXAMPLE))  # checksum read past old line

    # Review finding F7 of #982: frame past old line held at three points alone.
    # Each cut, and each byte changed, is held now, as for file of new line.
    let at_old = line_old.len  # Byte length of message opens at, past old line.
    for count in 0..<older.len:
      let
        named = $count & ": "
        expected =
          if count < at_old: problemLineFormat(older[0..<count])
          elif count < at_old + 8: problemFrame(count - at_old)
          else: problemLength(older.readFixedReference(at_old), count - at_old - 8)
      check named & older[0..<count].readExchange.problem ==
          named & expected  # domain: every cut of file of old line, in part it ends in
    for at in 0..<older.len:
      let
        named = $at & ": "
        changed = older.flipBit(8 * at)
        expected =
          if at < at_old: problemLineFormat(changed)
          elif at < at_old + 4: problemLength(changed.readFixedReference(at_old),
              older.len - at_old - 8)
          else: problemChecksum(changed.readFixedReference(at_old + 4),
              checksumReference(changed[at_old+8 .. ^1]))
      check named & changed.readExchange.problem ==
          named & expected  # domain: lowest bit of each byte changed, in part holding it


  test "each cut of exchange file, and bytes appended, are refused naming part where file ends":
    let
      file = frameReference(MESSAGE_EXAMPLE)
      length = uint32(file.len - AT_MESSAGE)
    var parts: set[Part]
    for count in 0..<file.len:
      let named = $count & ": "
      check named & file[0..<count].readExchange.problem ==
          named & problemCut(file, count)  # domain: every cut of file, in part it ends in
      parts.incl part(count)
    check parts == {Part.low..Part.high}  # cut in each part
    for appended in ["\x00", "\n", "x", "\xFF".repeat(4), file]:
      check (file & appended).readExchange.problem ==
          problemLength(length, file.len - AT_MESSAGE + appended.len)  # length counts fewer
    randomize(0)
    let pool = poolExchanges()
    for exchange in served(pool):
      let
        bytes = exchange.toBytes
        count = rand(bytes.len - 1)
        appended = textRandom(8) & "x"
      check bytes[0..<count].readExchange.problem == problemCut(bytes, count)  # domain: cut
      check (bytes & appended).readExchange.problem == problemLength(bytes.readFixedReference(
          AT_LENGTH), bytes.len - AT_MESSAGE + appended.len)  # domain: bytes appended


  test "each change of one bit and of one byte of exchange file is refused, naming its part":
    let file = frameReference(MESSAGE_EXAMPLE)
    var parts: set[Part]
    for at in 0 ..< 8 * file.len:
      let
        changed = file.flipBit(at)
        named = $at & ": "
      check named & changed.readExchange.problem ==
          named & problemChanged(changed, at div 8)  # domain: every bit of file
      parts.incl part(at div 8)
    for at in 0..<file.len:
      for code in 0..255:
        if code == ord(file[at]): continue
        var changed = file
        changed[at] = char(code)
        let named = $at & " " & $code & ": "
        check named & changed.readExchange.problem ==
            named & problemChanged(changed, at)  # domain: every byte, each other value
    check parts == {Part.low..Part.high}  # change in each part
    randomize(0)
    let pool = poolExchanges()
    for exchange in served(pool):
      let
        bytes = exchange.toBytes
        at = rand(8 * bytes.len - 1)
        changed = bytes.flipBit(at)
      check changed.readExchange.problem == problemChanged(changed, at div 8)  # domain: bit


  test "message frame takes is refused for each fault of decoder, label `protoc` refuses, status":
    for (message, error) in CASES_DECODER:
      let named = message.toHex & ": "
      check named & frameReference(message).readExchange.problem ==
          named & problemMessage(error)  # fault of decoder, named by its error
    for label in LABELS_DECODER:
      let named = label.toHex & ": "
      check named & frameReference(toFieldBytes(1, label)).readExchange.problem ==
          named & problemMessage("String not valid UTF-8")  # ill-formed, decoder refuses
    for label in LABELS_READER:
      let named = label.toHex & ": "
      check named & frameReference(toFieldBytes(1, label)).readExchange.problem ==
          named & problemLabel(label)  # ill-formed by Table 3-7, which decoder takes
    for label in ["", "\xEF\xBF\xBD", "\xF4\x8F\xBF\xBF", "\xED\x9F\xBF", "\xEE\x80\x80"]:
      let recorded = frameReference(toFieldBytes(1, label)).readExchange
      check recorded.is_read and recorded.exchange.label == label  # well-formed, at each bound
    for status in STATUSES_PAST:
      check frameReference(toFieldBytes(3, toFieldVarint(1, status))).readExchange.problem ==
          problemStatus(status)  # past three digits
    let nines = frameReference(toFieldBytes(3, toFieldVarint(1, 999))).readExchange
    check nines.is_read and nines.exchange.reply.status == 999  # three digits at bound


  test "message holding field of newer version reads, field skipped, as older reader reads newer":
    let
      hop = example("page").toExchanges(Service.Claude)[0]
      newer = MESSAGE_EXAMPLE & toFieldVarint(4, 1) & toFieldBytes(9, "x") &
          toFieldBytes(3, toFieldVarint(7, 1))  # fields 4 and 9 of exchange, 7 of reply
      mismatched = toFieldVarint(1, 1) & MESSAGE_EXAMPLE  # label as varint, as `protoc` skips it
    for message in [newer, mismatched]:
      let recorded = frameReference(message).readExchange
      check recorded.is_read and recorded.exchange == hop  # unknown field skipped, rest read


  test "random message frame takes is read or refused, never raising":
    randomize(0)
    let pool = poolMessages()
    var count_read, count_refused = 0
    for message in served(pool):
      let recorded = frameReference(message).readExchange
      if recorded.is_read:
        inc count_read
        continue
      inc count_refused
      check recorded.problem.endsWith("`.")  # domain: problem ends in value refused
    check count_read >= FLOOR_DECODED  # guard leaves enough messages read
    check count_refused >= FLOOR_UNDECODED  # and enough refused


  test "echo shows each URL text names by scheme, host, port and path alone, wherever it stands":
    for (url, shown) in URLS_PAGE:
      for (before, after) in [
        ("", ""), ("GET ", "\n"), ("a/b?c#d ", " e/f?g#h"), ("\x12\x2A", "\x1A\x05"),
        ("x:y ", "\tz"), ("https://a.example/ ", ""),
      ]:
        let
          shown_text = dropSecretsText(before & url & after)
          named = (before & url & after).escape & ": "
        check named & shown_text == named & before & shown & after  # domain: URL wherever it stands
        check named & $SECRETS_PAGE.filterIt(it in shown_text) ==
            named & "@[]"  # domain: no byte of user part, query or fragment
        check dropSecretsText(shown_text) == shown_text  # domain: idempotent
    check dropSecretsText("a/b?c#d e:f") == "a/b?c#d e:f"  # text naming no URL, kept as held


  test "refusal of malformed page exchange shows no user part, query or fragment of its URL":
    # Regression, found in recheck claim regressions-lib-1, 2026-10-29.
    # Refusal of request block echoed bytes left from where block opens.
    # Page exchange keeps whole URL, so request counted one byte long gave
    #     `GET https://docs.example.org/report?token=SECRET-7f3a91c2…`.
    let
      reply = Reply(status: 200, content_type: "text/html", body: "<p>\n</p>")
      found = Exchange(
        label: "recorded 2026-10-29",
        request: "GET https://docs.example.org/report?token=SECRET-7f3a91c2",
        reply: reply,
      ).toBytes
      lengthened = found[0..<AT_LENGTH] & uint32(found.len - AT_MESSAGE + 1).toFixedReference &
          found[AT_CHECKSUM .. ^1]
    check lengthened.readExchange.problem == problemLength(uint32(found.len - AT_MESSAGE + 1),
        found.len - AT_MESSAGE)  # case as found: counts alone, never byte of request
    for (url, shown) in URLS_PAGE:
      check ("GET " & url & "\n").readExchange.problem == "Exchange should open with " &
          "`rictadni exchange 2\\u{A}`; got `GET " & shown & "\\u{A}`."  # request line first
      check frameReference(toFieldBytes(1, url & " \xED\xA0\x80")).readExchange.problem ==
          "Label should be well-formed UTF-8; got `" & shown & " \xEF\xBF\xBD\xEF\xBF\xBD" &
          "\xEF\xBF\xBD`."  # label naming URL, ill-formed
      for label in LABELS_PAGE:
        let bytes = Exchange(label: label, request: "GET " & url, reply: reply).toBytes
        var (problems, parts) = (newSeq[string](), default(set[Part]))
        for count in 0..<bytes.len: problems.add bytes[0..<count].readExchange.problem
        for at in 0 ..< 8 * bytes.len:
          problems.add bytes.flipBit(at).readExchange.problem
          parts.incl part(at div 8)
        problems.add ("GET " & url & "\n" & bytes).readExchange.problem
        problems.add frameReference(toFieldBytes(1, url & " \xED\xA0\x80")).readExchange.problem
        let named = url & " `" & label & "`: "
        check parts == {Part.low..Part.high}  # change in each part
        for problem in problems:
          check named & $SECRETS_PAGE.filterIt(it in problem) ==
              named & "@[]"  # domain: no byte of user part, query or fragment, whatever fails


  test "refusal shows no user part, query or fragment of URL standing after other text in line":
    # Regression, found in port of exchange files, 2026-11-04.
    # Echo dropped secrets of each line as of one URL.
    # So URL after `:` or `/` of its line kept its user part.
    # E.g. file opening `a/b https://alice:hunter2@docs.example.org/report` echoed `alice:hunter2`
    #     whole.
    let found = readExchange("a/b https://alice:hunter2@docs.example.org/report\n")
    check not found.is_read and "hunter2" notin found.problem  # case as found: password shown
    for (url, _) in URLS_PAGE:
      for before in ["a/b ", "x:y ", "q?r ", "f#g ", "\x12\x2F\x3A"]:
        let
          problem = readExchange(before & url & "\nrest\n").problem
          named = (before & url).escape & ": "
        check named & $SECRETS_PAGE.filterIt(it in problem) ==
            named & "@[]"  # domain: no byte of user part, query or fragment, after any text


  test "URL is one http or https URL with host and no whitespace":
    for (text, expected) in [
      ("http://example.org", true),
      ("https://example.org/a?b=c#d", true),  # path, query and fragment
      ("HTTPS://EXAMPLE.ORG/", true),  # scheme in capitals
      ("https://user:secret@example.org/", true),  # user part before host
      ("http://127.0.0.1:8080/page", true),
      ("http://[::1]:8080/page", true),
      ("example.org", false),  # no scheme
      ("ftp://example.org/file", false),  # scheme neither http nor https
      ("file:///etc/hosts", false),  # no host
      ("http://", false),
      ("http:example.org", false),  # no authority
      ("http:// example.org", false),  # whitespace
      ("http://example.org/a b", false),
      ("http://example.org/\n", false),
      ("\thttp://example.org", false),
      ("", false),
      ("mailto:someone@example.org", false),
      ("javascript:alert(1)", false),
    ]:
      check text.isURL == expected  # one http or https URL with host and no whitespace


  test "URL names port of one to five digits from 1 to 65535, or none, wherever it is read":
    # Regression, found in review: client reads port modulo 65536, so `:65616` reached port 80.
    for (port, expected) in [
      ("", true),  # RFC 3986 3.2.3: empty port is default of scheme
      ("0", false),  # port zero reaches no service
      ("1", true),
      ("00080", true),  # five digits, zeros leading
      ("65535", true),  # largest of sixteen bits
      ("65536", false),  # would wrap to 0
      ("65616", false),  # would wrap to 80
      ("110103", false),  # case as found: review finding logic-8, 2026-10-29, reached 44567
      ("99999", false),
      ("000080", false),  # six digits
      ("8a", false),  # digits alone
      ("-1", false),
    ]:
      for url in ["http://127.0.0.1:" & port & "/page", "https://example.org:" & port & "/page"]:
        let named = url & ": "
        check named & $url.isURL == named & $expected  # RFC 6335 6: port of 16 bits, 0 reserved
        check named & $url.isEndpoint == named & $expected  # endpoint holds same port
        check named & $"http://127.0.0.1/a".redirect(Reply(status: 302, location: url)).isSome ==
            named & $expected  # redirect target holds same port
    randomize(0)
    let pool = poolPorts()
    for port in served(pool):
      let
        url = "https://example.org:" & port & "/page"
        is_port = port.len <= 5 and port.parseInt in 1..65_535
        named = port & ": "
      check named & $url.isURL == named & $is_port  # domain: RFC 6335 6
      check named & $url.isEndpoint == named & $is_port  # domain: endpoint holds same port
      check named & $"http://127.0.0.1/a".redirect(Reply(status: 302, location: url)).isSome ==
          named & $is_port  # domain: redirect target holds same port


  test "URL authority splits as RFC 3986 section 3.2 splits it, so no colon joins other port":
    # Regression, found in recheck claim regressions-app-4, 2026-10-29.
    # `std/uri` joins digits after each colon of authority into one port.
    # So URL naming `450:29` reached port 45029.
    let
      found = "http://127.0.0.1:450:29/page-by-split-port"
      moved = "http://127.0.0.1/a".redirect(Reply(status: 302, location: found))
    check not found.isURL  # case as found: was `true`, and client reached port 45029
    check not found.isEndpoint  # case as found: was `true`, so bearer could go there
    check moved.isNone  # case as found: redirect was followed there
    var count = 0
    for (user_part, is_user) in USERS_AUTHORITY:
      for (host, is_host) in HOSTS_AUTHORITY:
        for (port, is_port) in PORTS_AUTHORITY:
          let
            url = "https://" & user_part & host & port & "/page"
            expected = is_user and is_host and is_port
            named = url & ": "
          inc count
          check named & $url.isURL == named & $expected  # domain: RFC 3986 3.2
          check named & $url.isEndpoint == named & $expected  # domain: endpoint split same way
          check named & $"http://127.0.0.1/a".redirect(Reply(status: 302, location: url)).isSome ==
              named & $expected  # domain: redirect target split same way
    check count == COUNT_AUTHORITIES  # each user part, host and port with each other


  test "shaped URL is port faulty where `isURL` refuses its port alone, user part and host split":
    for (text, is_shaped, is_faulty) in TEXTS_SHAPED:
      let named = text & ": "
      check named & $text.isShapedURL == named & $is_shaped  # one token, http or https, `//`, host
      check named & $text.isPortFaulty == named & $is_faulty  # port alone fails, text shaped
    var (count, count_shaped) = (0, 0)
    for (user_part, is_user) in USERS_AUTHORITY:
      for (host, is_host) in HOSTS_AUTHORITY:
        for (port, is_port) in PORTS_AUTHORITY:
          let
            url = "https://" & user_part & host & port & "/page"
            named = url & ": "
          inc count
          check named & $(url.isURL and not url.isShapedURL) ==
              named & "false"  # domain: URL `isURL` takes is shaped
          if not url.isShapedURL:
            check named & $url.isPortFaulty == named & "false"  # domain: unshaped, never faulty
            continue
          inc count_shaped
          check named & $url.isPortFaulty ==
              named & $(is_user and is_host and not is_port)  # domain: RFC 3986 3.2, port alone
    check count == COUNT_AUTHORITIES  # each user part, host and port with each other
    check count_shaped >= FLOOR_SHAPED  # guard leaves enough URLs `std/uri` reads host of


  test "loopback host is `localhost`, `127.0.0.0/8` or `::1`, in any case":
    for (host, expected) in [
      ("localhost", true),
      ("LocalHost", true),  # case folded
      ("127.0.0.1", true),
      ("127.255.255.254", true),  # whole range of eight bits
      ("127.0.0.01", true),  # three digits or fewer each
      ("::1", true),
      ("[::1]", true),  # bracketed as URL writes it
      ("localhost.example.org", false),  # name under other domain
      ("127.0.0.1.example.org", false),
      ("128.0.0.1", false),
      ("0.0.0.0", false),
      ("10.0.0.1", false),
      ("127.0.0.256", false),  # part past 255
      ("127.0.0.0001", false),  # part of four digits
      ("127.0.0", false),  # three parts
      ("127.0.0.1.2", false),  # five parts
      ("127..0.1", false),  # empty part
      ("127.0.0.-1", false),
      ("::2", false),
      ("", false),
    ]:
      check host.isLoopback == expected  # `localhost`, `127.0.0.0/8` or `::1` alone


  test "endpoint is https, or http to loopback host":
    for (url, expected) in [
      ("https://api.anthropic.com/v1/messages", true),  # https to any host
      ("HTTPS://api.example.org/", true),
      ("http://127.0.0.1:8080/v1/messages", true),  # http to loopback
      ("http://localhost/v1", true),
      ("http://[::1]:9000/v1", true),
      ("http://127.9.9.9/v1", true),
      ("http://api.anthropic.com/v1/messages", false),  # http to other host: credential in clear
      ("http://localhost.example.org/", false),
      ("http://127.0.0.1.example.org/", false),
      ("http://10.0.0.1/", false),
      ("ftp://127.0.0.1/", false),  # no URL
      ("https://", false),
      ("https://example.org/a b", false),
      ("", false),
    ]:
      check url.isEndpoint == expected  # credential travels encrypted, or never leaves host


  test "proxy follows curl: https takes lowercase first, http takes `http_proxy` alone":
    let
      lower = ("https_proxy", "http://lower.example:3128")
      upper = ("HTTPS_PROXY", "http://upper.example:3128")
      plain = ("http_proxy", "http://plain.example:3128")
      shout = ("HTTP_PROXY", "http://shout.example:3128")
      (https, http) = ("https://api.example.org/v1", "http://api.example.org/v1")
      bypass = [("no_proxy", "other.org"), ("NO_PROXY", "example.org")]
    for (url, environment, expected) in [
      (https, @[lower], some(lower[1])),
      (https, @[upper], some(upper[1])),
      (https, @[lower, upper], some(lower[1])),  # lowercase first, as curl reads it
      (https, @[upper, lower], some(lower[1])),  # whatever order environment lists
      (https, @[("https_proxy", " "), upper], some(upper[1])),  # blank value reads as unset
      (https, @[plain, shout], none(string)),  # proxy of http never carries https
      (http, @[plain], some(plain[1])),
      (http, @[shout], none(string)),  # uppercase `HTTP_PROXY` unread, as curl leaves it
      (http, @[lower, upper], none(string)),  # proxy of https never carries http
      (https, @[("https_proxy", "lower.example:3128")], some(lower[1])),  # scheme added
      (https, @[("https_proxy", "socks5h://s.example:1080")], some("socks5h://s.example:1080")),
      (https, @[("https_proxy", " http://lower.example:3128 ")], some(lower[1])),  # trimmed
      ("HTTPS://api.example.org/", @[lower], some(lower[1])),  # scheme in capitals
      ("https://127.0.0.1:8443/v1", @[lower, upper], none(string)),  # loopback goes direct
      ("http://localhost:8080/v1", @[plain], none(string)),
      ("http://[::1]:8080/v1", @[plain], none(string)),
      (https, @[lower, ("no_proxy", "example.org")], none(string)),  # bypass list names host
      (https, @[lower, ("NO_PROXY", "example.org")], none(string)),
      (https, @[lower] & @bypass, some(lower[1])),  # lowercase list first, as curl reads it
      (https, @[lower, ("no_proxy", " "), ("NO_PROXY", "example.org")], none(string)),
      ("https://API.Example.ORG/", @[lower, ("no_proxy", ".example.org")], none(string)),
      (https, @[lower, ("no_proxy", "*")], none(string)),
      ("ftp://api.example.org/", @[lower, upper, plain], none(string)),  # no proxy for ftp
      (https, newSeq[(string, string)](), none(string)),  # environment names no proxy
    ]:
      check url.proxy(environment) == expected  # variable as curl picks it, bypass, then scheme


  test "proxy choice reads host without its one closing dot, as dial does and curl bypass does":
    # Regression, found in review of #779, 2026-11-04.
    # `https://localhost./v1` went through proxy, whose tunnel then named `localhost`, though
    #     loopback always goes direct.
    let
      proxied = ("https_proxy", "http://lower.example:3128")
      plain = ("http_proxy", "http://plain.example:3128")
      bypass = ("no_proxy", "example.org")
    check "https://localhost./v1".proxy(@[proxied]) ==
        none(string)  # case as found: was `some("http://lower.example:3128")`
    for scheme in ["https", "http"]:
      for host in ["localhost.", "LocalHost.", "127.0.0.1.", "api.example.org.", "example.org."]:
        let url = scheme & "://" & host & "/v1"
        check url & " " & $url.proxy(@[proxied, plain, bypass]) ==
            url & " none(string)"  # domain: loopback and bypass read host without dot
      for host in ["localhost..", "api.example.org..", "other.org."]:
        let url = scheme & "://" & host & "/v1"
        check url & " " & $url.proxy(@[proxied, plain, bypass]).isSome ==
            url & " true"  # domain: one dot alone dropped, and other host still proxied


  test "proxy value naming no port takes 1080, as curl assumes, whatever else value holds":
    # Regression, found in recheck of transport, 2026-10-29.
    # Header says proxy follows curl, which assumes port 1080 where value names none.
    # Yet client dialed 80 for such value.
    let found = "https://api.example.org/v1".proxy(@[("https_proxy", "proxy.example")])
    check found == some("http://proxy.example:1080")  # case as found: was `http://proxy.example`
    check found.isSome and found.get.parseUri.port == PORT_CURL  # case as found: client read ``
    var count = 0
    # One loop for each axis of value: opening, user part, host, port and closing.
    # Split would hide its shape (Article X.4).
    for opening in OPENINGS_VALUE:
      for user_part in USERS_VALUE:
        for host in HOSTS_VALUE:
          for port in PORTS_VALUE:
            for closing in CLOSINGS_VALUE:
              let
                value = opening & user_part & host & port & closing
                port_dialed = if port.len <= 1: PORT_CURL else: port[1 .. ^1]
                scheme = if opening.len > 0: opening else: "http://"
                expected = scheme & user_part & host & ":" & port_dialed & closing
                chosen = "https://api.example.org/v1".proxy(@[("https_proxy", value)])
                named = value & ": "
              inc count
              check named & $chosen == named & $some(expected)  # domain: curl manual, `--proxy`
              if chosen.isNone: continue
              check named & chosen.get.parseUri.port ==
                  named & port_dialed  # domain: port client dials, as it reads value
    check count == COUNT_VALUES  # each opening, user part, host, port and closing with each other


  test "proxy value takes port 1080 only where authority splits as RFC 3986 section 3.2 splits it":
    # Regression, found in recheck claim regressions-lib-4, 2026-10-29.
    # `proxy` read port as `parseUri` reads it, which takes every colon after unclosed `[` into
    #     host.
    # So it added port 1080 to authority naming port, or refused, and `send` then echoed `1080`.
    let
      unclosed = "https://api.example.org/v1".proxy(@[("https_proxy", "[fd00::1")])
      named = "https://api.example.org/v1".proxy(
          @[("https_proxy", "http://al[ice:secret@proxy:3128")])
    check unclosed == some("http://[fd00::1")  # case as found: was `http://[fd00::1:1080`
    check named == some("http://al[ice:secret@proxy:3128")  # case as found: port 1080 added
    check sendLoopback("http://example.org/page", "", proxy_url = unclosed).outcome ==
        problemProxyAuthority("[fd00::1")  # case as found: got `[fd00::1:1080`
    check sendLoopback("http://example.org/page", "", proxy_url = named).outcome ==
        problemProxyAuthority("proxy:3128")  # case as found: got `proxy:3128:1080`
    let cases = casesAuthority()
    check cases.len == COUNT_VALUES_SPLIT  # each authority, with scheme and without, each closing
    for (value, expected) in cases:
      let chosen = "https://api.example.org/v1".proxy(@[("https_proxy", value)])
      check value & ": " & $chosen ==
          value & ": " & $some(expected)  # domain: RFC 3986 3.2, then curl manual, `--proxy`


  test "bypass list names host by `*`, host itself or domain it ends in, case folded":
    for (host, list, expected) in [
      ("example.org", "*", true),  # every host
      ("example.org", "example.org", true),  # host itself
      ("api.example.org", "example.org", true),  # domain host ends in
      ("api.example.org", ".example.org", true),  # domain with leading dot
      ("example.org", ".example.org", true),  # leading dot names domain itself too
      ("api.example.org", "org", true),  # top level domain names every host under it
      ("API.Example.ORG", "example.org", true),  # host case folded
      ("api.example.org", "EXAMPLE.org", true),  # entry case folded
      ("api.example.org", " other.org , example.org ", true),  # entries trimmed, any position
      ("badexample.org", "example.org", false),  # domain ends only at dot
      ("example.org.evil", "example.org", false),
      ("example.org", "other.org", false),
      ("example.org", "", false),  # empty list
      ("example.org", ",, ,", false),  # empty entries
      ("example.org", ".", false),  # dot alone names nothing
      ("api.example.org", "*.example.org", false),  # `*` names every host only alone, as curl
      ("10.1.2.3", "10.0.0.0/8", false),  # cost: address range never matched
    ]:
      check host.isBypassed(list) == expected  # entry names host, domain or every host


  test "redirect resolves location as RFC 3986 section 5.4 resolves reference":
    for (reference, expected) in [
      ("g", "http://a/b/c/g"),
      ("./g", "http://a/b/c/g"),
      ("g/", "http://a/b/c/g/"),
      ("/g", "http://a/g"),
      ("//g", "http://g"),
      ("?y", "http://a/b/c/d;p?y"),
      ("g?y", "http://a/b/c/g?y"),
      ("#s", "http://a/b/c/d;p?q#s"),
      ("g#s", "http://a/b/c/g#s"),
      ("g?y#s", "http://a/b/c/g?y#s"),
      (";x", "http://a/b/c/;x"),
      ("g;x", "http://a/b/c/g;x"),
      ("g;x?y#s", "http://a/b/c/g;x?y#s"),
      (".", "http://a/b/c/"),  # case as found in review: was `http://a/b/c/.`
      ("./", "http://a/b/c/"),
      ("..", "http://a/b/"),  # case as found: was `http://a/b/c/..`
      ("../", "http://a/b/"),
      ("../g", "http://a/b/g"),
      ("../..", "http://a/"),  # case as found: was `http://a/b/..`
      ("../../", "http://a/"),
      ("../../g", "http://a/g"),  # last of normal examples, 5.4.1
      ("../../../g", "http://a/g"),  # first of abnormal examples, 5.4.2
      ("../../../../g", "http://a/g"),  # case as found: was `http://a/.g`
      ("/./g", "http://a/g"),
      ("/../g", "http://a/g"),
      ("g.", "http://a/b/c/g."),
      (".g", "http://a/b/c/.g"),
      ("g..", "http://a/b/c/g.."),
      ("..g", "http://a/b/c/..g"),
      ("./../g", "http://a/b/g"),
      ("./g/.", "http://a/b/c/g/"),  # case as found: was `http://a/b/c/g/.`
      ("g/./h", "http://a/b/c/g/h"),
      ("g/../h", "http://a/b/c/h"),
      ("g;x=1/./y", "http://a/b/c/g;x=1/y"),
      ("g;x=1/../y", "http://a/b/c/y"),
      ("g?y/./x", "http://a/b/c/g?y/./x"),
      ("g?y/../x", "http://a/b/c/g?y/../x"),
      ("g#s/./x", "http://a/b/c/g#s/./x"),
      ("g#s/../x", "http://a/b/c/g#s/../x"),
    ]:
      check URL_BASE.redirect(Reply(status: 302, location: reference)) ==
          some(expected)  # RFC 3986 5.4, base `http://a/b/c/d;p?q`


  test "redirect removes dot segments of any path, and resolves its own target to itself":
    # Regression, found in review.
    # `combine` of `std/uri` kept dot segments that end path, as `.` and `..`.
    # It gave `http://a/.g` for `../../../../g`.
    let references = referencesDotted()
    check references.len == COUNT_REFERENCES  # guard leaves every reference but `//` and empty
    for reference in references:
      let
        target = URL_BASE.redirect(Reply(status: 302, location: reference))
        named = reference & ": "
      check named & $target.isSome == named & "true"  # domain: path reference resolves
      if target.isNone: continue
      let segments = target.get.parseUri.path.split('/')
      check named & $segments.filterIt(it in [".", ".."]) == named & "@[]"  # domain: removed
      check named & $URL_BASE.redirect(Reply(status: 302, location: target.get)) ==
          named & $target  # domain: target resolves to itself
      if reference[0] notin {'/', '?', '#'}:
        check named & $URL_BASE.redirect(Reply(status: 302, location: "./" & reference)) ==
            named & $target  # domain: `./` before relative path names same place


  test "dot segments go as RFC 3986 section 5.2.4 removes them, from every path, as reference does":
    check removeDotSegments("/a/b/c/./../../g") == "/a/g"  # RFC 3986 5.2.4, first example
    check removeDotSegments("mid/content=5/../6") == "mid/6"  # RFC 3986 5.2.4, second example
    let paths = pathsEnumerated()
    check paths.len == COUNT_PATHS  # every path over `/`, `.` and `a` up to `BYTES_PATHS_MAX`
    for path in paths:
      check path & ": " & removeDotSegments(path) ==
          path & ": " & removeDotSegmentsReference(path)  # domain: RFC 3986 5.2.4, `A` to `E`
    randomize(0)
    let pool = poolPaths()
    for path in served(pool):
      check path & ": " & removeDotSegments(path) ==
          path & ": " & removeDotSegmentsReference(path)  # domain: RFC 3986 5.2.4, long paths


  test "redirect follows statuses of `STATUSES_REDIRECT` alone, and only to http or https":
    for status in 100..599:
      check "https://example.org/a".redirect(Reply(status: status, location: "/b")).isSome ==
          (status in STATUSES_REDIRECT)  # 301, 302, 303, 307 and 308, as client follows
    for (url, location, expected) in [
      ("https://example.org/a/b", "c", some("https://example.org/a/c")),  # relative path
      ("https://example.org/a/b", "/c", some("https://example.org/c")),  # absolute path
      ("https://example.org/a", "https://other.example/x", some("https://other.example/x")),
      ("https://example.org/a", "//other.example/x", some("https://other.example/x")),  # https
      ("http://example.org/a", "//other.example/x", some("http://other.example/x")),  # http
      ("http://example.org/a", "https://example.org/a", some("https://example.org/a")),  # rises
      ("https://example.org/a", " /c ", some("https://example.org/c")),  # location trimmed
      ("https://example.org/a", "http://example.org/a", none(string)),  # never falls to http
      ("https://example.org/a", "HTTP://example.org/a", none(string)),  # nor in capitals
      ("https://example.org/a", "ftp://example.org/file", none(string)),  # neither http nor https
      ("https://example.org/a", "javascript:alert(1)", none(string)),
      ("https://example.org/a", "mailto:someone@example.org", none(string)),
      ("https://example.org/a", "g:h", none(string)),  # RFC 3986 5.4.1, scheme `g`
      (URL_BASE, "http:g", none(string)),  # RFC 3986 5.4.2, strict: scheme kept, so no host
      ("https://example.org/a", "", none(string)),  # no location
    ]:
      for status in STATUSES_REDIRECT:
        check url.redirect(Reply(status: status, location: location)) ==
            expected  # target resolved, or none where it leaves http and https or falls


  test "redirect refuses target holding whitespace or control character, wherever it stands":
    # Regression: target kept space and line break, which `send` then wrote into request line.
    let base = "http://a.example/"
    check base.redirect(Reply(status: 302, location: "/b c")).isNone  # case as found in review
    check base.redirect(Reply(status: 302, location: "/a\n /b")).isNone  # case as found: folded
    for code in 0..255:
      let
        character = char(code)
        is_refused = character in Whitespace + CHARACTERS_CONTROL
      for (location, is_end) in [
        (character & "/c", true), ("/c" & character & "d", false), ("/c" & character, true),
      ]:
        let
          target = base.redirect(Reply(status: 302, location: location))
          is_trimmed = is_end and character in Whitespace
          named = location.escape & ": "
        check named & $target.isSome ==
            named & $(is_trimmed or not is_refused)  # domain: refused unless trimmed at end
        if target.isSome:
          check named & $target.get.find(Whitespace + CHARACTERS_CONTROL) ==
              named & "-1"  # domain: target holds none
      let moved = (base & "b" & character & "/").redirect(Reply(status: 302, location: "c"))
      check $code & ": " & $moved.isSome ==
          $code & ": " & $(not is_refused)  # domain: base holding one refused too


  test "redirect gives target with scheme lowercased, whatever case location or URL spells":
    # Regression, found in review: target kept `HTTPS` of location, which client read as no https.
    let
      location_found = "HTTPS://cdn.example/b"
      found = "https://public.example/a".redirect(Reply(status: 302, location: location_found))
    check found ==
        some("https://cdn.example/b")  # case as found: review finding security-2, 2026-10-29
    for spelled in spellingsCase("http") & spellingsCase("https"):
      let
        (lowered, named) = (spelled.toLowerAscii, spelled & ": ")
        location = spelled & "://cdn.example/b"
        moved = "http://public.example/a".redirect(Reply(status: 302, location: location))
        kept = (spelled & "://public.example/a").redirect(Reply(status: 302, location: "/b"))
      check named & $moved ==
          named & $some(lowered & "://cdn.example/b")  # domain: RFC 3986 6.2.2.1, location's
      check named & $kept ==
          named & $some(lowered & "://public.example/b")  # domain: RFC 3986 6.2.2.1, URL's


  test "credential is read trimmed, and refused naming variable and fault, never value":
    for (value, service, expected) in [
      ("sk-ant-secret", Service.Claude, "sk-ant-secret"),
      (" \tsk-ant-secret\r\n", Service.Claude, "sk-ant-secret"),  # whitespace at ends trimmed
      ("sk-or-secret", Service.OpenRouter, "sk-or-secret"),
      ("plain-secret", Service.Chat, "plain-secret"),
      ("plain-secret", Service.Claude, "plain-secret"),  # no opening is no other service's
    ]:
      let read = readCredential(NAME_CREDENTIAL, value, service)
      check read.is_read  # visible ASCII, issued by no other service
      if not read.is_read: continue
      check string(read.credential) == expected and read.name == NAME_CREDENTIAL  # trimmed
    let
      byte_at = "Credential should hold visible ASCII alone; got byte `"
      named = "` for `" & NAME_CREDENTIAL & "`."
    for (value, service, expected) in [
      ("", Service.Claude, "Credential should be set; got `" & named),
      (" \r\n\t", Service.Claude, "Credential should be set; got `" & named),  # blank is unset
      ("sk-ant-sec\rret", Service.Claude, byte_at & "13` at `10" & named),  # would split header
      ("sk-ant-sec\nret", Service.Claude, byte_at & "10` at `10" & named),
      ("sk-ant-sec ret", Service.Claude, byte_at & "32` at `10" & named),
      ("sk-ant-sec\x80ret", Service.Claude, byte_at & "128` at `10" & named),
      ("sk-or-secret", Service.Claude, "Credential should be issued by service `claude`; " &
          "got opening `sk-or-" & named),  # key of OpenRouter never goes to Anthropic
      ("sk-ant-secret", Service.OpenRouter, "Credential should be issued by service " &
          "`openrouter`; got opening `sk-ant-" & named),
      ("sk-ant-secret", Service.Chat, "Credential should be issued by service `chat`; " &
          "got opening `sk-ant-" & named),
      ("sk-or-secret", Service.Chat, "Credential should be issued by service `chat`; " &
          "got opening `sk-or-" & named),
    ]:
      let read = readCredential(NAME_CREDENTIAL, value, service)
      check not read.is_read  # refused
      if read.is_read: continue
      check read.problem == expected  # names variable, and byte, position or opening
      check value.strip.len == 0 or value.strip notin read.problem  # never value


  test "byte outside visible ASCII is refused where it stands, and whitespace at ends trimmed":
    for service in Service:
      let opening = LUT_OPENING_BY_SERVICE[service]
      for code in 0..255:
        let character = char(code)
        for (value, at) in [
          ($character & opening & "secret", 0),
          (opening & "sec" & character & "ret", opening.len + 3),
          (opening & "secret" & character, opening.len + 6),
        ]:
          let
            read = readCredential(NAME_CREDENTIAL, value, service)
            is_trimmed = character in Whitespace and (at == 0 or at == value.high)
          check read.is_read == (character in {'!'..'~'} or is_trimmed)  # visible ASCII alone
          if read.is_read:
            check string(read.credential) == value.strip  # kept whole, or trimmed at ends
            continue
          check read.problem == "Credential should hold visible ASCII alone; got byte `" &
              $code & "` at `" & $at & "` for `" & NAME_CREDENTIAL & "`."  # byte and position


  test "problem names variable, and no byte of value, under every service":
    randomize(0)
    let pool = poolValues()
    var (count_read, count_refused) = (0, 0)
    for value in served(pool):
      for service in Service:
        let read = readCredential(NAME_CREDENTIAL, value, service)
        if read.is_read:
          inc count_read
          check string(read.credential) == value.strip  # value trimmed, nothing else changed
          continue
        inc count_refused
        check read.problem.allIt(it notin SYMBOLS_SECRET)  # no byte of secret leaks
        check read.problem.endsWith("` for `" & NAME_CREDENTIAL & "`.")  # names variable last
    check count_read >= FLOOR_READ  # guard leaves enough values read
    check count_refused >= FLOOR_REFUSED  # guard leaves enough values refused


  test "credential renders nowhere: `$`, echo and concatenation refuse to compile":
    let read = readCredential(NAME_CREDENTIAL, "sk-ant-secret", Service.Claude)
    check read.is_read  # credential read
    check not compiles($read.credential)  # `$` poisoned (Article IV.1)
    check not compiles(echo read.credential)  # nor printed, which renders through `$`
    check not compiles("Bearer " & read.credential)  # nor joined to text: `send` alone writes it



suite "Internal: Send":
  when defined(ssl):
    let authority = makeAuthority()


  test "request arrives as built, naming agent, identity and one bearer where credential is given":
    randomize(0)
    let
      listener = listenRaw()
      url = urlLoopback(int(listener.getLocalAddr[1]), "/v1/messages?beta=true")
      passage = TEXT_PASSAGE.toPassage
      bodies = poolBodies()
    var requests: seq[tuple[body: string, headers: seq[(string, string)], has_credential: bool]]
    for service in Service:
      var efforts = @[none(Effort)]
      for effort in Effort: efforts.add some(effort)
      for effort in efforts:
        let settings = Settings(
          service: service,
          endpoint: url,
          model: "model-for-suite",
          effort: effort,
        )
        for has_credential in [false, true]:
          requests.add (settings.toBody(passage), settings.toHeaders, has_credential)
    requests.add ("", newSeq[(string, string)](), false)  # page, as `suggester` fetches it
    for body in served(bodies):
      requests.add (body, @[("content-type", "text/plain")], requests.len mod 2 == 0)
    for request in requests:
      let
        reading = listener.readHead
        credential = if request.has_credential: CREDENTIAL_GIVEN else: none(Credential)
        sent = sendLoopback(url, request.body, request.headers, credential)
      check sent.is_replied and sent.reply == REPLY_RAW  # status, headers kept, body as served
      if not sent.is_replied: continue
      let
        head = waitFor reading
        method_request = if request.body.len > 0: "POST" else: "GET"
        bearers = if request.has_credential: @["Bearer " & CREDENTIAL_SUITE] else: @[]
      check head.lines[0] == method_request & " /v1/messages?beta=true HTTP/1.1"  # by body
      check head.body == request.body  # body byte for byte
      check head.values("content-length") ==
          (if request.body.len > 0: @[$request.body.len] else: @[])  # length of body; GET none
      check request.headers.allIt(head.values(it[0]) == @[it[1]])  # each header once, as given
      check head.values("authorization") == bearers  # one bearer where credential given, else none
      check head.values("accept-encoding") == @["identity"]  # no coding reader cannot read
      check head.values("user-agent") == @[USER_AGENT]  # agent of tool
      check USER_AGENT == "rictadni"  # new name alone (#946)
      check head.lines.countIt(CREDENTIAL_SUITE in it) == bearers.len  # credential nowhere else
    listener.close()


  test "credential replaces authorization caller names, and identity replaces its encoding":
    let
      listener = listenRaw()
      url = urlLoopback(int(listener.getLocalAddr[1]), "/v1/messages")
      decoys = @[
        ("Authorization", "Bearer decoy"), ("accept-encoding", "gzip"),
        ("content-type", "application/json"),
      ]
      reading = listener.readHead
      sent = sendLoopback(url, "{}", decoys, CREDENTIAL_GIVEN)
    check sent.is_replied  # answered
    if sent.is_replied:
      let head = waitFor reading
      check head.values("authorization") == @["Bearer " & CREDENTIAL_SUITE]  # one, credential's
      check head.values("accept-encoding") == @["identity"]  # one, identity
      check head.values("content-type") == @["application/json"]  # other header kept
    listener.close()


  test "agent of tool replaces agent caller names, in any spelling and any count":
    # Regression, found in review: caller header `User-Agent: decoy` replaced `USER_AGENT`.
    let
      listener = listenRaw()
      url = urlLoopback(int(listener.getLocalAddr[1]), "/page")
      reading_found = listener.readHead
      found = sendLoopback(url, "", @[("User-Agent", "decoy")])
    check found.is_replied  # answered
    if found.is_replied:
      let head = waitFor reading_found
      check head.values("user-agent") == @[USER_AGENT]  # case as found: was `decoy`
    for decoys in [
      @[("user-agent", "decoy")], @[("USER-AGENT", "decoy")], @[("uSeR-aGeNt", "decoy")],
      @[("User-Agent", "a"), ("user-agent", "b")],
    ]:
      for body in ["", "{}"]:
        let
          reading = listener.readHead
          sent = sendLoopback(url, body, decoys, CREDENTIAL_GIVEN)
          named = $decoys & " " & body & ": "
        check sent.is_replied  # answered
        if not sent.is_replied: continue
        let head = waitFor reading
        check named & $head.values("user-agent") ==
            named & $(@[USER_AGENT])  # domain: one agent, tool's own
    listener.close()


  test "redirect comes back unfollowed, and server at its location sees nothing":
    let (origin, target) = (startServer(), startServer())
    var count = 0
    for status in STATUSES_REDIRECT:
      for body in ["", "{\"a\":1}"]:
        for location in [urlLoopback(target.port, "/count"), "/count"]:
          origin.location = location
          let sent = sendLoopback(
            urlLoopback(origin.port, "/moved/" & $status),
            body,
            credential = CREDENTIAL_GIVEN,
          )
          inc count
          check sent.is_replied and sent.reply.status == status  # 3xx itself comes back
          check sent.is_replied and sent.reply.location == location  # location kept for `fetch`
    check origin.targets.len == count  # one request each, none followed back to origin
    check origin.count_connections == count  # each request on fresh connection
    check target.targets.len == 0  # server at location saw nothing, credential least of all
    let control = sendLoopback(urlLoopback(target.port, "/count"), "")
    check control.is_replied and target.targets == @["/count"]  # yet it listened all along
    stopServer(origin)
    stopServer(target)


  test "body keeps min(size, cap) bytes, cut exactly where size exceeds cap, by length or chunks":
    randomize(0)
    var bytes = newString(3 * BYTES_CAP)
    for character in bytes.mitems: character = char(rand(255))
    let server = startServer(bytes)
    for size in [0, 1, BYTES_CAP - 1, BYTES_CAP, BYTES_CAP + 1, 3 * BYTES_CAP]:
      for route in ["/sized/", "/chunked/"]:
        let sent = sendLoopback(urlLoopback(server.port, route & $size), "")
        check sent.is_replied and sent.reply.status == 200  # answered
        if not sent.is_replied: continue
        check sent.reply.body == bytes[0..<min(size, BYTES_CAP)]  # first bytes, up to cap
        check (route, size, sent.reply.is_cut) ==
            (route, size, size > BYTES_CAP)  # cut exactly where bytes stay unread
    stopServer(server)


  test "deadline completed by test while server holds request ends send with `deadline passed`":
    let
      server = startServer()
      deadline = newFuture[void]("deadline")
      sending = send(
        urlLoopback(server.port, "/held"),
        "{\"a\":1}",
        @[],
        CREDENTIAL_GIVEN,
        none(string),
        nil,
        BYTES_CAP,
        deadline,
      )
    waitFor server.held or sending
    check server.held.finished and not sending.finished  # server holds request; send awaits reply
    deadline.complete()  # test ends wait itself, so no clock is read
    poll()  # run callbacks completed deadline queued
    check sending.finished  # send ended once deadline completed, awaiting no byte
    check server.targets == @["/held"]  # request reached server
    if sending.finished:
      let sent = sending.read
      check not sent.is_replied and sent.problem == "deadline passed"  # named, never reply
    stopServer(server)


  test "deadline shared with other waiters ends each send, and wakes each other waiter":
    # Regression, found in review.
    # `or` in `send` cleared callbacks put on deadline before it.
    # So of two sends sharing one deadline, first never ended.
    let found = sendSharing(2)
    check found.is_held  # case as found: two requests held
    check found.problems == @["deadline passed", "deadline passed"]  # case as found: both end
    for count in 1..3:
      let shared = sendSharing(count)
      check shared.is_held  # each request held until deadline
      check shared.problems == newSeqWith(count, "deadline passed")  # domain: each send ends
      check shared.count_called == 2  # domain: callbacks before and after sends both ran
      check shared.is_awaited  # domain: coroutine awaiting deadline ended


  test "deadline finished before send sends nothing, whether completed or failed":
    # Regression, found in review.
    # `send` gave `deadline passed`, yet its request went out later on same loop.
    # It went out since closing client still connecting closes nothing.
    let
      server = startServer()
      deadline_early = newFuture[void]("deadline")
    deadline_early.complete()
    let early = waitFor send(
      urlLoopback(server.port, "/early"),
      "",
      @[],
      none(Credential),
      none(string),
      nil,
      BYTES_CAP,
      deadline_early,
    )
    check not early.is_replied and early.problem == "deadline passed"  # case as found
    for is_failed in [false, true]:
      for (body, credential) in [("", none(Credential)), ("{}", CREDENTIAL_GIVEN)]:
        let deadline = newFuture[void]("deadline")
        if is_failed: deadline.fail(newException(IOError, "deadline failed"))
        else: deadline.complete()
        let sent = waitFor send(
          urlLoopback(server.port, "/early"),
          body,
          @[],
          credential,
          none(string),
          nil,
          BYTES_CAP,
          deadline,
        )
        check not sent.is_replied and sent.problem == "deadline passed"  # domain: named
    let control = sendLoopback(urlLoopback(server.port, "/control"), "")
    check control.is_replied and server.targets == @["/control"]  # domain: nothing went out
    check server.count_connections == 1  # domain: no connection but control's
    stopServer(server)


  test "request goes through proxy given, in absolute form, and target sees nothing":
    let
      (proxy_server, target) = (startServer(), startServer())
      sent = sendLoopback(
        urlLoopback(target.port, "/count"),
        "",
        proxy_url = some(urlLoopback(proxy_server.port, "")),
      )
    check sent.is_replied and sent.reply.status == 204  # proxy answered
    check proxy_server.targets == @[urlLoopback(target.port, "/count")]  # whole URL, as proxy reads
    check target.targets.len == 0  # no request went direct
    stopServer(proxy_server)
    stopServer(target)


  test "proxy whose scheme is other than `http`, in any case, is refused before client exists":
    # Regression, found in review.
    # Http URL through `https://` proxy made client open TLS to proxy on nil context.
    # So program ended with `SIGSEGV`.
    #   Refused scheme meets listener closing each connection unread.
    #   So scheme let through ends red, never waiting on answer no server of http gives to SOCKS
    #       greeting.
    let
      server = startServer()
      closing = listenRaw()
      counting = closing.closeEach
      port_closing = int(closing.getLocalAddr[1])
      found = sendLoopback(
        "http://example.org/page",
        "",
        proxy_url = some("https://127.0.0.1:" & $server.port),
      )
    check found.outcome ==
        problemProxy("https")  # case as found: review finding logic-2, 2026-10-29
    check spellingsCase("http").len == COUNT_SPELLINGS_PLAIN  # every spelling of `http`
    check spellingsCase("https").len == COUNT_SPELLINGS_SECURED  # every spelling of `https`
    for scheme in spellingsCase("http") & spellingsCase("https") & @["socks5", "socks5h"]:
      let
        proxy_taken = some(scheme & "://127.0.0.1:" & $server.port)
        proxy_refused = some(scheme & "://127.0.0.1:" & $port_closing)
        named = scheme & ": "
      if scheme.toLowerAscii == "http":
        let sent = sendLoopback("http://example.org/page", "", proxy_url = proxy_taken)
        check named & sent.outcome == named & "replied"  # domain: RFC 3986 3.1, scheme in any case
        continue
      for url in ["http://example.org/page", "https://example.org/page"]:
        let
          sent = sendLoopback(url, "{}", credential = CREDENTIAL_GIVEN, proxy_url = proxy_refused)
          named_url = named & url & ": "
        check named_url & sent.outcome ==
            named_url & problemProxy(scheme)  # domain: no proxy but `http`, scheme named
    closing.close()  # every connection came before last send ended, so count ends with it
    check (waitFor counting) == 0  # domain: refused scheme opened no connection
    check server.targets ==
        newSeqWith(COUNT_SPELLINGS_PLAIN, "http://example.org/page")  # domain: refused sent nothing
    check server.count_connections == COUNT_SPELLINGS_PLAIN  # domain: no connection but accepted
    stopServer(server)


  test "proxy port past 65535 is refused naming it, and port it would wrap onto hears nothing":
    # Regression, found in review.
    # Client reads port of proxy modulo 65536, as it reads port of URL.
    # So proxy named at `P + 65536` was reached at `P`.
    let
      server = startServer()
      wrapped = $(server.port + 65_536)
      found = sendLoopback(
        "http://example.org/page",
        "",
        proxy_url = some("http://127.0.0.1:" & wrapped),
      )
    check found.outcome ==
        problemProxyPort(wrapped)  # case as found: review finding logic-8, 2026-10-29
    check server.targets.len == 0  # case as found: was reached at port it wraps onto
    for port in [
      "0", "65536", $(server.port + 2 * 65_536),
      align($server.port, 6, '0'), align($server.port, 7, '0'),  # zeros lead past five digits
    ]:
      let sent = sendLoopback(
        "http://example.org/page",
        "",
        proxy_url = some("http://127.0.0.1:" & port),
      )
      check port & ": " & sent.outcome ==
          port & ": " & problemProxyPort(port)  # domain: RFC 6335 6, each wraps onto 0 or `P`
    let
      (user, password) = USERS_PROXY[0]
      control = sendLoopback(
        "http://example.org/page",
        "",
        proxy_url = some("http://" & user & ":" & password & "@127.0.0.1:" & $server.port),
      )
    check control.outcome == "replied"  # port as system chose it taken, user part beside it
    check server.targets == @["http://example.org/page"]  # domain: refused proxy reached nothing
    check server.count_connections == 1  # domain: no connection but control's
    stopServer(server)


  test "proxy authority whose colons `std/uri` joins into one port is refused, reaching nothing":
    # Regression, found in recheck of review fixes.
    # Check of proxy read port `std/uri` joins from digits after each colon.
    # So proxy named `127.0.0.1:41:234` was reached at port `41234`.
    let
      server = startServer()
      splits = splitsPort($server.port)
      found = sendLoopback(
        "http://example.org/page",
        "",
        proxy_url = some("http://127.0.0.1:" & splits[0]),
      )
    check found.outcome == problemProxyAuthority("127.0.0.1:" & splits[0])  # case as found
    check splits.len == ($server.port).len - 1 + (($server.port).len - 1) *
        (($server.port).len - 2) div 2  # domain: C(n-1, 1) + C(n-1, 2) placings of colons
    for split in splits:
      for (user, password) in USERS_PROXY:
        let
          hosted = "127.0.0.1:" & split
          sent = sendLoopback(
            "http://example.org/page",
            "",
            proxy_url = some("http://" & user & ":" & password & "@" & hosted),
          )
        check hosted & ": " & sent.outcome ==
            hosted & ": " & problemProxyAuthority(hosted)  # RFC 3986 3.2.3: port after one colon
    let control = sendLoopback(
      "http://example.org/page",
      "",
      proxy_url = some("http://127.0.0.1:" & $server.port),
    )
    check control.outcome == "replied"  # port as written taken, so server listened all along
    check server.targets == @["http://example.org/page"]  # domain: joined port reached nothing
    check server.count_connections == 1  # domain: no connection but control's
    stopServer(server)


  test "proxy port joined past its bounds is refused naming it as RFC 3986 section 3.2 splits it":
    # Regression, found in recheck claim completeness-6, 2026-10-29.
    # Problem named port `std/uri` joins from digits after each colon, which proxy never holds.
    when not defined(ssl): skip()  # Article IX.9: proxy taken meets pin, which needs `-d:ssl`
    else:
      check sendProxied("http://127.0.0.1:99999:1").outcome ==
          problemProxyPort("99999:1")  # case as found: got `999991`
      check sendProxied("http://127.0.0.1:1:2:3:4:5:6").outcome ==
          problemProxyPort("1:2:3:4:5:6")  # case as found: got `123456`
      check sendProxied("http://127.0.0.1:80a:1").outcome ==
          problemProxyPort("80a:1")  # case as found: got `80a1`
      check sendProxied("http://2001:db8::1:8080").outcome ==
          problemProxyPort("db8::1:8080")  # case as found: got `db818080`, IPv6 unbracketed
      let cases = casesJoined()
      check cases.len == COUNT_JOINED  # each split of each port with each host and user part
      for (url, problem) in cases:
        let
          sent = sendProxied(url)
          named = url & ": "
        check named & sent.outcome == named & problem  # domain: RFC 3986 3.2, port as it splits
        check named & $sent.outcome.anyIt(it in SYMBOLS_USER) ==
            named & "false"  # domain: no byte of user part


  test "proxy port of one to five digits from 1 to 65535, or none, is taken, and no other":
    when not defined(ssl): skip()  # Article IX.9: proxy taken meets pin, which needs `-d:ssl`
    else:
      for (port, is_taken) in PORTS_PROXY:
        let
          sent = sendProxied("http://127.0.0.1:" & port)
          expected = if is_taken: PROBLEM_CONTEXT else: problemProxyPort(port)
          named = port & ": "
        check named & sent.outcome == named & expected  # RFC 6335 6: port of 16 bits, 0 reserved
      randomize(0)
      let pool = poolPorts()
      for port in served(pool):
        let
          is_taken = port.len <= 5 and port.parseInt in 1..65_535
          sent = sendProxied("http://127.0.0.1:" & port)
          expected = if is_taken: PROBLEM_CONTEXT else: problemProxyPort(port)
          named = port & ": "
        check named & sent.outcome == named & expected  # domain: RFC 6335 6
      check authority.problem == ""  # `openssl` made root and leaves
      let tunnelled = authority.sendSecured(Leaf.Both, "localhost", should_tunnel = true)
      check tunnelled.sent.outcome == "replied"  # proxy taken still tunnels
      check tunnelled.connect.filterIt(it.startsWith("CONNECT ")) ==
          @["CONNECT localhost:" & $tunnelled.port & " HTTP/1.1"]  # RFC 9110 9.3.6, tunnel


  test "proxy refusal names host, scheme, port or user part, first failing, never its user part":
    when not defined(ssl): skip()  # Article IX.9: proxy taken meets pin, which needs `-d:ssl`
    else:
      let found = sendProxied("alice:secret@127.0.0.1:3128")
      check found.outcome ==
          PROBLEM_PROXY_HOST  # case as found fixing review finding logic-8, 2026-10-29
      check "alice" notin found.outcome and
          "secret" notin found.outcome  # case as found: `alice`, user as curl reads it, echoed
      let cases = casesProxy()
      check cases.len == COUNT_PROXIES  # each opening, host, port and user part with each other
      for (url, problem) in cases:
        let
          sent = sendProxied(url)
          named = url & ": "
        check named & sent.outcome == named & problem  # domain: host, scheme, port, user part
        check named & $sent.outcome.anyIt(it in SYMBOLS_USER) ==
            named & "false"  # domain: no byte of user part, as curl reads `user:password@host`


  test "proxy whose user part runs past `/`, `?` or `#` is refused, echoing no byte of it":
    # Regression, found in recheck claim regressions-lib-2, 2026-10-29.
    # Authority ends at first `/`, `?` or `#`.
    # So bytes of password stood where host and port stand, and problems echoed them.
    # `http://alice:hunter2#x@proxy.example:3128` gave port problem `hunter2`.
    when not defined(ssl): skip()  # Article IX.9: proxy taken meets pin, which needs `-d:ssl`
    else:
      let asked = "https://api.example.test/v1/messages".proxy(
          @[("HTTPS_PROXY", "alice:s3cr3t?x@proxy.example:3128")])
      check sendProxied("http://alice:hunter2#x@proxy.example:3128").outcome ==
          PROBLEM_PROXY_SPILLED  # case as found: got `hunter2`
      check asked.isSome and sendProxied(asked.get).outcome ==
          PROBLEM_PROXY_SPILLED  # case as found: got `s3cr3t`, value as curl reads it
      check sendProxied("http://alice:pa/ss@proxy:3128").outcome ==
          PROBLEM_PROXY_SPILLED  # case as found: got `pa`
      check sendProxied("http://alice:1234:5/x@proxy:3128").outcome ==
          PROBLEM_PROXY_SPILLED  # case as found: authority problem got `alice:1234:5`
      check sendProxied("http://alice:1234/x@proxy.example:3128").outcome ==
          PROBLEM_PROXY_SPILLED  # case as found in recheck: taken, client dialing `alice` at 1234
      let cases = casesSpilled()
      check cases.len == COUNT_SPILLED  # each opening, user, password and host with each other
      for (url, problem) in cases:
        let
          sent = sendProxied(url)
          named = url & ": "
        check named & sent.outcome == named & problem  # domain: host, scheme, then spill
        check named & $sent.outcome.anyIt(it in SYMBOLS_USER) ==
            named & "false"  # domain: no byte of user part, whichever byte ends authority


  test "proxy holding user or password is refused for https URL, so login never enters tunnel":
    # Regression, found in recheck claim regressions-app-7, 2026-10-29.
    # Client of `std/httpclient` writes `Proxy-Authorization` on each request it builds.
    # So request inside tunnel took proxy login to service and page.
    when not defined(ssl): skip()  # Article IX.9: TLS needs `-d:ssl`, which stub gives
    else:
      check authority.problem == ""  # `openssl` made root and leaves
      let found = authority.sendSecured(
        Leaf.Both,
        "localhost",
        should_tunnel = true,
        user_part = "alice:proxy-s3cret@",
      )
      check $found.head.values("proxy-authorization") ==
          "@[]"  # case as found: server read `Basic YWxpY2U6cHJveHktczNjcmV0`, proxy login
      check found.sent.outcome == problemProxyUser("127.0.0.1")  # case as found: refused
      check found.connect.len == 0  # case as found: proxy read nothing
      check "alice" notin found.sent.outcome and
          "proxy-s3cret" notin found.sent.outcome  # case as found: no byte of login
      var count = 0
      for (user_part, user, password) in LOGINS_PROXY:
        let is_login = user.len > 0 or password.len > 0
        for scheme in spellingsCase("https") & spellingsCase("http"):
          let
            secured = authority.sendSecured(
              Leaf.Both,
              "localhost",
              should_tunnel = true,
              scheme = scheme,
              user_part = user_part,
            )
            is_secured = scheme.toLowerAscii == "https"
            proxied = Head(lines: secured.connect)
            named = scheme & " " & user_part & ": "
          inc count
          check named & $secured.head.values("proxy-authorization") ==
              named & "@[]"  # domain: server never reads login of proxy
          check named & $secured.sent.outcome.anyIt(it in SYMBOLS_USER) ==
              named & "false"  # domain: no byte of user part
          if is_secured and is_login:
            check named & secured.sent.outcome ==
                named & problemProxyUser("127.0.0.1")  # domain: refused before client exists
            check named & $secured.connect.len == named & "0"  # domain: proxy read nothing
            continue
          check named & secured.sent.outcome == named & "replied"  # domain: rest taken
          if is_secured:
            check named & $proxied.values("proxy-authorization") ==
                named & "@[]"  # domain: no login, so none at proxy either
            continue
          let logins = if user.len > 0: @["Basic " & encode(user & ":" & password)] else: @[]
          check named & $proxied.values("proxy-authorization") ==
              named & $logins  # domain: http keeps login, which proxy itself reads
      check count == COUNT_LOGINS  # each user part with each spelling of `http` and `https`


  test "https URL in any case opens tunnel through proxy, so proxy never sees credential":
    # Regression, found in review.
    # Client compares scheme with case.
    # So `HTTPS://` endpoint sent whole request, bearer included, to proxy in clear.
    when not defined(ssl): skip()  # Article IX.9: TLS needs `-d:ssl`, which stub gives
    else:
      check authority.problem == ""  # `openssl` made root and leaves
      let
        proxy = listenRaw()
        proxy_url = some(urlLoopback(int(proxy.getLocalAddr[1]), ""))
        reading = proxy.readHeads
        urls = @["HTTPS://api.example.test/v1/messages"] &
            spellingsCase("https").mapIt(it & "://api.example.test/v1/messages")
      for url in urls:
        discard waitFor send(
          url,
          "{}",
          @[],
          CREDENTIAL_GIVEN,
          proxy_url,
          authority.client,
          BYTES_CAP,
          newFuture[void]("deadline"),
        )
      proxy.close()
      let heads = waitFor reading
      check heads.len == COUNT_SPELLINGS_SECURED + 1  # one connection to proxy each
      for (url, head) in zip(urls, heads):
        let
          first = if head.lines.len > 0: head.lines[0] else: ""
          named = url & ": "
        check named & first ==
            named & "CONNECT api.example.test:443 HTTP/1.1"  # case as found, then domain: RFC 9110
        check named & $head.values("authorization") ==
            named & "@[]"  # case as found, then domain: credential never to proxy


  test "http URL in any case is served, direct, in origin form":
    let server = startServer()
    for spelled in spellingsCase("http"):
      let sent = sendLoopback(spelled & "://127.0.0.1:" & $server.port & "/count", "")
      check spelled & ": " & sent.outcome == spelled & ": replied"  # RFC 3986 3.1, any case
    check server.targets ==
        newSeqWith(COUNT_SPELLINGS_PLAIN, "/count")  # RFC 9112 3.2.1, origin form each time
    stopServer(server)


  test "closed port gives problem of one line, holding no credential":
    let
      refusing = bindRefusing()
      sent = sendLoopback(
        urlLoopback(int(refusing.getLocalAddr[1]), "/v1/messages"),
        "{\"a\":1}",
        credential = CREDENTIAL_GIVEN,
      )
    check not sent.is_replied  # no reply
    if not sent.is_replied:
      check sent.problem.len > 0 and '\n' notin sent.problem  # first line of error alone
      check CREDENTIAL_SUITE notin sent.problem  # credential never in problem
    refusing.close()


  test "folded header comes back on one line, and exchange of reply reads back as sent":
    # Regression, found in review.
    # Folded `content-type` and status `099` gave reply whose exchange `readExchange` refused.
    # So replay refused file record mode wrote.
    let
      listener = listenRaw()
      url = urlLoopback(int(listener.getLocalAddr[1]), "/odd")
      reading_odd = listener.readHead(ANSWER_ODD)
      odd = sendLoopback(url, "")
    discard waitFor reading_odd
    check odd.is_replied and odd.reply == REPLY_ODD  # case as found: one line, status 99
    if odd.is_replied:
      let
        exchange = Exchange(label: "recorded", request: "GET " & url, reply: odd.reply)
        recorded = exchange.toBytes.readExchange
      check recorded.is_read and recorded.exchange == exchange  # case as found: reads back
    for fold in FOLDS:
      for count in 1..3:
        let
          value = "a" & ("\r\n" & fold & "b").repeat(count)
          answer = "HTTP/1.1 200 OK\r\ncontent-type: " & value & "\r\ncontent-encoding: " &
              value & "\r\nlocation: " & value & "\r\ncontent-length: 0\r\n\r\n"
          reading = listener.readHead(answer)
          sent = sendLoopback(url, "")
          unfolded = "a" & " b".repeat(count)
          named = fold.escape & " " & $count & ": "
        discard waitFor reading
        check sent.is_replied  # answered
        if not sent.is_replied: continue
        check named & sent.reply.content_type == named & unfolded  # domain: each fold one space
        check named & sent.reply.content_encoding == named & unfolded  # domain: every header
        check named & sent.reply.location == named & unfolded  # domain: location too
    listener.close()


  test "URL holding whitespace or control character is refused naming byte, and nothing goes out":
    # Regression: line break in URL let `AssertionDefect` of client out of `send`; folded
    #   location of redirect led there.
    let found = sendLoopback("http://127.0.0.1:9/a\nb", "")  # case as found in review
    check not found.is_replied and found.problem == problemURL(10, 20)  # case as found: refused
    let
      listener = listenRaw()
      url_moved = urlLoopback(int(listener.getLocalAddr[1]), "/moved")
      reading = listener.readHead(ANSWER_FOLDED)
      moved = sendLoopback(url_moved, "")
    discard waitFor reading
    check moved.is_replied and moved.reply.status == 302  # case as found: folded answer read
    check moved.is_replied and url_moved.redirect(moved.reply).isNone  # case as found: refused
    listener.close()
    let
      server = startServer()
      url = urlLoopback(server.port, "/count")
    for code in 0..255:
      let character = char(code)
      if character notin Whitespace + CHARACTERS_CONTROL: continue
      for (text, at) in [
        (character & url, 0), (url & character & "x", url.len), (url & character, url.len),
      ]:
        let sent = sendLoopback(text, "{}", credential = CREDENTIAL_GIVEN)
        check not sent.is_replied and sent.problem == problemURL(code, at)  # domain: byte named
    check server.targets.len == 0 and server.count_connections == 0  # domain: nothing went out
    let control = sendLoopback(url, "")
    check control.is_replied and server.targets == @["/count"]  # yet it listened all along
    stopServer(server)


  test "TLS refuses leaf naming other host before request leaves, directly and through tunnel":
    # Regression, found in review.
    # Client sets host for SNI alone, so leaf naming `wrong.example` alone received bearer at
    #     `https://localhost:P/v1/messages`.
    # So did proxy ending tunnel for `api.example.test` with that leaf.
    when not defined(ssl): skip()  # Article IX.9: TLS needs `-d:ssl`, which stub gives
    else:
      check authority.problem == ""  # `openssl` made root and leaves
      if authority.problem.len == 0:
        for (host, should_tunnel) in [("localhost", false), ("api.example.test", true)]:
          let found = authority.sendSecured(Leaf.Wrong, host, should_tunnel = should_tunnel)
          check PROBLEM_VERIFY in
              found.sent.outcome  # case as found: review finding security-1, 2026-10-29
          check found.head.lines.len == 0  # case as found: server read no byte, credential least
        check casesSecured().len == COUNT_SECURED  # every ordered pair of cases, in each way
        for (leaf, host, should_tunnel) in casesSecured():
          let
            secured = authority.sendSecured(leaf, host, should_tunnel = should_tunnel)
            is_named = host in LUT_HOSTS_BY_LEAF[leaf]
            named = $leaf & " " & host & (if should_tunnel: " tunnelled: " else: ": ")
          check named & $secured.sent.is_replied ==
              named & $is_named  # domain: RFC 9110 4.3.4, leaf names host, whatever send before
          if is_named:
            check named & $secured.head.values("authorization") ==
                named & $(@["Bearer " & CREDENTIAL_SUITE])  # domain: bearer reaches host named
          else:
            check named & $(PROBLEM_VERIFY in secured.sent.outcome) ==
                named & "true"  # domain: refused by check of certificate, never otherwise
            check named & $secured.head.lines.len ==
                named & "0"  # domain: server read no byte of request
          if not should_tunnel: continue
          let target = host & ":" & $secured.port
          check named & $secured.connect.filterIt(it.startsWith("CONNECT ")) ==
              named & $(@["CONNECT " & target & " HTTP/1.1"])  # domain: RFC 9110 9.3.6, tunnel
          check named & $secured.connect.anyIt(CREDENTIAL_SUITE in it) ==
              named & "false"  # domain: proxy never sees credential


  test "host opening with dot is refused before any connection, as OpenSSL reads any subdomain":
    # Regression, found in recheck claim regressions-app-2, 2026-10-29.
    # OpenSSL reads pinned name opening with `.` as any subdomain of rest.
    # So leaf naming `api.example.test` alone received bearer at `https://.example.test`, through
    #     proxy that routes such name.
    when not defined(ssl): skip()  # Article IX.9: TLS needs `-d:ssl`, which stub gives
    else:
      check authority.problem == ""  # `openssl` made root and leaves
      let found = authority.sendSecured(Leaf.Wrong, ".example", should_tunnel = true)
      check found.sent.outcome ==
          problemHost(".example")  # case as found, in shape of suite: was `replied`
      check found.head.lines.len == 0  # case as found: leaf naming `wrong.example` read bearer
      check found.connect.len == 0  # case as found: tunnel opened for `.example`
      var count = 0
      for host in HOSTS_DOTTED:
        for leaf in Leaf:
          for should_tunnel in [false, true]:
            let
              secured = authority.sendSecured(leaf, host, should_tunnel = should_tunnel)
              named = $leaf & " " & host & (if should_tunnel: " tunnelled: " else: ": ")
            inc count
            check named & secured.sent.outcome ==
                named & problemHost(host)  # domain: refused, whatever leaf names
            check named & $secured.head.lines.len == named & "0"  # domain: server read no byte
            check named & $secured.connect.len == named & "0"  # domain: proxy read nothing
      check count == COUNT_DOTTED  # each host opening with dot, each leaf, each way


  test "name closing with dot pins without that dot, as certificate names host without it":
    # Regression, found in recheck claim regressions-app-3, 2026-10-29.
    # Pin kept dot closing absolute name.
    # So OpenSSL refused leaf naming same host without it, which curl takes.
    # Regression, found in check of #786, 2026-11-03.
    # Under Nim 2.4.0, client checked certificate against `localhost.` and refused it.
    # It gave `SSL Certificate check failed.` in place of `replied`.
    #   Law drives tunnel, whose `CONNECT` names host client dials: without that dot, as pin
    #     holds it.
    when not defined(ssl): skip()  # Article IX.9: TLS needs `-d:ssl`, which stub gives
    else:
      check authority.problem == ""  # `openssl` made root and leaves
      let found = authority.sendSecured(Leaf.Name, "localhost.", should_tunnel = true)
      check found.sent.outcome == "replied"  # case as found: was `certificate verify failed`
      check found.head.values("authorization") ==
          @["Bearer " & CREDENTIAL_SUITE]  # case as found: bearer reaches host leaf names
      var count = 0
      for (host, pinned) in HOSTS_CLOSED:
        for leaf in Leaf:
          let
            secured = authority.sendSecured(leaf, host, should_tunnel = true)
            is_named = pinned in LUT_HOSTS_BY_LEAF[leaf]
            named = $leaf & " " & host & ": "
          inc count
          check named & $secured.sent.is_replied ==
              named & $is_named  # domain: RFC 5280 4.2.1.6, name of certificate closes no dot
          if is_named:
            check named & $secured.head.values("authorization") ==
                named & $(@["Bearer " & CREDENTIAL_SUITE])  # domain: bearer reaches host named
          else:
            check named & $(PROBLEM_VERIFY in secured.sent.outcome) ==
                named & "true"  # domain: refused by check of certificate, never otherwise
            check named & $secured.head.lines.len ==
                named & "0"  # domain: server read no byte of request
          let target = host[0 ..< ^1] & ":" & $secured.port
          check named & $secured.connect.filterIt(it.startsWith("CONNECT ")) ==
              named & $(@["CONNECT " & target & " HTTP/1.1"])  # domain: tunnel drops one dot
      for leaf in Leaf:  # Direct: dial resolves `localhost`, as hosts file names it
        let
          secured = authority.sendSecured(leaf, "localhost.")
          is_named = "localhost" in LUT_HOSTS_BY_LEAF[leaf]
          named = $leaf & " localhost. directly: "
        inc count
        check named & $secured.sent.is_replied ==
            named & $is_named  # domain: dial drops one dot, as tunnel does
        if is_named:
          check named & $secured.head.values("host") ==
              named & $(@["localhost:" & $secured.port])  # domain: `Host` drops it too
      let plain = authority.sendSecured(Leaf.Name, "localhost.", should_tunnel = true,
          scheme = "http")
      check plain.connect.len > 0 and plain.connect[0] == "POST http://localhost.:" &
          $plain.port & "/v1/messages HTTP/1.1"  # domain: http URL keeps host as written
      check count == COUNT_CLOSED  # each name closing with dot, each leaf, each way


  test "address closing with dot is refused before any byte leaves, as client dials address":
    # Regression, found in review of #779, 2026-11-04.
    # Pin read `127.0.0.1.` as name, but client dialled address `127.0.0.1`.
    # So leaf `Address` naming it was refused with `certificate verify failed`.
    # Leaf naming `DNS:127.0.0.1` alone passed Nim 2.2.12.
    when not defined(ssl): skip()  # Article IX.9: TLS needs `-d:ssl`, which stub gives
    else:
      check authority.problem == ""  # `openssl` made root and leaves
      let found = authority.sendSecured(Leaf.Address, "127.0.0.1.")
      check found.sent.outcome ==
          problemHost("127.0.0.1.")  # case as found: was `certificate verify failed`
      var count = 0
      for leaf in Leaf:
        for should_tunnel in [false, true]:
          let
            secured = authority.sendSecured(leaf, "127.0.0.1.", should_tunnel = should_tunnel)
            named = $leaf & (if should_tunnel: " tunnelled: " else: ": ")
          inc count
          check named & secured.sent.outcome ==
              named & problemHost("127.0.0.1.")  # domain: refused, whatever leaf names
          check named & $secured.head.lines.len == named & "0"  # domain: server read no byte
          check named & $secured.connect.len == named & "0"  # domain: proxy read nothing
      check count == COUNT_ADDRESS_CLOSED  # each leaf, each way


  test "https URL with no context, or with host TLS cannot pin, is refused, and nothing goes out":
    # Regression, found while fixing review finding security-1, 2026-10-29.
    # Https URL with no context made client wrap socket on nil context.
    # So program ended with `SIGSEGV` in `wrapSocket`.
    when not defined(ssl): skip()  # Article IX.9: TLS needs `-d:ssl`, which stub gives
    else:
      check authority.problem == ""  # `openssl` made root and leaves
      let
        listener = listenRaw()
        port = int(listener.getLocalAddr[1])
        reading = listener.readHeads
        found = sendLoopback(
          "https://127.0.0.1:" & $port & "/v1",
          "{}",
          credential = CREDENTIAL_GIVEN,
        )
      check found.outcome == PROBLEM_CONTEXT  # case as found: program ended with `SIGSEGV`
      for spelled in spellingsCase("https"):
        for host in HOSTS_SECURED:
          for proxy_url in [none(string), some(urlLoopback(port, ""))]:
            let
              url = spelled & "://" & host & ":" & $port & "/v1"
              sent = sendLoopback(url, "{}", credential = CREDENTIAL_GIVEN, proxy_url = proxy_url)
              named = url & " " & $proxy_url & ": "
            check named & sent.outcome ==
                named & PROBLEM_CONTEXT  # domain: pin needs context, scheme in any case
      for proxy_url in [none(string), some(urlLoopback(port, ""))]:
        let sent = waitFor send(
          "https:///v1/messages",
          "{}",
          @[],
          CREDENTIAL_GIVEN,
          proxy_url,
          authority.client,
          BYTES_CAP,
          newFuture[void]("deadline"),
        )
        check sent.outcome == problemHost("")  # empty pin checks no name, so tunnel would pass
      let control = sendLoopback(urlLoopback(port, "/control"), "")
      listener.close()  # every connection came before control ended, so heads end with it
      check control.is_replied  # listener answers
      check (waitFor reading).mapIt(if it.lines.len > 0: it.lines[0] else: "") ==
          @["GET /control HTTP/1.1"]  # control's alone reached listener


  test "each refusal of input `send` makes ends in value refused, in backticks, empty where none":
    # Regression, found in review.
    # Https URL with no context gave problem ending `got none.`, where Article IV.4 echoes value in
    #     backticks.
    # `readCredential` writes absent one that way.
    when not defined(ssl): skip()  # Article IX.9: TLS refusals need `-d:ssl`, which stub gives
    else:
      let found = sendLoopback("https://127.0.0.1:9/v1", "{}", credential = CREDENTIAL_GIVEN)
      check found.outcome ==
          PROBLEM_CONTEXT  # case as found: review of phase 1 against IV.4, 2026-10-29
      check found.outcome.isEchoing  # case as found: was `got none.`
      for (url, proxy_url) in [
        ("http://127.0.0.1:9/a b", none(string)),  # URL holding whitespace
        ("http://127.0.0.1:9/a", some("http://:3128")),  # proxy naming no host
        ("http://127.0.0.1:9/a", some("socks5h://127.0.0.1:1080")),  # proxy of other scheme
        ("http://127.0.0.1:9/a", some("http://127.0.0.1:70000")),  # proxy port past 65535
        ("https://127.0.0.1:9/a", some("http://alice:secret@127.0.0.1:3128")),  # login, https
        ("https://127.0.0.1:9/a", none(string)),  # https URL with no context
      ]:
        let sent = sendLoopback(url, "{}", credential = CREDENTIAL_GIVEN, proxy_url = proxy_url)
        check url & ": " & $sent.outcome.isEchoing == url & ": true"  # domain: IV.4, each kind
      let pinned = waitFor send(
        "https:///a",
        "{}",
        @[],
        CREDENTIAL_GIVEN,
        none(string),
        authority.client,
        BYTES_CAP,
        newFuture[void]("deadline"),
      )
      check pinned.outcome.isEchoing  # domain: IV.4, host TLS cannot pin, empty one

  when defined(ssl):
    removeDir(authority.directory)
