// WebGL context, programs and buffer upload; not Nim because these reach browser
//   APIs Nim's JS backend does not express.
//   Presentation alone: every join, meet, pick, drag and camera move is computed by
//   bridge, compiled from same modules desktop draws through (Article II.9).
//   Concatenated into page in order `tools/build.nim` names; see its `SCRIPTS`.

/* ---------------------------------------------------------------------- */
/* Above this script stand `bridge.nim`, compiled to JS by `nim js` with  */
/* core modules it imports, and `dom`: every join, meet, pick, drag and   */
/* camera move below runs that compiled code, never JS rewrite.           */
/* This script is presentation only: WebGL, role OpenGL plays over        */
/* desktop app's identical geometry. See `bridge.nim` doc for what        */
/* deliberately does NOT carry over.                                      */
/* ---------------------------------------------------------------------- */

// Switch driven checks' harness sets before page loads; see `OPTIONS_CONTEXT`.
interface Window {
  /** Whether context multisamples; absent on every page but simulated one checks drive. */
  should_antialias?: boolean;
}

const canvas = elementById<HTMLCanvasElement>('gl');
// No `preserveDrawingBuffer`, deliberately: it makes every frame keep copy of drawing.
//   buffer for whole session, on phone, so that button pressed once can read it
//   afterwards. `captureFrameIfAsked` reads buffer from inside frame that drew it
//   instead, which costs nothing and is what image export uses.
// Multisample unless told before page loaded not to, which only driven checks' harness does.
//   Its simulated page reads no edge's sample, and multisampling is GPU work no verdict there
//   reads; measured pair is in `PROVENANCE.md`, under clocks of driven checks. Reader's page never
//   carries switch, so it always asks to multisample, as desktop does.
const OPTIONS_CONTEXT: WebGLContextAttributes = {
  antialias: window.should_antialias ?? true, alpha: false,
};
// **WebGL2 first, WebGL1 after.** Per-fragment depth and instancing are core in WebGL2, and
//   extensions in WebGL1, where phone's WebGL1 lacked `EXT_frag_depth` (#743). WebGL1 stays,
//   for browser that offers no WebGL2.
const context_two = canvas.getContext('webgl2', OPTIONS_CONTEXT);
const context_webgl = context_two ?? (canvas.getContext('webgl', OPTIONS_CONTEXT)
  || canvas.getContext('experimental-webgl', OPTIONS_CONTEXT)) as WebGLRenderingContext | null;
if (context_webgl === null) throw new Error('WebGL unavailable; page cannot draw.');
// Every call both versions share goes through WebGL1's surface, which WebGL2 carries whole.
const gl = context_webgl as WebGLRenderingContext;

// **One source, three dialects.** Each shader stands once, in GLSL ES 1.00, in `shaders.nim`,
//   which desktop compiles too; `nimShaderSource` hands it here opened in this context's dialect.
//   WebGL1 compiles it as written, and WebGL2 through prelude mapping its words onto 3.00.
//   Without per-fragment depth, depth stays what clip position gives, linear in projective
//   depth, and far field's fault returns; see `camera.depthClip`.
//   Clip position itself is never rewritten with logarithm: clipper interpolates clip
//   coordinates linearly, so fan corner behind eye, mapped far past far plane, had its
//   triangle cut beside its centre and plane's disc ended at hard chord under camera.
/** Name dialect of GLSL this context compiles, i.e. member of `shaders.Dialect`. */
const DIALECT = context_two !== null ? Dialect.Two : Dialect.One;
// Asked before any shader compiles, so WebGL1's `#extension` finds it.
if (context_two === null) gl.getExtension('EXT_frag_depth');

/** Compile every shader of `shaders.nim` in this context's dialect, naming each that fails.
 *    Every one compiles before any failure is reported, so one load names every shader whose
 *    construct prelude cannot map. `driveContextPaths` loads page through each dialect.
 */
