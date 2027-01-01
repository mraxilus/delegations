## Bind part of OpenGL 3.3 core that window draws through, one to one.
##   Driver is depended on, since it is external (Article II.8).
##   Linux links each call straight, through prototypes that `GL_GLEXT_PROTOTYPES` asks for.
##     Its libGL exports every call of core.
##   Windows exports those of OpenGL 1.1 alone, and driver of machine holds rest.
##     So each one is pointer there, which `loadEntries` asks driver for.
##     Cost: C compiler checks no prototype there, and holds same declarations on Linux.
##   Numbers are written here again, since authority never changes one (OpenGL 3.3, 2010).
##   Import it under short name, as `import glazier/opengl as gl`, since its words are plain ones.

{.experimental: "strictFuncs".}


when defined(js):
  {.error: "Page draws through WebGL of its browser; import `glazier/opengl` for program alone.".}

when not defined(windows):
  const HEADER = "<GL/gl.h>"  ## Name header that declarations below come through.

  # Ask header for prototypes past OpenGL 1.1, and link library, for each program that imports this.
  {.passC: "-DGL_GLEXT_PROTOTYPES".}
  {.passL: "-lGL".}
  {.pragma: entry, header: HEADER, sideEffect.}
else:
  import ./sdl3


  proc entryFound(name: cstring): pointer =
    ## Ask driver for call; stop where it has none, since context of OpenGL 3.3 promises each one.
    result = sdl3.glGetProcAddress(name)
    doAssert result != nil, "OpenGL 3.3 must stand on this machine; got no `" & $name & "`."

  # Compiler puts name of each call where `"0"` stands, and gathers them in loader of that number.
  {.pragma: entry, dynlib: entryFound("0"), sideEffect, stdcall.}

  proc loadEntriesMade() {.sideEffect, importc: "nimLoadProcs0".}
    ## Run that loader.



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
  BLEND* = 0x0BE2'u32
  BLEND_SRC_RGB* = 0x80C9'u32
  BLEND_DST_RGB* = 0x80C8'u32
  BLEND_SRC_ALPHA* = 0x80CB'u32
  BLEND_DST_ALPHA* = 0x80CA'u32
  BLEND_EQUATION_RGB* = 0x8009'u32
  BLEND_EQUATION_ALPHA* = 0x883D'u32
  FUNC_ADD* = 0x8006'u32
  ONE* = 1'u32
  MULTISAMPLE* = 0x809D'u32
  PROGRAM_POINT_SIZE* = 0x8642'u32
  SRC_ALPHA* = 0x0302'u32
  ONE_MINUS_SRC_ALPHA* = 0x0303'u32
  LESS* = 0x0201'u32
  ARRAY_BUFFER* = 0x8892'u32
  ARRAY_BUFFER_BINDING* = 0x8894'u32
  DYNAMIC_DRAW* = 0x88E8'u32
  STATIC_DRAW* = 0x88E4'u32
  STREAM_DRAW* = 0x88E0'u32
  FLOAT_TYPE* = 0x1406'u32
  UNSIGNED_BYTE* = 0x1401'u32
  SHORT* = 0x1402'u32
  UNSIGNED_SHORT* = 0x1403'u32
  RED* = 0x1903'u32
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
  LINEAR* = 0x2601'i32
  CLAMP_TO_EDGE* = 0x812F'i32
  TEXTURE_2D* = 0x0DE1'u32
  TEXTURE0* = 0x84C0'u32
  TEXTURE_MIN_FILTER* = 0x2801'u32
  TEXTURE_WRAP_S* = 0x2802'u32
  TEXTURE_WRAP_T* = 0x2803'u32
  RGBA* = 0x1908'u32
  RGBA8* = 0x8058'i32
  R8* = 0x8229'i32
  CULL_FACE* = 0x0B44'u32
  COLOR_LOGIC_OP* = 0x0BF2'u32
  FRAMEBUFFER_SRGB* = 0x8DB9'u32
  RASTERIZER_DISCARD* = 0x8C89'u32
  SAMPLE_ALPHA_TO_COVERAGE* = 0x809E'u32
  SAMPLE_ALPHA_TO_ONE* = 0x809F'u32
  SAMPLE_COVERAGE* = 0x80A0'u32
  SAMPLE_MASK* = 0x8E51'u32
  COLOR* = 0x1800'u32
  SCISSOR_TEST* = 0x0C11'u32
  SCISSOR_BOX* = 0x0C10'u32
  COLOR_WRITEMASK* = 0x0C23'u32
  STENCIL_TEST* = 0x0B90'u32
  PIXEL_UNPACK_BUFFER* = 0x88EC'u32
  UNPACK_ALIGNMENT* = 0x0CF5'u32
  UNPACK_ROW_LENGTH* = 0x0CF2'u32
  UNPACK_SKIP_ROWS* = 0x0CF3'u32
  UNPACK_SKIP_PIXELS* = 0x0CF4'u32
  FRONT_AND_BACK* = 0x0408'u32
  FILL* = 0x1B02'u32
  POLYGON_MODE* = 0x0B40'u32
  VIEWPORT* = 0x0BA2'u32
  MAX_TEXTURE_SIZE* = 0x0D33'u32
  ACTIVE_TEXTURE* = 0x84E0'u32
  CURRENT_PROGRAM* = 0x8B8D'u32
  DRAW_FRAMEBUFFER_BINDING* = 0x8CA6'u32
  PIXEL_UNPACK_BUFFER_BINDING* = 0x88EF'u32
  SAMPLER_BINDING* = 0x8919'u32
  TEXTURE_BINDING_2D* = 0x8069'u32
  VERTEX_ARRAY_BINDING* = 0x85B5'u32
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

