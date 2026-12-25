# Package description read by Atlas and nimble; requirements live here (Article II.8).
#   Standard library only, so package installs anywhere its compiler does (II.8).

version = "0.11.10"
author = "Emmanuel M. Smith"
description = "Fixers and checks of Nim source."
license = "Prosperity-3.0.0"
srcDir = "src"
installExt = @["nim"]
bin = @["knoller"]

requires "nim == 2.4.4"
