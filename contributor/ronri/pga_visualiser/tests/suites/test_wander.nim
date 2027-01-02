## Hold random script that page and window both walk (`tools/wander.nim`).

{.experimental: "strictFuncs".}

import std/[strutils, unittest]

import ../../tools/[alike, wander]


const
  SEEDS = 40  ## Read scripts of so many seeds.
  ACTS = ["chance", "click", "clicks", "key", "lift", "move", "over", "press", "rest", "shut",
    "state", "type", "wheel"]  ## Name each act that both drivers know and chance takes.



suite "Wander":
  test "one seed writes one script, and another seed another one":
    for seed in 1..SEEDS:
      check wander(seed, 5) == wander(seed, 5)
      check wander(seed, 5) != wander(seed + 1, 5)


  test "each script says that chance wrote it, and names as many states as asked":
    for seed in 1..SEEDS:
      let script = wander(seed, 7)
      check script.startsWith(MARK_CHANCE & "\t")
      check script.states.len == 7


  test "each line is an act that both sides know, with what it names":
    for seed in 1..SEEDS:
      for line in wander(seed, 10).strip.splitLines:
        let cells = line.split('\t')
        check cells[0] in ACTS
        if cells[0] in ["click", "over"]: check cells.len == 3
        elif cells[0] != MARK_CHANCE: check cells.len == 2 and cells[1].len > 0


  test "a list that a click or Enter can open is shut before the pointer acts again":
    for seed in 1..SEEDS:
      var is_listed = false
      for line in wander(seed, 10).strip.splitLines:
        if line.split('\t')[0] in ["click", "clicks", "move", "over", "press", "wheel"]:
          check not is_listed
        if line == "shut\tlist": is_listed = false
        elif line == "key\tEnter" or line.startsWith("click\t"): is_listed = true
        elif line.startsWith("lift"): is_listed = true


  test "a button that is pressed is let go before the next state":
    for seed in 1..SEEDS:
      var is_down = false
      for line in wander(seed, 10).strip.splitLines:
        if line.startsWith("press"):
          check not is_down
          is_down = true
        elif line.startsWith("lift"): is_down = false
        elif line.startsWith("state"): check not is_down
