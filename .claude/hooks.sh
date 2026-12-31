#!/bin/sh
# Run one koch hook subcommand with pinned compiler on PATH.
#   Build koch first where its source moved.
#   not Nim because hook command is what puts compiler on PATH before any Nim can run, and
#   git runs its hooks as executable scripts (`.githooks/`), which call back into this file.
#   Pin is read from overseer's nimble file, so it is stated once (CURATOR.md duty 8).
#   Toolchain lands in cache knoller resolves each pin from (`compilers.nim` there), so hook,
#     koch and knoller share one toolchain for each pin.
#   Tarball is linux_x64; other platform with `nim` already on PATH falls through, and one
#   without it fails loudly at build rather than silently at every hook.
#   Tarball unpacks beside folder of pin, and moves in once whole, as `compilers.nim` does.
#     Download that stops early can hold compiler and lack its library, which no start repairs.
#     Of two starts at once, first one moves its tree in, and second one drops its own.
#     Start that is killed leaves its tree, which start after one hour removes.
#   Cost: folder of pin with no compiler is replaced, and file or link kept there goes with it.
#   Cost: digest that nim-lang.org publishes is unread here, so swapped tarball passes.
#   `binaries/` is ignored by git, so built koch never reaches overseer or repository.
#   Binary keeps key beside it: object ids of koch, its flags, nimble file and source of overseer,
#   of knoller, which overseer imports by path, of crier, which both import by path, of bouncer,
#   which knower imports by path, and of knower and tallier, which overseer imports by path, at
#   HEAD.
#   Commit, merge or switch of branch that moves one builds again before hook runs, so no hook
#   runs checker older than checkout holds.
#   Key reads HEAD and never working tree, so edit in progress builds nothing until committed.
#     Koch of merge in second tree is keyed on same paths (`merge.nim`), so path added to one
#     key is added to other (Article II.9).
#   Trap: `rev-parse` prints first path HEAD lacks back as given, then stops. Knoller comes
#     after overseer, then crier, then bouncer, then knower, then tallier, then `koch.nims`,
#     newest last, each source before its nimble file, so older branch keeps stable key and no
#     path that exists is dropped from it.
#   Build writes beside binary, then renames, so no hook runs half-written file. Directory lock
#   lets one build run while concurrent hook runs binary it finds; lock older than ten minutes
#   is one that killed build left.
#   Cost: one `git rev-parse` per hook, and 7 to 12 seconds of build where key moved.
#     Build with no cache takes 26 seconds, near 30 that Claude Code gives hook of prompt.
#     So settings give that hook 600, as they give `start`, and as each other one has by default.
#   Cost: binary built from tree with uncommitted edits keeps them under key of HEAD.
#   Cost: checker bug committed in this checkout reaches next hook; checker work in worktree
#     leaves hooks of main checkout as they were.
set -eu

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
PIN="$(sed -n 's/.*requires "nim == \(.*\)".*/\1/p' "$ROOT/curator/overseer/overseer.nimble")"
CACHE="${KNOLLER_NIM_DIR:-$HOME/.cache/knoller/nim}/$PIN"
export PATH="$CACHE/bin:$PATH"
BINARY="$ROOT/binaries/koch"
KEY="$(git -C "$ROOT" rev-parse HEAD:koch.nim HEAD:koch.nim.cfg \
  HEAD:curator/overseer/overseer.nimble HEAD:curator/overseer/src \
  HEAD:curator/knoller/src HEAD:curator/knoller/knoller.nimble \
  HEAD:curator/crier/src HEAD:curator/crier/crier.nimble \
  HEAD:curator/bouncer/src HEAD:curator/bouncer/bouncer.nimble \
  HEAD:curator/knower/src HEAD:curator/knower/knower.nimble \
  HEAD:contributor/common/tallier/src HEAD:contributor/common/tallier/tallier.nimble \
  HEAD:koch.nims 2>/dev/null |
  tr '\n' ' ')"

if [ "$1" = start ]; then
  if ! command -v nim >/dev/null 2>&1; then
    # Refuse here alone, so no other hook does.
    : "${PIN:?should stand in curator/overseer/overseer.nimble}"
    FRESH="$CACHE.fetching.$$"
    find "${CACHE%/*}" -maxdepth 1 -name "$PIN.fetching.*" -mmin +60 -exec rm -rf {} + \
      2>/dev/null || true
    mkdir -p "$FRESH"
    if curl -sSL "https://nim-lang.org/download/nim-$PIN-linux_x64.tar.xz" |
      tar xJ -C "$FRESH" --strip-components=1; then
      [ -x "$CACHE/bin/nim" ] || rm -rf "$CACHE"
      mv -T "$FRESH" "$CACHE" 2>/dev/null || rm -rf "$FRESH"  # Other start moved its own in.
    else
      rm -rf "$FRESH"
      echo "Download of Nim $PIN should unpack whole; next start fetches it again." >&2
      exit 1
    fi
  fi
  if [ -n "${CLAUDE_ENV_FILE:-}" ]; then
    echo "export PATH=\"$CACHE/bin:\$PATH\"" >> "$CLAUDE_ENV_FILE"
  fi
fi

# Build where binary is absent or its key is not HEAD's; failed build keeps binary it had.
if [ ! -x "$BINARY" ] || { [ -n "$KEY" ] && [ "$KEY" != "$(cat "$BINARY.key" 2>/dev/null)" ]; }
then
  mkdir -p "$ROOT/binaries"
  find "$ROOT/binaries" -maxdepth 1 -name .lock -mmin +10 -exec rmdir {} \; 2>/dev/null || true
  if mkdir "$ROOT/binaries/.lock" 2>/dev/null; then
    if (cd "$ROOT" && nim c --hints:off -o:"binaries/koch.$$" koch.nim >/dev/null) &&
      mv -f "$ROOT/binaries/koch.$$" "$BINARY"; then
      printf '%s\n' "$KEY" > "$BINARY.key"
      rmdir "$ROOT/binaries/.lock"
    else
      rm -f "$ROOT/binaries/koch.$$"
      rmdir "$ROOT/binaries/.lock"
      [ "$1" != start ] || exit 1
    fi
  fi
fi

if [ -x "$BINARY" ]; then
  exec "$BINARY" hook "$1" --root:"$ROOT"
fi
cd "$ROOT" && exec nim r --hints:off koch hook "$1"
