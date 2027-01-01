## Hold every word either front-end shows reader, once.
##
## Shown text was written where it is drawn.
##   That put one sentence in two languages and let copies drift apart unseen.
##   Two front-ends worded point's radius differently.
##   Window explained forty-one controls against page's eleven.
## No check could see any of it (repository issue 145).
##   Sentence in `panel.nim` and sentence in `objects_section.ts` are two literals that never meet.
##
## **This is games' own answer to that problem, with one deliberate change**.
##   String catalogue keyed by stable identifier is standard.
##   So is code naming key rather than words.
##   So is one file translator edits and nobody else does.
##   Standard part also accepts *runtime* miss.
##     Catalogue is data loaded after build, and compiler cannot see it.
##     So every such toolchain ships fallback for key with no text.
##   Here catalogue compiles in, so key is **enum** rather than string.
##     Table is `array[Wording, array[Language, string]]` written with its keys.
##     Missing entry is compile error; misspelt key is compile error.
##     Row out of order cannot happen.
##   There is no miss to fall back from, so there is no fallback.
##     That is stronger than practice it adapts.
##     It is `CONSTITUTION.md`'s own "check gives same verdict on same code" moved to compile time.
##
## Language is second index, and closed enum too (Article XIII.1).
##   Row that lacks one does not compile, so second language costs its words alone.
##   Sentence holding value is func whose `case` over language gives whole sentence in each branch.
##     So each language orders its pieces, and picks its own plural (Article XIII.3, XIII.4).
##   English stands alone today, and each front-end names it through constant of its own.
##
## Page reaches this through `bridge.nimWording`, over generated TypeScript.
##   Not by hand-copied ordinal.
##   See `tools/build.nim`'s `declare`, which writes `Wording` out for page from this very enum.
##   So key renamed here and not re-derived fails type check rather than at run time.
##     That is repository issue 47's lesson, applied again.
##
## Page's own labels sit in markup rather than in script, so they are not assigned at load:
## `pages/shell.html` writes `@WORD:<Key>@` and `tools/build.nim` fills it from this table while
## assembling page. Reader therefore meets real words with first paint, and there is still only
## one copy of them.
##
## Outcome sentences and help rows are here too.
##   Row's cells are `Help` keys, tab's title is `NameTab` key and its line `NoteTab` key.
##   Whatever is composed at run time is composed by func below: count, label, button's name.
##     So glue between parts is this file's as much as parts are.
## `help` keeps table's shape and `message` how long outcome stands; neither holds word reader sees.
##
## Text one front-end alone can reach is here too, though it has no copy to drift from.
##   Window's `total` heading and page's own diagnostic rows are such text.
##     Second language reaches only what table holds (Article XIII.1).
##   Algebra's own vocabulary is here for same reason, as `Term` rows.
##     Operation, kind, ink, key and button names are words; module of each maps its enum to row.
##
## What is *not* here: notation, names of basis and formats of file, which every language spells
## alike. Unit stands here, beside figure it follows, since language picks where it stands.
##   Nor is text for person who works on code, as log of failed save (Article XIII.2).
##   `tools/literals.nim` finds every other word that front-end writes itself.
##
## Shared by desktop (`panel.nim`) and browser (`bridge.nim`, then its scripts).

{.experimental: "strictFuncs".}

import std/[math, strutils]

import ./format

const RUNES_LABEL_MOST* = 24
  ## Bound how long word on control may be, in runes.
  ##   Not layout limit but kind limit: it is what separates label from prose that wandered
  ##   into `Name` key. Longest today is `share of the frame · log`, at twenty-four.



#[ Languages ]#

type Language* {.pure.} = enum  ## Define languages table holds, each by its tag of BCP 47.
  English = "en"

const LANGUAGE_DEFAULT* = Language.English
  ## Name language each front-end shows where reader chose none.
  ##   Reader has no choice while table holds one language.
  ##     Second one brings its control, and front-end then keeps its own (Article XIII.7).



#[ Keys ]#

type Wording* = enum
  ## Define name of one piece of shown text, by what it is and where reader meets it.
  ##   First word is kind: `Tip` for tooltip, `Name` for words control itself wears.
  ##     `Note` is for sentence shown in place.
  ##     `Help` is for cell of help table.
  ##       Such cell is fragment reader reads across row rather than sentence or label.
  ##     `Say` is for name screen reader says, where control wears mark or shorter word.
  ##     `Term` is for word that sentence, list or picker places as it stands.
  ##   Second is panel area: `Head` for section heading, `Row` for object row.
  ##     `List` for objects list around its rows, `Apply`, `View`, `Diagnostics`.
  ##     `Phase` for step of frame that diagnostics times, one row each.
  ##     `Pick` for menu over selection, `Menu` for top menu, `Chip` for row of constant controls.
  ##   One key per control, not per word: two controls may honestly wear same word.
  ##     Translator may still need them apart.
  ##     `NameRowHide` and `NamePickHide` both read "hide" today and are not one key.
  ##   Adding value here without row below does not compile, which is whole point of enum key.
  TipRowSelect, TipRowCommit, TipRowEdit, TipRowDiscardNew, TipRowDiscardEdit,
  TipRowVisible, TipRowDelete, TipRowRadius,
  TipListSearch, TipListSelect,
  TipApplyArity, TipApplyOperation, TipApplyFirst, TipApplySecond,
  TipViewMotor, TipViewAzimuth, TipViewElevation, TipViewDistance, TipViewSpeed, TipViewLens,
  TipDiagnosticsCurve, TipDiagnosticsFrames, TipDiagnosticsVsync, TipDiagnosticsStages,
  TipDiagnosticsActs, TipDiagnosticsProgram,
  TipDiagnosticsFrameArena, TipDiagnosticsPool, TipDiagnosticsScene,
  TipDiagnosticsPga, TipDiagnosticsAlgebra, TipDiagnosticsBoundary, TipDiagnosticsEuclidean,
  TipDiagnosticsToAlgebra, TipDiagnosticsToEuclidean,
  TipPickApply, TipPickOperation, TipPickBack, TipPickEdit, TipPickVisible, TipPickDelete,
  TipPickClose,
  TipMenuSaveScene, TipMenuSaveImage, TipMenuLoadScene,
  TipChipAdd, TipChipUndo, TipChipRedo, TipChipAxes, TipChipGrid

  NameHeadObjects, NameHeadApply, NameHeadView, NameHeadDiagnostics,
  NameRowCommit, NameRowEdit, NameRowDiscard, NameRowHide, NameRowShow, NameRowDelete,
  NameRowLabel, NameRowInk, NameRowSize, NameRowCoefficients,
  NameListSearch, NameListClear, NameListSelect,
  NameApplyArity, NameApplyUnary, NameApplyBinary, NameApplyOperation, NameApplyFirst,
  NameApplySecond, NameApplyAct,
  NameViewMotor, NameViewAzimuth, NameViewElevation, NameViewDistance, NameViewSpeed,
  NameViewLens,
  NameDiagnosticsFrame, NameDiagnosticsVsync, NameDiagnosticsProgram,
  NameDiagnosticsFrameArena, NameDiagnosticsHandle, NameDiagnosticsPool, NameDiagnosticsTotal,
  NameDiagnosticsShare,
  NameDiagnosticsPga, NameDiagnosticsAlgebra, NameDiagnosticsBoundary, NameDiagnosticsEuclidean,
  NameDiagnosticsToAlgebra, NameDiagnosticsToEuclidean,
  NameDiagnosticsActs, NameActLoad, NameActEdit, NameActUndo, NameActSave, NameActList,
  NameDiagnosticsLog, NameDiagnosticsSlowest, NameDiagnosticsSplit, NameDiagnosticsSplitWait,
  NameDiagnosticsExperiments, NameDiagnosticsRatio, NameDiagnosticsOverlay,
  NameDiagnosticsRamp, NameDiagnosticsCut,
  NameDiagnosticsHeap, NameDiagnosticsUnavailable, NameDiagnosticsAbsent,
  NameSlowestBuild, NameSlowestHover, NameSlowestUpload, NameSlowestOverlay, NameSlowestUi,
  NameSlowestWait,
  NameSlowestRender, NameSlowestTasks, NameSlowestTasksLight, NameSlowestScript,
  NamePhaseBuild, NamePhaseCamera, NamePhasePlace, NamePhaseFurniture, NamePhaseGrid,
  NamePhaseAxes, NamePhaseScene, NamePhasePoints, NamePhaseLines, NamePhasePlanes, NamePhaseSky,
  NamePhasePreview, NamePhaseSelected, NamePhaseMatrix, NamePhaseFlatten, NamePhaseUnaccounted,
  NamePhasePlacing, NamePhaseEmitting, NamePhaseHover, NamePhaseUpload, NamePhaseOverlay,
  NamePhaseUi, NamePhaseEvents, NamePhaseSwap, NamePhaseIdle, NamePhaseRender,
  NamePickApply, NamePickEdit, NamePickBack, NamePickHide, NamePickShow, NamePickDelete,
  NamePickClose,
  NameMenuSave, NameMenuSaveScene, NameMenuSaveImage, NameMenuLoad, NameMenuLoadScene,
  NameMenuDemo, NameMenuShow,
  NameChipAdd, NameChipUndo, NameChipRedo, NameChipAxes, NameChipGrid, NameChipHelp,
  NameChipMenu, NameChipDrawer,
  NameTitle,

  NameHelpClose,
  SayScene, SayPath, SayChipAdd, SayChipMenu, SayChipHelp, SayHelp, SayHelpClose, SayHelpTabs,
  SayMenuSaveScene, SayMenuSaveImage, SayMenuLoadScene, SayMenuDemo,
  SayPickOperation, SayPickBack, SayPickClose, SayDiagnosticsCurve, SayDiagnosticsTimes,
  SayDiagnosticsLog, SayDiagnosticsRatio, SayDiagnosticsOverlay,
  SayListSearch, SayListClear, SayRowDiscard,

  NoteListEmpty, NoteListUnmatched, NoteCoefficientsNew, NoteCoefficientsEdit, NoteDiagnostics,
  NoteDiagnosticsAbout,
  NoteDiagnosticsShareWaiting, NoteDiagnosticsCrossingWaiting, NoteDiagnosticsShareLinux,
  NoteDiagnosticsShareFrames, NoteDiagnosticsShareBrowser, NoteDiagnosticsSharePolicy,
  NoteDiagnosticsClockCoarse,
  NoteSaveByHold, NoteSaveBlocked, NameSaveDismiss, NoteSaveDeclined, NoteSaveWaiting,
  NoteImageCapturing, NoteImageFailed, NoteZipDirectory, NoteZipPacked, NoteZipScene,
  NameFileScene, NameFileImage, NoteExportPathEmpty, NoteSavePathEmpty, NoteAddressUnopened,
  NoteLoadPathEmpty, NoteSeedsPlaced, NoteDragSource, NoteDragGone, NoteDragUnchosen,
  NoteSceneFull, NoteSceneEmpty, NoteCancelled, NoteUndoEnd, NoteRedoEnd,

  NameTabDrag, NameTabSelect, NameTabMenu, NameTabPanel, NameTabCamera, NameTabKeys,
  NameTabOperations, NameHelpTouch,
  NoteTabDrag, NoteTabSelect, NoteTabMenu, NoteTabPanel, NoteTabCamera, NoteTabKeys,
  NoteTabOperations,

  HelpDragOnto, HelpBuildUnasked, HelpBuildOrPause, HelpOpenWheel, HelpDragAloneOnto,
  HelpBuildDefined, HelpPauseMidDrag, HelpOpenWheelNoButton, HelpHandToPicker,
  HelpClickObject, HelpSameAndMenu, HelpSelectJustOne, HelpHoldShiftClick, HelpAddOrDrop,
  HelpClickSelected, HelpMenuBack, HelpClickEmpty, HelpClearOrSky, HelpPressHold,
  HelpSelectFills, HelpTapAnother, HelpAddToSelection,
  HelpRunOperation, HelpChangeObject, HelpKeepStopDrawing, HelpDeleteSelection,
  HelpClearClose,
  HelpCreatePoint, HelpRunCatalogue, HelpEveryObject, HelpWriteRead, HelpFurniture,
  HelpDragEmpty, HelpOrbit, HelpSlideSideways, HelpWheel, HelpMoveToward,
  HelpDragEmptyOrCrowd, HelpPinch, HelpMoveCloser, HelpDragTwoFingers, HelpTwistTwoFingers,
  HelpEscape, HelpBackOut, HelpUndoRedoKeys, HelpUndoRedo, HelpSaveKeys,
  HelpSaveImage, HelpTab, HelpMoveFocus,
  HelpTravel, HelpRoll, HelpRaiseLower, HelpSlowerFaster, HelpBackIntoView,
  HelpHighlightPrevNext, HelpSelectHighlighted, HelpCameraHome, HelpSearchKey, HelpSearchObjects,

  TermKindPoint, TermKindPointHorizon, TermKindLine, TermKindLineHorizon, TermKindPlane,
  TermKindPlaneHorizon, TermKindZero, TermKindScalar, TermKindScalarAnti, TermKindMixed,
  TermKindNotFinite,
  TermInkRose, TermInkCopper, TermInkOlive, TermInkJade, TermInkCobalt,
  TermKeyShift, TermKeyLeft, TermKeyRight, TermKeyUp, TermKeyDown, TermKeyEnter, TermKeyHome,
  TermKeySpace, TermKeyControl,
  TermButtonLeft, TermButtonMiddle, TermButtonRight,
  TermChoiceJoin, TermChoiceMeet, TermChoiceProject, TermChoiceMore,
  TermOperationAttitude, TermOperationSupport, TermOperationSupportAnti, TermOperationBulk,
  TermOperationWeight, TermOperationUnitize, TermOperationComplementLeft,
  TermOperationComplementRight, TermOperationDualBulk, TermOperationDualWeight,
  TermOperationReverse, TermOperationReverseAnti, TermOperationNegate, TermOperationAdd,
  TermOperationSubtract, TermOperationWedge, TermOperationWedgeAnti, TermOperationWedgeDot,
  TermOperationWedgeDotAnti, TermOperationDot, TermOperationDotAnti, TermOperationExpandBulk,
  TermOperationExpandWeight, TermOperationContractBulk, TermOperationContractWeight,
  TermOperationProjectCentral, TermOperationProjectOrthogonal



