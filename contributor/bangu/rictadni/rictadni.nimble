# Package description read by Atlas and nimble; requirements live here (Article II.8).
#   Lojban is read through `ricysoho`, sibling project of this repository.
#   Parser exists to understand lojban, and this project to tag and search by it.
#   So neither repeats other (II.8, II.9).
#   Parser is package, at commit of `main` that `atlas.lock` holds.
#   `atlas.config` names repository and folder it lives in, since requirement reads no folder.
#   Import by path breaks wherever either folder moves (`PROVENANCE.md`, Reading through ricysoho).
#   `tallier`, which times acts of tag page, stands in same clone, at same commit.
#     So do `tailor`, which reads settings, and `glazier`, which saves files.
#     Atlas takes one package from one repository, so no requirement names them (`PROVENANCE.md`,
#         Reading through ricysoho).
#   `protobuf_serialization` of Status reads and writes exchange files of `suggester`.
#   Data one program writes and another reads is Protocol Buffers (CONTRIBUTOR.md, Data).
#   It is external concern, so package; `atlas.lock` pins it with each package it needs.

version = "0.17.0"
author = "Emmanuel M. Smith"
description = "Tag anything with gismu and lujvo, and find it again by gismu or English."
license = "Prosperity-3.0.0"
srcDir = "src"

requires "nim == 2.4.4"
requires "https://github.com/status-im/nim-protobuf-serialization"
requires "ricysoho#3bf6ab6792327ac7b9a133a7ad94b51859a1c684"
