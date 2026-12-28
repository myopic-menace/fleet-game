#!/bin/bash
# Fleet: installer and updater for Steam Deck (SteamOS), Bazzite and Fedora Atomic.
#   1. "Update Fleet" on the desktop gets the newest version from GitHub (no sign-in). A newer
#      zip in ~/Downloads is used if there is one. Run from an unzipped download, it installs that.
#   2. The game always goes in the same place: ~/Games/Fleet, or with Flatpak Steam
#      ~/.var/app/com.valvesoftware.Steam/Fleet. Saves are never touched.
#   3. Steam's library keeps one entry with its artwork. Steam closes for a moment for that.
# Options:  --flatpak | --native (which Steam)   --no-steam (files only)   <zip or folder> (install that)
set -euo pipefail

SELF="$(readlink -f "$0")"
HERE="$(dirname "$SELF")"
FLATPAK_ID="com.valvesoftware.Steam"
FLATPAK_HOME="$HOME/.var/app/$FLATPAK_ID"
MODE=""
DO_STEAM=1
PICK=""
REPO="myopic-menace/fleet-game"
eval "$(sed -n '/^# -* asking GitHub/,$p' "$SELF")"   # those functions are at the end, see "Room"
for a in "$@"; do
  case "$a" in
    --flatpak) MODE="flatpak" ;;
    --native) MODE="native" ;;
    --no-steam) DO_STEAM=0 ;;
    -h|--help) sed -n '2,8p' "$SELF"; exit 0 ;;
    *) PICK="$a" ;;
  esac
done

say() { printf '%s\n' "$*"; }
die() { say ""; say "Fleet was not installed: $*"; pause_if_window; exit 1; }
pause_if_window() {
  # When started by double-clicking, keep the window open long enough to read it.
  if [ -n "${FLEET_LAUNCHED_FROM_DESKTOP:-}" ] && [ -t 0 ]; then
    read -r -p "Press Enter to close this window. " _ || true
  fi
}

if [ -z "$MODE" ]; then
  MODE="native"
  if [ ! -d "$HOME/.local/share/Steam" ] && [ ! -d "$HOME/.steam/steam" ] \
     && command -v flatpak >/dev/null 2>&1 && flatpak info "$FLATPAK_ID" >/dev/null 2>&1; then
    MODE="flatpak"
  fi
fi
if [ "$MODE" = "flatpak" ]; then
  # Flatpak Steam runs in a sandbox and cannot see ~/Games, so the game goes inside Steam's own folder.
  DEST="$FLATPAK_HOME/Fleet"
  STEAM_ROOT="$FLATPAK_HOME/.local/share/Steam"
else
  DEST="$HOME/Games/Fleet"
  STEAM_ROOT="$HOME/.local/share/Steam"
  [ -d "$STEAM_ROOT" ] || STEAM_ROOT="$(readlink -f "$HOME/.steam/steam" 2>/dev/null || echo "$STEAM_ROOT")"
fi

# ---------- 1. find the newest download ----------
version_of_zip() { basename "$1" | sed -n 's/^Fleet-\([0-9][0-9.]*[0-9]\)-Linux.*\.zip$/\1/p'; }
version_of_dir() { [ -f "$1/README.txt" ] && head -n1 "$1/README.txt" | sed -n 's/^FLEET \([0-9][0-9.]*\).*/\1/p' || true; }

INSTALLED_VER="$(version_of_dir "$DEST")"
CHECKED=""
SRC=""        # what to install: a zip or a folder holding Fleet.x86_64
SRC_VER=""
if [ -n "$PICK" ]; then
  [ -e "$PICK" ] || die "$PICK does not exist."
  SRC="$(readlink -f "$PICK")"
  if [ -d "$SRC" ]; then
    [ -f "$SRC/Fleet.x86_64" ] || [ -f "$SRC/Fleet/Fleet.x86_64" ] || die "$SRC has no Fleet.x86_64 in it."
    [ -f "$SRC/Fleet.x86_64" ] || SRC="$SRC/Fleet"
    SRC_VER="$(version_of_dir "$SRC")"
  else
    SRC_VER="$(version_of_zip "$SRC")"
  fi
