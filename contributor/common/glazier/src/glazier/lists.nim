## Let person choose one of several names from list that opens, in window.
##   It behaves as `<select>` of page does, and page keeps that one.
##   Program draws all of it: field that is shut, and entries of open one. So looks are its own.
##     Controls under open list get nothing, since that one is declared last.
##   Entry that is chosen stays in variable of program, which gives its place in each frame.
##   One list stands open at most, and `Lists` holds what it needs from frame to frame.
##   Rules alone: nothing here opens window, reads clock or draws, so tests hold each one.
##   Authority is Chromium 159 on Linux, whose page suite compares act by act.
##     Two entries count while list stands open. Lit one is that which Enter takes. Set one is that
##         which key lit last: field shows it, and Escape takes it, as press beside list does.
##   |-----------------|-------------------------------------------|
##   | Name here       | Name there                                |
##   |-----------------|-------------------------------------------|
##   | `choose`        | `<select>`                                |
##   | `names`         | text of each `<option>`                   |
##   | `greys`         | `<option disabled>`                       |
##   | `is_changed`    | events `input` and `change`               |
##   | `is_open`       | `:open`                                   |
##   | `index_shown`   | text that field shows                     |
##   | `open`          | window of system that shows its entries   |
##   | `unfold`        | `showPicker`                              |
##   |-----------------|-------------------------------------------|
##   Difference: open list stays inside window, where that of page is window of its own.
##   Difference: bar that scrolls it is for program to draw, where page brings one.
##   Cost: names are read only where letters seek one, and then each of them can be.

{.experimental: "strictFuncs".}

import std/[math, options, unicode]

import ./[carets, controls {.all.}, entries, extents]

const ROWS_MOST* = 20  ## Show so many entries at once at most, as page does.

type  #  Define list of window, and what program draws of it.
  List* = object  ## Define what person does to list in this frame.
    press*: Press
      ## Hold how it looks; it is never pressed. Its ring shows whoever gave it keyboard.
    index*: int  ## Hold place of entry that program goes on with.
    index_shown*: int
      ## Hold place of entry that field shows. It is one that key lit, while list stands open.
    is_changed*: bool  ## Tell whether `index` differs from place that program gave.
    is_open*: bool  ## Tell whether its entries show in this frame.

  Open* = object  ## Define where entries of open list stand.
    frame*: FrameLaid  ## Hold box around those that show; draw them cut to it.
    top*, height*: float
      ## Hold how far it is scrolled, and how tall all entries are, so program can show bar.
    first, last: int  ## Name entries that show, first one and last one.
    height_row: float

  Row* = object  ## Define one entry that shows.
    index*: int  ## Hold its place among all, by which program knows its name.
    frame*: FrameLaid  ## Hold its box in window, which can stand past that of whole list.
    is_lit*: bool  ## Tell whether it is one that Enter takes now.
    is_chosen*: bool  ## Tell whether it is one that program has.
    is_grey*: bool  ## Tell whether nobody can choose it.

  Lists* = object  ## Define lists of one window: which one stands open, and what person typed.
    word: array[bool, Word]
      ## Hold word that person types on shut list, and one that they type on open list.
      ##   Page keeps them apart, so letter on one goes on with no word of other.
    word_in: Option[Id]  ## Name list that had letters last.
    field: FrameLaid  ## Hold where open list stands itself, as frame under way declared it.
    count: int  ## Count its entries.
    greys: seq[bool]
    chosen, lit: int  ## Name entry that program has, and one that is lit.
    set: Option[int]  ## Name entry that key lit last; none where no key did.
    rows: int  ## Count entries that showed last, by which page keys go.
    top, top_most: float  ## Hold how far it is scrolled, and how far it can be.
    is_fresh: bool  ## Tell whether it opened since its entries showed last.
    is_revealing: bool  ## Tell whether key lit entry since then, which has to show.
    frame_declared, frame_shown: int  ## Name frames that declared it last, and that showed it.