#[ Catalogue ]#

const LUT_TEXT_BY_WORDING: array[Wording, array[Language, string]] = [
  # Object row, and edit session it opens.
  TipRowSelect: [
    Language.English: "Add this object to the selection, or drop it; the 3D view rings each one.",
  ],
  TipRowCommit: [Language.English: "Commit these values to the scene."],
  TipRowEdit: [
    Language.English: "Rename, recolour or reshape this object; nothing changes until you save.",
  ],
  TipRowDiscardNew: [Language.English: "Discard this new object."],
  TipRowDiscardEdit: [Language.English: "Discard these changes."],
  TipRowVisible: [Language.English: "Show or hide this object without deleting it."],
  TipRowDelete: [
    Language.English: "Delete this object; its handle is reused by the next one you add.",
  ],
  # Page read better than window here, so page's sentence is one both now say.
  TipRowRadius: [
    Language.English: "Radius the point is drawn at, in world units; it shrinks with distance.",
  ],

  # Objects list around its rows: search over it, and what search leaves.
  TipListSearch: [
    Language.English:
      "Show only the objects whose label or kind holds every word typed here, and those " &
          "selected; press / to come here from anywhere.",
  ],
  TipListSelect: [
    Language.English: "Add every object the search shows to the selection, after those picked.",
  ],

  # Apply section: operation over one or two operands.
  TipApplyArity: [Language.English: "Whether to list operations reading one operand or two."],
  TipApplyOperation: [
    Language.English:
      "Library operation to apply below; its own notation names m and n, the operands picked " &
          "next.",
  ],
  TipApplyFirst: [
    Language.English: "First operand -- `m` in the notation above -- every operation reads.",
  ],
  TipApplySecond: [
    Language.English: "Second operand -- `n` above -- this operation combines with `m`.",
  ],

  # View section: where camera stands and what it sees.
  TipViewMotor: [
    Language.English:
      "Where the camera stands and faces, as one rigid motion; a typed value settles on the " &
          "motion it names.",
  ],
  TipViewAzimuth: [
    Language.English: "Which way the camera faces round world up, read off its motor.",
  ],
  TipViewElevation: [
    Language.English: "How far the camera looks above or below level, read off its motor.",
  ],
  TipViewDistance: [
    Language.English:
      "How far the camera stands from the middle of the selection; it stays far enough out to " &
          "fit it.",
  ],
  TipViewSpeed: [
    Language.English:
      "How fast the keys fly the camera, as a multiple of the speed of light; plus and minus " &
          "change it.",
  ],
  TipViewLens: [
    Language.English: "Lens angle; smaller looks through a telephoto, larger through a wide angle.",
  ],

  # Diagnostics: what this frame cost and what storage it stands in.
  TipDiagnosticsCurve: [
    Language.English:
      "Share of the recent frames that took less than each time, from the fastest at the left to " &
          "the slowest at the right. A long tail at the right is a frame that sometimes runs long.",
  ],
  TipDiagnosticsFrames: [
    Language.English:
      "Milliseconds per drawn frame, oldest at the left and most recent at the right. An fps " &
          "average can hide an occasional slow frame; a spike here cannot hide.",
  ],
  TipDiagnosticsVsync: [
    Language.English:
      "Uncheck to see this build's own uncapped cost rather than the display's own refresh " &
          "rate; the reading below settles over about a second after any change.",
  ],
  TipDiagnosticsStages: [
    Language.English:
      "Each row gives the mean time over the last fifth of a second, and in brackets the median " &
          "of the frames kept. Both take only the frames in which the stage ran.",
  ],
  TipDiagnosticsActs: [
    Language.English:
      "What the newest of each took since this section opened, until the screen showed it.",
  ],
  TipDiagnosticsProgram: [
    Language.English:
      "Never freed until the process exits: the pixel-export buffer, sized for the largest " &
          "frame this build allows, every frame of a storyboard's own GIF, and the scratch " &
          "that each export overwrites.",
  ],
  TipDiagnosticsFrameArena: [
    Language.English:
      "Two of these take turns, one per frame, so the frame before stays readable. Each holds " &
          "its frame's placements, then the draw loop's scratch; the bar holds the most either " &
          "has held, against the size of one.",
  ],
  TipDiagnosticsPool: [
    Language.English:
      "One cell per object handle, in the colour of whatever object holds it; dark means it's " &
          "free and will be handed to the next one you add, most recently freed first.",
  ],
  TipDiagnosticsScene: [
    Language.English:
      "Scene is one fixed block sized for every handle up front, not allocated one object at a " &
          "time: `allocated` is that whole block, `used` is however much of it carries an object.",
  ],
  TipDiagnosticsPga: [
    Language.English:
      "Share of this build's busy time over the last 20 seconds that ran " &
          "inside PGA, the reference library, whatever called it. A sampling profiler counts " &
          "it, so read it as about right rather than exact; n is how many samples it rests on.",
  ],
  TipDiagnosticsAlgebra: [
    Language.English:
      "Share of the same busy time that ran in this project's algebra outside PGA: its motors " &
          "and its incidence questions, which compose PGA's operators.",
  ],
  TipDiagnosticsBoundary: [
    Language.English:
      "Share of the same busy time that ran in the boundary, which lifts positions, directions " &
          "and motors into the algebra and reads them back out.",
  ],
  TipDiagnosticsEuclidean: [
    Language.English:
      "Share of the same busy time that ran on the Euclidean side, which holds positions and " &
          "directions and builds vertices, and never names a multivector.",
  ],
  TipDiagnosticsToAlgebra: [
    Language.English:
      "Positions, directions and motors that entered the algebra each frame, as a mean over " &
          "the last 20 seconds; n is how many frames it rests on.",
  ],
  TipDiagnosticsToEuclidean: [
    Language.English:
      "Positions, directions and motors read back out of the algebra each frame, as a mean " &
          "over the last 20 seconds; n is how many frames it rests on.",
  ],

  # Menu that opens over whatever is picked.
  TipPickApply: [
    Language.English:
      "Pick an operation to apply to what you selected, then press this again to apply it.",
  ],
  TipPickOperation: [
    Language.English:
      "Library operation; its own notation names m and n, the objects you selected.",
  ],
  TipPickBack: [Language.English: "Leave the operation unapplied."],
  TipPickEdit: [
    Language.English: "Rename, recolour or reshape it; nothing changes until you save.",
  ],
  TipPickVisible: [
    Language.English: "Show or hide the whole selection, without deleting any of it.",
  ],
  TipPickDelete: [
    Language.English: "Delete the whole selection; each handle is reused by the next add.",
  ],
  TipPickClose: [Language.English: "Clear the selection, and put this menu away."],

  # Top menu: everything reached for rarely.
  TipMenuSaveScene: [Language.English: "Save this scene as a .pgascene file."],
  TipMenuSaveImage: [Language.English: "Save the current view as a PNG image."],
  TipMenuLoadScene: [Language.English: "Load a .pgascene or .rgascene file, replacing this scene."],

  # Row of constant controls, floating over scene.
  TipChipAdd: [
    Language.English:
      "Compose a new object in the Objects list below; nothing joins the scene until you save " &
          "it. Greyed out while another edit is open, so starting this cannot discard it.",
  ],
  TipChipUndo: [
    Language.English:
      "Step back through scene-content edits, view and all; an orbit on its own is not a step.",
  ],
  TipChipRedo: [Language.English: "Step forward again; a fresh edit discards whatever was ahead."],
  TipChipAxes: [Language.English: "Toggle the red/green/blue x/y/z axis lines through the origin."],
  TipChipGrid: [Language.English: "Rule a grid on selected planes, or stop."],

  # Section headings.
  NameHeadObjects: [Language.English: "objects"],
  NameHeadApply: [Language.English: "apply"],
  NameHeadView: [Language.English: "view"],
  NameHeadDiagnostics: [Language.English: "diagnostics"],

  # Object row, and edit session it opens.
  NameRowCommit: [Language.English: "save"],
  NameRowEdit: [Language.English: "edit"],
  NameRowDiscard: [Language.English: "✕"],
  NameRowHide: [Language.English: "hide"],
  NameRowShow: [Language.English: "show"],
  NameRowDelete: [Language.English: "delete"],
  NameRowLabel: [Language.English: "label"],
  NameRowInk: [Language.English: "colour"],
  NameRowSize: [Language.English: "size"],
  NameRowCoefficients: [Language.English: "coefficients"],

  # Objects list around its rows.
  # Stands in empty field, which cannot wrap it, so it is one word; tooltip says by what.
  NameListSearch: [Language.English: "search"],
  NameListClear: [Language.English: "✕"],
  NameListSelect: [Language.English: "select all"],

  # Apply section.
  NameApplyArity: [Language.English: "arity"],
  NameApplyUnary: [Language.English: "unary"],
  NameApplyBinary: [Language.English: "binary"],
  NameApplyOperation: [Language.English: "operation"],
  NameApplyFirst: [Language.English: "operand m"],
  NameApplySecond: [Language.English: "operand n"],
  NameApplyAct: [Language.English: "apply"],

  # View section.
  NameViewMotor: [Language.English: "motor"],
  NameViewAzimuth: [Language.English: "azimuth"],
  NameViewElevation: [Language.English: "elevation"],
  NameViewDistance: [Language.English: "distance"],
  NameViewSpeed: [Language.English: "speed"],
  NameViewLens: [Language.English: "field of view"],

  # Diagnostics.
  NameDiagnosticsFrame: [Language.English: "frame time"],
  NameDiagnosticsVsync: [Language.English: "vsync"],
  NameDiagnosticsProgram: [Language.English: "program arena"],
  NameDiagnosticsFrameArena: [Language.English: "frame arena"],
  NameDiagnosticsHandle: [Language.English: "object handle"],
  NameDiagnosticsPool: [Language.English: "object pool"],
  NameDiagnosticsTotal: [Language.English: "total"],
  NameDiagnosticsShare: [Language.English: "pga share"],
  NameDiagnosticsPga: [Language.English: "pga"],
  NameDiagnosticsAlgebra: [Language.English: "algebra"],
  NameDiagnosticsBoundary: [Language.English: "boundary"],
  NameDiagnosticsEuclidean: [Language.English: "euclidean"],
  NameDiagnosticsToAlgebra: [Language.English: "euclidean → algebra"],
  NameDiagnosticsToEuclidean: [Language.English: "algebra → euclidean"],
  NameDiagnosticsActs: [Language.English: "acts"],
  NameActLoad: [Language.English: "load"],
  NameActEdit: [Language.English: "edit"],
  NameActUndo: [Language.English: "undo or redo"],
  NameActSave: [Language.English: "save"],
  NameActList: [Language.English: "list opened"],
  # `log` is scale of curve's axis, i.e. logarithmic, and switch between it and linear one.
  NameDiagnosticsLog: [Language.English: "log"],
  NameDiagnosticsSlowest: [Language.English: "slowest frame"],
  # That frame split between program and rest: browser's work on page, wait for display in window.
  NameDiagnosticsSplit: [Language.English: "page · browser"],
  NameDiagnosticsSplitWait: [Language.English: "program · wait"],
  # Heads two switches of page that each turn one suspect off, so its cost can be read on device.
  NameDiagnosticsExperiments: [Language.English: "experiments"],
  NameDiagnosticsRatio: [Language.English: "hi-dpi"],
  NameDiagnosticsOverlay: [Language.English: "overlay"],
  # Key to colour of rows: how much of frame each took, on logarithmic scale.
  NameDiagnosticsRamp: [Language.English: "share of the frame · log"],
  # Heads second cut of same milliseconds, i.e. "of which placing and emitting".
  NameDiagnosticsCut: [Language.English: "placing and emitting"],
  NameDiagnosticsHeap: [Language.English: "js heap"],
  # Stands for figure that browser does not give.
  NameDiagnosticsUnavailable: [Language.English: "unavailable"],
  # Row of stage that did not run lately, and figure that this build cannot take.
  NameDiagnosticsAbsent: [Language.English: "—"],

  # Short names of same steps, for slowest frame's one line, where row's own name is too long.
  NameSlowestBuild: [Language.English: "build"],
  NameSlowestHover: [Language.English: "hover"],
  NameSlowestUpload: [Language.English: "upload"],
  NameSlowestOverlay: [Language.English: "overlay"],
  NameSlowestUi: [Language.English: "ui"],
  NameSlowestWait: [Language.English: "wait"],
  NameSlowestRender: [Language.English: "render"],
  # Long tasks of main thread, as browser reports them; it reports none under 50 ms.
  NameSlowestTasks: [Language.English: "tasks"],
  NameSlowestTasksLight: [Language.English: "tasks <50"],
  NameSlowestScript: [Language.English: "script"],

  # Steps of one frame, in order diagnostics lists them; each heads its time.
  NamePhaseBuild: [Language.English: "build"],
  NamePhaseCamera: [Language.English: "camera + framing"],
  NamePhasePlace: [Language.English: "objects placed"],
  NamePhaseFurniture: [Language.English: "scenery"],
  NamePhaseGrid: [Language.English: "plane lattices"],
  NamePhaseAxes: [Language.English: "world axes"],
  NamePhaseScene: [Language.English: "scene objects"],
  NamePhasePoints: [Language.English: "points"],
  NamePhaseLines: [Language.English: "lines"],
  NamePhasePlanes: [Language.English: "planes"],
  NamePhaseSky: [Language.English: "sky, horizon planes"],
  # Preview of open edit, and preview of drag.
  NamePhasePreview: [Language.English: "preview"],
  # Picked objects, drawn second time over rest.
  NamePhaseSelected: [Language.English: "selected, drawn again"],
  NamePhaseMatrix: [Language.English: "view matrix"],
  NamePhaseFlatten: [Language.English: "flatten + pack"],
  NamePhaseUnaccounted: [Language.English: "unaccounted"],
  # Two halves under `of which`: finding where geometry goes, and turning places into vertices.
  NamePhasePlacing: [Language.English: "placing"],
  NamePhaseEmitting: [Language.English: "emitting"],
  NamePhaseHover: [Language.English: "hover picking"],
  NamePhaseUpload: [Language.English: "upload + draw calls"],
  NamePhaseOverlay: [Language.English: "overlay + menu"],
  NamePhaseUi: [Language.English: "ui refresh"],
  # Two that window alone has: page's events and its wait stand outside its own frame.
  NamePhaseEvents: [Language.English: "events + held keys"],
  NamePhaseSwap: [Language.English: "display wait"],
  NamePhaseIdle: [Language.English: "display wait + browser"],
  NamePhaseRender: [Language.English: "style + layout + paint"],

  # Menu that opens over whatever is picked.
  NamePickApply: [Language.English: "apply"],
  NamePickEdit: [Language.English: "edit"],
  NamePickBack: [Language.English: "back"],
  NamePickHide: [Language.English: "hide"],
  NamePickShow: [Language.English: "show"],
  NamePickDelete: [Language.English: "delete"],
  NamePickClose: [Language.English: "✕"],

  # Top menu.
  NameMenuSave: [Language.English: "save"],
  NameMenuSaveScene: [Language.English: "scene"],
  NameMenuSaveImage: [Language.English: "image"],
  NameMenuLoad: [Language.English: "load"],
  NameMenuLoadScene: [Language.English: "scene"],
  NameMenuDemo: [Language.English: "demo"],
  NameMenuShow: [Language.English: "show"],

  # Row of constant controls, floating over scene.
  NameChipAdd: [Language.English: "add"],
  NameChipUndo: [Language.English: "undo"],
  NameChipRedo: [Language.English: "redo"],
  NameChipAxes: [Language.English: "axes"],
  NameChipGrid: [Language.English: "grid"],
  # Window padded this word to size its button.
  #   Button is sized as button now, and word is word both front-ends show.
  NameChipHelp: [Language.English: "?"],
  NameChipMenu: [Language.English: "☰"],
  # Page alone: window has no drawer to open, since its panel never leaves. Shown only
  #   where chip row is too narrow to carry product's name, in place of it.
  NameChipDrawer: [Language.English: "◧"],

  NameTitle: [Language.English: "PGA Visualiser"],

  # Names screen reader says, where control wears mark, or word too short to stand alone.
  NameHelpClose: [Language.English: "✕"],
  SayScene: [Language.English: "3D view of the scene"],
  SayPath: [Language.English: "breadcrumb"],
  SayChipAdd: [Language.English: "add object"],
  SayChipMenu: [Language.English: "menu"],
  SayChipHelp: [Language.English: "help"],
  SayHelp: [Language.English: "help"],
  SayHelpClose: [Language.English: "close help"],
  SayHelpTabs: [Language.English: "help sections"],
  # Word that heads each group stands apart from its buttons, so each is named whole.
  SayMenuSaveScene: [Language.English: "save scene"],
  SayMenuSaveImage: [Language.English: "save image"],
  SayMenuLoadScene: [Language.English: "load scene"],
  SayMenuDemo: [Language.English: "load the orrery, at one of three sizes"],
  SayPickOperation: [Language.English: "operation"],
  # `back` of menu over selection, which leaves operation unapplied.
  SayPickBack: [Language.English: "cancel operation"],
  SayPickClose: [Language.English: "clear selection"],
  SayDiagnosticsCurve: [Language.English: "share of frames that took less than each time"],
  SayDiagnosticsTimes: [Language.English: "time that each recent frame took"],
  SayDiagnosticsLog: [Language.English: "log probability axis"],
  SayDiagnosticsRatio: [Language.English: "full pixel ratio"],
  SayDiagnosticsOverlay: [Language.English: "SVG overlay"],
  SayListSearch: [Language.English: "search by label or kind"],
  SayListClear: [Language.English: "clear the search"],
  SayRowDiscard: [Language.English: "discard"],

  # Sentences shown in place, where control has nothing to hover.
  NoteListEmpty: [
    Language.English: "Nothing here yet -- press `add` above, or drag between two objects.",
  ],
  NoteListUnmatched: [
    Language.English: "No object matches this search; change it or clear it above.",
  ],
  # Window said more than page here: both draw graded grid, so both may say so.
  NoteCoefficientsNew: [
    Language.English:
      "The 16 numbers of the new multivector, in the library's basis order, stacked one row " &
          "per grade. A live preview draws as soon as any goes non-zero; nothing joins the scene " &
          "until you save.",
  ],
  NoteCoefficientsEdit: [
    Language.English:
      "The 16 numbers of this object's own multivector, in the library's basis order, " &
          "stacked one row per grade. The object itself only moves when you save.",
  ],
  NoteDiagnostics: [Language.English: "Live cost of this build."],
  # Behind that line: mark beside it in window, and its tooltip on page.
  NoteDiagnosticsAbout: [
    Language.English:
      "Nothing on this panel changes what you can do here; it exists so a slow frame or a full " &
          "object pool shows itself directly instead of just feeling wrong.",
  ],
  # PGA share in place of its figure: none sampled yet, or no way to sample here.
  NoteDiagnosticsShareWaiting: [Language.English: "No samples yet."],
  NoteDiagnosticsCrossingWaiting: [Language.English: "No frames yet."],
  NoteDiagnosticsShareLinux: [Language.English: "Unavailable: this build samples on Linux alone."],
  NoteDiagnosticsShareFrames: [
    Language.English: "Unavailable: this build keeps no stack frames to sample.",
  ],
  NoteDiagnosticsShareBrowser: [
    Language.English: "Unavailable: this browser has no sampling profiler.",
  ],
  NoteDiagnosticsSharePolicy: [
    Language.English: "Unavailable: this page was not served with Document-Policy: js-profiling.",
  ],
  NoteDiagnosticsClockCoarse: [
    Language.English:
      "This browser's clock steps 1 ms or more, so each figure in brackets is a mean, not a " &
          "median.",
  ],
  # Sentence rather than fragment: it stands in its own line under link, not after it.
  NoteSaveByHold: [Language.English: "Or press and hold the image to save it."],
  NoteSaveBlocked: [
    Language.English:
      "If nothing arrives, this frame is blocking it -- open this page in its own browser " &
          "tab and save from there.",
  ],
  NameSaveDismiss: [Language.English: "dismiss"],
  # Host's own save, where reader said no, and where it already asks about another file.
  NoteSaveDeclined: [Language.English: "Not saved."],
  NoteSaveWaiting: [Language.English: "A save is already waiting for an answer."],
  NoteImageCapturing: [Language.English: "Capturing the next frame."],
  NoteImageFailed: [Language.English: "The browser could not encode this frame as a PNG."],
  # Zip that reader loads, since host's save wraps scene in one.
  NoteZipDirectory: [Language.English: "File is a zip with no directory."],
  NoteZipPacked: [
    Language.English: "File is a zip that packs its scene in a way this browser cannot open.",
  ],
  NoteZipScene: [Language.English: "File is a zip that holds no scene file."],
  # Names of files page saves, before their extension.
  NameFileScene: [Language.English: "scene"],
  NameFileImage: [Language.English: "pga_visualiser"],
  # Window saves to path that reader types, and page has no such field.
  NoteExportPathEmpty: [Language.English: "Export path is empty; nothing written."],
  NoteSavePathEmpty: [Language.English: "Save path is empty; nothing written."],
  NoteAddressUnopened: [Language.English: "No browser opened that page."],
  NoteLoadPathEmpty: [Language.English: "Load path is empty; nothing read."],
  # Opens captured storyboard, before its first step.
  NoteSeedsPlaced: [Language.English: "Seeds placed."],
  # Drag let go where nothing can be built: back on object it began from, on object that has
  #   gone meanwhile, or at centre of wheel.
  NoteDragSource: [Language.English: "Released on its own source; nothing done."],
  NoteDragGone: [Language.English: "Source or destination no longer exists; nothing done."],
  NoteDragUnchosen: [Language.English: "Released without choosing; nothing done."],

  # Outcomes that hold no value; one that holds value is func below.
  #   Refusal for want of free handle, then for want of operand. "object" is glossary's word for
  #   what scene holds: front-ends said "point" and "multivector", and neither is it.
  NoteSceneFull: [Language.English: "Scene is full."],
  NoteSceneEmpty: [Language.English: "Scene is empty; add an object first."],
  # Gesture reader called off before it landed: Escape over drag in progress, on either build.
  NoteCancelled: [Language.English: "Cancelled."],
  # Step past either end of timeline. Step that lands says nothing: scene and view both move.
  NoteUndoEnd: [Language.English: "Nothing to undo."],
  NoteRedoEnd: [Language.English: "Nothing to redo."],

  # Help: one tab per way of working, named as reader would say what they are doing.
  NameTabDrag: [Language.English: "drag"],
  NameTabSelect: [Language.English: "select"],
  NameTabMenu: [Language.English: "menu"],
  NameTabPanel: [Language.English: "panel"],
  NameTabCamera: [Language.English: "camera"],
  NameTabKeys: [Language.English: "keys"],
  NameTabOperations: [Language.English: "operations"],
  # Marks row whose act is done by finger rather than by mouse.
  NameHelpTouch: [Language.English: "touch"],

  # Help: line above each tab's rows, carrying what two-column row cannot.
  #   Drag's line goes on to teach wheel's words, through `wheelWordsTaught`.
  NoteTabDrag: [
    Language.English:
      "Drag one object onto another to build a new one. Some pairs open a wheel of choices, " &
          "which name themselves in notation.",
  ],
  NoteTabSelect: [
    Language.English: "Say which objects to work on. Whatever is selected wears a white outline.",
  ],
  NoteTabMenu: [Language.English: "The small menu that appears beside whatever you just selected."],
  NoteTabPanel: [Language.English: "The panel and the buttons above it."],
  NoteTabCamera: [Language.English: "Move your viewpoint. None of this changes the scene itself."],
  NoteTabKeys: [
    Language.English:
      "Keyboard shortcuts. The 3D view takes them until tab brings you to a control.",
  ],
  NoteTabOperations: [
    Language.English:
      "Every operation the apply section and the selection menu offer, and what each is " &
          "called.",
  ],

  # Help rows: what reader does, and what happens. Cells, not sentences: read across row.
  #   Row naming button or key composes it through `withButton` and `namesJoined`.
  #     So cell holds words alone, and button's own name comes from `interaction`.
  HelpDragOnto: [Language.English: "drag one object onto another"],
  HelpBuildUnasked: [
    Language.English: "build the one object those two define, without ever asking",
  ],
  HelpBuildOrPause: [Language.English: "build that object, or pause on the pivot to be asked"],
  HelpOpenWheel: [Language.English: "open the wheel, whatever the pair would have made on its own"],
  HelpDragAloneOnto: [Language.English: "drag an object on its own onto another"],
  HelpBuildDefined: [Language.English: "build the one object those two define"],
  HelpPauseMidDrag: [Language.English: "pause on the pivot mid-drag"],
  HelpOpenWheelNoButton: [Language.English: "open the wheel without needing a second button"],
  HelpHandToPicker: [
    Language.English: "hand both objects to the apply picker, which lists every operation",
  ],
  HelpClickObject: [Language.English: "click an object"],
  HelpSameAndMenu: [Language.English: "the same, and open its menu of actions"],
  HelpSelectJustOne: [Language.English: "select just that one, dropping anything else"],
  HelpHoldShiftClick: [Language.English: "hold shift as you click"],
  HelpAddOrDrop: [Language.English: "add it, or drop it again if it is already picked"],
  HelpClickSelected: [Language.English: "click with objects selected"],
  HelpMenuBack: [Language.English: "bring their menu back, changing nothing"],
  HelpClickEmpty: [Language.English: "click empty space"],
  HelpClearOrSky: [Language.English: "clear the selection, or pick the sky if there is one"],
  HelpPressHold: [Language.English: "press and hold an object"],
  HelpSelectFills: [Language.English: "select it — its outline fills as you hold"],
  HelpTapAnother: [Language.English: "tap another object while one is selected"],
  HelpAddToSelection: [Language.English: "add it to the selection"],
  HelpRunOperation: [Language.English: "run any operation on what you selected"],
  HelpChangeObject: [Language.English: "change the selected object's name, colour or coordinates"],
  HelpKeepStopDrawing: [Language.English: "keep the selection but stop drawing it"],
  HelpDeleteSelection: [Language.English: "delete the selection from the scene"],
  HelpClearClose: [Language.English: "clear the selection and close this menu"],
  HelpCreatePoint: [Language.English: "create a point by typing its coordinates"],
  HelpRunCatalogue: [Language.English: "run any operation in the catalogue on what you selected"],
  HelpEveryObject: [
    Language.English: "every object in the scene, each with rename, hide and delete",
  ],
  HelpWriteRead: [Language.English: "write the whole scene to a file, or read one back"],
  HelpFurniture: [Language.English: "show or hide the axes, and the grid on selected planes"],
  HelpDragEmpty: [Language.English: "drag empty space"],
  HelpOrbit: [Language.English: "turn the view, or orbit whatever is selected"],
  HelpSlideSideways: [Language.English: "slide the view, or orbit and zoom whatever is selected"],
  HelpWheel: [Language.English: "wheel"],
  HelpMoveToward: [Language.English: "move toward or away from whatever you point at"],
  HelpDragEmptyOrCrowd: [
    Language.English: "drag empty space, or a crowd of objects, with one finger",
  ],
  HelpPinch: [Language.English: "pinch"],
  HelpMoveCloser: [Language.English: "zoom, with each finger kept on what it touched"],
  HelpDragTwoFingers: [Language.English: "drag with two fingers"],
  HelpTwistTwoFingers: [Language.English: "twist two fingers"],
  HelpEscape: [Language.English: "escape"],
  HelpBackOut: [Language.English: "back out of whatever is part-way through, one step at a time"],
  HelpUndoRedoKeys: [Language.English: "ctrl+z, ctrl+shift+z"],
  HelpUndoRedo: [Language.English: "undo, then redo, the last change to the scene"],
  HelpSaveKeys: [Language.English: "ctrl+s"],
  HelpSaveImage: [Language.English: "save the current view as a PNG image"],
  HelpTab: [Language.English: "tab"],
  HelpMoveFocus: [Language.English: "move focus between the controls and the 3D view"],
  HelpTravel: [
    Language.English: "fly the view, or orbit whatever is selected; hold shift to move faster",
  ],
  HelpRoll: [Language.English: "roll the view to either side"],
  HelpRaiseLower: [Language.English: "raise or lower the view, or orbit whatever is selected"],
  HelpSlowerFaster: [
    Language.English:
      "fly slower or faster, or move further out or closer in on whatever is selected",
  ],
  HelpBackIntoView: [Language.English: "bring whatever is selected back into view"],
  HelpHighlightPrevNext: [Language.English: "move the highlight to the previous or next object"],
  HelpSelectHighlighted: [Language.English: "select the highlighted object; hold shift to add it"],
  HelpCameraHome: [Language.English: "put the camera back where it started"],
  HelpSearchKey: [Language.English: "/"],
  HelpSearchObjects: [Language.English: "search the objects list, opening it where shut"],

  # Kinds of object, as row heads its coefficients and as sentence about operation ends.
  TermKindPoint: [Language.English: "point"],
  TermKindPointHorizon: [Language.English: "horizon point"],
  TermKindLine: [Language.English: "line"],
  TermKindLineHorizon: [Language.English: "horizon line"],
  TermKindPlane: [Language.English: "plane"],
  TermKindPlaneHorizon: [Language.English: "horizon plane"],
  # What value of no kind is instead; `appendUndrawn` says that it draws nothing.
  TermKindZero: [Language.English: "zero"],
  TermKindScalar: [Language.English: "scalar"],
  TermKindScalarAnti: [Language.English: "antiscalar"],
  TermKindMixed: [Language.English: "mixed grade"],
  TermKindNotFinite: [Language.English: "not finite"],

  # Colours that reader gives object.
  TermInkRose: [Language.English: "Rose"],
  TermInkCopper: [Language.English: "Copper"],
  TermInkOlive: [Language.English: "Olive"],
  TermInkJade: [Language.English: "Jade"],
  TermInkCobalt: [Language.English: "Cobalt"],

  # Keys and mouse buttons, as reader says each; `left` names arrow key, then button.
  TermKeyShift: [Language.English: "shift"],
  TermKeyLeft: [Language.English: "left"],
  TermKeyRight: [Language.English: "right"],
  TermKeyUp: [Language.English: "up"],
  TermKeyDown: [Language.English: "down"],
  TermKeyEnter: [Language.English: "enter"],
  TermKeyHome: [Language.English: "home"],
  TermKeySpace: [Language.English: "space"],
  TermKeyControl: [Language.English: "ctrl"],
  TermButtonLeft: [Language.English: "left"],
  TermButtonMiddle: [Language.English: "middle"],
  TermButtonRight: [Language.English: "right"],

  # What wheel's wedges are, since each wears notation alone.
  TermChoiceJoin: [Language.English: "join"],
  TermChoiceMeet: [Language.English: "meet"],
  TermChoiceProject: [Language.English: "project"],
  TermChoiceMore: [Language.English: "more"],

  # Operations of library, by names that book gives them, beside their notation in help.
  TermOperationAttitude: [Language.English: "attitude"],
  TermOperationSupport: [Language.English: "support"],
  TermOperationSupportAnti: [Language.English: "antisupport"],
  TermOperationBulk: [Language.English: "bulk"],
  TermOperationWeight: [Language.English: "weight"],
  TermOperationUnitize: [Language.English: "unitize"],
  TermOperationComplementLeft: [Language.English: "left complement"],
  TermOperationComplementRight: [Language.English: "right complement"],
  TermOperationDualBulk: [Language.English: "bulk dual"],
  TermOperationDualWeight: [Language.English: "weight dual"],
  TermOperationReverse: [Language.English: "reverse"],
  TermOperationReverseAnti: [Language.English: "antireverse"],
  TermOperationNegate: [Language.English: "negate"],
  TermOperationAdd: [Language.English: "add"],
  TermOperationSubtract: [Language.English: "subtract"],
  TermOperationWedge: [Language.English: "wedge (join)"],
  TermOperationWedgeAnti: [Language.English: "antiwedge (meet)"],
  TermOperationWedgeDot: [Language.English: "geometric product"],
  TermOperationWedgeDotAnti: [Language.English: "geometric antiproduct"],
  TermOperationDot: [Language.English: "inner product"],
  TermOperationDotAnti: [Language.English: "inner antiproduct"],
  TermOperationExpandBulk: [Language.English: "bulk expansion"],
  TermOperationExpandWeight: [Language.English: "weight expansion"],
  TermOperationContractBulk: [Language.English: "bulk contraction"],
  TermOperationContractWeight: [Language.English: "weight contraction"],
  TermOperationProjectCentral: [Language.English: "central projection"],
  TermOperationProjectOrthogonal: [Language.English: "orthogonal projection"],
]
  ## Hold text of every key in each language, written with its key rather than by position.
  ##   Named form is deliberate: inserted row cannot knock `[TipRowSelect: [...], ...]` out of step.
  ##     It also leaves compiler to refuse key with no row, and row that lacks language.

