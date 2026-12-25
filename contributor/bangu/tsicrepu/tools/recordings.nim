## Build archive of recordings that test how well project hears, for release of this repository.
##   Release serves it, so runner hears same bytes as each machine (#1588D1).
##   Each recording comes from dated copy of Wikimedia Commons, which Internet Archive keeps.
##     Its address names its day, and its digest refuses other bytes.
##   Archive is same bytes on each run: names are sorted, and entries share one time and owner.
##     So any machine can build it again, and `pack` refuses bytes that digest does not name.
##   Texts and credits stand beside recordings, since both licences ask for credit.
##   Archive stays without compression, since recordings carry their own.
##   Cost: `curl`, `sha256sum` and `tar` are shelled out to, since standard library does none of it.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[algorithm, options, os, osproc, sequtils, strutils, uri]


type  #  Define recordings, and what credits them.
  Origin* = enum
    ## Define what each recording belongs to, since recordings of one origin share their credit.
    Phrases, Poem, Prayer

  Credit* = object  ## Define whom recordings of one origin credit, and what licence allows.
    speaker*: string
    words*: string  ## Say who wrote words, where their text comes from, and what licence it has.
    version_licence*: string  ## Give version of CC BY-SA that recordings have.

  Recording* = object
    ## Define one recording: where it comes from, what bytes it has, and what is said.
    file*: string  ## Name it as Wikimedia Commons does.
    day*: string  ## Give day whose copy holds it, i.e. year, month and day.
    digest*: string  ## Give SHA-256 of its bytes.
    origin* {.requiresInit.}: Origin  ## Say whom to credit, so no recording credits by default.
    text*: string  ## Spell what speaker says.
    end_text*: Option[int]  ## Give millisecond where text ends, where speaker goes on after it.


func spellLicence(version: string): string =
  ## Spell name and address of one version of CC BY-SA, which each recording here has.
  "CC BY-SA " & version & ", https://creativecommons.org/licenses/by-sa/" & version & "/"


