## Run `suggester`: read passage, ask service or exchange, print gismu checked against lists.
##   `nim r tools/build.nim suggester` compiles it to `binaries/suggester`, with TLS.
##   Steps are in `suggestions.nim` and transport in `exchanges.nim`.
##   This file wires them to environment, sockets, files and streams.
##
##   |---------------------------|--------------------------------------------------------|
##   | Usage                     | Effect                                                 |
##   |---------------------------|--------------------------------------------------------|
##   | suggester <text>...       | ask service for tags of text; print each gismu         |
##   | suggester <url>           | fetch page, then ask service for tags of its text      |
##   | suggester -               | read text of standard input, as text given goes        |
##   | --record:<directory>      | replay page of 2xx or 3xx, and service reply holding   |
##   |                           | answer model produced; send rest; write each reply     |
##   | --replay:<directory>      | read every exchange from files; send nothing           |
##   | --nif                     | print suggestions as NIF, each with gloss and          |
##   |                           | confidence, in place of list of gismu                  |
##   | --                        | end flags, so passage may open with `-`                |
##   | --serve[:<port>]          | serve tag page on loopback; each text posted runs this |
##   |                           | binary on it, under same mode, and page shows report   |
##   |---------------------------|--------------------------------------------------------|
##   Exit: 0 gismu printed, 1 none kept and each failure named, 2 usage, input or settings error.
##   Exit 1 too where standard output does not take each gismu, and report names error of system.
##   Exit 2 sends nothing.
##
##   Standard output gets each gismu kept, one to line, in order of answer.
##   So `tagger tag <name> $(suggester ...)`, unquoted, takes each as tag.
##   Gismu holds five letters, so no glob or space enters split.
##   Under `--nif` it gets one text of NIF instead (`nif.nim`), which program reads.
##   Either way it gets nothing where no gismu is kept.
##   Report goes to standard error.
##   Argument opening with `-`, but `-` alone, is flag before text and after it.
##   That holds unless `--` came first.
##   Flag usage does not take exits 2 before any setting, credential or socket.
##   So mistyped flag never goes out as passage of paid request.
##     Cost: text holding word opening with `-`, but `-` alone, needs `--` before it.
##   One argument shaped as http or https URL, one token naming host (`isShapedURL`), is page.
##   It is never text: one `isURL` refuses exits 2 naming URL, before any setting.
##   So mistyped port or host never goes out as passage of paid request.
##   Problem names port rule where port alone fails (`isPortFaulty`).
##   Else it names rule of authority, as RFC 3986 section 3.2 splits it.
##     Cost: such text goes as passage only through `-`.
##   Text given that reads as tag already asks no service, so it needs no credential.
##   It prints gismu of that tag, each once, cmavo left out.
##   Text given whose passage holds no visible character (`isBlank`) exits 2.
##   Blank is judged once passage is cut at `BYTES_PASSAGE_MAX`, as model reads it.
##   Page holding none gives no text likewise.
##     Cost: text is read into passage twice, once to test it and once to send it.
##     Cost: text of rarer default-ignorables alone, as U+180E, is not blank (`RANGES_BLANK`), so
##       it goes out.
##   `-` reads text from standard input, so it never stands on command line.
##   `ps` shows that line to every user.
##   It reads at most `BYTES_PAGE_MAX` bytes, as page, else exit 2.
##   Text read goes as text given: shortcut, passage, request; URL it holds is text, never fetched.
##     Cost: page is fetched only from argument, so its URL stands on command line.
##     Token of its query stands there too; URL given to `-` is tagged as text.
##   Service, endpoint, model, effort, workspace and credential come from environment on each run.
##   Service, model, effort and port of `--serve` come from file of settings else (`settings.nim`).
##     `RICTADNI_SETTINGS` names that file, else it is `rictadni/settings.nif` in folder of
##         configuration of user, as `~/.config`.
##     Exit 2 where one line of it cannot be read, so no run asks other model than person wrote.
##   Index path comes from environment for `tagger` too.
##   Credential exists only at run time, and rest must agree with it (Article II.2).
##   Credential is read from `RICTADNI_API_KEY`, then from usual name of service.
##   Report names variable, never value.
##   `ANTHROPIC_BASE_URL` is never read.
##   Each variable still reads under its name before project took name `rictadni`.
##   That name opens `LOJBAN_TAGGER_`, and is read where new name is empty, as D1 on #946 ruled.
##   Problem names variable read.
##   Usual name of service is read only where endpoint has host of default endpoint of service.
##     Host is compared without case.
##   So key exported for other tools never goes to other host.
##   Other host reads `RICTADNI_API_KEY` alone, as `chat` does.
##   `RICTADNI_WORKSPACE` names workspace `claude` sends as `anthropic-workspace-id`.
##   Key scoped to no workspace needs it on every request.
##   It is ID of `wrkspc_` and visible ASCII alone, at most `BYTES_WORKSPACE_MAX` bytes.
##   So no line break reaches header.
##   Other service refuses any value.
##   It stays out of stamp, so exchange replays under any workspace.
##   Second binary, not subcommand of `tagger`: `-d:ssl` loads libssl when program starts.
##   So every subcommand of `tagger` would need it; Architect chose second binary.
##     Cost: second build and binary to ship, and tags from service run two programs, as
##       `tagger tag <name> $(suggester ...)` composes them.
##   Page redirects are followed here, at most `COUNT_REDIRECTS_MAX`.
##   Proxy is chosen again for each hop.
##   Https never falls to http, and URL seen twice ends loop.
##   Service redirect is never followed, so credential stays with its endpoint.
##     Refusal of redirect names location or URL seen twice by scheme, host, port and path alone.
##     It does so by `dropSecrets`, as report names page URL.
##     So token in user part, query or fragment, which page may give, never reaches report.
##     Cost: token held in path is named.
##   Record mode makes its directory before it reads or sends.
##   So directory it cannot make refuses run with `Replay`, and nothing is paid for.
##   Exchange file it cannot write after reply is named in note, and gismu still print.
##   Cost: failed send leaves empty directory behind.
##   Record mode replays service reply holding answer model produced (`isAnswered`).
##   It never replays by status alone.
##   Tags, and failure of answer itself, replay, so no answer is paid twice.
##   Refusal, error by status or inside 2xx, and redirect go out again.
##   So does body cut, coded or holding no JSON object.
##     They go out again since OpenRouter answers 200 holding provider error.
##       It does not bill that error, and that error passes.
##     They go out again too since refusal names model to retry where fallback was skipped.
##     Cost: refusal service bills is paid again on each record run.
##     That is refusal in category `bio`, `frontier_llm` or `reasoning_extraction`.
##     Or it is refusal after partial output.
##     Cost: recorded reply is read twice, once to choose and once to report.
##   Exchange files hold passage, page and reply, so they stay private.
##   Record mode makes each directory it makes with mode `0700`.
##   It saves each exchange file whole with mode `0600`, or keeps what stood there (`saves.nim`).
##     Cost: no other user, group included, reads exchange file; sharing one takes copy or `chmod`.
##   Record and replay refuse directory every user may write, as `/tmp`, before any read or send.
##   They do so since other user could plant link where exchange file goes.
##     Path of exchange file joins directory and name as written.
##     Each parent made is directory cut at its last `/`, never normalized.
##     So kernel resolves what that check stats.
##     `joinPath` and `parentDir` drop `<link>/..` lexically instead.
##       Cost: path named keeps `.` and `..` as written.
##     Cost: owner of directory, and members of group that may write it, are trusted.
##   Exchange file is read only where it stands at its path itself.
##   Link there, as clone or archive keeps it, is refused before read, never followed.
##   So no file outside directory is read, nor its first line echoed.
##     Cost: exchange file kept as link on purpose is refused.
##   Exchange file past its request, cap of its body and `BYTES_FIELDS_MAX` is refused.
##   It is refused before it is read, and body past its cap once read.
##   So replay holds no more than send would.
##     Caps held by test of `test_suggester.nim`.
##     Test is "exchange past its caps is refused: file before it is read, and body past its cap".
##     Memory held by test there too.
##     Test is "exchange and input past their caps are refused unread, under cap of address space".
##     Record writes no file past those caps, naming it in note.
##     So no run writes file later run refuses.
##     Cost: reply whose head passes `BYTES_FIELDS_MAX`, less frame and keys of fields, goes
##         unrecorded.
##     So each record run sends it again.
##     Exchange file that stands but cannot be read is refused with `Replay`, never traceback.
##     Test of `test_suggester.nim` holds that where suite runs as user other than root.
##     Test is "exchange file that stands but cannot be read exits 1 with `Replay`, never
##         traceback".
##     Cost: exchange file past its caps, or unreadable, fails record run too, sending nothing.
##     That holds until it is removed by hand.
##   Request of service exchange is `POST` and endpoint, line break, then body.
##   Stamp names it, and exchange file keeps it.
##   `requestService` of `exchanges.nim` builds it, and `tools/examples.nim` builds by it too.
##   So exchange replays for its endpoint alone.
##   Request of page hop is `GET` and URL.
##   Credential stays out, so exchange replays under any credential.
##     Cost: endpoint is kept as written.
##     So same endpoint spelled otherwise, in case, by `:443` or closing dot, misses its exchange.
##     Record mode then pays again.
##   Refusal and note of exchange name path whose directory alone is made printable and cut.
##   Refusal names problem first, so long directory hides neither problem nor stamp.
##     Cost: path named is not whole where directory passes `RUNES_SHOWN` characters.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[asyncdispatch, asynchttpserver, net, options, os, osproc, sequtils, streams, strutils,
    times, uri]