static:
  # Refuse empty cell, which compiler takes for text; it would draw empty tooltip.
  for key, words in LUT_TEXT_BY_WORDING:
    for language, text in words:
      doAssert len(strip(text)) > 0,
        "Key must hold words; got none for `" & $key & "` in `" & $language & "`."



#[ Reading ]#

when defined(js):
  let LUT_CSTRING_BY_WORDING = block:
    ## Hold same table as JS strings, built once at load.
    ##   JS backend holds `string` as bytes, so `cstring` of one is decoded on every ask.
    var lut: array[Wording, array[Language, cstring]]
    for key in Wording:
      for language in Language: lut[key][language] = cstring(LUT_TEXT_BY_WORDING[key][language])
    lut


func wordingText*(language: Language, key: Wording): cstring =
  ## Report words `key` stands for in `language`.
  ##   Named for what it returns, as `nimBasisName` is. `wordingOf` named key twice over, since
  ##   key *is* wording.
  ##   Total by construction: table is indexed by enums and compiler refuses gap.
  ##     So there is no miss and no fallback for one.
  ##   `cstring` rather than `string`: tooltip is asked for once per control per frame.
  ##     Returning `string` would copy static text on every one of them.
  ##     `cstring` of `const` row points at bytes already in binary, and allocates nothing.
  when nimvm: cstring(LUT_TEXT_BY_WORDING[key][language])  # `help` builds its rows so.
  else:
    when defined(js):
      # Read of `let` global counts as side effect; this one is written once, at load.
      {.cast(noSideEffect).}: LUT_CSTRING_BY_WORDING[key][language]
    else: cstring(LUT_TEXT_BY_WORDING[key][language])


