## Choose from list that field opens, by keys and by pointer, and say where that list stands.
##
## Browser of page draws its list itself, as window of its own that page hears nothing of. So window
##   follows rules of Chromium 161, read in its source and tried on real keys and mouse:
##
##   | Here      | Chromium 161                                                               |
##   |-----------|----------------------------------------------------------------------------|
##   | `lit`     | Option selected in list: `list_picker.js`                                  |
##   | `shown`   | Choice that `change` hands on meanwhile, which field shows                 |
##   | `point`   | `handleWindowMouseOver_`: option that pointer comes onto is selected       |
##   | `step`    | `DefaultEventHandler` of menu and of list box: `select_type.cc`            |
##   | `find`    | `TypeAhead::HandleEvent`: `type_ahead.cc`                                  |
##   | `place`   | `_adjustWindowRectVertically`: `picker_common.js`                          |
##
##   Cost: letter with accent is another letter here, where browser takes both for one.
##   Browser places list on whole screen, and window keeps it inside itself.
##
## Pure, so tests hold it with no window; `gui_shim.cpp` draws list, and says what person did.

{.experimental: "strictFuncs".}

import std/[options, strutils]



#[ Types and Constants ]#

const
  ROWS_LIST = 20  ## Show so many entries at most: `size` that browser gives its list.
  STEP_PAGE_SHUT = 3  ## Move choice of shut list so far by one page.
  SECONDS_TYPED = 1.0  ## Join letters that follow each other within this.
  LETTERS_MOST = 32

type
  Step* {.pure.} = enum  ## Define way that key moves choice, in order that shim counts them.
    Up, Down, Left, Right, PageUp, PageDown, Home, End

  Letters* = object  ## Define what person typed to find entry.
    letters: array[LETTERS_MOST, char]
    count: int
    at: float  ## Hold when last one was typed, in seconds.
    repeated: char  ## Name first letter, which goes on to next entry when it is typed again.

  Choosing* = object  ## Define what stands lit in open list, and what its field shows.
    lit*, shown*: int
    is_pointed*: bool  ## Tell whether pointer opened it, and no key.
    over: Option[int]  ## Name entry that pointer was over last.



#[ Choice by Keys ]#

func step*(index, count: int, step: Step, is_open: bool): int =
  ## Move choice by key, and stop at either end.
  ##   Keys across move choice of shut list alone.
  let
    page = if is_open: ROWS_LIST - 1 else: STEP_PAGE_SHUT
    moved =
      case step
      of Step.Up: index - 1
      of Step.Down: index + 1
      of Step.Left: (if is_open: index else: index - 1)
      of Step.Right: (if is_open: index else: index + 1)
      of Step.PageUp: index - page
      of Step.PageDown: index + page
      of Step.Home: 0
      of Step.End: count - 1
  clamp(moved, 0, max(count - 1, 0))


func isOpening(entry: cstring, letters: openArray[char]): bool =
  ## Tell whether entry begins with letters, whatever their case.
  for index, letter in letters:
    # Entry that ends sooner holds zero here, which no key types.
    if entry[index].toLowerAscii != letter.toLowerAscii: return
  true


func find*(
  typed: var Letters; letter: char; now: float; index: int; entries: openArray[cstring]
): int =
  ## Move choice to next entry that begins with what was typed, or leave it where none does.
  ##   Letters within one second join, and first one typed again goes on to next such entry.
  if now - typed.at > SECONDS_TYPED: typed.count = 0
  typed.at = now
  if typed.count == LETTERS_MOST or entries.len == 0: return index
  typed.letters[typed.count] = letter
  inc typed.count
  let is_first = typed.count == 1 or letter == typed.repeated
  typed.repeated = if is_first: letter else: '\0'
  for offset in 0..<entries.len:
    let at = (index + offset + ord(is_first)) mod entries.len
    if is_first and entries[at].isOpening([letter]): return at
    if not is_first and entries[at].isOpening(typed.letters.toOpenArray(0, typed.count - 1)):
      return at
  index



#[ Choice in Open List ]#

func initChoosing*(index: int, is_pointed: bool): Choosing =
  ## Open list at choice that its field shows.
  Choosing(lit: index, shown: index, is_pointed: is_pointed)


func moveTo*(choosing: var Choosing, index: int) =
  ## Move what is lit to entry that key reached.
  ##   Field shows it at once, and list that shuts keeps it.
  (choosing.lit, choosing.shown) = (index, index)


func point*(choosing: var Choosing; over: Option[int]; is_moved, is_pressed: bool) =
  ## Move what is lit to entry that pointer comes onto, or presses.
  ##   Entries that move under resting pointer light none, and nor does pointer that leaves list.
  if over.isSome and ((is_moved and over != choosing.over) or is_pressed): choosing.lit = over.get
  if is_moved: choosing.over = over


func isLettingGo*(choosing: Choosing; index, taken: int): bool =
  ## Tell whether field lets go of keyboard as its list shuts: page does so where pointer opened
  ##     list, and other entry was taken.
  choosing.is_pointed and taken != index



#[ Place ]#

func place*(top, foot, entries, row, edges, screen: float): tuple[top, height: float] =
  ## Place list under field that spans `top` to `foot`, or over it where that leaves more room.
  ##   `entries` is height of all entries, `row` that of tallest one, `edges` that of both borders
  ##       of list, and `screen` that of window.
  let
    asked = min(entries, float(ROWS_LIST) * row) + edges
    under = max(screen - foot, 0.0)
  if asked > under and under < top:
    let height = min(asked, top)
    (top - height, height)
  else: (foot, min(asked, under))