from std/posix import ENOENT, ENOTDIR, mkdir

import ricysoho

import ../src/rictadni/[nif, suggestions]
import ./[exchanges, saves]
import ./settings except Settings  # `tailor` names table so; here it is what service asks with.


type  #  Define mode, command line, variable, and outcome of settings, fetch and exchange.
  Mode {.pure.} = enum  ## Define how run reaches each exchange.
    Live  ## Send every exchange; write nothing.
    Record
      ## Replay exchange of same request: page hop of 2xx or 3xx.
      ##   Or replay service reply holding answer model produced (`isAnswered`).
      ##   Send rest, and write each reply.
    Replay  ## Read every exchange from its file; send nothing, read no credential.

  Command = object  ## Define what arguments ask.
    mode: Mode  ## Tell how run reaches exchanges.
    directory: string  ## Hold directory of exchange files; empty for live run.
    argument: string  ## Hold text given, joined by one space, or URL; text of input once read.
    is_url: bool  ## Tell whether argument is one http or https URL, so page is fetched.
    is_input: bool  ## Tell whether argument is `-` alone, so text is read from standard input.
    as_nif: bool  ## Tell whether run prints suggestions as NIF, rather than each gismu alone.
    is_serving: bool  ## Tell whether run serves tag page, rather than reads text.
    port: Option[int]  ## Hold port `--serve` names; `none` where it names none.

  Commanded = object  ## Define outcome of reading arguments: command, or usage error.
    case is_read: bool  ## Tell whether arguments read as command usage takes.
    of true:
      command: Command  ## Hold command arguments ask.
    of false:
      problem: string
        ## Hold fault printed before usage, ending in offending value; empty where usage alone
        ##   tells it.

  Configured = object  ## Define outcome of reading settings from environment and from file.
    case is_valid: bool  ## Tell whether each variable and each line read is valid.
    of true:
      settings: Settings  ## Hold settings read, defaults applied.
    of false:
      problem: string
        ## Tell which variable is wrong, ending in its value for its name, or which lines of file.

  Exchanged = object  ## Define outcome of one exchange in any mode.
    case is_replied: bool  ## Tell whether reply came, sent or replayed.
    of true:
      reply: Reply  ## Reply sent or replayed.
      note: string
        ## Hold report line naming exchange file replayed, written or unwritten.
        ##   It names it at path refusal names; empty if live.
    of false:
      failure: Failure  ## Hold `Network` or `Replay`.
      detail: string
        ## Hold offending value, made printable; for `Replay`, problem, then path whose directory
        ##   alone is cut.

  Fetched = object  ## Define outcome of fetching page: passage, or failure; notes of each hop.
    notes: seq[string]  ## Hold report line of each hop replayed or written.
    case is_read: bool  ## Tell whether page gave passage.
    of true:
      passage: Passage  ## Hold passage final page gives.
    of false:
      failure: Failure  ## Hold `Network`, `Replay` or `Page`.
      detail: string  ## Hold offending value, made printable.

  Variable = object  ## Define one value read from environment, or from file of settings.
    name: string  ## Hold name value was read under, which problem names.
    value: string  ## Hold value read; empty where neither name nor file holds one.

