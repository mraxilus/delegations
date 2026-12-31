## Declare message of `packets.proto` as Nim type.
##   `import_proto3` generates it at compile time, and suite alone reads and writes it.
##     Board and recorder write and read same bytes by `packets.nim`, which allocates nothing.
##   Own module, since generator names type by its message, as `packets` does too.
##   Cost: generated type carries no doc of its own; schema documents each field.

{.experimental: "strictFuncs".}

import protobuf_serialization, protobuf_serialization/files/type_generator


export protobuf_serialization


import_proto3 "packets.proto"
