## Hold each shader both front-ends compile, written once, with prelude opening it in each dialect.
##
## Each source is written once, in GLSL ES 1.00, narrowest dialect either front-end compiles.
##   Prelude of each dialect opens it, i.e. `source`.
##     WebGL1 compiles it as written, and asks for `EXT_frag_depth` where browser offers it.
##     WebGL2, and desktop's OpenGL 3.3 core profile, map its words onto their own (table below).
##   Rejected: copy of each source in each dialect, held in step by reading (Article II.9).
##   Cost: every source keeps to words GLSL ES 1.00 reads and both preludes of version three map.
##     So no source names attribute's location, and each host binds or finds it by name.
##     Construct prelude cannot map fails compile of its shader, by name, where front-end compiles.
##       Desktop compiles every shader at start, so every run of `driven` holds core dialect.
##       Page compiles every shader at load, so `driveContextPaths` holds both dialects of WebGL.
## `DEPTH_FRAGMENT` stands for per-fragment depth, which each prelude defines where it exists.
##   Depth is core in 3.00 and 3.30, and `EXT_frag_depth` in 1.00.
##   Source never names extension's own macro.
##     Names opening `GL_` are driver's, and no driver of version three defines that one.
##   Cost: WebGL1 without extension writes no depth for each fragment, and keeps linear depth.
## Module sits in shared core, since both render paths read it (PROVENANCE.md, Render paths).
##   Named for concept it holds, shaders, and not for role (Article I.2).
##   Desktop imports it, and page reads each source through `bridge.nimShaderSource`.
##   Cost: core carries text no suite compiles; front-ends alone compile it, under driven checks.
## Each attribute, uniform and varying takes one `snake_case` name, which each host looks up.
##   Cost: names follow Article V.1 rather than GLSL's own habit, so they read unlike most GLSL.
## Each source that has reference in Nim names it, and suite holds that reference to algebra.
##   GLSL cannot run Nim, so that pair is copy real constraint forces (Article II.9).
##   Change to either is not finished until other is checked; each such source cites this rule.
##
##   |---------------------|----------------------|-------------------------|
##   | GLSL ES 1.00        | GLSL ES 3.00, WebGL2 | GLSL 3.30 core, desktop |
##   |---------------------|----------------------|-------------------------|
##   | `attribute`         | `in`                 | `in`                    |
##   | `varying`, vertex   | `out`                | `out`                   |
##   | `varying`, fragment | `in`                 | `in`                    |
##   | `gl_FragColor`      | `colour_fragment`    | `colour_fragment`       |
##   | `gl_FragDepthEXT`   | `gl_FragDepth`       | `gl_FragDepth`          |
##   | `DEPTH_FRAGMENT`    | defined              | defined                 |
##   | precision qualifier | read                 | read, without effect    |
##   |---------------------|----------------------|-------------------------|
##   Precision is without effect in 3.30 by its specification, section 4.5.2.

{.experimental: "strictFuncs".}

import std/strutils



#[ Type Definitions ]#

type  #  Define dialects, stages and shaders both front-ends compile.
  Dialect* {.pure.} = enum  ## Define each dialect of GLSL context compiles sources in.
    ##   Each member names context that compiles it: WebGL's version, or desktop's core profile.
    ##     Not GLSL's version, so `Two` reads GLSL ES 3.00, which preludes of version three open.
    ##   Page reads ordinals through declarations build derives from here.
    One,  ## Mark GLSL ES 1.00, of WebGL1, and sources' own.
    Two,  ## Mark GLSL ES 3.00, of WebGL2.
    Core  ## Mark GLSL 3.30 core, of desktop's OpenGL 3.3 core profile.

  Stage* {.pure.} = enum  ## Define stage of pipeline each shader runs in.
    ##   Page reads ordinals through declarations build derives from here.
    Vertex,
    Fragment

  Shader* {.pure.} = enum  ## Define each shader, one for each source below.
    ##   Each name opens with its stage, which `stage` reads.
    ##   Page reads ordinals through declarations build derives from here.
    VertexPoint,
    FragmentPoint,
    Fragment,
    VertexRibbon,
    FragmentRibbon,
    VertexDisc,
    FragmentDisc,
    VertexDome,
    VertexRing



#[ Preludes ]#

