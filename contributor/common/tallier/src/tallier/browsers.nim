## Run script in page of Chromium, and count what each call of marked routine did there.
##   Marked routine stops page before and after its work (`probes.nim`).
##     Stopped page runs no script, so counts read there hold that work alone.
##     Cost: browser still takes in page that call opens inside page, and its counts move by that.
##     Rejected: counts read between two commands, since frame of page can run between them.
##   Browser takes commands by pipe, as JSON that its protocol asks for.
##     So no server, no port and no package of Node stands between, and drive of any kind can call.
##   Counts come from engine and browser themselves, so script of page stands as it ships.
##     Engine says how often each stretch of script ran, and `words.nim` makes words of that.
##     Trace of browser says how many nodes it made, and how often it worked out styles and layout.
##       It says how many elements each pass of styles touched too, and is read once at end.
##       Cost: styles that layout works out itself show in wide trace alone, so page runs twice.
##   Each count must read same in each fresh browser, so these are held still:
##     - clock, timers and frames of page, which probe moves by hand (`passTime`);
##         Browser holds its own time too, so time by language stands still where no program waits;
##     - animations of styles, which browser would else move by its own clock;
##     - scroll, which goes to its end at once;
##     - what browser tells of its own time, so page hears of its own marks alone;
##     - number that `Math.random` starts from, language, zone of time, and size of window;
##     - tiers of engine that optimise, which put one routine into another (VII.11);
##     - garbage of calls before, which would else go while call runs, with nodes among it;
##     - layout that call leaves to do, which browser would else do in one count or in next.
##   Rejected: bytes that script asks for, by growth of heap.
##     Over 153 calls, 59 of them differed between two browsers, by 48 bytes and by 136 kB at most.
##   Page has settled before first count: each file that it asked for came, and its messages went.
##     So script that page adds as it loads counts in each browser, and not in some.
##     Cost: nobody waits for work that browser does beside page, as for database or worker.
##   Error that leaves less to count stops guard, since fall of counts is no finding.
##     Script or style that did not come is one, and so is page that goes elsewhere.
##   Cost: promise, message, observer, worker and frame inside page run outside any call.
##     So no marked routine holds them, and `probePage` holds first three (`probes.nim`).
##   Cost: number that page draws from `crypto`, or reads off mark of `performance`, differs in
##       each browser, and nothing holds it.
##   Cost: call in which engine collected garbage counts no nodes, since those go with it.
##   Needs Linux, with `setpriv`: Chromium 159 was tried, whole and as headless shell.

{.experimental: "strictFuncs".}

import std/[algorithm, deques, json, monotimes, options, os, osproc, posix, sequtils, strutils,
  tables, times, uri]
from std/unicode import validateUtf8  # Rest of it would clash with `strutils`.

import ./[inspections, routines, words]


