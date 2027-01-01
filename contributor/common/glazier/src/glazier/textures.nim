## Show picture of plain pixels in window, as opaque canvas of page shows one.
##   Pixel is one number with red in its lowest byte, and first row is at top, as in `pictures.nim`.
##     So one buffer serves window and file. Alpha is left out in both.
##   Picture goes to card once, and window draws it at any size and in any number of frames.
##     New picture of same size takes room of old one, so film takes no new memory.
##   Box of picture ends on whole pixels of screen, by rule of browser (`extents.nim`).
##   Picture that grows or shrinks is smoothed between four pixels, as canvas of page is.
##     Page and window then part by 1 of 255 at most, and by 2 at one pixel in million.
##     Canvas that has alpha parts by more, since browser smooths it in coarser steps.
##     Cost: picture that shrinks past half of its size flickers, as it does on page.
##   Shader counts in whole numbers where each pixel stays square, so each card draws same squares.
##     Middle of screen's pixel can fall between two of picture: left or upper one is taken then.
##     Cost: browser rounds there, and takes other one at times (PROVENANCE.md).
##
##   Rejected: copy from one frame buffer into other, which needs no shader. OpenGL refuses it at
##       new size where window under it is smoothed at its edges, as scene of program can be.
##   Cost: each texture compiles shader of its own, since program shows few of them.
##
##   Page draws its pixels on canvas, so `initTexture` fails its build there.

{.experimental: "strictFuncs".}

import ./extents

export extents.FrameLaid