func demoWording*(language: Language, objects: int, is_default: bool): string =
  ## Report text for one demo size, which names size it loads.
  ##   Composed rather than stored, since sentence carries number only caller knows. Parts are
  ##   here so wording stays in one file; caller supplies figure alone.
  case language
  of Language.English:
    "Load the orrery at " & $objects & " objects: the real solar neighbourhood to scale, one " &
        "unit one astronomical unit, Sol at the origin, every drawable kind present. The same " &
        "arrangement at every size, reaching further into the star catalogue as it grows." &
        (if is_default: " The size everything opens on." else: "")


const NAME_AUTHORITY* = "Projective Geometric Algebra Illuminated"
  ## Name book this project replicates, as its author titled it.
  ##   Not catalogue row: it names no control and carries no sentence, and no translator
  ##   renames book.

const  #  Spell path that stands above name of application, as `koch name-pages` prints it.
  #   No catalogue row either: names of folders, which no translator renames.
  #   `pages/shell.html` holds same parts in its markup, and suite holds both equal.
  PLACES_PATH*: array[2, tuple[name, address: string]] = [
    ("Delegations", "https://claude.ai/artifact/6GF2uGVac5PPzAhY5Cnf1c"),
    ("Ronri", "https://claude.ai/artifact/1L8RmVJu8Aua2FbFCFyt3U"),
  ]  ## Name page of repository, then page of domain, and where each opens.
  MARK_PATH* = "›"  ## Separate names of path, with blank on each side.