const  #  Fix flags of engine, names of page, and scripts of both sides.
  CATEGORIES = @["devtools.timeline", "disabled-by-default-devtools.timeline"]
    ## List parts of trace that each run reads.
  CATEGORY_ELEMENTS = "disabled-by-default-devtools.timeline.invalidationTracking"
    ## Name part that tells each element whose styles browser worked out (`EVENT_ELEMENT`).
    ##   Cost: it also tells each change that wants layout, with stack of script, so 74 MB of 100.
    ##     Guard of page of `rictadni` took 31 s with it, and 14 s without (2027-01-01).
    ##     So only page whose layouts hold styles runs once more with it.
  MEGABYTES_YOUNG = 512
    ## Give engine room for garbage, so it collects none while call runs.
    ##   So call that makes 480 MB keeps each node that it made (`clocked.nim`).
    ##   Typed arrays start collection sooner: 50 MB of them passed, and 70 MB did not (2026-12-28).
  FLAGS_ENGINE* = "--no-opt --no-maglev --no-sparkplug --random-seed=1 --expose-gc " &
      "--min-semi-space-size=" & $MEGABYTES_YOUNG & " --max-semi-space-size=" & $MEGABYTES_YOUNG
    ## Name flags of engine: interpreter alone, one start of random numbers, and collection by call.
  FLAGS_COUNTED = "--disable-smooth-scrolling --font-render-hinting=none"
    ## Name flags of browser that can move count, so baseline names them (VII.11).
    ##   Scroll by key would run on into next count.
    ##   Chromium 153 of store would round each letter to whole pixels, so text would wrap elsewhere
    ##       than for viewer (#2139). No test holds that, since 159 of drive rounds none.
  NAME_OPEN = "tallierOpen"
    ## Name routine of `SCRIPT_CLOCK` that stops page before work of marked routine.
  NAME_OPEN_PAGE = "tallierOpenPage"
    ## Name one that stops it before count of page alone, where program can wait meanwhile.
  NAME_OPEN_LOAD = "tallierOpenLoad"
    ## Name one that stops it where program asks for load of page, which guard counted before.
  NAME_CLOSE = "tallierClose"  ## Name one that stops it after either of first two.
  NAMES_OPEN* = [NAME_OPEN, NAME_OPEN_LOAD, NAME_OPEN_PAGE]
    ## List each that gives count its name; reached by `guards_page.nim`, which finds marked
    ##     routines by them.
  URL_PROBES = "tallier-probes.js"  ## Name script of program, as engine tells it.
  SOURCE_PROBES = "\n//# sourceURL=" & URL_PROBES
    ## Close each script that guard runs in page beside its own, so no count of page alone holds it.
  URLS_FIRST = ["tallier-clock.js", "tallier-script.js"]
    ## Name script of clock and that of importer, which run before those of page in this order.
  NAME_INPUT = "tallierInput"  ## Name routine by which page hands guard input to send.
  COMMANDS_INPUT = [
    "Input.dispatchKeyEvent", "Input.dispatchMouseEvent", "Input.dispatchTouchEvent"]
    ## List commands that page may ask for, since any other one could reach past page.
  NAMES_AWAIT = ["tallierAwait(", "tallierMouse(", "tallierSend(", "tallierTouch("]
    ## Spell calls by which program waits for page, as its script holds them (`probes.nim`).
  NAME_FOLLOW = "tallierFollow("
    ## Spell call that hands guard promise of program, as script of one that waits holds it.
  MS_CLOSING = 10_000
    ## Bound wait for answer of browser that ends; eight ends took 0.1 to 0.4 s (2026-12-28).
  TRIES_REMOVING = 10
    ## Bound tries to remove folder of browser, 100 ms apart.
    ##   Killed process can still write there: 1 of 60 kills needed second try (2026-12-28).
  MS_START = 1_700_000_000_000
    ## Fix time that each clock of page tells first, since 1970; any past time serves, as this one.
  NAME_COPY = "nimCopy"  ## Name routine by which script of Nim copies value.
  EVENT_ELEMENT = "StyleResolver::ResolveStyle"
    ## Name each element there whose styles browser worked out, one inside layout among them.
  EVENT_LAYOUT = "Layout"  ## Name each layout in trace of browser.
  EVENT_NODES = "UpdateCounters"
    ## Name count of all nodes that stand, which browser writes there as it collects garbage.
  EVENT_STYLES = "UpdateLayoutTree"  ## Name each pass of styles there.
  TYPES_NEEDED = ["Script", "Stylesheet"]
    ## List types of file without which page is not one that ships, where image or data can fail.
  TYPES_ENDLESS = ["EventSource", "Media", "Ping"]  ## List types of file whose end nobody awaits.
  OPTIONS_OWN = ["js-flags", "remote-debugging-pipe", "remote-debugging-port", "user-data-dir"]
    ## List options of browser that host may not give, since last one stands alone.
  SCRIPT_CLOCK = """
(() => {
  let now = 0, number = 0, depth = 0, nested = 0, frames = new Map(), drawing = new Map();
  const start = """ & $MS_START & """, timers = new Map(), collect = globalThis.gc, Real = Date;
  const settle = scheduler.postTask.bind(scheduler, () => {}, { priority: "background" });
  const span = (ms) => Math.max(0, ms | 0);
  const due = (ms, level) => now + (level > 5 ? Math.max(4, ms) : ms);
  const wait = (work, ms, is_repeated, given) => {
    timers.set(++number, { work, ms, is_repeated, given, at: due(ms, nested), level: nested + 1 });
    return number;
  };
  const forget = (which) => { timers.delete(Number(which)); };
  const Held = function (...given) {
    if (new.target === undefined) return new Real(start + now).toString();
    return Reflect.construct(Real, given.length > 0 ? given : [start + now], new.target);
  };
  Object.setPrototypeOf(Held, Real);
  for (const name of ["name", "length"]) {
    Object.defineProperty(Held, name, Object.getOwnPropertyDescriptor(Real, name));
  }
  Held.prototype = Real.prototype;
  Held.prototype.constructor = Held;
  Held.now = () => start + now;
  const layOut = () => { document.documentElement?.getBoundingClientRect(); };
  const programs = [], draw = requestAnimationFrame, stamp = console.timeStamp.bind(console);
  const hand = globalThis.""" & NAME_INPUT & """;
  let garbage = null, unheld = null, has_collected = false;
  let waits = 0, held = "none", touched = Real.now() / 1000;
  const sent = new Map();
  const requireInside = (places) => {
    for (const { x, y } of places) {
      if (x >= 0 && y >= 0 && x < innerWidth && y < innerHeight) continue;
      throw new Error(`Press must hit window of ${innerWidth}x${innerHeight}; got (${x}, ${y}).`);
    }
  };
  const enter = () => {
    if (depth++ === 0) {
      collect();
      layOut();
      unheld = {};
      garbage = new WeakRef(unheld);
    }
  };
  const markOpen = () => {
    if (depth !== 1) return;
    collect({ type: "minor" });
    unheld = null;
    stamp("tallierOpen");
  };
  Object.assign(globalThis, {
    setTimeout: (work, ms, ...given) => wait(work, span(ms), false, given),
    setInterval: (work, ms, ...given) => wait(work, span(ms), true, given),
    clearTimeout: forget,
    clearInterval: forget,
    requestIdleCallback: (work) =>
      wait(work, 0, false, [{ didTimeout: false, timeRemaining: () => 50 }]),
    cancelIdleCallback: forget,
    requestAnimationFrame: (work) => { frames.set(++number, work); return number; },
    cancelAnimationFrame: (which) => { frames.delete(which); drawing.delete(which); },
    Date: Held,
    tallierSettle: settle,
    async tallierAwait(isReady) {
      waits += 1;
      try {
        while (!isReady()) await new Promise(draw);
        await new Promise(draw);
        await settle();
      } finally { waits -= 1; }
    },
    async tallierSend(method, params) {
      waits += 1;
      await new Promise((go) => {
        sent.set(++number, go);
        hand(JSON.stringify({ number, method, params }));
      });
      waits -= 1;
      await tallierAwait(() => true);
    },
    tallierSent(which) { sent.get(which)(); sent.delete(which); },
    tallierTouch(type, touchPoints) {
      if (type === "touchStart") requireInside(touchPoints);
      touched += 1;
      return tallierSend("Input.dispatchTouchEvent", { type, touchPoints, timestamp: touched });
    },
    tallierMouse(type, x, y, given) {
      if (type === "mousePressed") {
        requireInside([{ x, y }]);
        if (held !== "none") {
          throw new Error(`One button must be released before next press; got \`${held}\` down.`);
        }
        held = given.button;
      }
      const button = held, clickCount = held === "none" ? 0 : 1;
      if (type === "mouseReleased") held = "none";
      return tallierSend("Input.dispatchMouseEvent", { ...given, type, x, y, button, clickCount });
    },
    tallierFollow(program) { programs.push(program); },
    async tallierEnd() {
      for (const program of programs) await program;
      await settle();
      if (waits === 0) return true;
      throw new Error("Each wait must end before its program, so follow each one that waits.");
    },
    tallierOpen() { enter(); debugger; markOpen(); },
    tallierOpenPage() { enter(); debugger; markOpen(); },
    tallierOpenLoad() { debugger; },
    tallierClose() {
      if (--depth === 0) {
        layOut();
        has_collected = garbage.deref() === undefined;
        collect({ type: "minor" });
        stamp("tallierClose");
      }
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
        nested = timer.level;
        if (!timer.is_repeated) timers.delete(which);
        else { timer.at = due(timer.ms, nested); timer.level += 1; }
        try {
          if (typeof timer.work === "function") timer.work.apply(globalThis, timer.given);
          else (0, eval)(timer.work);
        } finally { nested = 0; }
      }
      now = end;
      [drawing, frames] = [frames, new Map()];
      for (const work of drawing.values()) work(now);
    },
  });
  const { observe } = PerformanceObserver.prototype;
  const isOwn = (type) => type === "mark" || type === "measure";
  Object.assign(PerformanceObserver.prototype, {
    observe(asked = undefined) {
      const { type, entryTypes } = asked ?? {};
      if (type === undefined && typeof entryTypes === "object") {
        observe.call(this, { entryTypes: [...entryTypes].filter(isOwn) });
      } else if (type === undefined || entryTypes !== undefined || isOwn(type)) {
        observe.call(this, asked);
      }
    },
  });
  Performance.prototype.now = () => now;
  Object.defineProperty(Performance.prototype, "timeOrigin", { get: () => start });
  Object.defineProperty(Event.prototype, "timeStamp", { get: () => now });
})();
"""
    ## Hold script that runs before any other of page: clock that stands still, and its stops.
    ##   Browser takes 32 bits of span, so timer with no end runs at once, and so does this one.
    ##   Timer that timer asked for, more than five deep, waits four milliseconds at least.
    ##     Each browser does so, and time would else stand while such timers ask for each other.
    ##   Page is laid out right before each count and right after its work.
    ##     So call pays for each layout that it causes, one that it leaves to browser among them.
    ##     Browser can draw while page is stopped, and would else count that one now or later.
    ##   Marks of trace stand right beside work of count, so page is never stopped between them.
    ##     Picture that browser draws there styles what came under pointer, and can make nodes.
    ##     Rejected: counts that browser gives by command, since each comes after such picture.
    ##     Young garbage is collected before each mark, so browser writes its nodes into trace.
    ##       Nodes go with old garbage alone, so none is lost by that.
    ##   Page has settled once task of least priority runs, after all that page had asked for.
    ##   Page hears of its own marks and measures alone, since each other entry of `observe` tells
    ##       what browser did by time of machine: slow task, picture, file that came.
    ##     Watcher of tallier itself asks for slow tasks.
    ##     Cost: page that acts on such entry does nothing here.
    ##   Program that waits has ended once its promise did, whatever it waited for.
    ##     It can hand over more of them meanwhile, and walk over list takes in each one.
    ##     Wait that is open then is of helper that nobody follows, whose later calls would be lost.
    ##       Cost: helper that waits for promise of page itself shows in nothing.
    ##     Wait asks page again at each picture of browser, and so leaves little garbage.
    ##       Rejected: question after each task of least priority. Its garbage filled room of engine
    ##           in 7 s, and count that was open then lost its nodes.
    ##     It ends after one picture more, since observers of page run with that.
    ##   Page asks guard for input, which sends it as person does, and tells page once it was taken.
    ##     Wait then takes in next picture, since browser derives events of its own from input.
    ##     Routine that asks was taken first, so page can put none of its own in that place.
    ##     Each event of touch bears time that is one second past that of last one.
    ##       So browser joins no two taps, rolls no page on, and guesses no place between two moves.
    ##     Rejected: event that script makes, since browser lets none of them capture its pointer.
    ##   `garbage` points at object that nobody holds while work of count runs.
    ##     So guard sees by its loss that engine collected garbage meanwhile.
  SCRIPT_BROWSER = """
folder=$1
shift
cd "$folder" || exit 1
trap 'kill -s KILL -- "-$!"
  tries=0
  until rm -rf "$folder" || [ $((tries += 1)) -ge """ & $TRIES_REMOVING & """ ]; do sleep 0.1; done
  exit 1' TERM INT HUP
env --default-signal TZ=UTC LANGUAGE=en_US LC_ALL=en_US.UTF-8 TMPDIR=. setsid "$@" \
  3<commands 4>answers >output 2>&1 </dev/null &
wait $!
kill -s KILL -- "-$!" 2>/dev/null
"""
    ## Hold script of shell that runs browser: its folder comes first, then command in full.
    ##   Shell takes `TERM` as inspection dies, also where it was killed, and then stops browser.
    ##     So does `SCRIPT_TRACE` of `inspections.nim`.
    ##   Folder takes name before `shift`, since first argument is binary of browser after it.
    ##   Browser leads group of its own (`setsid`), so all that it started stops with it.
    ##     That holds where browser ends by itself too, as one that cannot start.
    ##   Browser runs in its folder, and names its socket by path from there, however long that is.
    ##     Cost: relative path among arguments of host counts from there too.

