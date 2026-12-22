## Run `Shaders` suite: one module of shared suite, which `../suites.nim` imports in order.

{.experimental: "strictFuncs".}

import ./fixtures
import ../../src/pga_visualiser/shaders
import ../../tools/catalogue



suite "Shaders":
  test "the build's reading of each shader, dialect and stage holds every member, in order":
    # Page compiles each source by these three enums, which build reads from source as text.
    #   Member moved, or written in form reading cannot follow, fails here, as `BackOut` does.
    const text_module = staticRead("../../src/pga_visualiser/shaders.nim")
    var names_shader, names_dialect, names_stage: seq[string]
    for shader in Shader: names_shader.add $shader
    for dialect in Dialect: names_dialect.add $dialect
    for stage in Stage: names_stage.add $stage
    check text_module.keysEnum("Shader") == names_shader
    check text_module.keysEnum("Dialect") == names_dialect
    check text_module.keysEnum("Stage") == names_stage


  test "each shader's stage, read off its name, is the stage its source writes for":
    # Vertex stage writes `gl_Position`, and fragment stage `gl_FragColor`, in GLSL ES 1.00.
    #   So name that opens with wrong stage fails here, before any front-end compiles it.
    for shader in Shader:
      checkpoint &"`{shader}` in `{Dialect.One}`"
      let written = shader.source(Dialect.One)
      case shader.stage
      of Stage.Vertex: check "gl_Position" in written and "gl_FragColor" notin written
      of Stage.Fragment: check "gl_FragColor" in written and "gl_Position" notin written


  test "each source holds one version line, on its first line, in each dialect of version three":
    # GLSL reads version on first line alone, so prelude opens source, and source names none.
    #   GLSL ES 1.00 is default where no line names version, so that dialect holds none.
    for shader in Shader:
      for dialect in Dialect:
        checkpoint &"`{shader}` in `{dialect}`"
        let opened = shader.source(dialect)
        if dialect == Dialect.One:
          check "#version" notin opened
          continue
        check opened.count("#version") == 1
        check opened.startsWith("#version ")
