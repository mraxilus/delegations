## Borrow card from program that draws on it too: compile shaders, and put back each setting.
##   Internal of glazier: `textures.nim` and `panes.nim` draw through it, and no user imports it,
##       so its names can change with any version.
##   Program can so draw picture or pane between any two calls of its own.
##     Cost: some 60 calls of OpenGL for each of them.
##   Setting that no shader here depends on stays as it is, e.g. test of depth's function.

{.experimental: "strictFuncs".}

when defined(js):
  {.error: "Page has card of its own behind WebGL; import `glazier/cards` for program alone.".}

import ./[extents, opengl]


const  #  Say what card has to do and to leave.
  CAPABILITIES = [
    COLOR_LOGIC_OP, CULL_FACE, DEPTH_TEST, FRAMEBUFFER_SRGB, RASTERIZER_DISCARD,
    SAMPLE_ALPHA_TO_COVERAGE, SAMPLE_ALPHA_TO_ONE, SAMPLE_COVERAGE, SAMPLE_MASK, STENCIL_TEST,
  ]
    ## List what would hide drawing or turn its light, so each is off meanwhile.
    ##   Blending and scissor are left out, since user of this module sets both.
  BLENDINGS = [
    BLEND_SRC_RGB, BLEND_DST_RGB, BLEND_SRC_ALPHA, BLEND_DST_ALPHA, BLEND_EQUATION_RGB,
    BLEND_EQUATION_ALPHA,
  ]  ## List how light of two drawings adds up.
  UNPACKING = {
    UNPACK_ALIGNMENT: 1'i32, UNPACK_ROW_LENGTH: 0'i32, UNPACK_SKIP_PIXELS: 0'i32,
    UNPACK_SKIP_ROWS: 0'i32,
  }  ## List how card finds rows, each with what it has to be while pixels go there.
  UNITS* = 2  ## Count units of textures that are put back, from first one.

type Settings* = object  ## Define what program set, as it stood before.
  program, vertices, buffer, canvas, unit: Uint
  textures, samplers: array[UNITS, Uint]
  viewport, scissor: array[4, Int]
  modes: array[2, Int]  ## Hold how triangles are drawn; core holds one for both, and gives two.
  blendings: array[BLENDINGS.len, Uint]
  mask: array[4, Int]  ## Hold which lights of first buffer program draws.
  are_on: array[CAPABILITIES.len, bool]
  is_blending, is_cut: bool


proc read*(name: Enum): Uint =
  ## Read one number that OpenGL holds.
  var value: Int
  getIntegerv(name, addr value)
  Uint(value)



#[ Shaders ]#

proc compile(program: Uint, kind: Enum, source: string) =
  ## Compile one stage of shader into its program, and stop with words of driver where it fails.
  let shader = createShader(kind)
  var
    text = cstring(source)
    is_made: Int
  shaderSource(shader, 1, addr text, nil)
  compileShader(shader)
  getShaderiv(shader, COMPILE_STATUS, addr is_made)
  if is_made == 0:
    var log: array[1024, Char]
    getShaderInfoLog(shader, Sizei(log.len), nil, addr log[0])
    raiseAssert "Shader must compile; got `" & $cast[cstring](addr log[0]) & "`."
  attachShader(program, shader)
  deleteShader(shader)


proc initProgram*(vertex, fragment: string): Uint =
  ## Compile both stages of shader into program of card, and stop with words of driver if it fails.
  ##   No test can make two stages here that compile and do not link.
  result = createProgram()
  result.compile(VERTEX_SHADER, vertex)
  result.compile(FRAGMENT_SHADER, fragment)
  linkProgram(result)
  var is_linked: Int
  getProgramiv(result, LINK_STATUS, addr is_linked)
  if is_linked == 0:
    var log: array[1024, Char]
    getProgramInfoLog(result, Sizei(log.len), nil, addr log[0])
    raiseAssert "Shader must link; got `" & $cast[cstring](addr log[0]) & "`."



#[ Settings ]#

proc takeView*(settings: var Settings) =
  ## Read which part of canvas program draws on, for `view`, which changes nothing else.
  getIntegerv(VIEWPORT, addr settings.viewport[0])
  getIntegerv(SCISSOR_BOX, addr settings.scissor[0])
  settings.is_cut = isEnabled(SCISSOR_TEST) != FALSE


proc take*(settings: var Settings) =
  ## Read what program set; unit of textures that is current moves, until `putBack`.
  settings.takeView
  getIntegerv(POLYGON_MODE, addr settings.modes[0])
  getIntegerv(COLOR_WRITEMASK, addr settings.mask[0])
  settings.program = read(CURRENT_PROGRAM)
  settings.vertices = read(VERTEX_ARRAY_BINDING)
  settings.buffer = read(ARRAY_BUFFER_BINDING)
  settings.canvas = read(DRAW_FRAMEBUFFER_BINDING)
  settings.unit = read(ACTIVE_TEXTURE)
  for i in 0..<UNITS:
    activeTexture(TEXTURE0 + Enum(i))
    (settings.textures[i], settings.samplers[i]) = (read(TEXTURE_BINDING_2D), read(SAMPLER_BINDING))
  for i, name in BLENDINGS: settings.blendings[i] = read(name)
  for i, capability in CAPABILITIES: settings.are_on[i] = isEnabled(capability) != FALSE
  settings.is_blending = isEnabledi(BLEND, 0) != FALSE


