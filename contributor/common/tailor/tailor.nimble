# Package description read by Atlas and nimble; requirements live here (Article II.8).
#   Module takes standard library alone, so program that imports it installs nothing more.
#   Page of settings alone reads tags by `rictadni` and lojban by `ricysoho`, and probes alone count
#       by `tallier`. So feature requires all three, as `curator/knoller` requires its profiler.
#     They stand in one clone, since requirement gives address of repository.

version = "0.8.0"
author = "Emmanuel M. Smith"
description = "Let every way of input reach every action of program, alone or with another."
license = "Prosperity-3.0.0"
srcDir = "src"

requires "nim == 2.4.4"

feature "programs":
  requires "https://github.com/mraxilus/delegations#6a301be0f0c7216e59656eb8bf1d350bee86b06e"
