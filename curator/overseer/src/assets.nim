## Hold one declaration of every file fetched at build time, and fetch it into shared store.
##   CONTRIBUTOR.md names class already: font face, image or any other binary, never committed.
##     Each is recorded with origin, version, licence and checksum.
##   Store is that class kept once rather than once per project.
##   Two shapes of row, each table of its own. Font face row is file, address prefix, digest,
##       and codepoints file maps (`ASSETS`).
##     Archive row is file, whole address and digest (`ARCHIVES`).
##       It maps no codepoints, and its project unpacks it under `build/`.
##       Its name carries version, since each release keeps one upstream file name.
##       Model takes this row too, since project reads it as it stands.
##         Its name carries checkpoint, or version of its release.
##     First three columns are what any such file needs.
##     Asset wanting field neither row holds, as variant set, makes third shape.
##       Said here so next reader does not assume either shape answers it.
##   Archive is tool, library or recordings.
##     Headless shell of Chrome for Testing that `drive` of ricyso'o runs is one (repository
##         issue 864), and ONNX Runtime that runs model of tsicrepu is other (issue 1581).
##       Its build for page is one file of WebAssembly, which project reads as it stands (#1801).
##     Recordings that tsicrepu hears are third, and release of this repository serves them (#1588).
##       Such release serves model that tsicrepu taught too (#919).
##     LibTorch that teaches model of tsicrepu is fourth, as packages of conda-forge (#1704).
##     Compiler of Kotlin and library of Android are fifth, for app of dance_ontology (#2112).
##     Its trust is store's: digest pinned here, bytes checked on fetch.
##     Nim tarball differs, since its digest comes from upstream at fetch time (below).
##
##   Codepoints are data because coverage check (`coverage.nim`, Article X.8) reads no bytes:
##     Static pass fetches nothing, so it stays cheap next to jobs that compile and test.
##     Store lies outside checkout.
##     `test_assets.nim` holds each row to `cmap` of its file's bytes.
##       So new digest with old ranges fails, printing ranges read for row to take.
##   Ranges are spelled as `fc-query --format='%{charset}'` prints them: hex bounds joined by
##       `-`, space apart.
##     So fontconfig reads same text off same bytes, as check independent of suite's reader.
##       Measured on every file of store, fontconfig 2.15.0, 2026-10-04.
##     Control characters below `20` are left out, since none draws, and fontconfig leaves them
##     out too. Font faces mapping one set share one constant; font face whose bytes move splits
##     from it.
##
##   Reason it exists at all: Article X.8 gives three families to every presentation target.
##     So second target repeats first target's pins.
##     Two pins of one file, each in its own `tools/build.nim`, are copy no real constraint forces
##         (Article II.9).
##     Nothing tells such copy apart from two different files.
##
##   Digest is curator's, choice is project's.
##     Store says what bytes `NotoSans-Regular.ttf` is.
##     It never says which files target wants, and targets differ.
##       One draws maths and symbols, other draws italic serif.
##     So per-project autonomy CONTRIBUTOR.md argues for is untouched.
##       What stops being written twice is only what was already identical.
##   This is repository's first shared build input. Binary of `buf` (`bufbuild.nim`) is second,
##       for same reason: one pin serves every schema.
##     Compilers are pinned per project in nimble files, Atlas checkouts per project, npm per
##         project.
##       Each is deliberate.
##     Bytes of file are not toolchain: they are same bytes whoever fetches.
##
##   Store is `$KOCH_ASSETS_DIR`, else `~/.cache/koch/assets`: repository's own, so koch's.
##     Compiler cache `~/.cache/knoller/nim` is knoller's, which koch uses too.
##     Both stay outside checkout for one reason, since audit reads untracked files.
##     Store is keyed by what pins it, so entry cannot serve bytes pin would not have fetched.
##   Keyed by digest rather than by name.
##     Two projects asking for one asset share one file by construction.
##     Changed pin is different path rather than stale one.
##     Same property `check.yml` gets from keying cache on file holding digests, one layer down.
##   Fetched file is checked before it is kept, and kept by moving into place.
##     So half-written download is never mistaken for verified one.
##     `fetchRelease` uses same shape.
##   Fetch that fails writes one line to log, stdout unless caller names other (`lineFailure`).
##     Line names file, address and why bytes did not land.
##     Why is cause curl printed, its lines joined (`causeCurl`), or digest bytes carry.
##     So run log names cause.
##   Rejected: retry of fetch (CONTRIBUTOR.md, Tests are paramount).
##     It answers variance of check with retry.
##     Suite waits on bytes digests pin instead.
##       `test` job of `curator/overseer` restores store under key of its own (`check.yml`).
##       Fetch takes only what entry lacks.
##
##   Cost: `sha256sum` and `curl` are shelled out to; `koch list-packages` declares both.
##     Digest is read by `digest` of knoller, not copied here.
##     So one reader serves both fetches, and store imports knoller for it.
##   Nim tarball is not here, deliberately.
##     Its digest comes from upstream sidecar at fetch time rather than from table here.
##     It is stored unpacked by pin, because rest of koch resolves toolchains by pin.
##     Different trust and different key, so knoller's `compilers.nim` keeps it.
##       This module does not pretend one shape serves both.
##   Cost: store grows and nothing prunes it.
##     Font face is under 1 MB, archive or model up to 132 MB, and compiler 140 MB to 2.4 GB.
##     So each pin of browser or model that repository ever held stays, and outweighs font faces.
##   Cost: upstream that moves bytes under one address fails every project at once rather
##     than one. That is same failure one digest exists to make loud, and it is louder shared.