type  #  Define browser, what one call did in it, and talk with it.
  Host* = object  ## Define browser that counts, and page that it opens.
    chromium*: string  ## Locate binary of browser.
    page*: string  ## Locate built page, or give its address; empty one opens blank document.
    script*: string
      ## Locate script that runs before each other of page, as one that fills its storage.
      ##   It counts no call and no word, since it stands for what machine gives page elsewhere.
      ##   Baseline names its file, and empty one runs none.
    width* = 1280  ## Give width of small laptop, and page of phone wants baseline of its own.
    height* = 800
    seconds* = 120
      ## Bound silence of browser, as while script of page never ends.
      ##   Whole guard of teacher's page takes 5 s, so script still silent then hardly ends.
    arguments*: seq[string]  ## List arguments that browser takes beside its own.

  CallPage* = object  ## Define what one call of marked routine did.
    symbol*: string  ## Give name that compiler wrote.
    calls*: int  ## Count calls of functions of script, routine itself among them.
    words*: int  ## Count words of script that ran (`words.nim`).
    copies*: int  ## Count calls of copy of Nim.
    nodes*: int  ## Count nodes that browser made, elements and texts.
    styles*, layouts*: int  ## Count times that browser worked out styles, and layout.
    elements_styled*: int  ## Count elements whose styles browser worked out, in all those times.
    is_page_alone*: bool
      ## Say that no word of program counts, and that drawing of browser tells nothing.
      ##   Program could wait meanwhile, or it had not begun.
    has_collected*: bool  ## Say that engine collected garbage meanwhile, so `nodes` can be too few.

  RunPage* = object  ## Define what one run of script in page told.
    engine*, browser*: string  ## Name engine with its flags, and browser with its window.
    calls*: seq[CallPage]
    failures*: seq[string]
      ## List what stopped script or page, as errors that nobody caught; counts end there.
    has_styles_inside: bool  ## Say that layout worked out styles, which trace did not tell.

  Request = tuple[frame, address: string]  ## Define file that page asked for, and who holds it.

  Client = object  ## Define talk with one browser.
    process: Process
    folder: string
    seconds: int  ## Bound its silence.
    commands: File
    answers: cint
    held: string  ## Hold bytes that came past last whole message.
    number: int  ## Hold number of last command.
    page: string  ## Name target that holds page, and with it its outermost frame.
    session: string  ## Name talk with page, empty until it stands.
    events: Deque[JsonNode]  ## Hold events that came while answer was awaited.
    requests: Table[string, Request]  ## Hold each file that page waits for.
    errors: Table[int, string]  ## Hold each error that nobody caught yet, since page still can.
    load: CallPage  ## Hold what page did as it opened, with no name until program gives one.
    documents: int  ## Count documents that page opened, each in place of one before.
    frames: seq[string]
      ## Name each frame of page, which picture of SVG is none of, though it is laid out too.
    places: Table[string, seq[int]]  ## Hold places of words in each script that was read.



