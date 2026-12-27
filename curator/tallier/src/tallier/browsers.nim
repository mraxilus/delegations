## Run script in page of Chromium, and count what each call of marked routine did there.
##   Marked routine stops page before and after its work (`probes.nim`).
##     Stopped page runs nothing, so counts read there hold that work alone.
##     Rejected: counts read between two commands, since frame of page can run between them.
##   Browser takes commands by pipe, as JSON that its protocol asks for.
##     So no server, no port and no package of Node stands between, and drive of any kind can call.
##   Counts come from engine and browser themselves, so script of page stands as it ships.
##     Engine says how often each stretch of script ran, and `words.nim` makes words of that.
##     Browser says how many nodes it made, and how often it worked out styles and layout.
##   Each count must read same in each fresh browser, so these are held still:
##     - clock, timers and frames of page, which probe moves by hand (`passTime`);
##     - animations of styles, which browser would else move by its own clock;
##     - number that `Math.random` starts from, language, zone of time, and size of window;
##     - tiers of engine that optimise, which put one routine into another (VII.11);
##     - garbage of calls before, which would else go while call runs, with nodes among it;
##     - layout that call leaves to do, which browser would else do in one count or in next.
##   Rejected: bytes that script asks for, by growth of heap.
##     Over 153 calls, 59 of them differed between two browsers, by 48 bytes and by 136 kB at most.
##   Cost: promise, message, observer, worker and frame inside page run outside any call.
##     So no count holds them.
##   Cost: call that leaves over `MEGABYTES_YOUNG` of garbage can lose nodes to collection.
##   Needs Linux, with `setpriv`: Chromium 159 was tried, whole and as headless shell.

{.experimental: "strictFuncs".}

import std/[deques, json, options, os, osproc, posix, strutils, tables, uri]

import ./[inspections, routines, words]


const  #  Fix flags of engine, names of page, and scripts of both sides.
  MEGABYTES_YOUNG = 512  ## Give engine room for garbage, so it collects none while call runs.
  FLAGS_ENGINE* = "--no-opt --no-maglev --no-sparkplug --random-seed=1 --expose-gc " &
      "--min-semi-space-size=" & $MEGABYTES_YOUNG & " --max-semi-space-size=" & $MEGABYTES_YOUNG
    ## Name flags of engine: interpreter alone, one start of random numbers, and collection by call.
  NAMES_STOP = ["tallierOpen", "tallierClose"]
    ## Name routines of `SCRIPT_CLOCK` that stop page before work and after it.
  MS_CLOSING = 10_000  ## Bound wait for answer of browser that ends.
  NAME_COPY = "nimCopy"  ## Name routine by which script of Nim copies value.
  SCRIPT_CLOCK = """
(() => {
  let now = 0, number = 0, depth = 0, frames = new Map();
  const start = 1.7e12, timers = new Map(), collect = globalThis.gc, Real = Date;
  const wait = (work, ms, every, given) => {
    timers.set(++number, { work, at: now + ms, every, given });
    return number;
  };
  const span = (ms) => Math.max(0, Number(ms) || 0);
  const forget = (which) => { timers.delete(which); };
  const Held = function (...given) {
    if (new.target === undefined) return new Real(start + now).toString();
    return Reflect.construct(Real, given.length > 0 ? given : [start + now], new.target);
  };
  Object.setPrototypeOf(Held, Real);
  Held.prototype = Real.prototype;
  Held.now = () => start + now;
  const layOut = () => { document.documentElement?.getBoundingClientRect(); };
  Object.assign(globalThis, {
    setTimeout: (work, ms, ...given) => wait(work, span(ms), 0, given),
    setInterval: (work, ms, ...given) => wait(work, span(ms), Math.max(1, span(ms)), given),
    clearTimeout: forget,
    clearInterval: forget,
    requestIdleCallback: (work) =>
      wait(work, 0, 0, [{ didTimeout: false, timeRemaining: () => 50 }]),
    cancelIdleCallback: forget,
    requestAnimationFrame: (work) => { frames.set(++number, work); return number; },
    cancelAnimationFrame: (which) => { frames.delete(which); },
    Date: Held,
    tallierOpen() {
      if (depth++ === 0) { collect(); layOut(); }
      debugger;
    },
    tallierClose() {
      if (--depth === 0) layOut();
      debugger;
    },
    tallierPass(ms) {
      const end = now + ms;
      for (;;) {
        let next = null;
        for (const [which, timer] of timers) {
          if (timer.at <= end && (next === null || timer.at < next[1].at)) next = [which, timer];
        }
        if (next === null) break;
        const [which, timer] = next;
        now = Math.max(now, timer.at);
        if (timer.every > 0) timer.at = now + timer.every; else timers.delete(which);
        timer.work(...timer.given);
      }
      now = end;
      const asked = frames;
      frames = new Map();
      for (const work of asked.values()) work(now);
    },
  });
  Performance.prototype.now = () => now;
})();
"""
    ## Hold script that runs before any other of page: clock that stands still, and both stops.
    ##   Page is laid out right before each count and right after its work.
    ##     So call pays for each layout that it causes, one that it leaves to browser among them.
    ##     Browser can draw while page is stopped, and would else count that one now or later.
  SCRIPT_BROWSER = """
folder=$1
trap 'kill -9 $!; rm -rf "$folder"; exit 1' TERM
shift
env --default-signal TZ=UTC "$@" 3<"$folder/commands" 4>"$folder/answers" \
  >"$folder/output" 2>&1 </dev/null &
wait $!
"""
    ## Hold script of shell that runs browser: its folder comes first, then command in full.
    ##   Shell takes `TERM` as inspection dies, also where it was killed, and then stops browser.
    ##     So does `SCRIPT_TRACE` of `inspections.nim`.
    ##   Folder takes name before `shift`, since first argument is binary of browser after it.
    ##   Browser stops before its folder goes, since it would write there again.

