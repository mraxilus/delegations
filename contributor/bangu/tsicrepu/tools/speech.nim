## Fetch open speech and voices that teach, prepare them, and run `teach` or `stress`.
##
##   |----------------|------------------------------------------|------------|
##   | Origin         | What it gives                            | Licence    |
##   |----------------|------------------------------------------|------------|
##   | FLEURS         | people who read sentences, by language   | CC BY 4.0  |
##   | Kokoro 82M     | model that says symbols, and its voices  | Apache 2.0 |
##   | LibTorch       | slopes of loss by each weight            | BSD 3      |
##   | OpenBLAS, etc. | 13 packages that LibTorch loads          | all open   |
##   |----------------|------------------------------------------|------------|
##
##   Each file of FLEURS and Kokoro has address at one commit, and digest that refuses other bytes.
##   FLEURS holds 102 languages, and part that its authors call `dev` is small and serves.
##     Languages here are those whose sounds stand near those of lojban, or far from each other.
##     One language and five voices are held back, so course can say how well it goes.
##   Prepared speech stays under `build/`, in folder that digest of model and version here name.
##     So second course starts at once, and other model never learns from old chances.
##   LibTorch comes from conda-forge, since archive of PyTorch holds oneMKL, which is closed.
##     Store of repository serves its packages, and holds digest of each.
##     Cost: 14 packages in place of one, and course that takes 14% longer (`PROVENANCE.md`).
##   Cost: first run fetches 3.6 GB, one archive at time, and keeps 2.5 GB.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[hashes, os, osproc, sequtils, strutils]

import ./[parts, recordings]


