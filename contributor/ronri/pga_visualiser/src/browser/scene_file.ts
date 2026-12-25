// Scene file download and upload; not Nim because these reach browser APIs Nim's JS backend does
//   not express.
//   Presentation alone: every join, meet, pick, drag and camera move is computed by
//   bridge, compiled from same modules desktop draws through (Article II.9).
//   Concatenated into page in order `tools/build.nim` names; see its `SCRIPTS`.

/* ---------------------------------------------------------------------- */
/* Scene save/load: pack and parse exact `.pgascene` binary format         */
/* `scene.nim`'s own doc comment documents (magic/version/basis-count/     */
/* object-count/per-object ink+visible+label+16 float64+radius), so build    */
/* saves loads on desktop build and vice versa. Packing lives             */
/* here rather than in Nim, since `DataView` already does exactly this     */
/* natively -- see `bridge.nim`'s own doc comment.                */
/* ---------------------------------------------------------------------- */

function saveScene(e: Event) {
  nimBeginAct(Act.Save, e.timeStamp);
  // Creation order, not handle order: version-3 file promises its sequence is order.
  //   scene was built in, and removed-then-re-added object sits in reused handle
  //   well before objects that predate it. Loading walks sequence back one object at
  //   time, so writing handle order here would replay construction that never happened.
  const handles = nimSceneHandlesCreated();
  const count_basis = nimBasisCount();
  // Labels go out as UTF-8 bytes, which is what format holds and what `scene.nim`.
  //   writes: derived label carries operator notation (`a ∧ b`, `a ∨ b`, `a ⊖ b`), and
  //   JavaScript string's own `.length` counts UTF-16 units while `charCodeAt` truncated to
  //   byte throws away everything above U+00FF. Both together wrote shorter length than
  //   bytes that followed, so every object after first non-ASCII label parsed from
  //   wrong offset. Measured: `a ⊖ b` came back on desktop as `a` and replacement
  //   glyph.
  const encoder = new TextEncoder();
  const objects = handles.map((handle) => ({
    ink: nimObjectInk(handle),
    visible: nimObjectVisible(handle),
    label: encoder.encode(nimObjectLabel(handle)),
    coefficients: nimObjectCoefficients(handle),
    radius: nimObjectRadius(handle),
  }));

  let size = 4 + 1 + 1 + 4;
  for (const object of objects) size += 1 + 1 + 1 + object.label.length + count_basis * 8 + 8;

  const buffer = new ArrayBuffer(size);
  const view = new DataView(buffer);
  let offset = 0;
  // Magic and version come from `scene.nim` through bridge, never from literals here:
  //   version was literal `1` and stayed one through format's bump to 2, so this
  //   build stamped every file it saved with version its own content was not.
  const magic = nimSceneMagic();
  for (let i = 0; i < magic.length; i++) {
    view.setUint8(offset, magic.charCodeAt(i));
    offset += 1;
  }
  view.setUint8(offset, nimSceneVersion()); offset += 1;
  view.setUint8(offset, count_basis); offset += 1;
  view.setUint32(offset, objects.length, true); offset += 4;

  for (const object of objects) {
    view.setUint8(offset, object.ink); offset += 1;
    view.setUint8(offset, object.visible ? 1 : 0); offset += 1;
    view.setUint8(offset, object.label.length); offset += 1;
    for (const byte of object.label) { view.setUint8(offset, byte); offset += 1; }
    for (let i = 0; i < count_basis; i++) {
      view.setFloat64(offset, object.coefficients[i] ?? 0, true);
      offset += 8;
    }
    view.setFloat64(offset, object.radius, true); offset += 8;
  }

  deliverFile(
    new Blob([buffer], { type: 'application/octet-stream' }),
    nimWording(Wording.NameFileScene) + nimSceneExtension(),
    'application/octet-stream',
    nimSceneReadyMessage(objects.length),
  );
  // File is built and handed on here. What host or share sheet then asks is reader's own time.
  nimFinishAct(Act.Save);
}