type  #  Define browser, what one call did in it, and talk with it.
  Host* = object  ## Define browser that counts, and page that it opens.
    chromium*: string  ## Locate binary of browser.
    page*: string  ## Locate built page, or give its address; empty one opens blank document.
    width* = 1280
    height* = 800
    arguments*: seq[string]  ## List arguments that browser takes beside its own.

  CallPage* = object  ## Define what one call of marked routine did.
    symbol*: string  ## Give name that compiler wrote.
    calls*: int  ## Count calls of functions of script, routine itself among them.
    words*: int  ## Count words of script that ran (`words.nim`).
    copies*: int  ## Count calls of copy of Nim.
    nodes*: int  ## Count nodes that browser made, elements and texts.
    styles*, layouts*: int  ## Count times that browser worked out styles, and layout.

  RunPage* = object  ## Define what one run of script in page told.
    engine*, browser*: string  ## Name engine with its flags, and browser with its window.
    calls*: seq[CallPage]
    failures*: seq[string]
      ## List what stopped script or page, as errors that nobody caught; counts end there.

  Metrics = tuple[nodes, styles, layouts: int]

  Client = object  ## Define talk with one browser.
    process: Process
    folder: string
    commands: File
    answers: cint
    held: string  ## Hold bytes that came past last whole message.
    number: int  ## Hold number of last command.
    session: string  ## Name talk with page, empty until it stands.
    events: Deque[JsonNode]  ## Hold events that came while answer was awaited.



#[ Messages ]#

proc receive(client: var Client): JsonNode =
  ## Take next message of browser; raise where it ended.
  var
    bytes {.noinit.}: array[65_536, char]
    start_search = 0  # Message of script can be long, and most of it was searched before.
  while true:
    let at = client.held.find('\0', start_search)
    if at >= 0:
      result = client.held[0..<at].parseJson
      client.held = client.held[at+1..^1]
      return
    let count = read(client.answers, addr bytes[0], bytes.len)
    if count <= 0:
      raise newException(OSError, "Browser must answer; it ended with:\n`" &
        readFile(client.folder / "output") & "`")
    let start = client.held.len
    start_search = start
    client.held.setLen(start + count)
    copyMem(addr client.held[start], addr bytes[0], count)


proc send(client: var Client, name: string, given = newJObject()): int {.discardable.} =
  ## Send command, and give its number.
  inc client.number
  var message = %*{"id": client.number, "method": name, "params": given}
  if client.session.len > 0: message["sessionId"] = %client.session
  client.commands.write $message & "\0"
  client.commands.flushFile
  client.number


proc ask(client: var Client, name: string, given = newJObject()): JsonNode =
  ## Send command, and wait for its answer; events that come first are held.
  let number = client.send(name, given)
  while true:
    let message = client.receive
    if message{"id"}.getInt != number:
      client.events.addLast message
      continue
    if "error" in message:
      raise newException(OSError, "Browser must take command; got `" & $message["error"] &
        "` for `" & name & "`.")
    return message["result"]


