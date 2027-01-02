## Hold every word that pages show to person, by message and language (Article XIII).
##   Message with no value is one row of `LUT_WORDS_BY_MESSAGE`. Message that holds value is one
##     routine, whose `case` over language gives whole sentence in each branch.
##   Pages are static, so each build shows one language, `LANGUAGE_SHOWN`. Every routine here takes
##     it as default. So no caller can forget it, and second language stops build in each routine.
##     Cost: page that switches language in place needs language as argument of each renderer.
##   Words hold no markup, so they stand in text and in attribute alike. Value can be markup, as
##     link or code, and doc of its routine says so.
##   Data is no word of this table: text of proposal, name of operation, citation, commit, date.
##     Nor is notation, as `𝐮⟑⁰` or `ns`. `toData` marks each such text for check of words.
##   Message for person who works on code stays in code that emits it, as findings do (XIII.2).
##   Library map draws its words as tokens, as `@MapInput@`, which `svgWorded` fills.
##     Cost: file of map opened alone shows tokens.
##   Build under `-d:pga_benchmark.words_long` serves `drive` alone (`worded.nim`). There each
##     message stands in brackets and runs longer. Each datum stands between marks that draw
##     nothing. So word outside both is literal that no table holds, and box that cuts longer
##     words shows.
##   `walker.nim` reads this file too. It binds its words at compile time, so its script carries
##     those alone, and no table.

{.experimental: "strictFuncs".}

import std/[options, strutils]
from std/unicode import runeLen


const
  IS_LONG* {.define: "pga_benchmark.words_long".} = false
    ## Tell whether build shows false language, longer and in brackets, for `drive` alone.
  MARK_MESSAGE_OPEN* = "⟦"  ## Open message in false language.
  MARK_MESSAGE_CLOSE* = "⟧"  ## Close message in false language.
  MARK_DATA_OPEN* = "\u2063"  ## Open datum in false language; character draws nothing.
  MARK_DATA_CLOSE* = "\u2064"  ## Close datum in false language; character draws nothing.
  MARK_TOKEN* = '@'  ## Open and close token of library map, around name of its message.


type
  Language* {.pure.} = enum  ## Define languages that pages show, each by its tag of BCP 47.
    English = "en"

  Message* {.pure.} = enum  ## Define each message that holds no value, by part that shows it.
    # Bar of path and views, and title of each tab.
    ViewHome  # Home, last in path and heading of its page.
    ViewProgress
    ViewPerformance
    ViewProposals
    ViewRepository  # Page of repository, first in path.
    Domain  # Domain of project, second in path.
    PathNamed  # Name of path, for screen reader.
    ViewsNamed  # Name of list of views, for screen reader.
    SearchHost  # Description that search of host reads and shows.
    # Home.
    HomeViews
    HomeProposals  # Heading over cards of proposals.
    CardProgressMeasure  # Stands under figure, as `35/47`.
    CardProposalsMeasure  # Stands under figure, as `2/20`.
    # Words that more than one page shows with one meaning.
    SideLibrary  # Whose figure bar, tip or row of table shows, as next three.
    SideBound
    SideReference
    SideDense
    SideNew  # Function that pin lacks.
    SideGone  # Function that change drops.
    ColumnOperation
    ColumnMultiplies  # Count of multiply operations, over column, as next three.
    ColumnBytesMoved
    ColumnTime
    ColumnFills
    ColumnMeasurand
    ColumnFunction
    ColumnPin  # Figure of library at pin.
    ColumnChanged  # Figure of library with change.
    ColumnRatio
    ColumnProposal
    NoneProposals  # Stands where no proposal fits its line.
    NoneOperators  # Stands where library gives no operator of box.
    NoneFigure  # Stands beside bar where nothing gives its figure.
    Untimed  # Stands where bar of time has nothing to show.
    DependsOn  # Proposals that this one needs first.
    BlocksRejected  # Proposals that need this one.
    SelectionClear
    # Performance: header, facts and sums.
    CountsExact
    TypedShow  # Beside checkbox that shows them.
    AlgebrasNamed  # Name of tabs, for screen reader.
    FactOperationsMultiplies  # Beside share, as `31/39`, as next three.
    FactOperationsBytes
    FactMeasurandsMultiplies
    FactMeasurandsBytes
    FactFill  # Beside share, as `12%`.
    SumMultiplies
    SumBytes
    SumLibrary  # Legend of bar.
    # Performance: legend, controls and heads of columns.
    LegendBar
    LegendOriginGeneral
    LegendOriginTyped
    LegendRuns  # Tick on bar for each run.
    ControlFind  # Beside box to type in, as next four beside lists.
    ControlSort
    ControlShow
    ControlOperation
    ControlOperand
    SortBytes  # Order of rows, as next six.
    SortMultiplies
    SortTime
    SortSpread
    SortDivides
    SortChecks
    SortDocket
    ShowAll  # Rows that list keeps, as next nine.
    ShowOver
    ShowOverMultiplies
    ShowOverBytes
    ShowAtBound
    ShowChain  # Operations that several products make.
    ShowChecks
    ShowFills
    ShowNan
    ShowTyped
    OperationEvery
    OperandAny
    Scale  # Beside labels of axis, on narrow screen.
    RowsShown  # Before count of rows that list keeps.
    # Performance: one row.
    MeasureMultiplies  # Name of measure beside bar, as next two, and over column.
    MeasureBytes
    MeasureTime
    BytesRead  # Over column of table, as next four.
    BytesWritten
    BytesFill
    BytesIntermediates
    BytesCopies
    FunctionLacking
    RunLacking
    ShapeLacking
    # Performance: proposals against bound, and method.
    ParityTitle
    ParityNote
    ParityKept  # Legend of bar, as next two.
    ParityGained
    ParityLost
    ParityAlgebra  # Over column.
    ParityMultiplies
    ParityBytes
    MethodTitle
    Method  # Set in columns by spaces, in font face of code.
    # Evaluation, on pages of proposals and marginalia.
    EvaluationLacking  # Chip.
    EvaluationUnmeasured
    ColumnServed
    FunctionNew
    FunctionGone
    MovedNone
    EditDefines  # Before signatures of what edit adds.
    EditInside  # Before signature of routine that edit sits in.
    FileHeld
    FileHeldNote
    FileLacking
    FileLackingNote
    DigestMoved
    FileAdded  # What change does to file, as next three.
    FileAbsent
    FileReplaced
    FileEdited
    DefinitionAdded  # What change does to definition, as next two.
    DefinitionChanged
    DefinitionRemoved
    BodyRemoved  # Body of routine.
    LinesOther  # Lines in no definition.
    EditWritten  # Edit that does not fit its file, so shown as its author wrote it.
    EditPartial  # Why edit whose quote stands once still misfits.
    # Proposals: list and graph.
    TabsNamed  # Name of tabs, for screen reader.
    TabMarginalia
    StandingProposed  # Where proposal stands, as next three.
    StandingImplemented
    StandingDeferred
    StandingWithdrawn
    TestedApart  # Stands where evaluation of proposal would.
    ListLead
    GraphTitle
    GraphEmpty
    GraphNote
    ListTitle
    ColumnRead  # Over ticks that show proposal below.
    ColumnStanding
    ColumnClaims
    ReadingTitle
    ReadingHint
    PageOwn  # Link to page of proposal alone.
    BlocksNone  # No proposal needs this one.
    LayerFirst  # What layer of graph holds, as next four.
    LayerThis
    LayerBases  # Proposals that this one builds on.
    LayerDependents  # Proposals that build on this one.
    LayerFarther  # Proposals more than one link away.
    # One proposal.
    SectionProblem
    SectionIdea
    SectionAlternatives
    SectionCosts
    SectionDecisions
    SectionCode
    SectionEvidence
    Appendix
    TriedAtPin  # Before verdict of evaluation at each algebra.
    ClaimsTitle
    ClaimHolds
    ClaimFails
    ClaimsUnchecked
    EvidenceTitle
    EvidenceDeferred
    EvidenceNimony
    NotesTitle
    LandingTitle
    FilesTitle
    FilesNimonyTitle
    ChangeLacking
    # Marginalia.
    MarginaliaLead
    MarginaliaChanges
    MarginaliaNotes
    # Progress.
    BoxesRead
    CompletionTitle
    MapTitle
    BoxesTitle
    ColumnBlock
    ColumnBox
    ColumnLibrary  # Over names that library gives operation of box.
    ColumnState
    StateTabled  # Library builds box from table of its own.
    StateComposed
    StateMissing
    # Walker of library map, at foot of view.
    WalkThis  # Selected box, where others show arrow and hops.
    WalkSelected
    WalkUp
    WalkDown
    # Library map: blocks, which take names that chapters of code take.
    BlockBases
    BlockMetric
    BlockParts
    BlockTransitional
    BlockInterior
    BlockGeometric
    BlockHomogeneous
    BlockNorms
    BlockProperties
    BlockPropertiesConformal
    BlockMeasures
    BlockProjections
    BlockMotions
    # Library map: legend and notes.
    MapInput  # Beside sample of box, as next five.
    MapElement
    MapTable
    MapTableAnti
    MapMissing
    MapBoxesOther
    MapRigid  # In colour of what holds in rigid algebra alone.
    MapConformal  # In colour of what holds in conformal algebra alone.
    MapTaken  # Beside sample of line, as next five.
    MapTested
    MapIntended
    MapFaded
    MapWrong
    MapShared
    MapNoteParts  # Under block of homogeneous scalars, as next one.
    MapNoteForms
    MapNoteRoot  # Under formula of radius norm.
    MapOnto  # Opens formula of projection, with its operands as book names them.
    MapByMotor  # Opens formula of motion operator, as next one.
    MapByFlector
    MapMotor  # Under formula that names operator, as next one.
    MapFlector
    MapNoteTables  # At foot.
    MapNamed  # Name of drawing, for screen reader, as next one.
    MapDescribed

  Fact* {.pure.} = enum  ## Define what each figure of Progress counts, in order shown.
    BoxesTabled  # Boxes library builds from table of their own, of all boxes.
    BoxesComposed
    BoxesMissing
    RoutesTaken
    RoutesWrong
    RoutesTested
    RoutesIntended
    RoutesFaded
    Crossings

  Words = array[Language, string]  ## Define words of one message in each language.


