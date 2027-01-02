# Package description read by Atlas and nimble; requirements live here (Article II.8).

version = "0.2.25"
author = "Emmanuel M. Smith"
description = "Benchmark and gap list of pga against Lengyel's hand-rolled reference."
license = "Prosperity-3.0.0"
srcDir = "src"

# PGA library is subject this project measures, so it is dependency rather than copy
#   (Article II.8). It lives inside replications repository rather than at its root.
#   That repository carries no nimble file, so lock pins commit, and requirement repeats it.
#   `nim.cfg` names path Atlas restores it to. Pin follows library's head, as Architect
#   instructed. Every pull request says which commit it measured and whether that is
#   head.
# Compiler is pinned by release. Release 2.4.0 is first whose lexer holds seven operators
#   library's head spells. See PROVENANCE.md, Dependencies.
requires "nim == 2.4.4"
requires "https://gitlab.com/mraxilus/replications#681633c"

# Tallier is profiler of this repository, which `batches` and driver import (Article II.8).
#   `atlas.config` maps its name to its folder.
requires "tallier#49140aefc6367d9301ac1fac6248d9cdd03a9828"