const  #  Open each source in each dialect, before its first line.
  PRELUDE_VERTEX_THREE = """
#define attribute in
#define varying out
"""  ## Map vertex words of GLSL ES 1.00 onto both dialects of version three.
  PRELUDE_FRAGMENT_THREE = """
#define varying in
#define DEPTH_FRAGMENT 1
#define gl_FragDepthEXT gl_FragDepth
out highp vec4 colour_fragment;
#define gl_FragColor colour_fragment
"""  ## Map fragment words of GLSL ES 1.00 onto both dialects of version three.
    ##   Output states `highp`, since GLSL ES 3.00 knows no float precision before source's own.
  PRELUDE_FRAGMENT_ONE = """
#extension GL_EXT_frag_depth : enable
#ifdef GL_EXT_frag_depth
#define DEPTH_FRAGMENT 1
#endif
"""  ## Ask WebGL1 for per-fragment depth, and define `DEPTH_FRAGMENT` where driver grants it.
    ##   Page enables extension before any shader compiles, so directive finds it; see `gl.ts`.
  PRELUDES: array[Dialect, array[Stage, string]] = [
    Dialect.One: [Stage.Vertex: "", Stage.Fragment: PRELUDE_FRAGMENT_ONE],
    Dialect.Two: [
      Stage.Vertex: "#version 300 es\n" & PRELUDE_VERTEX_THREE,
      Stage.Fragment: "#version 300 es\n" & PRELUDE_FRAGMENT_THREE,
    ],
    Dialect.Core: [
      Stage.Vertex: "#version 330 core\n" & PRELUDE_VERTEX_THREE,
      Stage.Fragment: "#version 330 core\n" & PRELUDE_FRAGMENT_THREE,
    ],
  ]  ## Hold prelude of each dialect and stage, its version first, as GLSL asks of that line.



#[ Sources ]#

const  #  Hold each source once, in GLSL ES 1.00, as GLSL reads it after its prelude.
  SOURCE_STEPS_RIBBON = """
void cutGuard(float room_near, float room_far, inout vec2 kept) {
  if (room_near < 0.0 && room_far < 0.0) kept = vec2(1.0, 0.0);
  else if (room_near < 0.0) kept.x = max(kept.x, room_near/(room_near - room_far));
  else if (room_far < 0.0) kept.y = min(kept.y, room_near/(room_near - room_far));
}
vec3 steppedFrom(vec3 near_end, vec3 far_end, float fraction) {
  if (fraction < 0.5) return near_end + fraction*(far_end - near_end);
  return far_end + (fraction - 1.0)*(far_end - near_end);
}
"""  ## Hold steps both ribbon and ring sources take, i.e. `cutGuard` and `steppedFrom`.
    ##   One text that both join in, at same place, rather than copy in each.
    ##     Reference in Nim is `mesh.expandRibbon`, under header's rule.

  SOURCE_VERTEX_POINT = """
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
"""  ## Expand one point record into camera-facing quad at its own radius.
    ##   Reference in Nim is `mesh.radiusDrawnAt`, under header's rule.
    ##   Quad spans camera's screen axes at centre's depth.
    ##     So disc shrinks with distance exactly as perspective says.
    ##     Disc floors at `diameter_least` pixels.
    ##   Behind near plane it collapses to clip-space point outside frustum.
    ##   Light is world's up, `camera.UP_WORLD`, turned into camera's basis here once per corner.
    ##     Basis is right, up, toward eye, which is basis fragment stage builds sphere's normal in.
    ##     Its components are those axes' own z, since up is `(0, 0, 1)`.

  SOURCE_FRAGMENT_POINT = """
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
"""  ## Round point's quad into disc, fading its last pixel of rim, shaded as sphere.
    ##   Corner pair is unit-circle coordinate, so edge is where its length passes one.
    ##   Sphere's normal is that pair with height lifted off it.
    ##   Every disc is lit: Lambert toward world's up over `ambient` floor.
    ##     Vertex stage turns that up into camera's basis.
    ##   Fade over one pixel of radius keeps small disc from shimmering as it moves.

  SOURCE_FRAGMENT = """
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
"""  ## Write interpolated vertex colour, fragment stage of dome's and ring's programs.
    ##   Nothing is lit or textured, so colour passes straight through.

  SOURCE_VERTEX_RIBBON = """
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
""" & SOURCE_STEPS_RIBBON & """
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
"""  ## Widen one ribbon record into corner this invocation is, on GPU.
    ##   Reference in Nim is `mesh.expandRibbon`, which suite pins to algebra, under header's rule.
    ##   Line for line:
    ##     Reject segment wholly behind near plane (six coincident clipped corners).
    ##     Clip end crossing it by stepping from end crossing stands nearer.
    ##       See `mesh.expandRibbon` for what steps from far end cost.
    ##     Blend tint by same step.
    ##     Cut to guard pyramid `mesh.FACTOR_GUARD` half-views wide same way.
    ##     Derive across as cross join reduces to.
    ##     Step corner off by half width of its end's world-per-pixel.
    ##   `in_corner` is (end, side).
    ##   `in_fog` and world position pass through for fog of `SOURCE_FRAGMENT_RIBBON`.
    ##   Ring's source, `SOURCE_VERTEX_RING`, widens its rim by this body, line for line.
    ##     Change to either is not finished until other is checked.

  SOURCE_FRAGMENT_RIBBON = """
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
"""  ## Shade one ribbon fragment, fading fogged record by its distance from eye.
    ##   Reference in Nim is `mesh.alphaGridFade`, under header's rule.
    ##   Per fragment rather than per vertex, so fade is exact along record of any length.
    ##     That lets lattice line be one record.
    ##   Record with `fog` zero passes through untouched, which is every scene ribbon.

  SOURCE_VERTEX_DISC = """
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
"""  ## Span one disc record over its sphere's box, tightened to rim's, stopped at vanishing line.
    ##   References in Nim are `mesh.viewBoxOfDisc` and `mesh.expandDiscCorner`.
    ##     Header's rule binds each.
    ##   View turns until plane's normal, signed toward eye's side, points up.
    ##     Unturned where normal lies along sight.
    ##   Each turned axis is bounded by sphere's limb in that axis's plane with sight axis.
    ##     Bound is centre's bearing plus and minus half-angle sphere subtends.
    ##     Tangent is bounded past quarter turn.
    ##     Whole turned view where sphere holds eye.
    ##   Box tightens to rim's own picture.
    ##     Where centre's depth passes 1.001 times rim's depth swing.
    ##     Factor 1.001 is `mesh.FACTOR_RIM_AHEAD`.
    ##     Extremes are roots of `a*t^2 - 2*b*t + c`, both axes at once.
    ##     Box is padded by 0.002, `mesh.MARGIN_BOX_RIM`.
    ##   Floor rises to vanishing line, below which no ray meets plane in front of eye.
    ##   Corner is box's middle plus corner scaled by half extents, turned back, so quad is box.
    ##   Clip depth is centre's logarithmic one, for fragment stage to overwrite.
    ##     On WebGL1 without `EXT_frag_depth`, disc rests at that depth.
    ##   Rejected: fan of corners on plane itself.
    ##     Clipper's sliver of corner behind eye grazes to nothing.

  SOURCE_FRAGMENT_DISC = """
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
"""  ## Fill disc's box by casting each fragment's own ray at plane.
    ##   Reference in Nim is `mesh.hitDiscAlong`, under header's rule.
    ##   Ray is sight axis plus lateral step for fragment's view fraction.
    ##     So distance along it is view depth.
    ##   Discarded where ray runs along plane, meets it behind eye, or lands past rim.
    ##   Fragment nearer than near plane is still drawn, at buffer's floor.

  SOURCE_VERTEX_DOME = """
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
"""  ## Widen one dome record over static unit sphere, on GPU.
    ##   Reference in Nim is `mesh.expandDomeVertex`, under header's rule.
    ##   Corner is centre plus its own unit direction scaled by radius.

  SOURCE_VERTEX_RING = """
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
""" & SOURCE_STEPS_RIBBON & """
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
"""  ## Widen one ring record into whole plane rim, on GPU.
    ##   Reference in Nim is `mesh.expandRingVertex`, under header's rule.
    ##   One instance is entire circle.
    ##     Static corner buffer carries every segment of closed walk.
    ##     `in_arc` names this invocation's segment as two angles' `(cos, sin)` pairs.
    ##   Two steps, only first ring's.
    ##     Place segment's ends on circle as `mesh.expandRingVertex` steps them.
    ##     Then widen pair by ribbon source's body, line for line, since rim is line.
    ##       Its steps are `SOURCE_STEPS_RIBBON`, which both join in.
    ##       Its body stays copy of `SOURCE_VERTEX_RIBBON`'s, since it reads ring's own inputs.
    ##   Tint is flat, so ribbon's blend collapses to `in_fill`.
    ##   Fog is zero, so ring shares plain fragment stage, `SOURCE_FRAGMENT`.