const LUT_WORDS_BY_MESSAGE*: array[Message, Words] = [
  # Bar of path and views, and title of each tab.
  Message.ViewHome: [Language.English: "PGA Benchmark"],
  Message.ViewProgress: [Language.English: "Progress"],
  Message.ViewPerformance: [Language.English: "Performance"],
  Message.ViewProposals: [Language.English: "Proposals"],
  Message.ViewRepository: [Language.English: "Delegations"],
  Message.Domain: [Language.English: "Ronri"],
  Message.PathNamed: [Language.English: "Path"],
  Message.ViewsNamed: [Language.English: "Views"],
  Message.SearchHost: [
    Language.English:
      "Page of a benchmark of a Nim library for projective and conformal geometric algebra. It " &
      "shows measured times and operation counts, or one proposed change with its reasons, its " &
      "diff and its measurements. A reader filters, sorts and opens rows, and the page saves " &
      "nothing."
  ],
  # Home.
  Message.HomeViews: [Language.English: "three views of the library at the pin"],
  Message.HomeProposals: [Language.English: "Every proposal"],
  Message.CardProgressMeasure: [Language.English: "boxes built from a table of their own"],
  Message.CardProposalsMeasure: [Language.English: "proposals undecided"],
  # Words that more than one page shows with one meaning.
  Message.SideLibrary: [Language.English: "library"],
  Message.SideBound: [Language.English: "multivector lower bound"],
  Message.SideReference: [Language.English: "reference"],
  Message.SideDense: [Language.English: "dense form"],
  Message.SideNew: [Language.English: "new"],
  Message.SideGone: [Language.English: "gone"],
  Message.ColumnOperation: [Language.English: "Operation"],
  Message.ColumnMultiplies: [Language.English: "Multiplies"],
  Message.ColumnBytesMoved: [Language.English: "Bytes moved"],
  Message.ColumnTime: [Language.English: "Time"],
  Message.ColumnFills: [Language.English: "Zero fills"],
  Message.ColumnMeasurand: [Language.English: "Measurand"],
  Message.ColumnFunction: [Language.English: "Function"],
  Message.ColumnPin: [Language.English: "Pin"],
  Message.ColumnChanged: [Language.English: "Changed"],
  Message.ColumnRatio: [Language.English: "Ratio"],
  Message.ColumnProposal: [Language.English: "Proposal"],
  Message.NoneProposals: [Language.English: "none"],
  Message.NoneOperators: [Language.English: "none"],
  Message.NoneFigure: [Language.English: "none"],
  Message.Untimed: [Language.English: "untimed"],
  Message.DependsOn: [Language.English: "Depends on"],
  Message.BlocksRejected: [Language.English: "Blocks if rejected"],
  Message.SelectionClear: [Language.English: "Clear selection"],
  # Performance: header, facts and sums.
  Message.CountsExact: [Language.English: "counts read from emitted C, exact"],
  Message.TypedShow: [Language.English: "typed measurands"],
  Message.AlgebrasNamed: [Language.English: "Algebra"],
  Message.FactOperationsMultiplies: [
    Language.English:
      "operations at multivector bound on multiplies"
  ],
  Message.FactOperationsBytes: [
    Language.English:
      "operations at multivector bound on bytes moved"
  ],
  Message.FactMeasurandsMultiplies: [
    Language.English:
      "measurands at multivector bound on multiplies"
  ],
  Message.FactMeasurandsBytes: [
    Language.English:
      "measurands at multivector bound on bytes moved"
  ],
  Message.FactFill: [Language.English: "zero fill, as share of library's modelled bytes"],
  Message.SumMultiplies: [Language.English: "Multiplies, summed"],
  Message.SumBytes: [Language.English: "Bytes moved, summed"],
  Message.SumLibrary: [Language.English: "library now"],
  # Performance: legend, controls and heads of columns.
  Message.LegendBar: [Language.English: "library over what it is measured against, log scale"],
  Message.LegendOriginGeneral: [
    Language.English:
      "×1: multivector lower bound for counts, dense form for time"
  ],
  Message.LegendOriginTyped: [
    Language.English:
      "×1: reference on typed rows; multivector lower bound and dense form on general ones"
  ],
  Message.LegendRuns: [Language.English: "each run"],
  Message.ControlFind: [Language.English: "Find"],
  Message.ControlSort: [Language.English: "Sort"],
  Message.ControlShow: [Language.English: "Show"],
  Message.ControlOperation: [Language.English: "Operation"],
  Message.ControlOperand: [Language.English: "Operand"],
  Message.SortBytes: [Language.English: "bytes moved, furthest over lower bound"],
  Message.SortMultiplies: [Language.English: "multiplies, furthest over lower bound"],
  Message.SortTime: [Language.English: "time ratio, greatest"],
  Message.SortSpread: [Language.English: "spread of run ratios, widest"],
  Message.SortDivides: [Language.English: "divides, most"],
  Message.SortChecks: [Language.English: "error checks, most"],
  Message.SortDocket: [Language.English: "docket order"],
  Message.ShowAll: [Language.English: "all measurands"],
  Message.ShowOver: [Language.English: "over on any measure"],
  Message.ShowOverMultiplies: [Language.English: "over lower bound on multiplies"],
  Message.ShowOverBytes: [Language.English: "over lower bound on bytes moved"],
  Message.ShowAtBound: [Language.English: "at lower bound on both counts"],
  Message.ShowChain: [Language.English: "chains"],
  Message.ShowChecks: [Language.English: "with error checks"],
  Message.ShowFills: [Language.English: "with zero fills"],
  Message.ShowNan: [Language.English: "returns NaN"],
  Message.ShowTyped: [Language.English: "typed measurands only"],
  Message.OperationEvery: [Language.English: "every operation"],
  Message.OperandAny: [Language.English: "any operand"],
  Message.Scale: [Language.English: "scale"],
  Message.RowsShown: [Language.English: "Shown: "],
  # Performance: one row.
  Message.MeasureMultiplies: [Language.English: "multiplies"],
  Message.MeasureBytes: [Language.English: "bytes moved"],
  Message.MeasureTime: [Language.English: "time"],
  Message.BytesRead: [Language.English: "bytes read"],
  Message.BytesWritten: [Language.English: "written"],
  Message.BytesFill: [Language.English: "zero fill"],
  Message.BytesIntermediates: [Language.English: "intermediates"],
  Message.BytesCopies: [Language.English: "copies"],
  Message.FunctionLacking: [Language.English: "no library function: expression calls several"],
  Message.RunLacking: [Language.English: "no runtime measurement"],
  Message.ShapeLacking: [Language.English: "no derived shape"],
  # Performance: proposals against bound, and method.
  Message.ParityTitle: [Language.English: "Proposals against the bound"],
  Message.ParityNote: [
    Language.English:
      "Each proposal's evaluation replaces the functions it changes; the rest stay as baselines " &
      "hold them. Each bar spans the operations bounded now; beside it, how many stand at the " &
      "multivector lower bound now → with the proposal."
  ],
  Message.ParityKept: [Language.English: "at bound now and with proposal"],
  Message.ParityGained: [Language.English: "brought to bound by proposal"],
  Message.ParityLost: [Language.English: "taken off bound by proposal"],
  Message.ParityAlgebra: [Language.English: "Algebra"],
  Message.ParityMultiplies: [Language.English: "At bound on multiplies"],
  Message.ParityBytes: [Language.English: "At bound on bytes moved"],
  Message.MethodTitle: [Language.English: "How each figure is computed"],
  Message.Method: [Language.English: """W = sizeof(Multivector) = 2^D × 8 bytes

multiplies    = terms `) * (` in emitted C, callees folded, loops by trip
zero fills    = `nimZeroMem` calls that fill more than 8 bytes
intermediates = local full-width multivectors declared
copies        = whole-object assignments

bytes moved   = operands read + result written
              + bytes that `nimZeroMem` fills + (intermediates + copies) × W

multivector lower bound, derived from axioms:
bytes         = operands × W + result width        no fill, no intermediate, no copy
multiplies    = terms metric keeps                 wedge 3^D; geometric 4 per dimension,
                                                   3 per null one
chain: multiplies sum steps of its definition, an estimate

bar           = library ÷ what row is measured against, log scale
                typed row: reference, tick at multivector lower bound
                general row: multivector lower bound, and dense form for time
time          = median over runs of library ÷ that, within each run
                one tick at each run's ratio

dense form    = each coefficient once, as sum of terms library's tables keep: no fill,
                no intermediate, no call; operand already a product binds scalars"""],
  # Evaluation, on pages of proposals and marginalia.
  Message.EvaluationLacking: [Language.English: "no evaluation"],
  Message.EvaluationUnmeasured: [Language.English: "No evaluation yet; nothing is measured."],
  Message.ColumnServed: [Language.English: "Function, and operations it serves"],
  Message.FunctionNew: [Language.English: "function new"],
  Message.FunctionGone: [Language.English: "function gone"],
  Message.MovedNone: [Language.English: "No operation moved beyond spread."],
  Message.EditDefines: [Language.English: "defines"],
  Message.EditInside: [Language.English: "inside"],
  Message.FileHeld: [Language.English: "file held already"],
  Message.FileHeldNote: [
    Language.English:
      "Adds a file that the change finds already, so it shows replacing it."
  ],
  Message.FileLacking: [Language.English: "file absent"],
  Message.FileLackingNote: [
    Language.English:
      "Replaces a file that the change does not find, so it shows as added."
  ],
  Message.DigestMoved: [Language.English: "digest moved"],
  Message.FileAdded: [Language.English: "added"],
  Message.FileAbsent: [Language.English: "absent"],
  Message.FileReplaced: [Language.English: "replaced"],
  Message.FileEdited: [Language.English: "edited"],
  Message.DefinitionAdded: [Language.English: "added"],
  Message.DefinitionChanged: [Language.English: "changed"],
  Message.DefinitionRemoved: [Language.English: "removed"],
  Message.BodyRemoved: [Language.English: "body removed"],
  Message.LinesOther: [Language.English: "other lines"],
  Message.EditWritten: [Language.English: "as written"],
  Message.EditPartial: [
    Language.English:
      "This edit finds its quote once in the file that the change finds, but not on whole lines."
  ],
  # Proposals: list and graph.
  Message.TabsNamed: [Language.English: "Proposals"],
  Message.TabMarginalia: [Language.English: "Marginalia"],
  Message.StandingProposed: [Language.English: "proposed"],
  Message.StandingImplemented: [Language.English: "implemented"],
  Message.StandingDeferred: [Language.English: "deferred"],
  Message.StandingWithdrawn: [Language.English: "withdrawn"],
  Message.TestedApart: [Language.English: "tested apart"],
  Message.ListLead: [
    Language.English:
      "Each proposal is one future state of the library, argued and measured at the pin. The " &
      "Architect decides each one on its own. A proposal needs each proposal that it depends " &
      "on. A rejected proposal blocks each proposal that depends on it."
  ],
  Message.GraphTitle: [Language.English: "Undecided proposals"],
  Message.GraphEmpty: [Language.English: "No proposal waits on a decision."],
  Message.GraphNote: [
    Language.English:
      "Each layer is a column, or a band on a narrow screen. A proposal can merge once each " &
      "layer before it has merged. Select a card to draw each link of its lineage, with its own " &
      "links solid. Selection also marks what the card needs and what it blocks, and shows the " &
      "card below to read. Select the card again to clear the selection."
  ],
  Message.ListTitle: [Language.English: "Every proposal"],
  Message.ColumnRead: [Language.English: "Read"],
  Message.ColumnStanding: [Language.English: "Standing"],
  Message.ColumnClaims: [Language.English: "Claims"],
  Message.ReadingTitle: [Language.English: "Selected proposal"],
  Message.ReadingHint: [
    Language.English:
      "Select a proposal in the graph or the table to read it here."
  ],
  Message.PageOwn: [Language.English: "its own page"],
  Message.BlocksNone: [Language.English: "blocks none"],
  Message.LayerFirst: [Language.English: "needs nothing"],
  Message.LayerThis: [Language.English: "this proposal"],
  Message.LayerBases: [Language.English: "builds on"],
  Message.LayerDependents: [Language.English: "built on by"],
  Message.LayerFarther: [Language.English: "farther"],
  # One proposal.
  Message.SectionProblem: [Language.English: "Problem"],
  Message.SectionIdea: [Language.English: "Idea"],
  Message.SectionAlternatives: [Language.English: "Alternatives"],
  Message.SectionCosts: [Language.English: "Costs"],
  Message.SectionDecisions: [Language.English: "Open decisions"],
  Message.SectionCode: [Language.English: "Code"],
  Message.SectionEvidence: [Language.English: "Evidence"],
  Message.Appendix: [Language.English: "Appendix"],
  Message.TriedAtPin: [Language.English: "Tried at pin"],
  Message.ClaimsTitle: [Language.English: "Claims"],
  Message.ClaimHolds: [Language.English: "holds"],
  Message.ClaimFails: [Language.English: "fails"],
  Message.ClaimsUnchecked: [Language.English: "No evaluation yet; claims are unchecked."],
  Message.EvidenceTitle: [Language.English: "Gains and losses at pin"],
  Message.EvidenceDeferred: [
    Language.English:
      "Deferred: general evaluation leaves this proposal out, so no claim is checked at pin. " &
      "Its evidence stands in notes below."
  ],
  Message.EvidenceNimony: [
    Language.English:
      "Nimony builds this proposal, and the evaluation of this project builds with Nim 2 alone. " &
      "So no claim is checked at pin. Its evidence stands in the notes below."
  ],
  Message.NotesTitle: [Language.English: "Notes"],
  Message.LandingTitle: [Language.English: "How it lands"],
  Message.FilesTitle: [Language.English: "Files"],
  Message.FilesNimonyTitle: [Language.English: "Files on the Nimony port"],
  Message.ChangeLacking: [Language.English: "Proposal carries no change."],
  # Marginalia.
  Message.MarginaliaLead: [
    Language.English:
      "Each change is a small edit to the library, tried at the pin. Each note is a question or " &
      "an observation, located where its lines stand at the pin."
  ],
  Message.MarginaliaChanges: [Language.English: "Changes proposed"],
  Message.MarginaliaNotes: [Language.English: "Notes in the margin"],
  # Progress.
  Message.BoxesRead: [Language.English: "state of each box read from library at pin"],
  Message.CompletionTitle: [Language.English: "Completion at pin"],
  Message.MapTitle: [Language.English: "Library map"],
  Message.BoxesTitle: [Language.English: "Every box"],
  Message.ColumnBlock: [Language.English: "Block"],
  Message.ColumnBox: [Language.English: "Box"],
  Message.ColumnLibrary: [Language.English: "Library"],
  Message.ColumnState: [Language.English: "State"],
  Message.StateTabled: [Language.English: "table"],
  Message.StateComposed: [Language.English: "from other operators"],
  Message.StateMissing: [Language.English: "not in library"],
  # Walker of library map, at foot of view.
  Message.WalkThis: [Language.English: "this"],
  Message.WalkSelected: [Language.English: "selected"],
  Message.WalkUp: [Language.English: "Walk one hop up"],
  Message.WalkDown: [Language.English: "Walk one hop down"],
  # Library map: blocks, which take names that chapters of code take.
  Message.BlockBases: [Language.English: "Bases"],
  Message.BlockMetric: [Language.English: "Metric"],
  Message.BlockParts: [Language.English: "Parts"],
  Message.BlockTransitional: [Language.English: "Transitional products"],
  Message.BlockInterior: [Language.English: "Interior products"],
  Message.BlockGeometric: [Language.English: "Geometric products"],
  Message.BlockHomogeneous: [Language.English: "Homogeneous scalars"],
  Message.BlockNorms: [Language.English: "Norms"],
  Message.BlockProperties: [Language.English: "Properties"],
  Message.BlockPropertiesConformal: [Language.English: "Conformal properties"],
  Message.BlockMeasures: [Language.English: "Measures"],
  Message.BlockProjections: [Language.English: "Projections"],
  Message.BlockMotions: [Language.English: "Motion operators"],
  # Library map: legend and notes.
  Message.MapInput: [Language.English: "input"],
  Message.MapElement: [Language.English: "basis or projective element"],
  Message.MapTable: [Language.English: "table"],
  Message.MapTableAnti: [Language.English: "anti table"],
  Message.MapMissing: [Language.English: "not in library"],
  Message.MapBoxesOther: [Language.English: "boxes from one other block"],
  Message.MapRigid: [Language.English: "RGA only"],
  Message.MapConformal: [Language.English: "CGA only"],
  Message.MapTaken: [Language.English: "route the library takes"],
  Message.MapTested: [Language.English: "route a test builds"],
  Message.MapIntended: [Language.English: "route the library intends"],
  Message.MapFaded: [Language.English: "route nothing builds"],
  Message.MapWrong: [Language.English: "wrong at pin"],
  Message.MapShared: [Language.English: "both routes"],
  Message.MapNoteParts: [
    Language.English:
      "Not in library. 𝐮 = s𝟏 + t𝟙. C and S are even and odd parts of exp⟑(t𝟙) under ε²; C₋ and " &
      "S₋ under −ε²."
  ],
  Message.MapNoteForms: [
    Language.English:
      "Exponent n is whole, with 𝐮⟑⁰ = 𝟏. Each ⟇ form swaps 𝟏 and 𝟙 of its ⟑ form, by " &
      "defineAnti."
  ],
  Message.MapNoteRoot: [Language.English: "real root of coefficients, on 𝟏"],
  Message.MapOnto: [Language.English: "𝐦 onto 𝐧"],
  Message.MapByMotor: [Language.English: "𝐮 by 𝐐"],
  Message.MapByFlector: [Language.English: "𝐮 by 𝐅"],
  Message.MapMotor: [Language.English: "where 𝐐 is a motor"],
  Message.MapFlector: [Language.English: "where 𝐅 is a flector"],
  Message.MapNoteTables: [
    Language.English:
      "defineOperator emits each table over the bases of its operands"
  ],
  Message.MapNamed: [Language.English: "Derivation map"],
  Message.MapDescribed: [
    Language.English:
      "Thirteen blocks derive every table from the metric and the orientation of the volume " &
      "element, in the order of the code. The homogeneous scalars stand above the norms, since " &
      "the radius norm takes their root. The blocks are bases, metric, parts, transitional " &
      "products, interior products, geometric products, homogeneous scalars, norms, properties, " &
      "conformal properties, measures, projections and motion operators. Each block takes the " &
      "boxes of other blocks in dashed boxes above the boxes that they feed, one dashed box for " &
      "each block that they come from, and builds downward. Each box holds the notation of its " &
      "operator, as Lengyel writes it. Where the book writes a formula alone, the box holds the " &
      "symbols of the formula, joined in order, as the library makes a symbol. A box of " &
      "homogeneous scalars holds one function under the geometric product and under the " &
      "antiproduct, and its line carries the first form. Each box takes its own line from each " &
      "box that its formula uses. Two routes that take one line draw it once. Each line carries " &
      "its formula, and the function that builds its table where it builds one. Solid lines are " &
      "the routes that the library takes, and dashed lines are routes that a test alone builds. " &
      "Faded boxes are operators that the library does not hold. A solid faded line is the " &
      "route that the library intends into such a box, and a dashed faded line is a route that " &
      "nothing builds. Where the library gives no formula, that route takes the formula of the " &
      "book. A filled head ends a line that the main path takes alone, as the route that the " &
      "library takes or intends. A hollow head ends a line of a route that a test builds or " &
      "that nothing builds. A half head ends a line that two routes share. A red line is a " &
      "route that the library takes wrongly at its pin, because its own suite skips the test " &
      "that the route fails. Its box also takes the route that it should take, as an intended " &
      "route."
  ],
]
  ## List words of each message that holds no value.


