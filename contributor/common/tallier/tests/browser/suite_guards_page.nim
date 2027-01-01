## Test guard of page in Chromium: `nim r tests/browser/suite_guards_page.nim <path of browser>`.
##   `tools/build.nim drive` runs it, since `koch test` has no browser.
##   Page is that of `acted.nim`, built once for each fault, and probes press its button.
##   No baseline is committed here, so suite passes with any version of browser.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[net, os, osproc, posix, sequtils, strutils, tables, typedthreads, unittest]

import ../../src/tallier/[browsers, guards_page, inspections]


const  #  Locate programs, and list what each fault raises.
  FOLDER_PROJECT = currentSourcePath().parentDir.parentDir.parentDir
  FOLDER_PROGRAMS = FOLDER_PROJECT / "tests" / "programs"
  PATH_PAGE = FOLDER_PROGRAMS / "acted.nim"
  PATH_PROBES = FOLDER_PROGRAMS / "probed_page.nim"
  PATH_CLOCKED = FOLDER_PROGRAMS / "clocked.nim"
  PATH_AWAITED = FOLDER_PROGRAMS / "awaited.nim"
  PATH_ANSWERED = FOLDER_PROGRAMS / "answered.nim"
  PATH_HIDDEN = FOLDER_PROGRAMS / "hidden.nim"
  PATH_LOADED = FOLDER_PROGRAMS / "loaded.nim"
  PATH_SCROLLED = FOLDER_PROGRAMS / "scrolled.nim"
  PATH_SENT = FOLDER_PROGRAMS / "sent.nim"
  PATH_STARTED = FOLDER_PROGRAMS / "started.nim"
  PATH_STYLED = FOLDER_PROGRAMS / "styled.nim"
  PATH_COMMAND = FOLDER_PROJECT / "tools" / "guard.nim"
  ROUTINES = 8_000
    ## Count routines of script whose counts browser reads for longer than one picture takes.
  WORDS_ALL = {CountPage.Words, CountPage.WordsFirst, CountPage.WordsMiddle, CountPage.WordsMost}
  DRAWING = {CountPage.Styles, CountPage.Layouts, CountPage.ElementsStyled}
  LUT_COUNTS_BY_FAULT = {
    "Copied": WORDS_ALL + {CountPage.CallsInside, CountPage.Copies},
    "Called": WORDS_ALL + {CountPage.CallsInside},
    "Walked": WORDS_ALL,
    "LaidOut": WORDS_ALL + {CountPage.Styles, CountPage.Layouts},
    "Styled": WORDS_ALL + {CountPage.Styles},
    "Rebuilt": WORDS_ALL + {CountPage.CallsInside, CountPage.Nodes},
    "Unsteady": {CountPage.CallsInside, CountPage.Words, CountPage.WordsMost},
  }.toTable
    ## Hold counts of one frame that each fault raises, and no other one.
    ##   Page is built with no checks, since each of those is call.


proc run(command: string): string =
  ## Run command, and give what it printed; suite stops where it failed.
  let (output, code) = execCmdEx(command)
  doAssert code == 0, "Command must pass; got `" & command & "` with:\n`" & output & "`."
  output


let  #  Locate folder of suite, and browser that it starts.
  FOLDER = getTempDir() / "tallier_guards_page_" & $getCurrentProcessId()
    ## Locate folder of suite, which each test shares and end of file removes.
  FOLDER_TEMPORARY = FOLDER / "temporary"  ## Locate folder of guard and its browser.
  CHROMIUM = paramStr(1)
  BROWSER = FOLDER / "browser"
    ## Locate link to browser, so test sees whether anything removed it.
    ##   Trap of shell once took it for folder of its own, and removed it (2026-12-27).
disableParamFiltering()  # Else path of browser names no test, and none runs.
createDir(FOLDER)
createSymlink(CHROMIUM, BROWSER)
createDir(FOLDER_TEMPORARY)
putEnv("TMPDIR", FOLDER_TEMPORARY)  # So guard leaves its folders there, and each one shows.


proc build(fault: string): Host =
  ## Build page with one fault, and give host that opens it.
  let path = FOLDER / fault & ".html"
  if not fileExists(path):
    let script = FOLDER / fault & ".js"
    discard run("nim js --hints:off -d:danger -d:acted.fault=" & fault & " --nimcache:" &
      quoteShell(FOLDER / "cache_" & fault) & " -o:" & quoteShell(script) & " " &
      quoteShell(PATH_PAGE))
    writeFile(path, "<!DOCTYPE html><meta charset=\"utf-8\"><title>Acted</title>" &
      "<body><button>Add</button></body><script>" & readFile(script) & "</script>")
  Host(chromium: BROWSER, page: path)


proc compileCommand(): string =
  ## Compile command once for tests that run it, and give its path.
  ##   `nim r` shares its cache with each other run of same name, so two at once can break it.
  result = FOLDER / "guard"
  discard run("nim c --hints:off --nimcache:" & quoteShell(FOLDER / "cache_command") & " -o:" &
    quoteShell(result) & " " & quoteShell(PATH_COMMAND))


let  #  Hold what several tests read.
  COMMAND = compileCommand()
  BEFORE = takeBaselinePage(PATH_PROBES, build("None"))  ## Hold counts of page with no fault.


proc hostWith(name, before: string): Host =
  ## Give host that opens page with no fault, after text of its own.
  let path = FOLDER / name & ".html"
  writeFile(path, "<!DOCTYPE html>" & before & readFile(build("None").page))
  Host(chromium: BROWSER, page: path)


proc find(baseline: BaselinePage, name: string): CostPage =
  ## Get cost of routine of that name; suite stops where there is none.
  for cost in baseline.costs:
    if cost.name == name: return cost
  doAssert false, "Baseline must hold routine; got none for `" & name & "`."


type Served = tuple[handle: SocketHandle, folder: string]
  ## Define socket that server listens on, and folder whose files it gives.


