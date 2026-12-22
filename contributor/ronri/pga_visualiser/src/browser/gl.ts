// WebGL context, shader sources, programs and buffer upload; not Nim because these reach browser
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

// Fan one point record into camera-facing quad at its own radius.
//   Sibling copy of `mesh.radiusDrawnAt` and of GLSL 3.30 source in `renderer.nim`;
//   change to any one is not finished until other two are checked.
//   Quad spans camera's screen axes at centre's depth, so disc shrinks with distance
//   exactly as perspective says and floors at `diameter_least` pixels. Behind near plane
//   it collapses to clip-space point outside frustum.
const SOURCE_VERTEX_POINT = `
  attribute vec2 in_corner;
  attribute vec3 in_centre;
  attribute float in_radius;
  attribute vec4 in_colour;
  uniform mat4 view_projection;
  uniform vec3 eye;
  uniform vec3 forward;
  uniform vec3 axis_right;
  uniform vec3 axis_up;
  uniform float depth_near;
  uniform float tangent_half_view;
  uniform float height_pixels;
  uniform float diameter_least;
  uniform float depth_log;
  varying vec4 vertex_colour;
  varying vec2 vertex_corner;
  varying float vertex_radius_pixels;
  varying vec3 vertex_light;
  varying float vertex_depth;
  void main() {
    float depth = dot(in_centre - eye, forward);
    if (depth < depth_near) {
      gl_Position = vec4(0.0, 0.0, 2.0, 1.0);
      vertex_colour = vec4(0.0);
      vertex_corner = vec2(0.0);
      vertex_radius_pixels = 0.0;
      vertex_light = vec3(0.0);
      vertex_depth = 1.0;
      return;
    }
    float world_per_pixel = 2.0*depth*tangent_half_view/height_pixels;
    float radius = max(in_radius, 0.5*diameter_least*world_per_pixel);
    vec3 at = in_centre + in_corner.x*radius*axis_right + in_corner.y*radius*axis_up;
    gl_Position = view_projection*vec4(at, 1.0);
    vertex_depth = gl_Position.w;
    vertex_colour = in_colour;
    vertex_corner = in_corner;
    vertex_radius_pixels = radius/world_per_pixel;
    vertex_light = vec3(axis_right.z, axis_up.z, -forward.z);
  }
`;
// Round point's quad into disc, fading its last pixel of rim, shaded as sphere.
//   Corner pair is unit-circle coordinate, so edge is where its length passes one, and
//   sphere's normal is that pair with height lifted off it. Every disc is lit: Lambert
//   toward world's up, turned into camera's basis by vertex stage, over `ambient` floor.
//   Sibling of GLSL 3.30 source in `renderer.nim`.
const SOURCE_FRAGMENT_POINT = `
  precision mediump float;
  varying highp float vertex_depth;
  uniform highp float depth_near;
  uniform highp float depth_log;
  varying vec4 vertex_colour;
  varying vec2 vertex_corner;
  varying float vertex_radius_pixels;
  varying vec3 vertex_light;
  uniform float ambient;
  void main() {
    float reach = length(vertex_corner);
    if (reach > 1.0) discard;
  #ifdef DEPTH_FRAGMENT
    gl_FragDepthEXT = 0.5*log2(vertex_depth/depth_near)*depth_log;
  #endif
    float edge = clamp((1.0 - reach)*vertex_radius_pixels, 0.0, 1.0);
    vec3 normal = vec3(vertex_corner, sqrt(max(0.0, 1.0 - reach*reach)));
    float shade = ambient + (1.0 - ambient)*max(0.0, dot(normal, vertex_light));
    gl_FragColor = vec4(vertex_colour.rgb*shade, vertex_colour.a*edge);
  }
`;
// Plain colour pass-through, every veil program's fragment stage.
const SOURCE_FRAGMENT = `
  precision mediump float;
  varying highp float vertex_depth;
  uniform highp float depth_near;
  uniform highp float depth_log;
  varying vec4 vertex_colour;
  void main() {
  #ifdef DEPTH_FRAGMENT
    gl_FragDepthEXT = 0.5*log2(vertex_depth/depth_near)*depth_log;
  #endif
    gl_FragColor = vertex_colour;
  }
`;

