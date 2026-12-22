// WebGL context, shader sources, programs and buffer upload; not Nim because these reach browser
//   APIs Nim's JS backend does not express.
//   Presentation alone: every join, meet, pick, drag and camera move is computed by
//   bridge, compiled from same modules desktop draws through (Article II.9).
//   Concatenated into page in order `tools/build.nim` names; see its `SCRIPTS`.

/* ---------------------------------------------------------------------- */
/* Everything above this script is `pga`, `objects`, `mesh`, `camera`,    */
/* `scene`, `picking`, `interaction` and `storyboard`, compiled to JS by  */
/* `nim js` from `src/browser/bridge.nim`: every join, meet, pick,        */
/* drag and camera move below runs that compiled code, never JS rewrite.  */
/* This script is presentation only: WebGL, DOM and pointer input, role   */
/* OpenGL/SDL/Dear ImGui play over desktop app's identical geometry. See  */
/* `bridge.nim` doc for what deliberately does NOT carry over.            */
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
//   exactly as perspective says and floors at `uDiameterLeast` pixels. Behind near plane
//   it collapses to clip-space point outside frustum.
const SOURCE_VERTEX_POINT = `
  attribute vec2 aCorner;
  attribute vec3 aCentre;
  attribute float aRadius;
  attribute vec4 aColor;
  uniform mat4 uModelViewProjection;
  uniform vec3 uEye;
  uniform vec3 uForward;
  uniform vec3 uRight;
  uniform vec3 uUp;
  uniform float uDepthNear;
  uniform float uTangentHalfView;
  uniform float uHeightPixels;
  uniform float uDiameterLeast;
  uniform float uDepthLog;
  varying vec4 vColor;
  varying vec2 vCorner;
  varying float vRadiusPixels;
  varying vec3 vLight;
  varying float vDepth;
  void main() {
    float depth = dot(aCentre - uEye, uForward);
    if (depth < uDepthNear) {
      gl_Position = vec4(0.0, 0.0, 2.0, 1.0);
      vColor = vec4(0.0);
      vCorner = vec2(0.0);
      vRadiusPixels = 0.0;
      vLight = vec3(0.0);
      vDepth = 1.0;
      return;
    }
    float world_per_pixel = 2.0*depth*uTangentHalfView/uHeightPixels;
    float radius = max(aRadius, 0.5*uDiameterLeast*world_per_pixel);
    vec3 at = aCentre + aCorner.x*radius*uRight + aCorner.y*radius*uUp;
    gl_Position = uModelViewProjection*vec4(at, 1.0);
    vDepth = gl_Position.w;
    vColor = aColor;
    vCorner = aCorner;
    vRadiusPixels = radius/world_per_pixel;
    vLight = vec3(uRight.z, uUp.z, -uForward.z);
  }
`;
// Round point's quad into disc, fading its last pixel of rim, shaded as sphere.
//   Corner pair is unit-circle coordinate, so edge is where its length passes one, and
//   sphere's normal is that pair with height lifted off it. Every disc is lit: Lambert
//   toward world's up, turned into camera's basis by vertex stage, over `uAmbient` floor.
//   Sibling of GLSL 3.30 source in `renderer.nim`.
const SOURCE_FRAGMENT_POINT = `
  precision mediump float;
  varying highp float vDepth;
  uniform highp float uDepthNear;
  uniform highp float uDepthLog;
  varying vec4 vColor;
  varying vec2 vCorner;
  varying float vRadiusPixels;
  varying vec3 vLight;
  uniform float uAmbient;
  void main() {
    float reach = length(vCorner);
    if (reach > 1.0) discard;
  #ifdef DEPTH_FRAGMENT
    gl_FragDepthEXT = 0.5*log2(vDepth/uDepthNear)*uDepthLog;
  #endif
    float edge = clamp((1.0 - reach)*vRadiusPixels, 0.0, 1.0);
    vec3 normal = vec3(vCorner, sqrt(max(0.0, 1.0 - reach*reach)));
    float shade = uAmbient + (1.0 - uAmbient)*max(0.0, dot(normal, vLight));
    gl_FragColor = vec4(vColor.rgb*shade, vColor.a*edge);
  }
`;
// Plain colour pass-through, every veil program's fragment stage.
const SOURCE_FRAGMENT = `
  precision mediump float;
  varying highp float vDepth;
  uniform highp float uDepthNear;
  uniform highp float uDepthLog;
  varying vec4 vColor;
  void main() {
  #ifdef DEPTH_FRAGMENT
    gl_FragDepthEXT = 0.5*log2(vDepth/uDepthNear)*uDepthLog;
  #endif
    gl_FragColor = vColor;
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
  corner: gl.getAttribLocation(program, 'aCorner'),
  centre: gl.getAttribLocation(program, 'aCentre'),
  radius: gl.getAttribLocation(program, 'aRadius'),
  colour: gl.getAttribLocation(program, 'aColor'),
};
const point_uniforms = {
  model_view_projection: gl.getUniformLocation(program, 'uModelViewProjection'),
  eye: gl.getUniformLocation(program, 'uEye'),
  forward: gl.getUniformLocation(program, 'uForward'),
  right: gl.getUniformLocation(program, 'uRight'),
  up: gl.getUniformLocation(program, 'uUp'),
  depth_near: gl.getUniformLocation(program, 'uDepthNear'),
  tangent: gl.getUniformLocation(program, 'uTangentHalfView'),
  height: gl.getUniformLocation(program, 'uHeightPixels'),
  diameter_least: gl.getUniformLocation(program, 'uDiameterLeast'),
  ambient: gl.getUniformLocation(program, 'uAmbient'),
  depth_log: gl.getUniformLocation(program, 'uDepthLog'),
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
  attribute vec2 aCorner;
  attribute vec3 aTail;
  attribute vec3 aHead;
  attribute float aWidth;
  attribute float aFog;
  attribute vec4 aTintTail;
  attribute vec4 aTintHead;
  uniform mat4 uModelViewProjection;
  uniform vec3 uEye;
  uniform vec3 uForward;
  uniform float uDepthNear;
  uniform float uTangentHalfView;
  uniform float uHeightPixels;
  uniform float uDepthLog;
  uniform vec3 uRight;
  uniform vec3 uUp;
  uniform float uFactorGuard;
  varying vec4 vColor;
  varying vec3 vWorld;
  varying float vFog;
  varying float vDepth;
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
    vFog = aFog;
    float depth_tail = dot(aTail - uEye, uForward);
    float depth_head = dot(aHead - uEye, uForward);
    vec3 across_raw = cross(aHead - aTail, uEye - aTail);
    float across_length = length(across_raw);
    if (max(depth_tail, depth_head) < uDepthNear || across_length < 1e-12) {
      gl_Position = vec4(0.0, 0.0, 2.0, 1.0);
      vColor = vec4(0.0);
      vWorld = aTail;
      vDepth = 1.0;
      return;
    }
    vec3 near_end = aTail;
    vec3 far_end = aHead;
    vec4 tint_near = aTintTail;
    vec4 tint_far = aTintHead;
    if (min(depth_tail, depth_head) < uDepthNear) {
      float toward_head = (uDepthNear - depth_tail)/(depth_head - depth_tail);
      vec3 crossing;
      if (toward_head < 0.5) crossing = aTail + toward_head*(aHead - aTail);
      else crossing = aHead + (toward_head - 1.0)*(aHead - aTail);
      vec4 tint_crossing = mix(aTintTail, aTintHead, toward_head);
      if (depth_tail < uDepthNear) { near_end = crossing; tint_near = tint_crossing; }
      else { far_end = crossing; tint_far = tint_crossing; }
    }
    float slope = uFactorGuard*uTangentHalfView;
    vec3 off_near = near_end - uEye;
    vec3 off_far = far_end - uEye;
    float reach_near = slope*dot(off_near, uForward);
    float reach_far = slope*dot(off_far, uForward);
    vec2 kept = vec2(0.0, 1.0);
    cutGuard(reach_near - dot(off_near, uRight), reach_far - dot(off_far, uRight), kept);
    cutGuard(reach_near + dot(off_near, uRight), reach_far + dot(off_far, uRight), kept);
    cutGuard(reach_near - dot(off_near, uUp), reach_far - dot(off_far, uUp), kept);
    cutGuard(reach_near + dot(off_near, uUp), reach_far + dot(off_far, uUp), kept);
    if (kept.x >= kept.y) {
      gl_Position = vec4(0.0, 0.0, 2.0, 1.0);
      vColor = vec4(0.0);
      vWorld = aTail;
      vDepth = 1.0;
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
    vec3 at = mix(near_end, far_end, aCorner.x);
    float depth_at = max(dot(at - uEye, uForward), uDepthNear);
    float world_per_pixel = 2.0*depth_at*uTangentHalfView/uHeightPixels;
    at += aCorner.y*0.5*aWidth*world_per_pixel*across;
    gl_Position = uModelViewProjection*vec4(at, 1.0);
    vDepth = gl_Position.w;
    vWorld = at;
    vColor = mix(tint_near, tint_far, aCorner.x);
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
  varying highp float vDepth;
  uniform highp float uDepthNear;
  uniform highp float uDepthLog;
  varying vec4 vColor;
  varying highp vec3 vWorld;
  varying highp float vFog;
  uniform highp vec3 uEye;
  uniform highp float uFogFull;
  uniform highp float uFogGone;
  void main() {
  #ifdef DEPTH_FRAGMENT
    gl_FragDepthEXT = 0.5*log2(vDepth/uDepthNear)*uDepthLog;
  #endif
    highp float fade = 1.0 - clamp(
      (distance(vWorld, uEye) - uFogFull)/(uFogGone - uFogFull), 0.0, 1.0
    );
    gl_FragColor = vec4(vColor.rgb, vColor.a*mix(1.0, fade, clamp(vFog, 0.0, 1.0)));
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
  corner: gl.getAttribLocation(program_ribbon, 'aCorner'),
  tail: gl.getAttribLocation(program_ribbon, 'aTail'),
  head: gl.getAttribLocation(program_ribbon, 'aHead'),
  width: gl.getAttribLocation(program_ribbon, 'aWidth'),
  fog: gl.getAttribLocation(program_ribbon, 'aFog'),
  tint_tail: gl.getAttribLocation(program_ribbon, 'aTintTail'),
  tint_head: gl.getAttribLocation(program_ribbon, 'aTintHead'),
};
const ribbon_uniforms = {
  model_view_projection: gl.getUniformLocation(program_ribbon, 'uModelViewProjection'),
  eye: gl.getUniformLocation(program_ribbon, 'uEye'),
  forward: gl.getUniformLocation(program_ribbon, 'uForward'),
  depth_near: gl.getUniformLocation(program_ribbon, 'uDepthNear'),
  tangent: gl.getUniformLocation(program_ribbon, 'uTangentHalfView'),
  height: gl.getUniformLocation(program_ribbon, 'uHeightPixels'),
  fog_full: gl.getUniformLocation(program_ribbon, 'uFogFull'),
  fog_gone: gl.getUniformLocation(program_ribbon, 'uFogGone'),
  depth_log: gl.getUniformLocation(program_ribbon, 'uDepthLog'),
  right: gl.getUniformLocation(program_ribbon, 'uRight'),
  up: gl.getUniformLocation(program_ribbon, 'uUp'),
  factor_guard: gl.getUniformLocation(program_ribbon, 'uFactorGuard'),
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
  attribute vec2 aCorner;
  attribute vec3 aCentre;
  attribute vec3 aArmFirst;
  attribute vec3 aArmSecond;
  attribute vec4 aFill;
  uniform vec3 uEye;
  uniform vec3 uForward;
  uniform vec3 uRight;
  uniform vec3 uUp;
  uniform float uTangentHalfView;
  uniform float uAspect;
  uniform float uDepthNear;
  uniform float uDepthLog;
  varying vec4 vColor;
  varying vec2 vView;
  varying vec3 vToCentre;
  varying vec3 vArmFirst;
  varying vec3 vArmSecond;
  float tanBounded(float angle) {
    if (angle >= 0.5*3.14159265) return 1.0e6;
    if (angle <= -0.5*3.14159265) return -1.0e6;
    return tan(angle);
  }
  void main() {
    vec3 to_centre = aCentre - uEye;
    vec3 normal = cross(aArmFirst, aArmSecond);
    float radius = length(aArmFirst);
    float side = sign(dot(to_centre, normal));
    vec2 lateral = side*vec2(dot(normal, uRight), dot(normal, uUp));
    float reach_lateral = length(lateral);
    vec2 turn_up = reach_lateral > 0.0 ? lateral/reach_lateral : vec2(0.0, 1.0);
    vec2 turn_across = vec2(turn_up.y, -turn_up.x);
    vec2 view = vec2(uTangentHalfView*uAspect, uTangentHalfView);
    vec2 extent = vec2(dot(abs(turn_across), view), dot(abs(turn_up), view));
    vec3 right = turn_across.x*uRight + turn_across.y*uUp;
    vec3 up = turn_up.x*uRight + turn_up.y*uUp;
    float across = dot(to_centre, right);
    float rise = dot(to_centre, up);
    float depth = dot(to_centre, uForward);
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
    vec2 swings = vec2(dot(aArmFirst, uForward), dot(aArmSecond, uForward));
    if (depth > 1.001*length(swings)) {
      vec2 arms_across = vec2(dot(aArmFirst, right), dot(aArmSecond, right));
      vec2 arms_up = vec2(dot(aArmFirst, up), dot(aArmSecond, up));
      float a = depth*depth - dot(swings, swings);
      vec2 b = vec2(across*depth - dot(arms_across, swings), rise*depth - dot(arms_up, swings));
      vec2 c = vec2(across*across - dot(arms_across, arms_across),
        rise*rise - dot(arms_up, arms_up));
      vec2 root = sqrt(max(b*b - a*c, 0.0));
      corner_min = max(corner_min, clamp((b - root)/a/extent - 0.002, -1.0, 1.0));
      corner_max = min(corner_max, clamp((b + root)/a/extent + 0.002, -1.0, 1.0));
    }
    float facing = side*dot(normal, uForward);
    float line_vanishing = reach_lateral > 0.0
      ? clamp(-facing/(reach_lateral*extent.y), -2.0, 2.0) : (facing > 0.0 ? -2.0 : 2.0);
    corner_min.y = min(max(corner_min.y, line_vanishing), corner_max.y);
    vec2 turned = 0.5*(corner_min + corner_max) + aCorner*0.5*(corner_max - corner_min);
    vView = (turned.x*extent.x*turn_across + turned.y*extent.y*turn_up)/view;
    float centre_depth = clamp(log2(max(depth, uDepthNear)/uDepthNear)*uDepthLog - 1.0,
      -1.0, 1.0);
    gl_Position = vec4(vView, centre_depth, 1.0);
    vColor = aFill;
    vToCentre = to_centre;
    vArmFirst = aArmFirst;
    vArmSecond = aArmSecond;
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
  uniform vec3 uForward;
  uniform vec3 uRight;
  uniform vec3 uUp;
  uniform float uTangentHalfView;
  uniform float uAspect;
  uniform float uDepthNear;
  uniform float uDepthLog;
  varying vec4 vColor;
  varying vec2 vView;
  varying vec3 vToCentre;
  varying vec3 vArmFirst;
  varying vec3 vArmSecond;
  void main() {
    vec3 ray = uForward + (vView.x*uAspect*uTangentHalfView)*uRight
      + (vView.y*uTangentHalfView)*uUp;
    vec3 normal = cross(vArmFirst, vArmSecond);
    float rate = dot(ray, normal);
    if (rate == 0.0) discard;
    float depth = dot(vToCentre, normal)/rate;
    if (depth <= 0.0) discard;
    vec3 hit = depth*ray - vToCentre;
    float first = dot(hit, vArmFirst)/dot(vArmFirst, vArmFirst);
    float second = dot(hit, vArmSecond)/dot(vArmSecond, vArmSecond);
    if (first*first + second*second > 1.0) discard;
  #ifdef DEPTH_FRAGMENT
    gl_FragDepthEXT = clamp(0.5*log2(max(depth, uDepthNear)/uDepthNear)*uDepthLog, 0.0, 1.0);
  #endif
    gl_FragColor = vColor;
  }
`;
// Sibling copy of `mesh.expandDomeVertex`, under same three-way rule:
//   each corner is centre plus its own unit direction scaled by radius.
const SOURCE_VERTEX_DOME = `
  attribute vec3 aUnit;
  attribute vec4 aCentreRadius;
  attribute vec4 aTint;
  uniform mat4 uModelViewProjection;
  uniform float uDepthNear;
  uniform float uDepthLog;
  varying vec4 vColor;
  varying float vDepth;
  void main() {
    vec3 at = aCentreRadius.xyz + aCentreRadius.w*aUnit;
    gl_Position = uModelViewProjection*vec4(at, 1.0);
    vDepth = gl_Position.w;
    vColor = aTint;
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
  attribute vec4 aArc;
  attribute vec2 aCorner;
  attribute vec3 aCentre;
  attribute vec3 aArmFirst;
  attribute vec3 aArmSecond;
  attribute vec4 aFill;
  attribute float aWidth;
  uniform mat4 uModelViewProjection;
  uniform vec3 uEye;
  uniform vec3 uForward;
  uniform float uDepthNear;
  uniform float uTangentHalfView;
  uniform float uHeightPixels;
  uniform float uDepthLog;
  uniform vec3 uRight;
  uniform vec3 uUp;
  uniform float uFactorGuard;
  varying vec4 vColor;
  varying float vDepth;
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
    vec3 tail = aCentre + aArc.x*aArmFirst + aArc.y*aArmSecond;
    vec3 head = aCentre + aArc.z*aArmFirst + aArc.w*aArmSecond;
    float depth_tail = dot(tail - uEye, uForward);
    float depth_head = dot(head - uEye, uForward);
    vec3 across_raw = cross(head - tail, uEye - tail);
    float across_length = length(across_raw);
    if (max(depth_tail, depth_head) < uDepthNear || across_length < 1e-12) {
      gl_Position = vec4(0.0, 0.0, 2.0, 1.0);
      vColor = vec4(0.0);
      vDepth = 1.0;
      return;
    }
    vec3 near_end = tail;
    vec3 far_end = head;
    if (min(depth_tail, depth_head) < uDepthNear) {
      float toward_head = (uDepthNear - depth_tail)/(depth_head - depth_tail);
      vec3 crossing;
      if (toward_head < 0.5) crossing = tail + toward_head*(head - tail);
      else crossing = head + (toward_head - 1.0)*(head - tail);
      if (depth_tail < uDepthNear) near_end = crossing;
      else far_end = crossing;
    }
    float slope = uFactorGuard*uTangentHalfView;
    vec3 off_near = near_end - uEye;
    vec3 off_far = far_end - uEye;
    float reach_near = slope*dot(off_near, uForward);
    float reach_far = slope*dot(off_far, uForward);
    vec2 kept = vec2(0.0, 1.0);
    cutGuard(reach_near - dot(off_near, uRight), reach_far - dot(off_far, uRight), kept);
    cutGuard(reach_near + dot(off_near, uRight), reach_far + dot(off_far, uRight), kept);
    cutGuard(reach_near - dot(off_near, uUp), reach_far - dot(off_far, uUp), kept);
    cutGuard(reach_near + dot(off_near, uUp), reach_far + dot(off_far, uUp), kept);
    if (kept.x >= kept.y) {
      gl_Position = vec4(0.0, 0.0, 2.0, 1.0);
      vColor = vec4(0.0);
      vDepth = 1.0;
      return;
    }
    vec3 cut_in = steppedFrom(near_end, far_end, kept.x);
    vec3 cut_out = steppedFrom(near_end, far_end, kept.y);
    near_end = cut_in;
    far_end = cut_out;
    vec3 across = across_raw/across_length;
    vec3 at = mix(near_end, far_end, aCorner.x);
    float depth_at = max(dot(at - uEye, uForward), uDepthNear);
    float world_per_pixel = 2.0*depth_at*uTangentHalfView/uHeightPixels;
    at += aCorner.y*0.5*aWidth*world_per_pixel*across;
    gl_Position = uModelViewProjection*vec4(at, 1.0);
    vDepth = gl_Position.w;
    vColor = aFill;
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
  corner: gl.getAttribLocation(program_disc, 'aCorner'),
  centre: gl.getAttribLocation(program_disc, 'aCentre'),
  arm_first: gl.getAttribLocation(program_disc, 'aArmFirst'),
  arm_second: gl.getAttribLocation(program_disc, 'aArmSecond'),
  fill: gl.getAttribLocation(program_disc, 'aFill'),
};
const dome_attributes = {
  unit: gl.getAttribLocation(program_dome, 'aUnit'),
  centre_radius: gl.getAttribLocation(program_dome, 'aCentreRadius'),
  tint: gl.getAttribLocation(program_dome, 'aTint'),
};
const program_ring = linkVeilProgram(SOURCE_VERTEX_RING);
const ring_attributes = {
  arc: gl.getAttribLocation(program_ring, 'aArc'),
  corner: gl.getAttribLocation(program_ring, 'aCorner'),
  centre: gl.getAttribLocation(program_ring, 'aCentre'),
  arm_first: gl.getAttribLocation(program_ring, 'aArmFirst'),
  arm_second: gl.getAttribLocation(program_ring, 'aArmSecond'),
  fill: gl.getAttribLocation(program_ring, 'aFill'),
  width: gl.getAttribLocation(program_ring, 'aWidth'),
};
// Very six ribbon program takes, since widening is ribbon's own.
const ring_uniforms = {
  model_view_projection: gl.getUniformLocation(program_ring, 'uModelViewProjection'),
  eye: gl.getUniformLocation(program_ring, 'uEye'),
  forward: gl.getUniformLocation(program_ring, 'uForward'),
  depth_near: gl.getUniformLocation(program_ring, 'uDepthNear'),
  tangent: gl.getUniformLocation(program_ring, 'uTangentHalfView'),
  height: gl.getUniformLocation(program_ring, 'uHeightPixels'),
  depth_log: gl.getUniformLocation(program_ring, 'uDepthLog'),
  right: gl.getUniformLocation(program_ring, 'uRight'),
  up: gl.getUniformLocation(program_ring, 'uUp'),
  factor_guard: gl.getUniformLocation(program_ring, 'uFactorGuard'),
};
const uniform_dome_model_view_projection =
  gl.getUniformLocation(program_dome, 'uModelViewProjection');
// Veil programs take depth mapping too, having no camera of their own otherwise.
const uniform_disc_depth_near = gl.getUniformLocation(program_disc, 'uDepthNear');
const uniform_disc_depth_log = gl.getUniformLocation(program_disc, 'uDepthLog');
const uniform_disc_eye = gl.getUniformLocation(program_disc, 'uEye');
const uniform_disc_forward = gl.getUniformLocation(program_disc, 'uForward');
const uniform_disc_right = gl.getUniformLocation(program_disc, 'uRight');
const uniform_disc_up = gl.getUniformLocation(program_disc, 'uUp');
const uniform_disc_tangent = gl.getUniformLocation(program_disc, 'uTangentHalfView');
const uniform_disc_aspect = gl.getUniformLocation(program_disc, 'uAspect');
const uniform_dome_depth_near = gl.getUniformLocation(program_dome, 'uDepthNear');
const uniform_dome_depth_log = gl.getUniformLocation(program_dome, 'uDepthLog');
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
