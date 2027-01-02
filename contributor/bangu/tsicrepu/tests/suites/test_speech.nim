## Hold that prepared speech never goes stale, and that stopped run of `teach` leaves nothing over.
##   No law here fetches anything: files that would be fetched stand already.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[hashes, os, random, sequtils, strutils, tempfiles, unittest]

import ../../app/teaching/sentences
import ../../tools/speech {.all.}
from ../../tools/recordings import digest


const  #  Fix sentences that stand for each prepared one.
  SENTENCES_SEED = 50  ## Count first sentences of seed that law reads.
  HASH_SENTENCES = -6763137393034287488
    ## Fix their hash; where it moves, raise `VERSION_SPEECH` with it.
  HASH_SENTENCES_STRESS = -786166652889325707
    ## Fix hash of those that teach stress; where it moves, raise `VERSION_SPEECH_STRESS` with it.



suite "Internal: Speech":
  setup:
    let
      directory = createTempDir("tsicrepu", "")
      previous = getCurrentDir()
    setCurrentDir(directory)  # Subcommand keeps its files under folder where it runs.

  teardown:
    setCurrentDir(previous)
    removeDir(directory)


  test "Sentences and their sounds are those of version that names prepared speech":
    var state = initRand(1)
    let utterances = newSeqWith(SENTENCES_SEED, state.utter)
    check utterances.mapIt((it.text, it.symbols, it.sounds)).hash == HASH_SENTENCES


  test "Sentences that teach stress, and their stresses, are those of version that names them":
    var state = initRand(1)
    let utterances = newSeqWith(SENTENCES_SEED, state.utter(CHANCE_MOVED))
    check utterances.mapIt((it.symbols, it.sounds, it.stresses)).hash == HASH_SENTENCES_STRESS


  test "Language that is ready leaves neither archive nor its recordings":
    let
      file = directory / "people" / "xx.binpb"
      (archive, folder) = (DIRECTORY_SPEECH / "xx.tar.gz", DIRECTORY_SPEECH / "xx")
    for path in [file.parentDir, folder]: createDir(path)
    for path in [file, archive, folder / "a.wav"]: writeFile(path, "")
    check preparePeople(@[], ("xx", ""), file)
    check file.fileExists
    check not archive.fileExists
    check not folder.dirExists


  test "Library that is ready is not unpacked again, and no older one stays":
    var packages: seq[string]
    for name in PACKAGES_LIBRARY:
      packages.add directory / name
      writeFile(packages[^1], name)
    let
      folder = DIRECTORY_SPEECH / ("libtorch-" & packages.mapIt(it.digest).hash.toHex)
      older = DIRECTORY_SPEECH / "libtorch-0"
    for path in [folder, older, older & ".part"]: createDir(path)
    check packages.unpackLibrary == absolutePath(folder)
    check folder.dirExists
    for path in [older, older & ".part"]: check not path.dirExists


  test "Package that holds no files gives no library, and leaves nothing":
    var packages: seq[string]
    for name in PACKAGES_LIBRARY:
      packages.add directory / name
      writeFile(packages[^1], "")
    check packages.unpackLibrary == ""
    check walkDir(DIRECTORY_SPEECH).toSeq.len == 0


  test "No package holds oneMKL, or is of build that needs it":
    for name in PACKAGES_LIBRARY: check "mkl" notin name.changeFileExt("").split({'-', '_'})


  test "Subcommand that teaches stress starts from nothing, and removes what stopped run left":
    # Program that prepares voices does not build here, so subcommand stops before it fetches any.
    let
      recogniser = @["library", "model", "symbols"]
      folder = DIRECTORY_SPEECH / ("stress-" & VERSION_SPEECH_STRESS)
    check teachStress(recogniser, directory / "stress.txtpb") == 1
    check folder.dirExists
    let left = ["open-0.onnx", "part-0", "part-0.txtpb"].mapIt(folder / it)  # No process has 0.
    for path in left: writeFile(path, "")
    check teachStress(recogniser, directory / "stress.txtpb") == 1
    for path in left: check not path.fileExists


  test "Course without folder for its file is refused before anything is fetched":
    let recogniser = @["library", "model", "symbols"]
    check teach(recogniser, recogniser, "model", "model", "slopes", "1",
      directory / "missing" / "taught.onnx") == 1
    check not DIRECTORY_SPEECH.dirExists
