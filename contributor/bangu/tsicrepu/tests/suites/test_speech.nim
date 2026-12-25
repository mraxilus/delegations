## Hold that prepared speech never goes stale, and that stopped run of `teach` leaves nothing over.
##   No law here fetches anything: files that would be fetched stand already.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[hashes, os, random, sequtils, strutils, tempfiles, unittest]

import ../../app/teaching/sentences
import ../../tools/speech {.all.}


const  #  Fix sentences that stand for each prepared one.
  SENTENCES_SEED = 50  ## Count first sentences of seed that law reads.
  HASH_SENTENCES = -6763137393034287488
    ## Fix their hash; where it moves, raise `VERSION_SPEECH` with it.



suite "Internal: Speech":
  setup:
    let
      directory = createTempDir("tsicrepu", "")
      previous = getCurrentDir()
    setCurrentDir(directory)  # Verb keeps its files under folder where it runs.

  teardown:
    setCurrentDir(previous)
    removeDir(directory)


  test "Sentences and their sounds are those of version that names prepared speech":
    var state = initRand(1)
    let utterances = newSeqWith(SENTENCES_SEED, state.utter)
    check utterances.mapIt((it.text, it.symbols, it.sounds)).hash == HASH_SENTENCES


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


  test "Library that is ready leaves none of its packages, and no older library":
    let
      folder = DIRECTORY_SPEECH / ("libtorch-" & PACKAGES_LIBRARY.hash.toHex)
      older = DIRECTORY_SPEECH / "libtorch-0"
      leftovers = [DIRECTORY_SPEECH / "packages", older, older & ".part"]
    for path in folder & leftovers.toSeq: createDir(path)
    writeFile(leftovers[0] / "libtorch.conda", "")
    check findLibrary() == absolutePath(folder)
    check folder.dirExists
    for path in leftovers: check not path.dirExists


  test "No package holds oneMKL, or is of build that needs it":
    for (name, _) in PACKAGES_LIBRARY: check "mkl" notin name.split({'-', '_'})


  test "Course without folder for its file is refused before anything is fetched":
    check teach(@["library", "model", "symbols"], "1", directory / "missing" / "taught.onnx") == 1
    check not DIRECTORY_SPEECH.dirExists