proc takeCanvas*(settings: Settings) =
  ## Draw on canvas of program again, in those lights that it asked for.
  bindFramebuffer(DRAW_FRAMEBUFFER, settings.canvas)
  let mask = settings.mask
  colorMaski(0, Boolean(mask[0]), Boolean(mask[1]), Boolean(mask[2]), Boolean(mask[3]))


proc unview*(settings: Settings) =
  ## Draw on all of canvas that program drew on.
  let view = settings.viewport
  viewport(view[0], view[1], view[2], view[3])


proc uncut*(settings: Settings) =
  ## Cut drawing to what program cut it to, or to nothing.
  let cut = settings.scissor
  scissor(cut[0], cut[1], cut[2], cut[3])
  if settings.is_cut: enable(SCISSOR_TEST) else: disable(SCISSOR_TEST)


proc cut*(settings: Settings; left, top, right, foot: int; drawn: Extent) =
  ## Cut drawing to box on canvas so large, and to what program cut it to.
  ##   OpenGL counts rows from foot of canvas.
  var
    (first, last) = (left, right)
    (low, high) = (drawn.height - foot, drawn.height - top)
  if settings.is_cut:
    let own = settings.scissor
    (first, last) = (max(first, int(own[0])), min(last, int(own[0] + own[2])))
    (low, high) = (max(low, int(own[1])), min(high, int(own[1] + own[3])))
  enable(SCISSOR_TEST)
  scissor(Int(first), Int(low), Sizei(max(0, last - first)), Sizei(max(0, high - low)))


proc putBack*(settings: Settings) =
  ## Set again all that program set.
  for i in 0..<UNITS:
    activeTexture(TEXTURE0 + Enum(i))
    bindSampler(Uint(i), settings.samplers[i])
    bindTexture(TEXTURE_2D, settings.textures[i])
  activeTexture(settings.unit)
  settings.takeCanvas
  settings.unview
  settings.uncut
  bindVertexArray(settings.vertices)
  bindBuffer(ARRAY_BUFFER, settings.buffer)
  useProgram(settings.program)
  let blendings = settings.blendings
  blendFuncSeparate(blendings[0], blendings[1], blendings[2], blendings[3])
  blendEquationSeparate(blendings[4], blendings[5])
  for i, capability in CAPABILITIES:
    if settings.are_on[i]: enable(capability)
  if settings.is_blending: enablei(BLEND, 0) else: disablei(BLEND, 0)
  polygonMode(FRONT_AND_BACK, Enum(settings.modes[0]))


proc prepare*(settings: Settings, drawn: Extent) =
  ## Turn off all that would hide drawing on canvas so large, and let it replace what is there.
  for i, capability in CAPABILITIES:
    if settings.are_on[i]: disable(capability)
  disablei(BLEND, 0)
  polygonMode(FRONT_AND_BACK, FILL)
  viewport(0, 0, Sizei(drawn.width), Sizei(drawn.height))
  for i in 0..<UNITS: bindSampler(Uint(i), 0)


template borrow*(drawn: Extent, body: untyped) =
  ## Run body, which draws on canvas so large, and put each setting back.
  ##   Scissor, mask of colours and canvas stay as program set them, so it can cut drawing.
  var settings {.inject.}: Settings
  settings.take
  settings.prepare(drawn)
  body
  settings.putBack


template borrowRoom*(width_row: int, body: untyped) =
  ## Run body, which gives pixels to texture from rows so wide, and put back how program does so.
  ##   Zero stands for rows with no gap between them. Each row starts at any byte.
  let
    texture_before = read(TEXTURE_BINDING_2D)
    buffer_before = read(PIXEL_UNPACK_BUFFER_BINDING)
  var unpacking_before: array[UNPACKING.len, Uint]
  for i, (name, value) in UNPACKING:
    unpacking_before[i] = read(name)
    pixelStorei(name, value)
  pixelStorei(UNPACK_ROW_LENGTH, Int(width_row))
  bindBuffer(PIXEL_UNPACK_BUFFER, 0)
  body
  bindTexture(TEXTURE_2D, texture_before)
  bindBuffer(PIXEL_UNPACK_BUFFER, buffer_before)
  for i, (name, _) in UNPACKING: pixelStorei(name, Int(unpacking_before[i]))


proc initTextureCard*(filter: Int): Uint =
  ## Make texture of card that has one size alone, and keep its edge from light of other side.
  ##   OpenGL shows no picture else that lacks smaller copies of itself.
  genTextures(1, addr result)
  let texture_before = read(TEXTURE_BINDING_2D)
  bindTexture(TEXTURE_2D, result)
  texParameteri(TEXTURE_2D, TEXTURE_MIN_FILTER, filter)
  for name in [TEXTURE_WRAP_S, TEXTURE_WRAP_T]: texParameteri(TEXTURE_2D, name, CLAMP_TO_EDGE)
  bindTexture(TEXTURE_2D, texture_before)