const  #  Fix usage, flags, marks of page, environment names and bounds of run.
  USAGE = "Usage: suggester [--record:<directory>|--replay:<directory>] [--nif] [--] " &
      "<text>...|<url>|-\n" &
      "       suggester [--record:<directory>|--replay:<directory>] --serve[:<port>]\n"
    ## Hold text printed on usage error.
  RULE_AUTHORITY = "name host and port as RFC 3986 section 3.2 splits them"
    ## Hold rule problem of URL argument and of endpoint states where `isURL` refuses authority.
    ##   That is past its port alone, i.e. where `isPortFaulty` holds not.
    ##   Proxy problem of `send` in `exchanges.nim` words same rule.
  FLAG_RECORD = "--record:"  ## Hold prefix of flag naming directory record mode writes.
  FLAG_REPLAY = "--replay:"  ## Hold prefix of flag naming directory replay mode reads.
  FLAG_NIF = "--nif"  ## Hold flag that prints suggestions as NIF.
  FLAG_SERVE = "--serve"
    ## Hold flag serving tag page; `:<port>` after it names port, before that of file of settings.
  KEY_PAGE = "RICTADNI_PAGE"  ## Hold environment name of built page `--serve` serves.
  PATH_PAGE_DEFAULT = "build" / "page" / "tagger.html"
    ## Hold page `--serve` serves where `KEY_PAGE` is empty.
    ##   Page stands where subcommand `page` writes it, in project folder.
    ##   Sibling: `PATH_PAGE` of `tools/page.nim`, which app may not import (II.9).
  MARK_TEXT =
      "<textarea id=\"text\" name=\"text\" spellcheck=\"false\" placeholder=\" \"></textarea>"
    ## Hold empty field of text of page, which served page fills with text posted.
  MARK_MAIN = "</main>"  ## Mark end of main of page, before which served page puts report.
  KEY_SETTINGS = "RICTADNI_SETTINGS"  ## Hold environment name of path of file of settings.
  FILE_SETTINGS = "settings.nif"
    ## Hold name of file of settings, in folder of project under configuration of user.
  BYTES_SETTINGS_MAX = 65_536
    ## Bound file of settings; project cap, some hundred times example of `README.md`.
  KEY_SERVICE = "RICTADNI_SERVICE"  ## Hold environment name of service.
  KEY_ENDPOINT = "RICTADNI_ENDPOINT"  ## Hold environment name overriding endpoint.
  KEY_MODEL = "RICTADNI_MODEL"  ## Hold environment name overriding model.
  KEY_EFFORT = "RICTADNI_EFFORT"  ## Hold environment name of effort.
  KEY_WORKSPACE = "RICTADNI_WORKSPACE"  ## Hold environment name of workspace `claude` sends.
  OPENING_KEY = "RICTADNI_"  ## Hold opening of each environment name read.
  OPENING_KEY_OLD = "LOJBAN_TAGGER_"
    ## Hold opening read where name of `OPENING_KEY` is empty: opening before rename (#946).
  OPENING_WORKSPACE = "wrkspc_"  ## Hold opening of ID of workspace, as Anthropic issues it.
  BYTES_WORKSPACE_MAX = 128
    ## Bound bytes of ID of workspace read; project cap, past length of IDs Anthropic issues.
  KEY_CREDENTIAL = "RICTADNI_API_KEY"  ## Hold environment name read first for credential.
  LUT_KEY_CREDENTIAL_BY_SERVICE: array[Service, string] =
    ["ANTHROPIC_API_KEY", "OPENROUTER_API_KEY", ""]
    ## Hold environment name read second where first is unset; `chat` reads first alone.
  NAMES_PROXY = ["HTTPS_PROXY", "NO_PROXY", "http_proxy", "https_proxy", "no_proxy"]
    ## Hold environment names `proxy` reads; uppercase `HTTP_PROXY` stays unread, as curl leaves it.
  COUNT_REDIRECTS_MAX = 5
    ## Bound redirects page fetch follows, as many as client follows by default.
  MS_DEADLINE_PAGE = 30_000
    ## Hold milliseconds one page hop may take, whole.
    ##   Page of `BYTES_PAGE_MAX` still arrives over link of 1.2 Mbit/s, and person waits no longer.
  MS_DEADLINE_SERVICE = 600_000
    ## Hold milliseconds service request may take, whole; long answer without streaming needs it.
    ##   Ten minutes is default of client library of Anthropic, and docs ask streaming past it:
    ##     `https://platform.claude.com/docs/en/api/errors`, Long requests, read 2026-12-28.
  BYTES_FORM_MAX = BYTES_PAGE_MAX + 4_096
    ## Bound bytes of form page posts: as many as standard input takes, and 4 KiB for rest.
    ##   Browser writes most bytes that are no letter, digit or space as three.
    ##     So text of such bytes alone ends at 1.33 MiB; model reads first `BYTES_PASSAGE_MAX`.
  BYTES_FIELDS_MAX = 65_536
    ## Bound bytes exchange file holds past its request and cap of its body, i.e. 64 KiB.
    ##   Those bytes are frame, label, headers and keys of fields.
    ##   Headers take most, and this is four times 16 KiB of them that Node reads by default.
    ##   Larger file is refused before it is read.



#[ Arguments ]#