const LANGUAGE_SHOWN* = Language.English  ## Choose language that every page of build shows.

static:
  for message, row in LUT_WORDS_BY_MESSAGE:
    for language, text in row:
      doAssert text.len > 0, "Message holds words; got none for `" & $message & "` in `" &
          $language & "`."



#[ Giving Out ]#

func lengthened*(text: string): string =
  ## Run text longer, as other language can, by its own words again.
  ##   Three times as long up to 10 characters, twice up to 30, and half as long again past that.
  ##   Length counts characters shown. So markup of value counts none, nor do marks of false
  ##     language, and none of them repeats.
  var
    plain = ""
    is_tag = false
  for character in text:
    if character == '<': is_tag = true
    elif character == '>': is_tag = false
    elif not is_tag: plain.add character
  let
    pieces = plain.multiReplace(
      (MARK_MESSAGE_OPEN, ""), (MARK_MESSAGE_CLOSE, ""), (MARK_DATA_OPEN, ""),
      (MARK_DATA_CLOSE, ""),
    ).splitWhitespace
    count = plain.runeLen
    target =
      if count <= 10: 3 * count
      elif count <= 30: 2 * count
      else: count + count div 2
  result = text
  if pieces.len == 0: return
  var
    length = count
    at = 0
  while length < target:
    result.add ' ' & pieces[at mod pieces.len]
    length += 1 + pieces[at mod pieces.len].runeLen
    inc at