function compileShaders(): WebGLShader[] {
  const compiled: WebGLShader[] = [];
  const failures: string[] = [];
  for (let shader = 0; shader < nimShaderCount(); shader += 1) {
    const kind = nimShaderStage(shader) === Stage.Vertex ? gl.VERTEX_SHADER : gl.FRAGMENT_SHADER;
    const handle = gl.createShader(kind);
    if (handle === null) throw new Error('Shader not created.');
    gl.shaderSource(handle, nimShaderSource(shader, DIALECT));
    gl.compileShader(handle);
    if (!gl.getShaderParameter(handle, gl.COMPILE_STATUS)) {
      failures.push(`\`${gl.getShaderInfoLog(handle) ?? ''}\` for \`${nimShaderName(shader)}\``);
    }
    compiled.push(handle);
  }
  if (failures.length > 0) {
    const path = context_two !== null ? 'WebGL2' : 'WebGL1';
    throw new Error(`Every shader must compile through ${path}; got ${failures.join(', ')}.`);
  }
  return compiled;
}

// Driver reports absent object as `null` for every `create*` call, and page cannot draw
//   through any of them, so each is named where it fails rather than carried onward as
//   nothing (Article IV.4).
function createdProgram(): WebGLProgram {
  const made = gl.createProgram();
  if (made === null) throw new Error('Program not created.');
  return made;
}

function createdBuffer(): WebGLBuffer {
  const made = gl.createBuffer();
  if (made === null) throw new Error('Buffer not created.');
  return made;
}

/** Hold each compiled shader, by ordinal of `Shader`. */
const SHADERS = compileShaders();

/** Read one compiled shader; `compileShaders` holds one for every member of `Shader`. */
function shaderCompiled(shader: Shader): WebGLShader {
  const handle = SHADERS[shader];
  if (handle === undefined) {
    throw new Error(`Shader must be compiled; got none for \`${nimShaderName(shader)}\`.`);
  }
  return handle;
}
// Fan each point record into camera-facing disc; see `SOURCE_VERTEX_POINT` in `shaders.nim`.
const program = createdProgram();
gl.attachShader(program, shaderCompiled(Shader.VertexPoint));
gl.attachShader(program, shaderCompiled(Shader.FragmentPoint));
gl.linkProgram(program);
if (!gl.getProgramParameter(program, gl.LINK_STATUS)) {
  throw new Error(`Program of \`VertexPoint\` and \`FragmentPoint\` must link; got \`${
    gl.getProgramInfoLog(program) ?? ''}\`.`);
}
gl.useProgram(program);

const point_attributes = {
  corner: gl.getAttribLocation(program, 'in_corner'),
  centre: gl.getAttribLocation(program, 'in_centre'),
  radius: gl.getAttribLocation(program, 'in_radius'),
  colour: gl.getAttribLocation(program, 'in_colour'),
};
const point_uniforms = {
  model_view_projection: gl.getUniformLocation(program, 'view_projection'),
  eye: gl.getUniformLocation(program, 'eye'),
  forward: gl.getUniformLocation(program, 'forward'),
  right: gl.getUniformLocation(program, 'axis_right'),
  up: gl.getUniformLocation(program, 'axis_up'),
  depth_near: gl.getUniformLocation(program, 'depth_near'),
  tangent: gl.getUniformLocation(program, 'tangent_half_view'),
  height: gl.getUniformLocation(program, 'height_pixels'),
  diameter_least: gl.getUniformLocation(program, 'diameter_least'),
  ambient: gl.getUniformLocation(program, 'ambient'),
  depth_log: gl.getUniformLocation(program, 'depth_log'),
};

// Read from renderer.nim's own constants via nimRenderLineWidths.
//   Never hand-copied literal that could drift out of sync with them.
//   Least point diameter is uniform here, floor point vertex shader holds far disc at.
//   Two line widths are not: each ribbon record carries its width and ribbon vertex
//   shader widens it, because WebGL clamps `gl.lineWidth` to one pixel on most
//   implementations.
const DIAMETER_POINT_LEAST = flatAt(nimRenderLineWidths(), 0);
// Night side of lit point, as fraction of its colour; `mesh.FRACTION_AMBIENT_SHADE`.
const AMBIENT_SHADE = nimShadeAmbient();
// Half-views wide guard pyramid ribbon is cut to; `mesh.FACTOR_GUARD`.
const FACTOR_GUARD = nimFactorGuard();