func readCommand(arguments: openArray[string]): Commanded =
  ## Read mode and text given, URL or `-` from arguments; usage error where usage is wrong.
  ##   Leading arguments opening with `-` are flags.
  ##   One is `--record:<directory>` or `--replay:<directory>`, directory nonempty.
  ##   `--nif` stands once, and never with `--serve`, whose page reads NIF of each run already.
  ##   Then comes `--`, which ends flags.
  ##   Any other flag is usage error, so mistyped flag never goes out as passage of paid request.
  ##   Without `--`, no argument of passage but `-` alone opens with `-`.
  ##   So flag after text, mistyped or not, is usage error too, never read as text.
  ##   Passage opens with `-` only where `-` is all of it.
  ##   Passage holding no visible character (`isBlank`) is usage error.
  ##   Blank is judged once passage is cut at `BYTES_PASSAGE_MAX` (`toPassage`), as model reads it.
  ##     It is usage error as page holding none gives no text.
  ##   So empty passage never goes out.
  ##   One argument shaped as URL (`isShapedURL`) that `isURL` refuses is usage error.
  ##   It is never passage, and names URL by scheme, host, port and path alone (`dropSecrets`).
  ##   So mistyped port or host never goes out as paid request.
  ##   Problem states `RULE_PORT` where port alone fails (`isPortFaulty`), else `RULE_AUTHORITY`.
  ##   `--serve` or `--serve:<port>`, port in `1..65535`, serves tag page and takes no text.
  ##   It takes none since page posts each.
  ##   Text after it is usage error, so no word goes out unasked.
  var
    command = Command(mode: Mode.Live)
    at = 0
    is_ended = false  # `--` read, so rest is text, whatever it holds.
  while at < arguments.len and arguments[at].startsWith('-') and arguments[at] != "-":
    let flag = arguments[at]
    inc at
    if flag == "--":
      is_ended = true
      break
    var is_taken = false
    if flag == FLAG_NIF and not command.as_nif:
      command.as_nif = true
      continue
    if not command.is_serving and (flag == FLAG_SERVE or flag.startsWith(FLAG_SERVE & ":")):
      command.is_serving = true
      if flag == FLAG_SERVE: continue
      let port = (try: flag[FLAG_SERVE.len+1 .. ^1].parseInt except ValueError: -1)
      if port notin 1..PORT_MAX:
        return Commanded(is_read: false, problem: "Port of `--serve` should be in 1..65535; got `" &
            flag.toPrintable(RUNES_SHOWN) & "`.")
      command.port = some(port)
      continue
    for (prefix, mode) in [(FLAG_RECORD, Mode.Record), (FLAG_REPLAY, Mode.Replay)]:
      if command.mode == Mode.Live and flag.startsWith(prefix) and flag.len > prefix.len:
        (command.mode, command.directory) = (mode, flag[prefix.len .. ^1])
        is_taken = true
    if not is_taken: return Commanded(is_read: false)
  let rest = @arguments[at .. ^1]
  if command.is_serving:
    if command.as_nif: return Commanded(is_read: false)
    if rest.len == 0 and not is_ended: return Commanded(is_read: true, command: command)
    return Commanded(is_read: false, problem: "`--serve` should take no text, since page posts " &
        "each; got `" & rest.join(" ").toPrintable(RUNES_SHOWN) & "`.")
  if rest.len == 0: return Commanded(is_read: false)
  if not is_ended and ((rest[0] == "-" and rest.len > 1) or
      rest.anyIt(it.len > 1 and it.startsWith('-'))):
    return Commanded(is_read: false)
  command.argument = rest.join(" ")
  if command.argument.toPassage.text.isBlank: return Commanded(is_read: false)
  if rest.len == 1 and rest[0].isShapedURL and not rest[0].isURL:
    let rule = if rest[0].isPortFaulty: RULE_PORT else: RULE_AUTHORITY
    return Commanded(is_read: false, problem: "URL should " & rule & "; got `" &
        rest[0].dropSecrets.toPrintable(RUNES_SHOWN) & "`.")
  command.is_url = rest.len == 1 and rest[0].isURL
  command.is_input = rest == @["-"]
  Commanded(is_read: true, command: command)


proc readInput(): Option[string] =
  ## Read text from standard input, at most `BYTES_PAGE_MAX` bytes, as page is read.
  ##   `none` where input holds more, so huge input never fills memory.
  ##   `IOError` where it cannot be read.
  ##   Memory held by test of `test_suggester.nim`.
  ##   Test is "exchange and input past their caps are refused unread, under cap of address space".
  ##   Cost: buffer of cap is allocated, whatever input holds.
  var text = newString(BYTES_PAGE_MAX + 1)
  text.setLen stdin.readBuffer(text[0].addr, text.len)
  if text.len > BYTES_PAGE_MAX: none(string) else: some(text)


func toKeyOld(name: string): string =
  ## Name environment held variable under before rename (#946): opening `OPENING_KEY_OLD`.
  OPENING_KEY_OLD & name[OPENING_KEY.len .. ^1]


proc readVariable(name: string): Variable =
  ## Read variable under name, else under its old name where name holds empty value (#946).
  let old = name.toKeyOld
  if getEnv(name).len == 0 and getEnv(old).len > 0: Variable(name: old, value: getEnv(old))
  else: Variable(name: name, value: getEnv(name))


proc folderUser(): string =
  ## Give folder that holds files of settings of user, by XDG Base Directory Specification 0.81.
  ##   Folder that is empty or relative counts as none there, and `~/.config` stands in for it.
  ##   So file of folder where run starts, which other person may have written, never counts.
  let named = getEnv("XDG_CONFIG_HOME")
  if named.isAbsolute: named else: getHomeDir() / ".config"


proc readFileKept(): tuple[path: string, kept: Kept] =
  ## Read file of settings: one that `KEY_SETTINGS` names, else that of user, which can be absent.
  ##   All else that stands at path is problem, since person who put it there expects its settings.
  ##     Pipe or device would keep run waiting, or give no end, so only file within cap is opened.
  let named = getEnv(KEY_SETTINGS)
  result.path = if named.len > 0: named else: folderUser() / "rictadni" / FILE_SETTINGS
  var is_read = false
  try:
    let about = result.path.getFileInfo
    if about.kind == pcFile and not about.isSpecial and about.size <= BYTES_SETTINGS_MAX:
      result.kept = result.path.readFile.readKept(result.path)
      is_read = true
  except OSError as error:
    let is_absent = error.errorCode in [int32(ENOENT), int32(ENOTDIR)]
    if named.len == 0 and is_absent and not result.path.symlinkExists: return
  except IOError: discard
  if not is_read:
    result.kept.problems = @["File of settings should be one file of at most " &
        $BYTES_SETTINGS_MAX & " bytes that you can read; got `" &
        result.path.toPrintable(RUNES_SHOWN) & "`."]


