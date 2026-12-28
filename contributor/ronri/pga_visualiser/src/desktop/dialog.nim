## Ask person which file to write or read, in dialog of their own system.
##
## Page hands file over through its browser, which asks where it goes. This is same act here.
##   Rejected: field for path in menu. Page has none, and nobody types path by choice.
## SDL opens dialog and answers later, on thread that it does not name.
##   So answer is copied into fixed storage, and flag that frame loop reads says it is there.
##   System with no dialog answers so too, and caller then takes path that it proposed.
## One dialog stands at once: question asked while one does is dropped.
## Desktop-only; unreachable from browser build.

{.experimental: "strictFuncs".}

import std/[atomics, options]

import ./sdl3



#[ Question and Answer ]#

const PATH_MAX* = 4096
  ## Bound length of path that file is written to or read from, in bytes: that of Linux.
  ##   Windows bounds path at 260 characters, which take 780 bytes at most.

type
  Asked* {.pure.} = enum  ## Define what file is asked for.
    SaveImage, SaveScene, LoadScene,

  Answer* {.pure.} = enum  ## Define how question ended.
    Chosen, Dismissed,
    Absent,  ## Mark system that has no dialog to show.

  Stage {.pure.} = enum  ## Define where question stands.
    Idle, Asking, Chosen, Dismissed, Absent,

var
  # Mutable, since SDL's answer comes with no place of caller's own that outlives call.
  PATH_ANSWERED: array[PATH_MAX, char]  ## Hold path that person chose, ended by zero.
  STAGE_ANSWERED: Atomic[int]  ## Say that answer stands, once path is whole.
  ASKED_LAST: Asked  ## Name what stands asked; written before dialog opens.


proc answer(
  user: pointer; files: ptr UncheckedArray[cstring]; filter: cint
) {.cdecl, raises: [].} =
  ## Take SDL's answer: no list where dialog failed, and empty one where it was dismissed.
  ##   Allocates nothing: thread it runs on is not this program's own.
  if files.isNil:
    STAGE_ANSWERED.store(ord(Stage.Absent))
    return
  if files[0].isNil:
    STAGE_ANSWERED.store(ord(Stage.Dismissed))
    return
  var count = 0
  while count < PATH_MAX - 1 and files[0][count] != '\0':
    PATH_ANSWERED[count] = files[0][count]
    inc count
  PATH_ANSWERED[count] = '\0'
  STAGE_ANSWERED.store(ord(Stage.Chosen))


proc ask*(window: Window; asked: Asked; name, extension, proposed: cstring) =
  ## Open dialog for one file of this extension, starting from path that caller proposes.
  ##   Words of `name` and `extension` must stand until answer comes, as SDL reads them then.
  if STAGE_ANSWERED.load != ord(Stage.Idle): return
  ASKED_LAST = asked
  STAGE_ANSWERED.store(ord(Stage.Asking))
  var filter {.global.}: DialogFilter  # SDL reads it until answer comes.
  filter = DialogFilter(name: name, pattern: extension)
  case asked
  of Asked.SaveImage, Asked.SaveScene:
    showSaveFileDialog(answer, nil, window, addr filter, 1, proposed)
  of Asked.LoadScene:
    showOpenFileDialog(answer, nil, window, addr filter, 1, proposed, should_allow_many = false)


proc answered*(path: var array[PATH_MAX, char]): Option[tuple[asked: Asked, answer: Answer]] =
  ## Take answer once it stands, and leave room for next question; none while nobody answered.
  ##   Writes path only where person chose one.
  let stage = Stage(STAGE_ANSWERED.load)
  if stage in {Stage.Idle, Stage.Asking}: return
  if stage == Stage.Chosen: path = PATH_ANSWERED
  STAGE_ANSWERED.store(ord(Stage.Idle))
  some((ASKED_LAST, case stage
    of Stage.Chosen: Answer.Chosen
    of Stage.Dismissed: Answer.Dismissed
    else: Answer.Absent))
