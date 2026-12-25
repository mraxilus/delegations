# Package description read by Atlas and nimble; requirements live here (Article II.8).
#   Lojban is read through `ricysoho`, sibling project of this repository.
#   Parser exists to read grammar of lojban, and this project to judge what grammar cannot see.
#   So neither repeats other (II.8, II.9).
#   Parser is package, at commit of `main` that `atlas.lock` holds.
#   `atlas.config` names repository and folder it lives in, since requirement reads no folder.

version = "0.1.0"
author = "Emmanuel M. Smith"
description = "Judge meaning of lojban text that its grammar cannot see."
license = "Prosperity-3.0.0"
srcDir = "src"

requires "nim == 2.4.4"
requires "ricysoho#c025499a1f6689cd73c5b17e1cc390eea05bda40"