func readSettings(service, endpoint, model, effort, workspace: Variable): Configured =
  ## Read settings from values of environment and of file.
  ##   Empty value takes default of service, and each problem names variable read.
  ##   Endpoint refused names its fault: shape of URL where `isShapedURL` refuses it.
  ##     Fault is `RULE_PORT` where port alone fails `isURL` (`isPortFaulty`).
  ##     Else fault is `RULE_AUTHORITY`.
  ##     Fault is scheme, https or http to loopback host, only where URL is well formed.
  ##   Workspace is for `claude` alone: `OPENING_WORKSPACE`, then visible ASCII alone.
  ##   So no line break splits header.
  ##   It holds at most `BYTES_WORKSPACE_MAX` bytes; empty names none.

  func refuse(text, name: string): Configured =
    ## Build outcome refusing settings, naming variable.
    Configured(is_valid: false, problem: text & "; got `` for `" & name & "`.")

  let found = if service.value.len == 0: some(Service.Claude) else: service.value.readService
  if found.isNone:
    return Configured(is_valid: false, problem: "Service should be `claude`, `openrouter` or " &
        "`chat`; got `" & service.value.toPrintable(RUNES_SHOWN) & "` for `" & service.name & "`.")
  let
    chosen = found.get
    endpoint_used = if endpoint.value.len > 0: endpoint.value else: LUT_ENDPOINT_BY_SERVICE[chosen]
    model_used = if model.value.len > 0: model.value else: LUT_MODEL_BY_SERVICE[chosen]
  if endpoint_used.len == 0:
    return refuse("Endpoint should be named for service `" & $chosen & "`", endpoint.name)
  if not endpoint_used.isURL:
    let rule =
      if not endpoint_used.isShapedURL: "be http or https URL with host and no whitespace"
      elif endpoint_used.isPortFaulty: RULE_PORT
      else: RULE_AUTHORITY
    return Configured(is_valid: false, problem: "Endpoint should " & rule & "; got `" &
        endpoint_used.toPrintable(RUNES_SHOWN) & "` for `" & endpoint.name & "`.")
  if not endpoint_used.isEndpoint:
    return Configured(is_valid: false, problem: "Endpoint should be https, or http to " &
        "loopback host; got `" & endpoint_used.toPrintable(RUNES_SHOWN) & "` for `" &
        endpoint.name & "`.")
  if model_used.len == 0:
    return refuse("Model should be named for service `" & $chosen & "`", model.name)
  var effort_used = if chosen == Service.Chat: none(Effort) else: some(EFFORT_DEFAULT)
  if effort.value.len > 0:
    effort_used = effort.value.readEffort
    if effort_used.isNone:
      return Configured(is_valid: false, problem: "Effort should be `low`, `medium`, `high`, " &
          "`xhigh` or `max`; got `" & effort.value.toPrintable(RUNES_SHOWN) & "` for `" &
          effort.name & "`.")
  let shown = workspace.value.toPrintable(RUNES_SHOWN)
  if workspace.value.len > 0 and chosen != Service.Claude:
    return Configured(is_valid: false, problem: "Workspace should be named for service " &
        "`claude` alone; got `" & shown & "` for `" & workspace.name & "`.")
  if workspace.value.len > 0 and (not workspace.value.startsWith(OPENING_WORKSPACE) or
      workspace.value.len > BYTES_WORKSPACE_MAX or workspace.value.anyIt(it notin {'!'..'~'})):
    return Configured(is_valid: false, problem: "Workspace should open with `" &
        OPENING_WORKSPACE & "` and hold at most " & $BYTES_WORKSPACE_MAX & " bytes of " &
        "visible ASCII; got `" & shown & "` for `" & workspace.name & "`.")
  Configured(
    is_valid: true,
    settings: Settings(
      service: chosen,
      endpoint: endpoint_used,
      model: model_used,
      effort: effort_used,
      workspace: workspace.value,
    ),
  )



proc configure(path: string, kept: Kept): Configured =
  ## Read settings of run: from environment, then from file for each that no variable names.
  ##   Variable goes first, since it holds for run that person starts.
  ##   Endpoint and workspace come from environment alone, as credential does (`settings.nim`).
  ##   Model of file is that of service of file, so it stays out where variable names other one.
  if kept.problems.len > 0: return Configured(is_valid: false, problem: kept.problems.join("\n"))

  proc choose(key: string, setting: Action): Variable =
    ## Read variable of that name, else value of file.
    result = readVariable(key)
    if result.value.len == 0 and kept.values[setting].isSome:
      result = Variable(name: path & ": " & $setting, value: kept.values[setting].get)

  let
    service = KEY_SERVICE.choose(Action.Service)
    is_of_file = service.value in ["", kept.values[Action.Service].get($Service.Claude)]
  readSettings(
    service,
    readVariable(KEY_ENDPOINT),
    if is_of_file: KEY_MODEL.choose(Action.Model) else: readVariable(KEY_MODEL),
    KEY_EFFORT.choose(Action.Effort),
    readVariable(KEY_WORKSPACE),
  )



#[ Exchanges ]#

proc findCredential(settings: Settings): Credentialed =
  ## Read credential from first variable holding one: `RICTADNI_API_KEY`, then its old name (#946).
  ##   Then usual name of service, read only where endpoint has host of default endpoint of service.
  ##   Hosts are compared without case.
  ##   Other host reads first two alone, so key exported for other tools never goes there.
  ##   Problem says why.
  ##   Problem names new name and usual name alone, since old name is read for old setups only.
  let
    host = LUT_ENDPOINT_BY_SERVICE[settings.service].parseUri.hostname
    is_usual = host.len > 0 and settings.endpoint.parseUri.hostname.toLowerAscii == host
    names =
      if is_usual: @[KEY_CREDENTIAL, LUT_KEY_CREDENTIAL_BY_SERVICE[settings.service]]
      else: @[KEY_CREDENTIAL]
  for name in @[KEY_CREDENTIAL, KEY_CREDENTIAL.toKeyOld] & names[1 .. ^1]:
    if getEnv(name).strip.len > 0: return readCredential(name, getEnv(name), settings.service)
  let named = names.mapIt("`" & it & "`").join(" or ")
  if host.len > 0 and not is_usual:
    return Credentialed(is_read: false, problem: "Credential should be set in " & named &
        " alone, since host of endpoint is not `" & host & "`; got ``.")
  Credentialed(is_read: false, problem: "Credential should be set in " & named & "; got ``.")


