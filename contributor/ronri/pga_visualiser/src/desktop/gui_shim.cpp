// Flatten slice of Dear ImGui this visualiser calls into C entry points Nim can import;
//   not Nim because source cannot reach this at all: Dear ImGui's interface is C++ with
//   overloads, default arguments and namespaces, and Nim's `cpp` backend imports none of
//   those three. That is Article II.9's first ground, and this file is its plainest case in
//   this repository -- there is no glue that would reach these entries from Nim, at any
//   cost, because there is no symbol to bind.
// Dear ImGui takes input, moves focus, edits text and holds popups. It draws no widget of its
//   own: window draws each control as page draws it, from `src/pga_visualiser/look.nim`.
//   Entries below take places in pixels of window, from its top left.
// Backends are Dear ImGui's own for SDL3 and OpenGL 3, used unmodified.
//
// Desktop-only; unreachable from browser build. See PROVENANCE.md's "Render Paths".

#include "imgui.h"
#include "imgui_internal.h"  // Text of widgets, as `guiTextKept` reads it.
#include "backends/imgui_impl_sdl3.h"
#include "backends/imgui_impl_opengl3.h"

#include <SDL3/SDL.h>

// Read pairs of letters that font face draws closer, which Dear ImGui leaves out and browsers
//   follow. Its own copy of this library stands in `imgui_draw.cpp`, where nothing can call it.
#define STBRP_STATIC
#define STB_RECT_PACK_IMPLEMENTATION
#include "imstb_rectpack.h"
#define STBTT_STATIC
#define STB_TRUETYPE_IMPLEMENTATION
#include "imstb_truetype.h"

#include <cfloat>
#include <climits>
#include <cmath>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <initializer_list>

// Hold sizes that page's own numbers are turned into Dear ImGui's by.
//   Style sheet gives size of em square; Dear ImGui takes height from ascender to descender.
struct Face {
  ImFont* font;   // Null where its file was missing, and role then takes interface font face.
  float reach;    // Height of font face as share of its em square.
  float ascent;   // Reach above baseline, likewise.
  float descent;
  float kerning[95][95];  // Move second letter by this share of em square, by pair of ASCII ones.
  bool is_joining;  // Tell whether it draws `fi` and its like as one letter, as browsers ask.
};
// Hold font face of each role, in order of `look.Face`.
static Face faces[4] = {};
// Remember whether each requested font face was accepted.
//   Dear ImGui reports that only at moment of loading, and caller says it once, at startup.
static bool is_font_loaded = false;

// Turn size of em square into size that Dear ImGui draws font face at.
static float pixelsOf(const Face& face, float size) { return size * face.reach; }

// Bake letters at exactly size that they are drawn at, so each texel falls on one pixel.
//   Dear ImGui bakes at whole sizes alone. Letter drawn smaller than it was baked goes soft.
//     So rest of size goes into density of pixels, beside that of screen.
static ImFontBaked* bakedOf(const Face& face, float size) {
  const float pixels = pixelsOf(face, size);
  const float density = ImGui::GetCurrentContext()->CurrentPixelDensity;
  return face.font->GetFontBaked(pixels, density * pixels / IM_ROUND(pixels));
}

static const Face& faceOf(int face) { return faces[face >= 0 && face < 4 ? face : 0]; }

// Read reach of font face above and below baseline, as shares of its em square.
static bool measureFace(const char* path, float* ascent, float* descent) {
  size_t size = 0;
  unsigned char* data = (unsigned char*)ImFileLoadToMemory(path, "rb", &size);
  if (data == nullptr) return false;
  const auto at16 = [&](size_t at) { return at + 1 < size ? (data[at] << 8) | data[at + 1] : 0; };
  const auto at32 = [&](size_t at) { return ((size_t)at16(at) << 16) | (size_t)at16(at + 2); };
  size_t head = 0, hhea = 0;
  for (int i = 0; i < at16(4); ++i) {
    const size_t entry = 12 + 16 * (size_t)i;
    if (entry + 16 > size) break;
    if (std::memcmp(data + entry, "head", 4) == 0) head = at32(entry + 8);
    if (std::memcmp(data + entry, "hhea", 4) == 0) hhea = at32(entry + 8);
  }
  const float units = (float)ImMax(1, at16(head + 18));
  *ascent = (float)(short)at16(hhea + 4) / units;
  *descent = -(float)(short)at16(hhea + 6) / units;
  IM_FREE(data);
  return head != 0 && hhea != 0;
}

// Read how far each pair of printed ASCII letters moves together, and whether `fi` is joined.
//   Font face of one width for each letter joins none: `i` there is as wide as `m`.
//   Once for each role as it loads, since font face searches its own table for each pair.
static void readKerning(const char* path, Face* face) {
  size_t size = 0;
  unsigned char* data = (unsigned char*)ImFileLoadToMemory(path, "rb", &size);
  if (data == nullptr) return;
  stbtt_fontinfo info;
  if (stbtt_InitFont(&info, data, stbtt_GetFontOffsetForIndex(data, 0))) {
    const float scale = stbtt_ScaleForMappingEmToPixels(&info, 1.0f);
    int glyphs[95];
    for (int i = 0; i < 95; ++i) glyphs[i] = stbtt_FindGlyphIndex(&info, 32 + i);
    for (int i = 0; i < 95; ++i)
      for (int j = 0; j < 95; ++j)
        face->kerning[i][j] = scale * (float)stbtt_GetGlyphKernAdvance(&info, glyphs[i], glyphs[j]);
    int advance_i = 0, advance_m = 0;
    stbtt_GetGlyphHMetrics(&info, glyphs['i' - 32], &advance_i, nullptr);
    stbtt_GetGlyphHMetrics(&info, glyphs['m' - 32], &advance_m, nullptr);
    face->is_joining = advance_i != advance_m && stbtt_FindGlyphIndex(&info, 0xfb01) != 0;
  }
  IM_FREE(data);
}

// Load one role: its own font face, then font faces that draw what it lacks.
//   Order after first is order that every stack of page's style sheet names them in: interface,
//     mathematics, symbols.
//   Each merged font face is scaled so its em square is as large as first one's, as browser has
//     it. Dear ImGui alone would match their heights, and draw operators smaller.
static void loadFace(Face* face, const char* path, const char* const fallbacks[], int count) {
  *face = Face{nullptr, 1.362f, 1.069f, 0.293f, {}, false};
  if (path == nullptr || path[0] == '\0') return;
  if (!measureFace(path, &face->ascent, &face->descent)) return;
  face->reach = face->ascent + face->descent;
  readKerning(path, face);
  const float size = 16.0f;
  ImFontAtlas* atlas = ImGui::GetIO().Fonts;
  face->font = atlas->AddFontFromFileTTF(path, pixelsOf(*face, size));
  if (face->font == nullptr) is_font_loaded = false;
  for (int i = 0; i < count; ++i) {
    float ascent = 0.0f, descent = 0.0f;
    if (fallbacks[i] == nullptr || fallbacks[i][0] == '\0') continue;
    ImFontConfig merge;
    merge.MergeMode = true;
    // Leave shapes and symbols to font face of symbols, as ranges of page's style sheet do.
    static const ImWchar SHAPES[] = {0x2500, 0x27bf, 0};
    merge.GlyphExcludeRanges = i == count - 1 ? nullptr : SHAPES;
    if (!measureFace(fallbacks[i], &ascent, &descent) || face->font == nullptr ||
        atlas->AddFontFromFileTTF(fallbacks[i], size * (ascent + descent), &merge) == nullptr)
      is_font_loaded = false;
  }
}

// Walk letters of one line, in capitals where asked, and hand each to `take` with its place.
//   Returns width that line takes, room after each letter included, as browsers count it.
//   Capitals reach letters of ASCII alone; no word of this program holds other ones.
//   Run of spaces counts as one, as browsers draw it, but in text that person types.
template <typename Take>
static float walkLetters(const Face& face, float size, float spacing, bool is_upper, bool is_typed,
                         const char* text, const char* end, Take take) {
  if (face.font == nullptr) return 0.0f;
  ImFontBaked* baked = bakedOf(face, size);
  const float scale = pixelsOf(face, size) / baked->Size;
  float along = 0.0f;
  unsigned int before = 0;
  while (text < end && *text != '\0') {
    unsigned int letter = (unsigned int)*text;
    const int bytes = letter < 0x80 ? 1 : ImTextCharFromUtf8(&letter, text, end);
    text += bytes > 0 ? bytes : 1;
    if (letter == ' ' && before == ' ' && !is_typed) continue;
    if (is_upper && letter >= 'a' && letter <= 'z') letter -= 32;
    if (letter == 'f' && face.is_joining && spacing == 0.0f && text < end) {
      const bool is_double = text[0] == 'f';
      const char last = text + is_double < end ? text[is_double] : '\0';
      if (last == 'i' || last == 'l') {
        letter = (last == 'i' ? 0xfb01 : 0xfb02) + (is_double ? 2 : 0);
        text += is_double ? 2 : 1;
      } else if (is_double) {
        letter = 0xfb00;
        text += 1;
      }
    }
    const ImFontGlyph* glyph = baked->FindGlyph((ImWchar)letter);
    if (glyph == nullptr) continue;
    const bool is_pair = before >= 32 && before < 127 && letter >= 32 && letter < 127;
    if (is_pair) along += face.kerning[before - 32][letter - 32] * size;
    before = letter;
    take(glyph, along, scale, baked);
    along += glyph->AdvanceX * scale + spacing * size;
  }
  return along;
}