// Refusal of file, whose message is sentence of catalogue that reader is shown.
//   Any other error is this page's own fault: reader is told file could not be read, and
//   console keeps what went wrong for whoever works on it.
class SceneUnread extends Error {}

function loadSceneFile(file: File, ms_from: number) {
  nimBeginAct(Act.Load, ms_from);
  const reader = new FileReader();
  reader.onload = async () => {
    try {
      const read = reader.result;
      if (!(read instanceof ArrayBuffer)) throw new Error('Reader gave no bytes.');
      toast(parseAndLoadScene(isZip(read) ? await sceneInZip(read) : read, file.name));
      startAfresh(); // nimSceneClear() inside already cleared hover.
    } catch (error) {
      if (error instanceof SceneUnread) { toast(error.message); return; }
      console.error(error);
      toast(nimFileUnreadMessage(file.name));
    } finally {
      nimFinishAct(Act.Load);
    }
  };
  reader.onerror = () => toast(nimFileUnreadMessage(file.name));
  reader.readAsArrayBuffer(file);
}

// Signature every zip opens with, and no scene file does: scene's own magic comes first there.
const SIGNATURE_ZIP_LOCAL = 0x04034B50;
const SIGNATURE_ZIP_CENTRAL = 0x02014B50;
const SIGNATURE_ZIP_END = 0x06054B50;

function isZip(buffer: ArrayBuffer): boolean {
  return buffer.byteLength >= 4 && new DataView(buffer).getUint32(0, true) === SIGNATURE_ZIP_LOCAL;
}

async function sceneInZip(buffer: ArrayBuffer): Promise<ArrayBuffer> {
  // First scene file inside zip: host's save wraps scene in one (`download.saveThroughHost`),
  //   and reader's own system may pack it again, compressed.
  //   Central directory is read, not local headers: local header may leave its sizes to
  //   descriptor after data, and central one never does.
  const view = new DataView(buffer);
  const extensions = nimSceneExtensionsRead().split(',');
  let end = buffer.byteLength - 22;
  while (end >= 0 && view.getUint32(end, true) !== SIGNATURE_ZIP_END) end -= 1;
  if (end < 0) throw new SceneUnread(nimWording(Wording.NoteZipDirectory));
  const count = view.getUint16(end + 10, true);
  let entry = view.getUint32(end + 16, true);
  for (let i = 0; i < count && entry + 46 <= buffer.byteLength; i += 1) {
    if (view.getUint32(entry, true) !== SIGNATURE_ZIP_CENTRAL) break;
    const method = view.getUint16(entry + 10, true);
    const size_packed = view.getUint32(entry + 20, true);
    const length_name = view.getUint16(entry + 28, true);
    const local = view.getUint32(entry + 42, true);
    const name = new TextDecoder().decode(new Uint8Array(buffer, entry + 46, length_name));
    entry += 46 + length_name + view.getUint16(entry + 30, true) + view.getUint16(entry + 32, true);
    if (!extensions.some((extension) => name.toLowerCase().endsWith(extension))) continue;
    if (local + 30 > buffer.byteLength) break;
    const start = local + 30 + view.getUint16(local + 26, true) + view.getUint16(local + 28, true);
    const packed = buffer.slice(start, start + size_packed);
    if (method === 0) return packed;
    if (method === 8 && typeof DecompressionStream !== 'undefined') {
      const stream = new Blob([packed]).stream()
        .pipeThrough(new DecompressionStream('deflate-raw'));
      return new Response(stream).arrayBuffer();
    }
    throw new SceneUnread(nimWording(Wording.NoteZipPacked));
  }
  throw new SceneUnread(nimWording(Wording.NoteZipScene));
}

