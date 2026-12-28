# Package description read by Atlas and nimble; requirements live here (Article II.8).
#   Standard library only, so package installs anywhere its compiler does (II.8).
#   Libraries of system that parts link stand in `tools/build.nim`, by verb `system`.

version = "0.2.0"
author = "Emmanuel M. Smith"
description = "Parts of window, so one core serves browser page and desktop window alike."
license = "Prosperity-3.0.0"
srcDir = "src"

requires "nim == 2.4.4"