const  #  Fix recordings, credit of each origin, and names inside archive.
  VERSION_RECORDINGS = "1.0.0"  ## Fix version, which release and archive share.
  NAME_RECORDINGS* = "tsicrepu-recordings-" & VERSION_RECORDINGS
    ## Name folder that archive unpacks to.
  DIGEST_RECORDINGS* = "2b45946a00c3d5a3cf2eb74c88f240cdb10080844628fc117998e75ede30fb4c"
    ## Give SHA-256 of archive, so change of any file in it needs version of its own.
  NAME_CREDITS* = "CREDITS.md"  ## Name file that credits each recording.
  NAME_TEXTS* = "texts.tsv"  ## Name file that gives text of each recording, one per line.
  DIRECTORY_RECORDINGS* = "build" / "recordings"  ## Name folder where recordings are fetched.
  CREDITS: array[Origin, Credit] = [
    Phrases: Credit(
      speaker: "Lukys",
      words: "a phrase of lojban, which the name of the file spells",
      version_licence: "3.0"
    ),
    Poem: Credit(
      speaker: "Nat Krause",
      words: "a poem by Dániel Arató, used by permission, as the page of the source says; the " &
          "text is as that page gives it, " & "4.0".spellLicence,
      version_licence: "2.5"
    ),
    Prayer: Credit(
      speaker: "Nat Krause",
      words: "the Lord's Prayer in lojban, without two lines that the speaker leaves out; the " &
          "text is as https://en.wikipedia.org/wiki/Lojban gives it, " & "4.0".spellLicence,
      version_licence: "2.5"
    ),
  ]
    ## Give credit of each origin, as pages of its recordings on Wikimedia Commons do.
  RECORDINGS* = [
    Recording(
      file: "Jbo-co'o.ogg", day: "2011-12-26",
      digest: "21cff5a43a14c739c1f9cebe94daead27f3647307a4703971ee525c483b203fd",
      origin: Phrases,
      text: "co'o"
    ),
    Recording(
      file: "Jbo-coi,co'o.ogg", day: "2011-12-26",
      digest: "fa38f1a31c3a6c4af19abeddb559dd79396c6931988036e27b57e39ba7a94cd0",
      origin: Phrases,
      text: "coi co'o"
    ),
    Recording(
      file: "Jbo-coi.ogg", day: "2011-12-26",
      digest: "57dfb6d6238fde1a03c0b08e976d40e1a52e5566953ccfabd182a228dae182b3",
      origin: Phrases,
      text: "coi"
    ),
    Recording(
      file: "Jbo-go'i.ogg", day: "2011-12-26",
      digest: "92fc5fe68325429646f9f8a344ee2a047a9e28dd033d3afbbedb13760da09a8c",
      origin: Phrases,
      text: "go'i"
    ),
    Recording(
      file: "Jbo-ki'e.ogg", day: "2011-12-26",
      digest: "949797ae601c17ccbd9287e542b398fa34215fdb09c2ab19c249a9e82c362553",
      origin: Phrases,
      text: "ki'e"
    ),
    Recording(
      file: "Jbo-la'u_ma.ogg", day: "2011-12-26",
      digest: "9e9413ca70c74dc90f9b73985550a0e28b90b7600ebfd3d205fa500bacb72db4",
      origin: Phrases,
      text: "la'u ma"
    ),
    Recording(
      file: "Jbo-lojban.ogg", day: "2011-12-23",
      digest: "9b7b8d355a6ac701f4fa1763336c02de3a1a7491763c11a2fcf62578327195f3",
      origin: Phrases,
      text: "lojban"
    ),
    Recording(
      file: "Jbo-ma_jdima.ogg", day: "2011-12-26",
      digest: "de355805652f5251504cf1cf9cfd287fd3e302730ec5792850fcb398ce51f924",
      origin: Phrases,
      text: "ma jdima"
    ),
    Recording(
      file: "Jbo-mi_na_jimpe.ogg", day: "2011-12-26",
      digest: "55ef4f33c4321c8f57ba8cbacd2723fc69f2ea273893b4a9971d997306690544",
      origin: Phrases,
      text: "mi na jimpe"
    ),
    Recording(
      file: "Jbo-na_go'i.ogg", day: "2011-12-26",
      digest: "aa1a44907a15d095cc351c339c3db3143e54871371db143b279bc2271ba8ebe0",
      origin: Phrases,
      text: "na go'i"
    ),
    Recording(
      file: "Jbo-pe'u.ogg", day: "2011-12-26",
      digest: "00f5b4f12f56c31c35ce71a12b5cbe5d7d625cf9b9f3b0ec1a58f7c385cec470",
      origin: Phrases,
      text: "pe'u"
    ),
    Recording(
      file: "Jbo-ti,ta,tu.ogg", day: "2011-12-26",
      digest: "0ae933cce50762bcb23568771a252ff1d604737457c7b8fb21ce0cb0f485ac72",
      origin: Phrases,
      text: "ti ta tu"
    ),
    Recording(
      file: "Jbo-u'u.ogg", day: "2011-12-26",
      digest: "075dbf886d307ffd389057eb22b1aae48616a4f9b45454f4ef0e0035b878ff6e",
      origin: Phrases,
      text: "u'u"
    ),
    Recording(
      file: "Jbo-xu_do_se_glibau,jbobau.ogg", day: "2011-12-26",
      digest: "0546e20cf56cf68934e44c9a70648c8e082c24fc72e77da3699cec10ca426bd2",
      origin: Phrases,
      text: "xu do se glibau jbobau"
    ),
    Recording(
      file: "Lojban_Lords_Prayer.ogg", day: "2006-08-11",
      digest: "c61ff59404446edbb806aee272ee87ed5c6333d10bc8a4801a8f22ed6277ef1e",
      origin: Prayer,
      text: "doi cevrirni.iu noi zvati le do cevzda do'u fu'e.aicai.e'ecai lo do cmene ru'i " &
          "censa .i le do nobli turni be la ter. ku se cfari " &
          ".i loi do se djica ba snada mulno vi'e le cevzda.e.a'o la ter. " &
          ".i fu'e.e'o ko dunda ca. le cabdei le ri nanba mi'a .i ko fraxu mi loi ri zu'o palci " &
          ".ijo mi fraxu roda poi pacyzu'e xrani mi .i ko lidne mi fa'anai loi pacyxlu " &
          ".i ko sepri'a mi loi palci",
      end_text: some(42_300)  # Praise that closes prayer follows, and no source here spells it.
    ),
    Recording(
      file: "Ma_stuzi_lo_vimku'a.ogg", day: "2011-12-26",
      digest: "71a79754a37cde1d9ad696add7dad4502eb2f0cc904575089ed79f1afc2eb867",
      origin: Phrases,
      text: "ma stuzi lo vimku'a"
    ),
    Recording(
      file: "Xekri_je_blanu_nicte.ogg", day: "2006-09-14",
      digest: "bb1448494220b0e3a35b4c59fed4d4d63ec12b0184e3b45002791d31a6996a94",
      origin: Poem,
      text: "xekri je blanu nicte .itu'e nicte je xekri je blanu .i .oi lo ca skari cu slabu " &
          ".i selska lo nuncliva .i mi cirko lo rairdirba .i da ve'e trixe lo tsani " &
          ".i da ze'e pruxi le prami .i nicte lo xekri .uinai .i lo tsani cu melbi .uesai " &
          ".i lo kanla be py cu pu carmi .i doi ny .e'o sai co'a carvi " &
          ".i re tarci cu kanla ba'o .i lumci ro tricu xa'o .i .oi mi na kakne co klaku " &
          ".i pendo je xekri je blanu .i klaku fa no ba'e mi .i le nicte cu basti go'i tu'u"
    ),
  ]
    ## List recordings by name.
    ##   Text is as its author wrote it, so speaker can say sound that it does not spell.