#[ Messages ]#

proc receive(client: var Client): JsonNode =
  ## Take next message of browser; raise where it ended, or told nothing for too long.
  var
    bytes {.noinit.}: array[65_536, char]
    start_search = 0  # Message of script can be long, and most of it was searched before.
  while true:
    let at = client.held.find('\0', start_search)
    if at >= 0:
      result = client.held[0..<at].parseJson
      client.held = client.held[at+1..^1]
      return
    var waiting = TPollfd(fd: client.answers, events: POLLIN)
    if poll(addr waiting, 1, cint(1_000 * client.seconds)) == 0:
      raise newException(OSError, "Browser must tell something within `" & $client.seconds &
        "` s; got nothing, as where script never ends, or program waits for what never comes.")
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


proc answer(client: var Client, name: string, given = newJObject()): JsonNode =
  ## Send command, and wait for its answer, refusal among them; events that come first are held.
  let number = client.send(name, given)
  while true:
    result = client.receive
    if result{"id"}.getInt == number: return
    client.events.addLast result


proc ask(client: var Client, name: string, given = newJObject()): JsonNode =
  ## Send command, and give what browser answered; raise where it refuses.
  let message = client.answer(name, given)
  if "error" in message:
    raise newException(OSError, "Browser must take command; got `" & $message["error"] &
      "` for `" & name & "`.")
  message["result"]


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


proc nextEvent(client: var Client, ending: MonoTime): JsonNode =
  ## Take next event of page that comes to rest by then; raise where it goes on.
  ##   Page can ask for file after file, and then browser is never silent.
  if getMonoTime() > ending:
    let addresses = client.requests.values.toSeq.mapIt("`" & it.address & "`")
    raise newException(OSError, "Page must come to rest within `" & $client.seconds & "` s; it " &
      (if addresses.len > 0: "waits for " & addresses.join(", ") else: "asks for more") & ".")
  client.nextEvent


