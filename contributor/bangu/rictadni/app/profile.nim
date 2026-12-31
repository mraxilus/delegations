## Show how long each act of tag page took, and how that grows with index and text.
##   Two questions, each in its own part of panel:
##
##   |-------|---------------------------------------------------------------------------------|
##   | Part  | What it shows                                                                   |
##   |-------|---------------------------------------------------------------------------------|
##   | acts  | last act of each kind, from its event to painted frame, split by what took it   |
##   | sizes | time of each kind of work over index and text of growing size, once person asks |
##   |-------|---------------------------------------------------------------------------------|
##
##   Figures come from `tallier`, profiler that projects of repository share (#1698).
##     It is package, since project exists to tag and not to time (II.8).
##   It measures only while panel stands open: closed, each act and each stage costs one test
##       (VII.4).
##   Wait for model is act of its own, `Claude`, and stands in no other: page does no work in it.
##     It takes no bar, since bar of seconds would leave bars of milliseconds too short to see.
##   Whole time of act is true where acts overlap, and its parts are not.
##     Act that waits for other work, as for next act or trial, shows that wait as time of browser.
##   Sizes run same routines as acts do, over index made here and with elements off screen.
##     So trial reads and writes no tag of person (`trial.nim`).
##     Each work runs `ROUNDS_SIZES` times, and panel shows slowest run, then middle one.
##     Page takes frame between two runs, so it answers person while trial goes on.
##     Cost: trial holds page for time of longest run, about 0.7 s at 10,000 things.
##   Panel takes its look from `ricysoho/style`, as panel of editor of `rictaigau` does.
##     It takes none of its code: that one times each frame, and this page draws only on demand.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[jsffi, options]

import tallier

import ./[browser, words]


type  #  Define work timed, parts of one act, and sizes of trial.
  Work* {.pure.} = enum  ## Define each kind of work that page times.
    # Mark acts, each from its event to painted frame.
    Tag  ## Mark tag kept or removed, by word typed, toggle, card or button of tag.
    Read  ## Mark card of word opened.
    Menu  ## Mark menu opened, which lists each thing.
    Find  ## Mark menu listed for query, or thing opened from it.
    Ask  ## Mark prompt written for text.
    Claude  ## Mark wait for model, in which page does no work.
    Answer  ## Mark answer read, and gismu of it drawn.
    # Mark stages inside act.
    Subcommand  ## Mark code that `tagger` and `suggester` run too.
    Keep  ## Mark index written to storage, and text there read.
    # Mark work that trial alone times by itself.
    Load  ## Mark index of storage read, as page does once.

  PartAct* {.pure.} = enum  ## Define what took time of act, in order bar shows it.
    Code  ## Take stage `Subcommand`.
    Storage  ## Take stage `Keep`.
    Elements  ## Take rest of script of page, which draws.
    Browser  ## Take wait for frame, style, layout and paint.

  Figure = object  ## Define last act of one kind.
    is_taken: bool  ## Tell whether any act of that kind ended since panel opened.
    parts: array[PartAct, float]  ## Hold milliseconds of each part.

const  #  Fix which works are acts, and what panel calls each.
  ACTS = [
    Work.Tag, Work.Read, Work.Menu, Work.Find, Work.Ask, Work.Claude, Work.Answer,
  ]
    ## Hold each work that is act, in order panel lists it.
  LUT_MESSAGE_BY_WORK: array[Work, Message] = [
    Work.Tag: Message.WorkTag, Work.Read: Message.WorkRead, Work.Menu: Message.WorkMenu,
    Work.Find: Message.WorkFind, Work.Ask: Message.WorkAsk, Work.Claude: Message.WorkClaude,
    Work.Answer: Message.WorkAnswer, Work.Subcommand: Message.PartCode,
    Work.Keep: Message.PartStorage, Work.Load: Message.WorkLoad,
  ]
    ## Hold message that names each work.

var  #  Hold tally of page, and last act of each kind; each handler of browser reaches both.
  TALLY_PAGE*: Tally[Work]  ## Hold what each act and its stages took, since panel opened.
  FIGURES_PAGE: array[Work, Figure]  ## Hold last act of each kind, as panel shows it.



func message*(work: Work): Message = LUT_MESSAGE_BY_WORK[work]
  ## Name work.



#[ Acts ]#

func whole(figure: Figure): float =
  ## Add up milliseconds of act.
  for ms in figure.parts: result += ms


