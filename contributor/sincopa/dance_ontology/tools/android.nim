## Make app of phone out of its Kotlin, its library, its page and program of band.
##   Usage: `android <command> <compiler.zip> <platform.zip>`, which `tools/build.nim` runs.
##
##   |---------|--------------------------------------------------------------------------|
##   | Command | Effect                                                                   |
##   |---------|--------------------------------------------------------------------------|
##   | kotlin  | write numbers that cross to Kotlin, and compile it against library of    |
##   |         | Android, so each call of Android is checked                              |
##   | app     | make whole app, signed, into `build/android/dance_recorder.apk`          |
##   |---------|--------------------------------------------------------------------------|
##
##   Compiler of Kotlin and library of Android come from shared store, each by its digest.
##   Whole app needs more, which person keeps in folder that `DANCE_ANDROID` names:
##     - `build-tools`: `aapt2`, `d8`, `zipalign` and `apksigner` of Google's build tools;
##     - `sysroot`: headers and libraries of phone, out of Google's native kit;
##     - `band.bin`: program of band for both its slots, as verb `programs` writes it;
##     - `key.jks`: key that signs app, whose password stands in `DANCE_KEY`.
##   Rejected: Gradle. It fetches its own tools by themselves, and app has six classes.
##   Cost: phone takes app only where same key signed it as last time, so key is never lost.
##     Key and app never go to repository.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[options, os, osproc]

import ../capture/[bands, bundles]
import ../phone/[codes, manifest]


const
  FOLDER = "build" / "android"  ## Name folder that everything here lands in.
  FOLDER_KOTLIN = "phone" / "android"
  LIBRARY_ANDROID = FOLDER / "android-35" / "android.jar"
  CLASSES = FOLDER / "classes.jar"
  FOLDER_BINARY = "lib" / "arm64-v8a"  ## Name place at which phone looks for library in app.
  APP = FOLDER / "dance_recorder.apk"
  VARIABLE_TOOLS = "DANCE_ANDROID"
  VARIABLE_KEY = "DANCE_KEY"
  LEAST = $ANDROID_LEAST


proc run(program: string, arguments: varargs[string]) =
  ## Run program, and stop where it fails.
  let code = startProcess(
    program, args = arguments, options = {poUsePath, poParentStreams}).waitForExit
  if code != 0: quit(program & " failed; got exit `" & $code & "`.", 1)



#[ Kotlin ]#

proc kotlin(compiler, platform: string) =
  ## Compile classes of app against library of Android.
  createDir(FOLDER)
  if not dirExists(FOLDER / "kotlinc"): run("unzip", "-q", "-o", compiler, "-d", FOLDER)
  if not fileExists(LIBRARY_ANDROID):
    run("unzip", "-q", "-o", platform, "android-35/android.jar", "-d", FOLDER)
  writeFile(FOLDER / "Codes.kt", codesKotlin())
  var files = @[FOLDER / "Codes.kt"]
  for path in walkFiles(FOLDER_KOTLIN / "*.kt"): files.add path
  run(
    FOLDER / "kotlinc" / "bin" / "kotlinc",
    @["-no-reflect", "-jvm-target", "17", "-cp", LIBRARY_ANDROID, "-d", CLASSES] & files)
  echo "Kotlin of app compiles: ", files.len, " files, against library of Android 15."



#[ App ]#

proc library(sysroot: string) =
  ## Compile core of app for phone, by same compiler that Google uses.
  let
    target = "--target=aarch64-linux-android" & LEAST & " --sysroot=" & sysroot
    folder = sysroot / "usr" / "lib" / "aarch64-linux-android" / LEAST
    # Leave out part of compiler that Google ships for phone: this code asks nothing of it.
    links = "-fuse-ld=lld -nodefaultlibs -nostartfiles -lc -lm -ldl -Wl,-z,max-page-size=16384"
  run(
    "nim", "c", "--hints:off", "-d:release", "--cpu:arm64", "--os:android", "--cc:clang",
    "--passC:" & target & " -mno-outline-atomics", "--passL:" & target & " " & links,
    "--passL:-L" & folder & " -Wl,--no-undefined", "--nimcache:" & FOLDER / "objects",
    "-o:" & FOLDER / FOLDER_BINARY / "libdance.so", "phone/bridge.nim")


proc app(compiler, platform: string) =
  ## Make whole app, and sign it.
  let
    own = getEnv(VARIABLE_TOOLS)
    tools = own / "build-tools"
    (assets, bare, whole) = (FOLDER / "assets", FOLDER / "bare.apk", FOLDER / "whole.apk")
  for part in ["build-tools", "sysroot", "band.bin", "key.jks"]:
    if not (own / part).fileExists and not (own / part).dirExists:
      quit("App needs `" & part & "` in folder that " & VARIABLE_TOOLS & " names; got `" &
        own & "`.", 1)
  let
    text = readFile(own / "band.bin")
    bundle = text.toOpenArrayByte(0, text.high).toBundle.get(Bundle())
  if bundle.number != PROGRAM_BAND:
    quit("App brings program `" & $PROGRAM_BAND & "` of band; got `" & $bundle.number &
      "` in its `band.bin`. Verb `programs` makes it.", 1)
  kotlin(compiler, platform)
  for folder in [assets, FOLDER / FOLDER_BINARY]:
    removeDir folder
    createDir folder
  library(own / "sysroot")
  copyFile(own / "band.bin", assets / "band.bin")
  copyFile("build" / "phone" / "phone.html", assets / "phone.html")
  writeFile(FOLDER / "AndroidManifest.xml", manifestApp())

  # Put parts together, in form that phone reads.
  #   Tool `d8` warns of what Kotlin wrote for reflection, which app never uses.
  run(
    tools / "aapt2", "link", "-o", bare, "-I", LIBRARY_ANDROID, "--manifest",
    FOLDER / "AndroidManifest.xml", "-A", assets)
  run(
    tools / "d8", "--release", "--min-api", LEAST, "--lib", LIBRARY_ANDROID, "--output",
    FOLDER, CLASSES, FOLDER / "kotlinc" / "lib" / "kotlin-stdlib.jar")
  setCurrentDir FOLDER
  run("zip", "-q", bare.extractFilename, "classes.dex", FOLDER_BINARY / "libdance.so")
  setCurrentDir ".." / ".."
  run(tools / "zipalign", "-f", "4", bare, whole)
  run(
    tools / "apksigner", "sign", "--ks", own / "key.jks", "--ks-pass", "env:" & VARIABLE_KEY,
    "--out", APP, whole)
  run(tools / "apksigner", "verify", "--min-sdk-version", LEAST, APP)
  echo "App in ", APP, ": ", getFileSize(APP) div 1000, " kB."


proc main() =
  ## Run command that first argument names.
  if paramCount() == 3 and paramStr(1) == "kotlin": kotlin(paramStr(2), paramStr(3))
  elif paramCount() == 3 and paramStr(1) == "app": app(paramStr(2), paramStr(3))
  else: quit("Usage: android <kotlin|app> <compiler.zip> <platform.zip>", 2)


when isMainModule: main()