{.experimental: "strictFuncs".}

import std/[os, osproc, sequtils, strutils]
import ../../knoller/src/knoller
import ./findings


const  #  Locate store and hosts, and list each asset with codepoints that it maps.
  KEY_ASSETS* = "KOCH_ASSETS_DIR"  ## Name environment variable overriding where assets are stored.
  DIRECTORY_ASSETS* = ".cache/koch/assets"
    ## Name default store, under home and outside checkout, in koch's own directory.
  FONTSOURCE = "https://cdn.jsdelivr.net/npm/"
    ## Locate host serving `woff2` subsets packaged by `@fontsource`.
  NOTOFONTS = "https://cdn.jsdelivr.net/gh/notofonts/notofonts.github.io"
    ## Locate Noto project's own release repository, serving whole TrueType font faces.
  COMMIT_MONO = "https://cdn.jsdelivr.net/gh/eigilnikolajsen/commit-mono"
    ## Locate Commit Mono's own repository: font is nobody's Noto, so its TrueType comes from there.
  ZBALERMORNA =
    "https://cdn.jsdelivr.net/gh/jackhumbert/" &
    "zbalermorna@920b28d798ae1c06885c674bbf02b08ffed12b2f/fonts/"
    ## Locate fonts of zbalermorna at one commit, since their repository tags none of them.
  CHROME_FOR_TESTING = "https://storage.googleapis.com/chrome-for-testing-public/"
    ## Locate Google's bucket of Chrome for Testing, each release under folder its version names.
  ONNX_RUNTIME = "https://github.com/microsoft/onnxruntime/releases/download/"
    ## Locate releases of ONNX Runtime, each under its tag.
  KOTLIN = "https://github.com/JetBrains/kotlin/releases/download/"
    ## Locate releases of Kotlin, each under its tag.
  ANDROID = "https://dl.google.com/android/repository/"
    ## Locate Google's packages of Android, each under name that holds its version and revision.
  CONDA_FORGE = "https://anaconda.org/conda-forge/"
    ## Locate packages of conda-forge, each release under folders of its name and its version.
  RELEASES = "https://github.com/mraxilus/delegations/releases/download/"
    ## Locate releases of this repository, each under its tag.
  ZIPA_SMALL =
    "https://huggingface.co/anyspeech/zipa-small-crctc-500k/resolve/" &
    "dfe87c97662606fa6db90ad06f627d4363314744/"
    ## Locate files of small ZIPA model at one commit.
  RANGES_COMMIT_MONO =
    "20-7e a0-17f 192 1fa-1ff 218-21b 237 2c6-2c7 2c9 2d8-2dd 300-301 308 30a 326 384-386 " &
    "388-38a 38c 38e-3a1 3a3-3ce 3d5 1e80-1e85 1ef2-1ef3 2010-201e 2020-2022 2026 2030 2032-2033 " &
    "2039-203a 203c 203e 2044 204a 2070 2074-208e 20a3-20a4 20a7 20ac 2105 2113 2116-2117 2122 " &
    "2126 212e 2153-215f 218a-218b 2190-2195 21a8 21b9 21d2 21de-21df 21e4-21e5 21e7-21e8 21ea " &
    "2200 2202-220f 2211-2212 2215 2217 2219-221a 221e-221f 2227-222b 2234-2237 2241-224b " &
    "2260-2262 2264-2265 2282-228b 22b8 22c5 22ee-22ef 22f1 2302 2318 2320-2321 2324-2326 2328 " &
    "232b 2387 238b 239b-23ad 23ce 23fb-23fe 2400-2426 2500-252c 252e-25af 25b2 25b6 25bc 25c0 " &
    "25c4 25c6-25c7 25c9-25cb 25ce-25d3 25d5-25d7 25d9-25e5 25e7-25eb 25ef-25f7 2605 2713-2715 " &
    "2717 279c 27e6-27e7 2800-28ff 2919-291c 2987-2988 2b58 e0a0-e0a2 e0b0-e0b3 ee00-ee09 f8ff " &
    "feff fffd"
    ## List codepoints of Commit Mono: both `woff2` subsets and OpenType file of store map one set.
  RANGES_NOTO_UPRIGHT =
    "20-7e a0-377 37a-37f 384-38a 38c 38e-3a1 3a3-3e1 3f0-52f 10fb 1ab0-1ac0 1ac5 1ac7-1ace " &
    "1c80-1c88 1d00-1df9 1dfb-1f15 1f18-1f1d 1f20-1f45 1f48-1f4d 1f50-1f57 1f59 1f5b 1f5d " &
    "1f5f-1f7d 1f80-1fb4 1fb6-1fc4 1fc6-1fd3 1fd6-1fdb 1fdd-1fef 1ff2-1ff4 1ff6-1ffe 2000-2064 " &
    "2066-2071 2074-208e 2090-209c 20a0-20c0 20f0 2100-215f 2183-2184 2189 2212 25cc 2c60-2c7f " &
    "2de0-2e5d a640-a69f a700-a7ca a7d0-a7d1 a7d3 a7d5-a7d9 a7f2-a7ff a92e ab30-ab6b fb00-fb06 " &
    "fe00 fe20-fe2f feff fffc-fffd 10780-10785 10787-107b0 107b2-107ba 1df00-1df1e"
    ## List codepoints upright Noto Sans and Noto Serif map, at every weight store pins: one set.
  RANGES_NOTO_SERIF_ITALIC =
    "20-7e a0-377 37a-37f 384-38a 38c 38e-3a1 3a3-3e1 3f0-52f 1ab0-1ac0 1ac5 1ac7-1ace 1c80-1c88 " &
    "1d00-1df9 1dfb-1f15 1f18-1f1d 1f20-1f45 1f48-1f4d 1f50-1f57 1f59 1f5b 1f5d 1f5f-1f7d " &
    "1f80-1fb4 1fb6-1fc4 1fc6-1fd3 1fd6-1fdb 1fdd-1fef 1ff2-1ff4 1ff6-1ffe 2000-2064 2066-2071 " &
    "2074-208e 2090-209c 20a0-20bf 20f0 2100-215f 2184 2189 2212 25cc 2c60-2c7f 2de0-2e5d " &
    "a640-a69f a700-a7ca a7d0-a7d1 a7d3 a7d5-a7d9 a7f2-a7ff a92e ab30-ab6b fb00-fb06 fe00 " &
    "fe20-fe2f feff fffc-fffd 10780-10785 10787-107b0 107b2-107ba 11ab0-11ab1 1df00-1df1e"
    ## List codepoints Noto Serif Italic maps, which is set of its own.
    ##   Upright set without `10fb`, `20c0` and `2183`, and with `11ab0-11ab1`.
  RANGES_NOTO_SANS_MATH =
    "20-7e a0 a7 ac b1 d7 f7 123 131 237 2d4-2d5 300-30c 311-312 323 326-327 32c-333 338 33a 33f " &
    "346 34d 391-3a1 3a3-3a9 3b1-3c9 3d1 3d5-3d6 3dc-3dd 3f0-3f1 3f4-3f5 1d46 2000-200b 2016 " &
    "2018-2019 201c-201d 2020 2026 202f 2032-2037 2044 2057 205f 20d0-20dc 20e1 20e5-20ef 2102 " &
    "210a-2113 2115 2119-211d 2124 2128 212c-212d 212f-2131 2133-2138 213c-2140 2145-2149 " &
    "2190-21ae 21b0-21e5 21f1-21f2 21f4-22ff 2308-230b 2310 2319 231c-2321 2336-237a 237c 2395 " &
    "239b-23b7 23d0 23dc-23e1 2474-2475 2500 250c 2510 2514 2518 2550 2571-2572 2577 25a0-25ff " &
    "2605-2606 266d-266f 26aa-26ab 2713 2739 27c0-27ff 2900-2aab 2aad-2aff 2b0e-2b11 2b16-2b1b " &
    "2b1d 2b24-2b25 2b30-2b4c fe00 ff5b ff5d 1d400-1d454 1d456-1d49c 1d49e-1d49f 1d4a2 " &
    "1d4a5-1d4a6 1d4a9-1d4ac 1d4ae-1d4b9 1d4bb 1d4bd-1d4c3 1d4c5-1d505 1d507-1d50a 1d50d-1d514 " &
    "1d516-1d51c 1d51e-1d539 1d53b-1d53e 1d540-1d544 1d546 1d54a-1d550 1d552-1d6a5 1d6a8-1d7cb " &
    "1d7ce-1d7ff 1ee00-1ee03 1ee05-1ee1f 1ee21-1ee22 1ee24 1ee27 1ee29-1ee32 1ee34-1ee37 1ee39 " &
    "1ee3b 1ee42 1ee47 1ee49 1ee4b 1ee4d-1ee4f 1ee51-1ee52 1ee54 1ee57 1ee59 1ee5b 1ee5d 1ee5f " &
    "1ee61-1ee62 1ee64 1ee67-1ee6a 1ee6c-1ee72 1ee74-1ee77 1ee79-1ee7c 1ee7e 1ee80-1ee89 " &
    "1ee8b-1ee9b 1eea1-1eea3 1eea5-1eea9 1eeab-1eebb 1eef0-1eef1 1f780-1f7d8"
    ## List codepoints Noto Sans Math maps: arrows, operators and mathematical alphanumerics.
  RANGES_NOTO_SANS_SYMBOLS_2 =
    "20 23 2a 30-39 7f a0 2022 20e2-20e3 21af 21e6-21f0 21f3 2218-2219 2299 22c4-22c6 2316 2318 " &
    "231a-231b 2324-2328 232b 237b 237d-237f 2394 23ce-23cf 23e9-23ea 23ed-23ef 23f1-2426 " &
    "2440-244a 25a0-2609 260e-2612 2614-2623 2630-2637 263c 2654-2668 267f-268f 269e-26a1 " &
    "26aa-26ac 26bd-26cd 26cf-26e1 2700-2704 2706-2709 270b-271c 2722-2727 2729-274b 274d " &
    "274f-2753 2756-2775 2794 2798-27af 27b1-27be 2800-28ff 2981 29bf 29eb 2b00-2b0d 2b12-2b2f " &
    "2b4d-2b73 2b76-2b95 2b97-2bfd 2bff 4dc0-4dff fff9-fffb 10140-1018e 10190-1019c 101a0 " &
    "101d0-101fd 102e0-102fb 10e60-10e7e 1d2c0-1d2d3 1d2e0-1d2f3 1d300-1d356 1d360-1d378 " &
    "1f000-1f02b 1f030-1f093 1f0a0-1f0ae 1f0b1-1f0bf 1f0c1-1f0cf 1f0d1-1f0f5 1f30d-1f30f 1f315 " &
    "1f31c 1f321-1f32c 1f336 1f378 1f37d 1f393-1f39f 1f3a7 1f3ac-1f3ae 1f3c2 1f3c4 1f3c6 " &
    "1f3ca-1f3ce 1f3d4-1f3e0 1f3ed 1f3f1-1f3f3 1f3f5-1f3f7 1f408 1f415 1f41f 1f426 1f43f " &
    "1f441-1f442 1f446-1f449 1f44c-1f44e 1f453 1f46a 1f47d 1f4a3 1f4b0 1f4b3 1f4b9 1f4bb 1f4bf " &
    "1f4c8-1f4cb 1f4da 1f4df 1f4e4-1f4e6 1f4ea-1f4ed 1f4f7 1f4f9-1f4fb 1f4fd-1f4fe 1f503 " &
    "1f507-1f50a 1f50d 1f512-1f513 1f53e-1f545 1f54a 1f550-1f579 1f57b-1f594 1f597-1f5a3 " &
    "1f5a5-1f5fa 1f650-1f67f 1f687 1f68d 1f691 1f694 1f698 1f6ad 1f6b2 1f6b9-1f6ba 1f6bc " &
    "1f6c6-1f6cb 1f6cd-1f6cf 1f6d3-1f6d7 1f6e0-1f6ea 1f6f0-1f6f3 1f6f7-1f6fc 1f780-1f7d8 " &
    "1f7e0-1f7eb 1f800-1f80b 1f810-1f847 1f850-1f859 1f860-1f887 1f890-1f8ad 1f8b0-1f8b1 1f93b " &
    "1f946 1fa00-1fa53 1fa60-1fa6d 1fa70-1fa74 1fa78-1fa7a 1fa80-1fa86 1fa90-1faa8 1fab0-1fab6 " &
    "1fac0-1fac2 1fad0-1fad6 1fb00-1fb92 1fb94-1fbca 1fbf0-1fbf9"
    ## List codepoints Noto Sans Symbols 2 maps: shapes, dingbats, game pieces and pictographs.
  RANGES_ZBALERMORNA = "20 ed80-edbf"
    ## List codepoints older fonts of zbalermorna map: space and letters of script alone.
  RANGES_ZBALERMORNA_MARKS =
    "20-26 28-29 3a-3c 3e-3f 5b 5d 7b 7d a0 ab bb 3004 3046 304b 3057 306e 3093 ed80-edbf"
    ## List codepoints later fonts of zbalermorna map, which draw marks beside letters.
  ASSETS* = [
    # Subset font faces: `woff2` through `@fontsource`, version pinned in address, bytes by digest.
    #   Commit Mono alone: it is no Noto, and pages draw its Latin subset. Article X.8 ships
    #   every Noto font face whole, so no row declares Noto subset, and `fetch-assets` refuses one.
    ("commit-mono-latin-400-normal.woff2",
      FONTSOURCE & "@fontsource/commit-mono@5.3.0/files/",
      "86132abb57fc615f2ab900cde4cd9d5796e9791daf1f85d79fc933aa50b3b15c",
      RANGES_COMMIT_MONO),
    ("commit-mono-latin-700-normal.woff2",
      FONTSOURCE & "@fontsource/commit-mono@5.3.0/files/",
      "1b00600b728444492b0c4906cb85e0055b889ea32ea4fb29bf25cd90cd0365b4",
      RANGES_COMMIT_MONO),
    # Whole font faces: TrueType and OpenType from each font face's own release.
    #   Pages and desktop atlas both embed them; `@fontsource` ships none of them.
    ("NotoSans-Regular.ttf",
      NOTOFONTS & "@NotoSans-v2.013/fonts/NotoSans/hinted/ttf/",
      "61b72eacd39533f0e5916cbb458abd7b3cf870667f63f3069dac2a75aa0317a2",
      RANGES_NOTO_UPRIGHT),
    ("NotoSans-Bold.ttf",
      NOTOFONTS & "@NotoSans-v2.013/fonts/NotoSans/hinted/ttf/",
      "8e6da60154ae06e5e860777c4ccf8c7338d9b96ba34c1222db40a367d79b35dc",
      RANGES_NOTO_UPRIGHT),
    ("NotoSans-SemiBold.ttf",
      NOTOFONTS & "@NotoSans-v2.013/fonts/NotoSans/hinted/ttf/",
      "cd264c3c623fbcd1c2baca0e4d5c1d99cce45b77d59823b55d098c4562bca61c",
      RANGES_NOTO_UPRIGHT),
    ("NotoSerif-Regular.ttf",
      NOTOFONTS & "@NotoSerif-v2.013/fonts/NotoSerif/hinted/ttf/",
      "504b8ec55d003cade88fb0a7bb93254ad81fd1cb29f4818d260300dbaef5d37b",
      RANGES_NOTO_UPRIGHT),
    ("NotoSerif-Italic.ttf",
      NOTOFONTS & "@NotoSerif-v2.013/fonts/NotoSerif/hinted/ttf/",
      "637c44b0dbd0df16a969548483b01612dd095e306761af14072ae3ab69389b4f",
      RANGES_NOTO_SERIF_ITALIC),
    ("NotoSerif-SemiBold.ttf",
      NOTOFONTS & "@NotoSerif-v2.013/fonts/NotoSerif/hinted/ttf/",
      "24d978fa5a0b096fc9e2f8d3f2bd7004634351d19d5b2e3be74b8ed61c68c236",
      RANGES_NOTO_UPRIGHT),
    ("NotoSansMath-Regular.ttf",
      NOTOFONTS & "@NotoSansMath-v2.539/fonts/NotoSansMath/unhinted/ttf/",
      "05078db8b3bc7cbbe43fc00f36998db309d6a8d145b2f8a2e665bbdf7fc4cde0",
      RANGES_NOTO_SANS_MATH),
    ("NotoSansSymbols2-Regular.ttf",
      NOTOFONTS & "@NotoSansSymbols2-v2.006/fonts/NotoSansSymbols2/unhinted/ttf/",
      "31854bbb3451d30b2b9ed205b7a0779a74b9464e0acdb0170fa41fa76b71d732",
      RANGES_NOTO_SANS_SYMBOLS_2),
    ("CommitMonoV142-400Regular.otf",
      COMMIT_MONO & "@1.143/src/fonts/fontlab/",
      "0283fa3bbdb5cb2cb695946a60ea4aa2a0ceb872079304fe548188ab82ee58b2",
      RANGES_COMMIT_MONO),
    # Script for Lojban that no Noto font draws, in fonts person picks from (#2342D1).
    #   Dunda changes font whose readme lets others pass on unmodified copies alone.
    #     So its row can leave again (#2342D3).
    ("balvi-regular.otf",
      ZBALERMORNA,
      "f33c8a2d549e4f826c533ef94d81858adcd360467279947d419d5bf77f52b781",
      RANGES_ZBALERMORNA_MARKS),
    ("crisa-regular.otf",
      ZBALERMORNA,
      "ef36e1fb84c82f0902ccca282204bb2e7476dd20bd1490775a519750cebb41b9",
      RANGES_ZBALERMORNA_MARKS),
    ("dunda-regular.otf",
      ZBALERMORNA,
      "9c16886ad8b34508da3955dad3d35a1341339a85c5273afae8f39e015629f9aa",
      RANGES_ZBALERMORNA_MARKS),
    ("unicode-drakono.otf",
      ZBALERMORNA,
      "ef55b5291a51cf956c66d1d9be21dc4eb39a7b9442e1a47d2730fb151edc53a9",
      RANGES_ZBALERMORNA),
    ("unicode-manri.otf",
      ZBALERMORNA,
      "b4fbf7b26ca53d0f53e9b757b3bfa768684ab1a14dbdbbe17d9d1f1a93aed830",
      RANGES_ZBALERMORNA),
  ]
    ## List every font face fetched at build time.
    ##   Each holds its name, address prefix it is fetched from, and digest of its bytes.
    ##   Each holds codepoints its `cmap` maps to glyph too.
    ##   Licence of each is in PROVENANCE.md, where CONTRIBUTOR.md already asks for it.
    ##     It is not in column here.
    ##   Each file any project pins stands here once.
    ##     Where several pin one file, they share its row and so its digest.
    ##     That agreement is what makes one table safe.
    ##   Version lives in address and bytes live in digest, so both move together or neither.
    ##   Codepoints follow bytes: suite reads them off bytes digest checks.
    ##     So digest moved without them fails suite.


