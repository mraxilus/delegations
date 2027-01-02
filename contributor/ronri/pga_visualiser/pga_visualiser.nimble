# Package description read by Atlas and nimble; requirements live here (Article II.8).

version = "0.1.43"
author = "Emmanuel M. Smith"
description = "Interactive visualiser of rigid geometric algebra objects and operations."
license = "Prosperity-3.0.0"
srcDir = "src"

# PGA library is derived subject this project exists to exercise.
#   So it is dependency rather than copy (Article II.8).
#   It lives inside replications repository rather than at its root.
#   That repository carries no nimble file.
#     So requirement pins commit, and `nim.cfg` names path Atlas restores it to.
# Compiler is pinned by release: 2.4.4.
#   It is patch release of 2.4 series.
#     That series first lexes seven operator characters (Nim pull request 26074).
#     Library's head spells its operators with them.
#   See PROVENANCE.md, Dependencies and vendoring.
# Tallier stands in this repository, and its clone holds glazier too, which opens window.
#   So one requirement serves both, and `nim.cfg` names folder of each.
requires "nim == 2.4.4"
requires "https://gitlab.com/mraxilus/replications#681633c"
requires "tallier#9d8d4635b3d73061a8aee0ff0bdd8a04ac8838f8"
