## Drive pages in headless Chromium, served from loopback, and gather what each one posts back.
##   Serve page at `/` and files of one root beside it, and start Chromium on page.
##   Then wait until page posts its end, Chromium exits, or `TIMEOUT_PAGE` passes.
##   Page reports through requests alone.
##   `POST /log` adds line, and `POST /done` ends run with exit code.
##   `POST` to any other path keeps body under that path.
##   So no shape of data stands between page and Nim beyond text (CONTRIBUTOR.md, Data).
##   Several pages run at once, each in Chromium, server and profile of its own (`runPages`).
##     One thread answers them all, since each server waits most of its time.
##   Sibling: `contributor/bangu/rictadni/tools/drive.nim`, whose logic this file takes.
##     Curator project imports no contributor project, and each drives its own pages, as D1 on
##         #1058 ruled (II.9).
##     Fix to one is finished only when other is checked.
##     This copy takes size of window too, runs several pages at once, and drops headers of server,
##         which no page here needs.
##
##   Chromium runs in process group of its own.
##   So end of run kills every process of group, then waits for each.
##   Then it deletes profile directory.
##     Chromium writes into profile after its first process exits.
##     So profile goes only after group ends; sibling records same trap.
##   On Linux this process is subreaper (`prctl(2)`).
##   So Chromium process whose parent died comes here, and its wait ends.
##     Cost: elsewhere, such process goes to `init`, and can race delete of profile.
##   `TIMEOUT_PAGE` bounds page that never posts its end.
##   Every other wait is wait for exit, and no wait is span of time alone.
##   Rejected: Playwright, which runs in Node; D1 on #859 chose drive in Nim for this domain.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[
  asyncdispatch, asynchttpserver, options, os, osproc, sequtils, strformat, strutils, tables, times
]
from std/posix import EINTR, errno, kill, Pid, SIGKILL, waitpid


type  #  Define page to run, what it posted, and its run while that lasts.
  Sheet* = object  ## Define one page to run, and size of its window in pixels of page.
    page*: string
    width*, height*: int

  RunPage* = object  ## Define what page posted during one run.
    lines*: seq[string]  ## Hold each line page logged, in order.
    posted*: Table[string, string]  ## Hold body page posted, by path.
    code*: int  ## Exit code page posted with its end; -1 where none came.
    is_done*: bool  ## Tell whether page posted its end.

  Visit = object  ## Define run of page that goes on: its server, its Chromium and its profile.
    run: ref RunPage
    server: AsyncHttpServer
    process: Process
    profile: string
    start: DateTime

const  #  Fix bounds, address, flags of Chromium and media types of drive.
  TIMEOUT_PAGE = initDuration(seconds = 300)
    ## Bound length of run of one page: far above page that loads, far below run that hangs
    ##     for good.
  ADDRESS_LOOPBACK = "127.0.0.1"  ## Address server binds; no other machine reaches it.
  BYTES_BODY_MAX = 1 shl 26  ## Bound size of body page may post, i.e. 64 MiB.
  FLAGS_CHROMIUM = [
    "--headless", "--no-sandbox", "--disable-gpu", "--disable-dev-shm-usage", "--no-first-run",
    "--no-default-browser-check", "--disable-extensions", "--mute-audio",
    "--font-render-hinting=none",
  ]
    ## Hold flags of every run: headless, and no part of browser that page does not need.
    ##   Last one keeps true width of each glyph, which headless browser else rounds (#2139).
  LUT_TYPE_BY_EXTENSION = {
    ".html": "text/html; charset=utf-8", ".js": "text/javascript; charset=utf-8",
    ".json": "application/json", ".woff2": "font/woff2", ".ttf": "font/ttf",
  }.toTable
    ## Hold media type of each file served beside page.

when defined(linux):
  let OPTION_SUBREAPER {.header: "<sys/prctl.h>", importc: "PR_SET_CHILD_SUBREAPER".}: cint
    ## Hold option of `prctl` that makes this process subreaper.

  proc prctl(option: cint, value: culong): cint {.importc, header: "<sys/prctl.h>".}
    ## Set option of this process.



#[ Server ]#

