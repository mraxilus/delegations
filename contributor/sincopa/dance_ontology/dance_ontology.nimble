# Package description read by Atlas and nimble; requirements live here (Article II.8).
#   Model takes standard library alone: it derives what project exists to understand (II.8).
#   Body simulation shares nothing with model, on purpose.
#   Tallier measures what pages and programs cost, and is folder of this repository.
#     Requirement pins commit of `main`, and `nim.cfg` names path Atlas restores it to.

version = "0.2.3"
author = "Emmanuel M. Smith"
description = "Executable ontology of partner dance frames, with drawings, the Explorer and body " &
    "simulation."
license = "Prosperity-3.0.0"
srcDir = "src"

requires "nim == 2.4.4"
requires "tallier#8492b38ea83e1af8410c1d86cfe7e0f7b895a0a9"
