## Bind subset of OpenGL 3.3 core visualiser uses.
##
## Driver is depended on rather than derived, as windowing is: external.
##   Only entry points called are declared.
##   Declarations import through header, so C compiler resolves every prototype and enum.
## Prototypes come from `GL_GLEXT_PROTOTYPES`, which links entry points directly.
##   Holds on Linux, where libGL exports every core symbol.
##   TODO: Fetch entry points through `SDL_GL_GetProcAddress` elsewhere.
##     Would turn each declaration into loaded function pointer.
##     Deferred until visualiser needs to leave Linux.
## Enumerants are written as literals rather than imported.
##   Values are fixed by OpenGL specification and never renumbered.
##
## Desktop-only; unreachable from browser build. See PROVENANCE.md's "Render Paths".

{.experimental: "strictFuncs".}



#[ Binding Configuration ]#

const HEADER = "<GL/gl.h>"  ## Name header every declaration below imports through.

# Ask header for prototypes above OpenGL 1.1, and link loader.
#   Here rather than in project config.
#     So every binary importing this module builds without extra flags.
{.passC: "-DGL_GLEXT_PROTOTYPES".}
{.passL: "-lGL".}



#[ Type Definitions ]#

type  #  Define mirrors of scalar types of OpenGL.
  Bitfield* = uint32  ## Define mirror of `GLbitfield`.
  Boolean* = uint8  ## Define mirror of `GLboolean`.
  Char* = char  ## Define mirror of `GLchar`.
  Enum* = uint32  ## Define mirror of `GLenum`.
  Float* = float32  ## Define mirror of `GLfloat`.
  Int* = int32  ## Define mirror of `GLint`.
  Sizei* = int32  ## Define mirror of `GLsizei`.
  Sizeiptr* = int  ## Define mirror of `GLsizeiptr`.
  Uint* = uint32  ## Define mirror of `GLuint`.


const  #  Mirror OpenGL's flags and enumerants that this module passes.
  COLOR_BUFFER_BIT* = 0x00004000'u32
  DEPTH_BUFFER_BIT* = 0x00000100'u32
  DEPTH_TEST* = 0x0B71'u32
  BLEND* = 0x0BE2'u32
  MULTISAMPLE* = 0x809D'u32
  PROGRAM_POINT_SIZE* = 0x8642'u32
  SRC_ALPHA* = 0x0302'u32
  ONE_MINUS_SRC_ALPHA* = 0x0303'u32
  LESS* = 0x0201'u32
  ARRAY_BUFFER* = 0x8892'u32
  DYNAMIC_DRAW* = 0x88E8'u32
  STATIC_DRAW* = 0x88E4'u32
  FLOAT_TYPE* = 0x1406'u32
  UNSIGNED_BYTE* = 0x1401'u32
  RGB* = 0x1907'u32
  PACK_ALIGNMENT* = 0x0D05'u32
  TRIANGLES* = 0x0004'u32
  TRIANGLE_STRIP* = 0x0005'u32
  LINES* = 0x0001'u32
  POINTS* = 0x0000'u32
  VERTEX_SHADER* = 0x8B31'u32
  FRAGMENT_SHADER* = 0x8B30'u32
  COMPILE_STATUS* = 0x8B81'u32
  LINK_STATUS* = 0x8B82'u32
  FRAMEBUFFER* = 0x8D40'u32
  READ_FRAMEBUFFER* = 0x8CA8'u32
  DRAW_FRAMEBUFFER* = 0x8CA9'u32
  RENDERBUFFER* = 0x8D41'u32
  COLOR_ATTACHMENT0* = 0x8CE0'u32
  DEPTH_ATTACHMENT* = 0x8D00'u32
  FRAMEBUFFER_COMPLETE* = 0x8CD5'u32
  RGB8* = 0x8051'u32
  DEPTH_COMPONENT24* = 0x81A6'u32
  NEAREST* = 0x2600'u32
  VERSION* = 0x1F02'u32
  FALSE* = 0'u8
  TRUE* = 1'u8



#[ Foreign Declarations ]#

# Import OpenGL entry points one to one; see OpenGL reference for each.
# Mark every binding `sideEffect`.
#   Compiler assumes imported body is pure, so `func` calling one would compile.
#   Marked, only `proc` may reach effects, which is what makes `func` mean anything here.
proc clearColor*(red, green, blue, alpha: Float)
  {.importc: "glClearColor", header: HEADER, sideEffect.}
  ## Set colour `clear` fills colour buffer with.

proc clear*(mask: Bitfield) {.sideEffect, header: HEADER, importc: "glClear".}
  ## Clear buffers named by `mask` to their set values.