func rowConda(file, digest: string): (string, string, string) =
  ## Give row of package of conda-forge, whose address its file name gives.
  ##   Name of file reads `<package>-<version>-<build>.conda`, and package alone can hold `-`.
  ##   Address with version as folder serves same bytes as channel, whose address has none.
  ##     So check of addresses reads version there, as for each other row.
  ##     Cost: that check refuses version that is no run of numbers, as `1.1.1w`.
  ##   Package is of `linux-64`, since one of `noarch` stands under folder of its own.
  let parts = file.rsplit('-', maxsplit = 2)
  (file, CONDA_FORGE & parts[0] & "/" & parts[1] & "/download/linux-64/" & file, digest)


const  #  List archives, whose rows of packages come from routine above.
  ARCHIVES* = [
    # Headless shell of Chrome for Testing, which `drive` of ricyso'o unpacks and runs.
    #   Pinned, so runner and each delegate machine drive same bytes (repository issue 864).
    ("chrome-headless-shell-linux64-153.0.8010.12.zip",
      CHROME_FOR_TESTING & "153.0.8010.12/linux64/chrome-headless-shell-linux64.zip",
      "a9da028861a0cf789ff25c2fed45f5f1aaf969ed9247835b6a7821a4f7af9d1d"),
    # Library that runs speech model of tsicrepu, then model and list of its symbols (#1581).
    #   Address of model names its commit, so bytes behind it cannot move.
    ("onnxruntime-linux-x64-1.32.0.tgz",
      ONNX_RUNTIME & "v1.32.0/onnxruntime-linux-x64-1.32.0.tgz",
      "bb169b7e374731730d2ae406fb39de7be4b315f413a9132efe896261c31bb503"),
    ("zipa-small-crctc-500k.fp16.onnx",
      ZIPA_SMALL & "model.fp16.onnx",
      "d45770f69fe348cb60ffd3a6ce797d041ffeed83b939c480e0585ed8e3e4474d"),
    ("zipa-small-crctc-500k.tokens.txt",
      ZIPA_SMALL & "tokens.txt",
      "f8e042a0c9130532b22d03ec7cae2f75a23fbec70c450c31a8efb51787b2b8fe"),
    # Same library as WebAssembly, for page of tsicrepu (#1801).
    #   Page may run no script of package that ships it, so project loads it by code of its own.
    #     Names that it asks for hold for this file alone, so new pin needs new list there.
    ("onnxruntime-web-1.31.1.wasm",
      "https://cdn.jsdelivr.net/npm/onnxruntime-web@1.31.1/dist/ort-wasm-simd-threaded.wasm",
      "4b884c203b0fa48d057be3332c65513ff85aa3c5bddd6946acc0fab7ecda001d"),
    # Recordings that test how well tsicrepu hears (#1588D1), which its subcommand `pack` builds.
    #   Release of this repository serves them, so its tag names version of archive.
    ("tsicrepu-recordings-1.0.0.tar",
      RELEASES & "recordings-1.0.0/tsicrepu-recordings-1.0.0.tar",
      "2b45946a00c3d5a3cf2eb74c88f240cdb10080844628fc117998e75ede30fb4c"),
    # Model that tsicrepu taught to hear Lojban live (#919), over small ZIPA model above.
    #   Release of this repository serves it too, since no second course builds same bytes.
    ("tsicrepu-model-1.0.0.fp16.onnx",
      RELEASES & "model-1.0.0/tsicrepu-model-1.0.0.fp16.onnx",
      "de8caa0f2fb88f5805aedf6d7c7c71cd362ab13eaa161e314d9e4682ab9ddd42"),
    # Compiler of Kotlin, and library of Android that it reads, for app of dance_ontology (#2112).
    #   So check refuses call that Android does not hold.
    ("kotlin-compiler-2.5.0.zip",
      KOTLIN & "v2.5.0/kotlin-compiler-2.5.0.zip",
      "eed3e0c994d7588d27f74e80c5623a97118006d78ed2c5bb756af97903815a27"),
    ("android-platform-35_r02.zip",
      ANDROID & "platform-35_r02.zip",
      "0988cacad01b38a18a47bac14a0695f246bc76c1b06c0eeb8eb0dc825ab0c8e0"),
    # Open build of LibTorch, then each library that it loads, for trainer of tsicrepu (#1704).
    #   Archive of PyTorch itself holds oneMKL of Intel, whose licence is not open.
    #   Builds `mkl` of LibTorch and of BLAS need it too, so new pin takes `generic` and `openblas`.
    rowConda("libabseil-20260817.0-cxx17_hbb87c76_2.conda",
      "478f0a05d1310dbf9e9a1887aeb482ebc0cb8fbe4ca9e206aec11479c0da89f9"),
    rowConda("libblas-3.11.0-12_h4a7cf45_openblas.conda",
      "6a6263c3d4a484dbac4ae7a8191be5f868c0574bbc7faa42b258bb59dc6d5fa2"),
    rowConda("libcblas-3.11.0-12_h0358290_openblas.conda",
      "8ea7d98b71e1200e2e4141c1813d6950e6acc917d220bbf54058390d252460f8"),
    rowConda("libgcc-16.2.0-ha9f2e26_8.conda",
      "95d27d2942f5fc6e381bfd5e3113476aa67e92a79f74c482685fb423cc114618"),
    rowConda("libgfortran5-16.2.0-h6b99dfc_8.conda",
      "e9a8cc72a0e8db37333c02db10a883b050d92e02b008b2902c1dcca2276048c1"),
    rowConda("liblapack-3.11.0-12_h47877c9_openblas.conda",
      "f048e68a22fbdd927b8a7e007c3da19c6f1d2c08a9e4f6065af68f463c369f19"),
    rowConda("libopenblas-0.3.34-openmp_h156ec52_2.conda",
      "dbcd501070d124ee7e02740e5483e2e83158ab4a0cabfc65fb4253e0168ff428"),
    rowConda("libprotobuf-7.35.1-h8a00109_4.conda",
      "132df0c122cc211ad51a4622036a2a31e4751fcc3702d3663d95ae27f98f9ea7"),
    rowConda("libstdcxx-16.2.0-h934c35e_8.conda",
      "c5b1574a8f1a09ef5bd949726861969e096cd6196e28bb423776156c4dc2a399"),
    rowConda("libtorch-2.15.0-cpu_generic_hb08e346_4.conda",
      "109cc97223fa83b598ed03cfbef4a91c51bd701368c0a362624be687c5c3e9f3"),
    rowConda("libzlib-1.3.2-hc0fcb76_4.conda",
      "0b0ff174da9faea7d76cbb844cc6bc566a1bb2ab7a03d1d4d2959ea984d247c3"),
    rowConda("llvm-openmp-23.1.7-h7148c6a_0.conda",
      "eb16b57f96ad8c32cdc40bf0959d4d4ead452aacab83dde3c71068dee8ae8e5b"),
    rowConda("_openmp_mutex-4.5-8_kmp_llvm.conda",
      "b8de006376660eb12c7fc40803c97e1480bf4bc1253f0d59694b12f81b52fe14"),
    rowConda("sleef-3.9.0-h8b5b50b_1.conda",
      "9c2b40e5d2888c2ebd26e70fbe5a7a4ce4d4949d335207a5b9b5a3b57fa0ac60"),
  ]
    ## List every archive fetched at build time: name store gives it, address and digest.
    ##   Cost: models, list of their symbols and WebAssembly are no archive, yet table keeps name
    ##       that ricyso'o cites.
    ##   Address is whole address archive is fetched from, and digest is of its bytes. Archive
    ##   maps no codepoints, so it takes no font face row, and no check of font faces reads it.
    ##   Name carries version, since each release keeps one upstream file name.
    ##     Published model takes name of its checkpoint, and its address alone carries commit.
    ##     Taught model carries version of its release.
    ##   Address is whole for that reason, where font face row appends its name to prefix.
    ##   Project unpacks archive, so store holds its bytes alone, keyed by digest as every
    ##   asset is. Suite fetches none, so its digest is held at first fetch, which refuses bytes
    ##   of any other.


