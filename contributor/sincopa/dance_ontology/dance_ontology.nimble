# Package description read by Atlas and nimble; requirements live here (Article II.8).
#   Model takes standard library alone: it derives what project exists to understand (II.8).
#   Body simulation shares nothing with model, on purpose.
#   `protobuf_serialization` of Status reads and writes files of sessions that are recorded.
#     Data one program writes and another reads is Protocol Buffers (CONTRIBUTOR.md, Data).
#     It is external concern, so package; `atlas.lock` pins it with each package it needs.
#   Tallier measures what pages and programs cost, and is folder of this repository.
#     Requirement pins commit of `main`, and `nim.cfg` names path Atlas restores it to.

version = "0.2.24"
author = "Emmanuel M. Smith"
description = "Executable ontology of partner dance frames, with drawings, the Explorer and body " &
    "simulation."
license = "Prosperity-3.0.0"
srcDir = "src"

requires "nim == 2.4.4"
requires "https://github.com/status-im/nim-protobuf-serialization"
requires "tallier#d4dcaa89ee0332675a9e368fb5102632f1dca326"
