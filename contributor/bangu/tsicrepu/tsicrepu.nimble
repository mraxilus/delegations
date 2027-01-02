# Package description read by Atlas and nimble; requirements live here (Article II.8).
#   `ricysoho` is sibling project that parses lojban, and owns NIF that this project writes.
#   Library takes from it header of NIF and table of pairs that open word, so it copies neither.
#   Page takes shared style of lojban pages from it (#1605).
#   Suites read written leaves and text through it.
#   Same clone holds `glazier`, whose `saves` keeps what programs write, and `tallier`.
#   `protobuf_serialization` reads and writes model that learns, and speech that teaches it.
#   Parser is package, at commit of `main` that `atlas.lock` holds.
#   `atlas.config` names repository and folder it lives in, since requirement reads no folder.

version = "0.2.0"
author = "Emmanuel M. Smith"
description = "Write lojban speech as syllables, for parser to read."
license = "Prosperity-3.0.0"
srcDir = "src"

requires "nim == 2.4.4"
requires "https://github.com/status-im/nim-protobuf-serialization"
requires "ricysoho#3bf6ab6792327ac7b9a133a7ad94b51859a1c684"