proc viewport*(x, y: Int; width, height: Sizei)
  {.importc: "glViewport", header: HEADER, sideEffect.}
  ## Map clip space onto window rectangle at `x`, `y` of given size.

proc enable*(capability: Enum) {.sideEffect, header: HEADER, importc: "glEnable".}
  ## Turn capability on.

proc disable*(capability: Enum) {.sideEffect, header: HEADER, importc: "glDisable".}
  ## Turn capability off.

proc blendFunc*(source, destination: Enum) {.sideEffect, header: HEADER, importc: "glBlendFunc".}
  ## Set how fragment colour blends with what is already drawn.

proc depthFunc*(function: Enum) {.sideEffect, header: HEADER, importc: "glDepthFunc".}
  ## Set comparison depth test passes on.

proc depthMask*(flag: Boolean) {.sideEffect, header: HEADER, importc: "glDepthMask".}
  ## Say whether depth writes land.

proc lineWidth*(width: Float) {.sideEffect, header: HEADER, importc: "glLineWidth".}
  ## Set width `LINES` rasterise at, hint most targets clamp to one pixel.

proc getString*(name: Enum): cstring {.sideEffect, header: HEADER, importc: "glGetString".}
  ## Read driver string named by `name`, e.g. `VERSION`.

proc pixelStorei*(name: Enum, parameter: Int)
  {.importc: "glPixelStorei", header: HEADER, sideEffect.}
  ## Set pixel transfer parameter, e.g. pack alignment for readback.

proc readPixels*(
  x, y: Int; width, height: Sizei; format, kind: Enum; pixels: pointer
) {.sideEffect, header: HEADER, importc: "glReadPixels".}
  ## Read framebuffer rectangle into `pixels`.

proc genFramebuffers*(count: Sizei, framebuffers: ptr Uint)
  {.importc: "glGenFramebuffers", header: HEADER, sideEffect.}
  ## Create `count` framebuffer objects into `framebuffers`.

proc bindFramebuffer*(target: Enum, framebuffer: Uint)
  {.importc: "glBindFramebuffer", header: HEADER, sideEffect.}
  ## Make framebuffer current on `target`, or window's own at zero.

proc genRenderbuffers*(count: Sizei, renderbuffers: ptr Uint)
  {.importc: "glGenRenderbuffers", header: HEADER, sideEffect.}
  ## Create `count` renderbuffer objects into `renderbuffers`.

proc bindRenderbuffer*(target: Enum, renderbuffer: Uint)
  {.importc: "glBindRenderbuffer", header: HEADER, sideEffect.}
  ## Make renderbuffer current on `target`.

proc renderbufferStorageMultisample*(
  target: Enum, samples: Sizei, format: Enum; width, height: Sizei
) {.sideEffect, header: HEADER, importc: "glRenderbufferStorageMultisample".}
  ## Give current renderbuffer storage of this size, with `samples` to each pixel.

proc framebufferRenderbuffer*(target, attachment, kind: Enum; renderbuffer: Uint)
  {.importc: "glFramebufferRenderbuffer", header: HEADER, sideEffect.}
  ## Attach renderbuffer to current framebuffer.

proc checkFramebufferStatus*(target: Enum): Enum
  {.importc: "glCheckFramebufferStatus", header: HEADER, sideEffect.}
  ## Read whether current framebuffer can be drawn on.

proc blitFramebuffer*(
  x_from, y_from, x_from_end, y_from_end, x_to, y_to, x_to_end, y_to_end: Int;
  mask: Bitfield, filter: Enum
) {.sideEffect, header: HEADER, importc: "glBlitFramebuffer".}
  ## Copy rectangle of framebuffer read into one drawn, averaging samples where one end has none.

proc genVertexArrays*(count: Sizei, arrays: ptr Uint)
  {.importc: "glGenVertexArrays", header: HEADER, sideEffect.}
  ## Create `count` vertex array objects into `arrays`.

proc bindVertexArray*(array_object: Uint)
  {.importc: "glBindVertexArray", header: HEADER, sideEffect.}
  ## Make vertex array current, or none at zero.

proc genBuffers*(count: Sizei, buffers: ptr Uint)
  {.importc: "glGenBuffers", header: HEADER, sideEffect.}
  ## Create `count` buffer objects into `buffers`.

proc bindBuffer*(target: Enum, buffer: Uint) {.sideEffect, header: HEADER, importc: "glBindBuffer".}
  ## Make buffer current on `target`.

proc bufferData*(target: Enum, size: Sizeiptr, data: pointer, usage: Enum)
  {.importc: "glBufferData", header: HEADER, sideEffect.}
  ## Upload `size` bytes from `data` into current buffer, with usage hint.