extern "C" {

bool guiInit(SDL_Window* window, SDL_GLContext context, const char* path_interface,
             const char* path_strong, const char* path_title, const char* path_mono,
             const char* path_math, const char* path_symbol) {
  IMGUI_CHECKVERSION();
  if (ImGui::CreateContext() == nullptr) return false;
  ImGui::GetIO().ConfigInputTextEnterKeepActive = true;  // Enter leaves field open, as page's.
  ImGui::StyleColorsDark();
  // Let keyboard press controls: Dear ImGui answers Space and Enter where `stepFocus` lands.
  ImGui::GetIO().ConfigFlags |= ImGuiConfigFlags_NavEnableKeyboard;
  // Keep panel layout in memory only, so running visualiser leaves no file behind.
  ImGui::GetIO().IniFilename = nullptr;
  if (!ImGui_ImplSDL3_InitForOpenGL(window, context)) return false;
  if (!ImGui_ImplOpenGL3_Init("#version 330 core")) return false;
  is_font_loaded = path_interface != nullptr && path_interface[0] != '\0';
  const char* const fallbacks[] = {path_interface, path_math, path_symbol};
  loadFace(&faces[0], path_interface, fallbacks + 1, 2);
  loadFace(&faces[1], path_strong, fallbacks + 1, 2);
  loadFace(&faces[2], path_title, fallbacks, 3);
  loadFace(&faces[3], path_mono, fallbacks, 3);
  for (Face& face : faces) if (face.font == nullptr) face = faces[0];
  if (faces[0].font == nullptr) {
    // Draw in font face that Dear ImGui carries, since role without one draws nothing.
    ImFont* carried = ImGui::GetIO().Fonts->AddFontDefault();
    for (Face& face : faces) face = Face{carried, 1.362f, 1.069f, 0.293f, {}, false};
  }
  ImGui::GetStyle().FontSizeBase = pixelsOf(faces[0], 12.0f);
  ImGui::GetStyle().CircleTessellationMaxError = 0.1f;  // Third of pixel shows on small corner.
  return true;
}

// Set colours of what Dear ImGui draws itself: list, tooltip, caret, selection and focus.
//   Accent also fills ticked box and rings what holds keyboard, wherever shim draws those.
static float accent[4] = {0.0f, 0.655f, 0.647f, 1.0f};
void guiTones(const float* accented, const float* ground, const float* border, const float* ink) {
  std::memcpy(accent, accented, sizeof(accent));
  const auto colour = [](const float* rgba) { return ImVec4(rgba[0], rgba[1], rgba[2], rgba[3]); };
  ImGuiStyle& style = ImGui::GetStyle();
  style.Colors[ImGuiCol_PopupBg] = colour(ground);
  style.Colors[ImGuiCol_Border] = colour(border);
  style.Colors[ImGuiCol_Text] = colour(ink);
  style.Colors[ImGuiCol_TextDisabled] = ImVec4(0.459f, 0.459f, 0.459f, 1.0f);
  // Field draws its own ground, and `drawSelection` that of selected text.
  for (const ImGuiCol drawn : {ImGuiCol_TextSelectedBg, ImGuiCol_FrameBg, ImGuiCol_FrameBgHovered,
                               ImGuiCol_FrameBgActive})
    style.Colors[drawn] = ImVec4(0.0f, 0.0f, 0.0f, 0.0f);
  // Focus is ringed by `ringFocus`, as style sheet rings it.
  style.Colors[ImGuiCol_NavCursor] = ImVec4(0.0f, 0.0f, 0.0f, 0.0f);
  style.PopupRounding = 8.0f;
}

void guiShutdown() {
  ImGui_ImplOpenGL3_Shutdown();
  ImGui_ImplSDL3_Shutdown();
  ImGui::DestroyContext();
}

bool guiFontLoaded() { return is_font_loaded; }

// Report whether role got font face of its own, rather than interface one.
//   Separate from `guiFontLoaded`, which answers for every file: role drawn in wrong font face is
//   no run that failed to start, and headless run says which.
bool guiFontFaceLoaded(int face) {
  return faceOf(face).font != nullptr && (face == 0 || faceOf(face).font != faces[0].font);
}

// Report whether font face that role sets text in draws `codepoint` from glyph of its own.
//   Loads glyph as drawing does, through every font face merged into role's, so false is exactly
//   codepoint that would draw as fallback box.
bool guiFontFaceHasGlyph(int face, unsigned int codepoint) {
  ImFont* font = faceOf(face).font;
  if (font == nullptr) return false;
  return font->GetFontBaked(font->LegacySize)->FindGlyphNoFallback((ImWchar)codepoint) != nullptr;
}

bool guiProcessEvent(const SDL_Event* event) { return ImGui_ImplSDL3_ProcessEvent(event); }

bool guiWantsMouse() { return ImGui::GetIO().WantCaptureMouse; }

// Report whether pointer is over window being laid out; call between its begin and end.
//   Default flags: popup open over it, as operation picker's list, takes pointer instead.
bool guiIsWindowHovered() { return ImGui::IsWindowHovered(); }

// Report whether Dear ImGui reads control as held.
//   For `--drive-chords`: control-click types into field only while it does.
bool guiIsControlHeld() { return ImGui::GetIO().KeyCtrl; }

// Tell whether list of choices stands open.
bool guiIsPopupOpen() { return ImGui::IsPopupOpen("", ImGuiPopupFlags_AnyPopup); }

// Tell whether every key is meant for what reader types into or chooses from.
//   Not `WantCaptureKeyboard`: navigation makes that flag true from very first frame, with
//     nothing focused, so 3D view would answer no key at all.
bool guiIsTyping() { return ImGui::GetIO().WantTextInput || guiIsPopupOpen(); }

// Tell whether Tab has brought keyboard to control, which then answers Space and Enter.
//   Control that pointer pressed holds it quietly, and leaves keys to 3D view.
bool guiIsFocused() { return ImGui::IsAnyItemFocused(); }

// Report drawable area, so caller can anchor something to corner of it.
//   Changes with window, which is point.
float guiViewportWidth() { return ImGui::GetIO().DisplaySize.x; }
float guiViewportHeight() { return ImGui::GetIO().DisplaySize.y; }

// ---- Layers ----

// Name layer that entries below draw on, in order of `gui.Layer`.
//   Dear ImGui draws scene's list beneath every sheet and list above over them all, and both
//     sit over 3D scene, which OpenGL has rasterised by time any of this runs.
//   Mark on object goes beneath sheets: panel covers very object that mark rings.
//   Wheel of drag alone draws above: it is control being steered, and wedge that reader reaches
//     for should not slide under chrome.
static int layer_drawn = 0;
void guiLayer(int layer) { layer_drawn = layer; }

static ImDrawList* listDrawn() {
  if (layer_drawn == 1) return ImGui::GetBackgroundDrawList();
  if (layer_drawn == 2) return ImGui::GetForegroundDrawList();
  return ImGui::GetWindowDrawList();
}

static ImU32 tint(const float* rgba, float alpha) {
  return ImGui::ColorConvertFloat4ToU32(
    ImVec4(rgba[0], rgba[1], rgba[2], rgba[3] * alpha * ImGui::GetStyle().Alpha));
}

// ---- Log of what is drawn, for run that compares window with page ----

// Keep one line for each text and box drawn.
//   Off unless `guiLookKeep` asks, so frame that nobody compares composes nothing.
static ImGuiTextBuffer look_kept;
static bool is_look_kept = false, is_look_paused = false;

void guiLookKeep(bool is_kept) {
  is_look_kept = is_kept;
  if (is_kept) look_kept.clear();
}

// Leave halo and shadow of text out: page states both as style of text itself.
void guiLookPause(bool is_paused) { is_look_paused = is_paused; }

const char* guiLookKept() { return look_kept.c_str(); }

// Open line of log for what stands in this box; report whether any of it shows.
static bool keepBox(const char* kind, float x, float y, float width, float height) {
  if (!is_look_kept || is_look_paused) return false;
  const ImDrawList* list = listDrawn();
  const ImVec2 from = list->GetClipRectMin(), until = list->GetClipRectMax();
  if (x + width <= from.x || x >= until.x || y + height <= from.y || y >= until.y) return false;
  look_kept.appendf("%s\t%.1f\t%.1f\t%.1f\t%.1f\t", kind, x, y, width, height);
  return true;
}

static void keepColour(const float* rgba, float alpha) {
  look_kept.appendf("%d,%d,%d,%.2f", (int)(rgba[0] * 255.0f + 0.5f),
                    (int)(rgba[1] * 255.0f + 0.5f), (int)(rgba[2] * 255.0f + 0.5f),
                    rgba[3] * alpha * ImGui::GetStyle().Alpha);
}

// ---- Text ----

static const char* endOf(const char* text, int count) {
  return count < 0 ? text + std::strlen(text) : text + count;
}

// Measure one line, or its first `count` bytes where that is not negative.
float guiLineWidth(int face, float size, float spacing, bool is_upper, const char* text,
                   int count) {
  return walkLetters(faceOf(face), size, spacing, is_upper, false, text, endOf(text, count),
                     [](const ImFontGlyph*, float, float, ImFontBaked*) {});
}

// Write one line from `x`, its letters standing on `baseline`.
//   Each letter is placed on its own, since Dear ImGui adds no room between letters and moves
//     whole line to whole pixel.
void guiLineWrite(int face_wanted, float size, float spacing, bool is_upper, float x,
                  float baseline, const float* rgba, float alpha, const char* text, int count) {
  const Face& face = faceOf(face_wanted);
  if (face.font == nullptr) return;
  ImDrawList* list = listDrawn();
  const char* end = endOf(text, count);
  const ImU32 colour = tint(rgba, alpha);
  const float foot = ImFloor(baseline + 0.5f);
  const float width = walkLetters(
    face, size, spacing, is_upper, false, text, end,
    [&](const ImFontGlyph* glyph, float along, float scale, ImFontBaked* baked) {
      if (!glyph->Visible) return;
      const float top = foot - IM_ROUND(baked->Ascent) * scale;
      const ImVec2 from(x + along + glyph->X0 * scale, top + glyph->Y0 * scale);
      const ImVec2 until(x + along + glyph->X1 * scale, top + glyph->Y1 * scale);
      const ImU32 own = glyph->Colored ? (colour | ~IM_COL32_A_MASK) : colour;
      list->PrimReserve(6, 4);
      list->PrimRectUV(from, until, ImVec2(glyph->U0, glyph->V0), ImVec2(glyph->U1, glyph->V1),
                       own);
    });
  const float ascent = IM_ROUND(face.ascent * size);
  const float height = ascent + IM_ROUND(face.descent * size);
  if (!keepBox("text", x, foot - ascent, width, height)) return;
  look_kept.appendf("%d\t%.1f\t", face_wanted, size);
  keepColour(rgba, alpha);
  look_kept.append("\t");
  for (const char* at = text; at < end; ++at) {
    if (at > text && *at == ' ' && at[-1] == ' ') continue;
    look_kept.appendf("%c", is_upper && *at >= 'a' && *at <= 'z' ? *at - 32 : *at);
  }
  look_kept.append("\n");
}

// Find how many bytes of text fit one line of `width`, broken where browser breaks it.
//   Line ends after last space that fits, or inside word that alone is wider than line.
//   `next` takes where line after it starts, past spaces between them.
int guiLineFit(int face, float size, float spacing, bool is_upper, const char* text, float width,
               int* next) {
  const char* end = text + std::strlen(text);
  const char* at = text;
  const char* fitted = text;
  while (at < end) {
    const char* stop = at;
    while (stop < end && *stop == ' ') ++stop;
    while (stop < end && *stop != ' ') ++stop;
    if (guiLineWidth(face, size, spacing, is_upper, text, (int)(stop - text)) > width + 0.01f)
      break;
    fitted = at = stop;
  }
  if (fitted == text && text < end) {
    // Break word that no line holds after last letter that fits, and after one at least.
    unsigned int letter = 0;
    int bytes = ImTextCharFromUtf8(&letter, text, end);
    fitted = text + (bytes > 0 ? bytes : 1);
    while (fitted < end && *fitted != ' ') {
      bytes = ImTextCharFromUtf8(&letter, fitted, end);
      const char* wider = fitted + (bytes > 0 ? bytes : 1);
      if (guiLineWidth(face, size, spacing, is_upper, text, (int)(wider - text)) > width) break;
      fitted = wider;
    }
  }
  const char* after = fitted;
  while (after < end && *after == ' ') ++after;
  *next = (int)(after - text);
  return (int)(fitted - text);
}

// Draw triangle that says whether what stands under it is open, turned about its own middle.
//   `turn` is 0 where it points right, and 1 where it points down.
//   Letter of font face rather than three corners, since page draws letter too.
//   Foot of letter stands on whole pixel, shut or open, as browsers place it. In between, it
//     turns freely.
void guiMark(int face_wanted, float size, float x, float baseline, float middle_x, float middle_y,
             float turn, const float* rgba, float alpha) {
  const Face& face = faceOf(face_wanted);
  if (face.font == nullptr) return;
  ImFontBaked* baked = bakedOf(face, size);
  const float scale = pixelsOf(face, size) / baked->Size;
  const ImFontGlyph* glyph = baked->FindGlyph((ImWchar)0x25b6);
  if (glyph == nullptr) return;
  if (turn <= 0.0f) baseline = ImFloor(baseline + 0.5f);
  const float foot_turned = middle_x - (baseline - middle_y);
  const float snap = turn >= 1.0f ? ImFloor(foot_turned + 0.5f) - foot_turned : 0.0f;
  const float angle = 1.57079632679f * turn;
  const auto placed = [&](float across, float down) {
    const float along = across - middle_x, off = down - middle_y;
    return ImVec2(middle_x + snap + along * std::cos(angle) - off * std::sin(angle),
                  middle_y + along * std::sin(angle) + off * std::cos(angle));
  };
  const float left = x + glyph->X0 * scale, right = x + glyph->X1 * scale;
  const float top = baseline + (glyph->Y0 - IM_ROUND(baked->Ascent)) * scale;
  const float foot = baseline + (glyph->Y1 - IM_ROUND(baked->Ascent)) * scale;
  ImDrawList* list = listDrawn();
  list->PrimReserve(6, 4);
  list->PrimQuadUV(placed(left, top), placed(right, top), placed(right, foot), placed(left, foot),
                   ImVec2(glyph->U0, glyph->V0), ImVec2(glyph->U1, glyph->V0),
                   ImVec2(glyph->U1, glyph->V1), ImVec2(glyph->U0, glyph->V1), tint(rgba, alpha));
  const ImVec2 middle = placed(x + 0.5f * glyph->AdvanceX * scale,
                               baseline + 0.5f * (face.descent - face.ascent) * size);
  if (!keepBox("mark", middle.x - 4.0f, middle.y - 4.0f, 8.0f, 8.0f)) return;
  look_kept.appendf("%.2f\t", turn);
  keepColour(rgba, alpha);
  look_kept.append("\n");
}

// ---- Boxes ----

// Draw box: fill under border of one pixel, on each side that `sides` names.
//   Bits of `sides` are top 1, right 2, bottom 4 and left 8, as style sheets order them.
//   Edges fall on whole pixels, as browsers snap them.
//   Dear ImGui keeps its own round boxes one pixel short of round ends, so path is walked here.
void guiPlate(float x, float y, float width, float height, float radius, const float* fill,
              const float* border, int sides, float alpha) {
  ImDrawList* list = listDrawn();
  const ImVec2 from(ImFloor(x + 0.5f), ImFloor(y + 0.5f));
  const ImVec2 until(ImFloor(x + width + 0.5f), ImFloor(y + height + 0.5f));
  const float round = ImMin(radius, 0.5f * ImMin(until.x - from.x, until.y - from.y));
  const auto walkCorners = [&](float inset) {
    // Walk four corners clockwise from left one, `inset` within edges of box.
    const float reach = round - inset;
    for (int corner = 0; corner < 4; ++corner) {
      const bool is_right = corner == 1 || corner == 2, is_low = corner >= 2;
      const ImVec2 middle(is_right ? until.x - round : from.x + round,
                          is_low ? until.y - round : from.y + round);
      list->PathArcToFast(middle, reach, 3 * (corner + 2), 3 * (corner + 3));
    }
    // Drop each point that stands on one before it, where two corners meet: line of no length
    //   leaves its joint without direction, and draws ray across box.
    const auto isOn = [](ImVec2 a, ImVec2 b) {
      return ImFabs(a.x - b.x) + ImFabs(a.y - b.y) < 0.01f;
    };
    ImVector<ImVec2>& path = list->_Path;
    int kept = 0;
    for (int i = 0; i < path.Size; ++i)
      if (kept == 0 || !isOn(path[i], path[kept - 1])) path[kept++] = path[i];
    while (kept > 1 && isOn(path[kept - 1], path[0])) --kept;
    path.resize(kept);
  };
  if (fill[3] > 0.0f && round <= 0.0f) list->AddRectFilled(from, until, tint(fill, alpha));
  else if (fill[3] > 0.0f) {
    walkCorners(0.0f);
    list->PathFillConvex(tint(fill, alpha));
  }
  if (border[3] > 0.0f && sides == 15 && round < 1.0f) {
    list->AddRect(from, until, tint(border, alpha));
  } else if (border[3] > 0.0f && sides == 15) {
    walkCorners(0.5f);
    list->PathStroke(tint(border, alpha), ImDrawFlags_Closed, 1.0f);
  } else if (border[3] > 0.0f && sides == 1 && round > 0.0f) {
    // One border of box with round corners follows them, and thins out where next side starts.
    const float eighth = 0.78539816339f, middle = from.y + 0.5f;
    const float reach = round - 0.5f;
    list->PathArcTo(ImVec2(from.x + round, middle + reach), reach, 5.0f * eighth, 6.0f * eighth);
    list->PathArcTo(ImVec2(until.x - round, middle + reach), reach, 6.0f * eighth, 7.0f * eighth);
    list->PathStroke(tint(border, alpha), ImDrawFlags_None, 1.0f);
  } else if (border[3] > 0.0f) {
    const ImU32 colour = tint(border, alpha);
    if (sides & 1) list->AddRectFilled(from, ImVec2(until.x, from.y + 1.0f), colour);
    if (sides & 2) list->AddRectFilled(ImVec2(until.x - 1.0f, from.y), until, colour);
    if (sides & 4) list->AddRectFilled(ImVec2(from.x, until.y - 1.0f), until, colour);
    if (sides & 8) list->AddRectFilled(from, ImVec2(from.x + 1.0f, until.y), colour);
  }
  if (fill[3] <= 0.0f && (border[3] <= 0.0f || sides == 0)) return;
  const float clear[4] = {0.0f, 0.0f, 0.0f, 0.0f};
  if (fill[3] <= 0.0f && sides != 15 && (sides & (sides - 1)) == 0) {
    // Log one border over nothing as line that reader sees.
    if (sides == 2) x += width - 1.0f;
    if (sides == 4) y += height - 1.0f;
    if (sides == 1 || sides == 4) height = 1.0f; else width = 1.0f;
    fill = border, border = clear, sides = 0;
  }
  if (!keepBox("box", x, y, width, height)) return;
  look_kept.appendf("%.1f\t%d\t", round, border[3] > 0.0f ? sides : 0);
  keepColour(fill, alpha);
  look_kept.append("\t");
  keepColour(border, alpha);
  look_kept.append("\n");
}

// Darken scene around box that stands over it, as page's shadow of menus does.
//   Rings of falling weight, since draw list blurs nothing: `spread` is how far shadow reaches
//     and `drop` how far down it hangs.
void guiShade(float x, float y, float width, float height, float radius, float drop, float spread,
              float alpha) {
  ImDrawList* list = listDrawn();
  const int rings = 12;
  list->PushClipRectFullScreen();
  for (int ring = 0; ring < rings; ++ring) {
    // Each ring adds its share, so shadow is deepest under box and gone at its reach.
    const float out = spread * (0.5f - (float)ring / (float)(rings - 1));
    const float share = 2.0f * (float)(ring + 1) / (float)(rings * (rings + 1));
    const ImVec2 from(x - out, y - out + drop);
    const ImVec2 until(x + width + out, y + height + out + drop);
    const float dark[4] = {0.0f, 0.0f, 0.0f, share};
    list->AddRectFilled(from, until, tint(dark, alpha), ImMax(radius + out, 0.0f));
  }
  list->PopClipRect();
}

// Draw box that is ticked or not, as Chromium draws page's own.
//   Border stands beside ground and not over it, since row of hidden object fades both at once.
void guiTick(float x, float y, float side, bool is_on, bool is_enabled, float alpha) {
  ImDrawList* list = listDrawn();
  const ImVec2 from(ImFloor(x + 0.5f), ImFloor(y + 0.5f));
  const ImVec2 until(from.x + side, from.y + side);
  if (is_on) {
    const float dark[4] = {59.0f / 255.0f, 59.0f / 255.0f, 59.0f / 255.0f, 1.0f};
    const ImVec2 tick[3] = {ImVec2(from.x + 0.2f * side, from.y + 0.5f * side),
                            ImVec2(from.x + 0.4f * side, from.y + 0.7f * side),
                            ImVec2(from.x + 0.8f * side, from.y + 0.2f * side)};
    list->AddRectFilled(from, until, tint(accent, alpha), 2.0f);
    list->AddPolyline(tick, 3, tint(dark, alpha), ImDrawFlags_None, 0.16f * side);
  } else {
    const float white[4] = {1.0f, 1.0f, 1.0f, 1.0f};
    const float dimmed[4] = {0.67f, 0.68f, 0.69f, 1.0f};
    const float grey[4] = {0.463f, 0.463f, 0.463f, 1.0f};
    const float edge = is_enabled ? 1.0f : 0.0f;
    list->AddRectFilled(ImVec2(from.x + edge, from.y + edge),
                        ImVec2(until.x - edge, until.y - edge),
                        tint(is_enabled ? white : dimmed, alpha), 2.0f - edge);
    if (is_enabled) list->AddRect(from, until, tint(grey, alpha), 2.0f);
  }
  if (keepBox("tick", x, y, side, side)) look_kept.appendf("%d\n", is_on ? 1 : 0);
}

// Draw one square for each three floats of `colours`, wrapped after `columns` of them.
//   One call for whole pool: call for each of five thousand squares would log and round each.
void guiCells(float x, float y, float side, float pitch, int columns, const float* colours,
              int count) {
  ImDrawList* list = listDrawn();
  const float alpha = ImGui::GetStyle().Alpha;
  for (int cell = 0; cell < count; ++cell) {
    const ImVec2 from(x + pitch * (float)(cell % columns), y + pitch * (float)(cell / columns));
    const float* colour = colours + 3 * cell;
    list->AddRectFilled(
      from, ImVec2(from.x + side, from.y + side),
      ImGui::ColorConvertFloat4ToU32(ImVec4(colour[0], colour[1], colour[2], alpha)));
  }
}

static int clips_open = 0;  // Boxes that `guiClipBegin` opened and none has ended.

// Draw and take pointer inside box alone, until `guiClipEnd`.
void guiClipBegin(float x, float y, float width, float height) {
  ImGui::PushClipRect(ImVec2(x, y), ImVec2(x + width, y + height), true);
  ++clips_open;
}
void guiClipEnd() {
  ImGui::PopClipRect();
  --clips_open;
}

// ---- Lines ----

// Stroke one joined path through `count` points, pairs of floats, x then y.
//   Dear ImGui then joins its corners instead of leaving nick at each one, visible on
//   thin stroke, and whole reason plane's marker is path at all.
void guiStroke(const float* points, int count, bool is_closed, float thickness, const float* rgba,
               float alpha) {
  static_assert(sizeof(ImVec2) == 2 * sizeof(float), "Pair of floats is one point.");
  if (count < 2) return;
  listDrawn()->AddPolyline(reinterpret_cast<const ImVec2*>(points), count, tint(rgba, alpha),
                           is_closed ? ImDrawFlags_Closed : ImDrawFlags_None, thickness);
}

// Stroke each step between `count` points as line of its own.
//   Joined path sharpens each peak past its point, and so leaves box of plot that jumps.
void guiSteps(const float* points, int count, float thickness, const float* rgba, float alpha) {
  const ImVec2* at = reinterpret_cast<const ImVec2*>(points);
  const ImU32 colour = tint(rgba, alpha);
  for (int i = 1; i < count; ++i) listDrawn()->AddLine(at[i - 1], at[i], colour, thickness);
}

// Draw `fraction` of circle, clockwise from twelve o'clock, in 0 .. 1.
//   For press filling its own marker as it matures into selection.
//   Whole turn is one circle rather than arc, so marker that is not animating lands on exactly
//     same pixels as plain ring.
//   Angle grows clockwise on screen, since y runs downward there.
void guiRing(float x, float y, float radius, float fraction, float thickness, const float* rgba,
             float alpha) {
  ImDrawList* list = listDrawn();
  if (fraction <= 0.0f) return;
  if (fraction >= 1.0f) {
    // Dear ImGui draws circle half pixel inside radius that it is given.
    list->AddCircle(ImVec2(x, y), radius + 0.5f, tint(rgba, alpha), 0, thickness);
    return;
  }
  const float whole = 6.28318530717958647692f;
  const float start = -0.25f * whole;  // Twelve o'clock, with y downward.
  list->PathArcTo(ImVec2(x, y), radius, start, start + whole * fraction, 0);
  list->PathStroke(tint(rgba, alpha), ImDrawFlags_None, thickness);
}

// Fill marker's own closed outline, for shape whose width varies along its length.
//   Cannot be stroke: orientation pulse tapering down its tail, and drag band's head.
//   `points` addresses `count` pairs of floats, x then y, already closed.
//     Caller shapes ribbon (`marker.ribbonAlong`), this only fills it.
//   Concave rather than convex: ribbon following curved outline bends away from
//   straight, and convex fill would bridge that bend with chord across marker.
//   Wound to fixed handedness here rather than by caller, because it is Dear ImGui that
//   cares and no one else.
//     Its antialiased fill offsets each edge along normal `(offset_y, -offset_x)`, from
//     edge's own offset; normal points out of shape for one winding and into it for other.
//     Handed ribbon wound wrong way it pushes whole transparent fringe inward, under
//     fill, and mark comes out with hard aliased edges; figures in `PROVENANCE.md`.
//     Pulse's own winding flips with orientation it reports, so this cannot be settled
//     once at call site.
void guiRibbon(const float* points, int count, const float* rgba, float alpha) {
  if (count < 3) return;
  float twice_area = 0.0f;
  for (int i = 0, j = count - 1; i < count; j = i++) {
    twice_area += points[2 * j] * points[2 * i + 1] - points[2 * i] * points[2 * j + 1];
  }
  ImDrawList* list = listDrawn();
  for (int n = 0; n < count; ++n) {
    const int i = twice_area >= 0.0f ? n : count - 1 - n;
    list->PathLineTo(ImVec2(points[2 * i], points[2 * i + 1]));
  }
  list->PathFillConcave(tint(rgba, alpha));
}

// ---- Travel of keyboard ----

// Log ring around what holds keyboard.
static void keepRing(float x, float y, float width, float height) {
  if (!keepBox("ring", x, y, width, height)) return;
  keepColour(accent, 1.0f);
  look_kept.append("\n");
}

// Hold control of frame being laid out, for Tab to stop at.
//   Dear ImGui's own tabbing stays inside one window, and stops at names and at text.
//     So Tab never reaches it: this walks every sheet, in order that page's document has.
struct Stop {
  ImGuiID id;
  ImGuiWindow* window;
  ImRect box;
  int sheet;      // Rank of sheet it stands on, in order of `gui.Sheet`.
  bool is_typed;  // Tell whether keyboard opens it for typing as it lands.
  bool is_stop;   // False for control that pointer alone reaches; Tab sets out from it.
};
static ImVector<Stop> stops;
static int sheet_laid = 0;     // Rank of sheet being laid out.
static int steps_sought = 0;   // Presses of Tab since last frame, less those with shift.
static int key_sought = 0;     // Key that focused control or part that scrolls it answers.
static bool is_view_held = false;    // Tell whether Tab sets out from 3D view.
static bool is_view_ringed = false;  // Tell whether Tab brought keyboard there.

static void addStop(ImGuiID id, float x, float y, float width, float height, bool is_typed,
                    bool is_stop) {
  ImGuiContext& g = *ImGui::GetCurrentContext();
  stops.push_back(Stop{id, g.CurrentWindow, ImRect(x, y, x + width, y + height), sheet_laid,
                       is_typed, is_stop});
  // Let go of control that takes keyboard no longer, as button that has nothing left to undo.
  if (!is_stop && g.NavId == id) g.NavCursorVisible = false;
}

// Scroll part that holds box, so all of box shows.
//   Box out of view goes to middle, and one that edge cuts goes to that edge, as browsers do it.
static void revealBox(ImGuiWindow* window, const ImRect& box) {
  if ((window->Flags & ImGuiWindowFlags_ChildWindow) == 0) return;
  const ImRect shown = window->InnerRect;
  const bool is_out = box.Max.y <= shown.Min.y || box.Min.y >= shown.Max.y;
  const float moved = is_out ? box.GetCenter().y - shown.GetCenter().y
    : box.Min.y < shown.Min.y ? box.Min.y - shown.Min.y
    : box.Max.y > shown.Max.y ? box.Max.y - shown.Max.y : 0.0f;
  if (moved != 0.0f)
    ImGui::SetScrollY(window, ImClamp(window->Scroll.y + moved, 0.0f, window->ScrollMax.y));
}

// Move keyboard to next stop, or to one before, past 3D view, which stands before every sheet.
static void stepFocus(int way) {
  ImGuiContext& g = *ImGui::GetCurrentContext();
  const auto placeOf = [](int at) { return stops[at].sheet * 0x10000 + at; };
  int from = -1, found = -1;
  for (int at = 0; at < stops.Size; ++at)
    if (g.NavId != 0 && stops[at].id == g.NavId) from = placeOf(at);
  const bool is_view_next = from < 0 && way > 0 && !is_view_held;
  if (from < 0 && way < 0) from = INT_MAX;
  for (int at = 0; at < stops.Size && !is_view_next; ++at) {
    const int place = placeOf(at);
    if (!stops[at].is_stop || (way > 0 ? place <= from : place >= from)) continue;
    if (found < 0 || (way > 0 ? place < placeOf(found) : place > placeOf(found))) found = at;
  }
  ImGui::ClearActiveID();
  is_view_held = is_view_ringed = found < 0;
  if (found < 0) {
    ImGui::FocusWindow(nullptr);
    return;
  }
  const Stop& stop = stops[found];
  ImGui::FocusWindow(stop.window);
  ImGui::SetNavID(stop.id, ImGuiNavLayer_Main, 0,
                  ImGui::WindowRectAbsToRel(stop.window, stop.box));
  g.NavCursorVisible = true;
  if (stop.is_typed) ImGui::ActivateItemByID(stop.id);
  revealBox(stop.window, stop.box);
}

// Scroll part that focused control stands in, by as much as browsers do for each key.
static void scrollFocused(int key) {
  ImGuiContext& g = *ImGui::GetCurrentContext();
  ImGuiWindow* window = g.NavWindow;
  if (window == nullptr || (window->Flags & ImGuiWindowFlags_ChildWindow) == 0) return;
  const float line = 40.0f, page = 0.875f * window->Size.y;
  const float top = key == SDLK_HOME ? 0.0f : key == SDLK_END ? window->ScrollMax.y
    : window->Scroll.y + (key == SDLK_UP ? -line : key == SDLK_DOWN ? line
        : key == SDLK_PAGEUP ? -page : key == SDLK_PAGEDOWN ? page : 0.0f);
  ImGui::SetScrollY(window, ImClamp(top, 0.0f, window->ScrollMax.y));
}

// Ask for keyboard to move on to next control, or back to one before, once frame is laid out.
void guiTab(bool is_back) { steps_sought += is_back ? -1 : 1; }

// Hand key that Dear ImGui is not told of to focused control, by its SDL keycode.
void guiKey(int keycode) { key_sought = keycode; }

void guiFrameBegin() {
  ImGui_ImplOpenGL3_NewFrame();
  ImGui_ImplSDL3_NewFrame();
  ImGui::NewFrame();
  stops.resize(0);
  if (ImGui::IsMouseClicked(0) || ImGui::IsMouseClicked(1) || ImGui::IsMouseClicked(2)) {
    is_view_ringed = false;
    is_view_held = ImGui::GetCurrentContext()->HoveredWindow == nullptr;
  }
  if (is_view_ringed) {
    // Ring lies inside its edges, since view fills window and ring around it would not show.
    const ImVec2 size = ImGui::GetIO().DisplaySize;
    ImGui::GetBackgroundDrawList()->AddRect(
      ImVec2(1.0f, 1.0f), ImVec2(size.x - 1.0f, size.y - 1.0f),
      ImGui::ColorConvertFloat4ToU32(ImVec4(accent[0], accent[1], accent[2], accent[3])), 0.0f,
      3.0f);
    layer_drawn = 1;
    keepRing(0.0f, 0.0f, size.x, size.y);
    layer_drawn = 0;
  }
}

void guiFrameEnd() {
  if (key_sought != 0) scrollFocused(key_sought);
  key_sought = 0;
  for (; steps_sought != 0; steps_sought -= steps_sought > 0 ? 1 : -1)
    stepFocus(steps_sought > 0 ? 1 : -1);
  ImGui::Render();
  ImGui_ImplOpenGL3_RenderDrawData(ImGui::GetDrawData());
}

// ---- Input ----

void guiIdPush(int id) { ImGui::PushID(id); }
void guiIdPop() { ImGui::PopID(); }

// Ring box that holds keyboard, as style sheet's outline does.
//   Ring reaches past edge of sheet that box fills, and stays inside part that scrolls or clips it.
static void ringFocus(float x, float y, float width, float height, float radius, float offset) {
  ImDrawList* list = listDrawn();
  const bool is_free = clips_open == 0 &&
    (ImGui::GetCurrentWindow()->Flags & ImGuiWindowFlags_ChildWindow) == 0;
  // Middle of ring two pixels wide, and half pixel that `AddRect` moves its line inwards by.
  const float out = offset + 1.5f;
  const ImVec2 from(ImFloor(x + 0.5f) - out, ImFloor(y + 0.5f) - out);
  const ImVec2 until(ImFloor(x + width + 0.5f) + out, ImFloor(y + height + 0.5f) + out);
  // Box with square corners keeps them in its ring, as outline of browser does.
  const float round =
    radius > 0.0f ? ImMin(radius, 0.5f * ImMin(width, height)) + offset + 1.0f : 0.0f;
  if (is_free) list->PushClipRectFullScreen();
  keepRing(from.x - 0.5f, from.y - 0.5f, until.x - from.x + 1.0f, until.y - from.y + 1.0f);
  list->AddRect(from, until, tint(accent, 1.0f), round, 2.0f);
  if (is_free) list->PopClipRect();
}

// Take input over box, and draw nothing but ring where keyboard stands on it.
//   Tab passes it by unless `is_stop`, as page's does what is no button there.
//   Bits of answer are pressed 1, held 2, over 4, focused by keyboard 8 and pressed by Enter 16.
int guiPress(const char* id, float x, float y, float width, float height, float radius,
             float offset, bool is_hand, bool is_stop) {
  ImGuiContext& g = *ImGui::GetCurrentContext();
  addStop(ImGui::GetID(id), x, y, width, height, false, is_stop);
  ImGui::SetCursorScreenPos(ImVec2(x, y));
  const bool is_pressed = ImGui::InvisibleButton(
    id, ImVec2(ImMax(width, 1.0f), ImMax(height, 1.0f)), ImGuiButtonFlags_EnableNav);
  const bool is_over = ImGui::IsItemHovered();
  const bool is_focused = ImGui::IsItemFocused() && g.NavCursorVisible;
  const bool is_entered = is_pressed && g.NavActivateId == ImGui::GetItemID() &&
    (g.NavActivateFlags & ImGuiActivateFlags_PreferInput) != 0;
  if (is_over && is_hand) ImGui::SetMouseCursor(ImGuiMouseCursor_Hand);
  if (is_focused) ringFocus(x, y, width, height, radius, offset);
  return (is_pressed ? 1 : 0) | (ImGui::IsItemActive() ? 2 : 0) | (is_over ? 4 : 0) |
         (is_focused ? 8 : 0) | (is_entered ? 16 : 0);
}

// Take pointer over box, so what lies under it takes none; for heading that rows pass under.
void guiCover(const char* id, float x, float y, float width, float height) {
  ImGui::SetCursorScreenPos(ImVec2(x, y));
  ImGui::InvisibleButton(id, ImVec2(width, height));
}

// Tell whether pointer was pressed this frame, and outside box.
bool guiPressedOutside(float x, float y, float width, float height) {
  if (!ImGui::IsMouseClicked(0)) return false;
  const ImVec2 at = ImGui::GetIO().MousePos;
  return at.x < x || at.x >= x + width || at.y < y || at.y >= y + height;
}

// Tell whether what holds keyboard stands between two heights of window.
//   Dear ImGui keeps place of it as this frame, or key press before it, left it.
bool guiIsFocusWithin(float top, float bottom) {
  const ImGuiContext& g = *ImGui::GetCurrentContext();
  ImGuiWindow* window = g.CurrentWindow;
  if (g.NavWindow != window || g.NavId == 0 || !g.NavIdIsAlive) return false;
  const float middle = ImGui::WindowRectRelToAbs(window, window->NavRectRel[0]).GetCenter().y;
  return top <= middle && middle < bottom;
}

// Hand keyboard to next field drawn, as `/` does to search of objects.
void guiFocusNext() { ImGui::SetKeyboardFocusHere(0); }

// Tell whether pointer has rested over box for as long as words beside it wait.
bool guiRested(float x, float y, float width, float height) {
  const ImRect box(ImVec2(x, y), ImVec2(x + width, y + height));
  if (!ImGui::IsMouseHoveringRect(box.Min, box.Max)) return false;
  return ImGui::ItemAdd(box, 0) && ImGui::IsItemHovered(ImGuiHoveredFlags_DelayNormal);
}

// Report where pointer is, in pixels of window.
float guiPointerX() { return ImGui::GetIO().MousePos.x; }
float guiPointerY() { return ImGui::GetIO().MousePos.y; }

// Say how long pointer rests before words show; zero lets scripted run wait for none.
void guiRestSeconds(float seconds) { ImGui::GetStyle().HoverDelayNormal = seconds; }

// ---- Fields ----

// Draw ground of text that is selected in field, no taller than its letters, as browsers do.
//   Dear ImGui would draw it over whole height of line, and caret beside it, so both are clear.
//   Call before text is drawn: selection is that of frame before.
static bool drawSelection(ImGuiID id, float x, float top, float width, const Face& face,
                          float size) {
  const ImGuiInputTextState* state = ImGui::GetInputTextState(id);
  if (state == nullptr || ImGui::GetActiveID() != id || !state->HasSelection()) return false;
  const int first = ImMin(state->GetSelectionStart(), state->GetSelectionEnd());
  const int last = ImMax(state->GetSelectionStart(), state->GetSelectionEnd());
  const char* text = state->TextA.Data;
  const float left = x - state->Scroll.x + ImGui::CalcTextSize(text, text + first).x;
  const float right = left + ImGui::CalcTextSize(text + first, text + last).x;
  const float height = IM_ROUND(face.ascent * size) + IM_ROUND(face.descent * size);
  const float wash[] = {accent[0], accent[1], accent[2], 0.43f};
  listDrawn()->AddRectFilled(ImVec2(ImMax(left, x), top), ImVec2(ImMin(right, x + width),
                                                                 top + height), tint(wash, 1.0f));
  return true;
}

// Set style that text editing of Dear ImGui is drawn in, so field looks as page's does.
static void pushField(ImGuiID id, float x, float y, float width, const Face& face, float size,
                      float pad_x, float pad_y, float pad_top, const float* ink) {
  if (face.font != nullptr) ImGui::PushFont(face.font, pixelsOf(face, size));
  const bool is_selected = drawSelection(
    id, x + 1.0f + pad_x, y + 1.0f + pad_y, width - 2.0f - 2.0f * pad_x, face, size);
  ImGui::PushStyleColor(ImGuiCol_InputTextCursor, tint(ink, is_selected ? 0.0f : 1.0f));
  ImGui::PushStyleVar(ImGuiStyleVar_FramePadding, ImVec2(1.0f + pad_x, pad_top));
  ImGui::PushStyleVar(ImGuiStyleVar_FrameBorderSize, 0.0f);
  ImGui::PushStyleColor(ImGuiCol_Text, tint(ink, 1.0f));
}

static void popField(const Face& face) {
  ImGui::PopStyleColor(2);
  ImGui::PopStyleVar(2);
  if (face.font != nullptr) ImGui::PopFont();
}

// Find padding above letters that stands them where style sheet does.
//   Dear ImGui rounds reach above baseline up, and browsers to nearest whole pixel.
static float padTop(const Face& face, float size, float pad_y) {
  const float ascent = face.font == nullptr
    ? 0.0f : IM_ROUND(face.font->GetFontBaked(pixelsOf(face, size))->Ascent);
  return 1.0f + pad_y + IM_ROUND(face.ascent * size) - ascent;
}

// Log text that Dear ImGui drew in field, as `guiLineWrite` logs its own.
static void keepField(int face_wanted, float size, float x, float y, float pad_x, float pad_y,
                      const float* ink, const char* text) {
  const Face& face = faceOf(face_wanted);
  const float width = walkLetters(face, size, 0.0f, false, true, text, endOf(text, -1),
                                  [](const ImFontGlyph*, float, float, ImFontBaked*) {});
  const float height = IM_ROUND(face.ascent * size) + IM_ROUND(face.descent * size);
  if (!keepBox("text", x + 1.0f + pad_x, y + 1.0f + pad_y, width, height)) return;
  look_kept.appendf("%d\t%.1f\t", face_wanted, size);
  keepColour(ink, 1.0f);
  look_kept.appendf("\t%s\n", text);
}

// Leave keys to 3D view where Escape has just shut field, as page's field lets go of them.
static void leaveQuietly() {
  if (ImGui::IsItemDeactivated() && ImGui::IsKeyPressed(ImGuiKey_Escape))
    ImGui::GetCurrentContext()->NavCursorVisible = false;
}

// Edit text in place, its box drawn by caller; report whether it changed.
//   Search clears on Escape, then leaves, as page's does; other field takes back what it held.
//   Text keeps clear of `room` at right end, where button of caller stands.
bool guiFieldText(const char* id, float x, float y, float width, float height, int face_wanted,
                  float size, float pad_x, float pad_y, float radius, const float* ink,
                  const char* hint, char* buffer, int capacity, float room) {
  const Face& face = faceOf(face_wanted);
  const bool is_search = hint[0] != '\0';
  pushField(ImGui::GetID(id), x, y, width - room, face, size, pad_x, pad_y,
            padTop(face, size, pad_y), ink);
  ImGui::SetCursorScreenPos(ImVec2(x, y));
  const bool is_changed = ImGui::InputTextEx(
    id, is_search ? hint : nullptr, buffer, capacity, ImVec2(width - room, height),
    is_search ? ImGuiInputTextFlags_EscapeClearsAll : 0);
  leaveQuietly();
  addStop(ImGui::GetItemID(), x, y, width, height, true, true);
  if (ImGui::IsItemActive()) ringFocus(x, y, width, height, radius, -1.0f);
  popField(face);
  const bool is_hint = is_search && buffer[0] == '\0';
  const ImVec4 faint = ImGui::GetStyle().Colors[ImGuiCol_TextDisabled];
  keepField(face_wanted, size, x, y, pad_x, pad_y, is_hint ? &faint.x : ink,
            is_hint ? hint : buffer);
  return is_changed;
}

// Hold number that is typed into: which field, text it opened with, and what stands in it.
static ImGuiID number_typed = 0;
static bool is_number_fresh = false;
static double number_held = 0.0;
static char number_entered[64], number_text[64];

// Move number by one step on key up and down, as number field of page does.
//   Number that stands between two steps goes to next one.
static int stepNumber(ImGuiInputTextCallbackData* data) {
  const double step = *(const double*)data->UserData;
  const double steps = std::strtod(data->Buf, nullptr) / step;
  const double slack = 1e-6;  // Hold step that tenth of double misses by its last bit.
  const double value = step * (data->EventKey == ImGuiKey_UpArrow
    ? std::floor(steps + slack) + 1.0 : std::ceil(steps - slack) - 1.0);
  char text[64];
  std::snprintf(text, sizeof(text), "%.4g", value);
  data->DeleteChars(0, data->BufTextLen);
  data->InsertChars(0, text);
  data->SelectAll();
  return 0;
}

// Edit number in place, its box drawn by caller.
//   Drag along box moves number by `speed` for each pixel, once pointer has moved `pull` of them.
//     Click opens it for typing, where arrow keys move it by `step`. Page does both alike.
//   Bits of answer are typed 1, dragged 2, and left after change 4.
//   Shown to four figures. Number that reader leaves as it opened keeps each bit it held, since
//     what it shows is rounded.
int guiFieldNumber(const char* label, float x, float y, float width, float height,
                   int face_wanted, float size, float pad_x, float pad_y, float radius,
                   const float* ink, double* value, double step, double speed, float pull) {
  ImGuiContext& g = *ImGui::GetCurrentContext();
  const Face& face = faceOf(face_wanted);
  const ImGuiID id = ImGui::GetCurrentWindow()->GetID(label);
  char shown[64];
  std::snprintf(shown, sizeof(shown), "%.4g", *value);
  ImGui::SetCursorScreenPos(ImVec2(x, y));
  addStop(id, x, y, width, height, true, true);
  if (number_typed == id) {
    if (is_number_fresh) ImGui::SetKeyboardFocusHere();
    pushField(id, x, y, width, face, size, pad_x, pad_y, padTop(face, size, pad_y), ink);
    const bool is_edited = ImGui::InputTextEx(
      label, nullptr, number_text, sizeof(number_text), ImVec2(width, height),
      ImGuiInputTextFlags_CharsScientific | ImGuiInputTextFlags_AutoSelectAll |
        ImGuiInputTextFlags_CallbackHistory, stepNumber, &step);
    leaveQuietly();
    const bool is_active = ImGui::IsItemActive();
    if (is_active || is_number_fresh) ringFocus(x, y, width, height, radius, -1.0f);
    popField(face);
    keepField(face_wanted, size, x, y, pad_x, pad_y, ink, number_text);
    // Read text back only where it says another number than field opened with.
    char* end = nullptr;
    const double typed = std::strtod(number_text, &end);
    const bool is_other = end != number_text && std::strcmp(number_text, number_entered) != 0;
    int answer = 0;
    if (is_edited) {
      *value = is_other ? typed : number_held;
      answer |= 1;
    }
    if (is_active) is_number_fresh = false;
    else if (!is_number_fresh) {
      number_typed = 0;
      if (is_other) {
        *value = typed;
        answer |= 4;
      }
    }
    return answer;
  }

  const ImRect box(ImVec2(x, y), ImVec2(x + width, y + height));
  ImGui::ItemSize(box);
  if (!ImGui::ItemAdd(box, id, nullptr, ImGuiItemFlags_Inputable)) return 0;
  const bool is_reached = g.NavActivateId == id;
  bool is_over = false, is_held = false;
  const bool is_let_go = ImGui::ButtonBehavior(box, id, &is_over, &is_held, 0);
  if (is_over) ImGui::SetMouseCursor(ImGuiMouseCursor_TextInput);
  if (g.NavId == id && g.IO.NavVisible) ringFocus(x, y, width, height, radius, -1.0f);
  int answer = 0;
  static bool is_dragged = false;
  if (is_held && g.ActiveIdIsJustActivated) is_dragged = false;
  if (is_held && ImGui::IsMouseDragPastThreshold(0, pull)) {
    ImGui::SetMouseCursor(ImGuiMouseCursor_ResizeEW);
    is_dragged = true;
    if (g.IO.MouseDelta.x != 0.0f) {
      *value += (double)g.IO.MouseDelta.x * speed;
      std::snprintf(shown, sizeof(shown), "%.4g", *value);
      answer |= 2;
    }
  }
  if ((is_let_go && !is_dragged) || is_reached) {
    number_typed = id;
    is_number_fresh = true;
    number_held = *value;
    std::snprintf(number_entered, sizeof(number_entered), "%s", shown);
    std::snprintf(number_text, sizeof(number_text), "%s", shown);
  }
  const float ascent = IM_ROUND(face.ascent * size);
  guiLineWrite(face_wanted, size, 0.0f, false, x + 1.0f + pad_x, y + 1.0f + pad_y + ascent, ink,
               1.0f, shown, -1);
  return answer;
}

// Move choice of shut list by key, as browsers do; report which it moves to.
//   Letters pick next entry that begins with them, and those typed within one second join.
static int stepChoice(int key, int index, const char* const items[], int count) {
  const int page = 3;
  static char typed[32];
  static double typed_at = -1.0;
  const int moved = key == SDLK_UP || key == SDLK_LEFT ? index - 1
    : key == SDLK_DOWN || key == SDLK_RIGHT ? index + 1 : key == SDLK_PAGEUP ? index - page
    : key == SDLK_PAGEDOWN ? index + page : key == SDLK_HOME ? 0
    : key == SDLK_END ? count - 1 : -2;
  if (moved != -2) return ImClamp(moved, 0, count - 1);
  if (key <= ' ' || key >= 127) return index;
  if (ImGui::GetTime() - typed_at > 1.0) typed[0] = '\0';
  typed_at = ImGui::GetTime();
  const size_t length = std::strlen(typed);
  if (length + 1 >= sizeof(typed)) return index;
  typed[length] = (char)key;
  typed[length + 1] = '\0';
  for (int step = length == 0 ? 1 : 0; step < count; ++step) {
    const int item = (index + step) % count;
    if (ImStrnicmp(items[item], typed, length + 1) == 0) return item;
  }
  return index;
}

// Open list of choices under box that caller drew; report which was taken, -1 for none.
//   `is_wanted` opens it, as press of that box asks.
int guiChoose(const char* id, float x, float y, float width, bool is_wanted, int face_wanted,
              float size, const float* ink, const float* wash, int index,
              const char* const items[], int count) {
  const Face& face = faceOf(face_wanted);
  if (is_wanted) ImGui::OpenPopup(id);
  if (!ImGui::IsPopupOpen(id)) {
    const ImGuiContext& g = *ImGui::GetCurrentContext();
    if (key_sought == 0 || !g.NavCursorVisible || g.NavId != ImGui::GetID(id)) return -1;
    const int moved = stepChoice(key_sought, index, items, count);
    key_sought = 0;
    return moved;
  }
  const float height_row = IM_ROUND(size * 1.9f);
  const float height = ImMin(height_row * (float)count + 8.0f, 0.5f * ImGui::GetIO().DisplaySize.y);
  const float room_below = ImGui::GetIO().DisplaySize.y - y;
  ImGui::SetNextWindowPos(ImVec2(x, room_below < height ? y - height : y), ImGuiCond_Always);
  ImGui::SetNextWindowSize(ImVec2(width, height), ImGuiCond_Always);
  ImGui::PushStyleVar(ImGuiStyleVar_WindowPadding, ImVec2(4.0f, 4.0f));
  ImGui::PushStyleVar(ImGuiStyleVar_ItemSpacing, ImVec2(0.0f, 0.0f));
  ImGui::PushStyleVar(ImGuiStyleVar_ScrollbarSize, 5.0f);
  int taken = -1;
  if (ImGui::BeginPopup(id, ImGuiWindowFlags_NoMove)) {
    const float across = ImGui::GetContentRegionAvail().x;
    const float ascent = IM_ROUND(face.ascent * size);
    const float tall = ascent + IM_ROUND(face.descent * size);
    for (int item = 0; item < count; ++item) {
      const ImVec2 at = ImGui::GetCursorScreenPos();
      ImGui::PushID(item);
      const bool is_pressed = ImGui::InvisibleButton(
        "##item", ImVec2(across, height_row), ImGuiButtonFlags_EnableNav);
      if (item == index && ImGui::IsWindowAppearing()) {
        ImGui::SetScrollHereY();
        ImGui::SetItemDefaultFocus();
      }
      if (ImGui::IsItemHovered() || ImGui::IsItemFocused() || item == index)
        ImGui::GetWindowDrawList()->AddRectFilled(
          at, ImVec2(at.x + across, at.y + height_row), tint(wash, 1.0f), 5.0f);
      if (ImGui::IsItemVisible())
        guiLineWrite(face_wanted, size, 0.0f, false, at.x + 5.0f,
                     at.y + ImFloor(0.5f * (height_row - tall)) + ascent, ink, 1.0f, items[item],
                     -1);
      // Tab takes what is lit and moves on.
      if (is_pressed || (steps_sought != 0 && ImGui::IsItemFocused())) {
        taken = item;
        ImGui::CloseCurrentPopup();
      }
      ImGui::PopID();
    }
    ImGui::EndPopup();
  }
  ImGui::PopStyleVar(3);
  return taken;
}

// ---- Sheets ----

// Begin window that draws nothing of its own, at place and size that caller gives.
//   It takes pointer over its box unless `is_passing`, and stands above each sheet begun before it.
//   `sheet` is its rank in travel of keyboard, which is order of page's document.
bool guiSheetBegin(int sheet, float x, float y, float width, float height, float alpha,
                   bool is_passing) {
  sheet_laid = sheet;
  char name[16];
  std::snprintf(name, sizeof(name), "##sheet%d", sheet);
  // Reach to whole pixels around box: Dear ImGui drops part of one, and so would cut its border.
  const ImVec2 from(ImFloor(x), ImFloor(y));
  ImGui::SetNextWindowPos(from, ImGuiCond_Always);
  ImGui::SetNextWindowSize(
    ImVec2(ImCeil(x + width) - from.x, ImCeil(y + height) - from.y), ImGuiCond_Always);
  ImGui::PushStyleVar(ImGuiStyleVar_WindowPadding, ImVec2(0.0f, 0.0f));
  ImGui::PushStyleVar(ImGuiStyleVar_WindowBorderSize, 0.0f);
  ImGui::PushStyleVar(ImGuiStyleVar_WindowMinSize, ImVec2(1.0f, 1.0f));
  ImGui::PushStyleVar(ImGuiStyleVar_Alpha, alpha);
  const bool is_shown = ImGui::Begin(
    name, nullptr,
    ImGuiWindowFlags_NoDecoration | ImGuiWindowFlags_NoBackground | ImGuiWindowFlags_NoMove |
      ImGuiWindowFlags_NoSavedSettings | ImGuiWindowFlags_NoScrollWithMouse |
      ImGuiWindowFlags_NoFocusOnAppearing | ImGuiWindowFlags_NoBringToFrontOnFocus |
      (is_passing ? ImGuiWindowFlags_NoInputs : 0));
  if (!ImGui::IsPopupOpen("", ImGuiPopupFlags_AnyPopup))
    ImGui::BringWindowToDisplayFront(ImGui::GetCurrentWindow());
  return is_shown;
}

void guiSheetEnd() {
  ImGui::End();
  ImGui::PopStyleVar(4);
}

// Begin part of sheet that scrolls, and clips what it holds; report how far it is scrolled.
//   Each edge goes to nearest whole pixel, as browsers cut; Dear ImGui drops fraction of size.
float guiScrollBegin(const char* name, float x, float y, float width, float height) {
  const ImVec2 from(ImFloor(x + 0.5f), ImFloor(y + 0.5f));
  const float right = ImFloor(x + width + 0.5f);
  const float foot = ImFloor(y + height + 0.5f);
  ImGui::SetCursorScreenPos(from);
  ImGui::BeginChild(name, ImVec2(right - from.x, foot - from.y), ImGuiChildFlags_None,
                    ImGuiWindowFlags_NoBackground | ImGuiWindowFlags_NoScrollbar);
  ImGui::GetWindowDrawList()->ChannelsSplit(2);
  return ImGui::GetScrollY();
}

// End it, `height` tall inside, and draw thumb that says where it stands.
//   Thumb is dragged where it is held, and stands beside rows, over no control.
//   `bar` takes box of thumb, as left, top, width and height; all zero where nothing scrolls.
void guiScrollEnd(float height, const float* rgba, float* bar) {
  ImGuiWindow* window = ImGui::GetCurrentWindow();
  window->DrawList->ChannelsMerge();
  ImGui::SetCursorPos(ImVec2(0.0f, 0.0f));
  ImGui::Dummy(ImVec2(1.0f, height));
  const float shown = window->Size.y;
  bar[0] = bar[1] = bar[2] = bar[3] = 0.0f;
  if (height > shown + 0.5f) {
    const float length = ImMax(24.0f, shown * shown / height);
    const float room = shown - length;
    const float span = height - shown;
    const float x = window->Pos.x + window->Size.x - 4.0f;  // Beside pills of drawer.
    const float top = window->Pos.y + room * ImClamp(ImGui::GetScrollY() / span, 0.0f, 1.0f);
    ImGui::SetCursorScreenPos(ImVec2(x - 4.0f, top));
    ImGui::InvisibleButton("##thumb", ImVec2(8.0f, length));
    if (ImGui::IsItemActive() && room > 0.0f)
      ImGui::SetScrollY(ImGui::GetScrollY() + ImGui::GetIO().MouseDelta.y * span / room);
    bar[0] = x, bar[1] = top, bar[2] = 4.0f, bar[3] = length;
    window->DrawList->AddRectFilled(ImVec2(x, top), ImVec2(x + 4.0f, top + length),
                                    tint(rgba, 1.0f), 2.0f);
  }
  ImGui::EndChild();
}

// Draw over rows, for heading that they pass under, until `guiPinEnd`.
void guiPinBegin() { ImGui::GetWindowDrawList()->ChannelsSetCurrent(1); }
void guiPinEnd() { ImGui::GetWindowDrawList()->ChannelsSetCurrent(0); }

// Scroll part being laid out so that content at `top` stands at its upper edge, next frame.
void guiScrollSet(float top) { ImGui::SetScrollY(top); }

} // extern "C"