func address*(recording: Recording): string =
  ## Give address of recording in copy of its day.
  ##   Archive of each day stands in item of its month, and names file by its day.
  let
    day = recording.day
    month = day[0..<7].replace("-", "")
    path = day.replace("-", "/") & "/" & recording.file
  "https://archive.org/download/wikimediacommons-" & month & "/" & day & ".zip/" &
      path.encodeUrl(usePlus = false)


func addressSource*(recording: Recording): string =
  ## Give address of page that names author and licence of recording.
  "https://commons.wikimedia.org/wiki/File:" & recording.file.encodeUrl(usePlus = false)


func spellTexts*(recordings: openArray[Recording]): string =
  ## Spell file of texts, whose first line names its columns, with tabs between them.
  result = "file\ttext\tend_text\n"
  for recording in recordings:
    let end_text = if recording.end_text.isSome: $recording.end_text.get else: ""
    result.add recording.file & "\t" & recording.text & "\t" & end_text & "\n"


func spellCredits*(recordings: openArray[Recording]): string =
  ## Spell file of credits, which names what each licence asks for.
  result = "# Credits\n\n" &
      "These recordings test how well the project `tsicrepu` hears lojban. The project\n" &
      "stands at https://github.com/mraxilus/delegations.\n\n" &
      "The file `" & NAME_TEXTS & "` gives what each one says. Where the speaker goes on after\n" &
      "that text, its column `end_text` gives the millisecond where the text ends.\n\n" &
      "Each recording is the file that its source gave on the day of the copy, with no change.\n" &
      "Each recording and each text keeps its own licence.\n"
  for recording in recordings:
    let credit = CREDITS[recording.origin]
    result.add "\n## `" & recording.file & "`\n\n" &
        "- Speaker: " & credit.speaker & "\n" &
        "- Words: " & credit.words & "\n" &
        "- Source: " & recording.addressSource & "\n" &
        "- Copy: " & recording.address & "\n" &
        "- Licence: " & credit.version_licence.spellLicence & "\n"


