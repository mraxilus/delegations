## Make program of Nano: one file that cable loads, and one that app carries to bands.
##   Usage: `programs <sketch>`, which `tools/build.nim` runs once it wrote that sketch.
##
##   |-----------------|-------------------------------------------------------------|
##   | File            | What                                                        |
##   |-----------------|-------------------------------------------------------------|
##   | band_cable.bin  | starter, blank record and program for first slot            |
##   | band.bin        | program for each slot (`capture/bundles`)                   |
##   |-----------------|-------------------------------------------------------------|
##
##   Tools of Arduino compile sketch once, and link it once for each slot (`capture/slots`).
##     Linker script is theirs, and only place and length of program change in it.
##   Starter is linked by itself, since nothing of Arduino stands beneath it (`boards/starter`).
##     Linker refuses one that keeps memory of its own, or that outgrows its page.
##   Person who makes program has those tools in folder that `DANCE_ARDUINO` names.
##     Cost: no check runs this, since they take 2 GB (`tools/build.nim`, `boards`).

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[json, os, osproc, strutils]

import ../capture/[bands, bundles, slots, updates]


const
  FOLDER = "build" / "boards"
  VARIABLE_TOOLS = "DANCE_ARDUINO"
  BOARD = "arduino:mbed_nano:nano33ble"
  PLACE = "ORIGIN = 0x10000, LENGTH = 0xf0000"  ## Name place of program in script of Arduino.
  HOOK = "recipe.hooks.linking.prelink.1.pattern"  ## Name step that gives script to linker.
  SCRIPT_STARTER = """
MEMORY { FLASH (rx) : ORIGIN = $1, LENGTH = $2 }
ENTRY(runStarter)
SECTIONS
{
  .text : { KEEP(*(.vectors)) *(.text*) *(.rodata*) *(.data*) } > FLASH
  .bss : { *(.bss*) *(COMMON) } > FLASH
  /DISCARD/ : { *(.ARM.exidx*) *(.ARM.extab*) *(.comment) *(.ARM.attributes) *(.debug*) }
}
ASSERT(SIZEOF(.bss) == 0, "Starter keeps no memory of its own.")
"""
    ## Lay starter out: constants stand in its page, and nothing ever changes them.


proc run(program: string, arguments: openArray[string]): string =
  ## Run program, stop where it fails, and get what it printed.
  let (printed, code) = execCmdEx((@[program] & @arguments).quoteShellCommand)
  if code != 0: quit(program & " failed; got exit `" & $code & "`:\n" & printed, 1)
  printed


func toHex(number: uint32): string = "0x" & strutils.toHex(number, 8)
  ## Write number as linker reads it.


func property(text, name: string): string =
  ## Get property that Arduino names, or nothing.
  for line in text.splitLines:
    if line.startsWith(name & "="): return line[name.len + 1 .. ^1]


proc link(arduino, sketch, script: string; slot: Slot): seq[byte] =
  ## Compile sketch, and link it for this slot.
  let
    objects = FOLDER / "objects"
    own = FOLDER / "slot_" & $slot & ".ld"
    length = "ORIGIN = " & STARTS[slot].toHex & ", LENGTH = " & ROOM.toHex
    hook = "\"{compiler.path}{compiler.c.elf.cmd}\" -E -P -x c {build.extra_ldflags} \"" &
      own.absolutePath & "\" -o \"{build.path}/{build.ldscript}\""
  doAssert script.count(PLACE) == 1, "Script of Arduino says where program stands; got none."
  writeFile(own, script.replace(PLACE, length))
  discard run(arduino, [
    "compile", "--no-color", "--warnings", "none", "--fqbn", BOARD, "--build-path", objects,
    "--build-property", HOOK & "=" & hook, sketch])
  let text = readFile(objects / sketch.extractFilename & ".ino.bin")
  @(text.toOpenArrayByte(0, text.high))


proc starter(compiler: string): seq[byte] =
  ## Compile starter, and link it by itself.
  let
    source = FOLDER / "starter"
    script = source / "starter.ld"
    whole = source / "starter.elf"
    bare = source / "starter.bin"
    paths = run("nim", ["--hints:off", "dump", "--dump.format:json", "dump_paths"]).parseJson
    library = paths["libpath"].getStr  # Header that all C++ of Nim opens stands there.
  removeDir source
  createDir source
  discard run("nim", ["cpp", "--hints:off", "--nimcache:" & source, "boards/starter.nim"])
  writeFile(script, SCRIPT_STARTER % [START_STARTER.toHex, uint32(BYTES_PAGE).toHex])
  var files: seq[string]
  for path in walkFiles(source / "*.cpp"): files.add path
  discard run(compiler & "g++", @[
    "-mcpu=cortex-m4", "-mthumb", "-Os", "-std=gnu++14", "-fpermissive", "-w", "-fno-exceptions",
    "-fno-rtti", "-ffreestanding", "-fdata-sections", "-ffunction-sections",
    "-fno-threadsafe-statics", "-nostartfiles", "-nostdlib", "-I" & library, "-T", script,
    "-Wl,--gc-sections", "-o", whole] & files & @["-lc", "-lgcc"])
  discard run(compiler & "objcopy", ["-O", "binary", whole, bare])
  let text = readFile(bare)
  @(text.toOpenArrayByte(0, text.high))


proc main() =
  ## Make both files of sketch that first argument names.
  doAssert paramCount() == 1, "Usage: programs <sketch>; got `" & $paramCount() & "` arguments."
  let
    sketch = paramStr(1)
    arduino = getEnv(VARIABLE_TOOLS) / "arduino-cli"
  if not fileExists(arduino):
    quit("Program needs `arduino-cli` in folder that " & VARIABLE_TOOLS & " names; got `" &
      arduino & "`.", 1)
  let
    facts = run(arduino, ["compile", "--fqbn", BOARD, "--show-properties=expanded", sketch])
    script = readFile(facts.property("build.variant.path") / facts.property("build.ldscript"))
    compiler = facts.property("compiler.path") & "arm-none-eabi-"
  var images: array[Slot, seq[byte]]
  for slot in Slot: images[slot] = arduino.link(sketch, script, slot)
  var whole = compiler.starter
  doAssert whole.len <= int(BYTES_PAGE), "Starter fits its page; got `" & $whole.len & "` bytes."
  let long = images[Slot.First].len
  echo "Starter takes ", whole.len, " bytes, and program ", long, " of ", ROOM, "."
  while whole.len < int(STARTS[Slot.First] - START_STARTER): whole.add 0xFF
  writeFile(FOLDER / "band_cable.bin", whole & images[Slot.First])
  writeFile(FOLDER / "band.bin", images.initBundle(PROGRAM_BAND).toBytes)
  echo "Program ", PROGRAM_BAND, " in ", FOLDER, ": band_cable.bin for cable, band.bin for app."


when isMainModule: main()
