# Package description read by Atlas and nimble; requirements live here (Article II.8).
#   Suites read written text through `ricysoho`, sibling project that parses lojban.
#   Library itself imports standard library alone, since it exists to hear lojban, not to parse it.
#   Parser is package, at commit of `main` that `atlas.lock` holds.
#   `atlas.config` names repository and folder it lives in, since requirement reads no folder.

version = "0.1.0"
author = "Emmanuel M. Smith"
description = "Write lojban speech as text by its sounds, for parser to read."
license = "Prosperity-3.0.0"
srcDir = "src"

requires "nim == 2.4.4"
requires "ricysoho#0133523efda7cca2d2849a35797dde1eb0ca1d26"
