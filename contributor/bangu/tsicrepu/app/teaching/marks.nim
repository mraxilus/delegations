## Mark file of model that learned from one speaker, so that it never judges anybody.
##   Such model can take habit of speaker for right sound, and then name no slip (#919D14).
##   It can also carry something of that voice, so mark says that it is private too (#919D13).
##   Mark stands in properties that ONNX gives each file, so every reader of ONNX passes over it.
##   Cost: judge reads whole file for it once more, i.e. 130 MB.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/sequtils

import protobuf_serialization

from ./networks_schema as schema import nil


const KEY_SPEAKER = "tsicrepu.speaker"  ## Name property that such model has, whatever its value.


proc read*(bytes: seq[byte], T: typedesc): T =
  ## Read message of file; raise `ValueError` where bytes hold none.
  try: Protobuf.decode(bytes, T)
  except SerializationError as error:
    raise newException(ValueError, "File should be network of ONNX; got `" & error.msg & "`.")


func isOfSpeaker*(file: schema.Network): bool = file.metadata_props.anyIt(it.key == KEY_SPEAKER)
  ## Say whether model learned from one speaker.


func markSpeaker*(file: var schema.Network) =
  ## Mark model that learned from one speaker.
  if not file.isOfSpeaker:
    file.metadata_props.add schema.Entry(key: KEY_SPEAKER, value: "private")


proc refuseSpeaker*(path: string) =
  ## Raise `ValueError` where model at path learned from one speaker, so it cannot judge.
  if cast[seq[byte]](readFile(path)).read(schema.Network).isOfSpeaker:
    raise newException(ValueError,
      "Judge should never have learned from one speaker; got such model at `" & path & "`.")
