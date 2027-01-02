# Align multivector to 16 bytes

At pin, a multivector aligns to 8 bytes, as its coefficients do at 64 bits. A large `seq` of them
then starts 56 bytes into a 64-byte cache line. So each multivector of a line or more touches one
line more than it holds. This change aligns a multivector to 16 bytes. A large `seq` then starts on
a line, under `--mm:orc` and `--mm:arc` with the allocator of Nim. `alloc` aligns each block to 16
bytes too, so raw storage of a caller stays valid. No multivector pads, because the smallest one
holds 16 bytes, at rga2d and 32 bits.

At pin, `Multivector` is the alias of `MultivectorOf` of all bases. So this change aligns that
set alone, through a `when` in the type definition, and every other basis-set type keeps its
alignment. P04, `basis-set-forms`, replaces the same type definition, and aligns every set by its
count, to at most the same 16 bytes. It lands after this change, so it then quotes this one.

The `when` asks whether `B` holds every basis, through `<=`. A test through `==` depends on the
`==` over `Multivector` that this module declares later, and the compiler then warns of a circular
dependency.

## Edit `pga/multivectors.nim`

```nim
  MultivectorOf*[B: static Bases] = object  ## TODO: Document.
    elements: array[B.card, Coefficient]  ## TODO: Document.
```

```nim
  MultivectorOf*[B: static Bases] = object  ## TODO: Document.
    when {Basis.scalar..Basis.scalarAnti} <= B:  # `==` here warns of circular dependency.
      elements {.align(16).}: array[B.card, Coefficient]
        # Align whole set to 16 bytes, as `alloc` does. Large `seq` then starts on cache line,
        #   under `--mm:orc` and `--mm:arc` with allocator of Nim.
        #   No set pads, since smallest holds 16 bytes; more would break raw storage under AVX.
    else:
      elements: array[B.card, Coefficient]  ## TODO: Document.
```