const  #  Fix origins of speech and voices with digest of each file, and packages of library.
  FLEURS = "https://huggingface.co/datasets/google/fleurs/resolve/" &
      "70bb2e84b976b7e960aa89f1c648e09c59f894dd/data/"
    ## Locate FLEURS at one commit.
  KOKORO = "https://huggingface.co/onnx-community/Kokoro-82M-v1.0-ONNX/resolve/" &
      "1939ad2a8e416c0acfeecc08a694d14ef25f2231/"
    ## Locate Kokoro at one commit.
  DIGEST_KOKORO = "8fbea51ea711f2af382e88c833d9e288c6dc82ce5e98421ea61c058ce21a34cb"
    ## Give SHA-256 of its model in full precision.
  PACKAGES_LIBRARY* = [
    "libabseil-20260817.0-cxx17_hbb87c76_2.conda",
    "libblas-3.11.0-12_h4a7cf45_openblas.conda",
    "libcblas-3.11.0-12_h0358290_openblas.conda",
    "libgcc-16.2.0-ha9f2e26_8.conda",
    "libgfortran5-16.2.0-h6b99dfc_8.conda",
    "liblapack-3.11.0-12_h47877c9_openblas.conda",
    "libopenblas-0.3.34-openmp_h156ec52_2.conda",
    "libprotobuf-7.35.1-h8a00109_4.conda",
    "libstdcxx-16.2.0-h934c35e_8.conda",
    "libtorch-2.15.0-cpu_generic_hb08e346_4.conda",
    "libzlib-1.3.2-hc0fcb76_4.conda",
    "llvm-openmp-23.1.7-h7148c6a_0.conda",
    "_openmp_mutex-4.5-8_kmp_llvm.conda",
    "sleef-3.9.0-h8b5b50b_1.conda",
  ]
    ## List packages of LibTorch for processors alone, and of what it loads, as store names them.
    ##   Each package states open licence, which `PROVENANCE.md` gives.
    ##   Trap: LibTorch and BLAS also come as `mkl`, whose own licence is open.
    ##     Each of those needs oneMKL, which is closed.
  LANGUAGES* = [
    ("bg_bg", "6a03dc3d5a4dd8f2dcb24716438aea8094779d7966a0a7fc5fcfd2c380435665"),
    ("cs_cz", "a4befac721e3decca3e3a882dbf2e6731c49a73a2052de5926dd04865754d7b5"),
    ("de_de", "72cac13bbddbddf674d8102a9e7b90a3b1db5d777ed92e88eccc5ae69cb8fc9d"),
    ("el_gr", "a927aca3d5ab5694b219433a1d12fd3bcd02da577783c6624c99012ddbf5c1cf"),
    ("en_us", "2658fda72f199e12676ecac9415094667a4e14e149b146e568ea00b2a2f0954c"),
    ("es_419", "94f0f3d9fd89c0496385bf0991f2565410cc489a73dd18cafa0ee0177dc5c815"),
    ("fi_fi", "5298b34ee240b7d33e0d473062b75be6eee2804d84616593cea6348c25dfb544"),
    ("hr_hr", "76ab5cc70cd945b8464bd32e607d1b7c6afafc8b68b3bd47c82d6a120f90cf10"),
    ("id_id", "74e5f1c8676a321dc4c34944b171846d40923dabe765a767d8dbc2f56cac3142"),
    ("it_it", "9ebd7a079958e9980b3f2d91766a968fbc4d60c615a775b064acfe5bd2bc4472"),
    ("ka_ge", "60380992bc06ced7181d350425e9a578d8de91ef807242e7cec0f8bccbcdb61f"),
    ("pl_pl", "f14102f21a1be72af158f5cd1165ebf5fc750e0bbb0e01844e35b21b2571832b"),
    ("ro_ro", "21c1f9c017f545b8fbcc895c914ffe795709511c8586c01f453aae791b8dffff"),
    ("sr_rs", "dbeaf9ad5c6684446eb567aca884b5f915ee54296810c2db53ad21e941cba5a9"),
    ("sw_ke", "f597ddb14c91fb7750a5a27b69b10949203c74f69944cf262339fde4793830e7"),
  ]
    ## List languages that teach, each with SHA-256 of its archive.
  LANGUAGE_HELD* = ("sl_si", "5a8a3800829a9668cb31ddedb9cb44cc935cec1e7155515ad21a6817adeeb431")
    ## Name language that course never learns from.
  VOICES* = [
    ("af_alloy", "c4a6b876047fd7fb472edf4ebd63cfac7c3b958a7cae7c106e8f038ca6308c45"),
    ("af_aoede", "4a004c33430762e2461eedb2013fad808ef4ab3121f5300f554476caf58d8361"),
    ("af_bella", "f69d836209b78eb8c66e75e3cda491e26ea838a3674257e9d4e5703cbaf55c8b"),
    ("af_heart", "d583ccff3cdca2f7fae535cb998ac07e9fcb90f09737b9a41fa2734ec44a8f0b"),
    ("af_jessica", "a240a5e3c15b43563d6e923bdca8ef5613a23471d9b77653694012435df23bd8"),
    ("af_kore", "9be5221b6a941c04b561959b8ff0b06e809444dcc4ab7e75a7b23606f691819e"),
    ("af_nova", "18778272caa0d0eebaea251c35fd635f038434f9eee5e691d02a174bd328414f"),
    ("af_river", "00a2bcf82b1d86e8f19902ede58c65ccf6c0e43b44b7d74fad54e5d8933c9c30"),
    ("af_sarah", "4409fbc125afabacc615d94db5398d847006a737b0247d6892b7a9a0007a2f0a"),
    ("af_sky", "4435255c9744f3f31659e0d714ab7689bf65d9e77ec1cce060f083912614f0b9"),
    ("am_adam", "162b035ed91cfc48b6046982184c645f72edcdd1b82843347f605d7bf7b15716"),
    ("am_echo", "3968b92c3c4cd1c4416dbded36c13eaa388a90d5788d02a13e4d781f5f8cf3c3"),
    ("am_eric", "e8b5be17edd1e3636901ce7598baafe2dc8dd8ff707a0c23bf9e461add7e2832"),
    ("am_fenrir", "c27989f741f7ee34d273a39d8a595cc0837d35f5ced9a29b7cc162614616df43"),
    ("am_liam", "52403be32fd047c6a44517cb0bcd6b134f2a18baa73e70ef41651e0eab921ade"),
    ("am_onyx", "da5d135b424164916d75a68ffb4c2abce3d7d5ccc82dd1ee6cf447ce286145e6"),
    ("am_puck", "fcf73c989033e9233e0b98713eca600c8c74dcc1614b37009d5450ff4a2274a0"),
    ("am_santa", "61150cf726ab6c5ed7a99f90a304f91f5a72c00c592e89ec94e5df11c319227a"),
    ("bf_alice", "08afa6ba24da61ea5e8efa139e5aadc938d83f0a6da5a900adaf763ac1da5573"),
    ("bf_isabella", "3754352c4aaa46d17f27654ab7518d65b62ad6163a0f55a5f4330c2da2c4e94f"),
    ("bf_lily", "5e0ee32ebe64a467124976b14e69590746f1c4ce41a12b587a50c862edfea335"),
    ("bm_daniel", "6b3194bbceffb746733cbc22c8f593dd44e401a71d53895a2dca891bc595a1e8"),
    ("bm_fable", "f889083196807b4adb15e9204252165f503b8d33d3982e681c52443c49d798f1"),
    ("bm_george", "c4b235a4c1f2cd3b939fed08b899ce9385638b763f7b73a59616c4fc9bd6c9bc"),
    ("bm_lewis", "b8f671cef828c30e66fdf0b0756a76bba58f6bb3398cbbf27058642acbcedb97"),
    ("ef_dora", "f66ec66bd295acb18372e37008533a9a3228483ccd294e7538d5d9294ac9a532"),
    ("em_alex", "27809e9eafdcbcfff90a3016c697568676531de2a2c39cee29c96c7bd6b83e95"),
    ("em_santa", "ad43b774e1ca24d05c6161297d8aeb770ac3d29bb95daf516727af5f7d543683"),
    ("ff_siwis", "a35f5675ad08948e326ae75fd0ea16ba5d0042e4f76b5f3d1df77d0a48c54861"),
    ("hf_beta", "cd83ae0bb9b2e4e4fb92b4973bd8d1822ca0036d3c498bf4fc89aa8e33917cc7"),
    ("hm_omega", "b02d9222d9ed00ce26b302173a862c2c93f96cc40b5c422b8d14910b9ff34137"),
    ("hm_psi", "644daf88ba8aeb7bd08950bbdcd4453bb280864e49dc4df93fabc6be32e03f37"),
    ("im_nicola", "bc578e510d52a96d6940d46f12e96d7b3df00905dbea075113226d100e6e1ab0"),
    ("jf_alpha", "56b479360aad9f367aeb8cef908f9201cf48b4555e488c5f4590c9dfcd978bb6"),
    ("jf_gongitsune", "0f1181f3772d27b7c12aaf4bcd71e31b186c4146e330d074a3dc64ee392af396"),
    ("jf_nezumi", "13cb71eebb0b48739d444558322aa35a8c9a489b80e1e631f14d2e6aea93026b"),
    ("jf_tebukuro", "29c6c0561b4288d59639677bebe7533c919743d5ea68d0d2ae992644beea6696"),
    ("jm_kumo", "09e959d239724c734d65661f06f14cdabcddfd476bfaaad905a937099ae9e64f"),
    ("pf_dora", "3da7b5b2d91847ebf5646f57631af6ececae3c29a89cd300f06edf9aa6cfe9ee"),
    ("pm_alex", "0175c753f59c54e7fd5a995bedef0c5ff2fb67e0043dd3dcb2ae74ec2acbeb2a"),
    ("pm_santa", "8b012db3185778afe2e45a62cbad69db73021774fe68dda634bcc748a982eede"),
    ("zf_xiaobei", "5dde6e1c9c4f12c8b327bc29c0cee361a23b52b952c04636858ba637ec66e640"),
    ("zf_xiaoni", "08892b62a39af0a615cd0581238db7e19e44c578e8fa0bfd0e586e93327d9cba"),
    ("zf_xiaoxiao", "03adb5d5e3ddd88b047954e974e651cb0a4b524c985057e5d872e962c7be1169"),
    ("zf_xiaoyi", "bc1555c5c486099196ac254bae5e0bb543c121952a3092f50b7d8724f1bc36b3"),
    ("zm_yunjian", "de48a00bdbf3649f07162269a2b6e0513604389bfac8a2e6c75cb34b323ad6fa"),
    ("zm_yunxia", "6b2b8fc15b3df19a368daebe5c581c7fabf433ee5b8a17ffd6b3d723cff8936d"),
    ("zm_yunyang", "261e2c89470534dbbcb8fd98b8fdc495ec94063d9bb6c8277f7be43cccba3f42"),
  ]
    ## List voices that teach, each with SHA-256 of its style.
    ##   One voice of Kokoro whispers, `af_nicole`, so it stays out.
  VOICES_HELD* = [
    ("am_michael", "1d1f21dd8da39c30705cd4c75d039d265e9bc4a2a93ed09bc9e1b1225eb95ba1"),
    ("bf_emma", "669fe0647f9dd04fcab92f1439a40eeb4c8b4ab1f82e4996fe3d918ce4a63b73"),
    ("hf_alpha", "040be6a4425411cc01fda5fd06693c76bfa78572632852bc8cda9c99232ffb56"),
    ("if_sara", "409b69248798fcdc2542330c76953d230710f19b057e59cb82fdc3c4cf71265c"),
    ("zm_yunxi", "7243892fb4e560d47014090ddf010f8b8b790f3c6b029ff82b2ac06aa4e27c8b"),
  ]
    ## List voices that course never learns from.
  ROUNDS = 20
    ## Fix files of voices, each with seed of its own.
    ##   Guess: these are 5,200 sentences, and course of 1,200 steps draws 4,800 clips of them.
  SENTENCES = 260  ## Fix sentences of each file.
  SEED_HELD = 800  ## Fix seed of held sentences.
  SENTENCES_HELD = 240  ## Fix held sentences.
  ROUNDS_STRESS = 4  ## Fix files of voices that teach stress, whose seeds follow those of rounds.
  SEED_STRESS_HELD = 900  ## Fix seed of held sentences that test stress.
  VERSION_SPEECH = "1"  ## Name form and content of prepared speech; raise it where either changes.
    ##   Both hang on lists above, on order of `Sound`, and on modules that `app/prepare.nim` reads.
    ##   Suite trips where sentences or their sounds change (`suites/test_speech.nim`).
  VERSION_SPEECH_STRESS = "1"
    ## Name content of voices that teach stress; raise it where it changes.
    ##   Same suite trips where their sentences or stresses change.
  DIRECTORY_SPEECH = "build" / "speech"  ## Name folder of what is fetched and prepared.
  DIRECTORY_SPEAKER* = "build" / "speaker"
    ## Name folder of copies of speaker's readings, which are private (#919D13).
  DIRECTORY_WAVES* = DIRECTORY_SPEAKER / "waves"
    ## Name folder of those that `ffmpeg` made, which only judge needs.
  PATH_PREPARE = "build" / "prepare"  ## Name program that prepares speech.