// Widen each 16-float ribbon record into its quad, and fade fogged one per fragment.
//   See `SOURCE_VERTEX_RIBBON` and `SOURCE_FRAGMENT_RIBBON` in `shaders.nim`.
const program_ribbon = createdProgram();
gl.attachShader(program_ribbon, shaderCompiled(Shader.VertexRibbon));
gl.attachShader(program_ribbon, shaderCompiled(Shader.FragmentRibbon));
gl.linkProgram(program_ribbon);
if (!gl.getProgramParameter(program_ribbon, gl.LINK_STATUS)) {
  throw new Error(`Program of \`VertexRibbon\` and \`FragmentRibbon\` must link; got \`${
    gl.getProgramInfoLog(program_ribbon) ?? ''}\`.`);
}
// Require instancing, core in WebGL2, and extension on WebGL1 that every WebGL1 ships.
//   Context without it gets same loud failure context without WebGL gets, not silent
//   picture with no lines.
interface Instancing {
  divisor(index: GLuint, divisor: GLuint): void;
  draw(mode: GLenum, first: GLint, count: GLsizei, instances: GLsizei): void;
}
function instancingFound(): Instancing {
  if (context_two !== null) {
    const two = context_two;
    return {
      divisor: (index, divisor) => two.vertexAttribDivisor(index, divisor),
      draw: (mode, first, count, instances) =>
        two.drawArraysInstanced(mode, first, count, instances),
    };
  }
  const extension = gl.getExtension('ANGLE_instanced_arrays');
  if (extension === null) throw new Error('ANGLE_instanced_arrays is unavailable');
  return {
    divisor: (index, divisor) => extension.vertexAttribDivisorANGLE(index, divisor),
    draw: (mode, first, count, instances) =>
      extension.drawArraysInstancedANGLE(mode, first, count, instances),
  };
}
const instanced = instancingFound();
const ribbon_attributes = {
  corner: gl.getAttribLocation(program_ribbon, 'in_corner'),
  tail: gl.getAttribLocation(program_ribbon, 'in_tail'),
  head: gl.getAttribLocation(program_ribbon, 'in_head'),
  width: gl.getAttribLocation(program_ribbon, 'in_width'),
  fog: gl.getAttribLocation(program_ribbon, 'in_fog'),
  tint_tail: gl.getAttribLocation(program_ribbon, 'in_tint_tail'),
  tint_head: gl.getAttribLocation(program_ribbon, 'in_tint_head'),
};
const ribbon_uniforms = {
  model_view_projection: gl.getUniformLocation(program_ribbon, 'view_projection'),
  eye: gl.getUniformLocation(program_ribbon, 'eye'),
  forward: gl.getUniformLocation(program_ribbon, 'forward'),
  depth_near: gl.getUniformLocation(program_ribbon, 'depth_near'),
  tangent: gl.getUniformLocation(program_ribbon, 'tangent_half_view'),
  height: gl.getUniformLocation(program_ribbon, 'height_pixels'),
  fog_full: gl.getUniformLocation(program_ribbon, 'fog_radius_full'),
  fog_gone: gl.getUniformLocation(program_ribbon, 'fog_radius_gone'),
  depth_log: gl.getUniformLocation(program_ribbon, 'depth_log'),
  right: gl.getUniformLocation(program_ribbon, 'axis_right'),
  up: gl.getUniformLocation(program_ribbon, 'axis_up'),
  factor_guard: gl.getUniformLocation(program_ribbon, 'factor_guard'),
};
// Six (end, side) corners of one ribbon instance, in `expandRibbon`'s own winding.
const buffer_ribbon_corners = createdBuffer();
gl.bindBuffer(gl.ARRAY_BUFFER, buffer_ribbon_corners);
gl.bufferData(gl.ARRAY_BUFFER,
  new Float32Array([0, -1, 1, -1, 1, 1, 0, -1, 1, 1, 0, 1]), gl.STATIC_DRAW);