proc bound(client: Client): MonoTime = getMonoTime() + initDuration(seconds = client.seconds)
  ## Give time by which page that starts to rest now must have done so.



#[ Browser ]#

proc removeFolder(folder: string) =
  ## Remove folder of browser that ended, though child of it can still write there as it dies.
  for _ in 1..<TRIES_REMOVING:
    try:
      removeDir(folder)
      return
    except OSError: sleep(100)
  removeDir(folder)


proc openBrowser(host: Host): Client =
  ## Start browser with profile of its own, and hold both of its pipes.
  result.seconds = host.seconds
  result.folder = expandFilename(getTempDir()) / "tallier_page_" & $getCurrentProcessId()
  createDir(result.folder)
  try:
    discard run("mkfifo " & quoteShell(result.folder / "commands") & " " &
      quoteShell(result.folder / "answers"))
    result.process = startProcess(
      "setpriv",
      options = {poUsePath},
      args = @[
        "--pdeathsig", "TERM", "sh", "-c", SCRIPT_BROWSER, "sh", result.folder,
        (if DirSep in host.chromium: absolutePath(host.chromium) else: host.chromium),
        "--headless", "--no-sandbox", "--no-first-run", "--disable-breakpad", "--disable-gpu",
        "--remote-debugging-pipe", "--user-data-dir=" & result.folder / "profile",
        "--js-flags=" & FLAGS_ENGINE] & FLAGS_COUNTED.splitWhitespace & host.arguments &
          @["about:blank"]
    )
  except OSError:
    removeDir(result.folder)
    raise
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
  except IOError: discard  # It ended before; no test reaches this, as pipe holds small command.
  client.process.terminate
  discard client.process.waitForExit
  client.process.close
  client.commands.close
  discard posix.close(client.answers)
  removeFolder(client.folder)


proc describe(details: JsonNode): string =
  ## Give text of error that nobody caught.
  details{"exception", "description"}.getStr(details{"text"}.getStr)


func title(symbol: string): string =
  ## Name routine as its source does.
  let routine = symbol.toRoutine(is_script = true)
  if routine.isNone: symbol else: routine.get.name & " of " & routine.get.module


proc note(client: var Client, event: JsonNode, run: var RunPage) =
  ## Note error that event tells, and each file that page waits for; page that stopped goes on.
  ##   Page can hold stop of its own. Mark that stops here ran after its program had ended, as where
  ##       guard does not know that program waits, and nobody counts it.
  let given = event{"params"}
  case event{"method"}.getStr
  of "Runtime.exceptionThrown":
    let details = given["exceptionDetails"]
    client.errors[details["exceptionId"].getInt] = details.describe
    run.failures.add details.describe
  of "Runtime.exceptionRevoked":  # Page caught it after all.
    let at = run.failures.find(client.errors.getOrDefault(given["exceptionId"].getInt))
    if at >= 0: run.failures.delete(at)
  of "Debugger.paused":
    let frames = given["callFrames"]
    if frames[0]["functionName"].getStr in NAMES_OPEN:
      run.failures.add "Marked routine must run before its program ends, so give program that " &
          "waits to `followProgram`; got `" & frames[1]["functionName"].getStr.title & "` after it."
    discard client.ask("Debugger.resume")
  of "Network.requestWillBeSent":
    # Script of worker has no loader, and browser tells its end to worker alone.
    if given{"type"}.getStr notin TYPES_ENDLESS and given{"loaderId"}.getStr.len > 0:
      client.requests[given["requestId"].getStr] =
        (given{"frameId"}.getStr, given["request"]["url"].getStr)
  of "Page.frameAttached": client.frames.add given["frameId"].getStr
  of "Page.frameNavigated":
    if "parentId" notin given["frame"]: inc client.documents
  of "Page.frameDetached":
    # Page of other site inside this one leaves for process of its own, and tells its end there.
    let frame = given["frameId"].getStr
    client.requests = client.requests.pairs.toSeq.filterIt(it[1].frame != frame).toTable
  of "Network.responseReceived":
    let status = given["response"]["status"].getInt
    if status >= 400 and given["type"].getStr in TYPES_NEEDED:
      run.failures.add "Page must get each script and style; got status `" & $status & "` for `" &
          given["response"]["url"].getStr & "`."
  of "Network.loadingFinished": client.requests.del given["requestId"].getStr
  of "Network.loadingFailed":
    let id = given["requestId"].getStr
    if given["type"].getStr in TYPES_NEEDED:
      run.failures.add "Page must get each script and style; got `" & given["errorText"].getStr &
          "` for `" & client.requests.getOrDefault(id).address & "`."
    client.requests.del id
  else: discard


proc setTime(client: var Client, policy: string) =
  ## Hold time of browser itself by `pause`, or let it go on by `advance`.
  discard client.ask(
    "Emulation.setVirtualTimePolicy",
    %*{
      "policy": policy, "initialVirtualTime": MS_START div 1_000}
  )


proc settle(client: var Client, run: var RunPage, promise = "tallierSettle()") =
  ## Wait until page did what it asked for by itself: its messages, and files that it opens with.
  ##   Promise of page tells that its messages went.
  ##   File can ask for next one, so each that came gives page one turn more.
  let ending = client.bound
  while true:
    let number = client.send(
      "Runtime.evaluate",
      %*{
        "expression": promise & SOURCE_PROBES, "awaitPromise": true}
    )
    var
      is_waiting = true
      has_loaded = false
    while is_waiting or client.requests.len > 0:
      if not is_waiting: has_loaded = true
      let event = client.nextEvent(ending)
      if event{"id"}.getInt == number: is_waiting = false
      else: client.note(event, run)
    if not has_loaded: return


