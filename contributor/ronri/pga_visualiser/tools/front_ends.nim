## Find each shown word that one front-end alone shows, so page and window stay one product.
##   Page and window show and do same things, and Architect set that rule (repository issue 1760).
##     Curve of frame times stood on page alone, and nothing said so.
##   Word is named once, in `wording.nim`, so name that one front-end alone uses is gap, or it has
##       reason in `ALONE` below.
##     Name that core uses reaches both, since both front-ends render what core composes.
##   Cost: control that two sides label alike and that does two things passes here.
##     Scripted runs hold acts instead, each on both sides: `--drive-*` and `tools/drive/acts.ts`.
##   Pure, so suite reaches it on both backends.

{.experimental: "strictFuncs".}

import std/strutils



#[ Reasons ]#

type
  FrontEnd* {.pure.} = enum  ## Define two front-ends, each by what reader calls it.
    Page = "page"
    Window = "window"

  Reason = object  ## Define why some names stand on one front-end alone.
    front_end: FrontEnd
    text: string
    names: string  ## List names that `wording.nim` declares, parted by blanks.

const ALONE = [
  ## Hold each name that one front-end alone shows, by reason for it.
  ##   Owed names are gaps that repository issue 1760 lists, and leave as each is closed.
  Reason(
    front_end: FrontEnd.Page,
    text: "owed to the window",
    names: """
      NameDiagnosticsCut NameDiagnosticsLog NameDiagnosticsRamp NameDiagnosticsSlowest
      NamePhaseEmitting NamePhasePlacing NamePhaseUnaccounted NameSlowestBuild NameSlowestHover
      NameSlowestOverlay NameSlowestUi NameSlowestUpload axisReading slowestPart slowestReading
      tailReading
    """,
  ),
  Reason(
    front_end: FrontEnd.Page,
    text: "work and memory that a browser alone has",
    names: """
      NameDiagnosticsExperiments NameDiagnosticsHeap NameDiagnosticsOverlay NameDiagnosticsRatio
      NameDiagnosticsSplit NameDiagnosticsUnavailable NamePhaseFlatten NamePhaseIdle
      NamePhaseRender NameSlowestRender NameSlowestScript NameSlowestTasks NameSlowestTasksLight
      NoteDiagnosticsClockCoarse NoteDiagnosticsShareBrowser NoteDiagnosticsSharePolicy
      durationReading
    """,
  ),
  Reason(
    front_end: FrontEnd.Page,
    text: "files that a browser hands over and takes in",
    names: """
      NameSaveDismiss NoteImageCapturing NoteImageFailed NoteSaveBlocked NoteSaveByHold
      NoteSaveDeclined NoteSaveWaiting NoteZipDirectory NoteZipPacked NoteZipScene
      fileHandedMessage fileSavedMessage fileSharedMessage fileUnreadMessage imageReadyMessage
      linkSaving sceneReadyMessage
    """,
  ),
  Reason(
    front_end: FrontEnd.Page,
    text: "names for a screen reader, which Dear ImGui does not speak to",
    names: """
      SayChipAdd SayChipHelp SayChipMenu SayDiagnosticsLog SayDiagnosticsOverlay
      SayDiagnosticsRatio SayHelp SayHelpTabs SayListSearch SayMenuDemo SayPickBack SayPickClose
      SayScene handlesSaid
    """,
  ),
  Reason(
    front_end: FrontEnd.Page,
    text: "controls that fold away on a narrow screen, where the window folds to its title",
    names: "NameChipDrawer NameMenuShow",
  ),
  Reason(
    front_end: FrontEnd.Page,
    text: "a picker that can stand empty, which Dear ImGui's cannot",
    names: "NotePickTwo",
  ),
  Reason(
    front_end: FrontEnd.Page,
    text: "a figure that the window writes in place, without memory of its own",
    names: "NameHelpTouch frameReading phaseReading tallyReading",
  ),
  Reason(
    front_end: FrontEnd.Window,
    text: "owed to the page",
    names: "NameRowCoefficients NoteDiagnostics NoteDiagnosticsAbout appendVertices",
  ),
  Reason(
    front_end: FrontEnd.Window,
    text: "a frame loop, arenas and copies that a browser does not show its page",
    names: """
      NameDiagnosticsAbsent NameDiagnosticsFrameArena NameDiagnosticsMemory
      NameDiagnosticsProgram NameDiagnosticsStages NameDiagnosticsTotal NameDiagnosticsVsync
      NamePhaseEvents NamePhaseSwap NameStagesCopied NameStagesCopies NameStagesTime
      NoteDiagnosticsShareFrames NoteDiagnosticsShareLinux TipDiagnosticsFrameArena
      TipDiagnosticsProgram TipDiagnosticsScene TipDiagnosticsStages TipDiagnosticsVsync
      appendHandleMemory appendMemoryPeak appendMemoryTotal appendPoolMemory appendStageAmount
      totalTip
    """,
  ),
  Reason(
    front_end: FrontEnd.Window,
    text: "files that the window writes and reads by path",
    names: """
      NameMenuImageFile NameMenuSceneFile NoteExportPathEmpty NoteSeedsPlaced TipMenuImageFile
      TipMenuSceneFile captionWindow imageWrittenMessage
    """,
  ),
  Reason(
    front_end: FrontEnd.Window,
    text: "a figure that the page writes through a routine that returns text",
    names: "appendFrameNow appendFrameRate appendPool appendStageTime touchMarked",
  ),
]