// Link one veil or rim program, plain fragment stage unless named.
//   Disc spans box of its sphere and casts ray per fragment, dome widens over unit sphere, and
//   ring widens whole rim as ribbon is widened; see each source in `shaders.nim`.
function linkVeilProgram(vertex: Shader, fragment: Shader = Shader.Fragment): WebGLProgram {
  const handle = createdProgram();
  gl.attachShader(handle, shaderCompiled(vertex));
  gl.attachShader(handle, shaderCompiled(fragment));
  gl.linkProgram(handle);
  if (!gl.getProgramParameter(handle, gl.LINK_STATUS)) {
    const named = `\`${nimShaderName(vertex)}\` and \`${nimShaderName(fragment)}\``;
    const log = gl.getProgramInfoLog(handle) ?? '';
    throw new Error(`Program of ${named} must link; got \`${log}\`.`);
  }
  return handle;
}
const program_disc = linkVeilProgram(Shader.VertexDisc, Shader.FragmentDisc);
const program_dome = linkVeilProgram(Shader.VertexDome);
const disc_attributes = {
  corner: gl.getAttribLocation(program_disc, 'in_corner'),
  centre: gl.getAttribLocation(program_disc, 'in_centre'),
  arm_first: gl.getAttribLocation(program_disc, 'in_arm_first'),
  arm_second: gl.getAttribLocation(program_disc, 'in_arm_second'),
  fill: gl.getAttribLocation(program_disc, 'in_fill'),
};
const dome_attributes = {
  unit: gl.getAttribLocation(program_dome, 'in_unit'),
  centre_radius: gl.getAttribLocation(program_dome, 'in_centre_radius'),
  tint: gl.getAttribLocation(program_dome, 'in_tint'),
};
const program_ring = linkVeilProgram(Shader.VertexRing);
const ring_attributes = {
  arc: gl.getAttribLocation(program_ring, 'in_arc'),
  corner: gl.getAttribLocation(program_ring, 'in_corner'),
  centre: gl.getAttribLocation(program_ring, 'in_centre'),
  arm_first: gl.getAttribLocation(program_ring, 'in_arm_first'),
  arm_second: gl.getAttribLocation(program_ring, 'in_arm_second'),
  fill: gl.getAttribLocation(program_ring, 'in_fill'),
  width: gl.getAttribLocation(program_ring, 'in_width'),
};
// Very six ribbon program takes, since widening is ribbon's own.
const ring_uniforms = {
  model_view_projection: gl.getUniformLocation(program_ring, 'view_projection'),
  eye: gl.getUniformLocation(program_ring, 'eye'),
  forward: gl.getUniformLocation(program_ring, 'forward'),
  depth_near: gl.getUniformLocation(program_ring, 'depth_near'),
  tangent: gl.getUniformLocation(program_ring, 'tangent_half_view'),
  height: gl.getUniformLocation(program_ring, 'height_pixels'),
  depth_log: gl.getUniformLocation(program_ring, 'depth_log'),
  right: gl.getUniformLocation(program_ring, 'axis_right'),
  up: gl.getUniformLocation(program_ring, 'axis_up'),
  factor_guard: gl.getUniformLocation(program_ring, 'factor_guard'),
};
const uniform_dome_model_view_projection =
  gl.getUniformLocation(program_dome, 'view_projection');
// Veil programs take depth mapping too, having no camera of their own otherwise.
const uniform_disc_depth_near = gl.getUniformLocation(program_disc, 'depth_near');
const uniform_disc_depth_log = gl.getUniformLocation(program_disc, 'depth_log');
const uniform_disc_eye = gl.getUniformLocation(program_disc, 'eye');
const uniform_disc_forward = gl.getUniformLocation(program_disc, 'forward');
const uniform_disc_right = gl.getUniformLocation(program_disc, 'axis_right');
const uniform_disc_up = gl.getUniformLocation(program_disc, 'axis_up');
const uniform_disc_tangent = gl.getUniformLocation(program_disc, 'tangent_half_view');
const uniform_disc_aspect = gl.getUniformLocation(program_disc, 'aspect');
const uniform_dome_depth_near = gl.getUniformLocation(program_dome, 'depth_near');
const uniform_dome_depth_log = gl.getUniformLocation(program_dome, 'depth_log');
// Hold static corner geometry both veil shaders span records over.
//   Read from mesh.nim's own generators rather than hand-copied table that could drift
//   from references.
const CORNERS_DISC = new Float32Array(nimDiscCorners());
const CORNERS_DOME = new Float32Array(nimDomeCorners());
const COUNT_CORNERS_DISC = CORNERS_DISC.length / 2;
const COUNT_CORNERS_DOME = CORNERS_DOME.length / 3;
const buffer_disc_corners = createdBuffer();
gl.bindBuffer(gl.ARRAY_BUFFER, buffer_disc_corners);
gl.bufferData(gl.ARRAY_BUFFER, CORNERS_DISC, gl.STATIC_DRAW);
const buffer_dome_corners = createdBuffer();
gl.bindBuffer(gl.ARRAY_BUFFER, buffer_dome_corners);
gl.bufferData(gl.ARRAY_BUFFER, CORNERS_DOME, gl.STATIC_DRAW);
// Every segment of rim, six corners each, so one ring record draws whole circle.
const CORNERS_RING = new Float32Array(nimRingCorners());
const COUNT_CORNERS_RING = CORNERS_RING.length / 6;
const buffer_ring_corners = createdBuffer();
gl.bindBuffer(gl.ARRAY_BUFFER, buffer_ring_corners);
gl.bufferData(gl.ARRAY_BUFFER, CORNERS_RING, gl.STATIC_DRAW);
// Two triangles of unit square, one disc per point record.
const CORNERS_POINT = new Float32Array(nimPointCorners());
const COUNT_CORNERS_POINT = CORNERS_POINT.length / 2;
const buffer_point_corners = createdBuffer();
gl.bindBuffer(gl.ARRAY_BUFFER, buffer_point_corners);
gl.bufferData(gl.ARRAY_BUFFER, CORNERS_POINT, gl.STATIC_DRAW);