proc openPage(client: var Client, host: Host): RunPage =
  ## Open page behind script of clock, wait until it settled, and name what counts it.
  ##   Engine counts from before page on, since it counts no stretch of routine compiled sooner.
  let version = client.ask("Browser.getVersion")
  client.page = client.ask("Target.createTarget", %*{"url": "about:blank"})["targetId"].getStr
  client.frames = @[client.page]
  result.engine = "V8 " & version["jsVersion"].getStr & " " & FLAGS_ENGINE
  result.browser = version["product"].getStr & " " & $host.width & "x" & $host.height & " " &
    FLAGS_COUNTED
  for argument in host.arguments: result.browser.add " " & argument
  var scripts = @[SCRIPT_CLOCK]
  if host.script.len > 0:
    scripts.add readFile(host.script)
    if scripts[^1].validateUtf8 >= 0:  # Browser would take none of it, and say nothing.
      raise newException(ValueError, "Script must be UTF-8; got other bytes in `" & host.script &
        "`.")
    result.browser.add " " & host.script.extractFilename
  client.session = client.ask(
    "Target.attachToTarget", %*{"targetId": client.page, "flatten": true})["sessionId"].getStr
  for domain in ["Inspector", "Page", "Runtime", "Debugger", "Profiler", "Animation", "Network",
      "Performance"]:
    discard client.ask(domain & ".enable")
  discard client.ask("Animation.setPlaybackRate", %*{"playbackRate": 0})
  discard client.ask(
    "Emulation.setDeviceMetricsOverride",
    %*{
      "width": host.width, "height": host.height, "deviceScaleFactor": 1, "mobile": false}
  )
  discard client.ask("Runtime.addBinding", %*{"name": NAME_INPUT})
  for index, script in scripts:
    discard client.ask("Page.addScriptToEvaluateOnNewDocument", %*{
      "source": script & "\n//# sourceURL=" & URLS_FIRST[index]})
  discard client.ask("Profiler.startPreciseCoverage", %*{"callCount": true, "detailed": true})

  # Open page, and let it finish all that it does with no time passing.
  let
    address =
      if host.page.len == 0: "about:blank"
      elif "://" in host.page: host.page
      else: "file://" & absolutePath(host.page).encodeUrl(usePlus = false).replace("%2F", "/")
    opened = client.ask("Page.navigate", %*{"url": address})
  if "errorText" in opened:
    raise newException(OSError, "Page must open; got `" & opened["errorText"].getStr & "` for `" &
      address & "`.")
  let ending = client.bound
  while true:
    let event = client.nextEvent(ending)
    if event{"method"}.getStr == "Page.loadEventFired": break
    client.note(event, result)
  client.settle(result, "tallierAwait(() => true)")  # Observers of page run with first picture.



#[ Counts ]#

proc readPasses(client: var Client): int =
  ## Read how often browser worked out styles of page so far, inside layout too.
  for metric in client.ask("Performance.getMetrics")["metrics"]:
    if metric["name"].getStr == "RecalcStyleCount": return metric["value"].getInt


