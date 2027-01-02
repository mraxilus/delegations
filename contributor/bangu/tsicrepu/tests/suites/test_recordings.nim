## Hold that archive of recordings is same bytes on each run, and credits each recording.
##   Suite fetches nothing from network, so subcommand `pack` whole runs by hand alone.
##     Its fetcher reads files of this machine here, through same command.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[os, osproc, sequtils, strutils, tempfiles, times, unittest]

import ../../tools/recordings


const  #  Fix files that suites pack, and digest of one of them.
  FILES = {"b.ogg": "\0\1\2\255", "A.ogg": "coi", "a'b,c.ogg": "", "texts.tsv": "b.ogg\tcoi\n"}
    ## Give name and content of each file: bytes beyond text, no bytes, and marks of shell.
  DIGEST_FILES = "e01b8c17792cf3cd9c2e046f2b3577729d0b14345b3e55ea826d4c8c9047f42d"
    ## Give SHA-256 of archive of `FILES`, so each `tar` that builds it gives one format.
  DIGEST_ABC = "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad"
    ## Give SHA-256 of `abc`, as FIPS 180-2 does in its appendix B.1.
  FILES_KRAUSE = ["Xekri_je_blanu_nicte.ogg", "Lojban_Lords_Prayer.ogg"]
    ## Name recordings of Nat Krause, poem first; Lukys says every other one.
  LETTERS_TEXT = {'a'..'z', '\'', '.', ' '} - {'h', 'q', 'w'}  ## List what texts are spelled in.