proc unpackOnce(archive, folder: string; command: seq[string]): bool =
  ## Unpack archive to folder, where it does not stand yet; stopped run leaves no part of it there.
  if folder.dirExists: return true
  let part = folder & ".part"
  removeDir(part)
  createDir(part)
  if execCmd((command & part).quoteShellCommand) != 0: return false
  moveDir(part, folder)
  true


proc unpackLibrary*(packages: seq[string]): string =
  ## Give folder of LibTorch and of what it loads, unpacked from its packages; empty on failure.
  ##   Packages are paths in order of `PACKAGES_LIBRARY`.
  ##   Folder names hash of their digests, so older library never serves in place of pinned one.
  ##     Older one goes, since each takes 0.5 GB.
  ##     Cost: run that still builds against it then fails, while program that runs keeps its files.
  ##   Each package is archive that holds its files in archive of their own.
  let
    folder = DIRECTORY_SPEECH / ("libtorch-" & packages.mapIt(it.digest).hash.toHex)
    part = DIRECTORY_SPEECH / ("part-" & $getCurrentProcessId())  # Two runs share none.
  removeLeft(DIRECTORY_SPEECH, "part-")
  removeDir(part)
  defer: removeDir(part)
  if not folder.dirExists:
    createDir(part)
    for (name, package) in zip(PACKAGES_LIBRARY, packages):
      let files = "pkg-" & name.changeFileExt(".tar.zst")
      for command in [
        @["unzip", "-oq", package, files, "-d", part],
        @["tar", "--zstd", "-xf", part / files, "-C", part],
      ]:
        if execCmd(command.quoteShellCommand) != 0: return
      removeFile(part / files)
    try: moveDir(part, folder)
    except OSError:
      if not folder.dirExists: return  # Else run beside this one was first.

  # Remove each older library, under other name, so stopped removal leaves no half that looks whole.
  for (_, path) in walkDir(DIRECTORY_SPEECH).toSeq:
    if not path.lastPathPart.startsWith("libtorch-") or path == folder: continue
    removeDir(part)
    try: moveDir(path, part)
    except OSError: discard  # Run beside this one took it.
  absolutePath(folder)


