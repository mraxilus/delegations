# P05: Align each multivector to 16 bytes

**What it is.** One alignment pragma makes each multivector start on a multiple of 16 bytes. Its
size and every signature stay as at pin.

**What it is for.** Under `--mm:orc`, the default, a large `seq` of multivectors then starts on a
cache line. So each multivector touches no more lines than it fills. Work that mostly moves data
runs faster, as a sum. The products run in about the same time.

**What it costs.** A caller that places multivectors in memory of its own must start them on 16
bytes, as `alloc` does. Where it starts them 8 bytes in, the default build stops, and at pin it
runs. At cga5d under SSE2, `/ m` and `★ m` run up to ×1.10 of pin. Under AVX2, `-m` at rga3d reads
×1.15.

## Problem

At pin, a multivector aligns to 8 bytes at 64 bits, as its coefficients do. A processor moves memory
in lines of 64 bytes. A multivector that starts on a line touches the fewest lines it can, and one
that starts inside a line touches one more. A large `seq` of multivectors at pin starts 56 bytes
into a line, so each element touches one line more than it holds:

| Algebra | Floats | Bytes | Lines from a line start | Lines from 56 bytes in |
|---------|--------|-------|-------------------------|------------------------|
| rga3d | 8 | 64 | 1 | 2 |
| rga4d, cga4d | 16 | 128 | 2 | 3 |
| cga5d | 32 | 256 | 4 | 5 |

## Idea

- **Multivector.** At pin `Multivector` is the alias of `MultivectorOf` of all bases. A `when` in
  `MultivectorOf` gives that set alone the field `elements` with `{.align(16).}`. Every other
  basis-set type keeps the alignment of its coefficient. The `when` tests the set through `<=`,
  because `==` there adds a warning of a circular dependency.
- **Size.** A multivector still holds its 2^D coefficients alone. The smallest one holds 16 bytes,
  at rga2d and 32 bits, so none pads.
- **Each storage.** Each multivector starts on 16 bytes in a `seq`, a `ref`, a global, on the stack
  and in a block of `alloc`. `layout.nim` holds the size, the alignment and the address in each of
  them, and the alignment of `MultivectorScalars`.

## Alternatives

| Option | Why it lost |
|--------|-------------|
| 64 bytes, a whole line | Times as 16 bytes, but an AVX2 build stops in memory of `alloc` |
| 64 bytes under `gcDestructors` | Keeps a `seq` under `--mm:refc` valid, but not raw storage |
| 32 bytes | Starts 32 bytes into a line, and gains nothing on `-m` at some algebras |
| Leave it to P04 | P04 comes after P21, so the library for Nim 2 never gets it |

## Costs

- **Raw storage.** A caller that holds multivectors in memory of its own must start each block on 16
  bytes. Memory from `alloc`, `create` or `createU` does. Where a multivector starts 8 bytes into
  such a block, the default SSE2 build stops on an aligned move, and at pin the same program runs.
  The library at pin leaves memory management to the caller. `pga_visualiser`, the one importer in
  this repository, keeps no multivector in raw memory.
- **Other memory managers.** Under `--mm:refc`, `--mm:markAndSweep` or `-d:useMalloc`, a large `seq`
  starts inside a line, at pin and with this change. So the change gains nothing there.
- **Small sequences.** A `seq` of 2 to 4 KiB starts 16 bytes into a line, and 8 bytes at pin. One of
  1 to 2 KiB starts 16, 32 or 48 bytes in. So none of them gains a line. Of the smaller ones, only
  some start on a line. A probe on 2027-01-01 made 300 of each of 18 sizes, under Nim 2.4.4.
- **Slower at cga5d.** On the Xeon of model 167 under SSE2, `/ m` at cga5d reads ×1.06 of pin and
  `★ m` ×1.10. Under AVX2 there, `-m` at rga3d reads ×1.15 and `★ m` ×1.07. An alignment of 64
  bytes reads within ×0.06 of each one, so the width does not cause it. The cause is not isolated.
  On an Emerald Rapids Xeon under SSE2, 16 bytes also runs `/ m` and `★ m` at cga5d slower than pin.
  There, 64 bytes runs five of the seven operations at ×1.07 to ×1.11.
- **Objects of callers.** An object of a caller that holds a multivector beside other fields pads
  to the new alignment. With an `int32` on each side of a multivector at rga4d, it takes 160 bytes
  in place of 144. The type, its field and every signature stay. So a caller that lets the compiler
  place its multivectors does not migrate.
- **Unmeasured cores.** Each machine is an Intel Xeon. No measurement covers an AMD or ARM core.

## Open decisions