when not defined(js):
  import std/importutils

  import ./[opengl, windows {.all.}]

  privateAccess(Window)  # Texture asks window for its number, which no user needs.


  const  #  Bound box, and say what card has to do and to leave.
    PLACE_MOST = 32767.0
      ## Bound place and size of box in pixels of screen, as `letters.nim` bounds place of letter.
      ##   Shader multiplies it by size of picture, and product of both stays under 2^31 so.
    CAPABILITIES = [
      COLOR_LOGIC_OP, CULL_FACE, DEPTH_TEST, FRAMEBUFFER_SRGB, RASTERIZER_DISCARD, SAMPLE_COVERAGE,
      SAMPLE_MASK, STENCIL_TEST,
    ]
      ## List what would hide picture or turn its light, so each is off while it is drawn.
      ##   Blending is off too, for first buffer alone, since program sets it for each buffer.
    UNPACKING = {
      UNPACK_ALIGNMENT: 4'i32, UNPACK_ROW_LENGTH: 0'i32, UNPACK_SKIP_PIXELS: 0'i32,
      UNPACK_SKIP_ROWS: 0'i32,
    }
      ## List how card finds rows, each with what it has to be while pixels go there.

    VERTEX = """
#version 330 core
uniform ivec4 box;    // Left, top, width and height, in pixels of screen.
uniform ivec2 drawn;  // Size of window, likewise.
void main() {
  vec2 corner = vec2(gl_VertexID & 1, gl_VertexID >> 1);
  vec2 place = (vec2(box.xy) + corner * vec2(box.zw)) / vec2(drawn);
  gl_Position = vec4(2.0 * place.x - 1.0, 1.0 - 2.0 * place.y, 0.0, 1.0);
}
"""  ## Stand two triangles on box.
    FRAGMENT = """
#version 330 core
uniform sampler2D picture;
uniform ivec4 box;
uniform ivec2 drawn;
uniform bool is_smooth;
out vec4 colour;
void main() {
  ivec2 pixel = ivec2(gl_FragCoord.x, float(drawn.y) - gl_FragCoord.y) - box.xy;
  vec3 light;
  if (is_smooth) {
    light = textureLod(picture, (vec2(pixel) + 0.5) / vec2(box.zw), 0.0).rgb;
  } else {
    ivec2 size = textureSize(picture, 0);
    light = texelFetch(picture, ((2 * pixel + 1) * size - 1) / (2 * box.zw), 0).rgb;
  }
  colour = vec4(light, 1.0);
}
"""  ## Read light of each pixel off picture; one taken off lets tie fall to left and upper one.

  type Texture* = object  ## Define picture that window can draw, which its owner alone lets go.
    number: int  ## Name window whose card holds it, by its number.
    texture, program, vertices: Uint
    at_box, at_drawn: Int  ## Hold where shader takes its numbers.
    extent: Extent  ## Hold size of picture, in its own pixels.

  proc `=copy`*(target: var Texture, source: Texture) {.error.}
    ## Refuse second owner of texture; pass it as `var`, or give it away with `move`.


  proc `=destroy`*(texture: Texture) =
    ## Give room on card back, unless window took it along as it closed.
    if texture.number == 0 or texture.number != NUMBER_STANDING: return
    deleteTextures(1, addr texture.texture)
    deleteVertexArrays(1, addr texture.vertices)
    deleteProgram(texture.program)


  proc read(name: Enum): Uint =
    ## Read one number that OpenGL holds.
    var value: Int
    getIntegerv(name, addr value)
    Uint(value)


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
      raiseAssert "Shader of texture must compile; got `" & $cast[cstring](addr log[0]) & "`."
    attachShader(program, shader)
    deleteShader(shader)


  proc checkLink(program: Uint) =
    ## Stop with words of driver where both stages do not fit; no test can make them so.
    var is_linked: Int
    getProgramiv(program, LINK_STATUS, addr is_linked)
    if is_linked == 0:
      var log: array[1024, Char]
      getProgramInfoLog(program, Sizei(log.len), nil, addr log[0])
      raiseAssert "Shader of texture must link; got `" & $cast[cstring](addr log[0]) & "`."


  proc check(texture: Texture, number = NUMBER_STANDING) =
    ## Stop program that uses texture past its window, or in other one.
    doAssert number != 0 and number == NUMBER_STANDING and texture.number == number,
      "Texture must belong to window that OpenGL draws in; got none, or one of other window."


  proc initTexture*(is_smooth = true): Texture =
    ## Make room for picture on card of window that stands open; it draws nothing until `fill`.
    ##   `is_smooth = false` shows each pixel as square, as `image-rendering: pixelated` on page.
    doAssert NUMBER_STANDING != 0, "Window must stand open before its first texture."
    result = Texture(number: NUMBER_STANDING, program: createProgram())
    genTextures(1, addr result.texture)
    genVertexArrays(1, addr result.vertices)

    # Ask for no smaller copies of picture, and keep its edge from light of other side.
    #   OpenGL shows no picture else that lacks them. Shader never asks for one, as page does not.
    let texture_before = read(TEXTURE_BINDING_2D)
    bindTexture(TEXTURE_2D, result.texture)
    texParameteri(TEXTURE_2D, TEXTURE_MIN_FILTER, LINEAR)
    for name in [TEXTURE_WRAP_S, TEXTURE_WRAP_T]: texParameteri(TEXTURE_2D, name, CLAMP_TO_EDGE)
    bindTexture(TEXTURE_2D, texture_before)

    # Link shader, and tell it once what never changes.
    result.program.compile(VERTEX_SHADER, VERTEX)
    result.program.compile(FRAGMENT_SHADER, FRAGMENT)
    linkProgram(result.program)
    result.program.checkLink
    (result.at_box, result.at_drawn) =
      (getUniformLocation(result.program, "box"), getUniformLocation(result.program, "drawn"))
    let program_before = read(CURRENT_PROGRAM)
    useProgram(result.program)
    uniform1i(getUniformLocation(result.program, "is_smooth"), Int(is_smooth))
    useProgram(program_before)


  proc fill*(texture: var Texture; width, height: int; pixels: openArray[uint32]) =
    ## Give texture its picture; one of same size as before takes no new room.
    ##   Runs for each picture of film: one copy of its pixels to card, and nothing on heap.
    texture.check
    doAssert width > 0 and height > 0 and pixels.len == width * height,
      "Picture of `" & $width & "` by `" & $height &
      "` must hold one number for each pixel; got `" &
      $pixels.len & "`."
    let size_most = int(read(MAX_TEXTURE_SIZE))
    doAssert max(width, height) <= size_most, "Picture must have `" & $size_most &
        "` pixels each way at most on this card; got `" & $width & "` by `" & $height & "`."

    # Keep how program reads its own pictures, since one with gaps would shear this one.
    let
      texture_before = read(TEXTURE_BINDING_2D)
      buffer_before = read(PIXEL_UNPACK_BUFFER_BINDING)
    var unpacking_before: array[UNPACKING.len, Uint]
    for i, (name, value) in UNPACKING:
      unpacking_before[i] = read(name)
      pixelStorei(name, value)
    bindBuffer(PIXEL_UNPACK_BUFFER, 0)
    bindTexture(TEXTURE_2D, texture.texture)
    if texture.extent == (width, height):
      texSubImage2D(
        TEXTURE_2D, 0, 0, 0, Sizei(width), Sizei(height), RGBA, UNSIGNED_BYTE, unsafeAddr pixels[0]
      )
    else:
      texImage2D(
        TEXTURE_2D, 0, RGBA8, Sizei(width), Sizei(height), 0, RGBA, UNSIGNED_BYTE,
        unsafeAddr pixels[0]
      )
      texture.extent = (width, height)

    # Put each setting back.
    bindTexture(TEXTURE_2D, texture_before)
    bindBuffer(PIXEL_UNPACK_BUFFER, buffer_before)
    for i, (name, _) in UNPACKING: pixelStorei(name, Int(unpacking_before[i]))


  proc draw*(window: Window, texture: Texture, frame: FrameLaid) =
    ## Draw picture into box of window, over what stands there; box is in pixels of layout.
    ##   Each setting of OpenGL is put back, so it stands between any two calls of program.
    ##   Scissor, mask of colours and frame buffer stay as program set them, so it can cut picture.
    ##     Canvas of program must be as large as window, since box is counted in that.
    ##   Runs for each frame, with nothing on heap: 33 calls of OpenGL, and two more for each
    ##       capability that program has on.
    texture.check(window.number)
    for edge in [frame.x, frame.y, frame.width, frame.height]:
      doAssert abs(edge * window.scale) <= PLACE_MOST, "Box of picture must stand within `" &
          $PLACE_MOST & "` pixels of screen; got `" & $(edge * window.scale) & "`."
    let
      box = frame.frameDrawn(window.scale)
      drawn = window.sizeDrawn
    if texture.extent == (0, 0) or box.width <= 0 or box.height <= 0: return

    # Keep what program set, and set what picture needs.
    var
      viewport_before: array[4, Int]
      modes_before: array[2, Int]  # Core of OpenGL holds one for front and back, and gives two.
      is_on: array[CAPABILITIES.len, bool]
    getIntegerv(VIEWPORT, addr viewport_before[0])
    getIntegerv(POLYGON_MODE, addr modes_before[0])
    let
      program_before = read(CURRENT_PROGRAM)
      vertices_before = read(VERTEX_ARRAY_BINDING)
      unit_before = read(ACTIVE_TEXTURE)
      is_blending = isEnabledi(BLEND, 0) != FALSE
    activeTexture(TEXTURE0)
    let (texture_before, sampler_before) = (read(TEXTURE_BINDING_2D), read(SAMPLER_BINDING))
    for i, capability in CAPABILITIES:
      is_on[i] = isEnabled(capability) != FALSE
      if is_on[i]: disable(capability)
    if is_blending: disablei(BLEND, 0)
    polygonMode(FRONT_AND_BACK, FILL)

    # Draw picture.
    viewport(0, 0, Sizei(drawn.width), Sizei(drawn.height))
    useProgram(texture.program)
    bindVertexArray(texture.vertices)
    bindTexture(TEXTURE_2D, texture.texture)
    bindSampler(0, 0)
    uniform4i(texture.at_box, Int(box.x), Int(box.y), Int(box.width), Int(box.height))
    uniform2i(texture.at_drawn, Int(drawn.width), Int(drawn.height))
    drawArrays(TRIANGLE_STRIP, 0, 4)

    # Put each setting back, last one first.
    bindSampler(0, sampler_before)
    bindTexture(TEXTURE_2D, texture_before)
    activeTexture(unit_before)
    bindVertexArray(vertices_before)
    useProgram(program_before)
    viewport(viewport_before[0], viewport_before[1], viewport_before[2], viewport_before[3])
    for i, capability in CAPABILITIES:
      if is_on[i]: enable(capability)
    if is_blending: enablei(BLEND, 0)
    polygonMode(FRONT_AND_BACK, Enum(modes_before[0]))
else:
  const REFUSAL = "Page shows pixels on its canvas; call `putImageData`, and size canvas in `px`."
    ## Say what page calls in place of this module.

  type Texture* = object  ## Define what picture is to page, whose canvas holds it.

  proc initTexture*(is_smooth = true): Texture {.error: REFUSAL.}
    ## Refuse texture to page.