func rootStore*(override: string): string =
  ## Read directory assets are stored under, override winning when set.
  if override.len > 0: override else: getHomeDir() / DIRECTORY_ASSETS


func address*(file: string): string =
  ## Read address asset is fetched from; empty when store declares no such asset.
  ##   Font face appends its name to its prefix, and archive keeps whole address of its release.
  for (name, prefix, _, _) in ASSETS:
    if name == file: return prefix & name
  for (name, whole, _) in ARCHIVES:
    if name == file: return whole
  ""


func digestDeclared*(file: string): string =
  ## Read digest declared for asset of either table; empty when store declares no such asset.
  for (name, _, digest, _) in ASSETS:
    if name == file: return digest
  for (name, _, digest) in ARCHIVES:
    if name == file: return digest
  ""


func toRanges*(text: string): seq[Slice[int]] =
  ## Read codepoint ranges row spells, i.e. hex `low-high` or lone `low`, space apart.
  ##   Malformed token raises, and `coverage.nim` reads rows in `const`, so bad row fails build:
  ##   earliest boundary there is (Article IV.4).
  for token in text.splitWhitespace:
    let
      bounds = token.split('-')
      low = bounds[0].parseHexInt
    result.add low .. (if bounds.len > 1: bounds[1].parseHexInt else: low)


