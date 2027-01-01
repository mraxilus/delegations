# Package description read by Atlas and nimble; requirements live here (Article II.8).
#   Tallier measures each stage of works, for page, terminal and suites (`app/`, `tests/`).
#     Tallier is package here, at commit that `atlas.lock` holds.
#     Requirement reads no folder, so `atlas.config` names repository and folder of tallier.
#     Clone of tallier holds crier too, which prints findings of terminal.
#     Clone of tallier holds knoller too, whose pool of threads draws poster of terminal.
#     Clone of tallier holds glazier too, which checks shown words of page.
#       It writes that poster as PNG file too.
#     Clone of tallier holds tailor too, which reads settings and lines of page.
#     Clone of tallier holds bouncer too, which checks identifier of each view.
#     Clone of tallier holds ricysoho too, whose parser one suite runs over Lojban of page.
#     So `nim.cfg` names folder of each project that clone of tallier serves.
#   Library in `src/` imports none of it, so project that copies `teacher.nim` needs no package.

version = "0.5.2"
author = "Emmanuel M. Smith"
description = "Domain-neutral worked example of every mechanism audit enforces."
license = "Prosperity-3.0.0"
srcDir = "src"

requires "nim == 2.4.4"
requires "tallier#e178e765da2ab67b9f77ef521d3a88c62d3651da"
