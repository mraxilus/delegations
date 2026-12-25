# Package description read by Atlas and nimble; requirements live here (Article II.8).
#   Standard library only, so package installs anywhere its compiler does (II.8).
#   `tools/tally.nim` alone imports tallier, profiler of this repository, so feature requires it.
#     Project that requires knoller takes no feature, so it neither clones tallier nor names it.
#     Requirement gives address of repository, since name of package would need override in each
#         such project (`PROVENANCE.md`, Stages of one run).

version = "0.12.1"
author = "Emmanuel M. Smith"
description = "Fixers and checks of Nim source."
license = "Prosperity-3.0.0"
srcDir = "src"
installExt = @["nim"]
bin = @["knoller"]

requires "nim == 2.4.4"

feature "tally":
  requires "https://github.com/mraxilus/delegations#be1af8de42567af8c942fadaf449083bb44f2f61"