func toShown*(text: string): string =
  ## Give out message: as it stands, or longer and in brackets in false language.
  when IS_LONG: MARK_MESSAGE_OPEN & lengthened(text) & MARK_MESSAGE_CLOSE
  else: text


func toData*(html: string): string =
  ## Give out text that no table holds, as datum, notation or name that code declares.
  ##   It stands as it is, between marks that draw nothing in false language.
  when IS_LONG: MARK_DATA_OPEN & html & MARK_DATA_CLOSE
  else: html


func words*(message: Message; language: Language = LANGUAGE_SHOWN): string =
  ## Give words of message that holds no value.
  LUT_WORDS_BY_MESSAGE[message][language].toShown


func svgWorded*(svg: string; language: Language = LANGUAGE_SHOWN): string =
  ## Fill each token of library map with words of message it names.
  ##   Token that names no message stays, and check of words then finds it.
  var at = 0
  while at < svg.len:
    let
      opening = svg.find(MARK_TOKEN, at)
      closing = if opening < 0: -1 else: svg.find(MARK_TOKEN, opening + 1)
    if closing < 0: break
    let name = svg[opening+1..<closing]
    var found = none(Message)
    if name.len > 0 and name.allCharsInSet(Letters):
      for message in Message:
        if $message == name: found = some(message)
    if found.isSome:
      result.add svg[at..<opening] & words(found.get, language)
      at = closing + 1
    else:
      result.add svg[at..<closing]
      at = closing
  result.add svg[at .. ^1]



