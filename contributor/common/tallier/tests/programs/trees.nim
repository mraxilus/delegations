## Hold routine that compiler puts inline in each module that calls it, and in itself.
##   `worked.nim` calls it from its own module too, so program holds two bodies of one name.

{.experimental: "strictFuncs".}


type Tree* = object  ## Define tree, as list of branches.
  branches*: seq[Tree]


func height*(tree: Tree): int {.inline.} =
  ## Count levels of tree, by call of itself.
  for branch in tree.branches: result = max(result, height(branch))
  inc result


proc heightTwice*(tree: Tree): int = height(tree) + height(tree.branches[0])
  ## Count levels from this module.