proc nextEvent(client: var Client): JsonNode =
  ## Take next event, one that was held first; raise where page is gone.
  ##   Dialog holds its page until somebody answers, so it is turned down here, as by `Escape`.
  while true:
    result = if client.events.len > 0: client.events.popFirst else: client.receive
    case result{"method"}.getStr
    of "Page.javascriptDialogOpening":
      client.send("Page.handleJavaScriptDialog", %*{"accept": false})
    of "Inspector.targetCrashed", "Inspector.detached", "Target.detachedFromTarget":
      raise newException(OSError, "Page must stand until its program ends; it is gone, by `" &
        result["method"].getStr & "`.")
    else: return



#[ Browser ]#

proc openBrowser(host: Host): Client =
  ## Start browser with profile of its own, and hold both of its pipes.
  result.folder = expandFilename(getTempDir()) / "tallier_page_" & $getCurrentProcessId()
  createDir(result.folder)
  discard run("mkfifo " & quoteShell(result.folder / "commands") & " " &
    quoteShell(result.folder / "answers"))
  result.process = startProcess(
    "setpriv",
    options = {poUsePath},
    args = @[
      "--pdeathsig", "TERM", "sh", "-c", SCRIPT_BROWSER, "sh", result.folder, host.chromium,
      "--headless", "--no-sandbox", "--no-first-run", "--disable-breakpad", "--disable-gpu",
      "--lang=en-US",
      "--remote-debugging-pipe", "--user-data-dir=" & result.folder / "profile",
      "--js-flags=" & FLAGS_ENGINE] & host.arguments & @["about:blank"]
  )
  result.commands = open(result.folder / "commands", fmWrite)
  result.answers = posix.open(cstring(result.folder / "answers"), O_RDONLY)


proc close(client: var Client) =
  ## Stop browser, and remove its folder.
  ##   Browser is asked to end, since it then collects its own processes.
  ##     One that was killed leaves them dead, where first process of container collects none.
  ##   Shell stops browser that does not end in time.
  client.session = ""
  try:
    client.send("Browser.close")
    var
      waiting = TPollfd(fd: client.answers, events: POLLIN)
      bytes {.noinit.}: array[4_096, char]
    while poll(addr waiting, 1, MS_CLOSING) > 0 and
        read(client.answers, addr bytes[0], bytes.len) > 0: discard
  except IOError: discard  # It ended before.
  client.process.terminate
  discard client.process.waitForExit
  client.process.close
  client.commands.close
  discard posix.close(client.answers)
  removeDir(client.folder)


proc describe(details: JsonNode): string =
  ## Give text of error that nobody caught.
  details{"exception", "description"}.getStr(details{"text"}.getStr)


proc openPage(client: var Client, host: Host): RunPage =
  ## Open page behind script of clock, wait until it loaded, and name what counts it.
  ##   Engine counts from before page on, since it counts no stretch of routine compiled sooner.
  let
    version = client.ask("Browser.getVersion")
    target = client.ask("Target.createTarget", %*{"url": "about:blank"})["targetId"]
  result.engine = "V8 " & version["jsVersion"].getStr & " " & FLAGS_ENGINE
  result.browser = version["product"].getStr & " " & $host.width & "x" & $host.height
  for argument in host.arguments: result.browser.add " " & argument
  client.session = client.ask(
    "Target.attachToTarget", %*{"targetId": target, "flatten": true})["sessionId"].getStr
  for domain in ["Inspector", "Page", "Runtime", "Debugger", "Profiler", "Performance",
      "Animation"]:
    discard client.ask(domain & ".enable")
  discard client.ask("Animation.setPlaybackRate", %*{"playbackRate": 0})
  discard client.ask("Emulation.setFocusEmulationEnabled", %*{"enabled": true})
  discard client.ask(
    "Emulation.setDeviceMetricsOverride",
    %*{
      "width": host.width, "height": host.height, "deviceScaleFactor": 1, "mobile": false}
  )
  discard client.ask("Page.addScriptToEvaluateOnNewDocument", %*{"source": SCRIPT_CLOCK})
  discard client.ask("Profiler.startPreciseCoverage", %*{"callCount": true, "detailed": true})

  # Page asks for nothing by itself once it loaded, since its clock stands still.
  let
    address =
      if host.page.len == 0: "about:blank"
      elif "://" in host.page: host.page
      else: "file://" & absolutePath(host.page).encodeUrl(usePlus = false).replace("%2F", "/")
    opened = client.ask("Page.navigate", %*{"url": address})
  if "errorText" in opened:
    raise newException(OSError, "Page must open; got `" & opened["errorText"].getStr & "` for `" &
      address & "`.")
  while true:
    let event = client.nextEvent
    case event{"method"}.getStr
    of "Page.loadEventFired": return
    of "Runtime.exceptionThrown":
      result.failures.add event["params"]["exceptionDetails"].describe
    of "Debugger.paused": discard client.ask("Debugger.resume")  # Page can hold stop of its own.
    else: discard