suite "Internal: Recordings":
  setup:
    let directory = createTempDir("tsicrepu", "")

  teardown:
    removeDir(directory)


  test "Recordings stand in order of name, and no two share name or bytes":
    var files, digests: seq[string]
    for recording in RECORDINGS:
      files.add recording.file
      digests.add recording.digest
    for i in 1..files.high: check files[i-1] < files[i]
    check digests.deduplicate.len == RECORDINGS.len


  test "Each recording says what lojban can spell":
    for recording in RECORDINGS:
      checkpoint recording.file
      check recording.text.len > 0
      check recording.text.allCharsInSet(LETTERS_TEXT)
      check recording.digest.len == 64


  test "Address names day of copy, and escapes marks in name":
    let recording = Recording(file: "Jbo-coi,co'o.ogg", day: "2011-12-26", origin: Phrases)
    check recording.address == "https://archive.org/download/wikimediacommons-201112/" &
        "2011-12-26.zip/2011%2F12%2F26%2FJbo-coi%2Cco%27o.ogg"
    check recording.addressSource ==
        "https://commons.wikimedia.org/wiki/File:Jbo-coi%2Cco%27o.ogg"


  test "Texts give one line for each recording, and where text ends before its recording does":
    let lines = RECORDINGS.spellTexts.splitLines
    check lines.len == RECORDINGS.len + 2  # First line names columns, and last one ends file.
    for i, recording in RECORDINGS:
      let end_text = if recording.file == FILES_KRAUSE[1]: "42300" else: ""
      check lines[i+1].split('\t') == @[recording.file, recording.text, end_text]


  test "Credits name speaker, author, source and licence of each recording":
    let parts = RECORDINGS.spellCredits.split("\n## ")
    check parts.len == RECORDINGS.len + 1  # First part opens file.
    for i, recording in RECORDINGS:
      let part = parts[i+1]
      checkpoint recording.file
      check part.startsWith("`" & recording.file & "`")
      check "- Source: " & recording.addressSource & "\n" in part
      check "- Copy: " & recording.address & "\n" in part
      let (speaker, version) =
        if recording.file in FILES_KRAUSE: ("Nat Krause", "2.5") else: ("Lukys", "3.0")
      check "- Speaker: " & speaker & "\n" in part
      check "- Licence: CC BY-SA " & version & ", https://creativecommons.org/licenses/by-sa/" &
          version & "/\n" in part
      check ("Dániel Arató" in part) == (recording.file == FILES_KRAUSE[0])
      check ("licenses/by-sa/4.0/" in part) == (recording.file in FILES_KRAUSE)  # Of its text.


  test "Digest is SHA-256 of file, and empty where no file stands":
    writeFile(directory / "abc", "abc")
    check digest(directory / "abc") == DIGEST_ABC
    check digest(directory / "missing") == ""


  test "Fetcher keeps wanted bytes alone":
    let (source, path) = (directory / "abc", directory / "fetched")
    writeFile(source, "abc")
    check fetch("file://" & source, DIGEST_ABC, path)
    check path.readFile == "abc"
    writeFile(source, "other")
    writeFile(path, "stale")
    check not fetch("file://" & source, DIGEST_ABC, path)
    check not fetch("file://" & directory / "missing", DIGEST_ABC, path)
    check directory.walkDir.toSeq.mapIt(it.path) == @[source]


  test "Fetcher asks for no file that stands already, and replaces one of other bytes":
    let (source, path) = (directory / "abc", directory / "fetched")
    writeFile(path, "abc")
    check fetch("file://" & source, DIGEST_ABC, path)
    writeFile(path, "stale")
    writeFile(source, "abc")
    check fetch("file://" & source, DIGEST_ABC, path)
    check path.readFile == "abc"


  test "Archive is same bytes, whatever order, time and rights its files have":
    var archives: seq[string]
    for run, order in [@[0, 1, 2, 3], @[3, 1, 0, 2]]:
      let folder = directory / $run / "recordings"
      createDir(folder)
      for i in order:
        writeFile(folder / FILES[i][0], FILES[i][1])
        setLastModificationTime(folder / FILES[i][0], fromUnix(1_000_000_000 + 1_000 * run))
        setFilePermissions(folder / FILES[i][0], if run == 0: {fpUserRead} else: {fpUserRead,
          fpUserWrite, fpUserExec, fpOthersRead})
      check folder.packFiles(directory / $run & ".tar")
      archives.add readFile(directory / $run & ".tar")
    let is_same = archives[0] == archives[1]  # Bound first, so failure prints no bytes.
    check is_same
    check digest(directory / "0.tar") == DIGEST_FILES


  test "Archive is same bytes, whatever options of `tar` machine sets":
    let folder = directory / "recordings"
    createDir(folder)
    for (name, content) in FILES: writeFile(folder / name, content)
    putEnv("TAR_OPTIONS", "--blocking-factor=40 --format=gnu")
    defer: delEnv("TAR_OPTIONS")
    check folder.packFiles(directory / "a.tar")
    check digest(directory / "a.tar") == DIGEST_FILES


  test "Archive lists its files in order of name, and says no owner":
    let folder = directory / "recordings"
    createDir(folder)
    for (name, content) in FILES: writeFile(folder / name, content)
    check folder.packFiles(directory / "a.tar")
    let (output, code) = execCmdEx(quoteShellCommand(["tar", "-tf", directory / "a.tar"]))
    check code == 0
    check output.splitLines ==
      @["recordings/A.ogg", "recordings/a'b,c.ogg", "recordings/b.ogg", "recordings/texts.tsv", ""]
    # Listing gives number of owner where archive holds no name of one.
    #   Root packs as 0 by itself, so only other user, as runner is, tests that number.
    let listing = execCmdEx(quoteShellCommand(["tar", "-tvf", directory / "a.tar"])).output
    for line in listing.strip.splitLines: check line.startsWith("-rw-r--r-- 0/0 ")


  test "Archive gives back each file, in folder of its name":
    let (folder, unpacked) = (directory / "recordings", directory / "unpacked")
    createDir(folder)
    createDir(unpacked)
    for (name, content) in FILES: writeFile(folder / name, content)
    check folder.packFiles(directory / "a.tar")
    check execCmd(quoteShellCommand(["tar", "-xf", directory / "a.tar", "-C", unpacked])) == 0
    for (name, content) in FILES: check readFile(unpacked / "recordings" / name) == content
    check walkDirRec(unpacked).toSeq.len == FILES.len


  test "Folder that is missing gives no archive":
    check not packFiles(directory / "missing", directory / "a.tar")