proc run(program: openArray[string], file: string): bool =
  ## Run program that writes file, whose path it takes as `$file`, unless file stands already.
  ##   Program writes beside its place, so stopped run leaves no part there.
  if file.fileExists: return true
  createDir(file.parentDir)
  let part = file & ".part"
  if execCmd(program.mapIt(if it == "$file": part else: it).quoteShellCommand) != 0: return false
  moveFile(part, file)
  true


proc preparePeople(recogniser: seq[string]; language: (string, string); file: string): bool =
  ## Prepare recordings of one language, which published model hears whole.
  ##   Archive and its recordings go after, since prepared file holds their samples.
  ##     Stopped run can leave them, so they go too where file is ready.
  let
    (name, digest) = language
    archive = DIRECTORY_SPEECH / (name & ".tar.gz")
    folder = DIRECTORY_SPEECH / name
  if not file.fileExists:
    if not fetch(FLEURS & name & "/audio/dev.tar.gz", digest, archive): return false
    if not unpackOnce(archive, folder, @["tar", "-xzf", archive, "-C"]): return false
    if not run(@[PATH_PREPARE, "people"] & recogniser & @[folder, "$file"], file): return false
  removeDir(folder)
  removeFile(archive)
  true


proc prepareVoices(
  library: string; voices: openArray[(string, string)]; seed, sentences: int; file: string;
  kind = "voices"
): bool =
  ## Say random sentences with voices, and keep what teaches; kind names subcommand of `prepare`.
  if file.fileExists: return true
  let model = DIRECTORY_SPEECH / "kokoro.onnx"
  if not fetch(KOKORO & "onnx/model.onnx", DIGEST_KOKORO, model): return false
  var paths: seq[string]
  for (name, digest) in voices:
    paths.add DIRECTORY_SPEECH / "styles" / (name & ".bin")
    createDir(paths[^1].parentDir)
    if not fetch(KOKORO & "voices/" & name & ".bin", digest, paths[^1]): return false
  run(@[PATH_PREPARE, kind, library, model, $seed, $sentences, "$file"] & paths, file)