func captionWindow*(language: Language): string =
  ## Report caption desktop window wears: authority it replicates, then application's name.
  ##   Composed rather than stored, as `demoWording` is: half is catalogue's and half is
  ##       this project's subject.
  ##   Second copy of name is exactly what drifted.
  ##     Window and page once cased it two ways, and no sweep reached entry point holding it.
  ##   Lives here rather than beside window so suite can hold it.
  ##     `main` links SDL and GL, which no test binary carries.
  case language
  of Language.English: NAME_AUTHORITY & " — " & $wordingText(language, NameTitle)


func isNamingControl*(key: Wording): bool =
  ## Report whether `key` names control rather than carrying prose.
  ##   Read from key's own first word, which enum's doc above fixes.
  ##     Suite catches key added without kind in its name.
  ##     Such key is not classified wrongly in silence.
  ##   For suite, which holds prose to sentence's shape and label to label's.
  ##     Label "add" is not sentence and must not be asked to end like one.
  ($key).startsWith("Name")


func isSaid*(key: Wording): bool =
  ## Report whether `key` is name that screen reader alone says.
  ##   Read from key's first word, as `isNamingControl` is.
  ($key).startsWith("Say")


func isTerm*(key: Wording): bool =
  ## Report whether `key` is word that sentence, list or picker places as it stands.
  ##   Read from key's first word, as `isNamingControl` is.
  ($key).startsWith("Term")