func declaration*(): string =
  ## Render every declared asset as `<file> <digest>`, one per line, ending in newline.
  ##   Published so no consumer parses this source.
  ##     Project reading `assets.nim` as text is second parser for format only this module owns.
  ##       Such project reads it to hold law that its font faces are declared.
  ##       That is duplication store exists to end, one layer up.
  ##   Two columns rather than three: address is fetcher's business.
  ##     Digest is what consumer checks bytes against.
  ##     Neither column can hold space, so `split` reads row.
  ##   Row never reads as path, and suite holds it so.
  ##     Subcommand prints paths when files are named, and rows when none are.
  ##     Both project builds tell those apart by shape alone.
  ##   Rows of both tables, font faces first, since consumer asks by name and never by table.
  for (file, _, digest, _) in ASSETS:
    result.add file & " " & digest & "\n"
  for (file, _, digest) in ARCHIVES:
    result.add file & " " & digest & "\n"


func pathStore*(root, file: string): string =
  ## Read path asset takes in store, which is its digest; empty when none is declared.
  ##   Digest names file rather than its name doing so.
  ##     Two projects asking for one asset then share one entry.
  ##     Moved pin is different entry rather than stale one.
  let digest = file.digestDeclared
  if digest.len == 0: "" else: root / digest


func unknown*(file: string): seq[Finding] =
  ## Report asset no row declares, naming file asked for.
  @[finding(
    "curator/overseer/src/assets.nim", 0,
    Check.AssetUnknown,
    "Store declares no such asset; got `" & file & "`.",
    help = "add row naming its address and digest, or ask for one it declares",
  )]