const buffers = {
  disc: createdBuffer(), dome: createdBuffer(), ring: createdBuffer(),
  ribbon: createdBuffer(), point: createdBuffer(),
  ribbon_furniture: createdBuffer(),
};
const STRIDE_POINT = 8 * 4;
const STRIDE_RIBBON = 16 * 4;
const STRIDE_DISC = 13 * 4;
const STRIDE_DOME = 8 * 4;
const STRIDE_RING = 14 * 4;

// One mesh handed to driver whole, ready to be drawn as one run or two.
//   Separate from drawing because two runs go out in different passes (see draw loop below), and
//   mesh uploaded twice frame would be one real cost of that split.
//   Bridge fills `Float32Array`s page owns and hands back views on them, so there is
//   nothing to convert here and nothing to stage: driver reads very memory
//   flatten wrote. Not staging array refilled from boxed `seq[float32]`; see `bridge.FlatBuffer`.
//   Anything else reaching this is mistake worth hearing about rather than silently copying
//   around.
// Read attribute layout literal as triples of location, float count and byte offset.
//   Array literal alone infers as list of unknown length, whose every read is possibly
//   absent; this states shape once rather than guarding each read.
function ATTRIBUTE_LAYOUT(rows: Array<[number, number, number]>): Array<[number, number, number]> {
  return rows;
}


function uploadBuffer(data: Float32Array, handle_buffer: WebGLBuffer, floats_each: number) {
  if (!(data instanceof Float32Array)) {
    throw new Error('uploadBuffer wants a Float32Array from the bridge, not ' + typeof data);
  }
  // Empty buffer uploads nothing and draws nothing, which zero says outright;
  //   `null` said same thing only by coercing to zero wherever count was used.
  if (data.length === 0) return 0;
  gl.bindBuffer(gl.ARRAY_BUFFER, handle_buffer);
  gl.bufferData(gl.ARRAY_BUFFER, data, gl.DYNAMIC_DRAW);
  return data.length / floats_each;
}

// One run of uploaded record buffer, drawn as instanced triangle pairs.
//   `count_over` is how many records at END are overlay run, exactly as `drawPoints`'s split;
//   run that does not start at first record re-points five instance attributes at its own first
//   byte, since WebGL1 has no base instance.
//   Mirrors `renderer.drawRibbonRun`.
function drawRibbons(
  handle_buffer: WebGLBuffer, count: number, count_over: number, is_overlay: boolean,
) {
  if (!count) return;
  const split = Math.max(0, count - Math.min(count_over || 0, count));
  const first = is_overlay ? split : 0;
  const span = is_overlay ? count - split : split;
  if (span === 0) return;
  gl.bindBuffer(gl.ARRAY_BUFFER, buffer_ribbon_corners);
  gl.enableVertexAttribArray(ribbon_attributes.corner);
  gl.vertexAttribPointer(ribbon_attributes.corner, 2, gl.FLOAT, false, 8, 0);
  instanced.divisor(ribbon_attributes.corner, 0);
  gl.bindBuffer(gl.ARRAY_BUFFER, handle_buffer);
  const base = first * STRIDE_RIBBON;
  for (const [attribute, floats, offset] of ATTRIBUTE_LAYOUT([
    [ribbon_attributes.tail, 3, 0], [ribbon_attributes.head, 3, 12],
    [ribbon_attributes.width, 1, 24], [ribbon_attributes.fog, 1, 28],
    [ribbon_attributes.tint_tail, 4, 32], [ribbon_attributes.tint_head, 4, 48],
  ])) {
    gl.enableVertexAttribArray(attribute);
    gl.vertexAttribPointer(attribute, floats, gl.FLOAT, false, STRIDE_RIBBON, base + offset);
    instanced.divisor(attribute, 1);
  }
  instanced.draw(gl.TRIANGLES, 0, 6, span);
  // Divisors are context state, not program state: left at one they would corrupt.
  //   plain program's reads of these same attribute indices next draw.
  for (const attribute of [ribbon_attributes.tail, ribbon_attributes.head, ribbon_attributes.width,
    ribbon_attributes.fog, ribbon_attributes.tint_tail, ribbon_attributes.tint_head]) {
    instanced.divisor(attribute, 0);
    gl.disableVertexAttribArray(attribute);
  }
}