func isReplayed(reply: Reply, service: Option[Service]): bool =
  ## Test record mode replays recorded reply: page hop of 2xx or 3xx.
  ##   Or reply of `service` holding answer model produced (`isAnswered`).
  ##   So refusal, error by status or inside 2xx, and redirect go out again.
  ##   So does body cut, coded or holding no JSON object.
  if service.isNone: return reply.status in 200..399
  service.get.isAnswered(reply)


proc isShared(directory: string): bool =
  ## Test every user may write directory, as `/tmp` lets them.
  ##   So other user could plant link where exchange file goes.
  ##   False where no directory stands at path.
  try:
    dirExists(directory) and fpOthersWrite in getFilePermissions(directory)
  except OSError:
    false


proc createDirectoryPrivate(directory: string) =
  ## Make directory, and each parent missing, with mode `0700`.
  ##   So no other user lists or reads exchange files; directory standing keeps its mode.
  ##   `OSError` where one cannot be made.
  ##   Parent is directory cut at its last `/`, never normalized as `parentDir` normalizes it.
  ##   So kernel resolves each parent as it resolves directory, `..` after link included.
  if directory.len == 0 or dirExists(directory): return
  let trimmed = directory.strip(leading = false, chars = {'/'})
  createDirectoryPrivate(trimmed[0..<max(trimmed.rfind('/'), 0)])
  if mkdir(cstring(directory), 0o700) == 0: return
  let error = osLastError()  # Before `dirExists`, whose failed `stat` would set its own.
  if not dirExists(directory): raiseOSError(error, directory)


proc exchange(
  request, url, body: string;
  headers: seq[(string, string)];
  credential: Option[Credential];
  service: Option[Service];
  bytes_max, ms_deadline: int;
  command: Command;
  context: var SslContext;
): Exchanged =
  ## Answer one exchange by mode: replay its file, or send, and write its file in record mode.
  ##   `service` names wire format of service exchange; `none` for page hop.
  ##   Record mode reads reply of service exchange before it replays it (`isReplayed`).
  ##   Record mode makes directory before reading or sending, mode `0700` where it makes it.
  ##   It refuses where it cannot.
  ##   Write failing after reply is named in note, and reply is kept.
  ##   So is reply whose file would pass caps below, which note names unwritten.
  ##   Directory every user may write is refused before any read or send.
  ##   Link or other than file at path of exchange is refused before it is read, never followed.
  ##   Exchange file past request, `bytes_max` and `BYTES_FIELDS_MAX` is refused before it is read.
  ##   Body past `bytes_max` is refused once read.
  ##   Exchange file that stands but cannot be read is refused, naming first line of error.
  ##   Where request has no file, same request under old session of OpenRouter is read.
  ##   So exchange recorded before rename replays (`requestsRead`, #946).
  ##   Write keeps request.
  ##   Refusal names problem in words of tool first, then path.
  ##   So long directory never hides either.
  ##   Outside text, directory and error, is made printable and cut alone.
  ##   Name holding stamp stays whole.
  ##   Note names path as refusal does.

  func refuse(detail: string): Exchanged =
    ## Build outcome refusing exchange; caller made each outside part of detail printable.
    Exchanged(is_replied: false, failure: Failure.Replay, detail: detail)

  proc toLine(error: ref Exception): string =
    ## Render first line of error, made printable and cut, as outside text.
    error.msg.splitLines[0].toPrintable(RUNES_SHOWN)

  func joinVerbatim(directory, name: string): string =
    ## Join directory and name with one `/` between them, `..` and `.` kept as written.
    ##   So kernel resolves directory `isShared` stats; `joinPath` drops `<link>/..` lexically.
    if directory.endsWith('/'): directory & name else: directory & "/" & name

  # Name exchange file of request, path shown of it, cut and made printable, and bound of its bytes.
  let
    name = request.stamp & ".exchange"
    path = command.directory.joinVerbatim(name)
    shown_directory = command.directory.toPrintable(RUNES_SHOWN)
    shown = shown_directory.joinVerbatim(name)
    bytes_file_max = request.len + bytes_max + BYTES_FIELDS_MAX

  # Make directory of record mode, private where made, then refuse directory every user writes.
  if command.mode == Mode.Record:
    try:
      createDirectoryPrivate(command.directory)
    except CatchableError as error:
      return refuse("unwritable: " & error.toLine & " at " & shown)
  if command.mode != Mode.Live and command.directory.isShared:
    return refuse("writable by every user at " & shown_directory)

  # Read exchange of request, else of same request under old session (`requestsRead`, #946).
  # Old one is read only where its file alone stands; record mode writes under request alone.
  var (request_read, path_read, shown_read) = (request, path, shown)
  if command.mode != Mode.Live and not fileExists(path):
    for held in request.requestsRead[1 .. ^1]:
      let name_held = held.stamp & ".exchange"
      if fileExists(command.directory.joinVerbatim(name_held)):
        (request_read, path_read, shown_read) = (held, command.directory.joinVerbatim(
            name_held), shown_directory.joinVerbatim(name_held))
        break
  let bytes_read_max = request_read.len + bytes_max + BYTES_FIELDS_MAX

  # Replay exchange of same request within its caps, as mode and `isReplayed` choose.
  if command.mode != Mode.Live and fileExists(path_read):
    var bytes = ""
    try:
      if getFileInfo(path_read, followSymlink = false).kind != pcFile:
        return refuse("link or other than file at " & shown_read)
      if getFileSize(path_read) > bytes_read_max:
        return refuse("larger than " & $bytes_read_max & " bytes at " & shown_read)
      bytes = readFile(path_read)
    except CatchableError as error:
      return refuse("unreadable: " & error.toLine & " at " & shown_read)
    let recorded = bytes.readExchange
    if not recorded.is_read:
      var problem = recorded.problem  # Words of reader, value it echoes made printable and cut.
      problem.removeSuffix('.')
      return refuse(problem & " at " & shown_read)
    if recorded.exchange.request != request_read:
      return refuse("other request at " & shown_read)
    if recorded.exchange.reply.body.len > bytes_max:
      return refuse("body over " & $bytes_max & " bytes at " & shown_read)
    if command.mode == Mode.Replay or recorded.exchange.reply.isReplayed(service):
      let label = recorded.exchange.label.toPrintable(RUNES_SHOWN)
      return Exchanged(is_replied: true, reply: recorded.exchange.reply,
          note: "Reply replayed from `" & shown_read & "`: " & label & ".")
  if command.mode == Mode.Replay: return refuse("missing at " & shown)

  # Send within deadline, through proxy environment names.
  when defined(ssl):
    if context.isNil and url.toLowerAscii.startsWith("https:"):
      try:
        context = newContext(verifyMode = CVerifyPeerUseEnvVars)
      except CatchableError as error:
        return Exchanged(is_replied: false, failure: Failure.Network,
            detail: error.msg.toPrintable(RUNES_SHOWN))
  let
    environment = NAMES_PROXY.mapIt((it, getEnv(it)))
    sent = waitFor send(url, body, headers, credential, url.proxy(environment), context,
        bytes_max, sleepAsync(ms_deadline))
  if not sent.is_replied:
    return Exchanged(is_replied: false, failure: Failure.Network,
        detail: sent.problem.toPrintable(RUNES_SHOWN))

  # Write reply in record mode, whole and for its writer alone, or keep what stood there.
  # File past caps replay reads is never written, so no run writes file later run refuses.
  var note = ""
  if command.mode == Mode.Record:
    let bytes = Exchange(
      label: "recorded " & now().utc.format("yyyy-MM-dd"),
      request: request,
      reply: sent.reply,
    ).toBytes
    if bytes.len > bytes_file_max:
      note = "Reply should be written to `" & shown & "`; got `larger than " & $bytes_file_max &
          " bytes`."
    else:
      try:
        saveFile(path, bytes, is_private = true)
        note = "Reply written to `" & shown & "`."
      except OSError as error:
        note = "Reply should be written to `" & shown & "`; got `" & error.toLine & "`."
  Exchanged(is_replied: true, reply: sent.reply, note: note)


