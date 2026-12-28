## Declare messages of `sessions.proto` as Nim types.
##   `import_proto3` generates them at compile time, and `sessions.nim` alone builds and reads them.
##   Own module, since generator names each type by its message: `Mark`, `Between` and `Lasting`
##       stand in `clocks`, `streams` and `spans` too.
##   `protobuf_serialization` of Status generates types, and reads and writes their bytes.
##     Protocol Buffers are external concern, and standard library reads none (Article II.8).
##   Cost: generated types carry no doc of their own; schema documents each message and field.

{.experimental: "strictFuncs".}

import
  protobuf_serialization, protobuf_serialization/files/type_generator,
  protobuf_serialization/std/enums


export enums, protobuf_serialization


import_proto3 "sessions.proto"