proc enablei*(capability: Enum, buffer: Uint) {.entry, importc: "glEnablei".}
  ## Turn capability on for one buffer that program draws in.

proc disablei*(capability: Enum, buffer: Uint) {.entry, importc: "glDisablei".}
  ## Turn capability off for one buffer.

proc isEnabledi*(capability: Enum, buffer: Uint): Boolean {.entry, importc: "glIsEnabledi".}
  ## Read whether capability is on for one buffer.

proc polygonMode*(face, mode: Enum) {.entry, importc: "glPolygonMode".}
  ## Say how triangles are drawn: as `FILL`, or as their edges or corners alone.

proc isEnabled*(capability: Enum): Boolean {.entry, importc: "glIsEnabled".}
  ## Read whether capability is on.

proc getIntegerv*(name: Enum, values: ptr Int) {.entry, importc: "glGetIntegerv".}
  ## Read numbers that OpenGL holds under name: one, or as many as that name has.

proc blendFunc*(source, destination: Enum) {.entry, importc: "glBlendFunc".}
  ## Set how fragment colour blends with what is already drawn.

proc blendFuncSeparate*(source_rgb, destination_rgb, source_alpha, destination_alpha: Enum)
  {.entry, importc: "glBlendFuncSeparate".}
  ## Set how fragment blends, light and alpha each by itself.

proc blendEquationSeparate*(rgb, alpha: Enum) {.entry, importc: "glBlendEquationSeparate".}
  ## Set what is done with both parts of blend, e.g. `FUNC_ADD`.

proc colorMaski*(buffer: Uint; red, green, blue, alpha: Boolean)
  {.entry, importc: "glColorMaski".}
  ## Say which lights of one buffer writes land in.

proc clearBufferfv*(buffer: Enum, index: Int, values: ptr Float)
  {.entry, importc: "glClearBufferfv".}
  ## Fill one buffer of current framebuffer with these values.

proc scissor*(x, y: Int; width, height: Sizei) {.entry, importc: "glScissor".}
  ## Set box outside of which nothing is drawn, once `SCISSOR_TEST` is on.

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

proc deleteFramebuffers*(count: Sizei, framebuffers: ptr Uint)
  {.entry, importc: "glDeleteFramebuffers".}
  ## Delete `count` framebuffer objects.

proc framebufferTexture2D*(target, attachment, kind: Enum; texture: Uint; level: Int)
  {.entry, importc: "glFramebufferTexture2D".}
  ## Let current framebuffer draw into texture.

proc genRenderbuffers*(count: Sizei, renderbuffers: ptr Uint)
  {.entry, importc: "glGenRenderbuffers".}
  ## Create `count` renderbuffer objects into `renderbuffers`.

proc bindRenderbuffer*(target: Enum, renderbuffer: Uint) {.entry, importc: "glBindRenderbuffer".}
  ## Make renderbuffer current on `target`.

proc renderbufferStorageMultisample*(
  target: Enum; samples: Sizei; format: Enum; width, height: Sizei
) {.entry, importc: "glRenderbufferStorageMultisample".}
  ## Give current renderbuffer storage of this size, with `samples` to each pixel.

