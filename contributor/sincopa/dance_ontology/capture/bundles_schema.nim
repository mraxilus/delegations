## Declare message of `bundles.proto` as Nim type, for suite that holds `bundles` to it.
##   Nothing that ships imports this: `bundles` reads and writes same bytes through `forms`.

{.experimental: "strictFuncs".}

import protobuf_serialization, protobuf_serialization/files/type_generator


export protobuf_serialization


import_proto3 "bundles.proto"
