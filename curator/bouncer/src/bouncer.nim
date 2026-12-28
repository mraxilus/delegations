## Check each identifier against its type, as TypeID over UUID; library umbrella.
##   `uuids.nim` holds 128 bits of RFC 9562, their text, and maker of each UUIDv7.
##   `typeids.nim` holds TypeID of specification 0.3.0: prefix of type, then those bits in base32.
##     Type declares its prefix, as `{.typeid: "user".}`, so `TypeId[User]` is keyed by type.
##       So identifier of one type where other is asked fails build.
##     Text read at run time is checked against type it should hold (`flaw`, `toTypeId`).
##   No import of `src/` reaches sibling project (`LUT_REACHES_BY_PROJECT` of `imports.nim` of
##       overseer).
##     Koch compiles it with no search path to any package.
##     So package requires compiler alone, as crier does.
##   Cost: each project that imports this umbrella takes `std/times` and `std/sysrand` too.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import ./bouncer/[typeids, uuids]

export typeids, uuids