else
  BEST="" ; BEST_VER="" ; BEST_TIME=0
  consider() {  # path version
    local t; t=$(stat -c %Y "$1" 2>/dev/null || echo 0)
    if [ -z "$BEST" ]; then BEST="$1"; BEST_VER="$2"; BEST_TIME=$t; return; fi
    local top; top=$(printf '%s\n%s\n' "${BEST_VER:-0}" "${2:-0}" | sort -V | tail -n1)
    if [ "${2:-0}" != "${BEST_VER:-0}" ] && [ "$top" = "${2:-0}" ]; then
      BEST="$1"; BEST_VER="$2"; BEST_TIME=$t
    elif [ "${2:-0}" = "${BEST_VER:-0}" ] && [ "$t" -gt "$BEST_TIME" ]; then
      BEST="$1"; BEST_VER="$2"; BEST_TIME=$t   # same version downloaded twice: take the newer file
    fi
  }
  shopt -s nullglob nocaseglob
  for z in "$HOME"/Downloads/Fleet*Linux*.zip "$HOME"/Desktop/Fleet*Linux*.zip; do
    consider "$z" "$(version_of_zip "$z")"
  done
  shopt -u nullglob nocaseglob
  # the folder this script was unzipped with, unless it is the installed copy itself
  if [ -f "$HERE/Fleet.x86_64" ] && [ "$(readlink -f "$HERE")" != "$(readlink -f "$DEST" 2>/dev/null || echo "$DEST")" ]; then
    consider "$HERE" "$(version_of_dir "$HERE")"
  fi
  SRC="$BEST"; SRC_VER="$BEST_VER"
  if [ "$(readlink -f "$HERE")" = "$(readlink -f "$DEST")" ]; then newest_from_github; fi
fi

if [ -z "$SRC" ]; then
  if [ -f "$DEST/Fleet.x86_64" ]; then
    nothing_new
  else
    die "no Fleet-<version>-Linux.zip found in ~/Downloads."
  fi
fi

# ---------- 2. install over the old version ----------
mkdir -p "$DEST"
if [ -n "$SRC" ]; then
  say "Installing Fleet ${SRC_VER:-} from: $SRC"
  STAGE=""
  if [ -d "$SRC" ]; then
    FROM="$SRC"
  else
    STAGE="$(mktemp -d "${TMPDIR:-/tmp}/fleet-install.XXXXXX")"
    trap 'rm -rf "$STAGE" "$DEST/.download"' EXIT
    if command -v python3 >/dev/null 2>&1; then
      python3 -c 'import sys, zipfile; zipfile.ZipFile(sys.argv[1]).extractall(sys.argv[2])' "$SRC" "$STAGE" \
        || die "the zip could not be read. It may still be downloading, or be damaged: download it again."
    elif command -v unzip >/dev/null 2>&1; then
      unzip -q "$SRC" -d "$STAGE" || die "the zip could not be read. Download it again."
    elif command -v bsdtar >/dev/null 2>&1; then
      bsdtar -xf "$SRC" -C "$STAGE" || die "the zip could not be read. Download it again."
    else
      die "this system has no tool to open a zip (python3, unzip or bsdtar)."
    fi
    FROM="$(dirname "$(find "$STAGE" -name Fleet.x86_64 -type f | head -n1)")"
    [ -f "$FROM/Fleet.x86_64" ] || die "the zip has no Fleet.x86_64 in it."
  fi
  if [ "$(readlink -f "$FROM")" != "$(readlink -f "$DEST")" ]; then
    # Copy beside the old file, then swap, so a failed copy never leaves a broken game.
    cp -f "$FROM/Fleet.x86_64" "$DEST/.Fleet.x86_64.new" || die "it could not be copied. Is the disk full?"
    chmod +x "$DEST/.Fleet.x86_64.new"
    mv -f "$DEST/.Fleet.x86_64.new" "$DEST/Fleet.x86_64"
    if [ -d "$FROM/steam-art" ]; then rm -rf "$DEST/steam-art"; cp -r "$FROM/steam-art" "$DEST/steam-art"; fi
    [ -f "$FROM/README.txt" ] && cp -f "$FROM/README.txt" "$DEST/README.txt"
    [ -f "$FROM/LICENSES.txt" ] && cp -f "$FROM/LICENSES.txt" "$DEST/LICENSES.txt"
    [ -f "$FROM/install-fleet.sh" ] && new_updater "$FROM/install-fleet.sh"
  fi
fi

# Room. Updaters from before this one copy the new file over themselves while they run, and bash then
# reads on from byte 6553 of it. That has to be in these lines: keep them there, and use nothing below
# that those updaters didn't have.
###################################################################################################
###################################################################################################
###################################################################################################

[ -f "$DEST/update-fleet.sh" ] || cp -f "$SELF" "$DEST/update-fleet.sh"
chmod +x "$DEST/Fleet.x86_64" "$DEST/update-fleet.sh"
INSTALLED_VER="$(version_of_dir "$DEST")"

