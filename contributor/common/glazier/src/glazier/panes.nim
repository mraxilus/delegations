## Draw text, boxes, lines and pictures over scene of window, in pixels that page would show.
##   |-----------------|----------------------------------|--------------------------------------|
##   | Name here       | Style sheet or canvas            | Source of Chromium 159               |
##   |-----------------|----------------------------------|--------------------------------------|
##   | `StyleBox`      | `background`, `border`,          | `box_painter_base.cc`,               |
##   |                 | `border-radius`, `box-shadow`    | `box_border_painter.cc`              |
##   | `moved`         | `transform: translate()`         | `paint_property_tree_builder.cc`     |
##   | `addRectangle`  | `rect` of `svg`                  | Skia                                 |
##   | `addText`       | `color`                          | `text_painter.cc`                    |
##   | `addTextTurned` | `transform: rotate()`            | `SkScalerContext.cpp`                |
##   | `addHalo`       | `stroke` under text of drawing,  | Skia                                 |
##   |                 | with `stroke-linejoin: round`    |                                      |
##   | `addShade`      | `text-shadow`                    | Skia                                 |
##   | `addLine`       | `stroke()`                       | Skia                                 |
##   | `addInside`     | `fill()`                         | Skia                                 |
##   | `cut`           | `overflow: hidden`               | `paint_property_tree_builder.cc`     |
##   | `fade`          | `opacity`                        | same                                 |
##   |-----------------|----------------------------------|--------------------------------------|
##
##   Each place and size is in pixels of layout, and pane knows scale of window that stands.
##   Each patch of coverage is inked once, and stays on card; `plans.nim` says what to draw.
##     So frame that shows what one before it showed inks nothing and takes nothing from heap.
##     Cost: two stores of 4 MB, one for boxes and lines, so those that change push no letter out.
##   Colours are blended by card in 8 bits, as Chromium blends them.
##   Pane knows no button, list or focus. Program lays out, and pane draws.
##   Page has elements for all this, so `initPane` fails its build there.

{.experimental: "strictFuncs".}

import ./[areas, extents, plans]

export areas.Place, extents.FrameLaid, plans.Colour, plans.Shadow, plans.StyleBox