#[ Values ]#

func grouped*(number: int; language: Language = LANGUAGE_SHOWN): string =
  ## Write integer that person reads, as `2 125`.
  case language
  of Language.English:
    let digits = $abs(number)
    for index, digit in digits:
      if index > 0 and (digits.len - index) mod 3 == 0: result.add ' '
      result.add digit
    if number < 0: result = "−" & result


func decimal*(value: float; places = 2; language: Language = LANGUAGE_SHOWN): string =
  ## Write float that person reads, to fixed places, as `12.30`.
  ##   Style sheet reads other form, which no language moves (`fixed` of `shell.nim`).
  case language
  of Language.English: formatFloat(value, ffDecimal, places)


func textRatio*(ratio: float; language: Language = LANGUAGE_SHOWN): string =
  ## Write ratio of times or counts, as `×0.72`.
  case language
  of Language.English: "×" & ratio.decimal(2, language)


func textPercent*(percent: int; language: Language = LANGUAGE_SHOWN): string =
  ## Write share, as `12%`.
  case language
  of Language.English: percent.grouped(language) & "%"


func textNanoseconds*(value: float; language: Language = LANGUAGE_SHOWN): string =
  ## Write time of one call, as `12.3 ns`; symbol of unit is notation.
  case language
  of Language.English: toData(value.decimal(1, language) & " ns")


func textListed*(items: openArray[string]; language: Language = LANGUAGE_SHOWN): string =
  ## Join items of list whose order says nothing, as `a, b and c`; items may be markup.
  case language
  of Language.English:
    for index, item in items:
      if index > 0: result.add(if index == items.high: " and " else: ", ")
      result.add item


func inflectedEnglish(count: int; one, many: string): string =
  ## Choose words that count takes in English: one for `1`, else many.
  if count == 1: one else: many


func countedEnglish(count: int; one, many: string): string =
  ## Write count before its noun, as English inflects noun.
  count.grouped(Language.English) & " " & inflectedEnglish(count, one, many)



#[ Every Page ]#

func textAlgebra*(
  is_conformal: bool; dimensions: int; language: Language = LANGUAGE_SHOWN
): string =
  ## Name algebra in full, as `Conformal 5D`.
  toShown(
    case language
    of Language.English: (if is_conformal: "Conformal " else: "Rigid ") & $dimensions & "D"
  )


func textSpread*(
  low, high: float; count, runs: int; language: Language = LANGUAGE_SHOWN
): string =
  ## Say which times count as moved, and where that spread was read; count of zero is assumed.
  let moved = (low.textRatio(language), high.textRatio(language))
  toShown(
    case language
    of Language.English:
      "Times outside " & moved[0] & " to " & moved[1] & " count as moved. " & (
        if count == 0:
          "That spread is assumed, since the evaluations here time too few functions that a " &
              "change left alone."
        else:
          "That spread holds 99% of " & countedEnglish(count, "time ratio", "time ratios") &
              ", over " & countedEnglish(runs, "run", "runs") &
              ". Each one times a function that a change left alone, while it moved others."
      )
  )



#[ Home ]#

func textLibrary*(book: string; language: Language = LANGUAGE_SHOWN): string =
  ## Say what library is, and what each view reads; title of book is markup.
  toShown(
    case language
    of Language.English:
      "The library is projective geometric algebra, after Lengyel's " & book & ". Each view " &
          "reads committed files, and each file is held to the library at the pin."
  )


func textBoundedAt*(algebra: string; language: Language = LANGUAGE_SHOWN): string =
  ## Say what share on card of Performance counts, at algebra named.
  toShown(
    case language
    of Language.English:
      "operations at the multivector lower bound on multiplies, " & algebra
  )



#[ Performance ]#

func textGigahertz*(clock: float; language: Language = LANGUAGE_SHOWN): string =
  ## Write clock, as `4 GHz`; symbol of unit is notation.
  case language
  of Language.English: toData(clock.decimal(0, language) & " GHz")


func textTimed*(
  dates, pin_measured, machine: string;
  runs: int;
  clock: float;
  language: Language = LANGUAGE_SHOWN;
): string =
  ## Say when and where times were taken, and clock they are stated at, zero where record has none.
  ##   Pin they were measured at is markup, empty at stamp.
  toShown(
    case language
    of Language.English:
      "time " & dates & (if pin_measured.len > 0: " at pga " & pin_measured else: "") & ", " &
          machine & (if runs > 1: ", median of " & runs.grouped(language) & " runs" else: "") &
          (if clock > 0: ", each stated at " & clock.textGigahertz(language) else: "")
  )


func textDateFor*(
  date: string; algebras: openArray[string]; language: Language = LANGUAGE_SHOWN
): string =
  ## Say which algebras were timed on date.
  toShown(
    case language
    of Language.English: date & " for " & algebras.textListed(language)
  )


func textMedianOver*(
  is_dense: bool; ratio, worst: float; language: Language = LANGUAGE_SHOWN
): (string, string) =
  ## Give median time ratio, then what it compares, with worst ratio beside.
  let (median, most) = (ratio.textRatio(language), worst.textRatio(language))
  (median, toShown(
    case language
    of Language.English:
      "median time over " & (if is_dense: "dense form" else: "reference") & ", worst " & most
  ))


func textSummed*(count: int; is_typed: bool; language: Language = LANGUAGE_SHOWN): string =
  ## Say what bars of sums add up.
  toShown(
    case language
    of Language.English:
      if is_typed: countedEnglish(count, "measurand", "measurands") & " with all three."
      else: countedEnglish(count, "operation", "operations") & "."
  )


func textSpent*(
  is_bytes: bool; library, target: int; is_reference: bool; bound: Option[int];
  language: Language = LANGUAGE_SHOWN;
): string =
  ## Say what library spends on one count, and what it is measured against.
  ##   Bound stands apart where count is measured against reference.
  toShown(
    case language
    of Language.English:
      "library " & (
        if is_bytes: countedEnglish(library, "byte", "bytes")
        else: countedEnglish(library, "multiply", "multiplies")
      ) & (if is_reference: ", reference " else: ", multivector lower bound ") &
          target.grouped(language) & (
        if bound.isSome: ", multivector lower bound " & bound.get.grouped(language) else: ""
      )
  )


func textSpentAlone*(is_bytes: bool; library: int; language: Language = LANGUAGE_SHOWN): string =
  ## Say what library spends on one count, where nothing stands to measure it against.
  toShown(
    case language
    of Language.English:
      "library " & (
        if is_bytes: countedEnglish(library, "byte", "bytes")
        else: countedEnglish(library, "multiply", "multiplies")
      ) & "; nothing derived to measure against"
  )


func textOverZero*(library: int; language: Language = LANGUAGE_SHOWN): string =
  ## Write count of library where its bound is zero, so no ratio reads.
  toShown(
    case language
    of Language.English: library.grouped(language) & " over 0"
  )


func textTimeSpent*(
  ns_library, ns_against: float; is_dense: bool; ratios: openArray[float];
  language: Language = LANGUAGE_SHOWN;
): string =
  ## Say time of library, time of what row is timed against, and ratio of each run.
  ##   Time against is zero where nothing else is timed.
  var runs = ""
  for ratio in ratios: runs.add ' ' & ratio.textRatio(language)
  toShown(
    case language
    of Language.English:
      "library " & ns_library.textNanoseconds(language) & (
        if ns_against <= 0: ""
        else: (if is_dense: ", dense form " else: ", reference ") &
            ns_against.textNanoseconds(language)
      ) & (if runs.len > 0: ", runs" & runs else: "")
  )


