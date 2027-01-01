# Drop index checks of the operators module

`{.push boundChecks: off.}` stands before the operators, so no line of the module checks an index as
it runs. `m[b]` turns each basis into a place of its type, and refuses a basis that the type lacks.
So no index can miss. `nim js` keeps the check of each such index at pin, and a product at rga4d
then calls it hundreds of times. No signature and no result changes.

The switch ends with the file, as each `push` of Nim does. So the checks of a caller stay. Its cost
is that an index of another type, as a plain `int`, goes unchecked in this module.

## Edit `pga/operators.nim`

```nim
{.experimental: "strictFuncs".}
```

```nim
{.experimental: "strictFuncs".}
{.push boundChecks: off.}  # `m[b]` fits each basis to its array. Cost: raw index goes unchecked.
```
