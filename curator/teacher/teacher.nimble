# Package description read by Atlas and nimble; requirements live here (Article II.8).
#   Tallier measures each stage of works, for page, terminal and suites (`app/`, `tests/`).
#     So it is package here, at commit that `atlas.lock` holds.
#     Requirement reads no folder, so `atlas.config` names repository and folder it lives in.
#   Library in `src/` imports none of it, so project that copies `teacher.nim` needs no package.

version = "0.3.0"
author = "Emmanuel M. Smith"
description = "Domain-neutral worked example of every mechanism audit enforces."
license = "Prosperity-3.0.0"
srcDir = "src"

requires "nim == 2.4.4"
requires "tallier#259228c0e3700e61c169ee749aa3f0f566e52277"