func isHelpCell*(key: Wording): bool =
  ## Report whether `key` is cell of help table rather than sentence or label.
  ##   Read from key's first word, as `isNamingControl` is.
  ##   Cell is fragment reader reads across its row.
  ##     No capital opens it and no full stop closes it.
  ##     So suite holds it to neither shape, and to its own.
  ($key).startsWith("Help")



func totalTip*(language: Language, steps: int): string =
  ## Say what window's total of memory adds up, by how many steps undo keeps.
  case language
  of Language.English:
    "Every fixed reservation this binary makes for itself, added up: the program arena and both " &
        "frame arenas at their full capacity (committed whether or not they're ever filled), " &
        "the object pool above, the undo timeline -- which is " & $steps & " more whole copies " &
        "of that pool, and the largest single entry here -- tessellation storage, and the " &
        "panel's own state. Excludes whatever Dear ImGui, SDL, or the graphics driver allocate " &
        "on their own account, which this process cannot see or account for."



#[ Help Composed ]#

func withButton*(language: Language, button: string, key: Wording): string =
  ## Write help cell naming which button does it: `left-click an object`.
  ##   Button's name is `interaction`'s, read from its own enum; hyphen and cell are here.
  case language
  of Language.English: button & "-" & $wordingText(language, key)


func sectionNamed*(language: Language, key: Wording): string =
  ## Write help cell naming panel section by heading it wears: `the apply section`.
  case language
  of Language.English: "the " & $wordingText(language, key) & " section"


func wedgeNamed*(language: Language, label: string): string =
  ## Write help cell naming wheel wedge by label it wears: `the … wedge`.
  case language
  of Language.English: "the " & label & " wedge"


func namesJoined*(language: Language, names: openArray[string]): string =
  ## Write help cell listing several keys or controls: `w, a, s, d`.
  case language
  of Language.English: names.join(", ")


func pathNamed*(language: Language, keys: openArray[Wording]): string =
  ## Write help cell naming menu path by its buttons: `save scene`.
  case language
  of Language.English:
    var said: seq[string]
    for key in keys: said.add($wordingText(language, key))
    said.join(" ")


func wheelWordsTaught*(
  language: Language, taught: openArray[tuple[notation, word: string]]
): string =
  ## Say which notation each wheel wedge wears, and which word that notation is.
  ##   Notation first: reader arrives holding what wedge said and wants its name.
  ##   Sentence of its own, which `help` sets after `NoteTabDrag`.
  case language
  of Language.English:
    var said: seq[string]
    for (notation, word) in taught: said.add(notation & " is " & word)
    said[0..<said.len-1].join(", ") & " and " & said[^1] & "."



#[ Names Said Aloud ]#

func actSaid*(language: Language, act: Wording, label: string): string =
  ## Name button of object's row by what it does and object it does it to: `edit ground`.
  ##   Eye reads object beside button, and ear meets button alone.
  case language
  of Language.English: $wordingText(language, act) & " " & label



#[ Outcomes ]#

func appendWording*(
  storage: var openArray[char], cursor: var int, language: Language, key: Wording
) =
  ## Write words of `key` straight into `storage`, as line that window redraws each frame needs.
  appendChars(storage, cursor, LUT_TEXT_BY_WORDING[key][language])


func appendUndrawn*(
  storage: var openArray[char], cursor: var int, language: Language, kind: Wording
) =
  ## Write what value is, and that it draws nothing: `mixed grade, nothing to draw`.
  case language
  of Language.English:
    appendWording(storage, cursor, language, kind)
    appendChars(storage, cursor, ", nothing to draw")