# ---------- menu entries and the desktop "Update Fleet" ----------
APPS="$HOME/.local/share/applications"
mkdir -p "$APPS"
cat > "$APPS/fleet.desktop" <<EOD
[Desktop Entry]
Type=Application
Name=Fleet
Comment=Fly escort for a carrier
Exec="$DEST/Fleet.x86_64"
Path=$DEST
Icon=$DEST/steam-art/icon.png
Categories=Game;
Terminal=false
EOD
cat > "$APPS/fleet-update.desktop" <<EOD
[Desktop Entry]
Type=Application
Name=Update Fleet
Comment=Get the newest version from GitHub
Exec=env FLEET_LAUNCHED_FROM_DESKTOP=1 bash "$DEST/update-fleet.sh"
Icon=$DEST/steam-art/icon.png
Categories=Game;
Terminal=true
EOD
chmod +x "$APPS/fleet.desktop" "$APPS/fleet-update.desktop"
DESKTOP_DIR="$(command -v xdg-user-dir >/dev/null 2>&1 && xdg-user-dir DESKTOP 2>/dev/null || echo "$HOME/Desktop")"
if [ -d "$DESKTOP_DIR" ] && [ "$DESKTOP_DIR" != "$HOME" ]; then
  cp -f "$APPS/fleet-update.desktop" "$DESKTOP_DIR/Update Fleet.desktop"
  chmod +x "$DESKTOP_DIR/Update Fleet.desktop"
  command -v gio >/dev/null 2>&1 && gio set "$DESKTOP_DIR/Update Fleet.desktop" metadata::trusted true 2>/dev/null || true
fi

say ""
say "Fleet ${INSTALLED_VER:-} is installed in: $DEST"

# ---------- 3. one Steam entry, with its artwork ----------
steam_running() { pgrep -x steam >/dev/null 2>&1 || pgrep -x steam.sh >/dev/null 2>&1; }
steam_cmd() {
  if [ "$MODE" = "flatpak" ]; then flatpak run "$FLATPAK_ID" "$@"; else steam "$@"; fi
}
STEAM_DONE=0
if [ "$DO_STEAM" = "1" ] && [ -d "$STEAM_ROOT/userdata" ] && command -v python3 >/dev/null 2>&1; then
  WAS_RUNNING=0
  if steam_running; then
    WAS_RUNNING=1
    say "Closing Steam for a moment to update its library (it starts again by itself)..."
    steam_cmd -shutdown >/dev/null 2>&1 &
    for _ in $(seq 1 60); do steam_running || break; sleep 1; done
    if steam_running; then
      say "Steam did not close, so the library was left as it is. Close Steam and run this again."
    fi
  fi
  if ! steam_running; then
    if python3 - "$STEAM_ROOT" "$DEST" <<'PYEOF'
import os, sys, struct, zlib, shutil, re, glob

steam_root, dest = sys.argv[1], sys.argv[2]
NAME = "Fleet"
exe = '"%s"' % os.path.join(dest, "Fleet.x86_64")
start_dir = '"%s"' % dest
art = os.path.join(dest, "steam-art")

# --- binary VDF (shortcuts.vdf): 0x00 map, 0x01 string, 0x02 int32, 0x07 uint64, 0x08 end ---
def read_vdf(data):
    pos = 0
    def cstr():
        nonlocal pos
        end = data.index(b"\0", pos)
        s = data[pos:end].decode("utf-8", "replace")
        pos = end + 1
        return s
    def read_map():
        nonlocal pos
        items = []
        while True:
            t = data[pos]; pos += 1
            if t == 8:
                return items
            key = cstr()
            if t == 0:
                items.append([t, key, read_map()])
            elif t == 1:
                items.append([t, key, cstr()])
            elif t == 2:
                items.append([t, key, struct.unpack_from("<i", data, pos)[0]]); pos += 4
            elif t == 3:
                items.append([t, key, struct.unpack_from("<f", data, pos)[0]]); pos += 4
            elif t == 7:
                items.append([t, key, struct.unpack_from("<Q", data, pos)[0]]); pos += 8
            else:
                raise ValueError("unknown field type %d" % t)
    return read_map()

def write_vdf(items):
    out = bytearray()
    for t, key, val in items:
        out.append(t); out += key.encode() + b"\0"
        if t == 0: out += write_vdf(val)
        elif t == 1: out += val.encode() + b"\0"
        elif t == 2: out += struct.pack("<i", val)
        elif t == 3: out += struct.pack("<f", val)
        elif t == 7: out += struct.pack("<Q", val)
    out.append(8)
    return bytes(out)

