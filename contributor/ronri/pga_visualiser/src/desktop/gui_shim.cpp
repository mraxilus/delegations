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

// Read outlines of letters, which `ink.nim` inks as browsers do.
//   Dear ImGui's own copy of this library stands in `imgui_draw.cpp`, where nothing can call it.
#define STBRP_STATIC
#define STB_RECT_PACK_IMPLEMENTATION
#include "imstb_rectpack.h"
#define STBTT_STATIC
#define STB_TRUETYPE_IMPLEMENTATION
#include "imstb_truetype.h"

#include <algorithm>
#include <cctype>
#include <cfloat>
#include <climits>
#include <cmath>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <initializer_list>

// ---- Pixels of screen ----
//   `gui.nim` hands rules of `look.nim` over, by which window is laid out too.

// Move length or place to nearest whole pixel of screen.
extern "C" float onPixel(float length);
static ImVec2 onPixels(ImVec2 place) { return ImVec2(onPixel(place.x), onPixel(place.y)); }

// Give width of border in layout, cut down to whole pixels of screen.
extern "C" float bordered(float width);

// Cut distance of ring from its box towards zero, in whole pixels of screen, as browsers do.
static float outlined(float offset) {
  const float density = ImGui::GetCurrentContext()->CurrentPixelDensity;
  return (float)(int)(offset * density) / density;
}

// Hold foot of heading, or of search, that stays while rows pass under it.
//   Pointer over that meets none of them. Dear ImGui says that it is over such row even so, since
//     its test of hover asks box of item alone.
static float foot_pinned = -FLT_MAX;
extern "C" void guiPinFoot(float y) { foot_pinned = y; }

// Tell whether point meets box with round corners, as browsers have it.
//   They ask whether pixel of screen that holds point touches box, and pixel that edge cuts does.
//   Corners stand on whole pixels, and radius is at most half of shorter side.
static bool isMet(ImVec2 at, float x, float y, float width, float height, float radius) {
  const float density = ImGui::GetCurrentContext()->CurrentPixelDensity, pixel = 1.0f / density;
  const float left = ImFloor(at.x * density) * pixel, top = ImFloor(at.y * density) * pixel;
  if (left >= x + width || left + pixel <= x || top >= y + height || top + pixel <= y) return false;
  if (top < foot_pinned) return false;
  const ImVec2 from = onPixels(ImVec2(x, y)), until = onPixels(ImVec2(x + width, y + height));
  const float round = ImMin(radius, 0.5f * ImMin(until.x - from.x, until.y - from.y));
  const float across = ImMax(from.x + round - left - pixel, left - (until.x - round));
  const float down = ImMax(from.y + round - top - pixel, top - (until.y - round));
  return across <= 0.0f || down <= 0.0f || across * across + down * down <= round * round;
}

// Give Dear ImGui pointer as control meets it, until scope ends: inside its box, or nowhere.
//   Field that is held, by its `id`, keeps pointer as it is: drag goes on wherever that is.
struct Met {
  ImVec2 held;
  Met(ImGuiID id, float x, float y, float width, float height, float radius)
      : held(ImGui::GetIO().MousePos) {
    if (id != 0 && ImGui::GetActiveID() == id && ImGui::IsMouseDown(0) &&
        !ImGui::IsMouseClicked(0)) return;
    const float hair = 1.0f / 64.0f;
    ImGui::GetIO().MousePos = isMet(held, x, y, width, height, radius)
      ? ImVec2(ImClamp(held.x, x, x + width - hair), ImClamp(held.y, y, y + height - hair))
      : ImVec2(-FLT_MAX, -FLT_MAX);
  }
  ~Met() { ImGui::GetIO().MousePos = held; }
};

// Cut size of letters to 1/100 pixel of screen, and then to 1/64.
//   One line has three sizes: letters and their advances take second one, kerning takes first,
//     and room after each letter comes from size that style sheet gives.
extern "C" float sizeCut(float size);
extern "C" float sizeDrawn(float size);

// Measure letters of role in whole pixels of screen: over baseline, and from top to foot.
extern "C" float ascentOf(int face, float size);
extern "C" float heightOf(int face, float size);

// ---- Font Faces ----

// Hold sizes that page's own numbers are turned into Dear ImGui's by.
//   Style sheet gives size of em square; Dear ImGui takes height from ascender to descender.
struct Face {
  ImFont* font;   // Null where its file was missing, and role then takes interface font face.
  float reach;    // Height of font face as share of its em square.
  float units;    // Units of font face in its em square, which advance of each letter counts in.
  float kerning[95][95];  // Move second letter by this share of em square, by pair of ASCII ones.
  bool is_joining;  // Tell whether it draws `fi` and its like as one letter, as browsers ask.
  float rises[4], falls[4];  // Reach of each file over baseline and under it, as shares of its em.
};
// Hold font face of each role, in order of `look.Face`.
static Face faces[4] = {};
// Remember whether each requested font face was accepted.
//   Dear ImGui reports that only at moment of loading, and caller says it once, at startup.
static bool is_font_loaded = false;

// Turn size of em square into size that Dear ImGui draws font face at.
static float pixelsOf(const Face& face, float size) { return size * face.reach; }

// Read letters as Dear ImGui bakes them, for how far each moves line on and which file draws it.
static ImFontBaked* bakedOf(const Face& face, float size) {
  return face.font->GetFontBaked(pixelsOf(face, size));
}

static const Face& faceOf(int face) { return faces[face >= 0 && face < 4 ? face : 0]; }

// Read reach of font face above and below baseline, as shares of its em square, and its units.
static bool measureFace(const char* path, float* ascent, float* descent, float* units_em) {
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
  *units_em = units;
  IM_FREE(data);
  return head != 0 && hhea != 0;
}

// Fill moves of every pair of letters, in `kerning.nim`, from table that states them.
extern "C" void readKerning(const unsigned char* table, int length, float units,
                            const int glyphs[95], float kerning[95][95]);

// Read how far each pair of printed ASCII letters moves together, and whether `fi` is joined.
//   Font face of one width for each letter joins none: `i` there is as wide as `m`.
//   Once for each role as it loads, since font face searches its own table for each pair.
static void readPairs(const char* path, Face* face) {
  size_t size = 0;
  unsigned char* data = (unsigned char*)ImFileLoadToMemory(path, "rb", &size);
  if (data == nullptr) return;
  stbtt_fontinfo info;
  if (stbtt_InitFont(&info, data, stbtt_GetFontOffsetForIndex(data, 0))) {
    const float units = 1.0f / stbtt_ScaleForMappingEmToPixels(&info, 1.0f);
    int glyphs[95];
    for (int i = 0; i < 95; ++i) glyphs[i] = stbtt_FindGlyphIndex(&info, 32 + i);
    if (info.gpos != 0)
      readKerning(data + info.gpos, (int)size - info.gpos, units, glyphs, face->kerning);
    int advance_i = 0, advance_m = 0;
    stbtt_GetGlyphHMetrics(&info, glyphs['i' - 32], &advance_i, nullptr);
    stbtt_GetGlyphHMetrics(&info, glyphs['m' - 32], &advance_m, nullptr);
    face->is_joining = advance_i != advance_m && stbtt_FindGlyphIndex(&info, 0xfb01) != 0;
  }
  IM_FREE(data);
}

// Read rules of `alternates.nim` for role, and swap glyphs of line for forms that suit neighbours.
//   Text of field keeps its letters apart, as browser has it.
extern "C" void readAlternates(int face, const unsigned char* table, int length);
extern "C" void shapeLine(int face, unsigned short* glyphs, int count, bool is_joining);

// Find table of font face by its tag; zero length where font face has none.
static const unsigned char* findTable(const unsigned char* data, size_t size, const char* tag,
                                      int* length) {
  *length = 0;
  for (int i = 0; i < (data[4] << 8 | data[5]); ++i) {
    const unsigned char* entry = data + 12 + 16 * i;
    if (std::memcmp(entry, tag, 4) != 0) continue;
    const size_t at = (size_t)entry[8] << 24 | entry[9] << 16 | entry[10] << 8 | entry[11];
    *length = (int)(size - at);
    return data + at;
  }
  return data;
}

// Load one role: its own font face, then font faces that draw what it lacks.
//   Order after first is order that every stack of page's style sheet names them in: interface,
//     mathematics, symbols.
//   Each merged font face is scaled so its em square is as large as first one's, as browser has
//     it. Dear ImGui alone would match their heights, and draw operators smaller.
static void loadFace(Face* face, const char* path, const char* const fallbacks[], int count) {
  *face = Face{nullptr, 1.362f, 1000.0f, {}, false, {}, {}};
  if (path == nullptr || path[0] == '\0') return;
  float ascent = 0.0f, descent = 0.0f;
  if (!measureFace(path, &ascent, &descent, &face->units)) return;
  face->reach = ascent + descent;
  face->rises[0] = ascent, face->falls[0] = descent;
  readPairs(path, face);
  const float size = 16.0f;
  ImFontAtlas* atlas = ImGui::GetIO().Fonts;
  face->font = atlas->AddFontFromFileTTF(path, pixelsOf(*face, size));
  if (face->font == nullptr) is_font_loaded = false;
  else {
    const ImFontConfig* own = face->font->Sources[0];
    int length = 0;
    const unsigned char* table =
      findTable((const unsigned char*)own->FontData, own->FontDataSize, "GSUB", &length);
    if (length > 0) readAlternates((int)(face - faces), table, length);
  }
  for (int i = 0; i < count; ++i) {
    float units = 0.0f;
    if (fallbacks[i] == nullptr || fallbacks[i][0] == '\0') continue;
    ImFontConfig merge;
    merge.MergeMode = true;
    // Leave shapes and symbols to font face of symbols, as ranges of page's style sheet do.
    static const ImWchar SHAPES[] = {0x2500, 0x27bf, 0};
    merge.GlyphExcludeRanges = i == count - 1 ? nullptr : SHAPES;
    if (!measureFace(fallbacks[i], &ascent, &descent, &units) || face->font == nullptr ||
        atlas->AddFontFromFileTTF(fallbacks[i], size * (ascent + descent), &merge) == nullptr) {
      is_font_loaded = false;
      continue;
    }
    const int source = face->font->Sources.Size - 1;
    if (source < IM_COUNTOF(face->rises))
      face->rises[source] = ascent, face->falls[source] = descent;
  }
}

// Walk letters of one line, in capitals where asked, and hand each to `take` with its place.
//   `spacing` is room after each letter, in pixels of layout.
//   Returns width that line takes, room after each letter included, as browsers count it.
//   Capitals reach letters of ASCII alone; no word of this program holds other ones.
//   Run of spaces counts as one, as browsers draw it, but in text that person types.
template <typename Take>
static float walkLetters(const Face& face, float size, float spacing, bool is_upper, bool is_typed,
                         const char* text, const char* end, Take take) {
  if (face.font == nullptr) return 0.0f;
  const float drawn = sizeDrawn(size), cut = sizeCut(size);
  ImFontBaked* baked = bakedOf(face, drawn);
  const float scale = pixelsOf(face, drawn) / baked->Size;
  // Count advances as FreeType does, in pixels of screen: size of one unit is rounded, and every
  //   font face shipped has same units. So widths that browser rounds up go up here too.
  const double density = ImGui::GetCurrentContext()->CurrentPixelDensity;
  const double unit =
    std::floor(drawn * density * 64.0 * 65536.0 / face.units + 0.5) / (64.0 * 65536.0);
  double along = 0.0;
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
    if (is_pair) along += face.kerning[before - 32][letter - 32] * cut;
    before = letter;
    take(glyph, (float)along, scale, baked);
    const double units = std::floor(glyph->AdvanceX * scale / drawn * face.units + 0.5);
    along += std::floor(units * unit * 65536.0 + 0.5) / (65536.0 * density) + spacing;
  }
  return (float)along;
}

// ---- Letters ----

// Ink one letter, in `ink_letters.nim`, by rules that browsers ink page's by.
//   `manner` is letter itself 0, halo that reaches `reach` around it 1, or shadow half as soft 2.
extern "C" void inkLetter(const stbtt_vertex* steps, int count, float scale, int quarter,
                          bool is_turned, int level, int manner, float reach, int left, int top,
                          int width, int height, unsigned char* pixels);
extern "C" int levelInk(float red, float green, float blue);
extern "C" int sideAreaMax();
// Ink box, its border or its shadow, and line or what it encloses, in `ink_shapes.nim`, likewise.
extern "C" void inkBox(float left, float top, float right, float foot, float radius,
                       float thickness, float sigma, int width, int height, unsigned char* pixels);
extern "C" void inkLine(const float* points, int count, float scale, bool is_closed,
                        float thickness, float miter, int left, int top, int width, int height,
                        unsigned char* pixels);

// Say how letters of line are inked: their table of contrast, and what is drawn of each.
struct Manner { int level; int kind; float reach; };

// Hold one letter inked: where it stands in atlas, and from its origin on line.
struct Letter {
  ImU64 key;  // Zero where slot is free.
  ImFontAtlasRectId rect;  // Negative where letter draws nothing, or is larger than any inked.
  short left, top, width, height;
};
// Keep every letter inked, by hash of what tells it from others.
//   Fixed table: once three quarters full it is emptied, and frame inks what it shows again.
const int LETTERS_MAX = 8192;
static Letter letters[LETTERS_MAX] = {};
static int letters_held = 0;

static void forgetLetters() {
  for (Letter& letter : letters) {
    if (letter.key != 0 && letter.rect >= 0) ImGui::GetIO().Fonts->RemoveCustomRect(letter.rect);
    letter.key = 0;
  }
  letters_held = 0;
}

// Open file that draws glyph, once for each role and each file merged into it; null where it has
//   no outlines.
static const stbtt_fontinfo* outlinesOf(int face_wanted, int source) {
  struct Opened { bool is_asked, is_open; stbtt_fontinfo info; };
  static Opened opened[4][16] = {};
  Opened& file = opened[face_wanted][source];
  if (!file.is_asked) {
    const unsigned char* data =
      (const unsigned char*)faces[face_wanted].font->Sources[source]->FontData;
    file.is_open =
      data != nullptr && stbtt_InitFont(&file.info, data, stbtt_GetFontOffsetForIndex(data, 0));
    file.is_asked = true;
  }
  return file.is_open ? &file.info : nullptr;
}

// Put what `ink` writes into atlas, as large as letter says: coverage, or colour of each pixel.
template <typename Ink>
static void keepInked(Letter* letter, Ink ink, bool is_coloured = false) {
  static ImVector<unsigned char> inked;  // Grows to largest letter, once.
  letter->rect = -1;
  if (letter->width > sideAreaMax() || letter->height > sideAreaMax()) return;
  const ImTextureFormat format = is_coloured ? ImTextureFormat_RGBA32 : ImTextureFormat_Alpha8;
  const int bytes = is_coloured ? 4 : 1;
  inked.resize(letter->width * letter->height * bytes);
  ink(inked.Data);
  ImFontAtlas* atlas = ImGui::GetIO().Fonts;
  ImFontAtlasRect rect;
  letter->rect = atlas->AddCustomRect(letter->width, letter->height, &rect);
  if (letter->rect < 0) return;
  ImTextureData* texture = atlas->TexData;
  ImFontAtlasTextureBlockConvert(
    inked.Data, format, letter->width * bytes,
    (unsigned char*)texture->GetPixelsAt(rect.x, rect.y), texture->Format, texture->GetPitch(),
    letter->width, letter->height);
}

// Find what key names among all inked, or slot that is free for it.
static Letter& slotOf(ImU64 key) {
  if (4 * letters_held > 3 * LETTERS_MAX) forgetLetters();
  int slot = (int)((key * 0x9e3779b97f4a7c15ull) >> 40) % LETTERS_MAX;
  while (letters[slot].key != 0 && letters[slot].key != key) slot = (slot + 1) % LETTERS_MAX;
  return letters[slot];
}

// Draw letter into atlas, `pixels` tall in em square, and note where it stands.
static void inkInto(Letter* letter, const stbtt_fontinfo* outlines, int index, float pixels,
                    int quarter, const Manner& manner, bool is_turned) {
  letter->rect = -1;
  const stbtt_fontinfo& info = *outlines;
  const float scale = stbtt_ScaleForMappingEmToPixels(&info, pixels);
  stbtt_vertex* steps = nullptr;
  const int count = stbtt_GetGlyphShape(&info, index, &steps);
  int left = 0, low = 0, right = 0, high = 0;
  if (count > 0) stbtt_GetGlyphBox(&info, index, &left, &low, &right, &high);
  // Leave pixel around it, for quarter that it moves by and points that are rounded.
  const float from_x = is_turned ? low : left, until_x = is_turned ? high : right;
  const float from_y = is_turned ? left : -high, until_y = is_turned ? right : -low;
  //   Halo and shadow go beyond it, shadow as far as three times its softness.
  const float beyond = 1.0f + ImCeil(manner.reach * (manner.kind == 2 ? 3.0f : 1.0f));
  letter->left = (short)(ImFloor(from_x * scale) - beyond);
  letter->top = (short)(ImFloor(from_y * scale) - beyond);
  letter->width = (short)(ImCeil(until_x * scale) + beyond + 1.0f) - letter->left;
  letter->height = (short)(ImCeil(until_y * scale) + beyond + 1.0f) - letter->top;
  if (count > 0) keepInked(letter, [&](unsigned char* pixels_inked) {
    inkLetter(steps, count, scale, quarter, is_turned, manner.level, manner.kind, manner.reach,
              letter->left, letter->top, letter->width, letter->height, pixels_inked);
  });
  stbtt_FreeShape(&info, steps);
}

// Find letter in what is kept, or ink it.
static const Letter& letterInked(int face_wanted, int source, const stbtt_fontinfo* outlines,
                                 int index, float pixels, int quarter, const Manner& manner,
                                 bool is_turned) {
  ImU64 key = 1;  // Never zero, which marks free slot.
  key = (key << 2) | (ImU64)face_wanted;
  key = (key << 4) | (ImU64)source;
  key = (key << 16) | (ImU64)index;
  key = (key << 16) | ((ImU64)(pixels * 64.0f + 0.5f) & 0xffff);
  key = (key << 6) | (ImU64)(quarter << 4 | manner.level << 1 | (is_turned ? 1 : 0));
  key = (key << 2) | (ImU64)manner.kind;
  key = (key << 8) | ((ImU64)(manner.reach * 16.0f + 0.5f) & 0xff);
  Letter& letter = slotOf(key);
  if (letter.key == 0) {
    letter.key = key;
    ++letters_held;
    inkInto(&letter, outlines, index, pixels, quarter, manner, is_turned);
  }
  return letter;
}

// Draw letter whose origin stands at place, on whole pixels, as browsers do; report whether it did.
//   Place along line goes to quarter of pixel, and place across it to whole one.
//   `index` names letter in file of outlines, since form that suits neighbours has no codepoint.
//   `drawn` is size as `sizeDrawn` cuts it, which line works out once for all its letters, and so
//     is place across line, already whole pixels.
static bool drawLetter(ImDrawList* list, int face_wanted, int source, int index, float drawn,
                       float x, float y, Manner manner, ImU32 colour, bool is_turned) {
  const stbtt_fontinfo* outlines = outlinesOf(face_wanted, source);
  if (outlines == nullptr) return false;
  const float density = ImGui::GetCurrentContext()->CurrentPixelDensity;
  // Place that stands on edge of quarter goes up, though sum of thirds falls just short of it.
  const float along = (is_turned ? y : x) * density + 0.125f + 1.0f / 16384.0f;
  const float whole = ImFloor(along);
  const float across = (is_turned ? x : y) * density;
  manner.reach *= density;
  const int quarter = (int)(4.0f * (along - whole));
  const Letter& letter =
    letterInked(face_wanted, source, outlines, index, drawn * density, quarter, manner, is_turned);
  if (letter.rect < 0) return letter.width <= sideAreaMax() && letter.height <= sideAreaMax();
  ImFontAtlasRect rect;
  if (!ImGui::GetIO().Fonts->GetCustomRect(letter.rect, &rect)) return false;
  const ImVec2 from(((is_turned ? across : whole) + letter.left) / density,
                    ((is_turned ? whole : across) + letter.top) / density);
  list->PrimReserve(6, 4);
  list->PrimRectUV(from, ImVec2(from.x + letter.width / density, from.y + letter.height / density),
                   rect.uv0, rect.uv1, colour);
  return true;
}

const int SIDE_PIECE = 48;  // Side of piece that shape is inked in, in pixels.

// Hold pieces that shape is inked in: first pixel of each side, one past last, and list's scale.
struct Pieces { int left, top, right, foot; float density; };

// Cut box around shape, in places of window, to what list shows of it.
static Pieces piecesOf(ImDrawList* list, float left, float top, float right, float foot) {
  const float density = ImGui::GetCurrentContext()->CurrentPixelDensity;
  const ImVec2 from = list->GetClipRectMin(), until = list->GetClipRectMax();
  return {(int)ImFloor(ImMax(left, from.x) * density) - 1,
          (int)ImFloor(ImMax(top, from.y) * density) - 1,
          (int)ImCeil(ImMin(right, until.x) * density) + 1,
          (int)ImCeil(ImMin(foot, until.y) * density) + 1, density};
}

