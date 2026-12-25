## Hold that model which learned from one speaker says so in its file, and never judges anybody.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[os, tempfiles, unittest]

import protobuf_serialization

import ../../app/teaching/marks
from ../../app/teaching/networks_schema as schema import nil



suite "Internal: Marks":
  setup:
    let
      directory = createTempDir("tsicrepu", "")
      path = directory / "model.onnx"
    var file = schema.Network(ir_version: 8)
    file.metadata_props.add schema.Entry(key: "author", value: "somebody")

  teardown:
    removeDir(directory)


  test "File of model that no speaker taught may judge":
    writeFile(path, Protobuf.encode(file))
    refuseSpeaker(path)
    check not file.isOfSpeaker


  test "File of model that speaker taught is refused, and keeps what else it says":
    file.markSpeaker
    file.markSpeaker  # Second course marks same file once.
    check file.isOfSpeaker
    check file.metadata_props.len == 2
    check file.metadata_props[0].value == "somebody"
    writeFile(path, Protobuf.encode(file))
    expect ValueError: refuseSpeaker(path)


  test "File that holds no network is refused":
    writeFile(path, "no network")
    expect ValueError: refuseSpeaker(path)