proc readTrace(client: var Client, run: var RunPage, passes_before: int) =
  ## Read trace of browser, and give each call nodes, styles and layouts that stand inside it.
  ##   Script of clock marks trace as count opens and as it closes, in order of calls.
  ##   Rejected: time of each count, since it stands still where no program waits.
  ##   Rejected: `dirtyObjects` of layout, as size of its pass. It tells what asked for layout: 4,
  ##       where new width moved 500 paragraphs (2026-12-28).
  ##   Layout can work out styles of its own, as where rule asks how wide its container is.
  ##     Trace names no such pass, and only each element of it. So layout that holds one or more of
  ##         them counts as one pass more, though browser can make one for each container.
  ##     Browser counts each pass by itself too, so higher count there tells that layout held some.
  ##       Rejected: that count for each call, since picture can come between its read and mark.
  client.send("Tracing.end")
  type Told = tuple[time, finish: float, process: int, name: string, count: int]
  var told: seq[Told]
  while true:
    let event = client.nextEvent
    case event{"method"}.getStr
    of "Tracing.dataCollected":
      for given in event["params"]["value"]:
        let
          mark = given{"args", "data", "message"}.getStr
          nodes = given{"args", "data", "nodes"}
          time = given["ts"].getFloat
          finish = time + given{"dur"}.getFloat + 1  # Browser cuts both to whole microseconds.
        var name = given{"name"}.getStr
        if mark in [NAME_OPEN, NAME_CLOSE]: name = mark
        elif name == EVENT_NODES and nodes.isNil: continue  # Worker tells its garbage alone.
        elif name in [EVENT_LAYOUT, EVENT_STYLES]:
          if given{"args", "beginData", "frame"}.getStr notin client.frames: name = ""
        elif name notin [EVENT_ELEMENT, EVENT_NODES]: continue
        told.add (time, finish, given["pid"].getInt, name,
          if nodes.isNil: given{"args", "elementCount"}.getInt else: nodes.getInt)
    of "Tracing.tracingComplete":
      if event{"params", "dataLossOccurred"}.getBool:
        raise newException(OSError, "Browser must keep its whole trace; it lost some, so count " &
          "less in one program.")
      break
    else: client.note(event, run)
  var
    (opened, closed) = (0, 0)
    process = -1  # Of page, where count is open; browser traces each process that it has.
    process_page = -1
    nodes: Table[int, int]  # That stand, by process.
    passes: seq[tuple[finish: float, name: string, has_styled: bool]]  # Open, outermost first.
  for (time, finish, teller, name, count) in told.sortedByIt((it.time, -it.finish)):
    if name == EVENT_NODES: nodes[teller] = count
    if name == NAME_OPEN: (opened, process, process_page) = (opened + 1, teller, teller)
    if name == NAME_CLOSE: inc closed
    if opened notin 1..run.calls.len or teller != process: continue
    template call: untyped = run.calls[opened-1]
      ## Alias call that is open.
    while passes.len > 0 and passes[^1].finish < time: passes.setLen(passes.len - 1)
    case name
    of NAME_OPEN: call.nodes = -nodes.getOrDefault(teller)
    of NAME_CLOSE:
      call.nodes += nodes.getOrDefault(teller)
      process = -1
    of EVENT_ELEMENT:
      if passes.len == 0 or passes[^1].name != EVENT_LAYOUT: continue  # Pass of styles tells sum.
      inc call.elements_styled
      if not passes[^1].has_styled: inc call.styles
      passes[^1].has_styled = true
    of EVENT_LAYOUT: inc call.layouts
    of EVENT_STYLES:
      inc call.styles
      call.elements_styled += count
    else: discard
    if name in ["", EVENT_LAYOUT, EVENT_STYLES]: passes.add (finish, name, false)
  if run.failures.len == 0 and (opened, closed) != (run.calls.len, run.calls.len):
    raise newException(ValueError, "Page must leave marks `" & NAME_OPEN & "` and `" & NAME_CLOSE &
      "` of trace alone; got `" & $opened & "` and `" & $closed & "` for `" & $run.calls.len &
      "` counts.")

  # Tell whether layout worked out styles that no event here named, where anybody reads them.
  #   Both reads stand around whole trace. So picture between can have page run twice in vain, and
  #       hides nothing.
  let
    count = client.readPasses - passes_before
    count_told = told.countIt(it.name == EVENT_STYLES and it.process == process_page)
  run.has_styles_inside = count > count_told and run.calls.anyIt(not it.is_page_alone)


proc readCall(client: var Client, is_page_alone: bool): CallPage =
  ## Read what engine counted since last read, and set its counts back to 0.
  ##   Engine gives words no name, so text of each script is read once, for places of its words.
  ##   Script that runs before those of page counts nowhere, since page has it from tallier alone.
  ##     Each page inside page has one too, so its name tells it apart.
  ##   Browser opens page of its own for list of choices, and gives no text of its scripts.
  result.is_page_alone = is_page_alone
  for script in client.ask("Profiler.takePreciseCoverage")["result"]:
    let id = script["scriptId"].getStr
    if id notin client.places:
      let told = client.answer("Debugger.getScriptSource", %*{"scriptId": id})
      client.places[id] =
        if "error" in told or script["url"].getStr in URLS_FIRST: @[]
        else: told["result"]["scriptSource"].getStr.placesWords
    if client.places[id].len == 0: continue
    if is_page_alone and script["url"].getStr == URL_PROBES: continue
    var stretches: seq[Stretch]
    for function in script["functions"]:
      let calls = function["ranges"][0]["count"].getInt
      result.calls += calls
      if function["functionName"].getStr == NAME_COPY: result.copies += calls
      for stretch in function["ranges"]: stretches.add (
        stretch["startOffset"].getInt, stretch["endOffset"].getInt, stretch["count"].getInt)
    result.words += client.places[id].countWords(stretches)