proc answerRequest(run: ref RunPage; request: Request; page, root: string) {.async.} =
  ## Answer one request: keep what page posts, serve page at `/`, serve file of root elsewhere.
  let path = request.url.path

  # Keep post of page: line, end, or body under its path.
  if request.reqMethod == HttpPost:
    case path
    of "/log": run.lines.add request.body
    of "/done":
      run.code = (try: request.body.strip.parseInt except ValueError: 1)
      run.is_done = true
    else: run.posted[path] = request.body
    await request.respond(Http204, "")
    return

  # Serve page itself.
  if path == "/":
    await request.respond(Http200, page, newHttpHeaders({"Content-Type":
        LUT_TYPE_BY_EXTENSION[".html"]}))
    return

  # Serve file of root, never above it.
  let file = root / path.strip(leading = true, trailing = false, chars = {'/'})
  if ".." in path or not file.fileExists:
    await request.respond(Http404, "")
    return
  let kind = LUT_TYPE_BY_EXTENSION.getOrDefault(file.splitFile.ext, "application/octet-stream")
  await request.respond(Http200, file.readFile, newHttpHeaders({"Content-Type": kind}))


proc serve(server: AsyncHttpServer; run: ref RunPage; page, root: string) {.async.} =
  ## Answer requests until page posts its end, or server closes.
  while not run.is_done:
    try:
      await server.acceptRequest(proc(request: Request) {.async.} =
        await run.answerRequest(request, page, root))
    except OSError: return



#[ Chromium ]#

proc endGroup(process: Process) =
  ## Kill each process of group of Chromium, and wait for each to exit.
  let group = Pid(-process.processID)
  discard kill(group, SIGKILL)
  discard process.waitForExit()
  var status: cint
  while waitpid(group, status, 0) > 0 or errno == EINTR: discard
  process.close()


proc begin(chromium, root: string, sheet: Sheet, slot: int): Visit =
  ## Serve page, and start Chromium on it.
  ##   Root holds files page may fetch, and profile of Chromium for this run alone, by its slot.
  result = Visit(
    run: new RunPage,
    server: newAsyncHttpServer(maxBody = BYTES_BODY_MAX),
    profile: root / &"profile_{slot}",
    start: now(),
  )
  result.run.code = -1

  # Bind server on any free port, and start Chromium in group of its own on fresh profile.
  result.server.listen(Port(0), ADDRESS_LOOPBACK)
  removeDir(result.profile)
  createDir(result.profile)
  let address = "http://" & ADDRESS_LOOPBACK & ":" & $int(result.server.getPort) & "/"
  result.process = startProcess(
    chromium,
    args = @FLAGS_CHROMIUM & @[
      &"--window-size={sheet.width},{sheet.height}", "--user-data-dir=" & result.profile, address,
    ],
    options = {poStdErrToStdOut, poDaemon},  # `poDaemon` gives process group of its own.
  )
  asyncCheck result.server.serve(result.run, sheet.page, root)


proc isOver(visit: Visit): bool =
  ## Tell whether page posted its end, Chromium exited, or time of page ran out.
  visit.run.is_done or not visit.process.running or now() - visit.start >= TIMEOUT_PAGE


proc finish(visit: Visit): RunPage =
  ## End Chromium of visit, its server and its profile, and give what page posted.
  visit.process.endGroup()
  visit.server.close()
  removeDir(visit.profile)
  if not visit.run.is_done:
    visit.run.lines.add "Page should report its end before " & $TIMEOUT_PAGE & "; got none."
  visit.run[]


proc runPages*(
  chromium, root: string, sheets: openArray[Sheet], most: Positive,
  tell: proc (at: int, run: RunPage)
) =
  ## Run pages, so many at once at most, and tell what each one posted, in order of pages.
  ##   First pages start first, so name longest one first, and no core waits for it at end.

  # Adopt orphan of Chromium, so wait for its group reaches it.
  when defined(linux):
    if prctl(OPTION_SUBREAPER, 1) != 0: raiseOSError(osLastError())

  # Fill each free slot, answer all pages, and tell each run once those before it were told.
  var
    slots = newSeq[tuple[at: int, visit: Visit]]()
    runs = newSeq[Option[RunPage]](sheets.len)
    (next, told) = (0, 0)
  for _ in 1..most: slots.add (-1, default(Visit))
  while told < sheets.len:
    for slot, (at, visit) in slots.mpairs:
      if at >= 0 and visit.isOver:
        runs[at] = some(visit.finish)
        at = -1
      if at < 0 and next < sheets.len:
        (at, visit) = (next, chromium.begin(root, sheets[next], slot))
        inc next
    while told < sheets.len and runs[told].isSome:
      told.tell(runs[told].get)
      inc told
    if slots.anyIt(it.at >= 0): poll(20)


proc runPage*(chromium, page, root: string; width, height: int): RunPage =
  ## Run one page alone, and give what it posted.
  var run: RunPage
  let sheet = Sheet(page: page, width: width, height: height)
  chromium.runPages(root, [sheet], 1, proc (at: int, ended: RunPage) = run = ended)
  run
