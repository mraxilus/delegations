# Drop index checks of the operators module

`{.push boundChecks: off.}` stands before the operators, so no operator checks an index as it runs.
Each index there is a `Basis`, and each array there has a place for every `Basis`. So the type has
checked it, or the build has. `nim js` keeps the check of each such index at pin, and a product
at rga4d then calls it hundreds of times. No signature and no result changes.

The switch ends with the file, as each `push` of Nim does. So the checks of a caller stay.

## Edit `pga/operators.nim`

```nim
{.experimental: "strictFuncs".}
```

```nim
{.experimental: "strictFuncs".}
{.push boundChecks: off.}  # Each index is basis, so its type or build checked it.
```