proc serve(served: Served) {.thread.} =
  ## Give files of folder to each browser that asks, until suite shuts its socket.
  ##   `/broken.js` fails, and `/events` never ends, so its socket stays open.
  ##   Browser opens spare connection at times, and says nothing on it. So server reads only from
  ##       one that spoke, and no other waits.
  var sockets = @[TPollfd(fd: cint(served.handle), events: POLLIN)]
  while true:
    discard poll(addr sockets[0], Tnfds(sockets.len), -1)
    for index in countdown(sockets.high, 1):
      if sockets[index].revents == 0: continue
      let client = SocketHandle(sockets[index].fd)
      sockets.del index
      var asked = newString(4_096)
      asked.setLen(max(0, recv(client, addr asked[0], asked.len, 0)))
      let
        path = if asked.startsWith("GET /"): asked[5..^1].split(' ')[0] else: ""
        status =
          if path == "events" or fileExists(served.folder / path): "200 OK"
          elif path == "broken.js": "500 Internal Server Error"
          else: "404 Not Found"
        body = if fileExists(served.folder / path): readFile(served.folder / path) else: ""
        kind =
          if path == "events": "text/event-stream"
          else: "text/html\r\nContent-Length: " & $body.len
        answer = "HTTP/1.1 " & status & "\r\nConnection: close\r\nContent-Type: " & kind &
            "\r\n\r\n" & body
      discard send(client, addr answer[0], answer.len, MSG_NOSIGNAL)
      if path != "events": discard posix.close(client)
    if sockets[0].revents == 0: continue
    let client = posix.accept(served.handle, nil, nil)
    if cint(client) < 0: return
    sockets.add TPollfd(fd: cint(client), events: POLLIN)


proc isTidy(): bool =
  ## Tell whether folder of temporary files is empty, and name what stands there where not.
  let left = walkDir(FOLDER_TEMPORARY).toSeq
  checkpoint "left: " & $left
  left.len == 0


proc told(program: string, host: Host, flags = ""): string =
  ## Give error that guard raises in place of baseline; suite stops where it gives one.
  try: discard takeBaselinePage(program, host, FLAGS_DEFAULT & flags)
  except OSError, ValueError: return getCurrentExceptionMsg()
  doAssert false, "Guard must raise; it gave baseline."