#[ Rules ]#

func place(
  field: FrameLaid;
  size: tuple[width, height: float];
  height_row, width: float;
  count, rows_most: int
): FrameLaid =
  ## Say where entries stand: right under field, or over it where they fit only there.
  ##   Where they fit on neither side, larger one has as many as it has room for.
  let
    (under, over) = (size.height - field.y - field.height, field.y)
    rows = max(1, min(count, rows_most))
    height = float(rows) * height_row
    is_under = height <= under or (height > over and under >= over)
    rows_fit = clamp(int(floor((if is_under: under else: over) / height_row)), 1, rows)
  result.width = min(max(field.width, width), size.width)
  result.height = height_row * float(rows_fit)
  result.x = clamp(field.x, 0.0, size.width - result.width)
  result.y = if is_under: field.y + field.height else: field.y - result.height
  # Keep it in sight where field itself stands past edge of window.
  result.y = clamp(result.y, 0.0, max(0.0, size.height - result.height))


func topFirst(entry, rows: int; height_row: float): float =
  ## Say how far list is scrolled as it opens: not at all, or until chosen entry shows at its foot.
  height_row * float(max(0, entry - rows + 1))


func topShowing(top: float; entry, rows: int; height_row: float): float =
  ## Say how far list has to be scrolled so that entry shows whole, and no further.
  let y = height_row * float(max(0, entry))
  clamp(top, y - height_row * float(rows - 1), y)


func rowFrame(open: Open, entry: int): FrameLaid =
  ## Say where this entry stands in window.
  (
    open.frame.x, open.frame.y + float(entry) * open.height_row - open.top, open.frame.width,
    open.height_row
  )


func lightBy(lists: var Lists, entry: int) =
  ## Keep entry as one that key lit, which sets it too.
  (lists.lit, lists.set, lists.is_revealing) = (entry, some(entry), true)



#[ Frame ]#

proc answer[N: Names](
  lists: var Lists,
  controls: var Controls,
  id: Id,
  act: ActField,
  names: N,
  count: int,
  greys: openArray[bool],
  entry: int
): int =
  ## Do what act asks of list, and say which entry is chosen after it.
  ##   On open list key lights entry, and on shut one it chooses that.
  result = entry
  let
    is_open = controls.opened == some(id)
    at = if is_open: lists.lit else: entry
  var moved = at  # Entry that key leads to.
  if lists.word_in != some(id): (lists.word[false], lists.word_in) = (Word(), some(id))

  template seek(letter: string) =
    ## Go on to entry whose name begins with word that this letter ends.
    let found = lists.word[is_open].seek(names, count, moved, greys, letter, controls.now)
    if found.isSome:
      moved = found.get
      if is_open: lists.lightBy moved  # Same one again counts as set by key, as on page.

  case act.act
  of Act.Open, Act.OpenByProgram, Act.Blank:
    # Open list, unless Space goes on with word that person types, as in `New York`.
    if act.act == Act.Blank and lists.word[false].isUnderWay(controls.now): seek " "
    elif not is_open and (act.act != Act.Blank or act.by > 0):
      # Keep it shut where keyboard went elsewhere since.
      if not controls.isKeyed(id): return
      controls.setOpened some(id)
      lists.word[true] = Word()
      (lists.lit, lists.set, lists.is_fresh, lists.is_revealing) = (entry, none(int), true, false)
      return
  of Act.Light:
    lists.lit = int(act.by)
    return
  of Act.Take, Act.TakeByProgram, Act.Enter, Act.Escape:
    # Shut list, and choose what act takes, where person can choose that still.
    #   Entry that is asked for by its place alone leaves list open where nobody can choose it.
    if not is_open: return
    let
      is_named = act.act in {Act.Take, Act.TakeByProgram}
      taken =
        if is_named: some(int(act.by))
        elif act.act == Act.Enter: some(lists.lit)
        else: lists.set
    if taken.isSome and taken.get in 0..<count and not greys.isGrey(taken.get): result = taken.get
    elif is_named: return
    controls.setOpened none(Id)
    return
  of Act.Step: moved = entryBeside(count, at, greys, is_back = act.by < 0)
  of Act.Page:
    let entries = if is_open: max(1, lists.rows - 1) else: ENTRIES_PAGE
    moved = entryBeside(count, at, greys, is_back = act.by < 0, entries)
  of Act.End: moved = entryAtEnd(count, at, greys, is_last = act.by > 0)
  of Act.Letters:
    for letter in act.letters.toOpenArray(0, act.letters.find('\0') - 1).runes: seek $letter
  else: return
  if not is_open: result = moved
  elif moved != at: lists.lightBy moved


