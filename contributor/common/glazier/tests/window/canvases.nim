## Open windows for suites, read back what stands in them, and spoil what program can set there.
##   Suites of textures and of panes share it.

{.experimental: "strictFuncs".}

import std/[importutils, options, os, strutils]

import ../../src/glazier/[extents, opengl, sdl3, textures, windows]

privateAccess(Texture)  # Spoiling sets what OpenGL draws with, by names that card gave.


const  #  Fix window and ground under its pictures.
  TITLE = "Glazier under test"
  GROUND* = 0xFF_604020'u32  ## Hold colour of ground, with red in its lowest byte.
  NEVER = 0x0200'u32  ## Name test of depth or stencil that nothing passes, i.e. `GL_NEVER`.
  SETTINGS = {
    CURRENT_PROGRAM: 1, PIXEL_UNPACK_BUFFER_BINDING: 1, SAMPLER_BINDING: 1, TEXTURE_BINDING_2D: 1,
    UNPACK_ALIGNMENT: 1, UNPACK_ROW_LENGTH: 1, UNPACK_SKIP_PIXELS: 1, UNPACK_SKIP_ROWS: 1,
    ARRAY_BUFFER_BINDING: 1, VERTEX_ARRAY_BINDING: 1, POLYGON_MODE: 2, VIEWPORT: 4,
    SCISSOR_BOX: 4, COLOR_WRITEMASK: 4, DRAW_FRAMEBUFFER_BINDING: 1, BLEND_SRC_RGB: 1,
    BLEND_DST_RGB: 1, BLEND_SRC_ALPHA: 1, BLEND_DST_ALPHA: 1, BLEND_EQUATION_RGB: 1,
    BLEND_EQUATION_ALPHA: 1,
    0x8CAA'u32: 1,  # `GL_READ_FRAMEBUFFER_BINDING`.
  }  ## List settings that hold numbers, each with count of them.
  CAPABILITIES* = [
    0x809E'u32, 0x809F,  # That is `GL_SAMPLE_ALPHA_TO_COVERAGE`, and `GL_SAMPLE_ALPHA_TO_ONE`.
    BLEND, COLOR_LOGIC_OP, CULL_FACE, DEPTH_TEST, FRAMEBUFFER_SRGB, RASTERIZER_DISCARD,
    SAMPLE_COVERAGE, SAMPLE_MASK, STENCIL_TEST,
  ]  ## List what program can turn on, and what would then hide drawing or turn its light.

let SCALE* = getEnv("GLAZIER_SCALE", "1").parseFloat
  ## Hold scale of screen, as `tools/window.nim` set it.


when not defined(windows):
  # Count rooms that card gives, by routine that linker takes before that of library.
  {.passC: "-D_GNU_SOURCE".}
  let NEXT {.header: "<dlfcn.h>", importc: "RTLD_NEXT".}: pointer
    ## Name each library after this program, where search for routine begins.

  var ROOMS_GIVEN* = 0  ## Count them; global, since OpenGL calls with no room for it.

  type Unwritten {.nodecl, importc: "const void*".} = pointer
    ## Define pointer that routine only reads through, as header spells it.

  proc symbolOf(library: pointer, name: cstring): pointer {.header: "<dlfcn.h>", importc: "dlsym".}
    ## Find routine that library after this program holds under name.


  proc giveRoom(
    target: uint32;
    level, form: int32;
    width, height: int32;
    border: int32;
    format, kind: uint32;
    pixels: Unwritten
  ) {.cdecl, exportc: "glTexImage2D".} =
    ## Count room, then have OpenGL give it.
    inc ROOMS_GIVEN
    let own = NEXT.symbolOf("glTexImage2D")
    cast[proc (
      target: uint32; level, form: int32; width, height: int32; border: int32;
      format, kind: uint32; pixels: Unwritten
    ) {.cdecl.}](own)(target, level, form, width, height, border, format, kind, pixels)


func noise*(count: int): seq[uint32] =
  ## Give picture of this many pixels, none like its neighbour, as that of page has them.
  for k in 1..count: result.add uint32(k) * 2654435761'u32 shr 8

func opaque*(pixel: uint32): uint32 = pixel or 0xFF000000'u32
  ## Give pixel without its alpha, as window holds it.


proc open*(): Window =
  ## Open window with its ground, and stop where system gives none.
  var opened = openWindow(TITLE, (640, 400))
  doAssert opened.isSome, "Window must open; got `" & failure() & "`."
  result = move opened.get
  clearColor(0x20 / 255, 0x40 / 255, 0x60 / 255, 1)
  let drawn = result.sizeDrawn
  viewport(0, 0, int32(drawn.width), int32(drawn.height))
  clear(COLOR_BUFFER_BIT)


proc readBack*(window: Window): seq[uint32] =
  ## Read whole window, first row at top.
  let (width, height) = window.sizeDrawn
  var rows = newSeq[uint32](width * height)
  readPixels(0, 0, int32(width), int32(height), RGBA, UNSIGNED_BYTE, addr rows[0])
  for row in countdown(height - 1, 0): result.add rows[row*width..<(row+1)*width]


proc toLaid*(frame: Frame): FrameLaid =
  ## Give box of layout that takes these pixels of screen.
  (
    float(frame.x) / SCALE, float(frame.y) / SCALE,
    float(frame.width) / SCALE, float(frame.height) / SCALE,
  )