// Draw piece of shape that moves by part of pixel, inked anew each frame.
//   Run of pixels alike is one box, so cost is linear in pixels of piece.
//   `ink` takes first pixel of piece, its width and height, and its pixels.
template <typename Ink>
static void drawPiece(ImDrawList* list, const Pieces& pieces, int x, int y, const float* rgba,
                      float alpha, Ink ink) {
  static unsigned char inked[SIDE_PIECE * SIDE_PIECE];
  const int width = ImMin(SIDE_PIECE, pieces.right - x);
  const int height = ImMin(SIDE_PIECE, pieces.foot - y);
  if (width <= 0 || height <= 0) return;
  ink(x, y, width, height, inked);
  const float weight = rgba[3] * alpha * ImGui::GetStyle().Alpha / 255.0f;
  for (int row = 0; row < height; ++row)
    for (int column = 0; column < width;) {
      const unsigned char share = inked[row * width + column];
      int next = column + 1;
      while (next < width && inked[row * width + next] == share) ++next;
      if (share > 0)
        list->AddRectFilled(
          ImVec2((x + column) / pieces.density, (y + row) / pieces.density),
          ImVec2((x + next) / pieces.density, (y + row + 1) / pieces.density),
          ImGui::ColorConvertFloat4ToU32(ImVec4(rgba[0], rgba[1], rgba[2], weight * share)));
      column = next;
    }
}

// Tell system where text is typed in units that SDL counts in, not in pixels of layout.
//   List of input method, as for Chinese, then stands beside caret.
static float units_pixel = 1.0f;  // Units of SDL in each pixel of layout, read each frame.
static void (*tellTyping)(ImGuiContext*, ImGuiViewport*, ImGuiPlatformImeData*) = nullptr;
static void carryTyping(ImGuiContext* context, ImGuiViewport* viewport,
                        ImGuiPlatformImeData* data) {
  ImGuiPlatformImeData carried = *data;
  carried.InputPos = ImVec2(data->InputPos.x * units_pixel, data->InputPos.y * units_pixel);
  carried.InputLineHeight = data->InputLineHeight * units_pixel;
  tellTyping(context, viewport, &carried);
}