func toFigure(reading: Reading[Work], work: Work): Figure =
  ## Split time of act by what took it.
  ##   Wait for frame stands with browser, since act ends once frame that shows it is painted.
  let
    whole = reading.whole[Measure.Time].get(0)
    code = reading.rows[Work.Subcommand].own[Measure.Time].get(0)
    storage = reading.rows[Work.Keep].own[Measure.Time].get(0)
    elements = reading.rows[work].own[Measure.Time].get(0)
  Figure(is_taken: true, parts: [code, storage, elements, whole - code - storage - elements])


proc drawActs() =
  ## Draw row of each act that ended since panel opened: its name, bar of its parts, and its time.
  ##   Longest work of page fills its row, and wait for model stands as time alone.
  let rows = byId("profile-acts")
  discard rows.replaceChildren()
  var
    most = 0.0
    is_any = false
  for work in ACTS:
    is_any = is_any or FIGURES_PAGE[work].is_taken
    if work != Work.Claude: most = max(most, FIGURES_PAGE[work].whole)
  for work in ACTS:
    let figure = FIGURES_PAGE[work]
    if not figure.is_taken: continue
    let
      (row, bar) = (make("div", "frames-row"), make("span", "frames-bar"))
      split = cstring(LANGUAGE_PAGE.splitNamed(figure.parts[PartAct.Code],
          figure.parts[PartAct.Storage], figure.parts[PartAct.Elements],
          figure.parts[PartAct.Browser]))
    discard row.setAttribute(cstring("data-work"), cstring($work))
    for part in PartAct:
      if figure.parts[part] <= 0 or work == Work.Claude: continue
      let piece = make("i")
      discard piece.setAttribute(cstring("data-part"), cstring($part))
      piece.style.width = cstring($(100 * figure.parts[part] / most) & "%")
      discard bar.append(piece)
    if work != Work.Claude:  # Colour alone would tell parts apart to nobody who cannot see it.
      discard bar.setAttribute(cstring("role"), cstring("img"))
      for attribute in ["aria-label", "title"]: discard bar.setAttribute(cstring(attribute), split)
    let name = make("span")
    name.write(work.message.words(LANGUAGE_PAGE))
    discard row.append(name, bar, make("b", "", LANGUAGE_PAGE.milliseconds(figure.whole)).asData)
    discard rows.append(row)
  byId("profile-blank").hidden = is_any
  byId("profile-parts").hidden = not is_any


proc take(work: Work) =
  ## Keep newest act of kind as last one, and draw panel anew.
  for age in 0..<TALLY_PAGE.len(Unit.Act):
    let reading = TALLY_PAGE.reading(Unit.Act, age).get
    if reading.act != some(work): continue
    FIGURES_PAGE[work] = reading.toFigure(work)
    break
  drawActs()


proc timed*(work: Work; event: JsObject; act: proc()) =
  ## Run act, and time it from its event to painted frame while panel stands open.
  if not TALLY_PAGE.isMeasuring:
    act()
    return
  TALLY_PAGE.actPainted(work, event): act()
  afterPaint(proc() = take(work))


proc timed*(work: Work; act: proc()) =
  ## Run act that no event starts, as answer of model that arrives, and time it alike.
  if not TALLY_PAGE.isMeasuring:
    act()
    return
  let opening = TALLY_PAGE.begin(work)
  TALLY_PAGE.stage(work): act()
  afterPaint(proc() =
    TALLY_PAGE.finish(opening)
    take(work))


proc beginWait*(): Opening = TALLY_PAGE.begin(Work.Claude)
  ## Open wait for model; `endWait` closes it.


proc endWait*(opening: Opening) =
  ## Close wait for model, and show it.
  if not TALLY_PAGE.isMeasuring: return
  TALLY_PAGE.finish(opening)
  take(Work.Claude)


proc toggleProfile*() =
  ## Open panel and start to measure, or close it and stop.
  ##   Focus inside panel that closes goes to button of menu, which opens it again.
  let (panel, is_open) = (byId("profile"), TALLY_PAGE.isMeasuring)
  if is_open and panel.contains(DOCUMENT.activeElement).to(bool): discard byId("menu-open").focus()
  panel.hidden = is_open
  if is_open:
    TALLY_PAGE.stop
    return
  for figure in FIGURES_PAGE.mitems: figure = Figure()
  TALLY_PAGE.start(is_counting = false)
  drawActs()