proc vertexAttribPointer*(
  index: Uint, size: Int, kind: Enum, normalized: Boolean, stride: Sizei, offset: pointer
) {.sideEffect, header: HEADER, importc: "glVertexAttribPointer".}
  ## Aim attribute at its components within current buffer.

proc enableVertexAttribArray*(index: Uint)
  {.importc: "glEnableVertexAttribArray", header: HEADER, sideEffect.}
  ## Turn attribute `index` on for current vertex array.

proc vertexAttribDivisor*(index: Uint, divisor: Uint)
  {.importc: "glVertexAttribDivisor", header: HEADER, sideEffect.}
  ## Advance attribute `index` once per `divisor` instances, not per vertex.

proc drawArraysInstanced*(mode: Enum, first: Int, count: Sizei, instances: Sizei)
  {.importc: "glDrawArraysInstanced", header: HEADER, sideEffect.}
  ## Draw `count` vertices from `first`, `instances` times over.

proc drawArrays*(mode: Enum, first: Int, count: Sizei)
  {.importc: "glDrawArrays", header: HEADER, sideEffect.}
  ## Draw `count` vertices from `first`.

proc createShader*(kind: Enum): Uint {.sideEffect, header: HEADER, importc: "glCreateShader".}
  ## Create empty shader stage of `kind`.

proc shaderSource*(shader: Uint, count: Sizei, sources: ptr cstring, lengths: ptr Int)
  {.importc: "glShaderSource", header: HEADER, sideEffect.}
  ## Set shader's source strings.

proc compileShader*(shader: Uint) {.sideEffect, header: HEADER, importc: "glCompileShader".}
  ## Compile shader from its source.

proc getShaderiv*(shader: Uint, name: Enum, parameters: ptr Int)
  {.importc: "glGetShaderiv", header: HEADER, sideEffect.}
  ## Read shader parameter `name` into `parameters`.

proc getShaderInfoLog*(shader: Uint, capacity: Sizei, length: ptr Sizei, log: ptr Char)
  {.importc: "glGetShaderInfoLog", header: HEADER, sideEffect.}
  ## Read shader's compile log into `log`, up to `capacity` bytes.

proc deleteShader*(shader: Uint) {.sideEffect, header: HEADER, importc: "glDeleteShader".}
  ## Delete shader stage.

proc createProgram*(): Uint {.sideEffect, header: HEADER, importc: "glCreateProgram".}
  ## Create empty program.

proc attachShader*(program, shader: Uint) {.sideEffect, header: HEADER, importc: "glAttachShader".}
  ## Attach compiled stage to program.

proc bindAttribLocation*(program, index: Uint; name: cstring)
  {.sideEffect, header: HEADER, importc: "glBindAttribLocation".}
  ## Bind attribute `name` to location `index`, as program's next link takes it.

proc linkProgram*(program: Uint) {.sideEffect, header: HEADER, importc: "glLinkProgram".}
  ## Link program's attached stages.

proc getAttribLocation*(program: Uint, name: cstring): Int
  {.sideEffect, header: HEADER, importc: "glGetAttribLocation".}
  ## Find attribute `name` in linked program; GL answers -1 where absent.

proc getProgramiv*(program: Uint, name: Enum, parameters: ptr Int)
  {.importc: "glGetProgramiv", header: HEADER, sideEffect.}
  ## Read program parameter `name` into `parameters`.

proc getProgramInfoLog*(program: Uint, capacity: Sizei, length: ptr Sizei, log: ptr Char)
  {.importc: "glGetProgramInfoLog", header: HEADER, sideEffect.}
  ## Read program's link log into `log`, up to `capacity` bytes.

proc useProgram*(program: Uint) {.sideEffect, header: HEADER, importc: "glUseProgram".}
  ## Make program current for drawing.

proc getUniformLocation*(program: Uint, name: cstring): Int
  {.importc: "glGetUniformLocation", header: HEADER, sideEffect.}
  ## Find uniform `name` in program; GL answers -1 where absent.

proc uniformMatrix4fv*(location: Int, count: Sizei, transpose: Boolean, value: ptr Float)
  {.importc: "glUniformMatrix4fv", header: HEADER, sideEffect.}
  ## Set matrix uniform from `count` matrices at `value`.

proc uniform1f*(location: Int, value: Float) {.sideEffect, header: HEADER, importc: "glUniform1f".}
  ## Set float uniform.

proc uniform1i*(location: Int, value: Int) {.sideEffect, header: HEADER, importc: "glUniform1i".}
  ## Set `int` uniform.

proc uniform3f*(location: Int; x, y, z: Float)
  {.importc: "glUniform3f", header: HEADER, sideEffect.}
  ## Set three-float uniform.
