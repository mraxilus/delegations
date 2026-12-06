# Provenance

| Field   | Value |
|---------|-------|
| Harness | Claude Code |
| Author  | Claude |
| Date    | 2026-12-06 |
| Style   | CONSTITUTION.md and STYLE.md, followed. |
| Rules   | 237d62992298dca8 |
| Review  | **Unreviewed.** Nothing here has been read line by line by a human. |

Origin: a curator project, from the brief of the Architect and the rulings on #1016. It holds the
renderer of findings, which prints each finding of a tool in one of the two forms of STYLE.md §3.
The renderer came from `curator/knoller`, which prints through it. There is no vendored source.

## Package

**Crier is a nimble package that requires its compiler and nothing else.** `src/crier.nim` is the
umbrella, and the modules sit under `src/crier/`. So knoller, the checker and a repository other
than this one can each use it. No rule of crier reads the layout of this repository, and crier
imports no module of knoller.

**Knoller, `audit` and `koch.nim` reach crier by a relative import, as `audit` reaches knoller.**
Koch compiles the three projects as one program from each checkout. A sibling project imported by
its path is not a package, so it needs no requirement and no lock.

- Rejected: Atlas with `requires "crier#<commit>"` in `knoller.nimble`. Koch compiles knoller, so
  koch and the suites of `audit` would each need a `--path` to the clone. The requirement also
  names a commit of `main` that changed the folder of crier, and a project that opens in a pull
  request has none.
- Cost: koch compiles crier, so the pin of crier is the pin of `audit`. The `toolchain.nim` of
  `audit` reports a pin that differs, as it does for knoller.
- Cost: an import of knoller leaves its `src/` for crier. So an install that copies the folder of
  knoller alone lacks crier. Atlas clones the whole repository, so a project that requires knoller
  through Atlas gets crier at the same commit (`curator/knoller/PROVENANCE.md`, Package).

**Each import of crier is the standard library, or a module inside `src/`.** An import that leaves
`src/` reaches a sibling project, which an install of the package does not carry. So the renderer
never depends on knoller, which depends on it. Verified by `suites/test_imports.nim`, which reads
each import of each module under `src/`. Each path must name the standard library or a file inside
`src/`.

**Each build of crier fails on an unused import, as each build of knoller does.** `nim.cfg` at the
root of the package makes the warning `UnusedImport` an error. The compiler reads `nim.cfg` in each
directory above its project file. So the flag reaches the suite that testament runs, and one suite
that runs alone.

- Cost: a build of `koch`, of knoller and of the suites of `curator/audit` reads no configuration
  here. So an unused import in crier fails the suite of crier alone, which `koch check` runs
  whenever crier changes.