func unfetched*(file: string): seq[Finding] =
  ## Report asset row declares that store could not fetch or check, naming file asked for.
  @[finding(
    "curator/overseer/src/assets.nim", 0,
    Check.FetchAsset,
    "Asset is declared but could not be fetched or checked; got `" & file & "`.",
  )]


func causeCurl*(said: string, code: int): string =
  ## Read cause of failed fetch from what curl printed.
  ##   Cause is its non-empty lines, stripped and joined by one space, else `curl exited <code>`.
  ##   Joined, since curl prints some errors over several lines, as error 60 over six, and
  ##     `lineFailure` is one line.
  let lines = said.splitLines.mapIt(it.strip).filterIt(it.len > 0)
  if lines.len > 0: lines.join(" ") else: "curl exited " & $code


func lineFailure*(file, address, why: string): string =
  ## Render line naming asset whose bytes did not land, its address, and why not.
  ##   Opens with word, so project builds, which take line opening with `/` as path, skip it.
  "Asset could not be fetched or checked; got `" & why & "` for `" & file & "` from `" &
      address & "`."


proc fetchLanding*(landing, address, digest: string): string =
  ## Fetch address into landing path, keeping bytes only where they carry digest.
  ##   Result is empty where they landed, else why not, on one line.
  ##   Why not is cause curl printed (`causeCurl`), or digest bytes carry. Bytes that did not
  ##     land leave landing path by one removal, which serves both.
  removeFile(landing)
  let
    (written, code) = execCmdEx(quoteShellCommand(["curl", "-o", landing, "-sSLf", address]))
    got = if code == 0: landing.digest else: ""
    why =
      if code != 0: causeCurl(written, code)
      elif got != digest: "digest " & got & ", wanted " & digest
      else: ""
  if why.len > 0: removeFile(landing)
  why


proc fetchAsset(root, file: string, log: File): bool =
  ## Fetch asset into store and keep it only when its bytes carry declared digest.
  ##   Downloaded beside destination and moved in once checked.
  ##     So half-written file is never read as verified one.
  ##   Fetch that does not land writes `lineFailure` to log, so run log names cause.
  let (address, digest) = (file.address, file.digestDeclared)
  if address.len == 0 or digest.len == 0: return false
  createDir(root)
  let landing = root / digest & ".fetching"
  defer: removeFile(landing)
  let why = fetchLanding(landing, address, digest)
  if why.len > 0:
    log.writeLine lineFailure(file, address, why)
    log.flushFile  # as `echo` flushes, so line outlives run that dies after it
    return false
  moveFile(landing, root / digest)
  true


proc serveAsset*(root, file: string, log = stdout): string =
  ## Serve path to asset from store, fetching it when store holds none; empty when it cannot.
  ##   Entry already present is trusted without re-reading its bytes: name is digest.
  ##     So file at that path either carries it, or was never written there by this.
  let path = pathStore(root, file)
  if path.len == 0: return ""
  if fileExists(path): return path
  if fetchAsset(root, file, log): path else: ""