// One run of uploaded ring buffer, drawn as instanced rims:
//   each instance is whole plane's circle, `COUNT_CORNERS_RING` corners of it.
//   Splits its two runs exactly as `drawRibbons` does, and re-points five instance attributes at
//   run's own first byte for same reason -- WebGL1 has no base instance.
//   Mirrors `renderer.drawRingRun`.
function drawRings(count: number, count_over: number, is_overlay: boolean) {
  if (!count) return;
  const split = Math.max(0, count - Math.min(count_over || 0, count));
  const first = is_overlay ? split : 0;
  const span = is_overlay ? count - split : split;
  if (span === 0) return;
  gl.bindBuffer(gl.ARRAY_BUFFER, buffer_ring_corners);
  for (const [attribute, floats, offset] of ATTRIBUTE_LAYOUT([
    [ring_attributes.arc, 4, 0], [ring_attributes.corner, 2, 16],
  ])) {
    gl.enableVertexAttribArray(attribute);
    gl.vertexAttribPointer(attribute, floats, gl.FLOAT, false, 24, offset);
    instanced.divisor(attribute, 0);
  }
  gl.bindBuffer(gl.ARRAY_BUFFER, buffers.ring);
  const base = first * STRIDE_RING;
  const records: Array<[number, number, number]> = [
    [ring_attributes.centre, 3, 0], [ring_attributes.arm_first, 3, 12],
    [ring_attributes.arm_second, 3, 24], [ring_attributes.fill, 4, 36],
    [ring_attributes.width, 1, 52],
  ];
  for (const [attribute, floats, offset] of records) {
    gl.enableVertexAttribArray(attribute);
    gl.vertexAttribPointer(attribute, floats, gl.FLOAT, false, STRIDE_RING, base + offset);
    instanced.divisor(attribute, 1);
  }
  instanced.draw(gl.TRIANGLES, 0, COUNT_CORNERS_RING, span);
  // Divisors are context state, not program state: left at one they would corrupt.
  //   plain program's reads of these same attribute indices next draw.
  for (const [attribute] of records) {
    instanced.divisor(attribute, 0);
    gl.disableVertexAttribArray(attribute);
  }
  for (const attribute of [ring_attributes.arc, ring_attributes.corner]) {
    gl.disableVertexAttribArray(attribute);
  }
}

// One instanced veil draw:
//   `record_attributes` re-pointed at run's first record (WebGL1 has no base instance), corner
//   attribute from static buffer, divisors reset after -- they are context state, and left at one
//   they would corrupt plain program's reads of same attribute indices.
//   Shared by disc and dome runs below.
function drawVeilInstances(
  buffer_corners: WebGLBuffer, floats_corner: number, count_corners: number,
  corner_attribute: number, handle_records: WebGLBuffer, stride: number,
  record_attributes: Array<[number, number, number]>, first: number, count: number,
) {
  gl.bindBuffer(gl.ARRAY_BUFFER, buffer_corners);
  gl.enableVertexAttribArray(corner_attribute);
  gl.vertexAttribPointer(corner_attribute, floats_corner, gl.FLOAT, false,
    floats_corner * 4, 0);
  instanced.divisor(corner_attribute, 0);
  gl.bindBuffer(gl.ARRAY_BUFFER, handle_records);
  const base = first * stride;
  for (const [attribute, floats, offset] of record_attributes) {
    gl.enableVertexAttribArray(attribute);
    gl.vertexAttribPointer(attribute, floats, gl.FLOAT, false, stride, base + offset);
    instanced.divisor(attribute, 1);
  }
  instanced.draw(gl.TRIANGLES, 0, count_corners, count);
  for (const [attribute] of record_attributes) {
    instanced.divisor(attribute, 0);
    gl.disableVertexAttribArray(attribute);
  }
}