// Read clipboard with its lines joined, as field of one line takes them in browser.
//   Every field here has one line. Backend owns text, and reads it anew for each paste.
extern "C" void typedJoin(char* text);
static const char* (*readClipboard)(ImGuiContext*) = nullptr;  // Reader of backend itself.
static const char* readJoined(ImGuiContext* context) {
  const char* text = readClipboard(context);
  if (text != nullptr) typedJoin(const_cast<char*>(text));
  return text;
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
  // Take second press for one of pair as Chromium does on Linux and Windows.
  //   It allows half second, and 2 pixels each way; circle holds same whole pixels.
  ImGui::GetIO().MouseDoubleClickTime = 0.5f;
  ImGui::GetIO().MouseSingleClickDelay = 0.6f;  // Dear ImGui wants longer one; nothing reads it.
  ImGui::GetIO().MouseDoubleClickMaxDist = 2.9f;
  // Keep panel layout in memory only, so running visualiser leaves no file behind.
  ImGui::GetIO().IniFilename = nullptr;
  if (!ImGui_ImplSDL3_InitForOpenGL(window, context)) return false;
  tellTyping = ImGui::GetPlatformIO().Platform_SetImeDataFn;
  ImGui::GetPlatformIO().Platform_SetImeDataFn = carryTyping;
  readClipboard = ImGui::GetPlatformIO().Platform_GetClipboardTextFn;
  ImGui::GetPlatformIO().Platform_GetClipboardTextFn = readJoined;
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
    for (Face& face : faces) face = Face{carried, 1.362f, 1000.0f, {}, false};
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

static bool keepStroke(const SDL_Event* event);
static bool keepTurn(const SDL_Event* event);
// Keep alt itself from Dear ImGui, which takes keyboard from its control to look for bar of menus.
//   Key that is pressed with it still says so, and its own lift says that it is held no longer.
static bool keepAlt(const SDL_Event* event) {
  if ((event->type != SDL_EVENT_KEY_DOWN && event->type != SDL_EVENT_KEY_UP) ||
      (event->key.key != SDLK_LALT && event->key.key != SDLK_RALT))
    return false;
  if ((event->key.mod & SDL_KMOD_ALT) == 0) ImGui::GetIO().AddKeyEvent(ImGuiMod_Alt, false);
  return true;
}
bool guiProcessEvent(const SDL_Event* event) {
  return keepAlt(event) || keepStroke(event) || keepTurn(event) ||
    ImGui_ImplSDL3_ProcessEvent(event);
}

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
bool guiIsFieldTyped() { return ImGui::GetIO().WantTextInput && !guiIsPopupOpen(); }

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
int guiLayerDrawn() { return layer_drawn; }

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

// Name shape of pointer, as style sheets do; answer lasts, since each is written out here.
const char* guiPointerShape() {
  switch (ImGui::GetMouseCursor()) {
    case ImGuiMouseCursor_Hand: return "pointer";
    case ImGuiMouseCursor_TextInput: return "text";
    case ImGuiMouseCursor_ResizeEW: return "ew-resize";
    default: return "default";
  }
}

// Open line of log for what stands in this box; report whether any of it shows.
static bool keepBox(const char* kind, float x, float y, float width, float height) {
  if (!is_look_kept || is_look_paused) return false;
  const ImDrawList* list = listDrawn();
  const ImVec2 from = list->GetClipRectMin(), until = list->GetClipRectMax();
  if (x + width <= from.x || x >= until.x || y + height <= from.y || y >= until.y) return false;
  look_kept.appendf("%s\t%.1f\t%.1f\t%.1f\t%.1f\t", kind, x, y, width, height);
  return true;
}

bool guiIsLookKept() { return is_look_kept; }

// Keep what screen reader is told of control in this box, as browser tells it of page's.
void guiSay(float x, float y, float width, float height, const char* role, const char* name,
            const char* value, const char* states, const char* told) {
  if (!keepBox("said", x, y, width, height)) return;
  look_kept.appendf("%s\t%s\t%s\t%s\t%s\n", role, name, value, states, told);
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
//   Width goes up to 1/64 of pixel, as browsers keep each length of page. So what stands after
//     text stands where page has it.
//   `is_start` takes it down instead, for marks that start after those bytes: browser takes start
//     of marks down and their end up (`FromFloatEncompassRound`, `layout_unit.h`).
float guiLineWidth(int face, float size, float spacing, bool is_upper, const char* text,
                   int count, bool is_start = false) {
  const float width = walkLetters(faceOf(face), size, spacing, is_upper, false, text,
                                  endOf(text, count),
                                  [](const ImFontGlyph*, float, float, ImFontBaked*) {});
  const float units = 64.0f * ImGui::GetCurrentContext()->CurrentPixelDensity;
  return (is_start ? ImFloor(width * units) : ImCeil(width * units)) / units;
}

// Draw letters of one line from `x`, standing on `baseline`; return width that they take.
//   Each letter is placed on its own, since Dear ImGui adds no room between letters and moves
//     whole line to whole pixel.
static float drawLine(ImDrawList* list, int face_wanted, float size, float spacing, bool is_upper,
                      bool is_typed, float x, float baseline, const float* rgba, float alpha,
                      const char* text, const char* end, int kind = 0, float reach = 0.0f) {
  const Face& face = faceOf(face_wanted);
  const ImU32 colour = tint(rgba, alpha);
  const Manner manner = {levelInk(rgba[0], rgba[1], rgba[2]), kind, reach};
  // Set letters in line, each by its place in file that draws it.
  //   Glyph is copied: Dear ImGui moves its own as line loads more of them.
  struct Set { ImFontGlyph glyph; ImFontBaked* baked; float along, scale; };
  static ImVector<Set> line;  // Grows to longest line, once.
  static ImVector<unsigned short> indices;
  line.resize(0), indices.resize(0);
  const float width = walkLetters(
    face, size, spacing, is_upper, is_typed, text, end,
    [&](const ImFontGlyph* glyph, float along, float scale, ImFontBaked* baked) {
      const stbtt_fontinfo* outlines = outlinesOf(face_wanted, glyph->SourceIdx);
      line.push_back({*glyph, baked, along, scale});
      indices.push_back((unsigned short)(outlines == nullptr
        ? 0 : stbtt_FindGlyphIndex(outlines, (int)glyph->Codepoint)));
    });

  // Swap letters for forms that suit neighbours, within each run that role's own file draws.
  for (int first = 0; first < line.Size;) {
    int last = first;
    while (last < line.Size && line[last].glyph.SourceIdx == 0) ++last;
    if (last > first) shapeLine(face_wanted, indices.Data + first, last - first, !is_typed);
    first = last + 1;
  }

  // Draw each; letter that no file outlines is Dear ImGui's own.
  const float drawn = sizeDrawn(size), foot = onPixel(baseline);
  for (int i = 0; i < line.Size; ++i) {
    const auto& [glyph, baked, along, scale] = line[i];
    if (!glyph.Visible || drawLetter(list, face_wanted, glyph.SourceIdx, indices[i], drawn,
                                     x + along, foot, manner, colour, false)) continue;
    const float top = foot - IM_ROUND(baked->Ascent) * scale;
    const ImVec2 from(x + along + glyph.X0 * scale, top + glyph.Y0 * scale);
    const ImVec2 until(x + along + glyph.X1 * scale, top + glyph.Y1 * scale);
    list->PrimReserve(6, 4);
    list->PrimRectUV(from, until, ImVec2(glyph.U0, glyph.V0), ImVec2(glyph.U1, glyph.V1),
                     glyph.Colored ? (colour | ~IM_COL32_A_MASK) : colour);
  }
  return width;
}

// Log letters of one line without blanks that nobody sees, as page's log has them.
//   Field shows blanks inside its text, each of them, so its log keeps those (`is_field`).
static void keepLetters(const char* text, const char* end, bool is_upper, bool is_field) {
  while (text < end && *text == ' ') ++text;
  while (text < end && end[-1] == ' ') --end;
  for (const char* at = text; at < end; ++at) {
    if (!is_field && *at == ' ' && at[-1] == ' ') continue;
    look_kept.appendf("%c", is_upper && *at >= 'a' && *at <= 'z' ? *at - 32 : *at);
  }
  look_kept.append("\n");
}

// Write one line from `x`, its letters standing on `baseline`.
void guiLineWrite(int face_wanted, float size, float spacing, bool is_upper, float x,
                  float baseline, const float* rgba, float alpha, const char* text, int count) {
  const Face& face = faceOf(face_wanted);
  const char* end = endOf(text, count);
  if (face.font == nullptr || end == text) return;
  ImDrawList* list = listDrawn();
  const float width = drawLine(list, face_wanted, size, spacing, is_upper, false, x, baseline,
                               rgba, alpha, text, end);
  const float ascent = ascentOf(face_wanted, size);
  const float height = heightOf(face_wanted, size);
  if (!keepBox("text", x, baseline - ascent, width, height)) return;
  look_kept.appendf("%d\t%.1f\t", face_wanted, size);
  keepColour(rgba, alpha);
  look_kept.append("\t");
  keepLetters(text, end, is_upper, false);
}

// Write what stands around letters of line, under them: halo that reaches so far, or soft shadow.
//   Log leaves both out, since page states them as style of text itself.
void guiLineAround(int face, float size, float spacing, bool is_upper, float x, float baseline,
                   const float* rgba, const char* text, float reach, bool is_soft) {
  drawLine(listDrawn(), face, size, spacing, is_upper, false, x, baseline, rgba, 1.0f, text,
           endOf(text, -1), is_soft ? 2 : 1, reach);
}

// Tell whether line can end before this byte though no space stands there: after hyphen in word.
//   Hyphen that opens word stays with it, as minus of number does.
//   Read off Chromium 161 for each pair of printable letters around hyphen, on 2026-12-26.
bool guiBreaksAt(const char* text, int at) {
  if (at < 2 || text[at - 1] != '-') return false;
  const unsigned char before = (unsigned char)text[at - 2], after = (unsigned char)text[at];
  if (before == ' ' || after <= ' ') return false;
  if (after < 0x80 && std::strchr("!$),./:;?]}", after) != nullptr) return false;
  if (after < 0x80 && std::isdigit(after)) return before < 0x80 && std::isalnum(before);
  return after < 0x80 || (before != '-' && before != '?');
}

// Find how many bytes of text fit one line of `width`, broken where browser breaks it.
//   Line ends after last space or hyphen that fits, or inside word that alone is wider than line.
//   `next` takes where line after it starts, past spaces between them.
int guiLineFit(int face, float size, float spacing, bool is_upper, const char* text, float width,
               int* next) {
  const char* end = text + std::strlen(text);
  const char* at = text;
  const char* fitted = text;
  while (at < end) {
    const char* stop = at;
    while (stop < end && *stop == ' ') ++stop;
    while (stop < end && *stop != ' ' && (stop == at || !guiBreaksAt(text, (int)(stop - text))))
      ++stop;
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
//   Shut or open, it is inked as any letter is. In between, its picture turns freely.
void guiMark(int face_wanted, float size, float x, float baseline, float middle_x, float middle_y,
             float turn, const float* rgba, float alpha) {
  const Face& face = faceOf(face_wanted);
  if (face.font == nullptr) return;
  const float drawn = sizeDrawn(size);
  ImFontBaked* baked = bakedOf(face, drawn);
  const float scale = pixelsOf(face, drawn) / baked->Size;
  const ImFontGlyph* glyph = baked->FindGlyph((ImWchar)0x25b6);
  if (glyph == nullptr) return;
  const float angle = 1.57079632679f * turn;
  const auto placed = [&](float across, float down) {
    const float along = across - middle_x, off = down - middle_y;
    return ImVec2(middle_x + along * std::cos(angle) - off * std::sin(angle),
                  middle_y + along * std::sin(angle) + off * std::cos(angle));
  };
  const float left = x + glyph->X0 * scale, right = x + glyph->X1 * scale;
  const float top = baseline + (glyph->Y0 - IM_ROUND(baked->Ascent)) * scale;
  const float foot = baseline + (glyph->Y1 - IM_ROUND(baked->Ascent)) * scale;
  ImDrawList* list = listDrawn();
  const bool is_turned = turn >= 1.0f;
  const ImVec2 origin = is_turned ? placed(x, baseline) : ImVec2(x, baseline);
  const stbtt_fontinfo* outlines = outlinesOf(face_wanted, glyph->SourceIdx);
  if ((turn > 0.0f && !is_turned) || outlines == nullptr ||
      !drawLetter(list, face_wanted, glyph->SourceIdx,
                  stbtt_FindGlyphIndex(outlines, (int)glyph->Codepoint), drawn,
                  is_turned ? onPixel(origin.x) : origin.x,
                  is_turned ? origin.y : onPixel(origin.y),
                  {levelInk(rgba[0], rgba[1], rgba[2]), 0, 0.0f}, tint(rgba, alpha), is_turned)) {
    list->PrimReserve(6, 4);
    list->PrimQuadUV(placed(left, top), placed(right, top), placed(right, foot),
                     placed(left, foot), ImVec2(glyph->U0, glyph->V0),
                     ImVec2(glyph->U1, glyph->V0), ImVec2(glyph->U1, glyph->V1),
                     ImVec2(glyph->U0, glyph->V1), tint(rgba, alpha));
  }
  const ImVec2 middle =
    placed(x + 0.5f * glyph->AdvanceX * scale,
           baseline - ascentOf(face_wanted, size) + 0.5f * heightOf(face_wanted, size));
  if (!keepBox("mark", middle.x - 4.0f, middle.y - 4.0f, 8.0f, 8.0f)) return;
  look_kept.appendf("%.2f\t", turn);
  keepColour(rgba, alpha);
  look_kept.append("\n");
}

// ---- Boxes ----

// Fill box with round corners, or draw border of it `thickness` wide, inked as browsers ink both.
//   Places are whole pixels. Edge stands `inset` within them, as ground of box with border does.
//   Corners come from atlas and straight parts are plain, so each box costs few triangles.
static void drawPlate(ImDrawList* list, ImVec2 from, ImVec2 until, float radius, float inset,
                      float thickness, ImU32 colour) {
  const float density = ImGui::GetCurrentContext()->CurrentPixelDensity;
  from = onPixels(from), until = onPixels(until);
  if (thickness > 0.0f) thickness = bordered(thickness);
  if (inset > 0.0f) inset *= bordered(1.0f);
  const int width = (int)((until.x - from.x) * density + 0.5f);
  const int height = (int)((until.y - from.y) * density + 0.5f);
  if (width <= 0 || height <= 0) return;
  radius = ImMin(radius * density, 0.5f * (float)ImMin(width, height));
  inset *= density, thickness *= density;
  const int corner = (int)ImCeil(radius);
  const int edge = thickness > 0.0f ? (int)ImCeil(thickness) : ImMin(width, height);
  const auto fill = [&](int left, int top, int right, int foot) {
    if (left < right && top < foot)
      list->AddRectFilled(ImVec2(from.x + left / density, from.y + top / density),
                          ImVec2(from.x + right / density, from.y + foot / density), colour);
  };

  // Draw left side and its mirror, or whole of box that its corners fill.
  //   Small box whose edge stands within its pixels is drawn whole, so its sides are soft too.
  const bool is_small =
    inset > 0.0f && thickness <= 0.0f && ImMax(width, height) <= 40.0f * density;
  const bool is_whole = width <= 2 * corner || is_small;
  const int across = is_whole ? width : corner;
  const int down = is_small ? height : ImMin(height, 2 * corner);
  if (corner > 0) {
    ImU64 key = 2;  // Letter's key is longer, so none is alike.
    for (const int part : {across, down, (int)(radius * 64.0f + 0.5f), (int)(inset * 16.0f + 0.5f),
                           (int)(thickness * 16.0f + 0.5f)})
      key = (key << 14) | (ImU64)(part & 0x3fff);
    key = (key << 1) | (is_whole ? 1 : 0);
    key ^= 0x5bd1e995ull << 32;
    Letter& plate = slotOf(key);
    if (plate.key == 0) {
      plate = {key, -1, 0, 0, (short)across, (short)down};
      ++letters_held;
      // Right side of half that is mirrored stands beyond its pixels.
      const float right = (float)(is_whole ? across : 2 * across) - inset;
      keepInked(&plate, [&](unsigned char* pixels) {
        inkBox(inset, inset, right, (float)down - inset, radius - inset, thickness, 0.0f, across,
               down, pixels);
      });
    }
    ImFontAtlasRect rect;
    if (plate.rect < 0 || !ImGui::GetIO().Fonts->GetCustomRect(plate.rect, &rect)) return;
    const int half = down == height ? down : corner;
    const float middle = rect.uv0.y + (rect.uv1.y - rect.uv0.y) * (float)half / (float)down;
    const auto put = [&](int left, int top, int tall, float v0, float v1, bool is_mirrored) {
      const ImVec2 at(from.x + left / density, from.y + top / density);
      list->PrimReserve(6, 4);
      list->PrimRectUV(at, ImVec2(at.x + across / density, at.y + tall / density),
                       ImVec2(is_mirrored ? rect.uv1.x : rect.uv0.x, v0),
                       ImVec2(is_mirrored ? rect.uv0.x : rect.uv1.x, v1), colour);
    };
    for (int side = 0; side < (is_whole ? 1 : 2); ++side) {
      const int left = side == 0 ? 0 : width - across;
      put(left, 0, half, rect.uv0.y, middle, side == 1);
      if (half < down)
        put(left, height - (down - half), down - half, middle, rect.uv1.y, side == 1);
    }
  }

  // Fill straight parts between corners.
  if (is_small && corner > 0) return;
  if (thickness <= 0.0f) {
    fill(corner, 0, width - corner, height);
    fill(0, corner, is_whole ? width : corner, height - corner);
    if (!is_whole) fill(width - corner, corner, width, height - corner);
  } else {
    fill(corner, 0, width - corner, edge);
    fill(corner, height - edge, width - corner, height);
    fill(0, ImMax(corner, edge), edge, height - ImMax(corner, edge));
    fill(width - edge, ImMax(corner, edge), width, height - ImMax(corner, edge));
  }
}

// Draw line through points, pairs of floats, or fill what they enclose where it has no thickness.
//   Joint reaches at most `miter` halves of thickness from its point, and is cut beyond that.
//   Each piece is handed stretch of line that passes it alone. So cost is linear in steps of line
//     and in pixels beside it, and not in box around it, which is whole view for loop.
static void drawPath(ImDrawList* list, const float* points, int count, bool is_closed,
                     float thickness, float miter, const float* rgba, float alpha) {
  if (count < 2) return;
  const auto at = [&](int i) {
    const int point = (i % count + count) % count;  // Closed line goes on past either end.
    return ImVec2(points[2 * point], points[2 * point + 1]);
  };
  ImVec2 from = at(0), until = at(0);
  for (int i = 1; i < count; ++i) from = ImMin(from, at(i)), until = ImMax(until, at(i));
  const float reach = 0.5f * thickness * ImMax(miter, 1.0f);
  const Pieces pieces =
    piecesOf(list, from.x - reach, from.y - reach, until.x + reach, until.y + reach);
  if (thickness <= 0.0f) {
    for (int y = pieces.top; y < pieces.foot; y += SIDE_PIECE)
      for (int x = pieces.left; x < pieces.right; x += SIDE_PIECE)
        drawPiece(list, pieces, x, y, rgba, alpha,
                  [&](int left, int top, int width, int height, unsigned char* pixels) {
          inkLine(points, count, pieces.density, true, 0.0f, 0.0f, left, top, width, height,
                  pixels);
        });
    return;
  }

  // Note each step beside every piece that it passes, by rank of piece and then of step.
  static ImVector<ImU32> passed;  // Grows to longest line, once.
  passed.resize(0);
  const float side = SIDE_PIECE / pieces.density, near = 0.75f * side + reach + 1.0f;
  const int columns = (pieces.right - pieces.left + SIDE_PIECE - 1) / SIDE_PIECE;
  const int rows = (pieces.foot - pieces.top + SIDE_PIECE - 1) / SIDE_PIECE;
  const int steps = is_closed ? count : count - 1;
  const ImVec2 origin(pieces.left / pieces.density, pieces.top / pieces.density);
  for (int step = 0; step < steps; ++step) {
    const ImVec2 a = at(step), b = at(step + 1);
    const int first_column = ImMax(0, (int)((ImMin(a.x, b.x) - origin.x - near) / side));
    const int last_column = ImMin(columns - 1, (int)((ImMax(a.x, b.x) - origin.x + near) / side));
    const int first_row = ImMax(0, (int)((ImMin(a.y, b.y) - origin.y - near) / side));
    const int last_row = ImMin(rows - 1, (int)((ImMax(a.y, b.y) - origin.y + near) / side));
    for (int row = first_row; row <= last_row; ++row)
      for (int column = first_column; column <= last_column; ++column) {
        const ImVec2 middle(origin.x + (column + 0.5f) * side, origin.y + (row + 0.5f) * side);
        const ImVec2 beside = ImLineClosestPoint(a, b, middle);
        if (ImLengthSqr(ImVec2(beside.x - middle.x, beside.y - middle.y)) <= near * near)
          passed.push_back((ImU32)(row * columns + column) << 12 | (ImU32)step);
      }
  }
  std::sort(passed.begin(), passed.end());

  // Ink each piece from runs of steps beside it, each with step before it and after it for joints.
  static ImVector<float> stretch;
  for (int first = 0; first < passed.Size;) {
    const ImU32 piece = passed[first] >> 12;
    int last = first;
    while (last < passed.Size && passed[last] >> 12 == piece) ++last;
    const auto inkStretch = [&](int begin, int end) {
      // Closed line that lies whole beside piece keeps its own joint; every other one is cut open.
      const bool is_ring = is_closed && end - begin + 1 >= steps;
      stretch.resize(0);
      for (int i = is_ring ? 0 : begin - 1; i <= (is_ring ? count - 1 : end + 2); ++i) {
        if (!is_closed && (i < 0 || i >= count)) continue;
        stretch.push_back(at(i).x), stretch.push_back(at(i).y);
      }
      drawPiece(list, pieces, pieces.left + (int)(piece % columns) * SIDE_PIECE,
                pieces.top + (int)(piece / columns) * SIDE_PIECE, rgba, alpha,
                [&](int left, int top, int width, int height, unsigned char* pixels) {
        inkLine(stretch.Data, stretch.Size / 2, pieces.density, is_ring,
                thickness * pieces.density, miter, left, top, width, height, pixels);
      });
    };
    const int step_first = (int)(passed[first] & 0xfff);
    int wrapped = 0;  // Steps at end of closed line that run on into its first one.
    if (is_closed && step_first == 0 && (int)(passed[last - 1] & 0xfff) == steps - 1)
      while (last - 1 - wrapped > first && passed[last - 1 - wrapped] == passed[last - 1] - wrapped)
        ++wrapped;
    for (int run = first; run < last - wrapped;) {
      int next = run + 1;
      while (next < last - wrapped && passed[next] == passed[next - 1] + 1) ++next;
      const int begin = (int)(passed[run] & 0xfff), end = (int)(passed[next - 1] & 0xfff);
      inkStretch(run == first ? begin - wrapped : begin, end);
      run = next;
    }
    first = last;
  }
}

// Draw box whose edges fall where they fall, or its border `thickness` wide, as page's drawings do.
static void drawBoxFree(ImDrawList* list, float x, float y, float width, float height,
                        float radius, float thickness, const float* rgba, float alpha) {
  const Pieces pieces = piecesOf(list, x, y, x + width, y + height);
  const float density = pieces.density;
  for (int top = pieces.top; top < pieces.foot; top += SIDE_PIECE)
    for (int left = pieces.left; left < pieces.right; left += SIDE_PIECE)
      drawPiece(list, pieces, left, top, rgba, alpha,
                [&](int across, int down, int wide, int tall, unsigned char* pixels) {
        inkBox(x * density - across, y * density - down, (x + width) * density - across,
               (y + height) * density - down, radius * density, thickness * density, 0.0f, wide,
               tall, pixels);
      });
}

// Log box that guiPlate draws: its corners, sides of its border and both colours.
static void keepPlate(float x, float y, float width, float height, float round, const float* fill,
                      const float* border, int sides, float alpha) {
  if (fill[3] <= 0.0f && (border[3] <= 0.0f || sides == 0)) return;
  const float clear[4] = {0.0f, 0.0f, 0.0f, 0.0f};
  if (fill[3] <= 0.0f && sides != 15 && (sides & (sides - 1)) == 0) {
    // Log one border over nothing as line that reader sees.
    const float thin = bordered(1.0f);
    if (sides == 2) x += width - thin;
    if (sides == 4) y += height - thin;
    if (sides == 1 || sides == 4) height = thin; else width = thin;
    fill = border, border = clear, sides = 0;
  }
  if (!keepBox("box", x, y, width, height)) return;
  look_kept.appendf("%.1f\t%d\t", round, border[3] > 0.0f ? sides : 0);
  keepColour(fill, alpha);
  look_kept.append("\t");
  keepColour(border, alpha);
  look_kept.append("\n");
}

// Draw box: fill under border of one pixel, on each side that `sides` names.
//   Bits of `sides` are top 1, right 2, bottom 4 and left 8, as style sheets order them.
//   Edges fall on whole pixels, as browsers snap them.
void guiPlate(float x, float y, float width, float height, float radius, const float* fill,
              const float* border, int sides, float alpha) {
  ImDrawList* list = listDrawn();
  const ImVec2 from(onPixel(x), onPixel(y));
  const ImVec2 until(onPixel(x + width), onPixel(y + height));
  const float round = ImMin(radius, 0.5f * ImMin(until.x - from.x, until.y - from.y));
  const bool is_ringed = border[3] > 0.0f && sides == 15;
  // Ground of ringed box stops half-way under its border, so none of it shows beyond.
  if (fill[3] > 0.0f) drawPlate(list, from, until, round, is_ringed && round > 0.0f ? 0.5f : 0.0f,
                                0.0f, tint(fill, alpha));
  if (is_ringed) {
    drawPlate(list, from, until, round, 0.0f, 1.0f, tint(border, alpha));
  } else if (border[3] > 0.0f && sides == 1 && round > 0.0f) {
    // One border of box with round corners follows them, and thins out where next side starts.
    const float eighth = 0.78539816339f, thin = bordered(1.0f);
    const float middle = from.y + 0.5f * thin, reach = round - 0.5f * thin;
    list->PathArcTo(ImVec2(from.x + round, middle + reach), reach, 5.0f * eighth, 6.0f * eighth);
    list->PathArcTo(ImVec2(until.x - round, middle + reach), reach, 6.0f * eighth, 7.0f * eighth);
    list->PathStroke(tint(border, alpha), ImDrawFlags_None, thin);
  } else if (border[3] > 0.0f) {
    const ImU32 colour = tint(border, alpha);
    const ImVec2 start = onPixels(from), end = onPixels(until);
    const float thin = bordered(1.0f);
    if (sides & 1) list->AddRectFilled(start, ImVec2(end.x, start.y + thin), colour);
    if (sides & 2) list->AddRectFilled(ImVec2(end.x - thin, start.y), end, colour);
    if (sides & 4) list->AddRectFilled(ImVec2(start.x, end.y - thin), end, colour);
    if (sides & 8) list->AddRectFilled(start, ImVec2(start.x + thin, end.y), colour);
  }
  keepPlate(x, y, width, height, round, fill, border, sides, alpha);
}

// Draw box that stands on foot of window: its upper corners are round, and its top alone is ruled.
//   Drawn past foot by its corners, which window cuts away.
void guiPlateFooted(float x, float y, float width, float height, float radius, const float* fill,
                    const float* border, float alpha) {
  const bool was_paused = is_look_paused;
  is_look_paused = true;
  guiPlate(x, y, width, height + 2.0f * radius, radius, fill, border, 1, alpha);
  is_look_paused = was_paused;
  keepPlate(x, y, width, height, radius, fill, border, 1, alpha);
}

// Darken scene around box that stands over it, as page's shadow of menus does.
//   `blur` is how far shadow softens and `drop` how far down it hangs.
//   Picture of it is kept for each size below one whose middle is even, and stretched above that.
//   It is inked at scale 1 and stretched to that of screen: shadow so soft holds nothing finer.
//     At that of screen it would outgrow area that is inked at once, and fade.
void guiShade(float x, float y, float width, float height, float radius, float drop, float blur,
              float alpha) {
  ImDrawList* list = listDrawn();
  const ImVec2 box_from = onPixels(ImVec2(x, y + drop));
  const ImVec2 box_until = onPixels(ImVec2(x + width, y + drop + height));
  const float sigma = 0.5f * blur;
  const int beyond = (int)ImCeil(3.0f * sigma), corner = 2 * beyond + (int)ImCeil(radius);
  const int whole = ImMin(sideAreaMax(), 2 * corner + 1);
  IM_ASSERT(whole > 4 * beyond && "Shadow must fit area that is inked at once, or it fades.");
  const ImVec2 from(box_from.x - beyond, box_from.y - beyond);
  const float reach[2] = {box_until.x - box_from.x + 2 * beyond,
                          box_until.y - box_from.y + 2 * beyond};
  const int kept[2] = {ImMin((int)reach[0], whole), ImMin((int)reach[1], whole)};
  ImU64 key = 3;  // Told from letters by its low bits, and from plates by its first.
  for (const int part : {kept[0], kept[1], (int)(radius * 16.0f), (int)(blur * 16.0f)})
    key = (key << 12) | (ImU64)(part & 0xfff);
  key ^= 0x9747b28cull << 32;
  Letter& shade = slotOf(key);
  if (shade.key == 0) {
    shade = {key, -1, 0, 0, (short)kept[0], (short)kept[1]};
    ++letters_held;
    keepInked(&shade, [&](unsigned char* pixels) {
      inkBox((float)beyond, (float)beyond, (float)(kept[0] - beyond), (float)(kept[1] - beyond),
             radius, 0.0f, sigma, kept[0], kept[1], pixels);
    });
  }
  ImFontAtlasRect rect;
  if (shade.rect < 0 || !ImGui::GetIO().Fonts->GetCustomRect(shade.rect, &rect)) return;

  // Cut picture in three each way: both ends as they are, and one pixel between them stretched.
  float place[2][4], share[2][4];
  for (int axis = 0; axis < 2; ++axis) {
    const float half = (float)(kept[axis] / 2);
    const float ends[4] = {0.0f, half, reach[axis] - ((float)kept[axis] - half), reach[axis]};
    for (int cut = 0; cut < 4; ++cut) {
      place[axis][cut] = (axis == 0 ? from.x : from.y) + ends[cut];
      share[axis][cut] = (cut < 2 ? ends[cut] : ends[cut] - (reach[axis] - (float)kept[axis])) /
        (float)kept[axis];
    }
  }
  const float dark[4] = {0.0f, 0.0f, 0.0f, 1.0f};
  const ImU32 colour = tint(dark, alpha);
  list->PushClipRectFullScreen();
  for (int row = 0; row < 3; ++row)
    for (int column = 0; column < 3; ++column) {
      if (place[0][column] >= place[0][column + 1] || place[1][row] >= place[1][row + 1]) continue;
      const auto at = [&](float across, float down) {
        return ImVec2(ImLerp(rect.uv0.x, rect.uv1.x, across), ImLerp(rect.uv0.y, rect.uv1.y, down));
      };
      list->PrimReserve(6, 4);
      list->PrimRectUV(ImVec2(place[0][column], place[1][row]),
                       ImVec2(place[0][column + 1], place[1][row + 1]),
                       at(share[0][column], share[1][row]),
                       at(share[0][column + 1], share[1][row + 1]), colour);
    }
  list->PopClipRect();
}

// Draw box with border of one pixel, neither moved to whole pixels, as page draws one it shifts.
void guiPlateFree(float x, float y, float width, float height, float radius, const float* fill,
                  const float* border, float alpha) {
  ImDrawList* list = listDrawn();
  const float thin = bordered(1.0f), half = 0.5f * thin;
  drawBoxFree(list, x + half, y + half, width - thin, height - thin, radius - half, 0.0f, fill,
              alpha);
  drawBoxFree(list, x, y, width, height, radius, thin, border, alpha);
  if (!keepBox("box", x, y, width, height)) return;
  look_kept.appendf("%.1f\t%d\t", radius, 15);
  keepColour(fill, alpha);
  look_kept.append("\t");
  keepColour(border, alpha);
  look_kept.append("\n");
}

// Draw one wedge of wheel: fill, then line astride its edge, neither moved to whole pixels.
void guiWedge(float x, float y, float width, float height, float radius, const float* fill,
              const float* border, float alpha) {
  ImDrawList* list = listDrawn();
  drawBoxFree(list, x, y, width, height, radius, 0.0f, fill, alpha);
  drawBoxFree(list, x - 0.5f, y - 0.5f, width + 1.0f, height + 1.0f, radius + 0.5f, 1.0f, border,
              alpha);
  if (!keepBox("box", x - 0.5f, y - 0.5f, width + 1.0f, height + 1.0f)) return;
  look_kept.appendf("%.1f\t%d\t", radius, 15);
  keepColour(fill, alpha);
  look_kept.append("\t");
  keepColour(border, alpha);
  look_kept.append("\n");
}

// Draw box that is ticked or not, as Chromium draws page's own.
//   Kept as picture in its colours, since row of hidden object fades all of it at once: layers
//     that each fade alone would show through each other.
//   Browser draws it darker or lighter under pointer and while it is held, by its own rule
//     (`native_theme_base.cc`): edge has colour for each, and accent goes up or down in lightness.
void guiTick(float x, float y, float side, bool is_on, bool is_enabled, bool is_over,
             bool is_held) {
  ImDrawList* list = listDrawn();
  const float density = ImGui::GetCurrentContext()->CurrentPixelDensity;
  const float end = side * density;  // Last pixel is half bare where scale leaves half of one.
  const int pixels_side = (int)ImCeil(end);
  const int fine = (int)(end * 64.0f);  // Told apart by parts of pixel, as that bare half is.
  const int state = !is_enabled ? 0 : is_held ? 3 : is_over ? 2 : 1;
  const ImU64 key = (0xc2b2ae35ull << 32) | (ImU64)(fine << 3 | is_on << 2 | state);
  Letter& tick = slotOf(key);
  if (tick.key == 0) {
    tick = {key, -1, 0, 0, (short)pixels_side, (short)pixels_side};
    ++letters_held;
    keepInked(&tick, [&](unsigned char* pixels) {
      const int count = pixels_side * pixels_side;
      ImVector<unsigned char> inked;
      ImVector<ImVec4> held;  // Colour of each pixel, times its weight.
      inked.resize(count), held.resize(count, ImVec4(0.0f, 0.0f, 0.0f, 0.0f));
      const auto lay = [&](float red, float green, float blue, float weight) {
        for (int i = 0; i < count; ++i) {
          const float share = weight * inked[i] / 255.0f;
          held[i] = ImVec4(
            held[i].x * (1.0f - share) + red * share, held[i].y * (1.0f - share) + green * share,
            held[i].z * (1.0f - share) + blue * share, held[i].w * (1.0f - share) + share);
        }
      };
      if (is_on) {
        const float mark[6] = {0.2f, 0.5f, 0.4f, 0.7f, 0.8f, 0.2f};
        inkBox(0.0f, 0.0f, end, end, 2.0f * density, 0.0f, 0.0f, pixels_side, pixels_side,
               inked.Data);
        // Hue and saturation stay, so channels grow as lightness does while that is under half.
        const float lightness = 0.5f * (ImMax(accent[0], ImMax(accent[1], accent[2])) +
                                        ImMin(accent[0], ImMin(accent[1], accent[2])));
        const float moved = lightness + (state == 2 ? 0.11f : state == 3 ? -0.11f : 0.0f);
        IM_ASSERT(moved > 0.0f && moved <= 0.5f && "Accent must stay dark, or its channels part.");
        const float share = moved / lightness;
        lay(accent[0] * share, accent[1] * share, accent[2] * share, 1.0f);
        inkLine(mark, 3, end, false, 0.16f * end, 4.0f, 0, 0, pixels_side, pixels_side,
                inked.Data);
        lay(59.0f / 255.0f, 59.0f / 255.0f, 59.0f / 255.0f, 1.0f);
      } else {
        // Ground stops fifth of pixel within box, and border runs around it.
        const float edge = 0.2f * density;
        inkBox(edge, edge, end - edge, end - edge, 2.0f * density, 0.0f, 0.0f, pixels_side,
               pixels_side, inked.Data);
        lay(1.0f, 1.0f, 1.0f, is_enabled ? 1.0f : 0.646f);
        inkBox(0.0f, 0.0f, end, end, 2.5f * density, density, 0.0f, pixels_side, pixels_side,
               inked.Data);
        const float grey = (state == 2 ? 79.0f : state == 3 ? 141.0f : 118.0f) / 255.0f;
        lay(grey, grey, grey, is_enabled ? 1.0f : 0.24f);
      }
      for (int i = 0; i < count; ++i) {
        const float weight = held[i].w > 0.0f ? 255.0f / held[i].w : 0.0f;
        pixels[4 * i] = (unsigned char)(held[i].x * weight + 0.5f);
        pixels[4 * i + 1] = (unsigned char)(held[i].y * weight + 0.5f);
        pixels[4 * i + 2] = (unsigned char)(held[i].z * weight + 0.5f);
        pixels[4 * i + 3] = (unsigned char)(held[i].w * 255.0f + 0.5f);
      }
    }, true);
  }
  ImFontAtlasRect rect;
  if (tick.rect >= 0 && ImGui::GetIO().Fonts->GetCustomRect(tick.rect, &rect)) {
    const float reach = pixels_side / density;
    const ImVec2 from = onPixels(ImVec2(x, y));
    const float white[4] = {1.0f, 1.0f, 1.0f, 1.0f};
    list->PrimReserve(6, 4);
    list->PrimRectUV(from, ImVec2(from.x + reach, from.y + reach), rect.uv0, rect.uv1,
                     tint(white, 1.0f));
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
//   Edges fall on nearest pixel, as browsers snap them: Dear ImGui drops part of one.
void guiClipBegin(float x, float y, float width, float height) {
  ImGui::PushClipRect(ImVec2(onPixel(x), onPixel(y)),
                      ImVec2(onPixel(x + width), onPixel(y + height)), true);
  ++clips_open;
}
void guiClipEnd() {
  ImGui::PopClipRect();
  --clips_open;
}

// Draw everything at this share of its opacity until `guiDimEnd`, as style sheet dims head of row.
void guiDimBegin(float share) {
  ImGui::PushStyleVar(ImGuiStyleVar_Alpha, ImGui::GetStyle().Alpha * share);
}
void guiDimEnd() { ImGui::PopStyleVar(); }

// ---- Lines ----

// Stroke one joined path through `count` points, pairs of floats, x then y.
//   `miter` is how many halves of thickness joint reaches from its point before it is cut: page's
//     drawings take 4, and its canvases 10.
void guiStroke(const float* points, int count, bool is_closed, float thickness, float miter,
               const float* rgba, float alpha) {
  drawPath(listDrawn(), points, count, is_closed, thickness, miter, rgba, alpha);
}

// Draw circle; ring that fills under press is line of points, as `outline.pointArc` places them.
void guiRing(float x, float y, float radius, float thickness, const float* rgba, float alpha) {
  const float reach = radius + 0.5f * thickness;
  drawBoxFree(listDrawn(), x - reach, y - reach, 2.0f * reach, 2.0f * reach, reach, thickness,
              rgba, alpha);
}

// Fill outline's own closed path, for shape whose width varies along its length.
//   Cannot be stroke: orientation pulse tapering down its tail, and drag band's head.
//   `points` addresses `count` pairs of floats, x then y, already closed.
//     Caller shapes ribbon (`outline.ribbonAlong`), this only fills it.
void guiRibbon(const float* points, int count, const float* rgba, float alpha) {
  if (count >= 3) drawPath(listDrawn(), points, count, true, 0.0f, 0.0f, rgba, alpha);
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
  bool is_in_row;  // Tell whether it stands in row of list, which page builds anew.
};
static ImVector<Stop> stops;
static ImVector<Stop> stops_kept;  // Stops of last frame that laid out one that held keyboard.
static ImGuiID id_kept = 0;        // Name of that one.
static int sheet_laid = 0;     // Rank of sheet being laid out.
static int steps_sought = 0;   // Presses of Tab since last frame, less those with shift.
static int key_sought = 0;     // Key that focused control or part that scrolls it answers.
static bool is_key_alted = false;  // Whether alt was held with it, which list alone answers.
static bool is_view_held = false;    // Tell whether Tab sets out from 3D view.
static bool is_view_left = false;    // Tell whether it does so still, after press beside controls.
static bool is_view_ringed = false;  // Tell whether Tab brought keyboard there.

static void addStop(ImGuiID id, float x, float y, float width, float height, bool is_typed,
                    bool is_stop) {
  ImGuiContext& g = *ImGui::GetCurrentContext();
  stops.push_back(Stop{id, g.CurrentWindow, ImRect(x, y, x + width, y + height), sheet_laid,
                       is_typed, is_stop, g.CurrentWindow->IDStack.Size > 1});
  // Let go of control that takes keyboard no longer, as button that has nothing left to undo.
  if (!is_stop && g.NavId == id) g.NavCursorVisible = false;
}

// Tell whether field that takes text was laid out this frame.
bool guiIsFieldLaid(ImGuiID id) {
  for (const Stop& stop : stops)
    if (stop.id == id && stop.is_typed) return true;
  return false;
}

// Name control laid out last, as tree for screen reader names it.
ImGuiID guiIdLaid() { return stops.empty() ? 0 : stops.back().id; }

int guiSheetLaid() { return sheet_laid; }

// Name control that takes keys, or 0 where none does.
ImGuiID guiIdFocused() {
  const ImGuiContext& g = *ImGui::GetCurrentContext();
  if (g.IO.WantTextInput && g.ActiveId != 0) return g.ActiveId;
  return g.NavCursorVisible ? g.NavId : 0;
}

// Tell whether 3D view takes keys because person went there, and not because nothing else does.
bool guiIsViewHeld() { return is_view_held; }

// ---- Asks of screen reader ----

// Hold what screen reader asks of one control, for as long as one frame.
//   Order of kinds is that of `gui.Ask`.
enum AskKind { ASK_NOTHING, ASK_PRESS, ASK_FOCUS, ASK_WRITE, ASK_RAISE, ASK_LOWER };
static struct { ImGuiID id; int kind; char text[256]; } asked = {};

void guiAsk(ImGuiID id, int kind, const char* text) {
  asked.id = id;
  asked.kind = kind;
  std::snprintf(asked.text, sizeof(asked.text), "%s", text);
}

static bool isAsked(ImGuiID id, int kind) { return asked.kind == kind && asked.id == id; }

// ---- Glide of part that scrolls ----

// Law of `glide.nim`, which `controls.nim` hands over: where part stands in each frame.
extern "C" int isGliding();
extern "C" void glideAsk(float aim, int is_key);
extern "C" float glideGoal();
extern "C" void glideRest(float top);
extern "C" void glideShift(float by);
extern "C" float glideStep(float seconds);
extern "C" float pixelsTurn(float height);
extern "C" int isTurnOfPanel(double now, float x, float y, int modifiers, int is_field);

static bool is_list_open = false;  // Whether list stood open as frame began; it stands over sheets.
static bool is_list_left = false;  // Whether wheel turned beside it, which shuts it.
static ImGuiID id_glided = 0;  // Part that glides, by id, since list that scrolls can close.
// Wheel since last frame, down where below 0: whole notches, parts of one, and events less those
//   of other way. Cost: number off its step ends one step apart where frame hears both ways.
static struct { float notches, part; int events; } turned = {};
// Number field that is typed into, as last frame laid it out, and events of wheel that wait for it.
static struct { ImGuiID window; ImRect box; int frame, events; } number_open = {};

// Keep turn of wheel from Dear ImGui, which jumps by less.
//   Notch glides. Touchpad sends parts of one, and those move part at once, as in browser.
//   Key held with it asks browser for zoom or for way across, and neither moves part.
static bool keepTurn(const SDL_Event* event) {
  if (event->type != SDL_EVENT_MOUSE_WHEEL) return false;
  const ImGuiIO& io = ImGui::GetIO();
  const float turn = event->wheel.y;
  turned.events += turn > 0.0f ? 1 : turn < 0.0f ? -1 : 0;
  if (io.KeyCtrl || io.KeyShift) return false;
  (turn == ImFloor(turn) ? turned.notches : turned.part) += turn;
  return true;
}

static ImGuiID scrolled = 0;  // Window finger drags, by id: list it opened from can close.

// Let part stand where it is, as where something else scrolls it.
static void stopGlide(const ImGuiWindow* window) {
  if (window->ID == id_glided) id_glided = 0;
}

// End drag of part by finger, and its run after that, as wheel or key takes it over.
static void stopRun(const ImGuiWindow* window) {
  if (window->ID == scrolled) scrolled = 0;
}

// Read where part will stand once it is laid out: what moved it last frame waits for that.
//   Dear ImGui itself asks for place to show at share of part, and that is no top.
static float topOf(const ImGuiWindow* window) {
  const bool is_top = window->ScrollTarget.y < FLT_MAX && window->ScrollTargetCenterRatio.y == 0.0f;
  return is_top ? window->ScrollTarget.y : window->Scroll.y;
}

// Move part down by so many pixels at once, and tell whether it had way to go.
//   Keep what is less than pixel for next move, since Dear ImGui scrolls by whole ones: slow finger
//     and slow touchpad send less in each frame.
static bool moveBy(ImGuiWindow* window, float down) {
  static ImGuiID id_moved = 0;
  static float left = 0.0f;
  const float from = topOf(window);
  const bool is_at_end = down < 0.0f ? from <= 0.0f : from >= window->ScrollMax.y;
  if (window->ID != id_moved || is_at_end) left = 0.0f;
  id_moved = window->ID;
  if (is_at_end) return false;
  left += down;
  const float whole = ImFloor(left + 0.5f);
  left -= whole;
  if (whole != 0.0f)
    ImGui::SetScrollY(window, ImClamp(from + whole, 0.0f, window->ScrollMax.y));
  return true;
}

// Send part on by so many pixels from where it goes already.
static void glideBy(ImGuiWindow* window, float moved, bool is_key) {
  stopRun(window);
  if (window->ID != id_glided) {
    ImGuiWindow* left = id_glided == 0 ? nullptr : ImGui::FindWindowByID(id_glided);
    if (left != nullptr) ImGui::SetScrollY(left, glideGoal());
    glideRest(topOf(window));
    id_glided = window->ID;
  }
  glideAsk(ImClamp(glideGoal() + moved, 0.0f, window->ScrollMax.y), is_key);
}

// Hand wheel to part under pointer that scrolls, nearest first, and bring glide on by one frame.
//   Called once pointer has its place in frame, and before that part is laid out.
static void takeTurn(double now) {
  static double now_last = 0.0;
  const float seconds = (float)(now - now_last);
  now_last = now;
  number_open.events = 0;  // Those of field that lost keyboard before it answered them.
  const ImGuiContext& g = *ImGui::GetCurrentContext();
  ImGuiWindow* window = g.HoveredWindow;

  // Shut open list where wheel turns beside it, and scroll nothing by that turn, as browser does.
  is_list_left = is_list_open && (turned.part != 0.0f || turned.notches != 0.0f) &&
    (window == nullptr || (window->Flags & ImGuiWindowFlags_Popup) == 0);
  if (is_list_left) turned = {};

  // Give wheel over number field that is typed into to its number, one step for each event.
  //   Browser does so however far wheel turned, and then scrolls nothing. Run of wheel that began
  //     over panel stays with panel, though field comes under pointer as panel moves.
  //   Turns up and down of one frame can come to no event, and still leave part of one.
  if (window != nullptr && (turned.events != 0 || turned.part != 0.0f || turned.notches != 0.0f)) {
    const ImVec2 place = g.IO.MousePos;
    const bool is_field = window->ID == number_open.window &&
      number_open.frame == g.FrameCount - 1 && number_open.box.Contains(place);
    if (!isTurnOfPanel(now, place.x, place.y, g.IO.KeyMods, is_field)) {
      number_open.events = turned.events;
      turned = {};
    }
  }
  while (window != nullptr && window->ScrollMax.y <= 0.0f)
    window = (window->Flags & ImGuiWindowFlags_ChildWindow) != 0 ? window->ParentWindow : nullptr;
  if (window != nullptr && turned.part != 0.0f) {
    stopRun(window);
    stopGlide(window);
    moveBy(window, -turned.part * pixelsTurn(window->Size.y));
  }
  if (window != nullptr && turned.notches != 0.0f)
    glideBy(window, -turned.notches * pixelsTurn(window->Size.y), false);
  turned = {};

  // Bring on what glides, and let go of it once it rests or is gone.
  ImGuiWindow* glided = id_glided == 0 ? nullptr : ImGui::FindWindowByID(id_glided);
  if (glided == nullptr || !isGliding()) id_glided = 0;
  else ImGui::SetScrollY(glided, glideStep(seconds));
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
  if (moved == 0.0f) return;
  stopGlide(window);
  ImGui::SetScrollY(window, ImClamp(window->Scroll.y + moved, 0.0f, window->ScrollMax.y));
}

// Hand keyboard to control, and show it.
static void landOn(const Stop& stop) {
  ImGuiContext& g = *ImGui::GetCurrentContext();
  ImGui::FocusWindow(stop.window);
  ImGui::SetNavID(stop.id, ImGuiNavLayer_Main, 0,
                  ImGui::WindowRectAbsToRel(stop.window, stop.box));
  g.NavCursorVisible = true;
  if (stop.is_typed) ImGui::ActivateItemByID(stop.id);
  revealBox(stop.window, stop.box);
}

// Hand keyboard to 3D view, and ring it where keyboard itself brought it there.
static void landOnView(bool is_ringed) {
  ImGui::ClearActiveID();
  is_view_held = true;
  is_view_ringed = is_ringed;
  ImGui::FocusWindow(nullptr);
}

// Rank stop among those of every sheet, in order that Tab walks them.
static int placeOf(const ImVector<Stop>& among, int at) { return among[at].sheet * 0x10000 + at; }

// Find place of stop by its name, or -1 where it is not among them.
static int placeOfId(const ImVector<Stop>& among, ImGuiID id) {
  for (int at = 0; at < among.Size; ++at)
    if (id != 0 && among[at].id == id) return placeOf(among, at);
  return -1;
}

// Tell whether control holds keyboard, which then answers Space and Enter.
//   One that Tab reached does, while it stands. One that pointer presses does until it lifts, and
//     then holds it quietly, and leaves keys to 3D view. Field under drag holds none.
bool guiIsFocused() {
  const ImGuiContext& g = *ImGui::GetCurrentContext();
  const int pressed = placeOfId(stops, g.ActiveId);
  return (pressed >= 0 && !stops[pressed % 0x10000].is_typed) ||
    (ImGui::IsAnyItemFocused() && placeOfId(stops, g.NavId) >= 0);
}

// Keep stops while one of them holds keyboard, for Tab to go on from its place once it is gone.
static void keepStops() {
  const ImGuiID id = ImGui::GetCurrentContext()->NavId;
  if (placeOfId(stops, id) < 0) return;
  is_view_left = false;
  id_kept = id;
  stops_kept.resize(stops.Size);
  std::memcpy(stops_kept.Data, stops.Data, (size_t)stops.size_in_bytes());
}

// Hold control that browser would call focused, and in which window one gained or lost that.
//   Press on button counts until it lifts, since page lets go of button once it was clicked.
static struct { ImGuiID id; ImGuiWindow* window; bool is_pressed, is_typed; } focus_told =
  {0, nullptr, false, false};
static ImVector<ImGuiWindow*> windows_refocused;
static void tellFocus() {
  const ImGuiContext& g = *ImGui::GetCurrentContext();
  int place = placeOfId(stops, g.ActiveId);
  if (place < 0 && g.NavCursorVisible) place = placeOfId(stops, g.NavId);
  const Stop* stop = place < 0 ? nullptr : &stops[place % 0x10000];
  const ImGuiID id = stop == nullptr ? 0 : stop->id;
  ImGuiWindow* window = stop == nullptr ? nullptr : stop->window;
  if (id != focus_told.id && !(id == 0 && focus_told.is_pressed))
    for (ImGuiWindow* one : {focus_told.window, window})
      if (one != nullptr && !windows_refocused.contains(one)) windows_refocused.push_back(one);
  const bool is_typed = stop != nullptr && stop->is_typed && g.ActiveId == id;
  focus_told = {id, window, id != 0 && g.ActiveId == id && !is_typed, is_typed};
}

// Tell whether control of window being laid out gained or lost focus since this was asked last.
bool guiIsRefocused() {
  return windows_refocused.find_erase_unsorted(ImGui::GetCurrentWindowRead());
}

// Tell whether field of window being laid out was typed into as last frame ended.
bool guiIsTypedWithin() {
  return focus_told.is_typed && focus_told.window == ImGui::GetCurrentWindowRead();
}

// Find place that Tab sets out from once keyboard is on no stop, as after row was removed.
//   Browser goes on from where focused control stands, or stood. So one that still stands serves
//     itself, and nearest one behind it that can take keyboard now serves where it is gone.
static int placeLeft(int way) {
  const int still = placeOfId(stops, id_kept);
  if (still >= 0) return still;
  const int gone = placeOfId(stops_kept, id_kept);
  int nearest = -1, from = -1;
  for (int at = 0; at < stops_kept.Size && gone >= 0; ++at) {
    const int place = placeOf(stops_kept, at), stands = placeOfId(stops, stops_kept[at].id);
    if (stands < 0 || !stops[stands % 0x10000].is_stop) continue;
    if (way > 0 ? place >= gone : place <= gone) continue;
    if (nearest < 0 || (way > 0 ? place > nearest : place < nearest))
      nearest = place, from = stands;
  }
  return from;
}

// Let right and middle button take keyboard from control, as in browser: Tab then sets out from
//   control under pointer, or from where keyboard was where none lies there.
//   Field answers both itself (`pressAside`).
//   On Windows field that person types in keeps keyboard from middle one, which page refuses.
static void leaveAside() {
  const bool is_right = ImGui::IsMouseClicked(1);
  if (is_list_open || (!is_right && !ImGui::IsMouseClicked(2))) return;
  ImGuiContext& g = *ImGui::GetCurrentContext();
#ifdef _WIN32
  if (!is_right && g.ActiveId != 0 && g.ActiveId == g.InputTextState.ID) return;
#endif
  g.NavCursorVisible = false;
  g.NavId = 0;
  for (const Stop& stop : stops) {
    if (stop.id != g.HoveredId) continue;
    ImGui::FocusWindow(stop.window);  // Control that takes keys needs its sheet to hold them.
    ImGui::SetNavID(stop.id, ImGuiNavLayer_Main, 0,
                    ImGui::WindowRectAbsToRel(stop.window, stop.box));
  }
}

// Move keyboard to next stop, or to one before, past 3D view, which stands before every sheet.
static void stepFocus(int way) {
  ImGuiContext& g = *ImGui::GetCurrentContext();
  int from = placeOfId(stops, g.NavId), found = -1;
  const bool is_view_from = is_view_held || is_view_left;
  if (from < 0 && !is_view_from) from = placeLeft(way);
  const bool is_view_next = from < 0 && way > 0 && !is_view_from;
  if (from < 0 && way < 0) from = INT_MAX;
  for (int at = 0; at < stops.Size && !is_view_next; ++at) {
    const int place = placeOf(stops, at);
    if (!stops[at].is_stop || (way > 0 ? place <= from : place >= from)) continue;
    const int best = found < 0 ? 0 : placeOf(stops, found);
    if (found < 0 || (way > 0 ? place < best : place > best)) found = at;
  }
  if (found < 0) {
    landOnView(true);
    return;
  }
  ImGui::ClearActiveID();
  is_view_held = is_view_ringed = false;
  landOn(stops[found]);
}

// Hold where pointer pressed last: part, by its window, and control there, or 0.
static struct { ImGuiID window, control; bool is_in_row; } pressed_last = {};
static int frame_row = 0;  // Frame that laid out row of list last.

// Find part that key scrolls: one that focused control stands in, or else one pressed last.
//   Browser takes list for control whose row is gone, while that list stands. It hides each other
//     control, and forgets press there. View that holds keyboard scrolls nothing.
static ImGuiWindow* partKeyed() {
  const ImGuiContext& g = *ImGui::GetCurrentContext();
  if (guiIsFocused()) return g.NavWindow;
  if (is_view_held || pressed_last.window == 0) return nullptr;
  const bool is_listed = pressed_last.is_in_row && frame_row == ImGui::GetFrameCount();
  if (pressed_last.control != 0 && !is_listed && placeOfId(stops, pressed_last.control) < 0)
    return nullptr;
  return ImGui::FindWindowByID(pressed_last.window);
}

// Scroll that part by as much as browsers do for each key.
static void scrollByKey(int key) {
  ImGuiWindow* window = partKeyed();
  if (window == nullptr || !window->Active || (window->Flags & ImGuiWindowFlags_ChildWindow) == 0)
    return;
  // Share for page stands in `glide.SHARE_PAGE` too, for wheel; change both together.
  const float line = 40.0f, page = 0.875f * window->Size.y, whole = window->ScrollMax.y;
  const float moved = key == SDLK_HOME ? -whole : key == SDLK_END ? whole
    : key == SDLK_UP ? -line : key == SDLK_DOWN ? line
    : key == SDLK_PAGEUP ? -page : key == SDLK_PAGEDOWN ? page : 0.0f;
  if (moved != 0.0f && whole > 0.0f) glideBy(window, moved, true);
}

// Ask for keyboard to move on to next control, or back to one before, once frame is laid out.
void guiTab(bool is_back) { steps_sought += is_back ? -1 : 1; }

// Hand key that Dear ImGui is not told of to focused control, by its SDL keycode.
void guiKey(int keycode, bool is_alted) { key_sought = keycode, is_key_alted = is_alted; }

// Hold box of each sheet as last frame laid it out, by its rank.
static const int SHEETS_MOST = 16;
static struct { ImGuiWindow* window; float x, y, width, height, radius; } sheets_round[SHEETS_MOST];

// Open hole under point in each sheet that point does not meet, as at its round corner.
//   Dear ImGui looks through one hole of each window, and shuts it as that window begins.
static void holeCorners(ImVec2 at) {
  const bool is_placed = ImGui::IsMousePosValid(&at);  // Pointer that left stands nowhere.
  for (const auto& sheet : sheets_round) {
    if (sheet.window == nullptr) continue;
    const bool is_cut =
      is_placed && !isMet(at, sheet.x, sheet.y, sheet.width, sheet.height, sheet.radius);
    const ImVec2 inside(ImFloor(at.x - sheet.window->Pos.x), ImFloor(at.y - sheet.window->Pos.y));
    sheet.window->HitTestHoleOffset = is_cut ? ImVec2ih(inside) : ImVec2ih();
    sheet.window->HitTestHoleSize = is_cut ? ImVec2ih(1, 1) : ImVec2ih();
  }
}

// Find where pointer will be once frame has taken what waits for it.
static ImVec2 pointerNext() {
  ImVec2 at = ImGui::GetIO().MousePos;
  for (const ImGuiInputEvent& event : ImGui::GetCurrentContext()->InputEventsQueue)
    if (event.Type == ImGuiInputEventType_MousePos)
      at = ImVec2(event.MousePos.PosX, event.MousePos.PosY);
  return at;
}

void guiFrameBegin(float scale, double now) {
  ImGui_ImplOpenGL3_NewFrame();
  ImGui_ImplSDL3_NewFrame();
  // Move Dear ImGui by clock of program, which script moves too: backend reads real one, and
  //   second press then counts as one of pair by how fast machine is.
  static double now_last = -1.0;
  if (now_last >= 0.0 && now > now_last) ImGui::GetIO().DeltaTime = float(now - now_last);
  now_last = now;
  units_pixel = scale / ImGui::GetIO().DisplayFramebufferScale.x;
  if (scale != 1.0f) {
    // Lay out in pixels of screen at scale 1, and draw in those that screen has.
    ImGuiIO& io = ImGui::GetIO();
    io.DisplaySize = ImVec2(io.DisplaySize.x * io.DisplayFramebufferScale.x / scale,
                            io.DisplaySize.y * io.DisplayFramebufferScale.y / scale);
    io.DisplayFramebufferScale = ImVec2(scale, scale);
    // Backend tells place of pointer outside window in pixels of screen, so take it away.
    if (SDL_GetMouseFocus() == nullptr && SDL_GetKeyboardFocus() != nullptr &&
        !ImGui::IsAnyMouseDown())
      io.AddMousePosEvent(-FLT_MAX, -FLT_MAX);
  }
  // Dear ImGui hands keyboard on to last control of another window once its own is shut. So let go
  //   of it, and Tab goes on from where control stood (`placeLeft`).
  ImGuiContext& g = *ImGui::GetCurrentContext();
  const bool is_shut = g.NavWindow != nullptr && !g.NavWindow->Active;
  holeCorners(pointerNext());
  ImGui::NewFrame();
  is_list_open = guiIsPopupOpen();
  takeTurn(now);
  if (is_shut) g.NavId = 0;
  stops.resize(0);
  if (!is_list_open &&
      (ImGui::IsMouseClicked(0) || ImGui::IsMouseClicked(1) || ImGui::IsMouseClicked(2))) {
    const bool is_on_view = ImGui::GetCurrentContext()->HoveredWindow == nullptr;
    is_view_left = !is_on_view && (is_view_held || is_view_left);
    is_view_ringed = false;
    is_view_held = is_on_view;
  }
  if (is_view_ringed) {
    // Ring lies inside its edges, since view fills window and ring around it would not show.
    const ImVec2 size = ImGui::GetIO().DisplaySize;
    drawPlate(ImGui::GetBackgroundDrawList(), ImVec2(0.0f, 0.0f), size, 0.0f, 0.0f, 3.0f,
              tint(accent, 1.0f));
    layer_drawn = 1;
    keepRing(0.0f, 0.0f, size.x, size.y);
    layer_drawn = 0;
  }
}

// Tell whether last pointer that sheets took was finger, and mouse has not moved since.
bool guiIsTouched() { return ImGui::GetIO().MouseSource == ImGuiMouseSource_TouchScreen; }

static void takeStep();
static ImGuiID id_unlisted = 0;  // Field whose list was shut this frame.
void guiFrameEnd() {
  if (key_sought != 0 && !is_key_alted) scrollByKey(key_sought);
  key_sought = 0;
  takeStep();
  if (asked.kind == ASK_FOCUS) {
    if (asked.id == 0) landOnView(true);
    for (const Stop& stop : stops)
      if (stop.id == asked.id && stop.is_stop) {
        ImGui::ClearActiveID();
        is_view_held = is_view_ringed = false;
        landOn(stop);
      }
  }
  asked.kind = ASK_NOTHING;
  leaveAside();
  if (!is_list_open &&
      (ImGui::IsMouseClicked(0) || ImGui::IsMouseClicked(1) || ImGui::IsMouseClicked(2))) {
    const ImGuiContext& g = *ImGui::GetCurrentContext();
    const int place = placeOfId(stops, g.HoveredId);
    pressed_last = {g.HoveredWindow == nullptr ? 0 : g.HoveredWindow->ID, g.HoveredId,
                    place >= 0 && stops[place % 0x10000].is_in_row};
  }
  for (; steps_sought != 0; steps_sought -= steps_sought > 0 ? 1 : -1)
    stepFocus(steps_sought > 0 ? 1 : -1);
  keepStops();
  tellFocus();
  // Finger that tapped control is no pointer over it, and mouse still lies where it was.
  if (guiIsTouched()) ImGui::SetMouseCursor(ImGuiMouseCursor_Arrow);
  // Dear ImGui goes back to control that sheet held last, where press meets none of them.
  //   Browser stays with one that keyboard left, so let go, and Tab sets out from there.
  ImGuiContext& context = *ImGui::GetCurrentContext();
  const bool is_beside = !is_list_open && ImGui::IsMouseClicked(0) && context.ActiveId == 0 &&
    context.HoveredId == 0;
  ImGui::Render();
  if (is_beside) context.NavId = 0;
  // Leave keyboard on field whose list was shut, which Dear ImGui hands to what press met.
  for (const Stop& stop : stops)
    if (id_unlisted != 0 && stop.id == id_unlisted) {
      const bool is_ringed = context.NavCursorVisible;
      landOn(stop);
      context.NavCursorVisible = is_ringed;
    }
  id_unlisted = 0;
  // Widen each clip box to whole pixels of screen: backend cuts part of pixel off its top.
  ImDrawData* drawn = ImGui::GetDrawData();
  const float density = drawn->FramebufferScale.x;
  if (density != ImFloor(density))
    for (ImDrawList* list : drawn->CmdLists)
      for (ImDrawCmd& command : list->CmdBuffer) {
        ImVec4& clip = command.ClipRect;
        clip = ImVec4(ImFloor(clip.x * density + 0.01f) / density,
                      ImFloor(clip.y * density + 0.01f) / density,
                      ImCeil(clip.z * density - 0.01f) / density,
                      ImCeil(clip.w * density - 0.01f) / density);
      }
  ImGui_ImplOpenGL3_RenderDrawData(drawn);
}

// ---- Input ----

// Report which sheet's window stands at point, as last frame laid it out, or none.
static ImGuiWindow* windowAt(float x, float y) {
  holeCorners(ImVec2(x, y));
  ImGuiWindow* found = nullptr;
  ImGuiWindow* beneath = nullptr;
  ImGui::FindHoveredWindowEx(ImVec2(x, y), true, &found, &beneath);
  return found;
}

// Tell whether finger that lands here belongs to sheets rather than to 3D view.
//   Open list takes each press, wherever it falls: one outside shuts it.
//   Asked of point, since `WantCaptureMouse` tells of place that pointer had last frame.
bool guiIsSheetAt(float x, float y) { return guiIsPopupOpen() || windowAt(x, y) != nullptr; }

// Give pointer back to mouse, where finger tapped last and mouse has not moved since.
//   Backend tells Dear ImGui where mouse is as it moves alone, so its next click fell on what
//     finger tapped.
void guiMouseAt(float x, float y) {
  ImGuiIO& io = ImGui::GetIO();
  io.AddMouseSourceEvent(ImGuiMouseSource_Mouse);
  io.AddMousePosEvent(x, y);
}

// Press and release at point, as finger that tapped it.
//   Dear ImGui spreads three events of touch over three frames, so control is hovered first.
void guiTap(float x, float y) {
  ImGuiIO& io = ImGui::GetIO();
  io.AddMouseSourceEvent(ImGuiMouseSource_TouchScreen);
  io.AddMousePosEvent(x, y);
  io.AddMouseButtonEvent(0, true);
  io.AddMouseButtonEvent(0, false);
}

// Take part that scrolls under point, nearest first, for finger to drag from here on.
bool guiScrollGrab(float x, float y) {
  scrolled = 0;
  for (ImGuiWindow* window = windowAt(x, y); window != nullptr; window = window->ParentWindow)
    if (window->ScrollMax.y > 0.0f) {
      stopGlide(window);
      scrolled = window->ID;
      return true;
    }
  return false;
}

// Move what that part holds by `moved` pixels down, and tell whether it moved at all.
bool guiScrollBy(float moved) {
  ImGuiWindow* window = scrolled == 0 ? nullptr : ImGui::FindWindowByID(scrolled);
  return window != nullptr && moveBy(window, -moved);
}

// Take keyboard from whatever held it, as mouse's press on 3D view does.
void guiPressView() {
  ImGui::ClearActiveID();
  ImGui::FocusWindow(nullptr);
  is_view_ringed = false;
  is_view_held = true;
}

void guiIdPush(int id) {  // Only row of list pushes one; see `partKeyed`.
  ImGui::PushID(id);
  frame_row = ImGui::GetFrameCount();
}
void guiIdPop() { ImGui::PopID(); }
unsigned int guiIdHere() { return ImGui::GetCurrentWindow()->IDStack.back(); }

// Ring box that holds keyboard, as style sheet's outline does.
//   Ring reaches past edge of sheet that box fills, and stays inside part that scrolls or clips it.
static void ringFocus(float x, float y, float width, float height, float radius, float offset) {
  ImDrawList* list = listDrawn();
  const bool is_free = clips_open == 0 &&
    (ImGui::GetCurrentWindow()->Flags & ImGuiWindowFlags_ChildWindow) == 0;
  const float thick = bordered(2.0f), out = outlined(offset) + thick;
  const ImVec2 from(onPixel(x) - out, onPixel(y) - out);
  const ImVec2 until(onPixel(x + width) + out, onPixel(y + height) + out);
  // Box with square corners keeps them in its ring, as outline of browser does.
  const float round =
    radius > 0.0f ? ImMin(radius, 0.5f * ImMin(width, height)) + out : 0.0f;
  if (is_free) list->PushClipRectFullScreen();
  keepRing(from.x, from.y, until.x - from.x, until.y - from.y);
  drawPlate(list, from, until, round, 0.0f, thick, tint(accent, 1.0f));
  if (is_free) list->PopClipRect();
}

void guiRingField(float x, float y, float width, float height, float radius, float offset) {
  ringFocus(x, y, width, height, radius, offset);
}

// Take input over box, and draw nothing but ring where keyboard stands on it.
//   Tab passes it by unless `is_stop`, as page's does what is no button there.
//   Round corners belong to ring alone unless `is_cut`, where box is round on page too.
//   Bits of answer are pressed 1, held 2, over 4, focused by keyboard 8, pressed by Enter 16,
//     pressed by Space 32, pressed by pointer this frame 64, and under pointer itself 128.
int guiPress(const char* id, float x, float y, float width, float height, float radius,
             float offset, bool is_hand, bool is_stop, bool is_cut) {
  ImGuiContext& g = *ImGui::GetCurrentContext();
  addStop(ImGui::GetID(id), x, y, width, height, false, is_stop);
  const Met met(0, x, y, width, height, is_cut ? radius : 0.0f);
  ImGui::SetCursorScreenPos(ImVec2(x, y));
  const ImVec2 size(ImMax(width, 1.0f), ImMax(height, 1.0f));
  const bool is_pressed = ImGui::InvisibleButton(id, size, ImGuiButtonFlags_EnableNav) ||
    isAsked(ImGui::GetItemID(), ASK_PRESS);
  const bool is_focused = ImGui::IsItemFocused() && g.NavCursorVisible;
  // Finger that tapped control leaves nothing over it, as on page (`hover: hover`).
  const bool is_under =
    ImGui::IsItemHovered(ImGuiHoveredFlags_NoNavOverride) && !guiIsTouched();
  const bool is_over = is_under || (is_focused && ImGui::IsItemHovered());
  const bool is_keyed = is_pressed && g.NavActivateId == ImGui::GetItemID();
  const bool is_entered =
    is_keyed && (g.NavActivateFlags & ImGuiActivateFlags_PreferInput) != 0;
  // Dear ImGui counts control that keyboard holds as hovered; hand stands under pointer alone.
  if (is_hand && ImGui::IsItemHovered(ImGuiHoveredFlags_NoNavOverride))
    ImGui::SetMouseCursor(ImGuiMouseCursor_Hand);
  if (is_focused) ringFocus(x, y, width, height, radius, offset);
  return (is_pressed ? 1 : 0) | (ImGui::IsItemActive() ? 2 : 0) | (is_over ? 4 : 0) |
         (is_focused ? 8 : 0) | (is_entered ? 16 : 0) | (is_keyed && !is_entered ? 32 : 0) |
         (ImGui::IsItemActivated() && ImGui::IsMouseClicked(0) ? 64 : 0) |
         (is_under ? 128 : 0);
}

// Count presses that follow each other, in frame that hears last of them.
int guiCountPresses() {
  return ImGui::IsMouseClicked(0) && !guiIsTouched() ? ImGui::GetIO().MouseClickedCount[0] : 0;
}

bool guiIsPressHeld() { return ImGui::IsMouseDown(0); }
bool guiIsShiftHeld() { return ImGui::GetIO().KeyShift; }

// Rank sheet that press fell on, or give -1 where it fell on none or control took it.
int guiSheetPressed(bool is_control_free) {
  const ImGuiContext& g = *ImGui::GetCurrentContext();
  if (!ImGui::IsMouseClicked(0) || is_list_open || g.HoveredWindow == nullptr) return -1;
  if (g.HoveredId != 0 && !is_control_free) return -1;
  for (int rank = 0; rank < SHEETS_MOST; ++rank)
    if (sheets_round[rank].window == g.HoveredWindow->RootWindow) return rank;
  return -1;
}

// Hold part that scrolls under press that began mark, for drag that goes on at its edge.
static ImGuiID id_marked = 0;

// Take part that scrolls under press of this frame, nearest first; none of those that stand still.
void guiMarkGrab() {
  ImGuiWindow* window = ImGui::GetCurrentContext()->HoveredWindow;
  while (window != nullptr && window->ScrollMax.y <= 0.0f)
    window = (window->Flags & ImGuiWindowFlags_ChildWindow) != 0 ? window->ParentWindow : nullptr;
  id_marked = window == nullptr ? 0 : window->ID;
}

// Scroll that part by so many pixels down.
void guiMarkScroll(int down) {
  ImGuiWindow* window = id_marked == 0 ? nullptr : ImGui::FindWindowByID(id_marked);
  if (window == nullptr) return;
  stopGlide(window);
  moveBy(window, (float)down);
}

// Tell whether pointer was pressed this frame, and outside box with round corners.
bool guiPressedOutside(float x, float y, float width, float height, float radius) {
  return ImGui::IsMouseClicked(0) &&
    !isMet(ImGui::GetIO().MousePos, x, y, width, height, radius);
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
//   Field that it finds text in takes whole of it, so what is typed next replaces that.
static int frame_sought = -1;  // Frame that asked so.
void guiFocusNext() {
  ImGui::SetKeyboardFocusHere(0);
  // Dear ImGui brings it to middle of window that shows first; browser moves nothing that shows.
  ImGui::GetCurrentContext()->NavMoveScrollFlags =
    ImGuiScrollFlags_KeepVisibleEdgeX | ImGuiScrollFlags_KeepVisibleEdgeY;
  frame_sought = ImGui::GetFrameCount();
}

// Ask Dear ImGui what lies under pointer, whatever it is busy with.
//   It says that nothing does while button is held on item, and while key has moved its focus.
//     Words beside control would then come back, since pointer seemed to have left it.
static const ImGuiHoveredFlags HOVERED_ALWAYS =
  ImGuiHoveredFlags_AllowWhenBlockedByActiveItem | ImGuiHoveredFlags_NoNavOverride;

// Tell whether pointer is over box, with nothing between them.
bool guiOver(float x, float y, float width, float height, float radius) {
  if (guiIsTouched()) return false;
  const Met met(0, x, y, width, height, radius);
  const ImRect box(ImVec2(x, y), ImVec2(x + width, y + height));
  return ImGui::IsMouseHoveringRect(box.Min, box.Max) && ImGui::ItemAdd(box, 0) &&
    ImGui::IsItemHovered(HOVERED_ALWAYS);
}

// Tell whether pointer has rested over box for as long as words beside it wait.
//   Finger leaves no pointer to rest, so no words follow its tap, as on page.
bool guiRested(float x, float y, float width, float height, float radius) {
  if (guiIsTouched()) return false;
  const Met met(0, x, y, width, height, radius);
  const ImRect box(ImVec2(x, y), ImVec2(x + width, y + height));
  if (!ImGui::IsMouseHoveringRect(box.Min, box.Max)) return false;
  return ImGui::ItemAdd(box, 0) &&
    ImGui::IsItemHovered(ImGuiHoveredFlags_DelayNormal | HOVERED_ALWAYS);
}

// Report where pointer is, in pixels of window.
float guiPointerX() { return ImGui::GetIO().MousePos.x; }
float guiPointerY() { return ImGui::GetIO().MousePos.y; }

// Say how long pointer rests before words show; zero lets scripted run wait for none.
void guiRestSeconds(float seconds) { ImGui::GetStyle().HoverDelayNormal = seconds; }

// Say whether caret blinks; scripted run holds it in view.
void guiCaretBlinks(bool is_blinking) { ImGui::GetIO().ConfigInputTextCursorBlink = is_blinking; }

// ---- Fields ----

// Hide what Dear ImGui draws of field: it keeps text, caret and selection, and shows none.
//   Its letters stand at whole sizes alone, up to 2% wider than page's, so `markByPointer` finds
//     letter under pointer.
static void pushField(const Face& face, float size, float pad_x, float pad_y) {
  if (face.font != nullptr) ImGui::PushFont(face.font, pixelsOf(face, sizeDrawn(size)));
  for (const ImGuiCol hidden : {ImGuiCol_InputTextCursor, ImGuiCol_Text, ImGuiCol_TextDisabled})
    ImGui::PushStyleColor(hidden, ImVec4(0.0f, 0.0f, 0.0f, 0.0f));
  ImGui::PushStyleVar(ImGuiStyleVar_FramePadding, ImVec2(1.0f + pad_x, 1.0f + pad_y));
  ImGui::PushStyleVar(ImGuiStyleVar_FrameBorderSize, 0.0f);
}

static void popField(const Face& face) {
  ImGui::PopStyleColor(3);
  ImGui::PopStyleVar(2);
  if (face.font != nullptr) ImGui::PopFont();
}

// Tell whether Enter has just left field that Dear ImGui takes up again on next frame.
static bool isEntered(ImGuiID id) {
  return ImGui::GetCurrentContext()->InputTextReactivateId == id;
}

static bool is_text_held = false;  // Whether what is marked this frame moves no text of field.

// Draw what field holds as browsers do: ground of what is selected, letters, then caret.
//   Ground and caret are as tall as letters. Ground goes to nearest whole pixels.
//   Caret is one pixel of layout wide, and its middle stands where next letter starts. Its width
//     and its left edge go to nearest whole pixels each, and it shows for half of each second.
//     That edge is counted from start of field, which goes to nearest whole pixel by itself.
//     It stays inside field, where text ends half pixel past it. Further out it is not drawn.
//   Text longer than field moves by no more than caret needs to show, once caret has moved, or
//     once field has less room: search does as count comes beside it.
//     It stays where it is as key or third press marks all of it, and as undo brings marks back.
//     Shorter text then moves no further than its own end, which is whole pixel.
static void drawField(ImGuiID id, int face_wanted, float size, float x, float y, float width,
                      float pad_x, float pad_y, const float* ink, const float* ink_caret,
                      const char* text) {
  const Face& face = faceOf(face_wanted);
  const char* end = endOf(text, -1);
  const float left = x + bordered(1.0f) + pad_x, top = y + bordered(1.0f) + pad_y;
  const float room = width - 2.0f * bordered(1.0f) - 2.0f * pad_x;
  const float ascent = ascentOf(face_wanted, size);
  const float height = heightOf(face_wanted, size);
  const auto upto = [&](int count) {
    return walkLetters(face, size, 0.0f, false, true, text, text + count,
                       [](const ImFontGlyph*, float, float, ImFontBaked*) {});
  };
  ImDrawList* list = listDrawn();
  ImGuiInputTextState* state = ImGui::GetInputTextState(id);
  if (ImGui::GetActiveID() != id && !isEntered(id)) state = nullptr;
  static ImGuiID id_shown = 0;  // Field whose text moved last, by how far, for caret at which byte.
  static float moved = 0.0f;
  static float room_shown = 0.0f;
  static int place_shown = 0, start_shown = 0;
  float along = left, caret_shown = -1.0f;
  ImGui::PushClipRect(ImVec2(onPixel(left), y),
                      ImVec2(onPixel(left + room), top + height + pad_y + bordered(1.0f)), true);
  if (state != nullptr) {
    const int place = ImMin(state->GetCursorPos(), (int)(end - text));
    const float caret = upto(place);
    const int start = state->HasSelection() ? state->GetSelectionStart() : place;
    if (id != id_shown || ImGui::IsItemActivated())
      moved = 0.0f, id_shown = id, place_shown = start_shown = 0;
    const float shown = onPixel(room), whole = upto((int)(end - text));
    const float pixel = 1.0f / ImGui::GetIO().DisplayFramebufferScale.x;
    const float due = (place == place_shown && start == start_shown && shown >= room_shown) ||
      is_text_held ? moved : ImClamp(moved, onPixel(caret + 0.5f) - shown, onPixel(caret - 0.5f));
    place_shown = place;
    start_shown = start;
    room_shown = shown;
    is_text_held = false;
    // Round last place down below 0.7 pixel. Rule of browser is unknown: this one gives its place
    //   for 60 of 70 texts, at five scales of screen, and one pixel off for others.
    if (due != moved) moved = ImMin(due, onPixel(whole - shown - 0.2f * pixel));
    moved = ImMax(ImMin(moved, onPixel(whole) - shown), 0.0f);
    state->Scroll.x = moved;
    along -= moved;
    if (state->HasSelection()) {
      const int first = ImMin(state->GetSelectionStart(), state->GetSelectionEnd());
      const int last = ImMax(state->GetSelectionStart(), state->GetSelectionEnd());
      const float wash[] = {accent[0], accent[1], accent[2], 0.43f};
      list->AddRectFilled(ImVec2(onPixel(along + upto(first)), top),
                          ImVec2(onPixel(along + upto(last)), top + height),
                          tint(wash, 1.0f));
    } else if (!ImGui::GetIO().ConfigInputTextCursorBlink ||
               std::fmod(ImMax(state->CursorAnim + 0.3f, 0.0f), 1.0f) < 0.5f) {
      // Clock of Dear ImGui goes back to -0.3 at each key.
      const float place_caret = onPixel(caret - moved - 0.5f);
      if (place_caret <= shown && place_caret >= -onPixel(1.0f))
        caret_shown = onPixel(left) + ImClamp(place_caret, 0.0f, shown - onPixel(1.0f));
    }
  }
  drawLine(list, face_wanted, size, 0.0f, false, true, along, top + ascent, ink, 1.0f, text, end);
  if (caret_shown >= 0.0f)
    list->AddRectFilled(ImVec2(caret_shown, top), ImVec2(caret_shown + onPixel(1.0f), top + height),
                        tint(ink_caret, 1.0f));
  ImGui::PopClipRect();
}

// Log text drawn in field, as `guiLineWrite` logs its own.
static void keepField(int face_wanted, float size, float x, float y, float pad_x, float pad_y,
                      const float* ink, const char* text) {
  if (*text == '\0') return;
  const Face& face = faceOf(face_wanted);
  const float width = walkLetters(face, size, 0.0f, false, true, text, endOf(text, -1),
                                  [](const ImFontGlyph*, float, float, ImFontBaked*) {});
  const float height = heightOf(face_wanted, size);
  const float inset = bordered(1.0f);
  if (!keepBox("text", x + inset + pad_x, y + inset + pad_y, width, height)) return;
  look_kept.appendf("%d\t%.1f\t", face_wanted, size);
  keepColour(ink, 1.0f);
  look_kept.append("\t");
  keepLetters(text, endOf(text, -1), false, true);
}

// Keep caret and what is marked where Enter finds them, as browser does.
//   Dear ImGui leaves field on Enter, takes it up again frame later, and marks all of its text.
//   Called before field is edited, then after it; answers whether Enter came one frame ago.
//   Places are bytes of one field: `is_caret_own` says that field being laid out had keyboard as
//     frame began, so they are its own.
static int caret_from = 0, caret_until = 0;
static bool is_caret_own = false;
static bool noteCaret(ImGuiID id) {
  const ImGuiInputTextState* state = ImGui::GetInputTextState(id);
  is_caret_own = state != nullptr && ImGui::GetActiveID() == id;
  if (is_caret_own) {
    caret_until = state->GetCursorPos();
    caret_from = !state->HasSelection() ? caret_until
      : state->GetSelectionStart() == caret_until ? state->GetSelectionEnd()
                                                  : state->GetSelectionStart();
  }
  return isEntered(id);
}
static void keepCaret(ImGuiID id, bool was_entered) {
  ImGuiInputTextState* state = ImGui::GetInputTextState(id);
  if (state != nullptr && (was_entered || isEntered(id)))
    state->SetSelection(caret_from, caret_until);
}

// Rules of `typing.nim`, which `controls.nim` hands over: words, and steps that undo takes back.
//   `gui.nim` defines `BYTES_TYPED`, and `panel.nim` holds that longest name fits it.
extern "C" void typedNote(ImGuiID field, const char* before, int start_before, int caret_before,
                          const char* text, int start, int caret, int edit);
extern "C" void typedClose();
extern "C" void typedMeet(ImGuiID field, const char* text);
extern "C" void typedSift();
extern "C" int typedStrike(ImGuiID field, char* text, int* start, int* caret, int stroke,
                           int is_marking);
extern "C" int typedStep(int is_back, ImGuiID* field, char* text, int* start, int* caret);
extern "C" void typedPiece(const char* text, int place, int is_pressed, int* first, int* last);

// Hold keys that text field answers by rules of browser, from their events until it is laid out.
//   Order is that of `typing.Stroke`.
//   Cost: letters of same frame go before them all, and undo waits for end of frame. So slow frame
//     that took `ctrl+Left` and then letter puts letter first.
enum StrokeKind {
  STROKE_WORD_LEFT, STROKE_WORD_RIGHT, STROKE_ERASE_LEFT, STROKE_ERASE_RIGHT, STROKE_TEXT_START,
  STROKE_TEXT_END
};
static struct { int kind; bool is_marking; } strokes_held[16];
static int strokes_count = 0;
static bool is_mark_refused = false;  // Letter came over marks, and number field refused it.
static int steps_typed = 0;  // Presses of undo in field since last frame, less those of redo.

static bool isNumberTyped();

// Tell whether field that holds keyboard has marks.
static bool isMarked() {
  const ImGuiInputTextState* state = ImGui::GetInputTextState(ImGui::GetActiveID());
  return state != nullptr && state->HasSelection();
}

// Tell whether paste brings no letter; browser takes what is marked away then too.
static bool isPastingNothing() {
  const char* text = ImGui::GetClipboardText();
  return text == nullptr || text[0] == '\0';
}

// Keep key that Dear ImGui answers otherwise than browser, and tell whether it was one.
//   Under alt, keys type letters or belong to system. macOS moves by words with other keys, which
//     Dear ImGui knows, so words stay with it there. Its command key is nothing to field elsewhere.
static bool keepStroke(const SDL_Event* event) {
  const ImGuiContext& g = *ImGui::GetCurrentContext();
  if (event->type != SDL_EVENT_KEY_DOWN || !g.IO.WantTextInput || guiIsPopupOpen()) return false;
  const SDL_Keymod held = event->key.mod;
  if ((held & SDL_KMOD_ALT) != 0) return false;
  const SDL_Keycode key = event->key.key;
  const bool is_marking = (held & SDL_KMOD_SHIFT) != 0;
  int kind = -1;
  const SDL_Keymod commanding =
    g.IO.ConfigMacOSXBehaviors ? SDL_KMOD_CTRL | SDL_KMOD_GUI : SDL_KMOD_CTRL;
  const bool is_commanding = (held & commanding) != 0;
  // Cut and copy nothing where nothing is marked, where Dear ImGui takes whole of field.
  const bool is_taking = is_commanding ? key == SDLK_X || key == SDLK_C || key == SDLK_INSERT
    : is_marking && key == SDLK_DELETE;
  if (is_taking && !isMarked()) return true;
  if ((is_commanding ? key == SDLK_V : is_marking && key == SDLK_INSERT) && isMarked() &&
      isPastingNothing()) {
    if (strokes_count < IM_ARRAYSIZE(strokes_held))
      strokes_held[strokes_count++] = {STROKE_ERASE_LEFT, false};
    return true;
  }
  if (is_commanding) {
    if (key == SDLK_Z || key == SDLK_Y) {
      steps_typed += key == SDLK_Y || is_marking ? -1 : 1;
      return true;
    }
    if (g.IO.ConfigMacOSXBehaviors) return false;
    kind = key == SDLK_LEFT ? STROKE_WORD_LEFT : key == SDLK_RIGHT ? STROKE_WORD_RIGHT
      : is_marking ? -1 : key == SDLK_BACKSPACE ? STROKE_ERASE_LEFT
      : key == SDLK_DELETE ? STROKE_ERASE_RIGHT : -1;
  } else if (key == SDLK_PAGEUP || key == SDLK_PAGEDOWN) {
    key_sought = key, is_key_alted = false;  // Caret stays, and part that field stands in scrolls.
    return true;
  } else if (!isNumberTyped()) {
    kind = key == SDLK_UP ? STROKE_TEXT_START : key == SDLK_DOWN ? STROKE_TEXT_END : -1;
  }
  if (kind < 0) return false;
  if (strokes_count < IM_ARRAYSIZE(strokes_held))
    strokes_held[strokes_count++] = {kind, is_marking};
  return true;
}

// Hold text that undo gives back to field, or that press found there, until it has keyboard.
static struct { ImGuiID id; int frame; char text[BYTES_TYPED]; int start, caret; } returned = {};

// Hold where middle button went down in field, and marks that it fell inside of, until it lifts.
//   Late once it lifted before field had keyboard.
static struct { ImGuiID id; ImVec2 point; int start, caret; bool is_late; } pasting = {};

// Undo or redo one step of typed text, once every field is laid out: it can belong to another one,
//   which then takes keyboard, as in browser.
//   Field that is laid out no longer has lost its steps, as one that page has dropped.
static void takeStep() {
  static ImGuiID id_typed = 0;
  const ImGuiID id = ImGui::GetActiveID();
  if (id != id_typed) typedClose();
  id_typed = id;
  typedSift();
  strokes_count = 0;
  if (returned.id != 0 && ImGui::GetFrameCount() - returned.frame > 6) returned.id = 0;
  if (pasting.is_late ? returned.id != pasting.id : ImGui::IsMouseReleased(2)) pasting = {};
  if (steps_typed != 0 && returned.id == 0) {
    const bool is_back = steps_typed > 0;
    steps_typed -= is_back ? 1 : -1;
    typedStep(is_back, &returned.id, returned.text, &returned.start, &returned.caret);
    returned.frame = ImGui::GetFrameCount();
  }

  // Hand keyboard to field that takes text now, where another one has it, or none.
  if (returned.id == 0 || returned.id == id || returned.frame != ImGui::GetFrameCount()) return;
  for (const Stop& stop : stops)
    if (stop.id == returned.id) {
      ImGui::ClearActiveID();
      landOn(stop);
    }
}

// Give field text that undo brings back, once it has keyboard or where `is_early`; tell whether.
static bool takeReturned(ImGuiID id, char* text, int capacity, bool is_early) {
  if (returned.id != id) return false;
  const bool is_active = ImGui::GetActiveID() == id;
  if (!is_active && !is_early) return false;
  std::snprintf(text, capacity, "%s", returned.text);
  ImGuiInputTextState* state = ImGui::GetInputTextState(id);
  if (!is_active || state == nullptr) return true;
  state->WantReloadUserBuf = true;
  state->ReloadSelectionStart = returned.start;
  state->ReloadSelectionEnd = returned.caret;
  return true;
}

// Mark what undo brings back, once field has it; Dear ImGui marks all as keyboard lands there.
static void markReturned(ImGuiID id) {
  ImGuiInputTextState* state = ImGui::GetInputTextState(id);
  if (returned.id != id || state == nullptr || ImGui::GetActiveID() != id) return;
  state->SetSelection(returned.start, returned.caret);
  caret_from = returned.start;
  caret_until = returned.caret;
  returned.id = 0;
  is_text_held = true;
}

static int frame_pasted = 0;  // Frame whose letters middle button pasted.

// Say what this frame's keys did to text, in order of `typing.Edit`.
static int editMade() {
  const ImGuiIO& io = ImGui::GetIO();
  if (frame_pasted == ImGui::GetFrameCount()) return 5;
  const bool is_whole =
    (io.KeyCtrl && (ImGui::IsKeyPressed(ImGuiKey_V) || ImGui::IsKeyPressed(ImGuiKey_X))) ||
    (io.KeyShift && (ImGui::IsKeyPressed(ImGuiKey_Insert) || ImGui::IsKeyPressed(ImGuiKey_Delete)));
  if (is_whole) return 5;
  return ImGui::IsKeyPressed(ImGuiKey_Backspace) ? 1 : ImGui::IsKeyPressed(ImGuiKey_Delete) ? 2 : 0;
}

// Tell whether person placed caret this frame, be it where it stood before.
static bool isCaretKeyed() {
  for (const ImGuiKey key : {ImGuiKey_LeftArrow, ImGuiKey_RightArrow, ImGuiKey_Home, ImGuiKey_End})
    if (ImGui::IsKeyPressed(key)) return true;
  return ImGui::IsMouseClicked(0);
}

// Read what is marked in field that is typed into: where marking began, and caret.
static void readMarks(const ImGuiInputTextState* state, int* start, int* caret) {
  *caret = state->GetCursorPos();
  *start = !state->HasSelection() ? *caret
    : state->GetSelectionStart() == *caret ? state->GetSelectionEnd() : state->GetSelectionStart();
}

// Hand what is marked to system each time that person marks, as browser does on Linux.
//   Middle button then pastes it here and in every other program.
//   Same marks made anew go too, since another program can have marked since.
//   Marks that click on number sets are left out, since script of page sets them there.
static ImGuiID id_unshared = 0;  // Field whose next marks are such.
static void keepMarked(ImGuiID id, const char* text, int start, int caret) {
#ifdef __linux__
  static struct { ImGuiID id; int start, caret; char piece[BYTES_TYPED]; } marked = {};
  if (start == caret) {
    marked = {};
    return;
  }
  const int from = ImMin(start, caret), length = ImMin(ImAbs(caret - start), BYTES_TYPED - 1);
  decltype(marked) now = {id, start, caret, ""};
  std::snprintf(now.piece, sizeof(now.piece), "%.*s", length, text + from);
  const bool is_same = id == marked.id && start == marked.start && caret == marked.caret &&
    std::strcmp(now.piece, marked.piece) == 0;
  const ImGuiIO& io = ImGui::GetIO();
  const bool is_pressed_again = ImGui::GetMouseClickedCount(0) > 1;
  const bool is_anew = ImGui::IsItemActivated() || is_pressed_again ||
    (io.KeyCtrl && !io.KeyShift && !io.KeyAlt && ImGui::IsKeyPressed(ImGuiKey_A));
  const bool is_unshared = id == id_unshared && !is_pressed_again;
  if (id == id_unshared) id_unshared = 0;
  marked = now;
  if (!is_unshared && (!is_same || is_anew)) SDL_SetPrimarySelectionText(marked.piece);
#endif
}

// Keep for undo what this frame did to text, then answer keys that were held for it.
//   `before` is text as frame found it. Answers whether key changed text.
//   Browser forgets steps of field that its page writes to, as after Escape and after step of
//     number: `is_written` says so, and `typedMeet` finds it on next frame.
//   It ends run of letters as page changes, which search does at each: `is_lone` says so.
static bool is_text_moved = false;  // Text changed since pointer was pressed in it.
static bool followKeys(ImGuiID id, const char* before, char* text, bool is_written, bool is_lone) {
  const ImGuiContext& g = *ImGui::GetCurrentContext();
  ImGuiInputTextState* state = ImGui::GetInputTextState(id);
  if (state == nullptr || ImGui::GetActiveID() != id) return false;
  int start = 0, caret = 0;
  readMarks(state, &start, &caret);
  if (ImGui::IsItemActivated() || (g.IO.KeyCtrl && ImGui::IsKeyPressed(ImGuiKey_A)))
    is_text_held = start != caret;
  if (std::strcmp(before, text) != 0) {
    if (!is_written && !ImGui::IsKeyPressed(ImGuiKey_Escape))
      typedNote(id, before, caret_from, caret_until, text, start, caret, editMade());
  } else if (start != caret_from || caret != caret_until || isCaretKeyed()) {
    typedClose();
  }
  // Letter that field refuses still takes what is marked with it, as in browser.
  //   Other letters of same paste can have taken that already, and nothing is marked then.
  if (is_mark_refused && start != caret && strokes_count == 0)
    strokes_held[strokes_count++] = {STROKE_ERASE_LEFT, false};
  is_mark_refused = false;
  bool is_changed = false;
  for (int i = 0; i < strokes_count; ++i)
    is_changed |=
      typedStrike(id, text, &start, &caret, strokes_held[i].kind, strokes_held[i].is_marking) != 0;
  if (strokes_count > 0) {
    state->SetSelection(start, caret);
    state->ReloadUserBufAndKeepSelection();
    state->CursorAnimReset();
  }
  if (is_changed) {
    // Give state new text now: field that loses keyboard before next frame writes back state's.
    is_text_moved = true;
    state->TextLen = (int)std::strlen(text);
    state->TextA.resize(ImMax(state->TextA.Size, state->TextLen + 1));
    std::memcpy(state->TextA.Data, text, state->TextLen + 1);
  }
  strokes_count = 0;
  if (is_lone) typedClose();
  keepMarked(id, text, start, caret);
  return is_changed;
}

// Hold where letters of field are drawn, and by which font face, for pointer to find them.
struct Letters { int face_wanted; float size, left, top; };

// Find gap between letters that point is nearest to, by byte.
//   Dear ImGui finds it by its own widths (`pushField`): 5 pixels off at end of longest name.
//   Above letters it is start of text, and under them its end, wherever along point stands. On
//     Windows place along line counts there too, as in browser of that system.
//   Middle of letter goes to gap after it, as Chromium 161 has it.
static int placeAt(ImVec2 point, const Letters& letters, const char* text) {
#ifndef _WIN32
  if (point.y < letters.top) return 0;
  if (point.y >= letters.top + heightOf(letters.face_wanted, letters.size))
    return (int)std::strlen(text);
#endif
  int place = 0;
  float reach = 0.0f;
  for (const char* at = text; *at != '\0';) {
    unsigned int letter = 0;
    at += ImTextCharFromUtf8(&letter, at, nullptr);
    const float next = walkLetters(faceOf(letters.face_wanted), letters.size, 0.0f, false, true,
                                   text, at, [](const ImFontGlyph*, float, float, ImFontBaked*) {});
    if (point.x - letters.left < 0.5f * (reach + next) - 1.0f / 64.0f) break;
    reach = next;
    place = (int)(at - text);
  }
  return place;
}

static int placePointed(const Letters& letters, const char* text) {
  return placeAt(ImGui::GetIO().MousePos, letters, text);
}

// Paste what was marked last at caret of field that has keyboard, once middle button lifts.
//   Button can have gone down elsewhere, since browser asks alone who has keyboard by then.
//   Press inside marks left them. Caret goes there if button lifts there too and marks still stand,
//     and else text takes place of marks.
//   Letters go in as typed ones do, so field refuses what it refuses there.
//   Pressed number that is shut opens just after button lifts, so paste waits for that.
static void pasteMarked(ImGuiID id, const Letters& letters, const char* text_field, bool is_shut) {
#ifdef __linux__
  const bool is_pressed = pasting.id == id;
  if (!ImGui::IsMouseReleased(2) && !(is_pressed && pasting.is_late)) return;
  ImGuiInputTextState* state = ImGui::GetInputTextState(id);
  if (is_shut || state == nullptr || ImGui::GetActiveID() != id) {
    if (is_pressed) pasting.is_late = returned.id == id;
    return;
  }
  int start = 0, caret = 0;
  readMarks(state, &start, &caret);
  const ImVec2 from = ImFloor(pasting.point), to = ImFloor(ImGui::GetIO().MousePos);
  if (is_pressed && start != caret && start == pasting.start && caret == pasting.caret &&
      from.x == to.x && from.y == to.y) {
    const int place = placeAt(pasting.point, letters, text_field);
    state->SetSelection(place, place);
  }
  char* text = SDL_GetPrimarySelectionText();
  typedJoin(text);
  ImGui::GetIO().AddInputCharactersUTF8(text);
  SDL_free(text);
  frame_pasted = ImGui::GetFrameCount() + 1;
  pasting = {};
#endif
}

// Answer press of right or middle button as browser does: field takes keyboard, and caret goes
//   there, unless press falls inside what is marked. Press beside field takes keyboard from it.
//   Rejected: menu that browser opens for right one, whose entries keys give too.
//   On Windows middle one does nothing: page refuses pan that it starts there.
static void pressAside(ImGuiID id, const Letters& letters, const char* text, bool is_shut) {
  pasteMarked(id, letters, text, is_shut);
#ifdef _WIN32
  const bool is_middle = false;
#else
  const bool is_middle = ImGui::IsMouseClicked(2);
#endif
  if (!ImGui::IsMouseClicked(1) && !is_middle) return;
  ImGuiInputTextState* state = ImGui::GetInputTextState(id);
  const bool is_active = state != nullptr && ImGui::GetActiveID() == id;
  const bool is_over = ImGui::IsItemHovered(HOVERED_ALWAYS);
  if (!is_over && is_active) {
    ImGui::ClearActiveID();
    ImGui::GetCurrentContext()->NavCursorVisible = false;
  }
  if (!is_over) return;
  const int place = placePointed(letters, text);
  const bool is_inside = is_active && state->HasSelection() &&
    place >= ImMin(state->GetSelectionStart(), state->GetSelectionEnd()) &&
    place <= ImMax(state->GetSelectionStart(), state->GetSelectionEnd());
  if (is_middle) {
    pasting = {id, ImGui::GetIO().MousePos, 0, 0, false};
    if (is_inside) readMarks(state, &pasting.start, &pasting.caret);
  }
  if (is_active) {
    if (!is_inside) state->SetSelection(place, place);
    return;
  }
  returned = {id, ImGui::GetFrameCount(), "", place, place};
  std::snprintf(returned.text, sizeof(returned.text), "%s", text);
}

// Mark letters by pointer, as browser does: second press takes word, and drag then goes by words.
//   Dear ImGui parts words elsewhere. Runs while button is down alone.
//   Marks begin where field holds that they do, read anew at each move: keys change text and marks
//     while button is down, and place kept from press could then fall inside letter.
//     Where they leave caret elsewhere than press fell, caret follows pointer and marks nothing.
static void markByPointer(ImGuiID id, const Letters& letters, const char* before,
                          const char* text) {
  static int first_pressed = 0, last_pressed = 0;
  static bool is_marking = false, is_by_word = false;
  const ImGuiIO& io = ImGui::GetIO();
  ImGuiInputTextState* state = ImGui::GetInputTextState(id);
  if (std::strcmp(before, text) != 0) is_text_moved = true;
  if (!io.MouseDown[0]) is_marking = false;
  if (!io.MouseDown[0] || state == nullptr || ImGui::GetActiveID() != id) return;
  const bool is_pressed = io.MouseClicked[0] && ImGui::IsItemHovered(HOVERED_ALWAYS);
  if (!is_pressed && (!is_marking || (io.MouseDelta.x == 0.0f && io.MouseDelta.y == 0.0f))) return;

  // Mark from where first press fell, or whole words, or all.
  int place = placePointed(letters, text), first = 0, last = 0;
  if (is_pressed) {
    const int count = io.MouseClickedCount[0];
    is_marking = true;
    is_text_moved = false;
    is_by_word = count == 2 && !io.KeyShift;
    // Mark on under shift from where marks of field began. Field that had no keyboard has none,
    //   and its caret goes to start, as in browser.
    first = io.KeyShift ? (is_caret_own ? caret_from : 0) : place;
    if (io.KeyShift && !is_caret_own) place = 0;
    if (is_by_word) typedPiece(text, place, 1, &first_pressed, &last_pressed);
    else if (count > 2)
      first = 0, place = (int)std::strlen(text), is_marking = false, is_text_held = true;
    if (is_by_word) state->SetSelection(first_pressed, last_pressed);
    else state->SetSelection(first, place);
  } else if (is_by_word && !is_text_moved) {
    typedPiece(text, place, 0, &first, &last);
    if (place >= first_pressed) state->SetSelection(first_pressed, ImMax(last, last_pressed));
    else state->SetSelection(last_pressed, first);
  } else if (std::strcmp(before, text) == 0) {
    // Read marks as frame found them, since Dear ImGui has dragged its own by now.
    const bool is_begun =
      caret_from != caret_until || caret_from == placeAt(io.MouseClickedPos[0], letters, text);
    state->SetSelection(is_begun ? caret_from : place, place);
  }
}

// Leave keys to 3D view where Escape has just shut field, as page's field lets go of them.
static void leaveQuietly() {
  if (ImGui::IsItemDeactivated() && ImGui::IsKeyPressed(ImGuiKey_Escape))
    ImGui::GetCurrentContext()->NavCursorVisible = false;
}

// Tell where letters of field are drawn; text longer than field moves first one left.
static Letters lettersOf(ImGuiID id, int face_wanted, float size, float x, float y, float pad_x,
                         float pad_y) {
  const bool is_active = ImGui::GetActiveID() == id;
  const ImGuiInputTextState* state = is_active ? ImGui::GetInputTextState(id) : nullptr;
  const float moved = state == nullptr ? 0.0f : state->Scroll.x;
  return {face_wanted, size, x + bordered(1.0f) + pad_x - moved, y + bordered(1.0f) + pad_y};
}

// Edit text in place, its box drawn by caller; report whether it changed.
//   Search clears on Escape, then leaves, as page's does; other field takes back what it held.
//   Text keeps clear of `room` at right end, where button of caller stands. Pointer that meets no
//     button there meets field, at end of what it shows.
bool guiFieldText(const char* id, float x, float y, float width, float height, int face_wanted,
                  float size, float pad_x, float pad_y, float radius, const float* ink,
                  const char* hint, char* buffer, int capacity, float room) {
  const Face& face = faceOf(face_wanted);
  const bool is_search = hint[0] != '\0';
  const ImVec4 faint = ImGui::GetStyle().Colors[ImGuiCol_TextDisabled];
  pushField(face, size, pad_x, pad_y);
  ImGui::SetCursorScreenPos(ImVec2(x, y));
  const ImGuiID id_field = ImGui::GetCurrentWindow()->GetID(id);
  const bool was_entered = noteCaret(id_field);
  const bool is_written = isAsked(id_field, ASK_WRITE);
  if (is_written) {
    // Let go of field that holds text of its own, and of copy that Dear ImGui keeps of it.
    if (ImGui::GetActiveID() == id_field) ImGui::ClearActiveID();
    ImGui::GetCurrentContext()->InputTextDeactivatedState.ID = 0;
    std::snprintf(buffer, capacity, "%s", asked.text);
  }
  const bool is_returned = takeReturned(id_field, buffer, capacity, true);
  if (!is_returned) typedMeet(id_field, buffer);
  char before[BYTES_TYPED];
  std::snprintf(before, sizeof(before), "%s", buffer);
  ImGuiContext& g = *ImGui::GetCurrentContext();
  const Met met(id_field, x, y, width, height, radius);
  const ImVec2 pointer = g.IO.MousePos;
  if (room > 0.0f && g.HoveredId == 0 && pointer.x >= x + width - room && pointer.x < x + width)
    g.IO.MousePos.x = x + width - room - 1.0f;
  // `|` lays field out where it was written too, which `||` would skip.
  bool is_changed = is_written | is_returned | ImGui::InputTextEx(
    id, is_search ? hint : nullptr, buffer, capacity, ImVec2(width - room, height),
    ImGuiInputTextFlags_NoUndoRedo | (is_search ? ImGuiInputTextFlags_EscapeClearsAll : 0));
  // Dear ImGui gives field asked for by program marks that it was left with, one frame later.
  ImGuiInputTextState* state = ImGui::GetInputTextState(id_field);
  if (ImGui::IsItemActivated() && state != nullptr &&
      ImGui::GetFrameCount() - frame_sought <= 2) state->SelectAll();
  keepCaret(ImGui::GetItemID(), was_entered);
  markReturned(id_field);
  const Letters letters = lettersOf(id_field, face_wanted, size, x, y, pad_x, pad_y);
  markByPointer(id_field, letters, before, buffer);
  pressAside(id_field, letters, buffer, false);
  g.IO.MousePos = pointer;
  is_changed |= followKeys(id_field, before, buffer, false, is_search);
  leaveQuietly();
  addStop(ImGui::GetItemID(), x, y, width, height, true, true);
  if (ImGui::IsItemActive() || isEntered(ImGui::GetItemID()))
    ringFocus(x, y, width, height, radius, -1.0f);
  popField(face);
  const bool is_hint = is_search && buffer[0] == '\0';
  const float* colour = is_hint ? &faint.x : ink;
  const char* text = is_hint ? hint : buffer;
  drawField(ImGui::GetItemID(), face_wanted, size, x, y, width - room, pad_x, pad_y, colour, ink,
            text);
  keepField(face_wanted, size, x, y, pad_x, pad_y, colour, text);
  return is_changed;
}

// Hold number that is typed into: which field, text it opened with, and what stands in it.
static ImGuiID number_typed = 0;
static bool is_number_fresh = false;
static double number_held = 0.0;
static char number_entered[64], number_text[64];
static char number_shown[64] = "";  // Text of field laid out last, for what is said of it.

static bool isNumberTyped() { return number_typed != 0 && ImGui::GetActiveID() == number_typed; }

// Read text of field as number, where all of it is one and finite, as page's field does.
//   Chromium 159 and 161 take `+5` and `5.` for 5 too, as C library does (run on 2026-12-28).
static bool readNumber(const char* text, double* number) {
  char* end = nullptr;
  *number = std::strtod(text, &end);
  return end != text && *end == '\0' && std::isfinite(*number);
}

// Rules that both front-ends step number by and keep its text by; see `interaction`.
extern "C" double numberStepped(double number, double step, int is_up);
extern "C" int isTextStanding(double said, double number);
extern "C" int isLetterTaken(const char* text, int length, int from, int until, int letter);

// Hold number typed into field that another number field took keyboard from, until field it was
//   typed into is laid out next: that one may stand under other one, and read nothing itself.
static struct { ImGuiID id; int frame; double number; } number_left = {0, 0, 0.0};

// Write number one step up or down from another, and tell whether step moved it.
//   Fifteen figures hold each multiple of step, and drop last bits that product adds to it.
static bool writeStepped(char* text, size_t capacity, double from, double step, bool is_up) {
  const double next = numberStepped(from, step, is_up);
  if (next == from) return false;
  std::snprintf(text, capacity, "%.15g", next);
  return true;
}

// Refuse letter that field of page refuses, and move number by one step on key up and down, and on
//   each event of wheel.
//   Cost: letters pasted at once are each held to text before them all, so `1.2.3` can land whole.
static bool is_number_stepped = false;
static int answerNumber(ImGuiInputTextCallbackData* data) {
  if (data->EventFlag == ImGuiInputTextFlags_CallbackCharFilter) {
    ImGuiContext& g = *data->Ctx;
    const ImGuiInputTextState& state = g.InputTextState;
    int from = state.GetCursorPos(), until = from;
    if (state.HasSelection()) {
      from = ImMin(state.GetSelectionStart(), state.GetSelectionEnd());
      until = ImMax(state.GetSelectionStart(), state.GetSelectionEnd());
    }
    const bool is_refused = data->EventChar > 127 ||
      !isLetterTaken(state.TextA.Data, state.TextLen, from, until, (int)data->EventChar);
    is_mark_refused |= is_refused && from != until;
    return is_refused;
  }
  char text[64];
  double from = 0.0;
  if (!readNumber(data->Buf, &from)) from = 0.0;  // Browser steps from there where text says none.
  bool is_moved = false;
  const auto step = [&](bool is_up) {
    if (!writeStepped(text, sizeof(text), from, *(const double*)data->UserData, is_up)) return;
    from = std::strtod(text, nullptr);
    is_moved = true;
  };
  for (int count = ImAbs(number_open.events); count > 0; count--) step(number_open.events > 0);
  number_open.events = 0;
  if (data->EventFlag == ImGuiInputTextFlags_CallbackHistory)
    step(data->EventKey == ImGuiKey_UpArrow);
  if (!is_moved) return 0;
  data->DeleteChars(0, data->BufTextLen);
  data->InsertChars(0, text);  // Leaves caret at end with nothing marked, as browser does.
  data->ClearSelection();
  is_number_stepped = true;
  return 0;
}

// Hold text that person gave each number field, since field of page keeps it while its number
//   stands. Field that one frame leaves out loses it, as form of page that is built anew does.
struct NumberGiven {
  ImGuiID id;
  int frame;
  double number;
  char text[64];
};
static NumberGiven numbers_given[64];  // Panel lays out 35 number fields at most.

// Find text given to field, or place for it: its own, or one that no field used longest.
static NumberGiven& numberGiven(ImGuiID id) {
  NumberGiven* oldest = &numbers_given[0];
  for (NumberGiven& given : numbers_given) {
    if (given.id == id) return given;
    if (given.frame < oldest->frame) oldest = &given;
  }
  return *oldest;
}

// Keep text of field with number that it says.
static void keepGiven(ImGuiID id, double number, const char* text) {
  NumberGiven& given = numberGiven(id);
  given.id = id;
  given.frame = ImGui::GetFrameCount();
  given.number = number;
  std::snprintf(given.text, sizeof(given.text), "%s", text);
}

// Write number in four figures, and zero with no sign, as page does.
static void writeFigures(char* text, size_t capacity, double number) {
  std::snprintf(text, capacity, "%.4g", number + 0.0);
}

// Write what field shows: text that person gave it while its number stands, else four figures.
static void writeShown(char* text, size_t capacity, ImGuiID id, double number) {
  NumberGiven& given = numberGiven(id);
  const bool is_laid = given.id == id && given.frame >= ImGui::GetFrameCount() - 1;
  if (!is_laid || !isTextStanding(given.number, number)) {
    writeFigures(text, capacity, number);
    return;
  }
  given.frame = ImGui::GetFrameCount();
  std::snprintf(text, capacity, "%s", given.text);
}

// Edit number in place, its box drawn by caller.
//   Drag along box moves number by `speed` for each pixel, once pointer has moved `pull` of them.
//     Click opens it for typing, where arrow keys move it by `step`. Page does both alike.
//   Bits of answer are typed 1, dragged 2, and left after change 4.
//   Shown to four figures, but for text that person gave (`writeShown`). Number that reader leaves
//     as it opened keeps each bit it held, since what it shows is rounded.
//   Each step of arrow key counts as left, as browser tells its page.
//   Drag starts from number shown, and gives owner each number that it shows.
int guiFieldNumber(const char* label, float x, float y, float width, float height,
                   int face_wanted, float size, float pad_x, float pad_y, float radius,
                   const float* ink, double* value, double step, double speed, float pull) {
  ImGuiContext& g = *ImGui::GetCurrentContext();
  const Face& face = faceOf(face_wanted);
  const ImGuiID id = ImGui::GetCurrentWindow()->GetID(label);
  const Met met(id, x, y, width, height, radius);
  ImGui::SetCursorScreenPos(ImVec2(x, y));
  addStop(id, x, y, width, height, true, true);
  int answer = 0;
  if (number_left.id == id) {
    if (number_left.frame >= ImGui::GetFrameCount() - 1) {
      *value = number_left.number;
      answer = 4;
    }
    number_left.id = 0;
  }
  char shown[64];
  writeShown(shown, sizeof(shown), id, *value);
  if (asked.id == id && asked.kind >= ASK_WRITE) {
    // Take number that is written or stepped to as done, and shut field that was open.
    if (asked.kind != ASK_WRITE &&
        !writeStepped(asked.text, sizeof(asked.text), std::strtod(shown, nullptr), step,
                      asked.kind == ASK_RAISE))
      std::snprintf(asked.text, sizeof(asked.text), "%s", shown);
    double written = 0.0;
    if (readNumber(asked.text, &written)) {
      *value = written;
      keepGiven(id, written, asked.text);
      std::snprintf(shown, sizeof(shown), "%s", asked.text);
      answer = 4;
      if (number_typed == id) {
        number_typed = 0;
        ImGui::ClearActiveID();
      }
    }
  }
  static bool is_number_settled = false;
  if (number_typed == id && is_number_settled) {
    // Show number that owner made of one that was left, where it made another.
    is_number_settled = false;
    number_held = *value;
    std::snprintf(number_entered, sizeof(number_entered), "%s", shown);
    if (std::strcmp(shown, number_text) != 0) {
      std::snprintf(number_text, sizeof(number_text), "%s", shown);
      caret_from = caret_until = (int)std::strlen(number_text);
      if (ImGuiInputTextState* state = ImGui::GetInputTextState(id))
        state->ReloadUserBufAndMoveToEnd();
    }
  }
  std::snprintf(number_shown, sizeof(number_shown), "%s",
                number_typed == id ? number_text : shown);
  if (returned.id != id) typedMeet(id, number_shown);
  if (number_typed == id) {
    if (is_number_fresh) ImGui::SetKeyboardFocusHere();
    pushField(face, size, pad_x, pad_y);
    const bool was_entered = noteCaret(id);
    const bool is_returned = takeReturned(id, number_text, sizeof(number_text), false);
    char before[BYTES_TYPED];
    std::snprintf(before, sizeof(before), "%s", number_text);
    is_number_stepped = false;
    number_open.window = ImGui::GetCurrentWindow()->ID;
    number_open.box = ImRect(ImVec2(x, y), ImVec2(x + width, y + height));
    number_open.frame = ImGui::GetFrameCount();
    bool is_edited = is_returned | ImGui::InputTextEx(
      label, nullptr, number_text, sizeof(number_text), ImVec2(width, height),
      ImGuiInputTextFlags_CallbackCharFilter | ImGuiInputTextFlags_AutoSelectAll |
        ImGuiInputTextFlags_CallbackHistory | ImGuiInputTextFlags_NoUndoRedo |
        (number_open.events != 0 ? ImGuiInputTextFlags_CallbackAlways : 0),
      answerNumber, &step);
    keepCaret(id, was_entered);
    markReturned(id);
    const Letters letters = lettersOf(id, face_wanted, size, x, y, pad_x, pad_y);
    markByPointer(id, letters, before, number_text);
    pressAside(id, letters, number_text, false);
    is_edited |= followKeys(id, before, number_text, is_number_stepped, false);
    leaveQuietly();
    // Escape gives back text that was entered last, where Dear ImGui gives one field opened with.
    if (ImGui::IsItemDeactivated() && ImGui::IsKeyPressed(ImGuiKey_Escape)) {
      std::snprintf(number_text, sizeof(number_text), "%s", number_entered);
      keepGiven(id, number_held, number_entered);
      *value = number_held;
      answer |= 1;
    }
    const bool is_active = ImGui::IsItemActive() || isEntered(id);
    if (is_active || is_number_fresh) ringFocus(x, y, width, height, radius, -1.0f);
    popField(face);
    drawField(id, face_wanted, size, x, y, width, pad_x, pad_y, ink, ink, number_text);
    keepField(face_wanted, size, x, y, pad_x, pad_y, ink, number_text);
    // Read text back only where it says another number than field opened with.
    double typed = 0.0;
    const bool is_number = readNumber(number_text, &typed);
    const bool is_other = is_number && std::strcmp(number_text, number_entered) != 0;
    if (is_edited) {
      *value = is_other ? typed : number_held;
      answer |= 1;
    }
    if (is_other) keepGiven(id, typed, number_text);
    else if (is_edited && is_number) keepGiven(id, number_held, number_entered);
    if (is_active) is_number_fresh = false;
    const bool is_taken = isEntered(id) && !was_entered;
    if (!is_number && (is_taken || !is_active)) {
      // Show number that still stands, since text says none.
      numberGiven(id).id = 0;
      is_number_settled = is_taken;
    }
    if ((is_taken || is_number_stepped) && is_other) {
      // Take number as done, and leave field open on it.
      *value = number_held = typed;
      std::memcpy(number_entered, number_text, sizeof(number_entered));
      is_number_settled = true;
      answer |= 4;
    }
    if (!is_active && !is_number_fresh) {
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
  if (!ImGui::ItemAdd(box, id, nullptr, ImGuiItemFlags_Inputable)) return answer;
  const bool is_reached = g.NavActivateId == id;
  bool is_over = false, is_held = false;
  const bool is_let_go = ImGui::ButtonBehavior(box, id, &is_over, &is_held, 0);
  if (ImGui::IsItemHovered(ImGuiHoveredFlags_NoNavOverride))
    ImGui::SetMouseCursor(ImGuiMouseCursor_TextInput);
  pressAside(id, lettersOf(id, face_wanted, size, x, y, pad_x, pad_y), shown, true);
  if (g.NavId == id && g.IO.NavVisible) ringFocus(x, y, width, height, radius, -1.0f);
  static bool is_dragged = false;
  static double number_dragged = 0.0;  // Hold figures that field does not show.
  static double number_told = 0.0;
  static double number_before = 0.0;  // Hold number and text that drag began on.
  static char text_before[64];
  if (is_held && g.ActiveIdIsJustActivated) {
    is_dragged = false;
    number_before = *value;
    std::snprintf(text_before, sizeof(text_before), "%s", shown);
    number_dragged = number_told = std::strtod(shown, nullptr);
  }
  if (is_held && ImGui::IsMouseDragPastThreshold(0, pull)) {
    ImGui::SetMouseCursor(ImGuiMouseCursor_ResizeEW);
    // Go on from number that owner held to its bounds, where it did.
    if (is_dragged && std::strtod(shown, nullptr) != number_told)
      number_dragged = std::strtod(shown, nullptr);
    is_dragged = true;
    if (g.IO.MouseDelta.x != 0.0f) {
      number_dragged += (double)g.IO.MouseDelta.x * speed;
      writeFigures(shown, sizeof(shown), number_dragged);
      *value = std::strtod(shown, nullptr);
      // Give text and number back whole where drag is back at start, since both can hold more.
      char figures_before[64];
      writeFigures(figures_before, sizeof(figures_before), std::strtod(text_before, nullptr));
      if (std::strcmp(shown, figures_before) == 0) {
        std::snprintf(shown, sizeof(shown), "%s", text_before);
        *value = number_before;
        keepGiven(id, number_before, text_before);
      }
      number_told = std::strtod(shown, nullptr);
      answer |= 2;
    } else {
      number_told = std::strtod(shown, nullptr);
    }
  }
  if ((is_let_go && !is_dragged) || is_reached) {
    double typed = 0.0;
    if (number_typed != 0 && readNumber(number_text, &typed) &&
        std::strcmp(number_text, number_entered) != 0)
      number_left = {number_typed, ImGui::GetFrameCount(), typed};
    number_typed = id;
    is_number_fresh = true;
    id_unshared = is_reached ? 0 : id;
    // Have text marked whole, which Dear ImGui skips for field that it typed into last.
    if (ImGuiInputTextState* state = ImGui::GetInputTextState(id)) state->ID = 0;
    number_held = *value;
    std::snprintf(number_entered, sizeof(number_entered), "%s", shown);
    std::snprintf(number_text, sizeof(number_text), "%s", shown);
  }
  const float ascent = ascentOf(face_wanted, size);
  guiLineWrite(face_wanted, size, 0.0f, false, x + bordered(1.0f) + pad_x,
               y + bordered(1.0f) + pad_y + ascent, ink,
               1.0f, shown, -1);
  return answer;
}

const char* guiNumberShown() { return number_shown; }

// Tell where marked text of field begins and ends, by byte; caret is at `until`.
//   Field that nobody types into has its caret at end.
void guiCaretLaid(int* from, int* until) {
  const ImGuiID id = guiIdLaid();
  const ImGuiInputTextState* state = ImGui::GetInputTextState(id);
  *from = *until = -1;
  if (state == nullptr || ImGui::GetActiveID() != id) return;
  *until = state->GetCursorPos();
  *from = !state->HasSelection() ? *until
    : state->GetSelectionStart() == *until ? state->GetSelectionEnd() : state->GetSelectionStart();
}

// Rules of `choosing.nim`, which `controls.nim` hands over: what is lit in open list, what its
//   field shows, and where it stands.
extern "C" void listOpen(int index, int is_pointed);
extern "C" int listLit();
extern "C" int listShown();
extern "C" void listMove(int index);
extern "C" void listPoint(int over, int is_moved, int is_pressed);
extern "C" int isListLeaving(int index, int taken);
extern "C" void listPlace(float top, float foot, float entries, float row, float edges,
                          float screen, float* top_list, float* height);
extern "C" int choiceStep(int index, int count, int step, int is_open);
extern "C" int choiceFind(int letter, double now, int index, const char* const items[], int count);

// Move choice by key: by way that `Step` counts, or to entry that letter finds.
static int stepChoice(int key, int index, const char* const items[], int count, bool is_open) {
  static const int KEYS[] = {SDLK_UP, SDLK_DOWN, SDLK_LEFT, SDLK_RIGHT, SDLK_PAGEUP, SDLK_PAGEDOWN,
                             SDLK_HOME, SDLK_END};
  for (int step = 0; step < IM_COUNTOF(KEYS); ++step)
    if (key == KEYS[step]) return choiceStep(index, count, step, is_open);
  if (key < ' ' || key >= 127) return index;
  return choiceFind(key, ImGui::GetTime(), index, items, count);
}

bool guiIsListOpen(const char* id) { return ImGui::IsPopupOpen(id); }

// Tell whether list stood open as frame began, or stands open now: it covers pointer all that time.
bool guiIsListMet() { return is_list_open || guiIsPopupOpen(); }

// Hold entries of open list as it was laid out last, for what is said of each.
struct Choice { ImGuiID id; ImRect box; };
static ImVector<Choice> choices;
ImGuiID guiChoiceLaid(int index, float* box) {
  if (index >= choices.Size) return 0;
  const ImRect& at = choices[index].box;
  box[0] = at.Min.x, box[1] = at.Min.y, box[2] = at.GetWidth(), box[3] = at.GetHeight();
  return choices[index].id;
}

// Hold how list that stands open was laid out; no more than one is open at time.
//   What is lit in it, and what its field shows, stands in `choosing.nim`.
static struct {
  ImGuiID id;          // Field that it hangs from, or 0.
  int frame;           // Frame that laid it out last, since field can go while it stands open.
  float width;         // Width of its longest entry.
  float row_most;      // Height of its tallest one.
  ImVector<float> tops;  // Top of each entry from top of first, and foot of last.
} list_open = {};
int guiChoiceShown(const char* id) {
  return list_open.id != 0 && list_open.id == ImGui::GetID(id) ? listShown() : -1;
}

// Measure line of entry as browser does, by tallest of font faces that draw its letters.
//   List of browser asks for no letters at fractions of pixel, so reach is rounded and no more.
static float measureEntry(int face_wanted, float size, const char* text, float* ascent,
                          float* descent) {
  const Face& face = faceOf(face_wanted);
  const float pixels = size * ImGui::GetCurrentContext()->CurrentPixelDensity;
  // Round plainly: `onPixel` takes hair under half for half, and 0.423 of 13 pixels is that.
  const auto rounded = [&](float reach) { return ImFloor(reach * pixels + 0.5f) * size / pixels; };
  *ascent = rounded(face.rises[0]), *descent = rounded(face.falls[0]);
  return walkLetters(face, size, 0.0f, false, false, text, endOf(text, -1),
                     [&](const ImFontGlyph* glyph, float, float, ImFontBaked*) {
    const int source = (int)glyph->SourceIdx;
    if (source == 0 || source >= IM_COUNTOF(face.rises)) return;
    *ascent = ImMax(*ascent, rounded(face.rises[source]));
    *descent = ImMax(*descent, rounded(face.falls[source]));
  });
}

// Lay out list once, as it opens: entry is as high as its line and room around it, and 24 at least.
//   Cost: walks every letter of every entry, and scene of 5040 objects has as many.
static const float PAD_ENTRY = 4.0f, HEIGHT_ENTRY = 24.0f;
static void layList(int face_wanted, float size, const char* const items[], int count) {
  list_open.tops.resize(count + 1);
  list_open.width = list_open.row_most = 0.0f;
  float top = 0.0f;
  for (int item = 0; item < count; ++item) {
    float ascent = 0.0f, descent = 0.0f;
    list_open.width =
      ImMax(list_open.width, measureEntry(face_wanted, size, items[item], &ascent, &descent));
    list_open.tops[item] = top;
    const float row =
      ImMax(onPixel(HEIGHT_ENTRY), ascent + descent + 2.0f * onPixel(PAD_ENTRY));
    list_open.row_most = ImMax(list_open.row_most, row);
    top += row;
  }
  list_open.tops[count] = top;
}

// Open list of choices at box of field that caller drew; report which was taken, -1 for none.
//   `is_wanted` opens it, and `is_pointed` says that press of pointer asks so.
//   `pad_x` is room of field left of its text, `ground` its colour, and `bar` that of scroll bar.
int guiChoose(const char* id, float x, float y, float width, float height, bool is_wanted,
              bool is_pointed, int face_wanted, float size, float pad_x, const float* ink,
              const float* ground, const float* bar, int index, const char* const items[],
              int count) {
  static const ImU32 LIT = IM_COL32(0x19, 0x67, 0xd2, 255), EDGE = IM_COL32(0x76, 0x76, 0x76, 255);
  static const float LIT_INK[4] = {1.0f, 1.0f, 1.0f, 1.0f};
  ImGuiContext& g = *ImGui::GetCurrentContext();
  const ImGuiID id_field = ImGui::GetID(id);
  const bool is_open = ImGui::IsPopupOpen(id);
  choices.resize(0);
  size = onPixel(size);  // Browser hands size of letters on to its list as whole number.

  // Take what keys reached, where list was shut by Escape or by press beside it.
  const auto shut = [&](int taken) {
    g.NavCursorVisible = !isListLeaving(index, taken);
    id_unlisted = id_field;
    list_open.id = 0;
    return taken == index ? -1 : taken;
  };
  if (list_open.id == id_field && list_open.frame < g.FrameCount - 1) list_open.id = 0;
  if (!is_open && list_open.id == id_field) return shut(listShown());

  // Answer keys of field whose list is shut.
  const bool is_keyed =
    !is_open && key_sought != 0 && g.NavCursorVisible && g.NavId == id_field;
  const int key = is_open || is_keyed ? key_sought : 0;
  const bool is_across = is_key_alted && (key == SDLK_UP || key == SDLK_DOWN);
  const bool is_opening = !is_open && (is_wanted || is_across || key == SDLK_F4);
  if (key != 0) key_sought = 0;
  if (is_keyed && !is_opening)
    return is_key_alted ? -1 : stepChoice(key, index, items, count, false);
  if (is_opening) {
    ImGui::OpenPopup(id);
    list_open.id = id_field;
    listOpen(index, is_pointed || (is_wanted && !g.NavCursorVisible));
    layList(face_wanted, size, items, count);
  }
  if (list_open.id != id_field || !ImGui::IsPopupOpen(id)) return -1;
  list_open.frame = g.FrameCount;

  // Place list under its field, or over it where more room is there; bar takes room of its own.
  const float edge = bordered(1.0f), side = 4.0f;
  const ImVec2 screen = g.IO.DisplaySize;
  if (list_open.tops.Size != count + 1) layList(face_wanted, size, items, count);
  const float whole = list_open.tops[count];
  // Browser places its list by whole pixels of layout, whatever scale of screen is.
  const float foot = ImFloor(onPixel(y + height) + 0.5f), top = ImFloor(onPixel(y) + 0.5f);
  float top_list = 0.0f, tall = 0.0f;
  listPlace(top, foot, whole, list_open.row_most, 2.0f * edge, screen.y, &top_list, &tall);
  const bool is_barred = whole + 2.0f * edge > tall + 0.5f;
  const float density = g.CurrentPixelDensity;
  const float wide = ImMin(screen.x, ImMax(onPixel(x + width) - onPixel(x),
    ImCeil(list_open.width + pad_x + 2.0f + 2.0f * edge + (is_barred ? side : 0.0f))));
  const ImVec2 corner(ImMin(onPixel(x), screen.x - wide), ImFloor(top_list * density) / density);
  const ImRect box(corner, ImVec2(corner.x + wide,
                                  onPixel(ImMin(top_list + ImCeil(tall), screen.y))));
  const ImVec2 from(ImFloor(box.Min.x), ImFloor(box.Min.y));
  ImGui::SetNextWindowPos(from, ImGuiCond_Always);
  ImGui::SetNextWindowSize(ImVec2(ImCeil(box.Max.x) - from.x, ImCeil(box.Max.y) - from.y),
                           ImGuiCond_Always);
  ImGui::PushStyleVar(ImGuiStyleVar_WindowPadding, ImVec2(0.0f, 0.0f));
  ImGui::PushStyleVar(ImGuiStyleVar_PopupBorderSize, 0.0f);
  int taken = -1;
  bool is_left = is_list_left;
  if (ImGui::BeginPopup(id, ImGuiWindowFlags_NoMove | ImGuiWindowFlags_NoScrollbar |
                            ImGuiWindowFlags_NoBackground)) {
    ImGuiWindow* window = ImGui::GetCurrentWindow();
    ImDrawList* list = window->DrawList;
    // Sheets that are laid out after this one rose over list as it opened.
    ImGui::BringWindowToDisplayFront(window);
    ImGui::SetCursorPos(ImVec2(0.0f, 0.0f));
    ImGui::Dummy(ImVec2(1.0f, whole + window->Size.y - (box.GetHeight() - 2.0f * edge)));
    const ImRect inner(ImVec2(box.Min.x + edge, box.Min.y + edge),
                       ImVec2(box.Max.x - edge, box.Max.y - edge));
    const float shown = inner.GetHeight(), right = inner.Max.x - (is_barred ? side : 0.0f);
    const float reach = ImMax(0.0f, whole - shown);
    const ImVec2 pointer = g.IO.MousePos;

    // Move what is lit by key, and bring it into view by nearest edge.
    //   Entry that shows as list opens stands at its foot, where list is longer than that.
    float scroll = ImGui::IsWindowAppearing()
      ? ImClamp(list_open.tops[listLit() + 1] - shown, 0.0f, reach) : window->Scroll.y;
    if (ImGui::IsWindowAppearing()) ImGui::SetScrollY(scroll);
    //   What opened it does nothing more in it.
    if (is_opening) is_left = false;
    else if (is_across) is_left = true;
    else if (key == SDLK_RETURN || key == SDLK_KP_ENTER) taken = listLit();
    else if (key != 0 && !is_key_alted) {
      const int moved = stepChoice(key, listLit(), items, count, true);
      if (moved != listLit()) {
        listMove(moved);
        const float at = ImMin(ImMax(scroll, list_open.tops[moved + 1] - shown),
                               list_open.tops[moved]);
        if (at != scroll) {
          stopGlide(window);
          ImGui::SetScrollY(scroll = at);
        }
      }
    }
    // Tab takes what is lit and stays on field, and next one moves on.
    if (steps_sought != 0) taken = listLit(), steps_sought = 0;

    // Say which entry pointer stands on, and take what is lit where button lifts over one.
    int over = -1;
    if (ImRect(inner.Min, ImVec2(right, inner.Max.y)).Contains(pointer))
      for (int item = 0; item < count; ++item)
        if (pointer.y < inner.Min.y - scroll + list_open.tops[item + 1]) {
          over = item;
          break;
        }
    const bool is_moved = g.IO.MouseDelta.x != 0.0f || g.IO.MouseDelta.y != 0.0f;
    listPoint(over, is_moved, ImGui::IsMouseClicked(0));
    for (int button = 0; button < 3 && !is_opening; ++button) {
      if (ImGui::IsMouseReleased(button) && over >= 0 && scrolled != window->ID)
        taken = listLit();
      if (ImGui::IsMouseClicked(button) && !box.Contains(pointer)) is_left = true;
    }

    // Draw entries that show, and bar beside them; log says where list and its field stand.
    //   Linear in entries, for as long as list stands open.
    if (keepBox("list", box.Min.x, box.Min.y, box.GetWidth(), box.GetHeight()))
      look_kept.appendf("%d\t%d\nfield\t%.1f\t%.1f\t%.1f\t%.1f\t%d\n", listLit(), count,
                        x, y, width, height, listShown());
    drawPlate(list, box.Min, box.Max, 0.0f, 0.0f, 0.0f, tint(ground, 1.0f));
    list->PushClipRect(inner.Min, ImVec2(right, inner.Max.y), true);
    bool is_entry_asked = false;
    for (int item = 0; item < count; ++item) {
      const ImRect at(ImVec2(inner.Min.x, inner.Min.y - scroll + list_open.tops[item]),
                      ImVec2(right, inner.Min.y - scroll + list_open.tops[item + 1]));
      const ImGuiID id_entry = window->GetID(item);
      choices.push_back(Choice{id_entry, at});
      if (isAsked(id_entry, ASK_PRESS)) taken = item, is_entry_asked = true;
      if (at.Max.y <= inner.Min.y || at.Min.y >= inner.Max.y) continue;
      if (keepBox("entry", at.Min.x, at.Min.y, at.GetWidth(), at.GetHeight()))
        look_kept.appendf("%d\t%s\n", item, items[item]);
      const bool is_lit = item == listLit();
      if (is_lit) drawPlate(list, at.Min, at.Max, 0.0f, 0.0f, 0.0f, LIT);
      float ascent = 0.0f, descent = 0.0f;
      measureEntry(face_wanted, size, items[item], &ascent, &descent);
      const float slack = 0.5f * (at.GetHeight() - ascent - descent);
      drawLine(list, face_wanted, size, 0.0f, false, false, at.Min.x + pad_x,
               onPixel(at.Min.y + slack) + ascent, is_lit ? LIT_INK : ink, 1.0f, items[item],
               endOf(items[item], -1));
    }
    list->PopClipRect();
    drawPlate(list, box.Min, box.Max, 0.0f, 0.0f, 1.0f, EDGE);
    if (is_barred) {
      const float length = ImMax(24.0f, shown * shown / whole);
      const float room = shown - length;
      const ImVec2 thumb(right, inner.Min.y + (reach > 0.0f ? room * scroll / reach : 0.0f));
      ImGui::SetCursorScreenPos(thumb);
      ImGui::InvisibleButton("##thumb", ImVec2(side, length));
      if (ImGui::IsItemActive() && room > 0.0f) {
        stopGlide(window);
        ImGui::SetScrollY(ImClamp(scroll + g.IO.MouseDelta.y * reach / room, 0.0f, reach));
      }
      drawPlate(list, ImVec2(right, onPixel(thumb.y)),
                ImVec2(right + side, onPixel(thumb.y + length)), 2.0f, 0.0f, 0.0f, tint(bar, 1.0f));
    }

    // Press that reader asks for beside list shuts it too, as press of pointer does.
    if (asked.kind == ASK_PRESS && !is_entry_asked && !is_opening) is_left = true;
    if (taken < 0 && is_left) taken = listShown();
    if (taken >= 0) ImGui::CloseCurrentPopup();
    ImGui::EndPopup();
  }
  ImGui::PopStyleVar(2);
  return taken < 0 ? -1 : shut(taken);
}

// ---- Sheets ----

// Begin window that draws nothing of its own, at place and size that caller gives.
//   It takes pointer over its box unless `is_passing`, and stands above each sheet begun before it.
//   `sheet` is its rank in travel of keyboard, which is order of page's document.
//   Round corner of it leaves pointer to what stands under, as 3D view.
bool guiSheetBegin(int sheet, float x, float y, float width, float height, float alpha,
                   bool is_passing, float radius) {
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
  if (!is_list_open) ImGui::BringWindowToDisplayFront(ImGui::GetCurrentWindow());
  IM_ASSERT(sheet < SHEETS_MOST && "Each sheet must have place among those with round corners.");
  sheets_round[sheet] = {ImGui::GetCurrentWindow(), x, y, width, height, radius};
  return is_shown;
}

void guiSheetEnd() {
  ImGui::End();
  ImGui::PopStyleVar(4);
}

// Hold box of part that scrolls, on whole pixels of screen: one stands open at time.
static ImVec2 scrolled_from, scrolled_until;

// Begin part of sheet that scrolls, and clips what it holds; report how far it is scrolled.
//   Each edge goes to nearest whole pixel, as browsers cut. Dear ImGui drops fraction of size, so
//     its own window reaches to whole pixels of layout around that box, and clip cuts it there.
float guiScrollBegin(const char* name, float x, float y, float width, float height) {
  scrolled_from = ImVec2(onPixel(x), onPixel(y));
  scrolled_until = ImVec2(onPixel(x + width), onPixel(y + height));
  const ImVec2 from(ImFloor(scrolled_from.x), ImFloor(scrolled_from.y));
  ImGui::SetCursorScreenPos(from);
  ImGui::BeginChild(
    name, ImVec2(ImCeil(scrolled_until.x) - from.x, ImCeil(scrolled_until.y) - from.y),
    ImGuiChildFlags_None, ImGuiWindowFlags_NoBackground | ImGuiWindowFlags_NoScrollbar);
  ImGui::PushClipRect(scrolled_from, scrolled_until, true);
  ImGui::GetWindowDrawList()->ChannelsSplit(2);
  return ImGui::GetScrollY();
}

// End it, `height` tall inside, and draw thumb that says where it stands; it scrolls by `most`.
//   Thumb is dragged where it is held, and stands beside rows, over no control.
//   `bar` takes box of thumb, as left, top, width and height; all zero where nothing scrolls.
void guiScrollEnd(float height, float most, const float* rgba, float* bar) {
  ImGuiWindow* window = ImGui::GetCurrentWindow();
  window->DrawList->ChannelsMerge();
  const float shown = scrolled_until.y - scrolled_from.y;
  ImGui::SetCursorPos(ImVec2(0.0f, 0.0f));
  ImGui::Dummy(ImVec2(1.0f, ImFloor(window->Size.y + most + 0.5f)));
  bar[0] = bar[1] = bar[2] = bar[3] = 0.0f;
  if (most > 0.0f) {
    const float length = ImMax(24.0f, shown * shown / height);
    const float room = shown - length;
    const float span = height - shown;
    const float x = scrolled_until.x - 4.0f;  // Beside pills of drawer.
    const float top = scrolled_from.y + room * ImClamp(ImGui::GetScrollY() / span, 0.0f, 1.0f);
    // Thumb is no content: it would hold scroll where rows that are gone had let it stand.
    const ImVec2 reached = window->DC.CursorMaxPos;
    ImGui::SetCursorScreenPos(ImVec2(x - 4.0f, top));
    ImGui::InvisibleButton("##thumb", ImVec2(8.0f, length));
    window->DC.CursorMaxPos = reached;
    if (ImGui::IsItemActive() && room > 0.0f) {
      stopGlide(window);
      ImGui::SetScrollY(ImGui::GetScrollY() + ImGui::GetIO().MouseDelta.y * span / room);
    }
    bar[0] = x, bar[1] = top, bar[2] = 4.0f, bar[3] = length;
    drawPlate(window->DrawList, ImVec2(x, onPixel(top)),
              ImVec2(x + 4.0f, onPixel(top + length)), 2.0f, 0.0f, 0.0f, tint(rgba, 1.0f));
  }
  ImGui::PopClipRect();
  ImGui::EndChild();
}

// Draw over rows, for heading that they pass under, until `guiPinEnd`.
void guiPinBegin() { ImGui::GetWindowDrawList()->ChannelsSetCurrent(1); }
void guiPinEnd() { ImGui::GetWindowDrawList()->ChannelsSetCurrent(0); }

// Scroll part being laid out so that content at `top` stands at its upper edge, next frame.
void guiScrollSet(float top) {
  stopGlide(ImGui::GetCurrentWindow());
  ImGui::SetScrollY(top);
}

// Scroll it by so much as rows above what shows grew; glide of it goes on from there.
void guiScrollShift(float by) {
  if (ImGui::GetCurrentWindow()->ID == id_glided) glideShift(by);
  ImGui::SetScrollY(ImGui::GetScrollY() + by);
}

} // extern "C"
