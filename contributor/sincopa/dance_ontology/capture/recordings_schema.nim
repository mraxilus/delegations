## Declare messages of `recordings.proto` as Nim types, for suite that holds `recordings` to them.
##   Nothing that ships imports this: `recordings` reads and writes same bytes in page too.

{.experimental: "strictFuncs".}

import
  protobuf_serialization, protobuf_serialization/files/type_generator


export protobuf_serialization


import_proto3 "recordings.proto"
