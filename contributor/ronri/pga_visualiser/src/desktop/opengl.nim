## Bind subset of OpenGL 3.3 core visualiser uses.
##
## Driver is depended on rather than derived, as windowing is: external.
##   Only entry points called are declared.
##   Declarations import through header, so C compiler resolves every prototype and enum.
## Linux links entry points directly, through prototypes that `GL_GLEXT_PROTOTYPES` asks for.
##   Its libGL exports every core symbol.
## Windows exports those of OpenGL 1.1 alone, and driver of machine holds rest.
##   So each declaration is pointer there, which `loadEntries` asks driver for.
##   Cost: C compiler checks no prototype there, and holds same declarations on Linux.
## Enumerants are written as literals rather than imported.
##   Values are fixed by OpenGL specification and never renumbered.
##
## Desktop-only; unreachable from browser build. See PROVENANCE.md's "Render Paths".

{.experimental: "strictFuncs".}



#[ Binding Configuration ]#

when not defined(windows):
  const HEADER = "<GL/gl.h>"  ## Name header every declaration below imports through.

  # Ask header for prototypes above OpenGL 1.1, and link loader.
  #   Here rather than in project config.
  #     So every binary importing this module builds without extra flags.
  {.passC: "-DGL_GLEXT_PROTOTYPES".}
  {.passL: "-lGL".}
  {.pragma: entry, header: HEADER, sideEffect.}

  proc loadEntries*() = discard
    ## Find nothing, since linker found each entry point.
else:
  import ./sdl3

  proc entryFound(name: cstring): pointer =
    ## Ask driver for entry point; stop where it has none, since no frame draws without it.
    result = sdl3.glGetProcAddress(name)
    doAssert result != nil, "OpenGL 3.3 must stand on this machine; got no `" & $name & "`."

  # Compiler puts name of each entry where `"0"` stands, and gathers these calls in one loader.
  {.pragma: entry, dynlib: entryFound("0"), sideEffect, stdcall.}

  proc loadEntries*() {.importc: "nimLoadProcs0", sideEffect.}
    ## Find each entry point that program calls, once context stands.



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

when not defined(windows):
  type Sync* {.header: HEADER, importc: "GLsync".} = pointer
    ## Define mark in work of GPU, which `clientWaitSync` waits for.
    ##   C++ turns no plain pointer into type of header, so this one names it.
else:
  type Sync* = pointer  ## Define mark in work of GPU, where no header names its type.


const  #  Mirror OpenGL's flags and enumerants that this module passes.
  COLOR_BUFFER_BIT* = 0x00004000'u32
  DEPTH_BUFFER_BIT* = 0x00000100'u32
  DEPTH_TEST* = 0x0B71'u32
  RASTERIZER_DISCARD* = 0x8C89'u32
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
  SYNC_GPU_COMMANDS_COMPLETE* = 0x9117'u32
  SYNC_FLUSH_COMMANDS_BIT* = 0x00000001'u32
  FALSE* = 0'u8
  TRUE* = 1'u8



#[ Foreign Declarations ]#

# Import OpenGL entry points one to one; see OpenGL reference for each.
# Mark every binding `sideEffect`.
#   Compiler assumes imported body is pure, so `func` calling one would compile.
#   Marked, only `proc` may reach effects, which is what makes `func` mean anything here.
proc clearColor*(red, green, blue, alpha: Float) {.entry, importc: "glClearColor".}
  ## Set colour `clear` fills colour buffer with.

proc clear*(mask: Bitfield) {.entry, importc: "glClear".}
  ## Clear buffers named by `mask` to their set values.

proc viewport*(x, y: Int; width, height: Sizei) {.entry, importc: "glViewport".}
  ## Map clip space onto window rectangle at `x`, `y` of given size.

proc enable*(capability: Enum) {.entry, importc: "glEnable".}
  ## Turn capability on.

proc disable*(capability: Enum) {.entry, importc: "glDisable".}
  ## Turn capability off.

proc isEnabled*(capability: Enum): Boolean {.entry, importc: "glIsEnabled".}
  ## Tell whether capability is on.

