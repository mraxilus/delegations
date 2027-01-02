## Name each check of koch, so finding carries id of its rule rather than wording (D4 of #1002).
##   Name is enum's string, as knoller names its rules.
##   Id is `koch.` and its slug (`koch.commit-subject-width`), stable for tool reading output.
##     Slug is letters and digits in lowercase, each other run one `-`.
##     Prefix keeps each id apart from every id of knoller.
##   One check names one rule, whatever messages it gives.
##     Three messages of commit body are one check.
##     Each rule of knoller likewise holds one id across its messages.
##   Report of knoller keeps id of its own rule (`toFinding`), and fault of tool names none.
##   List runs by module that holds check, in order of its path, and checks of hooks last.

{.experimental: "strictFuncs".}

import ../../knoller/src/knoller


type Check* {.pure.} = enum  ## Define one check of koch, by rule it holds.
  AssetUnknown = "unknown asset"  ## Ask that asset named is declared in store.
  FetchAsset = "asset fetch"  ## Ask that asset store declares fetches, and its digest checks.
  RowPruned = "pruned row"
    ## Ask that `Pruned` row names commit that touched record, as hex digits.
  ConfigTypescript = "typescript config"
    ## Ask that project holding TypeScript sets its `tsconfig.json`.
  Drift = "drift"  ## Ask that branch reads each section and code of stamp that base changed.
  ExportDead = "dead export"  ## Ask that routine exported is named by other module or suite.
  SuiteCheck = "check suite"  ## Ask that module of check has its suite.
  OptionsUsage = "usage options"
    ## Ask that usage text prints each option parser takes, and no other.
  SubcommandsUsage = "usage subcommands"
    ## Ask that usage text prints each subcommand dispatch names.
  TableSubcommands = "subcommands table"
    ## Ask that table of checks rows each dispatched subcommand, and no other.
  MentionSubcommand = "subcommand mention"
    ## Ask that mention of subcommand names one koch dispatches.
  RuleCited = "cited rule"
    ## Ask that each rule cited, as `VI.5`, stands in articles of constitution.
  SectionCited = "cited section"  ## Ask that section cited stands in file cited.
  LengthLog = "log length"  ## Ask that log of claims holds at most `ROWS_LOG` rows.
  FormLog = "log form"  ## Ask that log of claims reads as reader of figures reads it.
  FixTested = "test before fix"  ## Ask that fix follows commit of test that fails before it.
  SubjectCommit = "commit subject"
    ## Ask that commit subject reads `type(scope): lowercase summary`.
  ScopeCommit = "commit scope"  ## Ask that commit scope names scope of branch, and project of tree.
  WidthSubject = "commit subject width"
    ## Ask that commit subject holds at most `SUBJECT_MAX` runes.
  BodyCommit = "commit body"  ## Ask that commit body holds one sentence to line, in sentence case.
  CommitRecord = "record commit"  ## Ask that record travels in `docs` commit of its own.
  CompilerMissing = "missing compiler"  ## Ask that compiler serves pin of project.
  CoverageFont = "font coverage"
    ## Ask that font face project ships covers each character it draws.
  LockUnreadable = "unreadable lock"  ## Ask that lock reads as JSON.
  NimbleLock = "lock nimble"  ## Ask that copy of nimble file lock stores matches that file.
  NameLock = "lock name"  ## Ask that lock names copy of nimble file after nimble file of project.
  CommitLock = "lock commit"  ## Ask that lock holds each commit nimble file requires.
  CommitCheckout = "checkout commit"
    ## Ask that checkout stands at commit lock holds, after restore.
  CheckoutMissing = "missing checkout"  ## Ask that checkout lock names stands after restore.
  RestoreDependency = "dependency restore"  ## Ask that restore of dependencies matches lock.
  RestoreNode = "node restore"  ## Ask that node restore runs, with npm on `PATH`.
  ParagraphDuplicate = "duplicate paragraph"  ## Ask that paragraph appears once (duty 10).
  LengthParagraph = "paragraph length"
    ## Ask that paragraph holds at most `SENTENCES_PARAGRAPH` sentences.
  LengthSentence = "sentence length"  ## Ask that sentence holds at most `WORDS_SENTENCE` words.
  WordApproved = "approved word"  ## Ask that word stands in approved dictionary.
  FenceCharter = "charter fence"  ## Ask that fence of Nim in charter holds its mark and its indent.
  NameUnknown = "unknown name"  ## Ask that name given to `fix` matches file git lists.
  NimbleLocked = "locked nimble"  ## Ask that nimble file whose copy lock holds stays as written.
  BackendCompile = "compile backend"
    ## Ask that file compiles on backend of its pin, for semantic pass.
  HostFont = "font host"  ## Ask that page ships its font face rather than linking font host.
  StackFont = "font stack"  ## Ask that stack leads with family X.8 names.
  FamilyHeading = "heading family"  ## Ask that heading takes serif family of X.8.
  LigaturesFont = "font ligatures"  ## Ask that source setting mono family enables its ligatures.
  LoadFace = "font face load"  ## Ask that font face page ships loads.
  FaceSystem = "system font face"  ## Ask that no character falls to font face of system.
  SynthesisBold = "bold synthesis"  ## Ask that page ships font face of each weight it draws.
  CollectorFont = "font collector"  ## Ask that collector reads each place of control page, whole.
  FacesWritten = "written font faces"
    ## Ask that drive writes what collector read, and file resolves.
  FormGlossary = "glossary form"
    ## Ask that glossary holds its headings, standards and terms in form.
  StandardRoot = "root standard"
    ## Ask that standard two projects list stands in root glossary alone.
  WordPeople = "word for people"  ## Ask that glossary writes agreed term for people.
  PathMachine = "machine path"  ## Ask that source names no path of one machine.
  ImportProject = "project import"
    ## Ask that import of other project goes through package lock pins.
  ImportScript = "script import"  ## Ask that build script imports no package.
  ImportCurator = "curator import"
    ## Ask that curator project imports contributor project outside `common` in suites alone.
  TablePages = "pages table"
    ## Ask that table of project names each published page that its records link (#2008).
  RowPage = "page row"  ## Ask that row of page gives its title, its state and what it shows.
  PathPage = "page path"
    ## Ask that title of published page is its whole path, which page to read links too.
  JustificationLanguage = "language justification"
    ## Ask that gated language carries justification.
  IndexEntry = "entry index"  ## Ask that index folder holds README and its member folders alone.
  NameProject = "project name"  ## Ask that project folder reads `[a-z][a-z0-9_]*`.
  PlacePage = "page place"  ## Ask that page stands under folder of pages.
  BuildTracked = "tracked build"  ## Ask that build output and vendored source stay untracked.
  PlaceShell = "shell place"  ## Ask that shell lives in folder of hook glue alone.
  SizePrint = "print size"  ## Ask that print file takes no more bytes than its limit (#2123).
  ProgramPrint = "print program"  ## Ask that program of project has name of print file it writes.
  SuitePrint = "print suite"  ## Ask that suite of project names print file, as it repeats bytes.
  KindFile = "file kind"  ## Ask that kind of each file is one checker reads.
  LayoutRoot = "root layout"  ## Ask that root holds files and folders of layout alone.
  RegistryDomain = "domain registry"  ## Ask that domain folder stands in registry.
  RegistryCurator = "curator registry"  ## Ask that curator project stands in registry (#1248).
  FilesProject = "project files"  ## Ask that project holds its file, tests and nimble file.
  ProbesProject = "project probes"
    ## Ask that project holds file of probes (Article VII.14); `check-costs` counts them.
  TableWords = "words table"
    ## Ask that project with page names its languages, as index of its table of shown words.
  LockMissing = "missing lock"  ## Ask that project requiring packages holds lock.
  ViewsRoot = "root views"  ## Ask that root holds its glossary and README of each root folder.
  FileEntry = "entry file"  ## Ask that entry file stands, and `CLAUDE.md` imports it.
  ViewsDomain = "domain views"  ## Ask that domain holds its row, README and theme line.
  ConflictMerge = "merge conflict"  ## Ask that branch merges with base, so merge can be judged.
  TreeSecond = "second tree"  ## Ask that second tree is worktree of its own.
  BuildMerge = "merge build"  ## Ask that koch of merge with base builds.
  Acronym = "acronym"  ## Ask that acronym stands only where glossary lists it.
  PackageBuild = "package build"
    ## Ask that project builds beside rest of tree, as importer of repository builds it.
  CostAbsent = "cost absent"  ## Ask that probe of base stands, or that commit says why it is gone.
  CostCount = "cost count"  ## Ask that probes of project build and run, so they can be counted.
  CostRise = "cost rise"
    ## Ask that probe costs no more than at base, or that commit says what rise buys (#1949).
  CostUnprobed = "cost unprobed"
    ## Ask that some probe reaches each routine imported from other project, or that file of probes
    ##     says why nobody waits for it (#2310).
  SubcommandProject = "project subcommand"  ## Ask that subcommand of project runs green.
  PackagesSystem = "system packages"  ## Ask that build script names system packages of project.
  PackageListed = "listed package"
    ## Ask that script and dev dependency name package of `PACKAGES_ALLOWED` alone.
  PackageShipped = "shipped package"  ## Ask that node manifest ships no package.
  ManifestUnreadable = "unreadable manifest"  ## Ask that node manifest reads as JSON.
  HostScript = "script host"  ## Ask that page loads no script from other host.
  ScriptEmitted = "emitted script"  ## Ask that `tsc` emits each JavaScript of project.
  PackageAdvised = "advised package"  ## Ask that npm names no package of lock in advisory.
  Testament = "testament"  ## Ask that testament runs each test of project green.
  IncidentPrompt = "prompt incident"
    ## Ask that prompt states rule and cost, and names no incident.
  SizePrompt = "prompt size"  ## Ask that prompt holds at most `BYTES_PROMPT` bytes.
  SizeConstitution = "constitution size"
    ## Ask that constitution holds at most `BYTES_CONSTITUTION` bytes.
  HeadingRead = "reading heading"  ## Ask that reading order of role that `start` prints stands.
  ProseOwn = "own prose"  ## Ask that project keeping its own prose stands, with its suite.
  SectionProcess = "process section"  ## Ask that section of process that stamp leaves out stands.
  TestCited = "cited test"  ## Ask that test claim cites stands.
  HeaderProvenance = "provenance header"  ## Ask that header of record holds its table and fields.
  StampStale = "stale stamp"  ## Ask that rules row of record holds current stamp.
  PortMissing = "missing port"
    ## Ask that change of charter file ports into portable charter, or says nothing ports.
  HeadingsRecord = "record headings"
    ## Ask that record heads sections by subject, each once, as ATX.
  LengthRecord = "record length"  ## Ask that record holds at most `LINES_RECORD` lines.
  LengthSection = "section length"
    ## Ask that section of record holds at most `LINES_SECTION` lines.
  CountProse = "count in prose"  ## Ask that record names command that counts, never number.
  SeriesNewer = "newer series"
    ## Ask that curator runs open faults of Nim again on each series newer than checker's.
  ReleaseChecker = "checker release"  ## Ask that checker pins latest release of its series.
  LineRole = "role line"  ## Ask that pull request opens with role its branch names.
  LabelRole = "role label"  ## Ask that pull request carries label of its role.
  TitlePull = "pull request title"
    ## Ask that pull request title reads `type(scope): lowercase summary`.
  ScopeTitle = "title scope"  ## Ask that pull request title names scope of branch.
  WidthTitle = "title width"  ## Ask that pull request title holds at most `SUBJECT_MAX` runes.
  SummarySection = "section summary"
    ## Ask that section of body opens with summary of one to three sentences.
  HeadingsBody = "body headings"
    ## Ask that body of pull request holds its headings, once, in order.
  LengthBody = "body length"
    ## Ask that body of pull request shows at most `CHARACTERS_BODY` runes.
  ToolSchema = "schema tool"
    ## Ask that tool of schemas fetches at its pin, and compares them alone.
  CompileSchema = "schema compile"  ## Ask that schema compiles.
  SchemaBreaking = "breaking schema"  ## Ask that schema change keeps each version base shipped.
  PackageSchema = "schema package"  ## Ask that schema folder keeps its package.
  FilesContributor = "contributor files"
    ## Ask that curator writes in contributor project alone records.
  NameBranch = "branch name"  ## Ask that branch name follows grammar.
  ScopeBranch = "branch scope"  ## Ask that each path changed stands inside scope of branch.
  SectionsKept = "kept sections"
    ## Ask that merge keeps each `##` section of record that one parent added since merge base.
  PinCompiler = "compiler pin"  ## Ask that nimble file pins compiler exactly.
  PinChecker = "checker pin"  ## Ask that checker project pins version, never commit.
  VersionChecker = "checker version"  ## Ask that workflow states checker version pin holds.
  PinImported = "imported pin"  ## Ask that project checker imports by path pins checker version.
  ScopesWorkflow = "workflow scopes"  ## Ask that permissions of workflow grant scope its steps use.
  GateWorkflow = "workflow gate"  ## Ask that gate of merge reads verdict of each job beside it.
  LimitJob = "job limit"  ## Ask that each job of workflow names its limit of time.
  CommitAction = "action commit"  ## Ask that action of third party names exact commit.
  WindowRecent = "recent window"  ## Ask that schedule and `DAYS_RECENT` name one window.
  DayWeekly = "weekly day"  ## Ask that each weekly workflow runs on one weekday.
  MainCommit = "commit to main"  ## Ask that no commit lands on `main`.
  RewriteHistory = "history rewrite"  ## Ask that no push rewrites history remote holds.
  VerifyPush = "push verify"  ## Ask that no push skips pre-push hook.
  InstallerSkill = "skill installer"  ## Ask that no command installs skill from outside.
  DownloadUnread = "unread download"  ## Ask that delegate reads who publishes each download first.
  KeywordClosing = "closing keyword"
    ## Ask that closing keyword stands before issue on line of its own.
  RolePost = "post role"  ## Ask that post opens with its role line.
  TitleIssue = "issue title"  ## Ask that issue title is claim, never subject of commit.
  LabelIssue = "issue label"  ## Ask that issue carries role label of its work.
  BodyPost = "post body"  ## Ask that body of `gh api` post is file hook reads before command runs.
  Decision = "decision"  ## Ask that decision of sign-off holds its parts, in form.
  RowsSignoff = "sign-off rows"  ## Ask that rows of sign-off hold their cells, states and order.
  RulesChecklist = "checklist rules"  ## Ask that sign-off names each checklist rule once.
  GroupsSignoff = "sign-off groups"
    ## Ask that groups of sign-off open with bold line, one per request.
  Signoff = "sign-off"  ## Ask that sign-off holds its parts, in order and form.
  GroupsKept = "kept groups"
    ## Ask that sign-off keeps each group and item sign-off before it held.
  NumberBare = "bare number"  ## Ask that first mention of number is link with description.
  QuestionBare = "bare question"
    ## Ask that question closing message has card, or names its decision.
  Praise = "praise"  ## Ask that message holds no praise of Architect and no thanks.
  LinkReference = "reference link"  ## Ask that link stands inline, never by reference.
  ReferenceBare = "bare reference"  ## Ask that first citation of article gives its description.
  EndTurn = "turn end"  ## Ask that turn that pushed or posted ends with sign-off or working line.
  WorkingTime = "working time"
    ## Ask that working line gives expected time of each wait, from prediction where call took one.
  ReadIssues = "issue read"  ## Ask that sign-off follows read of open issues of role.
  PictureSent = "picture sent"
    ## Ask that done row of checklist rule 4 naming picture follows file sent.
  ReadWhole = "whole read"
    ## Ask that turn of skill `refresh` reads each file of charter whole (GUIDE.md, Output
    ##   contract).
  Prediction = "prediction"  ## Ask that call of subagent follows block of prediction.
  TablesPrediction = "prediction tables"
    ## Ask that tables of prediction give each claim its fields.
    ##   Fields are number, text, confidence or rising percentiles, and criterion.
  TableReflection = "reflection table"  ## Ask that reflection holds table of each claim predicted.
  LineReflection = "reflection line"
    ## Ask that line `**Subagent:**` of reflection gives tokens and cost.
  Reflection = "reflection"  ## Ask that report of critic takes reflection of its own.
  CheckPush = "push check"  ## Ask that commit pushed is one `koch check` passed.
  WorkUnchecked = "unchecked work"
    ## Ask that turn leaves no checkout it wrote with work `koch check` did not pass.
  OrderMerges = "merge order"
    ## Ask that message giving two merges or more follows run of `koch merges` over them in order.
  MergeHeld = "held merge"
    ## Ask that message gives no merge of pull request that other merge of it holds.
  ActCoordinator = "coordinator act"
    ## Ask that coordinator does no act that COORDINATOR.md, What you may do, refuses it.
  SendCoordinator = "coordinator send"
    ## Ask that message coordinator sends links its comment, and session names project and issue.
  GapPoll = "poll gap"  ## Ask that wake of next read lies between 1 min and 2 weeks away.
  SignoffCoordinator = "coordinator sign-off"
    ## Ask that coordinator sign-off holds its parts, tables and cells in form (COORDINATOR.md).
  UpdateLive = "live update"
    ## Ask that live update of coordinator links session and gives two or three sentences.
  CardRelayed = "relayed card"
    ## Ask that card or block coordinator relays stands as its source gave it.
  ListDelegates = "delegate list"
    ## Ask that list of delegates holds each one once, as at work or as inactive, in its order.
  GroupSuggested = "suggested group"
    ## Ask that coordinator suggests new group, or end of one, in its place and with evidence.
  GroupTracked = "tracked group"
    ## Ask that issue of all groups holds shared issue of each group that coordinator lists.
  GroupWhole = "whole group"
    ## Ask that message of what waits holds its place, its acts, and number over each card.
  GroupAsked = "asked group"
    ## Ask that coordinator gives message of what waits where Architect asks, and never on wake.
  ActNumber = "act number"
    ## Ask that coordinator gives each act number that its earlier tables leave free, and keeps it.
  DelegateBare = "bare delegate"
    ## Ask that coordinator links each name of delegate to its thread.
  QuotePost = "post quote"  ## Ask that no post of coordinator quotes Architect in block quote.
  PostAsks = "post asks"
    ## Ask that comment that asks other role names it in line `**Asks:**`, and in form.
  AskForwarded = "forwarded ask"
    ## Ask that coordinator forwards each request of one delegate to each role it asks.
  TimeRuling = "ruling time"  ## Ask that ruling coordinator relays gives its time.
  PictureViewed = "picture viewed"  ## Ask that picture sent was viewed with Read in session.
  ClaimsWaiting = "claims waiting"
    ## Ask that no row of log of claims waits outside tree while branch that can take it pushes.


func id*(check: Check): string =
  ## Read stable id of check: `koch.` and slug of its name, as id of rule of knoller reads.
  "koch." & slug($check)