#[ Source Lookup ]#

const  #  Look up source and stage of each shader.
  LUT_SOURCE_BY_SHADER: array[Shader, string] = [
    Shader.VertexPoint: SOURCE_VERTEX_POINT,
    Shader.FragmentPoint: SOURCE_FRAGMENT_POINT,
    Shader.Fragment: SOURCE_FRAGMENT,
    Shader.VertexRibbon: SOURCE_VERTEX_RIBBON,
    Shader.FragmentRibbon: SOURCE_FRAGMENT_RIBBON,
    Shader.VertexDisc: SOURCE_VERTEX_DISC,
    Shader.FragmentDisc: SOURCE_FRAGMENT_DISC,
    Shader.VertexDome: SOURCE_VERTEX_DOME,
    Shader.VertexRing: SOURCE_VERTEX_RING,
  ]  ## Pair each shader with its source, as written.

  #  Read stage of each shader off its name, which opens with that stage.
  #    One spelling of each stage, rather than table beside name that could disagree with it.
  LUT_STAGE_BY_SHADER = block:
    var lut: array[Shader, Stage]
    for shader in Shader:
      lut[shader] = if ($shader).startsWith($Stage.Vertex): Stage.Vertex else: Stage.Fragment
    lut


func stage*(shader: Shader): Stage = LUT_STAGE_BY_SHADER[shader]
  ## Report stage shader runs in.


func source*(shader: Shader, dialect: Dialect): string =
  ## Open source of shader in dialect, i.e. prelude of dialect and stage, then source whole.
  PRELUDES[dialect][shader.stage] & LUT_SOURCE_BY_SHADER[shader]