proc blendFunc*(source, destination: Enum) {.entry, importc: "glBlendFunc".}
  ## Set how fragment colour blends with what is already drawn.

proc depthFunc*(function: Enum) {.entry, importc: "glDepthFunc".}
  ## Set comparison depth test passes on.

proc depthMask*(flag: Boolean) {.entry, importc: "glDepthMask".}
  ## Say whether depth writes land.

proc lineWidth*(width: Float) {.entry, importc: "glLineWidth".}
  ## Set width `LINES` rasterise at, hint most targets clamp to one pixel.

proc getString*(name: Enum): cstring {.entry, importc: "glGetString".}
  ## Read driver string named by `name`, e.g. `VERSION`.

proc pixelStorei*(name: Enum, parameter: Int) {.entry, importc: "glPixelStorei".}
  ## Set pixel transfer parameter, e.g. pack alignment for readback.

proc readPixels*(
  x, y: Int; width, height: Sizei; format, kind: Enum; pixels: pointer
) {.entry, importc: "glReadPixels".}
  ## Read framebuffer rectangle into `pixels`.

proc genFramebuffers*(count: Sizei, framebuffers: ptr Uint) {.entry, importc: "glGenFramebuffers".}
  ## Create `count` framebuffer objects into `framebuffers`.

proc bindFramebuffer*(target: Enum, framebuffer: Uint) {.entry, importc: "glBindFramebuffer".}
  ## Make framebuffer current on `target`, or window's own at zero.

proc genRenderbuffers*(count: Sizei, renderbuffers: ptr Uint)
  {.entry, importc: "glGenRenderbuffers".}
  ## Create `count` renderbuffer objects into `renderbuffers`.

proc bindRenderbuffer*(target: Enum, renderbuffer: Uint) {.entry, importc: "glBindRenderbuffer".}
  ## Make renderbuffer current on `target`.

proc renderbufferStorageMultisample*(
  target: Enum, samples: Sizei, format: Enum; width, height: Sizei
) {.entry, importc: "glRenderbufferStorageMultisample".}
  ## Give current renderbuffer storage of this size, with `samples` to each pixel.

proc framebufferRenderbuffer*(target, attachment, kind: Enum; renderbuffer: Uint)
  {.entry, importc: "glFramebufferRenderbuffer".}
  ## Attach renderbuffer to current framebuffer.

proc checkFramebufferStatus*(target: Enum): Enum {.entry, importc: "glCheckFramebufferStatus".}
  ## Read whether current framebuffer can be drawn on.

proc blitFramebuffer*(
  x_from, y_from, x_from_end, y_from_end, x_to, y_to, x_to_end, y_to_end: Int;
  mask: Bitfield, filter: Enum
) {.entry, importc: "glBlitFramebuffer".}
  ## Copy rectangle of framebuffer read into one drawn, averaging samples where one end has none.

proc genVertexArrays*(count: Sizei, arrays: ptr Uint) {.entry, importc: "glGenVertexArrays".}
  ## Create `count` vertex array objects into `arrays`.

proc bindVertexArray*(array_object: Uint) {.entry, importc: "glBindVertexArray".}
  ## Make vertex array current, or none at zero.

proc genBuffers*(count: Sizei, buffers: ptr Uint) {.entry, importc: "glGenBuffers".}
  ## Create `count` buffer objects into `buffers`.

proc bindBuffer*(target: Enum, buffer: Uint) {.entry, importc: "glBindBuffer".}
  ## Make buffer current on `target`.

proc bufferData*(target: Enum, size: Sizeiptr, data: pointer, usage: Enum)
  {.entry, importc: "glBufferData".}
  ## Upload `size` bytes from `data` into current buffer, with usage hint.

proc vertexAttribPointer*(
  index: Uint, size: Int, kind: Enum, normalized: Boolean, stride: Sizei, offset: pointer
) {.entry, importc: "glVertexAttribPointer".}
  ## Aim attribute at its components within current buffer.

proc enableVertexAttribArray*(index: Uint) {.entry, importc: "glEnableVertexAttribArray".}
  ## Turn attribute `index` on for current vertex array.