proc declare[N: Names](
  lists: var Lists;
  controls: var Controls;
  name: string;
  frame: FrameLaid;
  names: N;
  count, chosen: int;
  greys: openArray[bool];
  index: int;
  is_enabled: bool;
  radius: float
): List =
  ## Declare list in this frame, and say which entry person chose.
  doAssert chosen in -1..<count,
    "List must have chosen entry among its names, or -1 for none; got `" & $chosen & "`."
  let id = name.toId(index)
  result.press = controls.list(name, frame, index, is_enabled, radius)
  result.index = chosen
  if controls.opened == some(id) and lists.frame_declared == controls.framed.last:
    doAssert lists.frame_shown == controls.framed.last,
      "List that stands open must be shown: call `open` after last control of each frame."
  while is_enabled or controls.opened == some(id):
    # List that turns grey while it stands open answers last acts, and then shuts.
    let act = controls.actFirst(id)
    if act.isNone and is_enabled: break
    let asked = act.get(ActField(act: Act.Escape))
    result.index = lists.answer(controls, id, asked, names, count, greys, result.index)
    controls.dropActFirst id

  # Keep what `open` shows, and what acts before next frame need.
  result.is_open = controls.opened == some(id)
  result.is_changed = result.index != chosen
  result.index_shown = result.index
  if result.is_changed: controls.pullOn  # Program can have drawn other one already.
  if result.press.is_focused: controls.keepArea(id, frame)
  if not result.is_open: return
  (lists.frame_declared, lists.field) = (controls.frames, frame)
  (lists.count, lists.chosen) = (count, result.index)
  if lists.lit >= count: lists.lit = result.index  # Entry went while it was lit.
  if lists.set.isSome and lists.set.get >= count: lists.set = none(int)
  result.index_shown = lists.set.get(result.index)
  lists.greys.setLen(greys.len)
  for i, is_grey in greys: lists.greys[i] = is_grey


proc choose*(
  lists: var Lists,
  controls: var Controls,
  name: string,
  frame: FrameLaid,
  names: openArray[string],
  chosen: int,
  greys: openArray[bool] = [],
  index = 0,
  is_enabled = true,
  radius = 0.0
): List =
  ## Declare list in this frame, and say which of its names person chose.
  ##   `name` stands for it from frame to frame, and `index` tells those of one name apart.
  ##   `radius` is that of its corners, outside which pointer meets what stands under it.
  ##   `chosen` is place among `names` of entry that program has, or -1 where it has none.
  ##   `greys` names entries that nobody can choose; each one past its end can be chosen.
  ##   It draws nothing: program draws field, and entries where `open` says.
  lists.declare(controls, name, frame, names, names.len, chosen, greys, index, is_enabled, radius)


proc choose*(
  lists: var Lists,
  controls: var Controls,
  name: string,
  frame: FrameLaid,
  count: int,
  names: proc(entry: int): string,
  chosen: int,
  greys: openArray[bool] = [],
  index = 0,
  is_enabled = true,
  radius = 0.0
): List =
  ## Declare list of so many entries, whose names program makes as they are asked for.
  ##   `names` is asked only as person types letters, so list of thousands costs nothing at rest.
  lists.declare(controls, name, frame, names, count, chosen, greys, index, is_enabled, radius)