proc commandTeaching(program, library: string; arguments: seq[string]): string =
  ## Give command that builds program against LibTorch, whose folder holds its headers, and runs it.
  ##   Two compilers run at once at most, since each one takes 1.5 GB for those headers.
  let
    headers = "-isystem " & library / "include" & " -isystem " &
        library / "include/torch/csrc/api/include"
    links = "-L" & library / "lib" & " -Wl,-rpath," & library / "lib" &
        " -ltorch -ltorch_cpu -lc10"
    command = @["nim", "cpp", "-r", "--hints:off", "-d:release", "--parallelBuild:2",
      "--passC:" & headers, "--passL:" & links, "-o:" & "build" / program.splitFile.name,
      program] & arguments
  command.quoteShellCommand


proc commandNetwork*(recogniser: seq[string]; network, library, file: string): string =
  ## Give command that checks network that learns: its chances, its slopes, and what guards model.
  ##   Network is model as store holds it, and recogniser has same one with its part of stress.
  ##   Check writes models to file, which caller removes.
  commandTeaching("tests/measured/teach_network.nim", library, recogniser & @[network, file])


proc prepareSpeaker(recogniser, waves: seq[string]; folder: string): bool =
  ## Judge readings of speaker, oldest first, and write what teaches; print what does not.
  ##   It runs before other speech is prepared, so speaker hears soon what to read again.
  createDir(folder)
  let command = @[PATH_PREPARE, "speaker"] & recogniser & folder & waves
  execCmd(command.quoteShellCommand) == 0