// Driver reports absent object as `null` for every `create*` call, and page cannot draw
//   through any of them, so each is named where it fails rather than carried onward as
//   nothing (Article IV.4).
function compileShader(type: GLenum, src: string): WebGLShader {
  const shader = gl.createShader(type);
  if (shader === null) throw new Error('Shader not created.');
  gl.shaderSource(shader, preludeOf(type) + src);
  gl.compileShader(shader);
  if (!gl.getShaderParameter(shader, gl.COMPILE_STATUS)) {
    throw new Error(gl.getShaderInfoLog(shader) ?? 'Shader failed to compile.');
  }
  return shader;
}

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
// **One source, two dialects.** Each source is written in GLSL ES 1.00, and prelude maps its
//   words onto 3.00 under WebGL2. `DEPTH_FRAGMENT` stands for per-fragment depth, core in
//   3.00 and `EXT_frag_depth` in 1.00; sources never name extension's own macro, since names
//   that open `GL_` are driver's, and define none in 3.00.
//   Without per-fragment depth, depth stays what clip position gives, linear in projective
//   depth, and far field's fault returns; see `camera.depthClip`.
//   Clip position itself is never rewritten with logarithm: clipper interpolates clip
//   coordinates linearly, so fan corner behind eye, mapped far past far plane, had its
//   triangle cut beside its centre and plane's disc ended at hard chord under camera.
const PRELUDE_VERTEX_TWO = '#version 300 es\n#define attribute in\n#define varying out\n';
const PRELUDE_FRAGMENT_TWO = '#version 300 es\n#define varying in\n#define DEPTH_FRAGMENT 1\n'
  + '#define gl_FragDepthEXT gl_FragDepth\nout highp vec4 colour_fragment;\n'
  + '#define gl_FragColor colour_fragment\n';
const PRELUDE_FRAGMENT_ONE = '#extension GL_EXT_frag_depth : enable\n'
  + '#ifdef GL_EXT_frag_depth\n#define DEPTH_FRAGMENT 1\n#endif\n';