func handlesFree(language: Language, count: int): string =
  ## Name `count` handles that hold no object, singular where there is one.
  case language
  of Language.English: (if count == 1: "1 handle free" else: $count & " handles free")


func objectsCounted*(language: Language, count: int): string =
  ## Name `count` objects, singular where there is one.
  ##   "1 object", never "1 object(s)".
  ##     Parenthesis is what writing says when it holds count and will not spend word on it.
  ##   Term that sentence below places as it stands (Article XIII.3).
  case language
  of Language.English: (if count == 1: "1 object" else: $count & " objects")


func appendShownCounted*(
  storage: var openArray[char]; cursor: var int; language: Language; shown, total: int
) =
  ## Write how many objects search leaves listed, of how many scene holds: `12 of 5038 shown`.
  ##   Straight into `storage`, since window redraws it every frame.
  ##   Page reads same through bridge, so glue between two counts is written once.
  case language
  of Language.English:
    appendInt(storage, cursor, shown)
    appendChars(storage, cursor, " of ")
    appendInt(storage, cursor, total)
    appendChars(storage, cursor, " shown")


func deletedMessage*(language: Language, count: int): string =
  ## Report whole selection leaving scene.
  case language
  of Language.English: "Deleted " & objectsCounted(language, count) & "."


func visibilityMessage*(language: Language, count: int, is_shown: bool): string =
  ## Report whole selection being shown or hidden.
  ##   Reads way button that did it read, which is what selection would become.
  case language
  of Language.English:
    (if is_shown: "Showed " else: "Hid ") & objectsCounted(language, count) & "."


func addedMessage*(language: Language, label: string): string =
  ## Report object joining scene under `label`.
  case language
  of Language.English: "Added `" & label & "`."


func savedMessage*(language: Language, label: string): string =
  ## Report edit to object already in scene being committed.
  case language
  of Language.English: "Saved `" & label & "`."


func deletedMessage*(language: Language, label: string): string =
  ## Report one object leaving scene.
  case language
  of Language.English: "Deleted `" & label & "`."


func derivedMessage*(language: Language; label, kind: string): string =
  ## Report operation deriving object `label` of `kind`.
  ##   Was written at four sites, one per front-end and two in shared code.
  ##     One edit would have moved one of them.
  case language
  of Language.English: label & " gave " & kind & "."


func operandsReadyMessage*(language: Language; source, destination: string): string =
  ## Report drag handing its two objects to apply picker.
  case language
  of Language.English: source & " and " & destination & " ready to apply."


func undrawableMessage*(language: Language, label: string): string =
  ## Refuse drag whose operation gives object that nothing can draw.
  case language
  of Language.English: label & " makes nothing drawable; nothing added."


func pairUndrawableMessage*(language: Language; source, destination: string): string =
  ## Refuse drag between two objects that no operation draws anything from.
  case language
  of Language.English:
    source & " and " & destination & " make nothing drawable; nothing added."


func sceneHoldsMessage*(language: Language, capacity: int, label: string): string =
  ## Refuse drag for want of free handle, by object that it would have added.
  case language
  of Language.English:
    "The scene holds all " & $capacity & " objects it can; " & label & " was not added."


func orreryMessage*(language: Language; count, capacity: int): string =
  ## Report demo scene replacing whatever stood before it.
  case language
  of Language.English:
    "Loaded the orrery: " & objectsCounted(language, count) & ", " &
        handlesFree(language, capacity - count) & "."



#[ Files ]#

type FilePart* = enum
  ## Define part of scene file that reading stopped in, for file cut short.
  Count, Object, Label, Geometry, Radius, Shine


func fileSavedMessage*(language: Language, name: string): string =
  ## Report host having saved file under `name`.
  ##   Apart from `savedMessage`, which is edit to object: two meanings, one English word.
  case language
  of Language.English: "Saved `" & name & "`."


func fileSharedMessage*(language: Language, name: string): string =
  ## Report file handed to platform's share sheet.
  case language
  of Language.English: "Shared `" & name & "`."


func fileHandedMessage*(language: Language, name: string): string =
  ## Report file handed to browser, which says itself what became of it.
  case language
  of Language.English: "Handed `" & name & "` to the browser to download."


func imageWrittenMessage*(language: Language, path: string; width, height: int): string =
  ## Report image written to `path`, by its size in pixels.
  case language
  of Language.English: "Wrote " & $width & "x" & $height & " frame to `" & path & "`."


func imageTooLargeMessage*(
  language: Language; width, height, width_most, height_most: int
): string =
  ## Say that image was not written, since window is larger than one image holds.
  case language
  of Language.English:
    "No image written: this window is " & $width & "x" & $height & " pixels, and an image holds " &
      "no more pixels than " & $width_most & "x" & $height_most & "."


func sceneReadyMessage*(language: Language, count: int): string =
  ## Report scene file waiting behind link, by how many objects it holds.
  case language
  of Language.English:
    "A scene file holding " & objectsCounted(language, count) & " is ready."


func imageReadyMessage*(language: Language; width, height: int): string =
  ## Report image waiting behind link, by its size in pixels.
  case language
  of Language.English:
    "An image of this view is ready, at " & $width & " × " & $height & " pixels."


func linkSaving*(language: Language, name: string): string =
  ## Name link that saves file under `name`.
  case language
  of Language.English: "save " & name


func sceneSavedMessage*(language: Language, path: string, count: int): string =
  ## Report scene written to `path`, by how many objects it holds.
  case language
  of Language.English: "Saved " & objectsCounted(language, count) & " to `" & path & "`."


func fileAbsentMessage*(language: Language, path: string): string =
  ## Refuse path that no file stands at.
  case language
  of Language.English: "No such file `" & path & "`."


func fileUnreadMessage*(language: Language, path: string): string =
  ## Refuse file that could not be read at all.
  case language
  of Language.English: "Could not read `" & path & "`."


func fileUnwrittenMessage*(language: Language, path: string): string =
  ## Say that file could not be written whole, and what to look at.
  ##   Path comes last, since window cuts end of message past `message.MESSAGE_MAX`.
  case language
  of Language.English: "Not saved: the disk is full, or it refuses `" & path & "`."


func fileForeignMessage*(language: Language, path: string): string =
  ## Refuse file that is no scene file.
  case language
  of Language.English: "`" & path & "` is not a scene file."


func fileVersionMessage*(language: Language, path: string): string =
  ## Refuse scene file of version that this build cannot read.
  case language
  of Language.English: "`" & path & "` is a scene file of a version this build cannot read."


func fileBasisMessage*(language: Language, path: string, terms: int): string =
  ## Refuse scene file of another algebra, by how many terms this build's multivector has.
  case language
  of Language.English:
    "`" & path & "` was saved under a different PGA dimension or metric; this build reads " &
        $terms & "-term multivectors."


func fileFullMessage*(language: Language, path: string; count, capacity: int): string =
  ## Refuse scene file that holds more objects than this build does.
  case language
  of Language.English:
    "`" & path & "` holds " & objectsCounted(language, count) & ", more than the " & $capacity &
        " that this build can hold."


func fileCutMessage*(language: Language, path: string, index: int, part: FilePart): string =
  ## Refuse scene file that ends partway, by object and part of it that reading stopped in.
  ##   One whole sentence for each part, since language may inflect word for it.
  case language
  of Language.English:
    case part
    of FilePart.Count: "`" & path & "` is truncated; no object count."
    of FilePart.Object: "`" & path & "` is truncated partway through object " & $index & "."
    of FilePart.Label:
      "`" & path & "` is truncated partway through object " & $index & "'s label."
    of FilePart.Geometry:
      "`" & path & "` is truncated partway through object " & $index & "'s geometry."
    of FilePart.Radius:
      "`" & path & "` is truncated partway through object " & $index & "'s radius."
    of FilePart.Shine:
      "`" & path & "` is truncated partway through object " & $index & "'s shine."


func fileInkMessage*(language: Language, path: string, index: int): string =
  ## Refuse scene file whose object names ink or radius this build has none of.
  case language
  of Language.English:
    "`" & path & "` names an unknown palette index or radius for object " & $index & "."


func fileLoadedMessage*(language: Language, path: string, count: int): string =
  ## Report scene file replacing scene, by how many objects it held.
  case language
  of Language.English: "Loaded " & objectsCounted(language, count) & " from `" & path & "`."



#[ Readings ]#

const  #  Count bytes of each unit that readings of memory are written in.
  BYTES_KIBIBYTE = 1024.0
  BYTES_MEBIBYTE = 1024.0 * BYTES_KIBIBYTE


func appendDegrees*(
  storage: var openArray[char], cursor: var int, language: Language, radians: float
) =
  ## Write angle panel reads off camera, in degrees, straight into `storage`.
  ##   Degrees rather than radians: reading is for eye, and nothing types it back.
  case language
  of Language.English:
    appendMagnitude(storage, cursor, radToDeg(radians))
    appendChars(storage, cursor, "°")


func appendSpeedLight*(
  storage: var openArray[char], cursor: var int, language: Language, multiple: float
) =
  ## Write speed panel reads, as multiple of speed of light, straight into `storage`.
  ##   Caller divides by `camera.SPEED_LIGHT`, which is this build's reporting unit.
  ##   Unit is glue this composer owns, as `objectsCounted` owns its noun.
  case language
  of Language.English:
    appendMagnitude(storage, cursor, multiple)
    appendChars(storage, cursor, " c")