proc framebufferRenderbuffer*(target, attachment, kind: Enum; renderbuffer: Uint)
  {.entry, importc: "glFramebufferRenderbuffer".}
  ## Attach renderbuffer to current framebuffer.

proc checkFramebufferStatus*(target: Enum): Enum {.entry, importc: "glCheckFramebufferStatus".}
  ## Read whether current framebuffer can be drawn on.

proc blitFramebuffer*(
  x_from, y_from, x_from_end, y_from_end, x_to, y_to, x_to_end, y_to_end: Int;
  mask: Bitfield;
  filter: Enum
) {.entry, importc: "glBlitFramebuffer".}
  ## Copy rectangle of framebuffer read into one drawn, averaging samples where one end has none.

proc genVertexArrays*(count: Sizei, arrays: ptr Uint) {.entry, importc: "glGenVertexArrays".}
  ## Create `count` vertex array objects into `arrays`.

proc bindVertexArray*(array_object: Uint) {.entry, importc: "glBindVertexArray".}
  ## Make vertex array current, or none at zero.

proc deleteVertexArrays*(count: Sizei, arrays: ptr Uint) {.entry, importc: "glDeleteVertexArrays".}
  ## Delete `count` vertex array objects.

proc genBuffers*(count: Sizei, buffers: ptr Uint) {.entry, importc: "glGenBuffers".}
  ## Create `count` buffer objects into `buffers`.

proc deleteBuffers*(count: Sizei, buffers: ptr Uint) {.entry, importc: "glDeleteBuffers".}
  ## Delete `count` buffer objects.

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

proc genTextures*(count: Sizei, textures: ptr Uint) {.entry, importc: "glGenTextures".}
  ## Create `count` texture objects into `textures`.

proc deleteTextures*(count: Sizei, textures: ptr Uint) {.entry, importc: "glDeleteTextures".}
  ## Delete `count` texture objects.

proc activeTexture*(unit: Enum) {.entry, importc: "glActiveTexture".}
  ## Make unit of textures current, as `TEXTURE0`.

proc bindTexture*(target: Enum, texture: Uint) {.entry, importc: "glBindTexture".}
  ## Make texture current on `target` of current unit, or none at zero.

proc bindSampler*(unit, sampler: Uint) {.entry, importc: "glBindSampler".}
  ## Let sampler decide how unit reads its texture, or texture itself at zero.

proc texParameteri*(target, name: Enum; value: Int) {.entry, importc: "glTexParameteri".}
  ## Set one parameter of current texture, e.g. how it is smoothed.

proc texImage2D*(
  target: Enum;
  level, form: Int;
  width, height: Sizei;
  border: Int;
  format, kind: Enum;
  pixels: pointer
) {.entry, importc: "glTexImage2D".}
  ## Give current texture new room of this size, and pixels in it.

proc texSubImage2D*(
  target: Enum; level, x, y: Int; width, height: Sizei; format, kind: Enum; pixels: pointer
) {.entry, importc: "glTexSubImage2D".}
  ## Write pixels into room that current texture has.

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

proc deleteProgram*(program: Uint) {.entry, importc: "glDeleteProgram".}
  ## Delete program.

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

proc uniform2i*(location: Int; x, y: Int) {.entry, importc: "glUniform2i".}
  ## Set uniform of two `int`.

proc uniform4i*(location: Int; x, y, z, w: Int) {.entry, importc: "glUniform4i".}
  ## Set uniform of four `int`.

proc uniform3f*(location: Int; x, y, z: Float) {.entry, importc: "glUniform3f".}
  ## Set three-float uniform.

proc fenceSync*(condition: Enum, flags: Bitfield): Sync {.entry, importc: "glFenceSync".}
  ## Set mark behind every command so far, which GPU passes once those are done.

proc clientWaitSync*(mark: Sync, flags: Bitfield, nanoseconds: uint64): Enum
  {.entry, importc: "glClientWaitSync".}
  ## Wait until GPU has passed mark, or that long; report which came first.

proc deleteSync*(mark: Sync) {.entry, importc: "glDeleteSync".}
  ## Forget mark.



#[ Loading ]#

proc loadEntries*() =
  ## Find each call that program makes, once context stands; `openWindow` does so.
  ##   Linker found each one on Linux already.
  ##   Compiler writes loader only where program makes some call, so one is made here.
  when defined(windows):
    loadEntriesMade()
    doAssert getString(VERSION) != nil, "OpenGL must be current here; got no version of it."