proc fetch(url: string, command: Command, context: var SslContext): Fetched =
  ## Fetch page through `exchange`, following at most `COUNT_REDIRECTS_MAX` redirects.
  ##   Refuse loop and fall from https to http.
  ##   Refusal names location or URL seen twice by scheme, host, port and path alone.
  ##   It does so by `dropSecrets`, as report names page URL.
  var
    current = url
    seen = @[url]
    notes: seq[string]
  for hop in 0..COUNT_REDIRECTS_MAX:
    let exchanged = exchange("GET " & current, current, "", @[], none(Credential),
        none(Service), BYTES_PAGE_MAX, MS_DEADLINE_PAGE, command, context)
    if not exchanged.is_replied:
      return Fetched(notes: notes, is_read: false, failure: exchanged.failure,
          detail: exchanged.detail)
    if exchanged.note.len > 0: notes.add exchanged.note
    let target = current.redirect(exchanged.reply)
    if target.isNone:
      if exchanged.reply.status in STATUSES_REDIRECT:
        let location = exchanged.reply.location.dropSecrets
        return Fetched(notes: notes, is_read: false, failure: Failure.Page,
            detail: toPrintable("redirect to " & location, RUNES_SHOWN))
      let paged = current.readPage(exchanged.reply)
      if not paged.is_read:
        return Fetched(notes: notes, is_read: false, failure: Failure.Page, detail: paged.detail)
      return Fetched(notes: notes, is_read: true, passage: paged.passage)
    if target.get in seen:
      return Fetched(notes: notes, is_read: false, failure: Failure.Page,
          detail: toPrintable("redirect loop at " & target.get.dropSecrets, RUNES_SHOWN))
    seen.add target.get
    current = target.get
  Fetched(notes: notes, is_read: false, failure: Failure.Page,
      detail: "more than " & $COUNT_REDIRECTS_MAX & " redirects")



#[ Tag page ]#

func toPageServed(page, text, output, report: string; code: int): string =
  ## Fill page with text posted, in its field, and run of child, in hidden elements script shows.
  ##   Report goes in `served` with exit as `data-code`, and suggestions in `served-output`, as NIF
  ##     that child printed.
  page.replace(
    MARK_TEXT,
    MARK_TEXT.replace("></textarea>", ">" & text.escapeMarkup & "</textarea>")
  ).replace(
    MARK_MAIN,
    "<pre id=\"served\" hidden data-code=\"" & $code & "\">" & report.escapeMarkup &
    "</pre><pre id=\"served-output\" hidden>" & output.escapeMarkup & "</pre>" & MARK_MAIN
  )


proc runChild(command: Command, text: string): tuple[output, report: string, code: int] =
  ## Run this binary on text through standard input, under mode of command; its output, report
  ##   and exit. Child reads settings and credential as any run does, so page asks what command
  ##   line asks.
  var arguments: seq[string]
  case command.mode
  of Mode.Live: discard
  of Mode.Record: arguments.add FLAG_RECORD & command.directory
  of Mode.Replay: arguments.add FLAG_REPLAY & command.directory
  arguments.add [FLAG_NIF, "-"]
  let child = startProcess(getAppFilename(), args = arguments, options = {})
  child.inputStream.write text
  child.inputStream.close()
  result.output = child.outputStream.readAll
  result.report = child.errorStream.readAll
  result.code = child.waitForExit
  child.close()


proc answerPage(request: Request, page: string, port: int, command: Command) {.async.} =
  ## Answer one request: page at `/`, and text posted there run as child.
  ##   Refuse request whose host or origin is not this server.
  ##   So page of other site can spend no request.
  let
    hosts = ["127.0.0.1:" & $port, "localhost:" & $port]
    host = request.headers.getOrDefault("host")
    origin = request.headers.getOrDefault("origin")
    headers = newHttpHeaders(
      {"Content-Type": "text/html; charset=utf-8",
          "Content-Security-Policy": "frame-ancestors 'none'", "X-Frame-Options": "DENY"}
    )
      # Page of other site may not frame this one, so no click on it posts text unseen.
  if $host notin hosts:
    await request.respond(Http403, "Host should be `127.0.0.1:" & $port & "`.\n")
    return
  if request.url.path != "/":
    await request.respond(Http404, "")
    return
  if request.reqMethod == HttpGet:
    await request.respond(Http200, page, headers)
    return
  if request.reqMethod != HttpPost:
    await request.respond(Http405, "")
    return
  if ($origin).len > 0 and $origin notin hosts.mapIt("http://" & it):
    await request.respond(Http403, "Origin should be this server.\n")
    return
  var text = ""
  for (key, value) in request.body.decodeQuery:
    if key == "text": text = value
  let ran = command.runChild(text)
  await request.respond(Http200, page.toPageServed(text, ran.output, ran.report, ran.code), headers)