None. The Architect ruled on 2026-12-31 that this proposal goes in before P04, at 16 bytes, on
[the port as P21 (#2205)](https://github.com/mraxilus/delegations/issues/2205) (#2205D2 a). An
earlier ruling held it behind P04, as D14 b of
[the list of decisions (#921)](https://github.com/mraxilus/delegations/issues/921). The limit of
16 bytes, D13 b, stands.

## Landing

- **P12, P14, P17 and P18.** They go in with this proposal, before P21. None of them edits the same
  line.
- **P21, `nimony-port`.** The port leaves this alignment out. The allocator of Nimony starts each
  block at 16 bytes already, and Nimony has no form that aligns one set of a type alone.
- **P14, `typed-sums`.** The two gains add. A sum at cga5d needs both, as Evidence shows.
- **P04, `basis-set-forms`.** It replaces the same type definition, and aligns every basis-set type
  to the largest power of two that divides its bytes, at most 16. So it gives the whole set the same
  alignment, and quotes the line of this proposal. The law of `layout.nim` on `MultivectorScalars`
  then goes, since P04 aligns that type by its count.
- **Float width.** The alignment is 16 bytes at both widths.

## Evidence

### Offsets

A probe of addresses reads where each build puts the first element of a large `seq`. The offset
inside a line is the same in every algebra and instruction set. The probe read these offsets at
pin `d9be8ae` on 2026-10-04, and a run by hand at pin `28f4e11` on 2026-10-13 read them again:

| Alignment | Offset of first element inside its line |
|-----------|-----------------------------------------|
| Natural, as pin | 56 bytes |
| 16 bytes | 0 bytes |
| 32 bytes | 32 bytes |
| 64 bytes | 0 bytes |

The source of the pinned compiler gives the cause. A `seq` puts its data after a field of 8
bytes, padded to the alignment of its element. Up to 16 bytes, the allocator returns a large block
48 bytes into a line. So the data starts at byte 56 at pin, and at byte 64 under 16 bytes. Above
16 bytes, the allocator first moves the block up to the alignment, here a line start. The data
then starts 32 or 64 bytes past it.

So 16 bytes guarantees only an offset of 0, 16, 32 or 48 bytes, and a large `seq` starts on a line
by the way of the allocator. On 2026-12-31, at pin `681633c` and rga4d, a probe read these offsets
of a `seq` of 1 024:

| Build | Pin | This change |
|-------|----:|------------:|
| `--mm:orc`, `--mm:arc` | 56 | 0 |
| `--mm:refc`, `--mm:markAndSweep` | 16 | 16 |
| `-d:useMalloc` | 24 | 32 |

Under `--mm:refc`, `m + n` takes 4.68 ns at pin and with the change, in three runs.

### Laws

`layout.nim` holds at rga2d, rga3d, rga4d, cga4d and cga5d, at 64 and at 32 bits. A run by hand on
2026-12-31 also held it there under `--mm:orc`, `--mm:arc` and `--mm:refc`, each with SSE2 and with
AVX2. Two laws hold what an alignment of 16 bytes alone does not promise:

- **Raw memory.** A block of 1 024 multivectors starts 48 bytes into a line, and must still start on
  the alignment of the type. A copy at 64 bytes fails the law of `alignof` first, and fails this one
  too where the first is taken out.
- **A large `seq`** starts on a line. At pin that law fails, at 56 bytes. It holds under `--mm:orc`
  and `--mm:arc` with the allocator of Nim, and is out of the build elsewhere.

### Timing

`timing.nim` holds 1 024 multivectors in a `seq`, and pairs element i with element (7i + 3) mod
1 024. It times each operation in a procedure of its own, as the median nanoseconds for each object
over 41 rounds. On 2026-12-31 a Xeon of family 6 model 167, `linux amd64, 4 cores`, ran five
alternating runs of pin `681633c` and of this change, on one pinned core. Each cell gives the range
of the ratio to pin over rga3d, rga4d, cga4d and cga5d.

| Operation | SSE2 | AVX2 | AVX-512 |
|-----------|------|------|---------|
| `m + n` | ×0.51 to ×0.82 | ×0.35 to ×0.77 | ×0.50 to ×0.81 |
| `-m` | ×0.87 to ×0.94 | ×0.81 to ×1.15 | ×0.89 to ×0.96 |
| `/ m` | ×0.87 to ×1.06 | ×0.60 to ×0.77 | ×0.78 to ×1.00 |
| `★ m` | ×0.91 to ×1.10 | ×0.67 to ×1.07 | ×0.96 to ×0.97 |
| `m ∙ n` | ×0.96 to ×1.01 | ×0.80 to ×1.01 | ×0.88 to ×0.97 |
| `m ∧ n` | ×0.97 to ×1.00 | ×0.98 to ×1.00 | ×1.00 |
| `m ⟑ n` | ×1.00 to ×1.01 | ×0.96 to ×0.99 | ×0.98 to ×1.00 |

The gain is largest where an operation does little arithmetic for each byte that it moves.

- **With P14.** Under SSE2, these are the medians of a sum and of a negation, in nanoseconds, in
  runs of 2027-01-01:

  | Operation | Pin | This change | P14 alone | Both |
  |-----------|----:|------------:|----------:|-----:|
  | `m + n`, rga4d | 5.53 | 3.27 | 5.54 | 3.27 |
  | `m + n`, cga5d | 11.18 | 9.30 | 10.85 | 6.45 |
  | `-m`, rga4d | 4.88 | 4.62 | 3.61 | 2.58 |
  | `-m`, cga5d | 9.03 | 7.94 | 6.85 | 6.07 |

- **64 bytes.** On this machine it reads within ×0.12 of 16 bytes at each cell but one. There
  `m ∙ n` at cga5d under AVX2 reads ×1.18 of pin, and 16 bytes ×0.99.
- **32 bytes.** It gained nothing on `-m` at rga4d and cga4d under AVX2, nor on `m + n` and `-m`
  under AVX-512. The Emerald Rapids Xeon timed it on 2026-10-04.
- **Other machines.** Two other Xeons timed 64 bytes at pin `d9be8ae`, on 2026-10-03 and
  2026-10-04. There `m + n` read ×0.70 to ×0.88 of pin. At all cells but two, 16 bytes read within
  ×0.10 of 64.
- **Weight of one ratio.** The time of one operation moves with the layout of its storage, so one
  ratio inside the range of its runs is weak evidence.
- **The evaluation.** The bench aligns its own pools and results, so the evaluation shows only what
  intermediates inside the library gain. On 2027-01-01 it moves no function, and each claim passes.
  Its 88 measurands at rga3d and the 171 at cga4d read ×1.00. The 111 at rga4d read ×1.00 to
  ×1.01, and the 211 at cga5d ×0.96 to ×1.01. `timing.nim` exits zero when it runs, so its
  figures never guard.
