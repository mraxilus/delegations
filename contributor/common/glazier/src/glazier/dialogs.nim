## Ask person which file to write or read, in dialog of their own system.
##   Page hands file over through its browser, which asks where it goes; window does it here.
##   System answers later, and on thread that is not that of program.
##     So answer is copied into fixed storage, and frame of program takes it from there.
##   One dialog stands at once, since person answers one question at once.
##   Cost: 4 KiB for path, whether dialog is open or not.
##
##   Page asks through its browser, so `ask` fails its build there, and names way.

{.experimental: "strictFuncs".}

import std/options

import ./windows


type  #  Define question and its answer, which page and program share.
  Asked* {.pure.} = enum  ## Define what person is asked.
    Save,  ## Ask where to write file; system itself asks before old one is written over.
    Open,  ## Ask which file to read.

  Ending* {.pure.} = enum  ## Define how question ended.
    Chosen, Dismissed,
    Absent,  ## Mark system that has no dialog to show, so program names path by itself.

  Answer* = object  ## Define what person answered.
    case ending*: Ending
    of Ending.Chosen: path*: string
    of Ending.Dismissed, Ending.Absent: discard


when not defined(js):
  import std/atomics

  import ./sdl3

  const PATH_MAX = 4096
    ## Bound path in bytes, its closing zero among them, as Linux does.
    ##   Windows bounds path at 260 characters, which take 780 bytes at most.

  type Stage {.pure.} = enum  ## Define where question stands.
    Idle, Asking, Chosen, Dismissed, Absent,

  var  #  Hold question that stands; global, since answer comes on other thread, after `ask` ended.
    PATH_ANSWERED: array[PATH_MAX, char]  ## Hold path that person chose, up to its zero.
    STAGE_ASKED: Atomic[Stage]  ## Say where question stands; answer is whole once this says so.
    (NAME_ASKED, ENDINGS_ASKED) = ("", "")  ## Hold words of dialog, which SDL3 reads later.
    FILTER: DialogFilter  ## Hold references to both, likewise.


  proc settle(stage: Stage) =
    ## Say how question ended, and wake program that waits for event.
    STAGE_ASKED.store(stage)
    var event: Event
    event.kind = EVENT_USER
    pushEvent(addr event)


  proc take(user: pointer, files: ptr UncheckedArray[cstring], filter: cint)
    {.cdecl, gcsafe, raises: [].} =
    ## Take answer of SDL3, on whatever thread it comes.
    ##   No list says that dialog failed, and empty one that person dismissed it.
    ##     Empty path names no file, so it counts as dismissed too.
    ##   Person chooses one file, so several are pieces of one name that holds line breaks.
    ##     Zenity writes one name to line, and SDL3 splits what it writes there.
    ##   Allocates nothing, since thread is not one that Nim started.
    if files.isNil:
      settle(Stage.Absent)
      return

    # Join pieces again, each break where it stood.
    var count, piece = 0
    template add(letter: char) =
      ## Add letter to path; path that is cut would name other file, so nobody gets it.
      if count == PATH_ANSWERED.high:
        settle(Stage.Absent)
        return
      PATH_ANSWERED[count] = letter
      inc count
    while not files[piece].isNil:
      if piece > 0: add('\n')
      var place = 0
      while files[piece][place] != '\0':
        add(files[piece][place])
        inc place
      inc piece
    PATH_ANSWERED[count] = '\0'
    settle(if count == 0: Stage.Dismissed else: Stage.Chosen)


  proc ask*(window: Window; asked: Asked; name, endings: string; proposed = ""): bool =
    ## Open dialog over window, and report whether it was free; `answer` gives what person said.
    ##   Dialog offers files of `endings`, as `png;jpg`, and calls that kind by `name`.
    ##   It begins at path that is proposed, and system chooses place where none is.
    if STAGE_ASKED.load != Stage.Idle: return false
    STAGE_ASKED.store(Stage.Asking)
    (NAME_ASKED, ENDINGS_ASKED) = (name, endings)
    FILTER = DialogFilter(name: cstring(NAME_ASKED), pattern: cstring(ENDINGS_ASKED))
    let place = if len(proposed) == 0: cstring(nil) else: cstring(proposed)
    case asked
    of Asked.Save: showSaveFileDialog(take, nil, window.handle, addr FILTER, 1, place)
    of Asked.Open:
      showOpenFileDialog(take, nil, window.handle, addr FILTER, 1, place, should_allow_many = false)
    true


  proc answer*(): Option[Answer] =
    ## Take answer once person gave it, and leave room for next question; none until then.
    ##   Call it in each frame, after events: some systems answer while events are taken.
    let stage = STAGE_ASKED.load
    if stage in {Stage.Idle, Stage.Asking}: return
    result = some(case stage
      of Stage.Chosen: Answer(ending: Ending.Chosen, path: $cast[cstring](addr PATH_ANSWERED))
      of Stage.Dismissed: Answer(ending: Ending.Dismissed)
      else: Answer(ending: Ending.Absent))
    STAGE_ASKED.store(Stage.Idle)
else:
  const REFUSAL = "Page asks by its browser: `<input type=file>` opens, and `<a download>` saves."
    ## Say what page writes in place of this module.

  proc ask*(
    window: Window; asked: Asked; name, endings: string; proposed = ""
  ): bool {.error: REFUSAL.}
    ## Refuse dialog to page.

  proc answer*(): Option[Answer] {.error: REFUSAL.}
    ## Refuse its answer likewise.