proc toProblemServed(
  command: Command, configured: Configured, found: Option[Credentialed]
): string =
  ## Name what stops each post from running, before server listens.
  ##   That is settings, credential where mode is not replay, or directory of replay.
  ##   Empty where none.
  if not configured.is_valid: return configured.problem
  if found.isSome and not found.get.is_read: return found.get.problem
  if command.mode == Mode.Replay and not command.directory.dirExists:
    return "Directory of `" & FLAG_REPLAY & "` should exist; got `" & command.directory & "`."
  ""


proc serve(command: Command): int =
  ## Serve tag page on loopback at port of command until stopped.
  ##   Exit 2 where page is absent or lacks field of text or main.
  ##   Exit 2 where settings, credential or directory of replay would refuse each post.
  ##   Exit 2 where port is taken.
  ##   So nothing listens that cannot run text posted.
  let
    path = (let named = getEnv(KEY_PAGE); if named.len > 0: named else: PATH_PAGE_DEFAULT)
    (path_kept, file_kept) = readFileKept()
    configured = path_kept.configure(file_kept)
  if not path.fileExists:
    stderr.writeLine "Page should be built at `" & path & "`, by `nim r tools/build.nim page` " &
        "in project folder, or named in `" & KEY_PAGE & "`; got none."
    return 2
  let page = readFile(path)
  if MARK_TEXT notin page or MARK_MAIN notin page:
    stderr.writeLine "Page should hold empty field of text and end of main; got `" & path & "`."
    return 2
  let
    found =
      if configured.is_valid and command.mode != Mode.Replay:
        some(configured.settings.findCredential)
      else: none(Credentialed)
    problem = command.toProblemServed(configured, found)
  if problem.len > 0:
    stderr.writeLine problem
    return 2
  let
    port = command.port.get(file_kept.values[Action.Port].get($PORT_SERVED_DEFAULT).parseInt)
    server = newAsyncHttpServer(maxBody = BYTES_FORM_MAX)
  try: server.listen(Port(port), "127.0.0.1")
  except OSError as error:
    stderr.writeLine "Port `" & $port & "` of loopback should be free; got `" &
        error.msg.splitLines[0].toPrintable(RUNES_SHOWN) & "`."
    return 2
  stderr.writeLine "Serving tag page at http://127.0.0.1:" & $port & "/ until stopped."

  proc answer(request: Request) {.async.} = await request.answerPage(page, port, command)
    ## Answer one request of page, as `answerPage` does.

  while true: waitFor server.acceptRequest(answer)



#[ Entry ]#

func toOutput(suggestions: openArray[Suggestion], as_nif: bool): string =
  ## Render what run prints: NIF of suggestions, or each gismu on its own line; nothing where none.
  if suggestions.len == 0: ""
  elif as_nif: suggestions.toNif
  else: suggestions.mapIt($it.gismu & "\n").join


proc main(): int =
  ## Read arguments and environment, build passage, ask service or exchange.
  ##   Print each gismu kept and report.
  let parsed = commandLineParams().readCommand
  if not parsed.is_read:
    if parsed.problem.len > 0: stderr.writeLine parsed.problem
    stderr.write USAGE
    return 2
  var command = parsed.command
  if command.is_serving: return command.serve

  # Read text of standard input, capped as page, before any setting; it goes as text given.
  if command.is_input:
    try:
      let text = readInput()
      if text.isNone:
        stderr.writeLine "Text on standard input should hold at most " & $BYTES_PAGE_MAX &
            " bytes; got more than `" & $BYTES_PAGE_MAX & "`."
        return 2
      command.argument = text.get
    except IOError as error:
      stderr.writeLine "Text on standard input should be readable; got `" &
          error.msg.splitLines[0].toPrintable(RUNES_SHOWN) & "`."
      return 2
    if command.argument.toPassage.text.isBlank:
      stderr.write USAGE
      return 2

  # Answer text given as tag at once, by its gismu; else read settings and credential, then ask
  #   service.
  if not command.is_url:
    let given = command.argument.readTagGiven
    if given.isSome and not given.get.is_kept:
      stderr.writeLine given.get.explain
      return 1
    if given.isSome:
      stderr.write toReportGiven(command.argument, given.get.tag)
      return if isPrinted([given.get].suggestions.toOutput(command.as_nif)): 0 else: 1
  let
    (path_kept, file_kept) = readFileKept()
    configured = path_kept.configure(file_kept)
  if not configured.is_valid:
    stderr.writeLine configured.problem
    return 2
  let settings = configured.settings
  var
    credential = none(Credential)
    notes: seq[string]
    context: SslContext = nil
    passage: Passage
  if command.mode != Mode.Replay:
    let found = settings.findCredential
    if not found.is_read:
      stderr.writeLine found.problem
      return 2
    credential = some(found.credential)
    notes.add "Credential read from `" & found.name & "`."
  if command.is_url:
    let fetched = fetch(command.argument, command, context)
    notes.add fetched.notes
    if not fetched.is_read:
      for note in notes: stderr.writeLine note
      stderr.writeLine Verdict(
        is_kept: false,
        failure: fetched.failure,
        detail: fetched.detail,
      ).explain
      return 1
    passage = fetched.passage
  else:
    passage = command.argument.toPassage
  let
    body = settings.toBody(passage)
    exchanged = exchange(settings.requestService(body), settings.endpoint, body,
        settings.toHeaders, credential, some(settings.service), BYTES_REPLY_MAX,
        MS_DEADLINE_SERVICE, command, context)
    answer =
      if exchanged.is_replied: settings.service.readReply(exchanged.reply)
      else:
        Answer(
          verdicts: @[
            Verdict(is_kept: false, failure: exchanged.failure, detail: exchanged.detail),
          ]
        )
    kept = answer.verdicts.suggestions
  if exchanged.is_replied and exchanged.note.len > 0: notes.add exchanged.note
  for note in notes: stderr.writeLine note
  stderr.write answer.toReport(passage, settings.model)
  if kept.toOutput(command.as_nif).isPrinted and kept.len > 0: 0 else: 1


when isMainModule:
  quit main()