func textChain*(steps: string; language: Language = LANGUAGE_SHOWN): string =
  ## Name shape of operation that several products make, by its steps in order.
  toShown(
    case language
    of Language.English: "chain: " & steps
  )


func textMovement*(
  fills, intermediates, copies, checks, divides: int; is_inline: bool;
  language: Language = LANGUAGE_SHOWN;
): string =
  ## Count what function of library does beside its products.
  toShown(
    case language
    of Language.English:
      "Library: " & countedEnglish(fills, "zero fill", "zero fills") & ", " &
          countedEnglish(intermediates, "intermediate", "intermediates") & ", " &
          countedEnglish(copies, "copy", "copies") & ", " &
          countedEnglish(checks, "error check", "error checks") & ", " &
          countedEnglish(divides, "divide", "divides") & ", " &
          (if is_inline: "inline" else: "not inline") & "."
  )


func textTimeMedian*(
  runs: int; ns_library, ns_against: float; is_dense: bool; language: Language = LANGUAGE_SHOWN
): string =
  ## Say median time of library, and of what row is timed against; zero where nothing is.
  toShown(
    case language
    of Language.English:
      "Time, median of " & countedEnglish(runs, "run", "runs") & ": library " &
          ns_library.textNanoseconds(language) & (
        if ns_against <= 0: ""
        else: (if is_dense: ", dense form " else: ", reference ") &
            ns_against.textNanoseconds(language)
      ) & "."
  )


func textNan*(percent: int; language: Language = LANGUAGE_SHOWN): string =
  ## Say share of results that carry NaN.
  toShown(
    case language
    of Language.English: "NaN " & percent.textPercent(language)
  )


func textTimeOver*(ratio: float; language: Language = LANGUAGE_SHOWN): string =
  ## Name rows whose time ratio passes tolerance, as option of list.
  toShown(
    case language
    of Language.English: "time over " & ratio.textRatio(language)
  )


func textParity*(
  now, bounded, proposal, bounded_proposal: int; language: Language = LANGUAGE_SHOWN
): string =
  ## Write operations at bound now, then with proposal, of those bounded.
  ##   Both totals stand where proposal drops operation.
  let
    (before, total) = (now.grouped(language), bounded.grouped(language))
    (after, total_after) = (proposal.grouped(language), bounded_proposal.grouped(language))
  toShown(
    case language
    of Language.English:
      if bounded == bounded_proposal: before & " → " & after & " of " & total
      else: before & " of " & total & " → " & after & " of " & total_after
  )


func textParityWhole*(
  algebra: string; is_bytes: bool; now, bounded, proposal, bounded_proposal, gained, lost: int;
  language: Language = LANGUAGE_SHOWN;
): string =
  ## Say whole of one parity bar, as hover over it reads.
  toShown(
    case language
    of Language.English:
      algebra & ", " & (if is_bytes: "bytes moved" else: "multiplies") & ": " &
          now.grouped(language) & " of " & bounded.grouped(language) & " at bound now, " &
          proposal.grouped(language) & " of " & bounded_proposal.grouped(language) &
          " with proposal; " & gained.grouped(language) & " brought to it, " &
          lost.grouped(language) & " taken off it"
  )


func textMethodNote*(command: string; language: Language = LANGUAGE_SHOWN): string =
  ## Say what modelled bytes hold for, and which command shows one operation; command is markup.
  toShown(
    case language
    of Language.English:
      "Bytes are modelled from the C, not measured. They rank two versions of one operation, and " &
          "do not predict time across different operations. Inspect one yourself with " &
          command & "."
  )



#[ Evaluation ]#

func textSuites*(
  ok, run: int; pin: Option[(int, int)]; algebra = ""; language: Language = LANGUAGE_SHOWN
): string =
  ## Say suites passed over run, at algebra where named, with those of pin where they differ.
  let
    passed = ok.grouped(language) & "/" & run.grouped(language)
    at_pin =
      if pin.isSome: pin.get[0].grouped(language) & "/" & pin.get[1].grouped(language)
      else: ""
  toShown(
    case language
    of Language.English:
      (if algebra.len > 0: algebra & " suites " else: "suites ") & passed &
          (if at_pin.len > 0: " (pin " & at_pin & ")" else: "")
  )


func textMoved*(count: int; language: Language = LANGUAGE_SHOWN): string =
  ## Count functions whose counts change moved.
  toShown(
    case language
    of Language.English: countedEnglish(count, "function moved", "functions moved")
  )


func textNanGone*(count: int; language: Language = LANGUAGE_SHOWN): string =
  ## Count measurands whose NaN results change removed.
  toShown(
    case language
    of Language.English: "NaN gone in " & count.grouped(language)
  )


func textNanNew*(count: int; language: Language = LANGUAGE_SHOWN): string =
  ## Count measurands whose NaN results change introduced.
  toShown(
    case language
    of Language.English: "NaN new in " & count.grouped(language)
  )


func textMovedAt*(algebra: string; language: Language = LANGUAGE_SHOWN): string =
  ## Name table of functions that change moved at algebra.
  toShown(
    case language
    of Language.English: algebra & ": functions whose counts moved"
  )


func textTimesAt*(algebra: string; language: Language = LANGUAGE_SHOWN): string =
  ## Name table of times at algebra, in nanoseconds.
  toShown(
    case language
    of Language.English: algebra & ": time of measurands whose function moved, ns"
  )


func textNanAt*(algebra: string; language: Language = LANGUAGE_SHOWN): string =
  ## Name table of shares of NaN at algebra.
  toShown(
    case language
    of Language.English: algebra & ": share of results that are NaN"
  )


func textPinProposal*(was, now: int; language: Language = LANGUAGE_SHOWN): string =
  ## Say count of function at pin, then with proposal.
  toShown(
    case language
    of Language.English:
      "pin " & was.grouped(language) & ", proposal " & now.grouped(language)
  )


func textOperations*(count: int; language: Language = LANGUAGE_SHOWN): string =
  ## Say how many operations median time stands for.
  toShown(
    case language
    of Language.English: "median over " & countedEnglish(count, "operation", "operations")
  )


func textBars*(low, high: float; language: Language = LANGUAGE_SHOWN): string =
  ## Say how to read bars of evidence, and which times count as unchanged.
  toShown(
    case language
    of Language.English:
      "Each bar is proposal over pin on log scale from ×1/16 to ×16: left of line is gain, right " &
          "is loss. Times within " & low.textRatio(language) & " to " & high.textRatio(language) &
          " count as unchanged."
  )


func textFlat*(count: int; language: Language = LANGUAGE_SHOWN): string =
  ## Count operations whose function moved and whose time did not.
  toShown(
    case language
    of Language.English:
      countedEnglish(count, "operation", "operations") &
          " whose function moved stayed within spread."
  )


func textClock*(
  function: string; before, after, ratio: float; language: Language = LANGUAGE_SHOWN
): string =
  ## Say that change runs function at other clock, and its ratio in wall time; name is markup.
  toShown(
    case language
    of Language.English:
      "In most runs, " & function & " ran at " & after.decimal(2, language) &
          " GHz with the change and at " & before.decimal(2, language) &
          " GHz at pin. So it took " & ratio.textRatio(language) &
          " of the wall time of pin there."
  )


func textMovedOther*(functions: string; language: Language = LANGUAGE_SHOWN): string =
  ## Name functions that moved and serve no operation timed; names are markup.
  toShown(
    case language
    of Language.English: "Other functions moved: " & functions & "."
  )



#[ Edits And Code ]#

func textAdds*(path: string; language: Language = LANGUAGE_SHOWN): string =
  ## Say that edit adds file; path is markup.
  toShown(
    case language
    of Language.English: "adds " & path
  )


func textReplaces*(path, digest: string; language: Language = LANGUAGE_SHOWN): string =
  ## Say that edit replaces whole file, and which digest its author saw; both are markup.
  toShown(
    case language
    of Language.English: "replaces " & path & " whole, written against digest " & digest
  )


func textUnchanged*(count: int; language: Language = LANGUAGE_SHOWN): string =
  ## Count lines that diff folds.
  toShown(
    case language
    of Language.English: countedEnglish(count, "unchanged line", "unchanged lines")
  )


