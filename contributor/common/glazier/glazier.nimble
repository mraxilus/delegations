# Package description read by Atlas and nimble; requirements live here (Article II.8).
#   Standard library only, so package installs anywhere its compiler does (II.8).
#   Libraries of system that parts link stand in `tools/build.nim`, by verb `system`.
#   `tests/probes.nim` alone imports tallier, profiler of this repository, so feature requires it.
#     Project that requires glazier takes no feature, so it neither clones tallier nor names it.
#     Requirement gives address of repository, since name of package would need override in each
#         such project (`PROVENANCE.md`, Dependencies).

version = "0.18.2"
author = "Emmanuel M. Smith"
description = "Parts of window, so one core serves browser page and desktop window alike."
license = "Prosperity-3.0.0"
srcDir = "src"

requires "nim == 2.4.4"

feature "probes":
  requires "https://github.com/mraxilus/delegations#4ae5eea20d05e59f7a115f4dacf06c230a6d930d"
