## Draw scene into part of window, and tell where in it pointer stands.
##   Program shows several views of one scene so, each with its own place and size.
##   OpenGL draws inside box of view alone, and takes box for its whole canvas.
##     Box ends on whole pixels of screen, by rule of browser (`extents.nim`).
##   Program draws view into window itself, or into canvas as large as it is.
##   Page gives each view canvas of its own, so `view` fails its build there.

{.experimental: "strictFuncs".}

import ./extents

export extents.FrameLaid, extents.within


when not defined(js):
  import ./[cards, opengl, windows]


  proc enter*(window: Window, frame: FrameLaid): Settings =
    ## Let OpenGL draw in box alone, and give what program set before; `view` calls it.
    let
      drawn = window.sizeDrawn
      box = frame.frameDrawn(window.scale)
      (width, height) = (max(0, box.width), max(0, box.height))
    result.takeView
    viewport(Int(box.x), Int(drawn.height - box.y - height), Sizei(width), Sizei(height))
    result.cut(box.x, box.y, box.x + width, box.y + height, drawn)


  proc leave*(settings: Settings) =
    ## Put back canvas and cut that program had; `view` calls it.
    settings.uncut
    settings.unview


  template view*(window: Window, frame: FrameLaid, body: untyped) =
    ## Run body, which draws scene into box of window.
    ##   Canvas and cut come back after it, and one view can stand within other one.
    ##   Clear of colour or depth in it clears box alone.
    block:
      let settings = window.enter(frame)
      try: body
      finally: settings.leave

else:
  const REFUSAL = "Page shows each view on canvas of its own; place it in style sheet."
    ## Say what page does in place of this.

  template view*(window: untyped, frame: FrameLaid, body: untyped) {.error: REFUSAL.} = discard
    ## Refuse on page.