// Walk one pass's stretch of veil draw order, drawing each run through its kind's program.
//   `veil_runs` is [kind, first, count] per run, `count_runs_over` how many runs at end
//   are overlay stretch.
//   Two veils then still blend in order scene emitted them; mirrors
//   `renderer.drawVeilRuns`.
function drawVeilRuns(
  veil_runs: Float32Array, count_runs_over: number, is_overlay: boolean,
) {
  const count_runs = veil_runs.length / 3;
  const split = count_runs - Math.min(count_runs_over || 0, count_runs);
  const begin = is_overlay ? split : 0;
  const end = is_overlay ? count_runs : split;
  for (let i = begin; i < end; i += 1) {
    const kind = veil_runs[3 * i] ?? 0;
    const first = veil_runs[3 * i + 1] ?? 0;
    const count = veil_runs[3 * i + 2] ?? 0;
    if (kind === 0) {
      gl.useProgram(program_disc);
      drawVeilInstances(buffer_disc_corners, 2, COUNT_CORNERS_DISC, disc_attributes.corner,
        buffers.disc, STRIDE_DISC, ATTRIBUTE_LAYOUT([
          [disc_attributes.centre, 3, 0], [disc_attributes.arm_first, 3, 12],
          [disc_attributes.arm_second, 3, 24], [disc_attributes.fill, 4, 36],
        ]), first, count);
    } else {
      gl.useProgram(program_dome);
      drawVeilInstances(buffer_dome_corners, 3, COUNT_CORNERS_DOME, dome_attributes.unit,
        buffers.dome, STRIDE_DOME, ATTRIBUTE_LAYOUT([
          [dome_attributes.centre_radius, 4, 0], [dome_attributes.tint, 4, 16],
        ]), first, count);
    }
  }
}

// One run of uploaded point records, drawn as instanced camera-facing discs.
//   `count_over` is how many records at END are overlay run; `is_overlay` picks which of
//   two runs to draw. Re-points three instance attributes at run's own first byte, since
//   WebGL1 has no base instance, and resets divisors after, as `drawRings` does.
//   Mirrors `renderer.drawPointRun`.
function drawPoints(count: number, count_over: number, is_overlay: boolean) {
  if (!count) return;
  const split = Math.max(0, count - Math.min(count_over || 0, count));
  const first = is_overlay ? split : 0;
  const span = is_overlay ? count - split : split;
  if (span === 0) return;
  gl.bindBuffer(gl.ARRAY_BUFFER, buffer_point_corners);
  gl.enableVertexAttribArray(point_attributes.corner);
  gl.vertexAttribPointer(point_attributes.corner, 2, gl.FLOAT, false, 8, 0);
  instanced.divisor(point_attributes.corner, 0);
  gl.bindBuffer(gl.ARRAY_BUFFER, buffers.point);
  const base = first * STRIDE_POINT;
  const records: Array<[number, number, number]> = [
    [point_attributes.centre, 3, 0], [point_attributes.radius, 1, 12],
    [point_attributes.colour, 4, 16],
  ];
  for (const [attribute, floats, offset] of records) {
    gl.enableVertexAttribArray(attribute);
    gl.vertexAttribPointer(attribute, floats, gl.FLOAT, false, STRIDE_POINT, base + offset);
    instanced.divisor(attribute, 1);
  }
  instanced.draw(gl.TRIANGLE_STRIP, 0, COUNT_CORNERS_POINT, span);
  for (const [attribute] of records) {
    instanced.divisor(attribute, 0);
    gl.disableVertexAttribArray(attribute);
  }
  gl.disableVertexAttribArray(point_attributes.corner);
}

function rgbToCss(rgb: number[]) {
  const byteOf = (c: number) =>
    Math.round(Math.min(1, Math.max(0, c)) * 255).toString(16).padStart(2, '0');
  return '#' + rgb.map(byteOf).join('');
}

gl.enable(gl.DEPTH_TEST);
gl.enable(gl.BLEND);
gl.blendFunc(gl.SRC_ALPHA, gl.ONE_MINUS_SRC_ALPHA);
const backdrop = nimBackdropColor();
gl.clearColor(backdrop[0] ?? 0, backdrop[1] ?? 0, backdrop[2] ?? 0, 1.0);
document.documentElement.style.setProperty('--bg', rgbToCss(backdrop));