suite "Internal: Guards of Page":
  test "page with no fault gives same counts in each fresh browser, and guard finds nothing":
    for _ in 0..<3: check guardPage(PATH_PROBES, build("None"), BEFORE) == VerdictPage()


  test "each act counts its calls, and what its work asked of browser":
    let (frame, press) = (BEFORE.find("drawFrame of probed_page").counts,
      BEFORE.find("pressButton of probed_page").counts)
    check BEFORE.costs.len == 2
    check (frame[CountPage.Calls], press[CountPage.Calls]) == (11, 3)
    check frame[CountPage.Layouts] == 11 and press[CountPage.Layouts] == 3
    check frame[CountPage.Nodes] == 0 and press[CountPage.Nodes] == 6  # element and its text
    check frame[CountPage.WordsMiddle] > 0 and frame[CountPage.Copies] == 0


  test "each fault raises counts that name it, and no other act gets dearer by it":
    for fault, counts in LUT_COUNTS_BY_FAULT:
      checkpoint fault
      let verdict = guardPage(PATH_PROBES, build(fault), BEFORE)
      check verdict.cheaper.len == 0 and verdict.builds.len == 0
      check verdict.dearer.allIt(it.name == "drawFrame of probed_page")
      var raised: set[CountPage]
      for change in verdict.dearer: raised.incl change.count
      check raised == counts


  test "rule of style that touches more elements is told by them alone":
    # Both pages run one script, and turn outline of box, or of each element in it.
    #   Program turns it once more between two counts, and nobody counts that.
    proc hostRuled(name, rule: string, more = ""): Host =
      ## Give host of page with that rule of style.
      hostWith(name, "<style>b { display: block; } " & rule & " { outline: 1px solid; }</style>" &
        "<div>" & "<b>b</b>".repeat(100) & """</div><script>globalThis.turnBox = () => {
          document.querySelector("div").classList.toggle("on");
        };</script>""" & more)
    let
      narrow = takeBaselinePage(PATH_STYLED, hostRuled("narrow", ".on"))
      dearer = guardPage(PATH_STYLED, hostRuled("wide", ".on b"), narrow).dearer
    check narrow.costs[0].counts[CountPage.ElementsStyled] == 3
    check dearer.mapIt((it.name, it.count, it.after)) ==
      @[("turnCounted of styled", CountPage.ElementsStyled, 3 * 100)]
    for mark in ["tallierOpen", "tallierClose"]:
      check "must leave marks" in told(PATH_STYLED, hostRuled("marking", ".on", "<script>" &
        "console.timeStamp('" & mark & "');</script><script>const turn = turnBox;" &
        "turnBox = () => { turn(); console.timeStamp('" & mark & "'); };</script>"))


  test "styles that layout works out itself count too, with each of their elements":
    # Each rule asks for what nobody knows before layout: width of box, or room that element has.
    #   Engine counts pass of first one, and none of second one (found by reviewer).
    #   It works out each element of second one twice, as it tries place and as it takes one.
    for (name, style, count) in [
      ("contained", """div { container-type: inline-size; }
        @container (min-width: 400px) { b { outline: 1px solid; } }""", 100),
      ("fallen_back", """b { position: absolute; width: 400px; position-try-fallbacks: --less; }
        @position-try --less { width: 100px; }""", 200),
    ]:
      checkpoint name
      let counts = takeBaselinePage(PATH_STYLED, hostWith(name, """<style>
        div { position: relative; width: 300px; height: 100px; } .on { width: 500px; }
        """ & style & "</style><div>" & "<b>b</b>".repeat(100) & """</div><script>
          globalThis.turnBox = () => { document.querySelector("div").classList.toggle("on"); };
        </script>""")).costs[0].counts
      check (counts[CountPage.Styles], counts[CountPage.Layouts]) == (3 * 2, 3)
      check counts[CountPage.ElementsStyled] == 3 * (1 + count)


  test "frame and window of page count as page does, and picture of SVG counts nowhere":
    # Each holds document of its own, and browser lays out picture as it draws (found by reviewer).
    #   Work in frame leaves its layout to browser.
    for (name, work, count) in [
      ("framed", "inside.classList.toggle('on');", 3),
      ("pictured", "room.drawImage(picture, 0, 0, 60 + turns, 60 + turns);", 0),
      ("windowed", "beside.style.width = `${turns}px`; beside.offsetHeight;", 3),
    ]:
      checkpoint name
      var host = hostWith(name, """<canvas></canvas>
        <iframe srcdoc="<style>.on { width: 50px; }</style><p>Text</p>"></iframe><script>
          const picture = new Image(), text = "<text x='1' y='5'>hi</text>";
          const room = document.querySelector("canvas").getContext("2d");
          const other = open("about:blank", "", "popup,width=200,height=200");
          const beside = other.document.body.appendChild(other.document.createElement("p"));
          let turns = 0, inside = null;
          picture.src = "data:image/svg+xml," + encodeURIComponent(
            `<svg xmlns="http://www.w3.org/2000/svg" width="100%" height="100%">${text}</svg>`);
          globalThis.turnBox = () => {
            inside ??= document.querySelector("iframe").contentDocument.querySelector("p");
            turns += 1;
            """ & work & """
          };</script>""")
      host.arguments.add "--disable-popup-blocking"
      let counts = takeBaselinePage(PATH_STYLED, host).costs[0].counts
      check (counts[CountPage.Styles], counts[CountPage.Layouts]) == (count, count)


  test "worker that collects its own garbage changes no count of nodes":
    # Worker and page share one process, and each tells trace of its garbage (found by reviewer).
    let counts = takeBaselinePage(PATH_STYLED, hostWith("collected", """<script>
      const work = `const { port1, port2 } = new MessageChannel();
        port1.onmessage = () => { gc({ type: "minor" }); port2.postMessage(0); };
        port2.postMessage(0);`;
      for (let number = 0; number < 3; number += 1) {
        new Worker(URL.createObjectURL(new Blob([work])));
      }
      globalThis.turnBox = () => { document.body.append(document.createElement("b")); };
      </script>""")).costs[0].counts
    check counts[CountPage.Nodes] == 3


  test "picture that browser draws while page is stopped counts in no call":
    # Menu covers text, so text comes under pointer as menu goes, and next picture styles it anew.
    #   Script runs many routines, so read of their counts takes longer than that picture does.
    var script = ""
    for number in 1..ROUTINES: script.add "const f" & $number & " = (a) => a > " & $number &
      " ? 1 : 2;\n"
    script.add "const runAll = () => {\n"
    for number in 1..ROUTINES: script.add "f" & $number & "(3);\n"
    let
      host = hostWith("hidden", """<style>
        body, p { margin: 0; } p:hover::before { content: "x"; } [hidden] { display: none; }
        div { position: fixed; inset: 0; } div:focus-within { outline: 1px solid; }
        </style><p>Text</p><div hidden><input></div><script>""" & script & """};
        const menu = document.querySelector("div");
        globalThis.showMenu = () => { menu.hidden = false; menu.firstChild.focus(); };
        globalThis.hideMenu = () => { menu.hidden = true; runAll(); };</script>""")
      hidden = takeBaselinePage(PATH_HIDDEN, host)
      hiding = hidden.find("hideCounted of hidden").counts
      nothing = hidden.find("passNothing of hidden").counts
    for count in DRAWING: check (hiding[count], nothing[count]) == (hiding[CountPage.Calls], 0)
    check (hiding[CountPage.Nodes], nothing[CountPage.Nodes]) == (0, 0)


  test "clock moves by hand alone, and mark takes routine of each shape":
    # Program raises where clock breaks its law, or where marked routine gives other result.
    let clocked = takeBaselinePage(PATH_CLOCKED, Host(chromium: BROWSER))
    var names: seq[string]
    for cost in clocked.costs:
      names.add cost.name
      check cost.counts[CountPage.Copies] == 0 and cost.counts[CountPage.Words] > 0
    check names == @["countDown of clocked", "countUp of clocked", "fill of clocked",
      "fill of clocked#2", "first of clocked", "join of clocked", "leaveCrowd of clocked",
      "leaveNodes of clocked", "passNothing of clocked", "shown of clocked", "turnHot of clocked",
      "walkDrawn of clocked"]
    # Routine that ran once has its one call in each figure, and guard tells rise of it once.
    let once = clocked.find("countDown of clocked").counts
    check once[CountPage.Calls] == 1 and once[CountPage.WordsMost] == once[CountPage.Words]
    var dearer = clocked
    for count in CountPage.Words..CountPage.WordsMost: inc dearer.costs[0].counts[count]
    check compare(clocked, dearer).dearer.mapIt(it.count) == @[CountPage.Words]
    check clocked.find("fill of clocked").counts[CountPage.Calls] == 2
    check guardPage(PATH_CLOCKED, Host(chromium: BROWSER), clocked) == VerdictPage()


  test "start of tally reads clock that guard holds few times, first start too":
    # Program raises where start searches that clock for its step.
    let started = takeBaselinePage(PATH_STARTED, Host(chromium: BROWSER))
    check started.find("startTally of started").counts[CountPage.Calls] == 3


  test "call pays for its own work alone, and not for clock, garbage or layout of work before it":
    let
      clocked = takeBaselinePage(PATH_CLOCKED, Host(chromium: BROWSER))
      nothing = clocked.find("passNothing of clocked").counts
      leaving = clocked.find("leaveNodes of clocked").counts
    check nothing[CountPage.CallsInside] == 1 and nothing[CountPage.Layouts] == 0
    check clocked.find("turnHot of clocked").counts[CountPage.CallsInside] == 3 * 3_000_001
    check clocked.find("leaveCrowd of clocked").counts[CountPage.Nodes] == 4_000
    check leaving[CountPage.Calls] == 14
    check leaving[CountPage.Nodes] == 14 * 4_000


  test "guard raises where it would hold less than its reader thinks":
    let host = build("None")
    for (flags, words) in [
      (" -d:is_idle", "got none for `neverRun of probed_page`"),
      (" -d:is_nested", "got `drawFrame of probed_page` in `drawTwice of probed_page`"),
      (" -d:is_raising", "Probe raised on purpose."),
      (" -d:is_bare", "must mark routine"),
      (" -d:is_async", "Marked routine must be done as it returns, so it is not `async`."),
      (" -d:is_waiting", "Marked routine must be done as it returns, so it is not `async`."),
      (" -d:is_late", "Marked routine must run before its program ends, so give program that"),
    ]:
      checkpoint flags
      check words in told(PATH_PROBES, host, flags)
    check "must open" in told(PATH_PROBES, Host(chromium: BROWSER, page: FOLDER / "none.html"))
    check "must answer" in told(PATH_PROBES, Host(chromium: FOLDER / "none", page: host.page))
    check "must take command" in told(PATH_PROBES, Host(chromium: BROWSER, width: 20_000_000))
    var bare: Host
    bare.chromium = BROWSER
    check "Window must have size" in told(PATH_PROBES, bare)
    for argument in ["--js-flags=--no-opt", "-js-flags=--no-opt", "--user-data-dir=/tmp"]:
      check "Options of tallier must stay" in
          told(PATH_PROBES, Host(chromium: BROWSER, arguments: @[argument]))


  test "page whose counts move between two fresh browsers gives no baseline, and no finding":
    let
      host = hostWith("drawing", "<script>addEventListener('click', () => { let left = " &
        "crypto.getRandomValues(new Uint16Array(1))[0]; while (left > 0) left -= 1; })</script>")
      words = "Page must count same in each fresh browser; got `"
    check words in told(PATH_PROBES, host)
    try:
      discard guardPage(PATH_PROBES, host, BEFORE)
      check false
    except ValueError as error: check words in error.msg


  test "program waits for page between its calls, and each later call counts":
    # Worker answers with one row more each time, so each draw makes more nodes.
    const answering = """<p id="size"></p><script>
      const worker = new Worker(URL.createObjectURL(new Blob([
        "let asked = 0; onmessage = () => { asked += 1; postMessage(asked); }"])));
      let settle = () => {};
      worker.onmessage = ({ data }) => {
        requestAnimationFrame(() => {
          for (let row = 0; row < data; row += 1) {
            document.body.append(document.createElement("p"));
          }
        });
        globalThis.ANSWERS = data;
        settle();
      };
      addEventListener("click", () => worker.postMessage(0));
      Object.assign(globalThis, {
        answered: () => new Promise((resolve) => { settle = resolve; }),
        askSize: () => {
          new ResizeObserver(() => { globalThis.IS_SIZED = true; })
            .observe(document.querySelector("#size"));
        },
        IS_SIZED: false,
      });
    </script>"""
    var host = hostWith("answering", answering)
    let
      awaited = takeBaselinePage(PATH_AWAITED, host)
      drawn = awaited.find("drawAnswer of awaited").counts
    check awaited.find("pressButton of awaited").counts[CountPage.Calls] == 3
    check (drawn[CountPage.Calls], drawn[CountPage.Nodes]) == (3, 1 + 2 + 3)
    check awaited.find("drawLate of awaited").counts[CountPage.Calls] == 1

    # Object in place of worker, from script before those of page, costs page nothing more.
    var standing = host
    standing.script = FOLDER / "standing.js"
    writeFile(standing.script, """
      if (Date.now() !== 1700000000000) throw new Error("Clock must come first.");
      globalThis.Worker = class {
        asked = 0;
        postMessage() {
          this.asked += 1;
          queueMicrotask(() => this.onmessage({ data: this.asked }));
        }
      };""")
    let stood = takeBaselinePage(PATH_AWAITED, standing)
    check stood.costs == awaited.costs and stood.tracer == awaited.tracer & " standing.js"
    writeFile(standing.script, "throw new Error('Script broke.');")
    check "Script broke." in told(PATH_AWAITED, standing)
    writeFile(standing.script, "// \xE9")
    check "must be UTF-8" in told(PATH_AWAITED, standing)

    # Script of page counts, also where text of first script is same.
    const summing = "addEventListener('click', () => { for (let at = 0; at < 9; at += 1) at; });"
    writeFile(standing.script, summing)
    var twin = hostWith("twin", "<script>" & summing & "</script>")
    let alone = takeBaselinePage(PATH_PROBES, twin)
    twin.script = standing.script
    check takeBaselinePage(PATH_PROBES, twin).costs == alone.costs
    check alone.find("pressButton of probed_page").counts[CountPage.Words] >
      BEFORE.find("pressButton of probed_page").counts[CountPage.Words]
    check "Probe raised after its wait." in told(PATH_AWAITED, host, " -d:is_raising")
    check "Question raised." in told(PATH_AWAITED, host, " -d:is_doubting")
    check "must be given to `followProgram`" in told(PATH_AWAITED, host, " -d:is_alone")

    # Page that leaves in wait, or raises, says so.
    var failing = hostWith("leaving_late", answering & """<script>
      worker.addEventListener("message", () => location.reload());
    </script>""")
    check "left for" in told(PATH_AWAITED, failing)
    failing = hostWith("raising_late", answering & """<script>
      worker.onmessage = () => { throw new Error("Answer broke."); };
    </script>""")
    failing.seconds = 3
    check "Page raised `Error: Answer broke." in told(PATH_AWAITED, failing)

    # Garbage takes nodes along, so nobody counts those where engine collected some.
    let
      collecting = hostWith("collecting_press", answering & """<script>
        addEventListener("click", () => gc());
      </script>""")
      collected = takeBaselinePage(PATH_AWAITED, collecting)
    check collected.find("pressButton of awaited").uncounted == {CountPage.Nodes}
    check collected.find("drawAnswer of awaited").uncounted == {}

    # Wait that never ends is refused, also in page that asks for file after file meanwhile.
    host.seconds = 3
    check "or program waits for what never comes" in told(PATH_AWAITED, host, " -d:is_never")
    host = hostWith("asking", answering & """<script>
      const ask = () => fetch("data:,a").then(ask);
      addEventListener("click", ask, { once: true });
    </script>""")
    host.seconds = 3
    check "must come to rest within `3` s" in told(PATH_AWAITED, host, " -d:is_never")


  test "count between two moments holds what page does with its answer, and nothing of program":
    proc hostAnswering(name, drawing: string): Host =
      ## Give host of page that asks its worker, and draws by so much script as answer comes.
      hostWith(name, """<ul id="answers"></ul><script>
        const worker = new Worker(URL.createObjectURL(
          new Blob(["onmessage = () => postMessage(0)"])));
        const answers = document.querySelector("#answers");
        // Page of Nim copies value by routine of this name; script here has no address of its own.
        const copy = (0, eval)("(function nimCopy(row) { return row; })");
        let asked = 0;
        addEventListener("click", async ({ target }) => {
          asked += 1;
          target.setAttribute("aria-busy", "true");
          await new Promise((resolve) => { worker.onmessage = resolve; worker.postMessage(0); });
          for (let row = 0; row < asked; row += 1) """ & drawing & """
          target.setAttribute("aria-busy", "false");
        });
      </script>""")
    const drawing = "answers.append(copy(document.createElement('li')));"
    let
      before = takeBaselinePage(PATH_ANSWERED, hostAnswering("drawing", drawing))
      counts = before.find("drawAnswer of answered").counts
      more = before.find("drawMore of answered").counts
    # Button copies one value more at each press, by script that each page here ends in.
    check (counts[CountPage.Calls], counts[CountPage.Copies]) == (4, 1 + 2 + 3 + 4 + 4)
    check counts[CountPage.CallsInside] > counts[CountPage.Copies]
    check more[CountPage.Words] > 0 and more[CountPage.Nodes] == 1 and more[CountPage.Layouts] == 1
    check counts[CountPage.WordsFirst] < counts[CountPage.WordsMiddle]
    check counts[CountPage.WordsMiddle] < counts[CountPage.WordsMost]
    check counts[CountPage.Nodes] > 0
    check before.costs.mapIt((it.name, it.uncounted)) == @[
      ("drawAnswer of answered", DRAWING), ("drawMore of answered", {}),
      ("drawOwn of answered", DRAWING), ("leaveBlock of answered", DRAWING)]

    # Program counts no word there, but node that it makes; block that is left early counts too.
    let own = before.find("drawOwn of answered").counts
    check (own[CountPage.Words], own[CountPage.Nodes]) == (0, 1)
    check before.find("leaveBlock of answered").counts[CountPage.Calls] == 3

    # Work that page adds in turn of its answer is told by its name.
    let dearer = guardPage(PATH_ANSWERED, hostAnswering("drawing_twice", "{ " & drawing & " " &
      drawing & " }"), before).dearer
    check dearer.allIt(it.name == "drawAnswer of answered")
    for count in [CountPage.Words, CountPage.Nodes]: check dearer.anyIt(it.count == count)

    # Count that would hold less than its reader thinks is refused.
    let host = hostAnswering("drawing", drawing)
    for (flags, words) in [
      (" -d:is_nested", "got `pressMarked of answered` in `drawAnswer of answered`"),
      (" -d:is_twice", "got `askPage of answered` in `askPage of answered`"),
      (" -d:is_open", "got `askPage of answered` open"),
      (" -d:is_alone", "Each wait must end before its program"),
      (" -d:is_late", "got `drawAnswer of answered` after it"),
    ]:
      check words in told(PATH_ANSWERED, host, flags)
    let collected = takeBaselinePage(
      PATH_ANSWERED, hostAnswering("collecting", "{ " & drawing & " gc(); }"))
      .find("drawAnswer of answered")
    check collected.uncounted == DRAWING + {CountPage.Nodes}
    check collected.counts[CountPage.Nodes] == 0 and collected.counts[CountPage.Copies] > 0

    # Refusal tells error of page too, since that one came first.
    let failing = hostWith("raising_press", """<script>
      addEventListener("click", () => { throw new Error("Press broke."); });
    </script>""")
    let both = told(PATH_ANSWERED, failing, " -d:is_twice")
    check "must hold no other one" in both and "Page raised `Error: Press broke." in both


  test "load of page counts where program asks for it, with its last picture and own marks alone":
    # Page copies value for each row, and once more in promise, for own marks, and at picture.
    #   Its long loop makes task that browser tells as slow. List of kinds can be `Set` too.
    proc hostLoading(name: string, rows: int): Host =
      ## Give host of page that draws so many rows as it opens, and has no script where it has none.
      let path = FOLDER / name & ".html"
      result = Host(chromium: BROWSER, page: path)
      writeFile(path, "<!DOCTYPE html><button>Add</button><ul id=\"rows\"></ul>")
      if rows > 0: writeFile(path, readFile(path) & """<script>
        const copy = (0, eval)("(function nimCopy(row) { return row; })");
        const hear = (list) => {
          for (const { entryType } of list.getEntries()) {
            if (entryType !== "mark") throw new Error("Page heard of `" + entryType + "`.");
            copy(0);
          }
        };
        const kinds = PerformanceObserver.supportedEntryTypes.filter((kind) => kind !== "mark");
        for (const type of kinds) new PerformanceObserver(hear).observe({ type, buffered: true });
        new PerformanceObserver(hear).observe({ entryTypes: new Set(kinds) });
        performance.mark("before");
        new PerformanceObserver(hear).observe({ type: "mark", buffered: true });
        new PerformanceObserver(hear).observe({ entryTypes: [...kinds, "mark"] });
        performance.mark("opened");
        try {
          new PerformanceObserver(hear).observe({ entryTypes: "mark" });
          throw new Error("Page must read list.");
        } catch (error) { if (!(error instanceof TypeError)) throw error; }
        for (let at = 0; at < 5e6; at += 1) at;
        const rows = document.querySelector("#rows");
        for (let row = 0; row < """ & $rows & """; row += 1) rows.append(copy("row"));
        Promise.resolve(0).then(copy);
        new ResizeObserver(() => { copy(0); }).observe(rows);
      </script>""")
    let
      host = hostLoading("loading", 10)
      loaded = takeBaselinePage(PATH_LOADED, host)
      load = loaded.find("openPage of loaded")
      silent = takeBaselinePage(PATH_LOADED, hostLoading("silent", 0)).find("openPage of loaded")
    check (load.counts[CountPage.Calls], load.counts[CountPage.Copies]) == (1, 10 + 1 + 3 + 1)
    check (silent.counts[CountPage.CallsInside], silent.counts[CountPage.Words]) == (0, 0)
    check load.counts[CountPage.WordsMost] == load.counts[CountPage.Words]
    check load.uncounted == DRAWING + {CountPage.Nodes}

    # Program that waits gets same load, and page of several documents has none that is whole.
    check takeBaselinePage(PATH_LOADED, host, FLAGS_DEFAULT & " -d:is_waiting")
      .find("openPage of loaded") == load
    let leaving = hostWith("leaving", "<script>location.replace(\"loading.html\");</script>")
    check "got `2` of them" in told(PATH_LOADED, leaving)

    # Count of load moves no other one, and more work in it is told by its name.
    check takeBaselinePage(PATH_LOADED, host, FLAGS_DEFAULT & " -d:is_pressing").costs ==
      loaded.costs.filterIt(it.name == "pressButton of loaded")
    let dearer = guardPage(PATH_LOADED, hostLoading("loading_more", 20), loaded).dearer
    check dearer.allIt(it.name == "openPage of loaded")
    for count in [CountPage.Words, CountPage.Copies]: check dearer.anyIt(it.count == count)

    # Page has one load, and library has none.
    for (flags, words) in [
      (" -d:is_twice", "got `openAgain of loaded` after `openPage of loaded`"),
      (" -d:is_nested", "got `openPage of loaded` in `askPage of loaded`"),
    ]:
      check words in told(PATH_LOADED, host, flags)
    check "`page` of host must open one" in told(PATH_LOADED, Host(chromium: BROWSER))


  test "input reaches page as that of person, and its drag captures pointer":
    # Page makes one node for each move of each finger or button that it holds, and three at focus.
    #   Press of button opens panel under pointer, and browser then tells panel of it by itself.
    #   Its own routine of same name as that of guard changes nothing.
    let
      sent = takeBaselinePage(PATH_SENT, hostWith("sent", """<style>
          body { margin: 0; } #view, #first { width: 600px; height: 200px; touch-action: none; }
          #press, #panel, #tap { position: absolute; top: 200px; width: 90px; height: 90px; }
          #press, #panel { left: 0; } #tap { left: 200px; }
        </style><div id="view"></div><div id="press"></div><div id="tap"></div>
        <textarea id="first" style="margin-top: 90px"></textarea><input id="second"><script>
        function tallierInput() { throw new Error("Page asked for no input."); }
        const view = document.querySelector("#view"), held = new Set();
        const press = document.querySelector("#press");
        const mark = () => { view.append(document.createElement("i")); };
        view.addEventListener("pointerdown", ({ pointerId }) => {
          view.setPointerCapture(pointerId);
          held.add(pointerId);
        });
        view.addEventListener("pointermove", ({ pointerId, buttons }) => {
          if (held.has(pointerId)) for (let made = 0; made < buttons; made += 1) mark();
        });
        view.addEventListener("wheel", ({ deltaY, clientX }) => {
          if (deltaY === 120 && clientX === 100) mark();
        });
        view.addEventListener("pointerup", ({ pointerId }) => { held.delete(pointerId); });
        press.addEventListener("click", () => {
          mark();
          const panel = document.createElement("div");
          panel.id = "panel";
          panel.addEventListener("mouseenter", () => { mark(); panel.remove(); });
          document.body.append(panel);
        });
        const tap = document.querySelector("#tap");
        tap.addEventListener("click", mark);
        tap.addEventListener("dblclick", () => { throw new Error("Tap joined other one."); });
        const first = document.querySelector("#first");
        let is_down = false;
        addEventListener("click", () => { if (is_down) mark(); });
        first.addEventListener("keydown", ({ key, code, keyCode, shiftKey }) => {
          if (key === "w") {
            is_down = true;
            first.addEventListener("keyup", () => { is_down = false; }, { once: true });
          }
          if (key === "C" && code === "KeyC" && keyCode === 67 && shiftKey) {
            mark();
            first.addEventListener("keyup", mark, { once: true });
          }
        });
        document.querySelector("#second").addEventListener("focus", () => {
          for (let made = 0; made < 3; made += 1) mark();
        });
      </script>"""))
      nodes = sent.costs.mapIt((it.name, it.counts[CountPage.Nodes]))
      still = sent.find("moveFocusBack of sent").counts
    check nodes == @[("clickMouse of sent", 2 * (1 + 1 + 1)), ("dragMouse of sent", 2 * 10),
      ("dragRight of sent", 2 * 10), ("holdKey of sent", 1 + 1), ("letKey of sent", 1),
      ("moveFocus of sent", 3),
      ("moveFocusBack of sent", 0), ("pinchFingers of sent", 2 * 2 * 3),
      ("tapFinger of sent", 2), ("turnWheel of sent", 1), ("typeCapital of sent", 1 + 1 + 1)]
    check (still[CountPage.CallsInside], still[CountPage.Words]) == (0, 0)
    for (flags, words) in [
      (" -d:is_unnamed", "Key must be letter"), (" -d:is_nowhere", "Browser must take input"),
      (" -d:is_outside", "Press must hit window"), (" -d:is_beside", "Press must hit window"),
      (" -d:is_held", "One button must be released"),
      (" -d:is_reaching", "Page must send input alone"),
      (" -d:is_alone", "must be given to `followProgram`"),
    ]:
      check words in told(PATH_SENT, build("None"), flags)

    # Page hears same fields as from person: button and those that are held, code, shift, and way.
    let heard = told(PATH_SENT, hostWith("telling", """<style>
        body { margin: 0; } #first { position: absolute; top: 330px; }
      </style><div id="tap"></div><textarea id="first"></textarea><input><script>
        const tell = (type, name) => addEventListener(type, (event) => {
          document.title += [type, ...name(event)].join(" ") + ",";
        });
        for (const type of ["pointerdown", "pointerup", "pointermove"]) {
          tell(type, ({ button, buttons }) => [button, buttons]);
        }
        for (const type of ["keydown", "keyup"]) {
          tell(type, ({ code, shiftKey }) => [code, shiftKey]);
        }
        tell("wheel", ({ deltaX, deltaY }) => [deltaX, deltaY]);
      </script>"""), " -d:is_telling")
    for words in [
      "pointerdown 0 1,", "pointerup 0 0,pointermove -1 0,", "pointerdown 2 2,", "pointerup 2 0,",
      "wheel 0 120,wheel 0 -120,", "keydown Space false,", "keyup Digit1 false,",
      "keydown KeyC true,keyup KeyC true,", "keydown Tab true,keyup Tab true,",
    ]:
      check words in heard


  test "scroll by key or finger ends with its input, and page of list that opens counts nowhere":
    let
      scrolled = takeBaselinePage(PATH_SCROLLED, hostWith("scrolling", """<style>
          body { margin: 0; height: 9000px; } select { position: fixed; top: 0; left: 0; }
        </style><select><option>first</option><option>second</option></select><script>
          addEventListener("scroll", () => { document.body.append(document.createElement("i")); });
        </script>"""))
      nodes = scrolled.costs.mapIt((it.name, it.counts[CountPage.Nodes]))
    check nodes[1..2] == @[("dragPage of scrolled", 10), ("turnPage of scrolled", 1)]


  test "clock of tallier counts nowhere, also in page inside page":
    # Call makes element of each kind, by same count of words.
    #   Browser lays page inside page out by itself, so its other counts can move.
    var words: seq[int]
    for name in ["div", "iframe"]:
      let ran = runInPage("const work = () => document.body.append(document.createElement('" &
        name & "')); function make() { tallierOpen(); work(); tallierClose(); } make();",
        build("None"))
      check ran.failures.len == 0 and ran.calls.len == 1
      words.add ran.calls[0].words
    check words[0] > 0 and words[0] == words[1]


  test "guard raises where page fails, though page itself says nothing":
    # Each page would else give counts of less work than person sees.
    const pressed = "<script>addEventListener('click', "
    for (name, before, words) in [
      ("raising", "<script>throw new Error('Page raised.')</script>", "Page raised."),
      ("lost", "<script src=\"gone.js\"></script>", "gone.js"),
      ("plain", "<link rel=\"stylesheet\" href=\"gone.css\">", "gone.css"),
      ("module", "<script type=\"module\" src=\"raising.html\"></script>", "raising.html"),
      ("handler", pressed & "() => { throw new Error('Handler raised.'); })</script>",
        "Handler raised."),
      ("promise", pressed & "async () => { throw new Error('Promise raised.'); })</script>",
        "Promise raised."),
      ("reload", pressed & "() => location.reload())</script>", "left for"),
      ("back", pressed & "() => history.back())</script>", "must stand until its program ends"),
      ("endless", pressed & "() => { for (;;); })</script>", "must tell something within `2`"),
    ]:
      checkpoint name
      var host = hostWith(name, before)
      if name == "endless": host.seconds = 2
      check words in told(PATH_PROBES, host)


  test "page of server needs each script and style, and no other file":
    var
      server = newSocket()
      thread: Thread[Served]
    server.setSockOpt(OptReuseAddr, true)
    server.bindAddr(address = "127.0.0.1")
    server.listen
    let address = "http://127.0.0.1:" & $server.getLocalAddr[1] & "/"
    createThread(thread, serve, (server.getFd, FOLDER))
    let silent = newSocket()  # As browser holds spare connection.
    silent.connect("127.0.0.1", server.getLocalAddr[1])
    for (name, status) in [("gone.js", "404"), ("broken.js", "500")]:
      let page = hostWith("without_" & name, "<script src=\"" & name & "\"></script>").page
      check "status `" & status & "`" in
          told(PATH_PROBES, Host(chromium: BROWSER, page: address & page.lastPathPart))

    # Stream that never ends holds nobody, as page opens and as its program ends.
    discard hostWith("served", "<img src=\"gone.png\"><iframe src=\"served_inner.html\">" &
      "</iframe><script>new EventSource('events'); fetch('gone.json')</script>")
    writeFile(FOLDER / "served_inner.html", "<!DOCTYPE html><p>Inner</p>")
    let host = Host(chromium: BROWSER, page: address & "served.html", seconds: 20)
    check takeBaselinePage(PATH_PROBES, host).costs.len == 2
    check runInPage("fetch('events')", host).failures.len == 0

    # Page inside page can go elsewhere, since outer one stands.
    check runInPage("document.querySelector('iframe').contentWindow.location = 'gone.html'", host)
      .failures.len == 0
    silent.close
    discard shutdown(server.getFd, SHUT_RDWR)
    joinThread(thread)
    server.close


  test "page that moves in its own document, opens tab or saves file, stands":
    let host = hostWith("saving", """<a id="save" download="a.txt" href="data:,a">Save</a>
      <a id="next" href="#rows">Rows</a><script>
      let presses = 0;
      addEventListener("click", (event) => {
        if (event.target.localName !== "button") return;
        const next = document.querySelector("#next");
        if (++presses === 1) next.click();
        if (presses === 2) {
          history.pushState({}, "", "#other");
          next.dispatchEvent(new MouseEvent("click", { ctrlKey: true }));
        }
        if (presses === 3) document.querySelector("#save").click();
      });
    </script>""")
    check takeBaselinePage(PATH_PROBES, host).costs.len == 2


  test "page does all that it opens with before first call, in each browser":
    # Script that comes late asks for next one, and messages follow each other.
    writeFile(FOLDER / "late.js", "const next = document.createElement('script'); " &
      "next.src = 'later.js'; document.body.append(next);")
    writeFile(FOLDER / "later.js", "globalThis.PARTS += 1;")
    let host = hostWith("late", """<script>
      globalThis.PARTS = 0;
      debugger;
      addEventListener("load", () => {
        const script = document.createElement("script");
        script.src = "late.js";
        document.body.append(script);
        debugger;
        const { port1, port2 } = new MessageChannel();
        let left = 100;
        port1.onmessage = () => {
          if (--left > 0) port2.postMessage(0); else globalThis.PARTS += 1;
        };
        port2.postMessage(0);
      });
      addEventListener("click", () => {
        if (globalThis.PARTS !== 2) throw new Error(`Page has ${globalThis.PARTS} parts.`);
      });
    </script>""")
    for _ in 0..<6: check takeBaselinePage(PATH_PROBES, host).costs.len == 2


  test "error that page catches later stops nobody":
    writeFile(FOLDER / "caught.js", "failed.catch(() => {});")
    let host = hostWith("catching", """<script>
      const failed = Promise.reject(new Error("Caught later.")), script =
        document.createElement("script");
      script.src = "caught.js";
      document.head.append(script);
    </script>""")
    check takeBaselinePage(PATH_PROBES, host).costs.len == 2


  test "file whose end browser never tells holds nobody, and page that never rests is refused":
    # Browser tells end of script of worker, and of page inside page, to each of them alone.
    writeFile(FOLDER / "framed.html", "<!DOCTYPE html><p>Framed</p>")
    var host = hostWith("working", """<iframe sandbox src="framed.html"></iframe><script>
      new Worker(URL.createObjectURL(new Blob(["postMessage(1)"]))).onmessage = () => {};
    </script>""")
    host.seconds = 20
    check takeBaselinePage(PATH_PROBES, host).costs.len == 2

    # Each file that came asks for next one here, so browser always has something to tell.
    host = hostWith("restless", """<script>
      const ask = () => {
        const script = document.createElement("script");
        script.src = "empty.js";
        script.onload = ask;
        document.head.append(script);
      };
      ask();
    </script>""")
    writeFile(FOLDER / "empty.js", "")
    host.seconds = 3
    check "must come to rest within `3`" in told(PATH_PROBES, host)


  test "page opens by path that holds any sign":
    check takeBaselinePage(PATH_PROBES, hostWith("odd #1?%20&é", "")).costs.len == 2


  test "page reads language, zone of time and screen that no machine changes":
    let
      names = ["LANG", "LANGUAGE", "LC_ALL", "TZ"]
      before = names.mapIt(getEnv(it))
      host = hostWith("placed", "<script>addEventListener('click', () => { const seen = " &
        "[navigator.language, new Date(0).getTimezoneOffset(), devicePixelRatio, " &
        "document.hasFocus()].join(' '); " &
        "if (seen !== 'en-US 0 1 true') throw new Error(`Page reads ${seen}.`); })</script>")
    for (name, value) in names.zip(["de_DE.UTF-8", "de", "de_DE.UTF-8", "Asia/Tokyo"]):
      putEnv(name, value)
    check takeBaselinePage(PATH_PROBES, host).costs.len == 2
    for (name, value) in names.zip(before):
      if value.len > 0: putEnv(name, value) else: delEnv(name)


  test "page that is gone ends guard, and nobody waits for it":
    # Script stands for browser whose engine has little memory, so page is gone soon.
    let small = FOLDER / "small"
    writeFile(small, "#!/bin/sh\nexec " & quoteShell(BROWSER) & " \"$@\" " &
      quoteShell("--js-flags=" & FLAGS_ENGINE & " --max-old-space-size=40") & "\n")
    setFilePermissions(small, {fpUserRead, fpUserExec})
    check "it is gone" in
        told(PATH_PROBES, Host(chromium: small, page: build("None").page), " -d:is_greedy")


  test "animation of page stands still, so it changes no count":
    let
      host = hostWith("moving", "<style>@keyframes grow { to { width: 900px } } " &
        "button { width: 90px; animation: grow 50ms infinite alternate }</style>")
      moving = takeBaselinePage(PATH_PROBES, host)
    for _ in 0..<3: check guardPage(PATH_PROBES, host, moving) == VerdictPage()
    check moving.find("drawFrame of probed_page").counts == BEFORE.find("drawFrame of probed_page")
      .counts


  test "page has window that its host names":
    var host = hostWith("sized", "<script>if (`${innerWidth} ${innerHeight}` !== '360 640') " &
      "throw new Error('Window has other size.')</script>")
    check "Window has other size." in told(PATH_PROBES, host)
    (host.width, host.height) = (360, 640)
    check takeBaselinePage(PATH_PROBES, host).costs.len == 2


  test "baseline names engine, browser and window, and one of other window is not compared":
    check BEFORE.compiler.startsWith("V8 ") and FLAGS_ENGINE in BEFORE.compiler
    check BEFORE.tracer.endsWith(
      " 1280x800 --disable-smooth-scrolling --font-render-hinting=none")
    var host = build("None")
    host.width = 360
    host.arguments = @["--force-dark-mode", "--lang=en-US"]
    let verdict = guardPage(PATH_PROBES, host, BEFORE)
    check verdict.builds.mapIt(it.part) == @["tracer"] and verdict.dearer.len == 0
    check " 360x800 " in verdict.builds[0].after
    check verdict.builds[0].after.endsWith(" --force-dark-mode --lang=en-US")


  test "command writes baseline of page, and guard finds nothing by it":
    let path = FOLDER / "costs.nim"
    discard run(quoteShellCommand(
      [COMMAND, "--chromium:" & BROWSER, "--page:" & build("None").page,
        PATH_PROBES, path]
    ))
    writeFile(FOLDER / "reader.nim", "import tallier/guards_page\nimport ./costs\n" &
      "stdout.write COSTS.toModule(" & PATH_PROBES.escape & ")\n")
    check run("nim c -r --hints:off --warnings:off --path:" & quoteShell(FOLDER_PROJECT / "src") &
      " --nimcache:" & quoteShell(FOLDER / "cache_reader") & " " &
      quoteShell(FOLDER / "reader.nim")) == readFile(path)
    check readFile(path) == BEFORE.toModule(PATH_PROBES)
    for option in [
      "--chromium:", "--page:", "--script:", "--page:" & build("None").page, "--script:" & path]:
      checkpoint option  # Page and script want browser, and option wants name.
      let (output, code) = execCmdEx(quoteShellCommand([COMMAND, option, PATH_PROBES, path]))
      check code == 2 and output.startsWith("Usage: ")
    let (output, code) = execCmdEx(quoteShellCommand([COMMAND, path, path]))
    check code == 2 and output.startsWith("Usage: ")  # Baseline would take place of program.


  test "guard that is killed or interrupted stops its browser, and leaves no folder":
    # Browser ends by itself once nobody reads it, so script that would not stands for it too.
    let
      pipe = FOLDER / "pipe"
      stubborn = FOLDER / "stubborn"
    discard run("mkfifo " & quoteShell(pipe))
    writeFile(stubborn, """#!/bin/sh
mkdir -p "$TMPDIR/profile/Default"
work() { n=0; while [ $((n += 1)) -lt 3000000 ]; do true > "$TMPDIR/profile/$1"; done; }
work child &
work parent
""")
    setFilePermissions(stubborn, {fpUserRead, fpUserExec})
    for (signal, chromium) in [(SIGKILL, BROWSER), (SIGINT, BROWSER), (SIGKILL, stubborn),
        (SIGINT, stubborn)]:
      checkpoint $signal & " " & chromium
      # Each process that guard starts holds pipe, so its end says that none runs any more.
      let
        guard = startProcess(
          "sh",
          args = ["-c", "exec 9>\"$1\"; shift; exec setsid \"$@\"", "sh", pipe, COMMAND,
            "--flags:-d:is_endless", "--chromium:" & chromium, "--page:" & build("None").page,
            PATH_PROBES, FOLDER / "never.nim"],
          options = {poUsePath, poStdErrToStdOut}
        )
        held = open(pipe)
        folder = getTempDir() / "tallier_page_" & $guard.processID
      while guard.running and not dirExists(folder / "profile" / "Default"): cpuRelax()
      check guard.running
      # Terminal interrupts whole group, and other signal hits guard alone.
      let target = if signal == SIGINT: -guard.processID else: guard.processID
      check posix.kill(Pid(target), signal) == 0
      discard guard.waitForExit
      check held.readAll == ""
      check isTidy()
      held.close
      guard.close


  test "guard that cannot start its browser leaves no folder":
    let path = getEnv("PATH")
    putEnv("PATH", FOLDER)  # Holds no `mkfifo`.
    expect OSError: discard runInPage("", Host(chromium: BROWSER))
    putEnv("PATH", path)
    check isTidy()


  test "browser that ends by itself leaves no folder, though its children write on":
    let failing = FOLDER / "failing"
    writeFile(failing, """#!/bin/sh
write() { n=0; while [ $((n += 1)) -lt 300000 ]; do mkdir -p "$TMPDIR/profile/$n"; done; }
write 3<&- 4>&- &
sleep 0.1
exit 1
""")
    setFilePermissions(failing, {fpUserRead, fpUserExec})
    for _ in 0..<3:
      check "Browser must answer; it ended" in told(PATH_PROBES, Host(chromium: failing))
      check isTidy()


  test "guard starts its browser where path of temporary files is long":
    # Browser names socket by that path, which holds 107 bytes.
    let folder = FOLDER_TEMPORARY / "long".repeat(30)
    createDir(folder)
    putEnv("TMPDIR", folder)
    let path = BROWSER.relativePath(getCurrentDir())  # Browser itself starts in other folder.
    check runInPage("", Host(chromium: path)).failures.len == 0
    putEnv("TMPDIR", FOLDER_TEMPORARY)
    removeDir(folder)


  test "browser stands where it stood, and no folder of guard is left":
    check symlinkExists(BROWSER) and fileExists(CHROMIUM)
    check isTidy()


removeDir(FOLDER)
