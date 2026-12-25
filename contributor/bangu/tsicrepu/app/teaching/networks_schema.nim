## Declare messages of `network.proto` as Nim types, which `import_proto3` generates.
{.experimental: "strictFuncs".}

import protobuf_serialization, protobuf_serialization/files/type_generator


import_proto3 "network.proto"