#[ Reading ]#

func isNamed(text, name: string): bool =
  ## Report whether `text` holds `name` as whole word.
  var at = text.find(name)
  while at >= 0:
    let after = at + name.len
    if (at == 0 or text[at-1] notin IdentChars) and
        (after >= text.len or text[after] notin IdentChars):
      return true
    at = text.find(name, after)
  false


func withoutComments*(source, mark: string): string =
  ## Drop what follows `mark` on each line, where line opens with it or two spaces stand before.
  ##   Comment that names word shows it to nobody.
  for line in source.splitLines:
    let opening = line.strip(trailing = false)
    if opening.startsWith(mark): continue
    let at = line.find("  " & mark)
    result.add (if at >= 0: line[0..<at] else: line) & "\n"


func routinesShown*(source: string): seq[string] =
  ## Read names of routines of `wording.nim` that compose shown text.
  ##   Kinds of them end alike, and others there count or classify.
  for line in source.splitLines:
    if not (line.startsWith("func ") or line.startsWith("proc ")): continue
    let name = line[5..^1].split({'*', '(', '['})[0]
    if "*" notin line.split('(')[0]: continue
    for ending in ["Message", "Reading", "Said", "Saving", "Tip", "Marked", "Window", "Part"]:
      if name.endsWith(ending):
        result.add name
        break
    if name.startsWith("append"): result.add name


func findingsFrontEnds*(names: openArray[string]; page, window, core: string): seq[string] =
  ## List each name that one front-end alone shows and no reason covers, then each stale reason.
  ##   Texts are sources without their comments: page's, window's, and core's that both render.
  for name in names:
    if core.isNamed(name): continue
    let (is_paged, is_windowed) = (page.isNamed(name), window.isNamed(name))
    if is_paged == is_windowed: continue
    let front_end = if is_paged: FrontEnd.Page else: FrontEnd.Window
    var is_listed = false
    for reason in ALONE:
      if reason.front_end == front_end and name in reason.names.splitWhitespace: is_listed = true
    if not is_listed:
      result.add "`" & name & "` is shown on the " & $front_end &
        " alone: show it on both, or list it in `ALONE` with a reason"
  for reason in ALONE:
    let (own, other) =
      if reason.front_end == FrontEnd.Page: (page, window) else: (window, page)
    for name in reason.names.splitWhitespace:
      if name notin names:
        result.add "`ALONE` lists `" & name & "`, which `wording.nim` does not declare"
      elif core.isNamed(name) or other.isNamed(name) or not own.isNamed(name):
        result.add "`ALONE` lists `" & name & "`, which is not on the " & $reason.front_end &
          " alone: take it off the list"
