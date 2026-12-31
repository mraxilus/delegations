## Write for Kotlin each number and name that crosses between it and core.
##
##   Usage: `codes <file>` writes `Codes.kt`, which build compiles beside `phone/android`.
##   Kotlin names what it tells and what it is asked by these alone, and core reads same types.
##     So number that moves here moves there too, and nobody copies one by hand (Article II.1).

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[os, strutils]

import ./cores
import ../capture/[bands, recordings]
import ../recorder/words


const
  BYTES_MESSAGE = 247
    ## Ask for messages of so many bytes, as Bluetooth calls them: 244 go to packet of 239 bytes.
  LUT_NAME_BY_THING: array[Thing, string] = [
    Thing.None: "", Thing.Packets: NAME_PACKETS, Thing.Limb: NAME_LIMB, Thing.Rest: NAME_REST,
    Thing.Health: NAME_HEALTH, Thing.Missing: NAME_MISSING, Thing.Update: NAME_UPDATE,
    Thing.Updated: NAME_UPDATED, Thing.Loudness: ""]
    ## Name each thing of band as radio does; what phone knows by itself has no name there.


func toUpper(name: string): string =
  ## Turn name of member into that of constant: `SoundBroke` into `SOUND_BROKE`.
  for i, letter in name:
    if i > 0 and letter.isUpperAscii: result.add '_'
    result.add letter.toUpperAscii


func constants[T: enum](kind: typedesc[T]): string =
  ## Write each member of enum as number, in object of its name.
  result = "object " & $T & " {\n"
  for member in T: result.add "  const val " & ($member).toUpper & " = " & $ord(member) & "\n"
  result.add "}\n\n"


func codes(): string =
  ## Write whole file.
  result = "// Number what crosses between app and core; build writes this (`phone/codes.nim`).\n" &
    "\npackage dance\n\n"
  result.add constants(Event) & constants(Duty) & constants(Order) & constants(Thing)
  result.add constants(Notice) & constants(Gauge) & constants(Message)
  var names: seq[string]
  for name in LUT_NAME_BY_THING: names.add "\"" & name & "\""
  result.add "object Codes {\n" &
    "  const val PROGRAM = " & $PROGRAM_BAND & "\n" &
    "  const val RATE_SOUND = " & $RATE_SOUND & "\n" &
    "  const val BYTES_MESSAGE = " & $BYTES_MESSAGE & "\n" &
    "  const val KIND_FILM = \"" & KIND_FILM & "\"\n" &
    "  const val SERVICE = \"" & NAME_SERVICE & "\"\n" &
    "  val NAMES = listOf(\n    " & names.join(",\n    ") & ")\n}\n"


when isMainModule:
  doAssert paramCount() == 1, "Usage: codes <file>; got `" & $paramCount() & "` arguments."
  writeFile(paramStr(1), codes())