def get(entry, key, default=None):
    for t, k, v in entry:
        if k.lower() == key.lower():
            return v
    return default

def put(entry, t, key, val):
    for item in entry:
        if item[1].lower() == key.lower():
            item[0], item[2] = t, val
            return
    entry.append([t, key, val])

def is_fleet(entry):
    name = (get(entry, "AppName") or "").strip().lower() # other games may share the name, so the file decides
    target = (get(entry, "Exe") or "").lower()
    return "/fleet.x86_64" in target or (name == "fleet" and target.rstrip('"').endswith("/fleet.desktop"))

def users():
    # Prefer the account that signed in last; fall back to every account on this machine.
    root = os.path.join(steam_root, "userdata")
    ids = [d for d in os.listdir(root) if d.isdigit() and d != "0"]
    try:
        text = open(os.path.join(steam_root, "config", "loginusers.vdf"), encoding="utf-8", errors="replace").read()
        for sid, body in re.findall(r'"(\d{17})"\s*\{([^}]*)\}', text):
            if re.search(r'"MostRecent"\s*"1"', body):
                acc = str(int(sid) - 76561197960265728)
                if acc in ids:
                    return [acc]
    except OSError:
        pass
    return ids

ART = {"p.png": "cover.png", ".png": "header.png", "_hero.png": "hero.png", "_logo.png": "logo.png"}
changed = False
for uid in users():
    cfg = os.path.join(steam_root, "userdata", uid, "config")
    os.makedirs(cfg, exist_ok=True)
    path = os.path.join(cfg, "shortcuts.vdf")
    root = [[0, "shortcuts", []]]
    if os.path.exists(path) and os.path.getsize(path) > 0:
        root = read_vdf(open(path, "rb").read())
    shortcuts = get(root, "shortcuts")
    if shortcuts is None:
        shortcuts = []; root.append([0, "shortcuts", shortcuts])
    fleets = [e[2] for e in shortcuts if e[0] == 0 and is_fleet(e[2])]
    others = [e[2] for e in shortcuts if not (e[0] == 0 and is_fleet(e[2]))]
    # Keep the Fleet entry played most recently (its play time and controller settings stay);
    # drop the rest, with the artwork that was saved for them.
    keep = max(fleets, key=lambda e: get(e, "LastPlayTime", 0) or 0) if fleets else []
    grid = os.path.join(cfg, "grid")
    for e in fleets:
        if e is keep: continue
        old = get(e, "appid")
        if old is not None:
            for f in glob.glob(os.path.join(grid, "%d*" % (old & 0xffffffff))):
                if re.fullmatch(r"%d(p|_hero|_logo)?\.(png|jpg|json)" % (old & 0xffffffff), os.path.basename(f)):
                    os.remove(f)
    appid = get(keep, "appid")
    if appid is None or appid == 0:
        appid = (zlib.crc32((exe + NAME).encode()) | 0x80000000)
        appid = appid - (1 << 32) if appid >= 1 << 31 else appid
    put(keep, 2, "appid", appid)
    put(keep, 1, "AppName", NAME)
    put(keep, 1, "Exe", exe)
    put(keep, 1, "StartDir", start_dir)
    put(keep, 1, "icon", os.path.join(art, "icon.png"))
    put(keep, 1, "LaunchOptions", get(keep, "LaunchOptions", "") or "")
    for t, key, default in [(2, "IsHidden", 0), (2, "AllowDesktopConfig", 1), (2, "AllowOverlay", 1),
                            (2, "OpenVR", 0), (2, "LastPlayTime", 0), (1, "ShortcutPath", ""),
                            (1, "FlatpakAppID", "")]:
        if get(keep, key) is None:
            put(keep, t, key, default)
    if get(keep, "tags") is None:
        keep.append([0, "tags", []])
    entries = others + [keep]
    root = [[0, "shortcuts", [[0, str(i), e] for i, e in enumerate(entries)]]]
    if os.path.exists(path):
        shutil.copy2(path, path + ".before-fleet")
    tmp = path + ".tmp"
    with open(tmp, "wb") as f:
        f.write(write_vdf(root))
    os.replace(tmp, path)
    os.makedirs(grid, exist_ok=True)
    u = appid & 0xffffffff
    for suffix, src in ART.items():
        if os.path.exists(os.path.join(art, src)):
            shutil.copyfile(os.path.join(art, src), os.path.join(grid, "%d%s" % (u, suffix)))
    removed = len(fleets) - 1 if fleets else 0
    print("Steam library: one Fleet entry%s, artwork set." %
          (" (removed %d extra)" % removed if removed > 0 else ""))
    changed = True