when not defined(js):
  import std/importutils

  import ./[cards, glyphs, lines, opengl, sdl3, stores, textures {.all.}]
  import ./windows {.all.}

  privateAccess(Texture)  # Pane draws picture among its own, and window holds its number.
  privateAccess(Window)


  const  #  Bound what counts as one frame, and give card its shaders.
    DRAWS_MOST = 16
      ## Bound draws that count as one frame, for program that reads each back and presents none.
      ##   No frame here draws so many. Cost: ink of what moves stays for so many draws there.
    VERTEX = """
#version 330 core
layout(location = 0) in vec4 box;     // Left, top, right and foot, in pixels of screen.
layout(location = 1) in vec2 texel;   // First pixel of its coverage.
layout(location = 2) in vec4 kind;    // Steps across and down, and store of its coverage.
layout(location = 3) in vec2 second;  // Way to coverage of border, or zero.
layout(location = 4) in vec4 ground;
layout(location = 5) in vec4 border;
uniform ivec2 drawn;
flat out ivec2 begun, first, steps, other;
flat out vec4 colour, over;
void main() {
  vec2 corner = vec2(gl_VertexID & 1, gl_VertexID >> 1);
  vec2 place = mix(box.xy, box.zw, corner) / vec2(drawn);
  gl_Position = vec4(2.0 * place.x - 1.0, 1.0 - 2.0 * place.y, 0.0, 1.0);
  begun = ivec2(box.xy);
  first = ivec2(texel);
  steps = ivec2(kind.xy);
  other = ivec2(second.x, kind.z);
  colour = ground;
  over = border;
}
"""  ## Stand two triangles on each box, and hand on what its pixels need.
    FRAGMENT = """
#version 330 core
uniform sampler2D kept, moving;
uniform ivec2 drawn;
flat in ivec2 begun, first, steps, other;
flat in vec4 colour, over;
out vec4 light;
float share(ivec2 at) {
  return other.y == 0 ? texelFetch(kept, at, 0).r : texelFetch(moving, at, 0).r;
}
void main() {
  ivec2 pixel = ivec2(gl_FragCoord.x, float(drawn.y) - gl_FragCoord.y);
  ivec2 at = first + steps * (pixel - begun);
  light = colour;
  if (other.x != 0) {
    vec4 upper = over * share(at + ivec2(other.x, 0));
    light = upper + colour * (1.0 - upper.a);
  }
  light *= share(at);
}
"""  ## Lay border over ground first, as page does where both share their outer edge.
    VERTEX_GROUP = """
#version 330 core
uniform ivec4 box;
uniform ivec2 drawn;
void main() {
  vec2 corner = vec2(gl_VertexID & 1, gl_VertexID >> 1);
  vec2 place = mix(vec2(box.xy), vec2(box.zw), corner) / vec2(drawn);
  gl_Position = vec4(2.0 * place.x - 1.0, 1.0 - 2.0 * place.y, 0.0, 1.0);
}
"""
    FRAGMENT_GROUP = """
#version 330 core
uniform sampler2D group;
uniform float share;
out vec4 light;
void main() { light = texelFetch(group, ivec2(gl_FragCoord.xy), 0) * share; }
"""  ## Lay group that was drawn apart over what stands below it.

  type  #  Define what card holds for pane, and pane itself.
    Group = object  ## Define canvas that group is drawn on apart.
      texture, canvas: Uint
      extent: Extent

    Names = object  ## Define what card holds for pane, each by its name there.
      number: int  ## Name window whose card it is.
      pages: array[Stay, seq[Uint]]  ## Hold texture of each page.
      canvases: seq[Group]
      program, program_group, vertices, buffer: Uint
      at_drawn, at_box_group, at_drawn_group, at_share_group: Int

    Pane* = object  ## Define what is drawn over scene in one frame, and what is kept for next ones.
      names: Names
      plan: Plan
      pictures: seq[Card]  ## Hold pictures of frame, each until pane is drawn.
      frame: int  ## Name frame of window that it was drawn for last.
      draws: int  ## Count times that it was drawn for that one.

  proc `=copy`*(target: var Names, source: Names) {.error.}
    ## Refuse second owner of pane; pass it as `var`.


  proc `=destroy`*(names: Names) =
    ## Give room on card back, unless window took it along as it closed.
    if names.number != 0 and names.number == WINDOW_STANDING.number:
      for pages in names.pages:
        for page in pages: deleteTextures(1, unsafeAddr page)
      for canvas in names.canvases:
        deleteFramebuffers(1, unsafeAddr canvas.canvas)
        deleteTextures(1, unsafeAddr canvas.texture)
      deleteBuffers(1, unsafeAddr names.buffer)
      deleteVertexArrays(1, unsafeAddr names.vertices)
      deleteProgram(names.program)
      deleteProgram(names.program_group)
    for pages in names.pages: `=destroy`(pages)
    `=destroy`(names.canvases)


  proc initPane*(): Pane =
    ## Make pane for window that stands open; it draws nothing until something is added.
    doAssert WINDOW_STANDING.number != 0, "Window must stand open before its first pane."
    result.names = Names(
      number: WINDOW_STANDING.number,
      program: initProgram(VERTEX, FRAGMENT),
      program_group: initProgram(VERTEX_GROUP, FRAGMENT_GROUP),
    )
    genVertexArrays(1, addr result.names.vertices)
    genBuffers(1, addr result.names.buffer)
    let (program, program_group) = (result.names.program, result.names.program_group)
    result.names.at_drawn = getUniformLocation(program, "drawn")
    result.names.at_box_group = getUniformLocation(program_group, "box")
    result.names.at_drawn_group = getUniformLocation(program_group, "drawn")
    result.names.at_share_group = getUniformLocation(program_group, "share")
    let program_before = read(CURRENT_PROGRAM)
    useProgram(program)
    uniform1i(getUniformLocation(program, "kept"), Int(ord(Stay.Kept)))
    uniform1i(getUniformLocation(program, "moving"), Int(ord(Stay.Moving)))
    useProgram(program_before)



  #[ What Is Drawn ]#

  proc check(pane: Pane, number = WINDOW_STANDING.number) =
    ## Stop program that uses pane past its window, or in other one.
    doAssert number != 0 and number == WINDOW_STANDING.number and pane.names.number == number,
      "Pane must belong to window that OpenGL draws in; got none, or one of other window."


  proc start(pane: var Pane) =
    ## Take scale and size of window before first thing of frame.
    if pane.plan.isBegun: return
    pane.check
    if pane.frame != WINDOW_STANDING.frame or pane.draws == DRAWS_MOST:
      pane.plan.endFrame
      (pane.frame, pane.draws) = (WINDOW_STANDING.frame, 0)
    var width, height: cint
    WINDOW_STANDING.handle.getWindowSizeInPixels(addr width, addr height)
    pane.plan.begin(WINDOW_STANDING.scale, (int(width), int(height)))


  proc addBox*(pane: var Pane, frame: FrameLaid, style: StyleBox, moved = Place()) =
    ## Draw box as element of page with such style shows it: shadow, background, then border.
    ##   Its edges end on whole pixels of screen, by rule of browser (`extents.nim`).
    ##     `moved` takes them on from there, as `transform: translate` of page does, so they can end
    ##         between two pixels. It is for what follows pointer or glides in, as tip.
    ##   Border stands within box, as `box-sizing: border-box` has it.
    pane.start
    pane.plan.addBox(frame, style, moved)


  proc addBox*(pane: var Pane, frame: FrameLaid, colour: Colour, radius = 0.0) =
    ## Draw box of one colour.
    pane.start
    pane.plan.addBox(frame, StyleBox(ground: colour, radius: radius))


  proc addRectangle*(pane: var Pane, frame: FrameLaid, style: StyleBox) =
    ## Draw rectangle as `rect` of `svg` shows it, over scene that program measures by itself.
    ##   Its edges stay where they fall, and its border stands astride them, as thick as style says.
    ##   `shadow` of style has no use here, as there.
    pane.start
    pane.plan.addRectangle(frame, style)


  proc addText*(
    pane: var Pane;
    faces: openArray[FontFace];
    line: Line;
    x, y: float;
    colour: Colour;
    moved = Place()
  ) =
    ## Draw line of text, by upper left corner of its box.
    ##   Font faces and scale are those that `lay` took.
    ##   `moved` is that of box which text stands in; page rounds place of text before it moves it.
    pane.start
    pane.plan.addText(faces, line, x, y, colour, moved)


  proc addTextTurned*(
    pane: var Pane;
    faces: openArray[FontFace];
    line: Line;
    x, y: float;
    colour: Colour;
    turn: float;
    about: Place
  ) =
    ## Draw line of text turned about place in window, by so many degrees clockwise.
    ##   It stands by upper left corner of its box before that turn.
    pane.start
    pane.plan.addTextTurned(faces, line, x, y, colour, turn, about)


  proc addShade*(
    pane: var Pane;
    faces: openArray[FontFace];
    line: Line;
    x, y: float;
    shadow: Shadow;
    moved = Place()
  ) =
    ## Draw shadow of text that stands there, as `text-shadow` of page; add text itself after it.
    ##   Its `spread` has no use here, as there.
    pane.start
    pane.plan.addShade(faces, line, x, y, shadow, moved)


  proc addHalo*(
    pane: var Pane;
    faces: openArray[FontFace];
    line: Line;
    x, y: float;
    colour: Colour;
    reach: float;
    moved = Place()
  ) =
    ## Draw ring around each letter of line, which reaches so far past it; add text itself after it.
    pane.start
    pane.plan.addHalo(faces, line, x, y, colour, reach, moved)


  proc addLine*(
    pane: var Pane,
    points: openArray[Place],
    colour: Colour,
    thickness = 1.0,
    miter = 4.0,
    is_closed = false,
  ) =
    ## Draw line through points, in pixels of layout.
    ##   Line that stays as it is, or moves by whole pixels of screen, is inked once.
    ##     What comes into sight as it moves is inked then, in blocks.
    ##   One that moves by part of pixel is inked anew, so round way that it slid.
    pane.start
    pane.plan.addLine(points, colour, thickness, miter, is_closed)


  proc addInside*(pane: var Pane, points: openArray[Place], colour: Colour) =
    ## Fill outline through points.
    pane.start
    pane.plan.addInside(points, colour)


  proc addPicture*(pane: var Pane, texture: Texture, frame: FrameLaid) =
    ## Draw picture into box, over what was added before it.
    ##   Keep texture until pane is drawn, since card holds it alone.
    pane.start
    texture.check
    if texture.extent == (0, 0): return
    frame.checkFrame(WINDOW_STANDING.scale)
    pane.plan.addPicture(pane.pictures.len, frame)
    pane.pictures.add texture.card


  proc beginCut*(pane: var Pane, frame: FrameLaid) =
    ## Cut what is added from here on to box; `cut` calls it.
    pane.start
    pane.plan.beginCut(frame)

  func endCut*(pane: var Pane) = pane.plan.endCut
    ## Go back to box before; `cut` calls it.


  template cut*(pane: var Pane, frame: FrameLaid, body: untyped) =
    ## Show what body adds inside box alone, as `overflow: hidden` of page does.
    ##   Box ends on whole pixels, and has no round corners.
    pane.beginCut(frame)
    try: body
    finally: pane.endCut


  proc beginFade*(pane: var Pane, share: float) =
    ## Draw what is added from here on apart; `fade` calls it.
    pane.start
    pane.plan.beginFade(share)

  proc endFade*(pane: var Pane) = pane.plan.endFade
    ## Lay group that is open over what stands below it; `fade` calls it.


  template fade*(pane: var Pane, share: float, body: untyped) =
    ## Draw what body adds as one picture, and let so much of it show, as `opacity` of page does.
    pane.beginFade(share)
    try: body
    finally: pane.endFade



  #[ Drawing ]#

  func clear*(pane: var Pane) =
    ## Forget what was added since pane was drawn last, as once error ended frame half way.
    ##   Ink stays, so what next frame shares with this one is not inked again.
    pane.plan.clean
    pane.pictures.setLen(0)


  proc send(pane: var Pane) =
    ## Give card each pixel of coverage that it lacks.
    borrowRoom(SIDE_PAGE):
      for stay in Stay:
        for page in 0..<pane.plan.stores[stay].count:
          let is_new = page == pane.names.pages[stay].len
          if is_new: pane.names.pages[stay].add initTextureCard(LINEAR)
          bindTexture(TEXTURE_2D, pane.names.pages[stay][page])
          if is_new:
            texImage2D(
              TEXTURE_2D, 0, R8, Sizei(SIDE_PAGE), Sizei(SIDE_PAGE), 0, RED, UNSIGNED_BYTE, nil
            )
          for fresh in pane.plan.stores[stay].fresh(page):
            texSubImage2D(
              TEXTURE_2D, 0, Int(fresh.left), Int(fresh.top), Sizei(fresh.width),
              Sizei(fresh.height), RED, UNSIGNED_BYTE,
              unsafeAddr pane.plan.stores[stay].pixels(page)[fresh.top*SIDE_PAGE+fresh.left]
            )


  proc aim(first: int) =
    ## Aim parts of shader at quads from this one on.
    const attributes = [
      (4, SHORT, FALSE, offsetof(Quad, box)), (2, UNSIGNED_SHORT, FALSE, offsetof(Quad, texel)),
      (4, UNSIGNED_BYTE, FALSE, offsetof(Quad, kind)),
      (2, UNSIGNED_SHORT, FALSE, offsetof(Quad, second)),
      (4, UNSIGNED_SHORT, TRUE, offsetof(Quad, ground)),
      (4, UNSIGNED_SHORT, TRUE, offsetof(Quad, border)),
    ]
    for i, (count, kind, is_share, offset) in attributes:
      vertexAttribPointer(
        Uint(i), Int(count), kind, is_share, Sizei(sizeof(Quad)),
        cast[pointer](first * sizeof(Quad) + offset)
      )


  proc takeCanvas(pane: var Pane, depth: int) =
    ## Make canvas of group so deep as large as window, and draw on it.
    if depth == pane.names.canvases.len:
      var group = Group(texture: initTextureCard(LINEAR))
      genFramebuffers(1, addr group.canvas)
      pane.names.canvases.add group

    template group: untyped = pane.names.canvases[depth]
      ## Name canvas of that depth.

    bindFramebuffer(DRAW_FRAMEBUFFER, group.canvas)
    if group.extent == pane.plan.drawn: return
    activeTexture(TEXTURE0)
    bindTexture(TEXTURE_2D, group.texture)
    borrowRoom(0): texImage2D(
      TEXTURE_2D, 0, RGBA8, Sizei(pane.plan.drawn.width), Sizei(pane.plan.drawn.height), 0, RGBA,
      UNSIGNED_BYTE, nil
    )
    framebufferTexture2D(DRAW_FRAMEBUFFER, COLOR_ATTACHMENT0, TEXTURE_2D, group.texture, 0)
    doAssert checkFramebufferStatus(DRAW_FRAMEBUFFER) == FRAMEBUFFER_COMPLETE,
      "Canvas of group must be whole."
    group.extent = pane.plan.drawn


  proc run(pane: var Pane, settings: Settings) =
    ## Draw each step in its order, once card is borrowed.
    ##   Runs for each frame: some 30 calls of OpenGL, 10 more for each step, and nothing on heap.
    var
      depth = 0
      nothing: array[4, Float]  # Hold what canvas of group starts with.
    enablei(BLEND, 0)
    blendFuncSeparate(ONE, ONE_MINUS_SRC_ALPHA, ONE, ONE_MINUS_SRC_ALPHA)
    blendEquationSeparate(FUNC_ADD, FUNC_ADD)
    for step in pane.plan.steps:
      case step.act
      of Act.Quads:
        useProgram(pane.names.program)
        uniform2i(pane.names.at_drawn, Int(pane.plan.drawn.width), Int(pane.plan.drawn.height))
        for stay in Stay:
          activeTexture(TEXTURE0 + Enum(ord(stay)))
          if step.pages[stay] >= 0:
            bindTexture(TEXTURE_2D, pane.names.pages[stay][step.pages[stay]])
        bindVertexArray(pane.names.vertices)
        bindBuffer(ARRAY_BUFFER, pane.names.buffer)
        aim(step.first)
        drawArraysInstanced(TRIANGLE_STRIP, 0, 4, Sizei(step.count))
      of Act.Picture:
        settings.cut(
          step.bounds.left,
          step.bounds.top,
          step.bounds.right,
          step.bounds.foot,
          pane.plan.drawn
        )
        disablei(BLEND, 0)
        pane.pictures[step.picture].show(step.box, pane.plan.drawn)
        enablei(BLEND, 0)
        settings.uncut
      of Act.Begin:
        if step.share >= 1: continue
        pane.takeCanvas(depth)
        inc depth
        colorMaski(0, TRUE, TRUE, TRUE, TRUE)
        settings.cut(
          step.bounds.left,
          step.bounds.top,
          step.bounds.right,
          step.bounds.foot,
          pane.plan.drawn
        )
        clearBufferfv(COLOR, 0, addr nothing[0])
        settings.uncut
      of Act.Finish:
        if step.share >= 1: continue
        dec depth
        if depth == 0: settings.takeCanvas
        else: bindFramebuffer(DRAW_FRAMEBUFFER, pane.names.canvases[depth-1].canvas)
        useProgram(pane.names.program_group)
        bindVertexArray(pane.names.vertices)
        activeTexture(TEXTURE0)
        bindTexture(TEXTURE_2D, pane.names.canvases[depth].texture)
        let bounds = step.bounds
        uniform4i(
          pane.names.at_box_group,
          Int(bounds.left),
          Int(bounds.top),
          Int(bounds.right),
          Int(bounds.foot)
        )
        uniform2i(
          pane.names.at_drawn_group,
          Int(pane.plan.drawn.width),
          Int(pane.plan.drawn.height)
        )
        uniform1f(pane.names.at_share_group, Float(step.share))
        drawArrays(TRIANGLE_STRIP, 0, 4)


  proc draw*(window: Window, pane: var Pane) =
    ## Draw all that was added, in its order, then empty pane for what comes next.
    ##   Each setting of OpenGL is put back, so it stands between any two calls of program.
    ##   Program can draw pane more than once in frame, as marks under its panels.
    ##     What was inked for one of those draws stays for next frame too.
    pane.check(window.number)
    if not pane.plan.isBegun: return
    doAssert not pane.plan.isOpen,
      "Pane must be drawn outside of `cut` and `fade`."
    if pane.plan.steps.len > 0:
      pane.send
      borrow(pane.plan.drawn):
        if pane.plan.quads.len > 0:
          bindVertexArray(pane.names.vertices)
          bindBuffer(ARRAY_BUFFER, pane.names.buffer)
          bufferData(
            ARRAY_BUFFER,
            pane.plan.quads.len * sizeof(Quad),
            addr pane.plan.quads[0],
            STREAM_DRAW
          )
          for i in 0'u32..5'u32:
            enableVertexAttribArray(i)
            vertexAttribDivisor(i, 1)
        pane.run(settings)
    pane.clear
    inc pane.draws

else:
  const REFUSAL = "Page draws its own elements; write them in HTML, and style them in style sheet."
    ## Name what draws boxes and text on page.

  type Pane* = object  ## Define what pane is to page, whose elements stand over its canvas.

  proc initPane*(): Pane {.error: REFUSAL.}
    ## Refuse pane to page.