proc vertexAttribDivisor*(index: Uint, divisor: Uint) {.entry, importc: "glVertexAttribDivisor".}
  ## Advance attribute `index` once per `divisor` instances, not per vertex.

proc drawArraysInstanced*(mode: Enum, first: Int, count: Sizei, instances: Sizei)
  {.entry, importc: "glDrawArraysInstanced".}
  ## Draw `count` vertices from `first`, `instances` times over.

proc drawArrays*(mode: Enum, first: Int, count: Sizei) {.entry, importc: "glDrawArrays".}
  ## Draw `count` vertices from `first`.

proc createShader*(kind: Enum): Uint {.entry, importc: "glCreateShader".}
  ## Create empty shader stage of `kind`.

proc shaderSource*(shader: Uint, count: Sizei, sources: ptr cstring, lengths: ptr Int)
  {.entry, importc: "glShaderSource".}
  ## Set shader's source strings.

proc compileShader*(shader: Uint) {.entry, importc: "glCompileShader".}
  ## Compile shader from its source.

proc getShaderiv*(shader: Uint, name: Enum, parameters: ptr Int) {.entry, importc: "glGetShaderiv".}
  ## Read shader parameter `name` into `parameters`.

proc getShaderInfoLog*(shader: Uint, capacity: Sizei, length: ptr Sizei, log: ptr Char)
  {.entry, importc: "glGetShaderInfoLog".}
  ## Read shader's compile log into `log`, up to `capacity` bytes.

proc deleteShader*(shader: Uint) {.entry, importc: "glDeleteShader".}
  ## Delete shader stage.

proc createProgram*(): Uint {.entry, importc: "glCreateProgram".}
  ## Create empty program.

proc attachShader*(program, shader: Uint) {.entry, importc: "glAttachShader".}
  ## Attach compiled stage to program.

proc bindAttribLocation*(program, index: Uint; name: cstring)
  {.entry, importc: "glBindAttribLocation".}
  ## Bind attribute `name` to location `index`, as program's next link takes it.

proc linkProgram*(program: Uint) {.entry, importc: "glLinkProgram".}
  ## Link program's attached stages.

proc getAttribLocation*(program: Uint, name: cstring): Int {.entry, importc: "glGetAttribLocation".}
  ## Find attribute `name` in linked program; GL answers -1 where absent.

proc getProgramiv*(program: Uint, name: Enum, parameters: ptr Int)
  {.entry, importc: "glGetProgramiv".}
  ## Read program parameter `name` into `parameters`.

proc getProgramInfoLog*(program: Uint, capacity: Sizei, length: ptr Sizei, log: ptr Char)
  {.entry, importc: "glGetProgramInfoLog".}
  ## Read program's link log into `log`, up to `capacity` bytes.

proc useProgram*(program: Uint) {.entry, importc: "glUseProgram".}
  ## Make program current for drawing.

proc getUniformLocation*(program: Uint, name: cstring): Int
  {.entry, importc: "glGetUniformLocation".}
  ## Find uniform `name` in program; GL answers -1 where absent.

proc uniformMatrix4fv*(location: Int, count: Sizei, transpose: Boolean, value: ptr Float)
  {.entry, importc: "glUniformMatrix4fv".}
  ## Set matrix uniform from `count` matrices at `value`.

proc uniform1f*(location: Int, value: Float) {.entry, importc: "glUniform1f".}
  ## Set float uniform.

proc uniform1i*(location: Int, value: Int) {.entry, importc: "glUniform1i".}
  ## Set `int` uniform.

proc uniform3f*(location: Int; x, y, z: Float) {.entry, importc: "glUniform3f".}
  ## Set three-float uniform.

proc fenceSync*(condition: Enum, flags: Bitfield): Sync {.entry, importc: "glFenceSync".}
  ## Set mark behind every command so far, which GPU passes once those are done.

proc clientWaitSync*(mark: Sync, flags: Bitfield, nanoseconds: uint64): Enum
  {.entry, importc: "glClientWaitSync".}
  ## Wait until GPU has passed mark, or that long; report which came first.

proc deleteSync*(mark: Sync) {.entry, importc: "glDeleteSync".}
  ## Forget mark.