func textDigestMoved*(written, held: string; language: Language = LANGUAGE_SHOWN): string =
  ## Say that file changed since its replacement was written; digests are markup.
  toShown(
    case language
    of Language.English:
      "Written against digest " & written & ", where the file that the change finds has " & held &
          ". So this diff also holds each change to that file since."
  )


func textUnder*(name: string; language: Language = LANGUAGE_SHOWN): string =
  ## Say which declaration or condition definition stands under; name is markup.
  toShown(
    case language
    of Language.English: "under " & name
  )


func textBody*(count: int; is_unchanged = false; language: Language = LANGUAGE_SHOWN): string =
  ## Count lines of body that folds, and say where change leaves it alone.
  toShown(
    case language
    of Language.English:
      "body · " & countedEnglish(count, "line", "lines") &
          (if is_unchanged: ", unchanged" else: "")
  )


func textLinesOther*(keyword: string; language: Language = LANGUAGE_SHOWN): string =
  ## Say what lines in no definition are; keyword is markup.
  toShown(
    case language
    of Language.English: "comments, markers and " & keyword & " lines"
  )


func textQuoted*(count: int; language: Language = LANGUAGE_SHOWN): string =
  ## Say how often edit finds its quote, where that is not once.
  toShown(
    case language
    of Language.English:
      "This edit finds its quote " & countedEnglish(count, "time", "times") &
          " in the file that the change finds."
  )


func textDefinitions*(count: int; language: Language = LANGUAGE_SHOWN): string =
  ## Count definitions that added file holds.
  toShown(
    case language
    of Language.English: countedEnglish(count, "definition", "definitions")
  )


func textAdded*(count: int; language: Language = LANGUAGE_SHOWN): string =
  ## Count definitions that change adds to file.
  toShown(
    case language
    of Language.English: count.grouped(language) & " added"
  )


func textChanged*(count: int; language: Language = LANGUAGE_SHOWN): string =
  ## Count definitions that change alters in file.
  toShown(
    case language
    of Language.English: count.grouped(language) & " changed"
  )


func textRemoved*(count: int; language: Language = LANGUAGE_SHOWN): string =
  ## Count definitions that change takes from file.
  toShown(
    case language
    of Language.English: count.grouped(language) & " removed"
  )


func textWritten*(count: int; language: Language = LANGUAGE_SHOWN): string =
  ## Count edits that do not fit their file, so page shows them as written.
  toShown(
    case language
    of Language.English: count.grouped(language) & " as written"
  )



#[ List Of Proposals ]#

func textHolding*(holding, checked: int; language: Language = LANGUAGE_SHOWN): string =
  ## Count claims that hold, of those checked.
  toShown(
    case language
    of Language.English: holding.grouped(language) & " of " & checked.grouped(language) & " hold"
  )


func textRead*(citation: string; language: Language = LANGUAGE_SHOWN): string =
  ## Name tick that shows proposal below.
  toShown(
    case language
    of Language.English: "Read " & citation & " here"
  )


func textClose*(citation: string; language: Language = LANGUAGE_SHOWN): string =
  ## Name control that hides proposal shown.
  toShown(
    case language
    of Language.English: "Close " & citation
  )


func textProposals*(count: int; language: Language = LANGUAGE_SHOWN): string =
  ## Count proposals.
  toShown(
    case language
    of Language.English: countedEnglish(count, "proposal", "proposals")
  )


func textUndecided*(count: int; language: Language = LANGUAGE_SHOWN): string =
  ## Count proposals that wait on decision.
  toShown(
    case language
    of Language.English: count.grouped(language) & " undecided"
  )


func textChanges*(count: int; language: Language = LANGUAGE_SHOWN): string =
  ## Count changes tried in marginalia.
  toShown(
    case language
    of Language.English: countedEnglish(count, "change", "changes")
  )


func textNotes*(count: int; language: Language = LANGUAGE_SHOWN): string =
  ## Count notes in marginalia.
  toShown(
    case language
    of Language.English: countedEnglish(count, "note", "notes")
  )


func textNeeds*(citations: string; language: Language = LANGUAGE_SHOWN): string =
  ## Name proposals that this one needs, on its card.
  toShown(
    case language
    of Language.English: "needs " & citations
  )


func textBlocks*(count: int; language: Language = LANGUAGE_SHOWN): string =
  ## Count proposals that need this one, on its card.
  toShown(
    case language
    of Language.English: "blocks " & count.grouped(language)
  )


func textLayer*(layer: int; language: Language = LANGUAGE_SHOWN): string =
  ## Name layer of graph, from zero.
  toShown(
    case language
    of Language.English: "Layer " & layer.grouped(language)
  )


func textAfterLayer*(layer: int; language: Language = LANGUAGE_SHOWN): string =
  ## Say which layer must merge before this one.
  toShown(
    case language
    of Language.English: "after layer " & layer.grouped(language)
  )



#[ One Proposal ]#

func textImplementedIn*(commit: string; language: Language = LANGUAGE_SHOWN): string =
  ## Say which commit of library holds proposal; commit is markup.
  toShown(
    case language
    of Language.English: "implemented in " & commit
  )


func textTried*(
  date, pin_measured, machine: string; clock: float; language: Language = LANGUAGE_SHOWN
): string =
  ## Say when and where proposal was evaluated, and clock its times are stated at, zero for none.
  ##   Pin it was measured at is markup, empty at stamp.
  toShown(
    case language
    of Language.English:
      "tried " & date & (if pin_measured.len > 0: " at pga " & pin_measured else: "") & ", " &
          machine & (if clock > 0: ", times stated at " & clock.textGigahertz(language) else: "")
  )


func textThrough*(proposal, through: string; language: Language = LANGUAGE_SHOWN): string =
  ## Name proposal reached through others alone; both are markup.
  toShown(
    case language
    of Language.English: proposal & " (through " & through & ")"
  )


func textImplemented*(proposal: string; language: Language = LANGUAGE_SHOWN): string =
  ## Name proposal that library holds already, among those this one needs; it is markup.
  toShown(
    case language
    of Language.English: proposal & " (implemented)"
  )


func definedEnglish(defines: openArray[string]): string =
  ## Close claim with build options it holds under, each markup; empty where none.
  if defines.len == 0: "" else: ", with " & defines.textListed(Language.English)


func textClaimSuites*(defines: openArray[string]; language: Language = LANGUAGE_SHOWN): string =
  ## Say claim that suites of library pass; build options are markup.
  toShown(
    case language
    of Language.English: "library's own suites pass on changed library" & definedEnglish(defines)
  )


func textClaimTables*(
  count: int; is_base, is_sorted: bool; algebras: string; language: Language = LANGUAGE_SHOWN
): string =
  ## Say claim that tables equal those of base proposals, or of pin.
  toShown(
    case language
    of Language.English:
      countedEnglish(count, "table equals ", "tables equal ") &
          (if is_base: "base" else: "pristine") & " " & inflectedEnglish(count, "one", "ones") &
          " cell for cell at " & algebras &
          (if is_sorted: ", terms of each cell in any order" else: "")
  )


func textClaimProgram*(
  path: string; is_javascript: bool; algebras: string; defines: openArray[string];
  language: Language = LANGUAGE_SHOWN;
): string =
  ## Say claim that program runs clean; its path and build options are markup.
  toShown(
    case language
    of Language.English:
      path & " compiles and runs clean" & (if is_javascript: " on JS" else: "") & " at " &
          algebras & definedEnglish(defines)
  )


func textClaimCount*(
  measurand: string; count: int; metric, algebra: string; language: Language = LANGUAGE_SHOWN
): string =
  ## Say claim on what one measurand spends; its name is markup, and metric is name of count.
  ##   Count closes it, so name of metric takes no form of count.
  toShown(
    case language
    of Language.English:
      metric & " of " & measurand & " at " & algebra & ": " & count.grouped(language)
  )


func textClaimBuild*(
  ratio: float; is_base, is_seconds: bool; algebra: string; language: Language = LANGUAGE_SHOWN
): string =
  ## Say claim on what compile of library costs, over base proposals or over pin.
  toShown(
    case language
    of Language.English:
      "compiling library alone costs at most " & ratio.textRatio(language) & " of " &
          (if is_base: "base" else: "pristine") & " " &
          (if is_seconds: "seconds" else: "peak memory") & " at " & algebra
  )