function parseAndLoadScene(buffer: ArrayBuffer, path: string) {
  const view = new DataView(buffer);
  if (buffer.byteLength < 10) throw new SceneUnread(nimFileForeignMessage(path));
  let offset = 0;
  // Both expectations come from `scene.nim` through bridge, for reason `saveScene`.
  //   above gives: literal here is exactly what drifted out of step with format.
  //   Each magic read is as long as one this build writes, and bridge says which it takes.
  const length_magic = nimSceneMagic().length;
  let magic = '';
  for (let i = 0; i < length_magic; i++) magic += String.fromCharCode(view.getUint8(i));
  offset = length_magic;
  if (!nimSceneReadsMagic(magic)) throw new SceneUnread(nimFileForeignMessage(path));
  // *range* through bridge, not this build's own writing version: every version.
  //   ever written stays readable, and which those are is `scene.isSceneVersionReadable`'s
  //   answer rather than pair of literals here to fall out of step with it.
  const version = view.getUint8(offset); offset += 1;
  if (!nimSceneReadsVersion(version)) throw new SceneUnread(nimFileVersionMessage(path));
  const count_basis_file = view.getUint8(offset); offset += 1;
  const count_basis_here = nimBasisCount();
  if (count_basis_file !== count_basis_here) throw new SceneUnread(nimFileBasisMessage(path));
  const count_object = view.getUint32(offset, true); offset += 4;
  if (count_object > nimSceneCapacity()) {
    throw new SceneUnread(nimFileFullMessage(path, count_object));
  }

  const parsed = [];
  for (let i = 0; i < count_object; i++) {
    if (offset + 3 > buffer.byteLength) {
      throw new SceneUnread(nimFileCutMessage(path, i, FilePart.Object));
    }
    const ink = view.getUint8(offset); offset += 1;
    const visible = view.getUint8(offset) !== 0; offset += 1;
    const length_label = view.getUint8(offset); offset += 1;
    if (offset + length_label > buffer.byteLength) {
      throw new SceneUnread(nimFileCutMessage(path, i, FilePart.Label));
    }
    // Decoded as UTF-8, for reason `saveScene` gives: byte-per-character would read.
    //   every operator in derived label as two or three Latin-1 characters of noise.
    const label = new TextDecoder().decode(
      new Uint8Array(buffer, offset, length_label),
    );
    offset += length_label;
    if (offset + count_basis_here * 8 > buffer.byteLength) {
      throw new SceneUnread(nimFileCutMessage(path, i, FilePart.Geometry));
    }
    const coefficients = new Array(count_basis_here);
    for (let b = 0; b < count_basis_here; b++) {
      coefficients[b] = view.getFloat64(offset, true);
      offset += 8;
    }
    // Radius only where file's version wrote one; which versions did is Nim's rule.
    //   Older file's objects take theirs from upgrade chain, so value passed is moot.
    let radius = nimDefaultRadius();
    if (nimSceneHasRadius(version)) {
      if (offset + 8 > buffer.byteLength) {
        throw new SceneUnread(nimFileCutMessage(path, i, FilePart.Radius));
      }
      radius = view.getFloat64(offset, true);
      offset += 8;
    }
    // Versions 5 and 6 wrote byte saying whether point shone; skipped, since nothing
    //   reads it any more. Which versions is Nim's rule, as radius above.
    if (nimSceneHasShine(version)) {
      if (offset + 1 > buffer.byteLength) {
        throw new SceneUnread(nimFileCutMessage(path, i, FilePart.Shine));
      }
      offset += 1;
    }
    // Asked here, before live scene is touched, so refused file leaves scene and open edit.
    if (!nimSceneTakes(version, ink, visible, label, coefficients, radius)) {
      throw new SceneUnread(nimFileInkMessage(path, i));
    }
    parsed.push({ ink, visible, label, coefficients, radius });
  }

  nimSceneClear();
  // In file order, which from version 3 on is order objects were built: each is.
  //   stamped to appear beat after last, so scene replays its own construction.
  //   Version rides along because older file's palette ordinals mean something
  //   else; mapping is Nim's, not this parser's.
  //   One clock reading for whole arrival, taken before loop: read per object it
  //   would creep forward by however long parsing took, which is stagger nobody chose.
  const arrived = now();
  for (const object of parsed) {
    nimSceneAddRaw(
      version, object.ink, object.visible, object.label, object.coefficients, object.radius,
      count_object, arrived,
    );
  }
  nimSceneLoaded();
  return nimFileLoadedMessage(path, count_object);
}