#[ Counts ]#

proc readMetrics(client: var Client): Metrics =
  ## Read what browser counted since it opened page.
  for metric in client.ask("Performance.getMetrics")["metrics"]:
    let value = int(metric["value"].getFloat)
    case metric["name"].getStr
    of "Nodes": result.nodes = value
    of "RecalcStyleCount": result.styles = value
    of "LayoutCount": result.layouts = value
    else: discard


proc readCall(client: var Client, places: var Table[string, seq[int]], clock: string): CallPage =
  ## Read what engine counted since last read, and set its counts back to 0.
  ##   Script of clock counts nowhere, since page has it from tallier alone.
  ##   Engine gives words no name, so text of each script is read once, for places of its words.
  for script in client.ask("Profiler.takePreciseCoverage")["result"]:
    let id = script["scriptId"].getStr
    if id == clock: continue
    if id notin places:
      places[id] = client.ask("Debugger.getScriptSource", %*{"scriptId": id})["scriptSource"]
        .getStr.placesWords
    var stretches: seq[Stretch]
    for function in script["functions"]:
      let calls = function["ranges"][0]["count"].getInt
      result.calls += calls
      if function["functionName"].getStr == NAME_COPY: result.copies += calls
      for stretch in function["ranges"]: stretches.add (
        stretch["startOffset"].getInt, stretch["endOffset"].getInt, stretch["count"].getInt)
    result.words += places[id].countWords(stretches)


func title(symbol: string): string =
  ## Name routine as its source does.
  let routine = symbol.toRoutine(is_script = true)
  if routine.isNone: symbol else: routine.get.name & " of " & routine.get.module


proc follow(client: var Client, number: int, run: var RunPage) =
  ## Follow stops of page until command of that number ends, and count each outermost call.
  ##   Read of counts sets them back, and engine then loses rest of routine that is open.
  ##     So marked routine inside other one would cut what that one did, and is refused.
  ##     Routine inside itself takes no read, so it counts within its outermost call.
  var
    places: Table[string, seq[int]]
    entered: seq[string]
    before: Metrics
  while true:
    let event = client.nextEvent
    if event{"id"}.getInt == number:
      let details = event{"result", "exceptionDetails"}
      if not details.isNil: run.failures.add details.describe
      if "error" in event: run.failures.add event["error"]{"message"}.getStr
      return
    case event{"method"}.getStr
    of "Runtime.exceptionThrown":
      run.failures.add event["params"]["exceptionDetails"].describe
    of "Debugger.paused":
      let
        frames = event["params"]["callFrames"]
        name = frames[0]["functionName"].getStr
      if name in NAMES_STOP:  # Page can hold stop of its own.
        if name == NAMES_STOP[0]:
          let symbol = frames[1]["functionName"].getStr
          if entered.len == 0:
            before = client.readMetrics
            discard client.ask("Profiler.takePreciseCoverage")
          elif entered[0] != symbol:
            raise newException(ValueError, "Marked routine must hold no other one; got `" &
              symbol.title & "` in `" & entered[0].title & "`.")
          entered.add symbol
        else:
          let symbol = entered.pop
          if entered.len == 0:
            var call = client.readCall(places, frames[0]["location"]["scriptId"].getStr)
            let after = client.readMetrics
            call.symbol = symbol
            call.nodes = after.nodes - before.nodes
            call.styles = after.styles - before.styles
            call.layouts = after.layouts - before.layouts
            run.calls.add call
      discard client.ask("Debugger.resume")
    else: discard


proc runInPage*(script: string, host: Host): RunPage =
  ## Open page in browser of its own, run script there once, and count each marked call.
  ##   Script runs in function of its own, since each script of Nim declares same global names.
  if host.width <= 0 or host.height <= 0:  # As `var host: Host` leaves it, with no default.
    raise newException(ValueError, "Window must have size; got `" & $host.width & "x" &
      $host.height & "`, so write `Host(chromium: ...)`.")
  for argument in host.arguments:
    if argument.startsWith("--js-flags"):  # Browser takes last one alone, so counts would move.
      raise newException(ValueError, "Flags of engine must stay; got `" & argument & "`.")
  let handler = signal(SIGPIPE, SIG_IGN)  # Browser that ended closes pipe, and answer says why.
  defer: signal(SIGPIPE, handler)
  var client = host.openBrowser
  defer: client.close
  result = client.openPage(host)
  let number = client.send(
    "Runtime.evaluate",
    %*{
      "expression": "(function () {\n" & script & "\n})();\n//# sourceURL=tallier-probes.js"}
  )
  client.follow(number, result)