proc digest*(path: string): string =
  ## Give SHA-256 of file; empty where nothing can read it.
  let (output, code) = execCmdEx(quoteShellCommand(["sha256sum", path]))
  if code == 0: output.splitWhitespace[0] else: ""


proc removeLeft*(directory: string; opening = ""; ending = "") =
  ## Remove what stopped run left in folder, i.e. files and folders of process that runs no more.
  ##   Name of each holds number of its process, between opening and ending.
  ##   Run beside this one can remove same ones, so what stays or went is no error.
  for (_, path) in walkDir(directory).toSeq:
    let name = path.lastPathPart
    if not (name.startsWith(opening) and name.endsWith(ending)): continue
    let process = name[opening.len..<max(opening.len, name.len - ending.len)]
    if process.len == 0 or not process.allCharsInSet(Digits): continue
    if dirExists("/proc" / process): continue
    try:
      if path.dirExists: removeDir(path) else: removeFile(path)
    except OSError: discard


proc fetch*(address, digest_wanted, path: string): bool =
  ## Fetch file to `path`, and tell whether its bytes carry wanted digest.
  ##   File that stands there already is kept where it carries it, so stopped run goes on.
  ##   Other bytes never stand at `path`.
  if path.fileExists and path.digest == digest_wanted: return true
  removeFile(path)
  let
    landing = path & ".part"
    command = ["curl", "-sSLf", "--retry", "3", "-o", landing, address]
  defer: removeFile(landing)
  if execCmd(command.quoteShellCommand) != 0: return false
  let digest_got = landing.digest
  if digest_got != digest_wanted:
    stderr.writeLine "Address should give bytes of digest `" & digest_wanted & "`; got `" &
        digest_got & "` from `" & address & "`."
    return false
  moveFile(landing, path)
  true


proc packFiles*(directory, path: string): bool =
  ## Write archive of files that folder holds, as same bytes for same names and contents.
  ##   Time, owner and rights of files stay out, and so does order in which machine lists them.
  ##   Folder itself gets no entry, since `tar` makes it from names of files.
  ##   Options that machine sets for `tar` stay out too, and format and size of blocks are fixed.
  let
    name = directory.lastPathPart
    files = directory.walkDir(relative = true).toSeq.mapIt(name & "/" & it.path).sorted
    command = @["env", "-u", "TAR_OPTIONS", "tar", "--blocking-factor=20", "--format=ustar",
      "--group=0", "--mode=u=rw,go=r", "--mtime=@0", "--numeric-owner", "--owner=0",
      "-C", directory.parentDir, "-cf", path, "--"] & files
  execCmd(command.quoteShellCommand) == 0


proc pack*(): int =
  ## Build archive of recordings under `build/`, print its path, size and digest; give exit code.
  ##   Archive of other bytes than its version has fails.
  let
    directory = DIRECTORY_RECORDINGS / NAME_RECORDINGS
    path = DIRECTORY_RECORDINGS / (NAME_RECORDINGS & ".tar")
    fetched = DIRECTORY_RECORDINGS / "fetched"
  createDir(fetched)
  for recording in RECORDINGS:
    if not fetch(recording.address, recording.digest, fetched / recording.file): return 1

  # Fill fresh folder, so archive holds nothing that older run left.
  removeDir(directory)
  createDir(directory)
  for recording in RECORDINGS:
    copyFile(fetched / recording.file, directory / recording.file)
  writeFile(directory / NAME_TEXTS, RECORDINGS.spellTexts)
  writeFile(directory / NAME_CREDITS, RECORDINGS.spellCredits)
  if not packFiles(directory, path): return 1
  let digest_got = path.digest
  echo path, "\n", path.getFileSize, " bytes\n", digest_got
  if digest_got != DIGEST_RECORDINGS:
    stderr.writeLine "Archive should have digest `" & DIGEST_RECORDINGS & "`; got `" & digest_got &
        "`."
    return 1