func countApart*(
  got: seq[uint32], width: int, frame: Frame, pixels: openArray[uint32] = []
): tuple[inside, outside: int] =
  ## Count pixels of box that part from these, and those around it that lost their ground.
  ##   Box is not looked into where no pixels are given.
  for i, pixel in got:
    let (x, y) = (i mod width - frame.x, i div width - frame.y)
    if x in 0..<frame.width and y in 0..<frame.height:
      if len(pixels) > 0 and pixel != pixels[frame.width*y+x].opaque: inc result.inside
    elif pixel != GROUND: inc result.outside

proc addressed*[P: proc](name: cstring, kind: typedesc[P]): P = cast[P](glGetProcAddress(name))
  ## Give call of OpenGL that glazier does not bind, by its name.


proc openCanvas*(window: Window, samples: Sizei): Uint =
  ## Make canvas of program over ground, as large as window, with depth and stencil.
  ##   Window has neither samples nor stencil, so no setting of them could spoil drawing there.
  let drawn = window.sizeDrawn
  var rooms: array[2, Uint]
  genFramebuffers(1, addr result)
  genRenderbuffers(2, addr rooms[0])
  bindFramebuffer(FRAMEBUFFER, result)
  for i, (form, attachment) in [(0x8C43'u32, COLOR_ATTACHMENT0), (0x88F0'u32, 0x821A'u32)]:
    # First is `GL_SRGB8_ALPHA8`, and second `GL_DEPTH24_STENCIL8` at `GL_DEPTH_STENCIL_ATTACHMENT`.
    bindRenderbuffer(RENDERBUFFER, rooms[i])
    renderbufferStorageMultisample(
      RENDERBUFFER, samples, form, Sizei(drawn.width), Sizei(drawn.height)
    )
    framebufferRenderbuffer(FRAMEBUFFER, attachment, RENDERBUFFER, rooms[i])
  doAssert checkFramebufferStatus(FRAMEBUFFER) == FRAMEBUFFER_COMPLETE, "Canvas must be whole."
  clear(COLOR_BUFFER_BIT or DEPTH_BUFFER_BIT)


proc settings*(): seq[Int] =
  ## Read each setting that drawing could move, at first units of textures and at current one.
  var values: array[4, Int]
  getIntegerv(ACTIVE_TEXTURE, addr values[0])
  let unit = Enum(values[0])
  for at in [unit, TEXTURE0, TEXTURE0 + 1, TEXTURE0 + 2]:
    activeTexture(at)
    for (name, count) in SETTINGS:
      getIntegerv(name, addr values[0])
      for i in 0..<count: result.add values[i]
  activeTexture(unit)
  result.add [Int(unit), Int(isEnabled(SCISSOR_TEST))]
  for capability in CAPABILITIES: result.add Int(isEnabled(capability))
  for buffer in 0'u32..1'u32:
    result.add Int(addressed(
      "glIsEnabledi", proc (capability: Enum, buffer: Uint): Boolean {.stdcall.}
    )(BLEND, buffer))


proc spoil*(other: Texture) =
  ## Set all that would shear next picture, hide it, or colour it, and let `other` be current.
  var buffer, sampler: Uint
  genBuffers(1, addr buffer)
  bindBuffer(PIXEL_UNPACK_BUFFER, buffer)
  bufferData(PIXEL_UNPACK_BUFFER, 64, nil, STATIC_DRAW)
  for (name, value) in {
    UNPACK_ALIGNMENT: 8'i32, UNPACK_ROW_LENGTH: 70'i32, UNPACK_SKIP_PIXELS: 2'i32,
    UNPACK_SKIP_ROWS: 1'i32,
  }: pixelStorei(name, value)
  addressed("glGenSamplers", proc (count: Sizei, samplers: ptr Uint) {.stdcall.})(1, addr sampler)
  for unit in [TEXTURE0, TEXTURE0 + 3]:  # Unit that stays current is not first one.
    activeTexture(unit)
    bindTexture(TEXTURE_2D, other.texture)
    bindSampler(unit - TEXTURE0, sampler)
  useProgram(other.program)
  bindVertexArray(other.vertices)
  viewport(3, 4, 50, 60)

  # Turn everything on, with answer that hides picture or turns its light.
  for capability in CAPABILITIES: enable(capability)
  depthFunc(NEVER)
  blendFunc(0, 0)  # That is `GL_ZERO` twice, so all that is drawn turns black.
  blendEquationSeparate(0x8008, 0x800B)  # That is `GL_MAX`, and `GL_FUNC_REVERSE_SUBTRACT`.
  addressed("glStencilFunc", proc (function: Enum, value: Int, mask: Uint) {.stdcall.})(NEVER, 0, 1)
  addressed("glLogicOp", proc (operation: Enum) {.stdcall.})(0x150A)  # That is `GL_INVERT`.
  addressed("glPolygonMode", proc (face, mode: Enum) {.stdcall.})(0x0408, 0x1B01)  # Lines alone.
  addressed("glSampleCoverage", proc (value: Float, is_turned: Boolean) {.stdcall.})(0, FALSE)
  addressed("glSampleMaski", proc (word: Uint, mask: Bitfield) {.stdcall.})(0, 0)


template refusal*(body: untyped): string =
  ## Give words by which body is refused, and none where it is not.
  var said = ""
  try: body
  except AssertionDefect as failed: said = failed.msg
  said