proc follow(client: var Client; script: string, is_waiting: bool, run: var RunPage) =
  ## Run script that ends in `true`, follow its stops, and count each outermost call.
  ##   Engine runs what its promises ask for before it answers, so calls after `await` count too.
  ##   Read of counts sets them back, and engine then loses rest of routine that is open.
  ##     So marked routine inside other one would cut what that one did, and is refused.
  ##     Routine inside itself takes no read, so it counts within its outermost call.
  ##   Page that goes elsewhere is refused, since engine stops at no mark from then on.
  ##   Page goes on while program waits, and can then ask for file after file. So all that comes
  ##       between two stops of such program is bound together.
  let number = client.send("Runtime.evaluate", %*{"expression": script, "awaitPromise": true})
  var
    entered: seq[string]
    is_page_alone = false  # Program waits inside count, so nothing of its own script counts.
    ending = client.bound
    inputs: Table[int, int]  # Number that page gave, by number of command.
  while true:
    let event = if is_waiting: client.nextEvent(ending) else: client.nextEvent
    if event{"method"}.getStr == "Runtime.bindingCalled":
      let given = event["params"]["payload"].getStr.parseJson  # `tallierSend` wrote it.
      if given["method"].getStr notin COMMANDS_INPUT:
        raise newException(ValueError, "Page must send input alone; got `" & $given & "`.")
      inputs[client.send(given["method"].getStr, given["params"])] = given["number"].getInt
      continue
    if event{"id"}.getInt in inputs:
      let id = event["id"].getInt
      if "error" in event:
        run.failures.add "Browser must take input; got `" & event["error"]["message"].getStr & "`."
      client.send("Runtime.evaluate", %*{  # It counts nowhere, as script of program does.
        "expression": "tallierSent(" & $inputs[id] & ");" & SOURCE_PROBES})
      inputs.del id
      continue
    if event{"id"}.getInt == number:
      if "error" in event:
        raise newException(ValueError, "Page must stand until its program ends; got `" &
          event["error"]["message"].getStr & "`.")
      let details = event{"result", "exceptionDetails"}
      if not details.isNil: run.failures.add details.describe
      elif entered.len > 0: run.failures.add "Count must close before its program ends, so give " &
          "each one that waits to `followProgram`; got `" & entered[0].title & "` open."
      else:
        doAssert event{"result", "result", "value"}.getBool,
          "Script must end in its own value; got `" & $event & "`."
      return
    if event{"method"}.getStr == "Page.frameRequestedNavigation":
      let given = event["params"]
      if given["frameId"].getStr == client.page and given["disposition"].getStr == "currentTab":
        raise newException(ValueError, "Page must stand until its program ends; it left for `" &
          given["url"].getStr & "`.")
    let
      frames = event{"params", "callFrames"}
      name = if frames.isNil: "" else: frames[0]["functionName"].getStr
    if name notin NAMES_OPEN and name != NAME_CLOSE:
      client.note(event, run)
      continue
    if name in NAMES_OPEN:
      let symbol = frames[1]["functionName"].getStr
      if entered.len > 0 and (is_page_alone or entered[0] != symbol):  # Two of one name can wait.
        raise newException(ValueError, "Marked routine must hold no other one; got `" &
          symbol.title & "` in `" & entered[0].title & "`.")
      if name == NAME_OPEN_LOAD:
        if client.load.symbol.len > 0:
          raise newException(ValueError, "Page loads once, so program asks once; got `" &
            symbol.title & "` after `" & client.load.symbol.title & "`.")
        client.load.symbol = symbol
      else:
        if entered.len == 0:
          is_page_alone = name == NAME_OPEN_PAGE
          discard client.ask("Profiler.takePreciseCoverage")
        entered.add symbol
    else:
      let symbol = entered.pop
      if entered.len == 0:
        var call = client.readCall(is_page_alone)
        call.symbol = symbol
        call.has_collected = client.ask("Debugger.evaluateOnCallFrame", %*{
          "callFrameId": frames[0]["callFrameId"], "expression": "has_collected",
        })["result"]["value"].getBool
        run.calls.add call
    discard client.ask("Debugger.resume")
    ending = client.bound  # Only test that waits for real time could hold this.


func isOwn(argument: string): bool =
  ## Tell whether argument gives option that tallier gives itself; one dash opens option too.
  argument.strip(trailing = false, chars = {'-'}).split('=')[0] in OPTIONS_OWN


proc runOnce(script: string, host: Host, categories: seq[string]): RunPage =
  ## Open page in browser of its own, run script there once, and count each marked call.
  ##   Script runs in function of its own, since each script of Nim declares same global names.
  if host.width <= 0 or host.height <= 0:  # As `var host: Host` leaves it, with no default.
    raise newException(ValueError, "Window must have size; got `" & $host.width & "x" &
      $host.height & "`, so write `Host(chromium: ...)`.")
  for argument in host.arguments:
    if argument.isOwn:  # Counts would move, or browser would open profile of person.
      raise newException(ValueError, "Options of tallier must stay; got `" & argument & "`.")
  let is_waiting = NAME_FOLLOW in script
  if NAMES_AWAIT.anyIt(it in script) and not is_waiting:  # It would lose calls after first wait.
    raise newException(ValueError, "Program that waits must be given to `followProgram`.")
  let is_load_asked = NAME_OPEN_LOAD in script
  if is_load_asked and host.page.len == 0:
    raise newException(ValueError, "Program asks for load, so `page` of host must open one.")
  var client = host.openBrowser
  defer: client.close
  result = client.openPage(host)
  if is_load_asked:
    if client.documents != 1:  # Engine drops counts of document that is gone.
      raise newException(ValueError, "Load counts only where page opens as one document; got `" &
        $client.documents & "` of them.")
    client.load = client.readCall(is_page_alone = true)
    client.load.has_collected = true  # Browser tells nodes that live, and garbage of load can go.

  # Hold time of browser itself, but not where program waits, since page goes on by that time.
  if not is_waiting: client.setTime("pause")
  let passes = client.readPasses
  discard client.ask("Tracing.start", %*{
    "traceConfig": {"includedCategories": categories, "excludedCategories": ["*"]},
    "transferMode": "ReportEvents"})
  try:
    client.follow(
      "(function () {\n" & script & "\n})();\n" & (if is_waiting: "tallierEnd()" else: "true") &
        ";" & SOURCE_PROBES, is_waiting, result)
  except OSError, ValueError:  # Page that raised can be why its answer never came.
    let error = getCurrentException()
    if result.failures.len > 0:
      error.msg.add " Page raised `" & result.failures.join("`, then `") & "` before."
    raise

  client.readTrace(result, passes)
  if client.load.symbol.len > 0: result.calls.add client.load  # It stands in no trace.

  # Let page go on until each error of its last work came, as that of promise; files are no matter.
  client.requests.clear
  if not is_waiting: client.setTime("advance")
  client.settle(result)


proc runInPage*(script: string, host: Host): RunPage =
  ## Run script in page, and count each marked call, with styles that layout works out itself.
  ##   Page whose layouts do so runs twice, since trace that tells them takes long to read.
  result = script.runOnce(host, CATEGORIES)
  if result.has_styles_inside: result = script.runOnce(host, CATEGORIES & CATEGORY_ELEMENTS)