sys.exit(0 if changed else 3)
PYEOF
    then STEAM_DONE=1
    fi
  fi
  if [ "$WAS_RUNNING" = "1" ] && ! steam_running; then
    say "Starting Steam again..."
    if [ "$MODE" = "flatpak" ]; then
      setsid nohup flatpak run "$FLATPAK_ID" </dev/null >/dev/null 2>&1 &
    else
      setsid nohup steam </dev/null >/dev/null 2>&1 &
    fi
  fi
fi

say ""
if [ "$STEAM_DONE" = "1" ]; then
  say "Fleet is in your Steam library under Non-Steam, with its artwork."
  say "On a Steam Deck: go back to Gaming Mode and look in Library > Non-Steam."
elif [ "$DO_STEAM" = "1" ]; then
  say "Steam's library was not changed (Steam was not found, or it would not close)."
  say "To add it by hand once: Steam > Games > Add a Non-Steam Game > Browse > $DEST/Fleet.x86_64"
fi
say "Controller: the default gamepad layout is right; do not use a keyboard template."
say ""
if [ "$MODE" = "flatpak" ]; then
  say "Saves (from Steam): $FLATPAK_HOME/.local/share/godot/app_userdata/Fleet"
else
  say "Saves: $HOME/.local/share/godot/app_userdata/Fleet"
fi
say "Updates never touch your saves."
say "Next time: double-click \"Update Fleet\" on the desktop. It gets the newest version by itself."
pause_if_window
exit 0

# ---------- asking GitHub (loaded at the top) ----------
newer() { [ "$1" != "$2" ] && [ "$(printf '%s\n%s\n' "${1:-0}" "${2:-0}" | sort -V | tail -n1)" = "$1" ]; }  # is $1 newer than $2?

newest_from_github() {
  # An older zip still lying in Downloads must never take the game back a version.
  if [ -n "$SRC" ] && ! newer "$SRC_VER" "$INSTALLED_VER"; then SRC=""; SRC_VER=""; fi
  say "Looking for a newer version of Fleet on GitHub..."
  local latest zip
  # This address leads to the newest release's own page, whose name ends in its version.
  latest="$(curl -sS --max-time 30 -o /dev/null -w '%{redirect_url}' "https://github.com/$REPO/releases/latest" 2>/dev/null \
    | sed -n 's|.*/releases/tag/v\([0-9][0-9.]*\)$|\1|p')" || true
  [ -n "$latest" ] || return 0
  CHECKED=1
  newer "$latest" "$INSTALLED_VER" || return 0
  [ -z "$SRC" ] || newer "$latest" "$SRC_VER" || return 0
  zip="Fleet-$latest-Linux.zip"
  say "Downloading Fleet $latest (you have ${INSTALLED_VER:-an unknown version})..."
  rm -rf "$DEST/.download"; mkdir -p "$DEST/.download"
  trap 'rm -rf "$DEST/.download"' EXIT
  if curl -fL --progress-bar --retry 3 --connect-timeout 30 --speed-limit 1000 --speed-time 60 \
      -o "$DEST/.download/$zip" "https://github.com/$REPO/releases/download/v$latest/$zip"; then
    SRC="$DEST/.download/$zip"; SRC_VER="$latest"
  elif [ -z "$SRC" ]; then
    die "the download stopped before it was done. Your game is still there as it was (${INSTALLED_VER:-?}). Check the internet connection and the free space, then try again."
  fi
}

nothing_new() {
  if [ -n "$CHECKED" ]; then
    say "You already have the newest version, ${INSTALLED_VER:-?}."
  else
    say "GitHub couldn't be reached, so nothing was changed. You still have ${INSTALLED_VER:-?}."
    say "Check the internet connection and try again."
  fi
  # Steam only has to be closed when the game isn't in its library yet.
  if [ "$DO_STEAM" = "0" ] || grep -qsF "$DEST/Fleet.x86_64" "$STEAM_ROOT"/userdata/*/config/shortcuts.vdf; then
    pause_if_window
    exit 0
  fi
}

new_updater() {  # a new file in the old one's place: bash may still be reading the old one
  cp -f "$1" "$DEST/.update.new" && mv -f "$DEST/.update.new" "$DEST/update-fleet.sh"
}