proc buildPrepare(): bool =
  ## Build program that prepares speech.
  execCmd("nim c --hints:off -d:release -o:" & quoteShell(PATH_PREPARE) & " app/prepare.nim") == 0


proc teachStress*(recogniser: seq[string], file: string): int =
  ## Prepare voices whose stress is known, fit part that tells it, and write that part as text.
  ##   Recogniser gives path of library, of model as store holds it, and of list of its symbols.
  ##   Voices say same sentences for each model, and fit reads each model anew.
  let folder = DIRECTORY_SPEECH / ("stress-" & VERSION_SPEECH_STRESS)
  createDir(folder)
  for (opening, ending) in [("open-", ".onnx"), ("part-", ""), ("part-", ".txtpb")]:
    removeLeft(folder, opening, ending)
  if not buildPrepare(): return 1
  for seed in ROUNDS + 1 .. ROUNDS + ROUNDS_STRESS:
    if not prepareVoices(recogniser[0], VOICES, seed, SENTENCES,
      folder / "taught" / ($seed & ".binpb"), "stress"): return 1
  if not prepareVoices(recogniser[0], VOICES_HELD, SEED_STRESS_HELD, SENTENCES_HELD,
    folder / "held.binpb", "stress"): return 1
  let part = folder / ("part-" & $getCurrentProcessId())
  defer: removeFile(part)
  result = execCmd("nim r --hints:off -d:release app/stress.nim " &
      (recogniser & @[folder, part]).quoteShellCommand)
  if result == 0 and not part.writePart(file): result = 1


proc teach*(
  teacher, learner: seq[string]; published, network, library, steps, file: string;
  waves: seq[string] = @[]
): int =
  ## Prepare speech where it is not ready, run course, and give exit code of what failed.
  ##   Teacher and learner each give path of library, of model that hears, and of its symbols.
  ##     Published and network are same two models as store holds them, with no part of stress.
  ##     Chances of teacher over whole recording teach, so prepared speech stands in its folder.
  ##     Network of learner learns, and file gets it.
  ##       It judges readings of speaker too, so it should never have learned from them.
  ##   Library is folder that `unpackLibrary` gives.
  ##   Waves are readings of passage by speaker whom model should serve, oldest first.
  if not file.absolutePath.parentDir.dirExists:  # Course writes only once speech is ready.
    stderr.writeLine "Folder of taught model should exist; got `", file.parentDir, "`."
    return 1
  createDir(DIRECTORY_SPEECH)
  let
    folder = DIRECTORY_SPEECH / (published.digest & "-" & VERSION_SPEECH)
    folder_speaker = DIRECTORY_SPEAKER / "phrases"
  if not buildPrepare(): return 1
  if waves.len > 0 and not prepareSpeaker(learner, waves, folder_speaker): return 1
  removeDir(DIRECTORY_WAVES)  # Course takes hours, and needs phrases alone.
  for language in LANGUAGES:
    if not preparePeople(teacher, language, folder / "people" / (language[0] & ".binpb")):
      return 1
  if not preparePeople(teacher, LANGUAGE_HELD, folder / "held" / "people.binpb"): return 1
  for seed in 1..ROUNDS:
    if not prepareVoices(
      teacher[0], VOICES, seed, SENTENCES, folder / "voices" / ($seed & ".binpb")
    ): return 1
  if not prepareVoices(
    teacher[0], VOICES_HELD, SEED_HELD, SENTENCES_HELD, folder / "held" / "voices.binpb"
  ): return 1

  # Check network that learns, then run course; false slopes would waste its two hours.
  let trial = DIRECTORY_SPEECH / "trial.onnx"
  defer: removeFile(trial)
  result = execCmd(learner.commandNetwork(network, library, trial))
  if result == 0:
    result = execCmd(commandTeaching(
      "app/teach.nim", library, @[network, learner[2], folder, steps, file] &
        (if waves.len > 0: @[folder_speaker] else: @[])))