func appendRuler*(
  storage: var openArray[char], cursor: var int, language: Language, span: float
) =
  ## Write length scale bar claims, in world units, straight into `storage`.
  ##   Noun is glue this composer owns, as `appendSpeedLight` owns its unit.
  ##   Singular at one, which 1-2-5 step lands on once in each ten decades.
  case language
  of Language.English:
    appendMagnitude(storage, cursor, span)
    appendChars(storage, cursor, if span == 1.0: " unit" else: " units")


func appendObjectsHeld*(
  storage: var openArray[char]; cursor: var int; language: Language; count, capacity: int
) =
  ## Write how many objects scene holds, of how many it can, beside objects heading.
  case language
  of Language.English:
    appendChars(storage, cursor, "(")
    appendInt(storage, cursor, count)
    appendChars(storage, cursor, " of ")
    appendInt(storage, cursor, capacity)
    appendChars(storage, cursor, ")")


func appendShare*(
  storage: var openArray[char],
  cursor: var int,
  language: Language,
  percent: float,
  samples: int,
) =
  ## Write share of busy samples, and how many samples it rests on: `12.3%, n 400`.
  case language
  of Language.English:
    appendFixed(storage, cursor, percent, 1)
    appendChars(storage, cursor, "%, n ")
    appendInt(storage, cursor, samples)


func appendCrossing*(
  storage: var openArray[char], cursor: var int, language: Language, mean: float, frames: int
) =
  ## Write values crossing boundary for each frame, and how many frames mean rests on.
  case language
  of Language.English:
    appendFixed(storage, cursor, mean, 1)
    appendChars(storage, cursor, ", n ")
    appendInt(storage, cursor, frames)


func appendMemory*(
  storage: var openArray[char]; cursor: var int; language: Language; used, capacity: float
) =
  ## Write bytes used of bytes there are, in mebibytes: `12.1 / 4096 MiB`.
  case language
  of Language.English:
    appendFixed(storage, cursor, used / BYTES_MEBIBYTE, 1)
    appendChars(storage, cursor, " / ")
    appendFixed(storage, cursor, capacity / BYTES_MEBIBYTE, 0)
    appendChars(storage, cursor, " MiB")



#[ Readings of Window ]#

# Window's own diagnostics write these every frame, straight into caller's storage.

func appendDuration*(
  storage: var openArray[char], cursor: var int, language: Language, milliseconds: float
) =
  ## Write one duration in place: `27.2 ms`. Sibling of `durationReading`, which gives text.
  case language
  of Language.English:
    appendFixed(storage, cursor, milliseconds, 1)
    appendChars(storage, cursor, " ms")


func appendFrame*(
  storage: var openArray[char], cursor: var int, language: Language, milliseconds: float
) =
  ## Write mean time of one frame, and rate it gives: `16.67 ms (60 fps)`.
  ##   Rate stops at 1000, since clock of 1 ms can read frame as none at all.
  case language
  of Language.English:
    appendFixed(storage, cursor, milliseconds, 2)
    appendChars(storage, cursor, " ms (")
    appendFixed(storage, cursor, 1000.0 / max(milliseconds, 1.0), 0)
    appendChars(storage, cursor, " fps)")


func appendStageTime*(
  storage: var openArray[char];
  cursor: var int;
  language: Language;
  milliseconds, milliseconds_median: float;
) =
  ## Write what one stage of frame takes, and its settled figure in brackets: `4.21 (4.10) ms`.
  ##   Row holds figure of five characters twice, so longer time drops decimals.
  func digits(milliseconds: float): int =
    ## Count decimals that time keeps within five characters.
    if milliseconds < 99.995: 2 elif milliseconds < 999.95: 1 else: 0

  case language
  of Language.English:
    appendFixed(storage, cursor, milliseconds, milliseconds.digits)
    appendChars(storage, cursor, " (")
    appendFixed(storage, cursor, milliseconds_median, milliseconds_median.digits)
    appendChars(storage, cursor, ") ms")


func appendStageCopies*(
  storage: var openArray[char]; cursor: var int; language: Language; copies, bytes: float
) =
  ## Write what one stage copied in frame, for reader who rests on its row: `12 copies, 3.4 KiB`.
  case language
  of Language.English:
    appendFixed(storage, cursor, copies, 0)
    appendChars(storage, cursor, if round(copies) == 1.0: " copy, " else: " copies, ")
    appendFixed(storage, cursor, bytes / BYTES_KIBIBYTE, 1)
    appendChars(storage, cursor, " KiB")


func appendVertices*(
  storage: var openArray[char], cursor: var int, language: Language, vertices: int
) =
  ## Write how many vertices frame drew.
  case language
  of Language.English:
    appendInt(storage, cursor, vertices)
    appendChars(storage, cursor, if vertices == 1: " vertex" else: " vertices")


func appendMemoryPeak*(
  storage: var openArray[char]; cursor: var int; language: Language; peak, capacity: float
) =
  ## Write most bytes one frame has used of bytes it may, in kibibytes.
  case language
  of Language.English:
    appendChars(storage, cursor, "peak ")
    appendFixed(storage, cursor, peak / BYTES_KIBIBYTE, 0)
    appendChars(storage, cursor, " KiB / ")
    appendFixed(storage, cursor, capacity / BYTES_KIBIBYTE, 0)
    appendChars(storage, cursor, " KiB")


func appendMemoryTotal*(
  storage: var openArray[char], cursor: var int, language: Language, total: float
) =
  ## Write sum of every reservation, in mebibytes.
  case language
  of Language.English:
    appendFixed(storage, cursor, total / BYTES_MEBIBYTE, 1)
    appendChars(storage, cursor, " MiB")


func appendPool*(
  storage: var openArray[char]; cursor: var int; language: Language; active, free: int
) =
  ## Write how many handles of object pool hold object, and how many are free.
  case language
  of Language.English:
    appendInt(storage, cursor, active)
    appendChars(storage, cursor, " active, ")
    appendInt(storage, cursor, free)
    appendChars(storage, cursor, " free")


func appendHandleMemory*(
  storage: var openArray[char], cursor: var int, language: Language, bytes: int
) =
  ## Write bytes one handle of object pool holds.
  case language
  of Language.English:
    appendInt(storage, cursor, bytes)
    appendChars(storage, cursor, " B/handle")



#[ Readings of Page ]#

# Page's own diagnostics write these five times each second while they are shown.
#   So each returns `string`, which window's readings above may not: they are drawn each frame.

func framesCounted*(language: Language, count: int): string =
  ## Name `count` frames, singular where there is one; term, as `objectsCounted` is.
  case language
  of Language.English: (if count == 1: "1 frame" else: $count & " frames")


func durationReading*(language: Language, milliseconds: float): string =
  ## Write one duration: `27.2 ms`. Sibling of `appendDuration`, which writes in place.
  case language
  of Language.English: fixedText(milliseconds, 1) & " ms"


func tailReading*(language: Language, milliseconds: float, frames: int): string =
  ## Write what slowest frame in hundred took, and how many frames it rests on.
  case language
  of Language.English:
    "1 in 100: " & durationReading(language, milliseconds) & " · " &
        framesCounted(language, frames)


func axisReading*(language: Language, milliseconds: float, is_logarithmic: bool): string =
  ## Write what axis of curve spans, and scale it is read against.
  ##   Mode is named here as well as lit on its own switch, so picture of drawer says which.
  case language
  of Language.English:
    "frames under · 0–" & fixedText(milliseconds, 0) & " ms" &
        (if is_logarithmic: " · log" else: "")


func tallyReading*(language: Language; drawn, standing: int): string =
  ## Write how many things step drew, beside its name: `(3)`, or `(3 of 5)` where some were not.
  case language
  of Language.English:
    if drawn == standing: "(" & $drawn & ")" else: "(" & $drawn & " of " & $standing & ")"


func slowestPart*(language: Language, name: string, milliseconds: float): string =
  ## Write one part of slowest frame: step, listener or event, and what it took.
  case language
  of Language.English: name & " " & fixedText(milliseconds, 1)


func slowestSide(language: Language, total: float, parts: openArray[string]): string =
  ## Write one side of slowest frame, with its largest parts: `27.2 (build 14.6, ui 12.1)`.
  ##   No bracket stands where no part is named.
  case language
  of Language.English:
    fixedText(total, 1) & (if parts.len == 0: "" else: " (" & parts.join(", ") & ")")


func slowestReading*(
  language: Language, own: float, parts_own: openArray[string], rest: float,
  parts_rest: openArray[string],
): string =
  ## Write slowest frame split between program and rest of it, each with its largest parts.
  ##   Rest is browser's part on page, and wait for display in window.
  ##   `27.2 (build 14.6, ui 12.1) · 3.1 (render 3.0)`.
  case language
  of Language.English:
    slowestSide(language, own, parts_own) & " · " & slowestSide(language, rest, parts_rest)


func handlesSaid*(language: Language; count, capacity: int): string =
  ## Say what picture of object pool shows, for reader who cannot see it.
  case language
  of Language.English:
    $count & " of " & $capacity & " object handles in use, one cell each"