function preludeOf(type: GLenum): string {
  if (context_two !== null) {
    return type === gl.VERTEX_SHADER ? PRELUDE_VERTEX_TWO : PRELUDE_FRAGMENT_TWO;
  }
  return type === gl.VERTEX_SHADER ? '' : PRELUDE_FRAGMENT_ONE;
}
// Asked before any shader compiles, so WebGL1's `#extension` finds it.
if (context_two === null) gl.getExtension('EXT_frag_depth');
const program = createdProgram();
gl.attachShader(program, compileShader(gl.VERTEX_SHADER, SOURCE_VERTEX_POINT));
gl.attachShader(program, compileShader(gl.FRAGMENT_SHADER, SOURCE_FRAGMENT_POINT));
gl.linkProgram(program);
if (!gl.getProgramParameter(program, gl.LINK_STATUS)) {
  throw new Error(gl.getProgramInfoLog(program) ?? 'Program failed to link.');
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

// Widen one 16-float ribbon record into corner this invocation is.
//   Sibling copy of `mesh.expandRibbon`, reference suite pins to algebra, and of GLSL
//   3.30 source in `renderer.nim`; change to any one of three is not finished until
//   other two are checked.
//   Clip to near plane, stepping crossing from end it stands nearer (see
//   `mesh.expandRibbon` for what steps from far end cost), blend cut end's tint by same
//   step, cut to guard pyramid `mesh.FACTOR_GUARD` half-views wide same way, derive
//   across as cross join reduces to, and step off by half width of this end's own
//   world-per-pixel.
const SOURCE_VERTEX_RIBBON = `
  attribute vec2 in_corner;
  attribute vec3 in_tail;
  attribute vec3 in_head;
  attribute float in_width;
  attribute float in_fog;
  attribute vec4 in_tint_tail;
  attribute vec4 in_tint_head;
  uniform mat4 view_projection;
  uniform vec3 eye;
  uniform vec3 forward;
  uniform float depth_near;
  uniform float tangent_half_view;
  uniform float height_pixels;
  uniform float depth_log;
  uniform vec3 axis_right;
  uniform vec3 axis_up;
  uniform float factor_guard;
  varying vec4 vertex_colour;
  varying vec3 vertex_world;
  varying float vertex_fog;
  varying float vertex_depth;
  void cutGuard(float room_near, float room_far, inout vec2 kept) {
    if (room_near < 0.0 && room_far < 0.0) kept = vec2(1.0, 0.0);
    else if (room_near < 0.0) kept.x = max(kept.x, room_near/(room_near - room_far));
    else if (room_far < 0.0) kept.y = min(kept.y, room_near/(room_near - room_far));
  }
  vec3 steppedFrom(vec3 near_end, vec3 far_end, float fraction) {
    if (fraction < 0.5) return near_end + fraction*(far_end - near_end);
    return far_end + (fraction - 1.0)*(far_end - near_end);
  }
  void main() {
    vertex_fog = in_fog;
    float depth_tail = dot(in_tail - eye, forward);
    float depth_head = dot(in_head - eye, forward);
    vec3 across_raw = cross(in_head - in_tail, eye - in_tail);
    float across_length = length(across_raw);
    if (max(depth_tail, depth_head) < depth_near || across_length < 1e-12) {
      gl_Position = vec4(0.0, 0.0, 2.0, 1.0);
      vertex_colour = vec4(0.0);
      vertex_world = in_tail;
      vertex_depth = 1.0;
      return;
    }
    vec3 near_end = in_tail;
    vec3 far_end = in_head;
    vec4 tint_near = in_tint_tail;
    vec4 tint_far = in_tint_head;
    if (min(depth_tail, depth_head) < depth_near) {
      float toward_head = (depth_near - depth_tail)/(depth_head - depth_tail);
      vec3 crossing;
      if (toward_head < 0.5) crossing = in_tail + toward_head*(in_head - in_tail);
      else crossing = in_head + (toward_head - 1.0)*(in_head - in_tail);
      vec4 tint_crossing = mix(in_tint_tail, in_tint_head, toward_head);
      if (depth_tail < depth_near) { near_end = crossing; tint_near = tint_crossing; }
      else { far_end = crossing; tint_far = tint_crossing; }
    }
    float slope = factor_guard*tangent_half_view;
    vec3 off_near = near_end - eye;
    vec3 off_far = far_end - eye;
    float reach_near = slope*dot(off_near, forward);
    float reach_far = slope*dot(off_far, forward);
    vec2 kept = vec2(0.0, 1.0);
    cutGuard(reach_near - dot(off_near, axis_right), reach_far - dot(off_far, axis_right), kept);
    cutGuard(reach_near + dot(off_near, axis_right), reach_far + dot(off_far, axis_right), kept);
    cutGuard(reach_near - dot(off_near, axis_up), reach_far - dot(off_far, axis_up), kept);
    cutGuard(reach_near + dot(off_near, axis_up), reach_far + dot(off_far, axis_up), kept);
    if (kept.x >= kept.y) {
      gl_Position = vec4(0.0, 0.0, 2.0, 1.0);
      vertex_colour = vec4(0.0);
      vertex_world = in_tail;
      vertex_depth = 1.0;
      return;
    }
    vec3 cut_in = steppedFrom(near_end, far_end, kept.x);
    vec3 cut_out = steppedFrom(near_end, far_end, kept.y);
    vec4 tint_in = mix(tint_near, tint_far, kept.x);
    vec4 tint_out = mix(tint_near, tint_far, kept.y);
    near_end = cut_in;
    far_end = cut_out;
    tint_near = tint_in;
    tint_far = tint_out;
    vec3 across = across_raw/across_length;
    vec3 at = mix(near_end, far_end, in_corner.x);
    float depth_at = max(dot(at - eye, forward), depth_near);
    float world_per_pixel = 2.0*depth_at*tangent_half_view/height_pixels;
    at += in_corner.y*0.5*in_width*world_per_pixel*across;
    gl_Position = view_projection*vec4(at, 1.0);
    vertex_depth = gl_Position.w;
    vertex_world = at;
    vertex_colour = mix(tint_near, tint_far, in_corner.x);
  }
`;
// Fade fogged record by its distance from eye, per fragment.
//   Sibling copy of `mesh.alphaGridFade`, reference fog is held to, and of GLSL 3.30
//   fragment source in `renderer.nim`; change to any one of three is not finished
//   until other two are checked.
//   Per fragment rather than per vertex, so fade is exact along record of any length,
//   which is what lets lattice line be one record instead of chain of fade pieces.
//   Record with fog zero passes through untouched, which is every scene ribbon.
const SOURCE_FRAGMENT_RIBBON = `
  precision mediump float;
  varying highp float vertex_depth;
  uniform highp float depth_near;
  uniform highp float depth_log;
  varying vec4 vertex_colour;
  varying highp vec3 vertex_world;
  varying highp float vertex_fog;
  uniform highp vec3 eye;
  uniform highp float fog_radius_full;
  uniform highp float fog_radius_gone;
  void main() {
  #ifdef DEPTH_FRAGMENT
    gl_FragDepthEXT = 0.5*log2(vertex_depth/depth_near)*depth_log;
  #endif
    highp float fade = 1.0 - clamp(
      (distance(vertex_world, eye) - fog_radius_full)/(fog_radius_gone - fog_radius_full), 0.0, 1.0
    );
    gl_FragColor = vec4(
      vertex_colour.rgb, vertex_colour.a*mix(1.0, fade, clamp(vertex_fog, 0.0, 1.0))
    );
  }
`;
const program_ribbon = createdProgram();
gl.attachShader(program_ribbon, compileShader(gl.VERTEX_SHADER, SOURCE_VERTEX_RIBBON));
gl.attachShader(program_ribbon, compileShader(gl.FRAGMENT_SHADER, SOURCE_FRAGMENT_RIBBON));
gl.linkProgram(program_ribbon);
if (!gl.getProgramParameter(program_ribbon, gl.LINK_STATUS)) {
  throw new Error(gl.getProgramInfoLog(program_ribbon) ?? 'Program failed to link.');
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

// Span one 13-float disc record over box of its sphere, tightened to its rim's picture where
//   whole rim stands ahead, turned to its plane and stopped at plane's vanishing line, and
//   cast ray per fragment.
//   Sibling copy of `mesh.viewBoxOfDisc`, `mesh.expandDiscCorner` and
//   `mesh.hitDiscAlong`, references suite pins, and of GLSL 3.30 source in
//   `renderer.nim`; change to any one of three is not finished until other two are
//   checked.
//   View is turned about sight axis until plane's normal, signed toward eye's side, points
//   up; unturned where normal lies along sight. Each turned axis is bounded by sphere's limb
//   in that axis's plane with sight axis, centre's bearing plus and minus half-angle sphere
//   subtends, tangent bounded past quarter turn; whole turned view where sphere holds eye.
//   Box then tightens to rim's own picture where centre's depth passes 1.001 times rim's
//   depth swing, `mesh.FACTOR_RIM_AHEAD`: extremes are roots of `a*t^2 - 2*b*t + c`, both
//   axes at once, padded by 0.002, `mesh.MARGIN_BOX_RIM`.
//   Floor then rises to vanishing line, below which no ray meets plane in front of eye.
//   Corner is box's middle plus corner scaled by half extents, turned back, so quad is box.
//   Depth is fragment's own; on WebGL1 without `EXT_frag_depth` disc rests at its centre's
//   logarithmic depth.
//   Not fan of corners on plane itself: clipper's sliver of corner behind eye grazes to nothing.
const SOURCE_VERTEX_DISC = `
  attribute vec2 in_corner;
  attribute vec3 in_centre;
  attribute vec3 in_arm_first;
  attribute vec3 in_arm_second;
  attribute vec4 in_fill;
  uniform vec3 eye;
  uniform vec3 forward;
  uniform vec3 axis_right;
  uniform vec3 axis_up;
  uniform float tangent_half_view;
  uniform float aspect;
  uniform float depth_near;
  uniform float depth_log;
  varying vec4 vertex_colour;
  varying vec2 vertex_view;
  varying vec3 vertex_to_centre;
  varying vec3 vertex_arm_first;
  varying vec3 vertex_arm_second;
  float tanBounded(float angle) {
    if (angle >= 0.5*3.14159265) return 1.0e6;
    if (angle <= -0.5*3.14159265) return -1.0e6;
    return tan(angle);
  }
  void main() {
    vec3 to_centre = in_centre - eye;
    vec3 normal = cross(in_arm_first, in_arm_second);
    float radius = length(in_arm_first);
    float side = sign(dot(to_centre, normal));
    vec2 lateral = side*vec2(dot(normal, axis_right), dot(normal, axis_up));
    float reach_lateral = length(lateral);
    vec2 turn_up = reach_lateral > 0.0 ? lateral/reach_lateral : vec2(0.0, 1.0);
    vec2 turn_across = vec2(turn_up.y, -turn_up.x);
    vec2 view = vec2(tangent_half_view*aspect, tangent_half_view);
    vec2 extent = vec2(dot(abs(turn_across), view), dot(abs(turn_up), view));
    vec3 right_turned = turn_across.x*axis_right + turn_across.y*axis_up;
    vec3 up_turned = turn_up.x*axis_right + turn_up.y*axis_up;
    float across = dot(to_centre, right_turned);
    float rise = dot(to_centre, up_turned);
    float depth = dot(to_centre, forward);
    float reach_across = length(vec2(across, depth));
    float reach_up = length(vec2(rise, depth));
    vec2 corner_min = vec2(-1.0);
    vec2 corner_max = vec2(1.0);
    if (min(reach_across, reach_up) > radius) {
      float bearing_across = atan(across, depth);
      float spread_across = asin(radius/reach_across);
      float bearing_up = atan(rise, depth);
      float spread_up = asin(radius/reach_up);
      corner_min = clamp(vec2(tanBounded(bearing_across - spread_across),
        tanBounded(bearing_up - spread_up))/extent, -1.0, 1.0);
      corner_max = clamp(vec2(tanBounded(bearing_across + spread_across),
        tanBounded(bearing_up + spread_up))/extent, -1.0, 1.0);
    }
    vec2 swings = vec2(dot(in_arm_first, forward), dot(in_arm_second, forward));
    if (depth > 1.001*length(swings)) {
      vec2 arms_across = vec2(dot(in_arm_first, right_turned), dot(in_arm_second, right_turned));
      vec2 arms_up = vec2(dot(in_arm_first, up_turned), dot(in_arm_second, up_turned));
      float a = depth*depth - dot(swings, swings);
      vec2 b = vec2(across*depth - dot(arms_across, swings), rise*depth - dot(arms_up, swings));
      vec2 c = vec2(across*across - dot(arms_across, arms_across),
        rise*rise - dot(arms_up, arms_up));
      vec2 root = sqrt(max(b*b - a*c, 0.0));
      corner_min = max(corner_min, clamp((b - root)/a/extent - 0.002, -1.0, 1.0));
      corner_max = min(corner_max, clamp((b + root)/a/extent + 0.002, -1.0, 1.0));
    }
    float facing = side*dot(normal, forward);
    float line_vanishing = reach_lateral > 0.0
      ? clamp(-facing/(reach_lateral*extent.y), -2.0, 2.0) : (facing > 0.0 ? -2.0 : 2.0);
    corner_min.y = min(max(corner_min.y, line_vanishing), corner_max.y);
    vec2 turned = 0.5*(corner_min + corner_max) + in_corner*0.5*(corner_max - corner_min);
    vertex_view = (turned.x*extent.x*turn_across + turned.y*extent.y*turn_up)/view;
    float centre_depth = clamp(log2(max(depth, depth_near)/depth_near)*depth_log - 1.0,
      -1.0, 1.0);
    gl_Position = vec4(vertex_view, centre_depth, 1.0);
    vertex_colour = in_fill;
    vertex_to_centre = to_centre;
    vertex_arm_first = in_arm_first;
    vertex_arm_second = in_arm_second;
  }
`;
// Fill disc's box by casting each fragment's own ray at plane; see `SOURCE_VERTEX_DISC`.
//   Ray is sight axis plus lateral step for fragment's view fraction, so distance along
//   it is view depth. Discarded where ray runs along plane, meets it behind eye, or lands
//   past rim. Nearer than near plane is still drawn, at buffer's floor.
const SOURCE_FRAGMENT_DISC = `
  #ifdef GL_FRAGMENT_PRECISION_HIGH
  precision highp float;
  #else
  precision mediump float;
  #endif
  uniform vec3 forward;
  uniform vec3 axis_right;
  uniform vec3 axis_up;
  uniform float tangent_half_view;
  uniform float aspect;
  uniform float depth_near;
  uniform float depth_log;
  varying vec4 vertex_colour;
  varying vec2 vertex_view;
  varying vec3 vertex_to_centre;
  varying vec3 vertex_arm_first;
  varying vec3 vertex_arm_second;
  void main() {
    vec3 ray = forward + (vertex_view.x*aspect*tangent_half_view)*axis_right
      + (vertex_view.y*tangent_half_view)*axis_up;
    vec3 normal = cross(vertex_arm_first, vertex_arm_second);
    float rate = dot(ray, normal);
    if (rate == 0.0) discard;
    float depth = dot(vertex_to_centre, normal)/rate;
    if (depth <= 0.0) discard;
    vec3 hit = depth*ray - vertex_to_centre;
    float first = dot(hit, vertex_arm_first)/dot(vertex_arm_first, vertex_arm_first);
    float second = dot(hit, vertex_arm_second)/dot(vertex_arm_second, vertex_arm_second);
    if (first*first + second*second > 1.0) discard;
  #ifdef DEPTH_FRAGMENT
    gl_FragDepthEXT = clamp(0.5*log2(max(depth, depth_near)/depth_near)*depth_log, 0.0, 1.0);
  #endif
    gl_FragColor = vertex_colour;
  }
`;
// Sibling copy of `mesh.expandDomeVertex`, under same three-way rule:
//   each corner is centre plus its own unit direction scaled by radius.
const SOURCE_VERTEX_DOME = `
  attribute vec3 in_unit;
  attribute vec4 in_centre_radius;
  attribute vec4 in_tint;
  uniform mat4 view_projection;
  uniform float depth_near;
  uniform float depth_log;
  varying vec4 vertex_colour;
  varying float vertex_depth;
  void main() {
    vec3 at = in_centre_radius.xyz + in_centre_radius.w*in_unit;
    gl_Position = view_projection*vec4(at, 1.0);
    vertex_depth = gl_Position.w;
    vertex_colour = in_tint;
  }
`;
// Widen one 14-float ring record into plane's whole rim.
//   Sibling copy of `mesh.expandRingVertex`, reference suite pins, and of GLSL 3.30
//   source in `renderer.nim`; change to any one of three is not finished until other
//   two are checked.
//   Static corner buffer carries every segment of closed walk, so this one instance
//   draws all `SEGMENTS_CIRCLE_HORIZON` of them.
//   Two steps, and second is not new.
//     Place segment's ends on circle, as `mesh.expandRingVertex` steps them,
//     `centre + cos*arm_first + sin*arm_second`, then widen that pair by ribbon
//     source's own body, verbatim: near clip, guard cut, across join reduces to, and
//     half width of this end's world-per-pixel.
//     Rim is line, and there is one rule for how wide line is drawn.
//   Tint is flat, so ribbon's blend between two ends collapses to `aFill`, and fog is
//   always zero, so this shares plain fragment stage rather than ribbon's fading one.
const SOURCE_VERTEX_RING = `
  attribute vec4 in_arc;
  attribute vec2 in_corner;
  attribute vec3 in_centre;
  attribute vec3 in_arm_first;
  attribute vec3 in_arm_second;
  attribute vec4 in_fill;
  attribute float in_width;
  uniform mat4 view_projection;
  uniform vec3 eye;
  uniform vec3 forward;
  uniform float depth_near;
  uniform float tangent_half_view;
  uniform float height_pixels;
  uniform float depth_log;
  uniform vec3 axis_right;
  uniform vec3 axis_up;
  uniform float factor_guard;
  varying vec4 vertex_colour;
  varying float vertex_depth;
  void cutGuard(float room_near, float room_far, inout vec2 kept) {
    if (room_near < 0.0 && room_far < 0.0) kept = vec2(1.0, 0.0);
    else if (room_near < 0.0) kept.x = max(kept.x, room_near/(room_near - room_far));
    else if (room_far < 0.0) kept.y = min(kept.y, room_near/(room_near - room_far));
  }
  vec3 steppedFrom(vec3 near_end, vec3 far_end, float fraction) {
    if (fraction < 0.5) return near_end + fraction*(far_end - near_end);
    return far_end + (fraction - 1.0)*(far_end - near_end);
  }
  void main() {
    vec3 tail = in_centre + in_arc.x*in_arm_first + in_arc.y*in_arm_second;
    vec3 head = in_centre + in_arc.z*in_arm_first + in_arc.w*in_arm_second;
    float depth_tail = dot(tail - eye, forward);
    float depth_head = dot(head - eye, forward);
    vec3 across_raw = cross(head - tail, eye - tail);
    float across_length = length(across_raw);
    if (max(depth_tail, depth_head) < depth_near || across_length < 1e-12) {
      gl_Position = vec4(0.0, 0.0, 2.0, 1.0);
      vertex_colour = vec4(0.0);
      vertex_depth = 1.0;
      return;
    }
    vec3 near_end = tail;
    vec3 far_end = head;
    if (min(depth_tail, depth_head) < depth_near) {
      float toward_head = (depth_near - depth_tail)/(depth_head - depth_tail);
      vec3 crossing;
      if (toward_head < 0.5) crossing = tail + toward_head*(head - tail);
      else crossing = head + (toward_head - 1.0)*(head - tail);
      if (depth_tail < depth_near) near_end = crossing;
      else far_end = crossing;
    }
    float slope = factor_guard*tangent_half_view;
    vec3 off_near = near_end - eye;
    vec3 off_far = far_end - eye;
    float reach_near = slope*dot(off_near, forward);
    float reach_far = slope*dot(off_far, forward);
    vec2 kept = vec2(0.0, 1.0);
    cutGuard(reach_near - dot(off_near, axis_right), reach_far - dot(off_far, axis_right), kept);
    cutGuard(reach_near + dot(off_near, axis_right), reach_far + dot(off_far, axis_right), kept);
    cutGuard(reach_near - dot(off_near, axis_up), reach_far - dot(off_far, axis_up), kept);
    cutGuard(reach_near + dot(off_near, axis_up), reach_far + dot(off_far, axis_up), kept);
    if (kept.x >= kept.y) {
      gl_Position = vec4(0.0, 0.0, 2.0, 1.0);
      vertex_colour = vec4(0.0);
      vertex_depth = 1.0;
      return;
    }
    vec3 cut_in = steppedFrom(near_end, far_end, kept.x);
    vec3 cut_out = steppedFrom(near_end, far_end, kept.y);
    near_end = cut_in;
    far_end = cut_out;
    vec3 across = across_raw/across_length;
    vec3 at = mix(near_end, far_end, in_corner.x);
    float depth_at = max(dot(at - eye, forward), depth_near);
    float world_per_pixel = 2.0*depth_at*tangent_half_view/height_pixels;
    at += in_corner.y*0.5*in_width*world_per_pixel*across;
    gl_Position = view_projection*vec4(at, 1.0);
    vertex_depth = gl_Position.w;
    vertex_colour = in_fill;
  }
`;
function linkVeilProgram(
  source_vertex: string, source_fragment: string = SOURCE_FRAGMENT,
): WebGLProgram {
  const handle = createdProgram();
  gl.attachShader(handle, compileShader(gl.VERTEX_SHADER, source_vertex));
  gl.attachShader(handle, compileShader(gl.FRAGMENT_SHADER, source_fragment));
  gl.linkProgram(handle);
  if (!gl.getProgramParameter(handle, gl.LINK_STATUS)) {
    throw new Error(gl.getProgramInfoLog(handle) ?? 'Program failed to link.');
  }
  return handle;
}
const program_disc = linkVeilProgram(SOURCE_VERTEX_DISC, SOURCE_FRAGMENT_DISC);
const program_dome = linkVeilProgram(SOURCE_VERTEX_DOME);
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
const program_ring = linkVeilProgram(SOURCE_VERTEX_RING);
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
