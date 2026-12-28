## Define what page asks of its worker, and what worker answers.
##   Page and worker are one program in two roles, so compiler checks both sides of each message.
##   Browser copies each message, so neither side holds what other one changes.
##   Page asks for one speech after other, and each stands behind that before it.
##   Person who empties page starts new turn, and answer of older turn is dropped.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/jsffi

import ../../src/tsicrepu/[leaves, listening, runtimes_page]


type  #  Define messages of each side.
  Files* = object  ## Define what model needs, as build names it.
    library*: cstring  ## Give address of ONNX Runtime.
    symbols*: string  ## Hold list of symbols of model.
    parts*: seq[PartModel]

  Work* {.pure.} = enum  ## Define each work that page times.
    Hearing  ## Take next samples, from audio to leaves; act of worker.
    Model  ## Run model on one window, inside that act.
    Drawing  ## Write leaves on page; act of page.

  Times* = object  ## Define time of works, in milliseconds.
    is_taken*: bool  ## Tell whether they were timed.
    model*, sounds*: float  ## Give time of model, then of code of project around it.

  AskKind* {.pure.} = enum  ## Define what page asks.
    Open  ## Load model.
    Start  ## Start new speech.
    Drop  ## Drop each speech, since person wants none of it more, and take next turn.
    Samples  ## Give next samples.
    Finish  ## Settle what still waits, as speech ends here.
    Time  ## Start or stop times of work.

  Ask* = object  ## Define one message to worker.
    turn*: int
    case kind*: AskKind
    of AskKind.Open: files*: Files
    of AskKind.Start:
      rate*: int
      is_live*: bool  ## Tell whether person says it now, so each syllable should come soon.
    of AskKind.Samples: samples*: JsObject
    of AskKind.Drop, AskKind.Finish: discard
    of AskKind.Time: is_timed*: bool

  AnswerKind* {.pure.} = enum  ## Define what worker says.
    Loaded  ## Say that more of model came.
    Opened  ## Say that model hears now.
    Failed  ## Say that model did not open.
    Heard  ## Give leaves that samples settled, and time that it took.
    Finished  ## Say that speech is heard to its end; next one then starts behind it.

  Answer* = object  ## Define one message to page.
    turn*: int
    case kind*: AnswerKind
    of AnswerKind.Loaded: bytes*: int
    of AnswerKind.Opened: discard
    of AnswerKind.Failed: reason*: string
    of AnswerKind.Heard:
      leaves*: seq[Leaf]
      seconds*: float  ## Count seconds of speech that these samples hold.
      pace*: Pace  ## Give pace at which worker hears it.
      times*: Times  ## Give time that they took, where page asked for times.
    of AnswerKind.Finished: next*: Moment  ## Give time where next speech starts.