func textDetailSuites*(algebra: string; count: int; language: Language = LANGUAGE_SHOWN): string =
  ## Count tests of library that failed at algebra.
  toShown(
    case language
    of Language.English: algebra & ": " & countedEnglish(count, "test failed", "tests failed")
  )


func textDetailBuild*(algebra, message: string; language: Language = LANGUAGE_SHOWN): string =
  ## Say that proposal did not build at algebra; message of compiler is markup, empty where none.
  toShown(
    case language
    of Language.English:
      algebra & ": did not build" & (if message.len > 0: "; " & message else: "")
  )


func textDetailBuildAgainst*(
  algebra: string; is_base: bool; message: string; language: Language = LANGUAGE_SHOWN
): string =
  ## Say that library which proposal is compared against did not build at algebra.
  ##   Message of compiler is markup, empty where none.
  toShown(
    case language
    of Language.English:
      algebra & ": " & (if is_base: "base" else: "pristine") & " library did not build" &
          (if message.len > 0: "; " & message else: "")
  )


func textDetailTable*(algebra, table: string; language: Language = LANGUAGE_SHOWN): string =
  ## Name table that differs at algebra; its name is markup.
  toShown(
    case language
    of Language.English: algebra & ": " & table & " differs"
  )


func textDetailExit*(
  algebra: string; code: int; message: string; language: Language = LANGUAGE_SHOWN
): string =
  ## Say how program ended at algebra; line it wrote last is markup, empty where none.
  toShown(
    case language
    of Language.English:
      algebra & ": program ended with code " & $code &
          (if message.len > 0: "; " & message else: "")
  )


func textDetailCost*(
  algebra: string; mib, seconds: (float, float); is_seconds: bool; ratio: float; rounds: int;
  language: Language = LANGUAGE_SHOWN;
): string =
  ## Say what compile of library took at algebra, before and with proposal; units are notation.
  ##   Ratio is of measure that claim bounds, so that measure comes first and ratio beside it.
  let
    shown_mib = mib[0].decimal(1, language) & " → " & mib[1].decimal(1, language) & " MiB"
    shown_seconds =
      seconds[0].decimal(2, language) & " → " & seconds[1].decimal(2, language) & " s"
    shown_ratio = ratio.textRatio(language)
  toShown(
    case language
    of Language.English:
      algebra & ": " &
          (if is_seconds: "time " & shown_ratio & ", " & shown_seconds & "; peak memory " &
              shown_mib
            else: "peak memory " & shown_ratio & ", " & shown_mib & "; time " & shown_seconds) &
          "; median of " & countedEnglish(rounds, "round", "rounds")
  )


func textDetailCount*(
  algebra: string; count: Option[int]; language: Language = LANGUAGE_SHOWN
): string =
  ## Say what evaluation counted at algebra, where claim says otherwise; none where it read none.
  toShown(
    case language
    of Language.English:
      if count.isSome: algebra & ": counted " & count.get.grouped(language)
      else: algebra & ": no count stands there"
  )


func textDetailKind*(kind: string; language: Language = LANGUAGE_SHOWN): string =
  ## Say that no evaluation knows kind of claim; its name is markup.
  toShown(
    case language
    of Language.English: "No evaluation checks a claim of kind " & kind
  )


func textAround*(citation: string; language: Language = LANGUAGE_SHOWN): string =
  ## Say how to read graph around one proposal.
  toShown(
    case language
    of Language.English:
      "Proposals one link from " & citation & ", each in the layer that it belongs to. A dashed " &
          "box holds the proposals farther away, beside the one that they pass through. Each " &
          "code links to its page."
  )


func textBased*(bases: string; language: Language = LANGUAGE_SHOWN): string =
  ## Say that figures hold gains of proposals applied first; those are markup.
  toShown(
    case language
    of Language.English:
      "Proposal is measured with " & bases & " applied first, so its figures hold their gains too."
  )



#[ Progress ]#

func textFact*(fact: Fact; count: int; language: Language = LANGUAGE_SHOWN): string =
  ## Say what figure of Progress counts; words stand under figure, and count chooses their form.
  toShown(
    case language
    of Language.English:
      case fact
      of Fact.BoxesTabled: inflectedEnglish(
        count,
        "box the library builds from a table of its own",
        "boxes the library builds from a table of their own",
      )
      of Fact.BoxesComposed: inflectedEnglish(
        count, "box it builds from other operators", "boxes it builds from other operators"
      )
      of Fact.BoxesMissing:
        inflectedEnglish(count, "box not in the library", "boxes not in the library")
      of Fact.RoutesTaken:
        inflectedEnglish(count, "route the library takes", "routes the library takes")
      of Fact.RoutesWrong: inflectedEnglish(count, "route wrong at pin", "routes wrong at pin")
      of Fact.RoutesTested: inflectedEnglish(count, "route a test builds", "routes a test builds")
      of Fact.RoutesIntended:
        inflectedEnglish(count, "route the library intends", "routes the library intends")
      of Fact.RoutesFaded:
        inflectedEnglish(count, "route nothing builds", "routes nothing builds")
      of Fact.Crossings:
        inflectedEnglish(count, "place where lines cross", "places where lines cross")
  )


func textDerivation*(proposal: string; language: Language = LANGUAGE_SHOWN): string =
  ## Say what map derives, and how it fills in; proposal that lays tables out is markup.
  toShown(
    case language
    of Language.English:
      "The map derives every Cayley table of the library from two inputs, the metric and the " &
          "orientation of 𝟙, as " & proposal & " lays them out. Each box takes the state that " &
          "the library holds at the pin, so the map fills in as the library grows. Proposals " &
          "count only the tables that the library builds."
  )


func textMap*(proposal: string; language: Language = LANGUAGE_SHOWN): string =
  ## Say how to read map; proposal that names its functions is markup.
  toShown(
    case language
    of Language.English:
      "Thirteen blocks follow the order of the code, and the conformal properties stand " &
          "apart from the properties. Each box holds the notation of its operator, as Lengyel " &
          "writes it. Where the book writes a formula alone, the box holds the symbols of " &
          "the formula, joined in order, as the library makes a symbol. A box of homogeneous " &
          "scalars holds one function under the geometric product and under the antiproduct, " &
          "and its line carries the first form. Green boxes are the two inputs, grey boxes " &
          "are basis and projective elements, and purple anti tables stand under their blue " &
          "tables. A dashed box brings in the boxes of one other block, one cell for each " &
          "box, above the boxes that it feeds, and each block builds downward. Each box takes " &
          "its own line from each box that its formula uses, so no two lines join or fork. " &
          "Two routes that take one line draw it once. Each line carries its formula, with " &
          "the function that builds its table under it where it builds one, as " &
          proposal &
          " names it. A solid line is the route that the library takes. A dashed line is a " &
          "route that a test alone builds, and checks equal to the table of the solid line. A " &
          "faded box is not in the library, and its solid faded line is the route that the " &
          "library intends. Where the library gives no formula, the line takes the formula of " &
          "the book. A dashed faded line is a route that nothing builds. A filled head ends " &
          "a line that the main path takes alone, as the route that the library takes or " &
          "intends. A hollow head ends a line of a route that a test builds or that nothing " &
          "builds. A half head ends a line that two routes share. A red line is a route that " &
          "the library takes wrongly at the pin, because the suite of the library skips its " &
          "test. Its box takes the route that the library intends too. The goal is a map with " &
          "nothing faded or red, and one solid route into each box. Brown text holds in RGA " &
          "alone, and blue text in CGA alone. Tap a box to light each box that it needs and " &
          "each box that needs it, by the main routes, with the hops between them."
  )


func textHop*(count: int; blocks: openArray[string]; language: Language = LANGUAGE_SHOWN): string =
  ## Name hop as walker does: count of its boxes, then their block, or count of blocks.
  ##   List of names of blocks wrapped bar to six lines on phone, and grid names each block.
  toShown(
    case language
    of Language.English:
      count.grouped(language) & " in " &
          (if blocks.len == 1: blocks[0] else: countedEnglish(blocks.len, "block", "blocks"))
  )