func open*(
  lists: var Lists,
  controls: var Controls,
  size: tuple[width, height: float],
  height_row: float,
  rows_most = ROWS_MOST,
  width = 0.0
): Option[Open] =
  ## Say where entries of list that stands open show in this frame; none where none is open.
  ##   Call it once in each frame, after last control, so that list stands over all of them. No
  ##       other control may come after it, but press.
  ##     Press that program declares after it stands over list, as bar that scrolls it. It takes
  ##         pointer and no keyboard, and list stays open.
  ##   `size` is that of window, and `height_row` that of each entry.
  ##   It is as wide as its field, or `width` where that is more, as for entry that is wider.
  doAssert height_row > 0, "Each entry must have height over zero; got `" & $height_row & "`."
  if controls.opened.isNone or lists.frame_declared != controls.frames:
    controls.endControls
    return
  let
    frame = lists.field.place(size, height_row, width, lists.count, rows_most)
    rows = int(round(frame.height / height_row))
    height = float(lists.count) * height_row

  # Bring entry into view that is chosen as list opens, or that key lit.
  if lists.is_fresh: lists.top = topFirst(lists.chosen, rows, height_row)
  if lists.is_revealing: lists.top = lists.top.topShowing(lists.lit, rows, height_row)
  (lists.rows, lists.is_fresh, lists.is_revealing) = (rows, false, false)
  (lists.top_most, lists.frame_shown) = (max(0.0, height - frame.height), controls.frames)

  # Declare what takes pointer: window that shuts it, part that scrolls, and entries that show.
  controls.sheet(NAME_VEIL, (0.0, 0.0, size.width, size.height)):
    controls.part(NAME_ENTRIES, frame, height, lists.top):
      let
        first = clamp(int(lists.top / height_row), 0, max(0, lists.count - 1))
        foot = int(ceil((lists.top + frame.height) / height_row))
        open = Open(
          frame: frame, top: lists.top, height: height, first: first,
          last: clamp(foot - 1, first - 1, lists.count - 1), height_row: height_row
        )
      for i in open.first..open.last:
        let is_enabled = not lists.greys.isGrey(i)
        discard controls.press(
          NAME_ENTRY,
          open.rowFrame(i),
          KindControl.Name,
          i,
          is_enabled,
          is_chosen = i == lists.chosen
        )
      result = some(open)
  controls.keepLit lists.lit
  controls.endControls


iterator rows*(lists: Lists, open: Open): Row =
  ## Give each entry that shows, from top down, so program draws it.
  for i in open.first..open.last:
    yield Row(
      index: i, frame: open.rowFrame(i),
      is_lit: i == lists.lit, is_chosen: i == lists.chosen, is_grey: lists.greys.isGrey(i)
    )



#[ Acts of Program ]#

func scrollTo*(lists: var Lists, controls: var Controls, top: float) =
  ## Scroll open list so far at once, as by bar that program draws.
  ##   Next frame shows it; place past its end is its end.
  let top = if top > 0: min(top, lists.top_most) else: 0.0
  if top != lists.top: controls.pullOn
  lists.top = top


func unfold*(controls: var Controls, name: string, index = 0) =
  ## Open list in next frame, and give it keyboard, as reader of screen asks.
  controls.focus(name, index)
  controls.askOpen name.toId(index)


func takeEntry*(controls: var Controls, entry: int): bool =
  ## Take entry of list that stands open, as reader of screen asks; next frame answers it.
  ##   It counts for list that `unfold` opens in that frame too.
  ##   It gives false where neither one is there.
  ##   Entry that is grey, or that list does not hold, leaves it open.
  controls.askTake entry
