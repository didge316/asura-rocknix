#!/bin/bash
# AsuraWrath.sh — Asura's Wrath (asuras-wrath-recomp / ReXGlue) launch script.
#
# Dual-mode:
#   PortMaster    — a control.txt is found: get_controls, gptokeyb hotkeys,
#                   $sdl_controllerconfig, pm_platform_helper/pm_finish.
#   ES/standalone — ROCKNIX EmulationStation: sway focus loop, XDG/wayland env
#                   defaults, no gptokeyb (ES/runemu own the lifecycle).
# Shared: GAMEDIR = the asura/ folder next to this script, the env block
# (XWayland video driver, shader cache, launcher.cfg, overlay kill-switches)
# and the first-run install. CFW/device notes in README.md; porting gotchas
# in the PORTING-RUNBOOK.md of the workspace this came from.
#
# First-run setup only:  ./AsuraWrath.sh --install-only

XDG_DATA_HOME=${XDG_DATA_HOME:-$HOME/.local/share}

SCRIPT_DIR=$(cd "$(dirname "$0")" && pwd)
GAMEDIR="$SCRIPT_DIR/asura/"
CONFDIR="$GAMEDIR/conf/"
# Migrate saves from the pre-Packaging deploy layout ($GAMEDIR/data).
[ -d "$GAMEDIR/data" ] && [ ! -d "$CONFDIR" ] && mv "$GAMEDIR/data" "$CONFDIR"
mkdir -p "$CONFDIR"
cd "$GAMEDIR" || exit 1

# --- PortMaster control folder (optional) -------------------------------------
controlfolder=""
for d in /opt/system/Tools/PortMaster /opt/tools/PortMaster \
         "$XDG_DATA_HOME/PortMaster" /roms/ports/PortMaster; do
  if [ -d "$d" ]; then controlfolder="$d"; break; fi
done

PM_MODE=0
if [ -n "$controlfolder" ] && [ -f "$controlfolder/control.txt" ]; then
  PM_MODE=1
  source "$controlfolder/control.txt"
  [ -f "${controlfolder}/mod_${CFW_NAME}.txt" ] && source "${controlfolder}/mod_${CFW_NAME}.txt"
  get_controls
else
  # ROCKNIX/ES standalone: sway + wayland defaults when launched over ssh or ES.
  export XDG_RUNTIME_DIR=${XDG_RUNTIME_DIR:-/var/run/0-runtime-dir}
  export WAYLAND_DISPLAY=${WAYLAND_DISPLAY:-wayland-1}
  export SWAYSOCK=${SWAYSOCK:-$XDG_RUNTIME_DIR/sway-ipc.0.sock}
  pm_message() { echo "$@"; }
  pm_finish() { :; }
fi

# --- log -----------------------------------------------------------------------
> "$GAMEDIR/log.txt" && exec > >(tee "$GAMEDIR/log.txt") 2>&1

# --- environment -----------------------------------------------------------------
# Saves/config/logs stay in the port dir (survives system updates).
export XDG_DATA_HOME="$CONFDIR"
# $GAMEDIR first in the dlopen search order: shadows ROCKNIX's system-wide
# /usr/lib/librenderdoc.so with our zero-symbol stub, so rexglue's
# CreateIfConnected() finds no RENDERDOC_GetAPI and the RenderDoc capture
# overlay ("Capturing Vulkan. Frame: N...") never hooks in. The dlopen call
# site lives in librexruntime.so, which has no RUNPATH, so a bare $ORIGIN
# stub in the port dir would be skipped by the search order.
export LD_LIBRARY_PATH="$GAMEDIR:$GAMEDIR/libs.aarch64:$LD_LIBRARY_PATH"
export SDL_GAMECONTROLLERCONFIG="${SDL_GAMECONTROLLERCONFIG:-$sdl_controllerconfig}"
# Overlay kill-switches: MangoHud (runemu wraps ports in /usr/bin/mangohud when
# rocknix.mangohud.enabled) and the RenderDoc loader-json path.
export DISABLE_MANGOHUD=1
export DISABLE_VULKAN_RENDERDOC_CAPTURE_1_44=1
# Cross-platform shader cache (upstream release asset; format v11).
export MANTRA_SHADER_CACHE="$GAMEDIR/mantra_shaders.mshc"
# Game-side fullscreen: sway's `fullscreen enable` on the XWayland con reports
# success but the SDL X11 client reverts it; the game's own cvar does it right.
export ASURA_LAUNCHER_CONFIG="$GAMEDIR/launcher.cfg"
[ -f "$GAMEDIR/launcher.cfg" ] || printf 'fullscreen=true\n' > "$GAMEDIR/launcher.cfg"
# rexglue's wayland presenter deadlocks on unmapped surfaces (zero-area retry
# with no resize event => no swapchain => no first buffer => never mapped).
# X11/XWayland reports geometry immediately. Prefer it when an X display exists.
if [ -z "$SDL_VIDEODRIVER" ] && [ -S /tmp/.X11-unix/X0 ]; then
  export DISPLAY=${DISPLAY:-:0.0}
  export SDL_VIDEODRIVER=x11
fi

# --- first-run install ------------------------------------------------------------
UPSTREAM="https://github.com/PauloUbirajara/asuras-wrath-recomp/releases/download/v0.4.11"
MSHC_SHA256="87ee6dc969914d758519ea7fab95244e7bf6f1395357fe1bcf8bec4bf9b7e32d"
PAYLOAD_SHA256="c732dba64197d6d037bb8af20472d3f792eeb71deb37688d51a7239494c2f589"

fetch() { # fetch <url> <dest>
  if command -v wget >/dev/null 2>&1; then
    wget -q -O "$2" "$1"
  else
    curl -fsSL -o "$2" "$1"
  fi
}

install_data() {
  pm_message "Asura's Wrath: first-run setup..."
  if [ ! -f "$GAMEDIR/mantra_shaders.mshc" ]; then
    pm_message "Downloading mantra_shaders.mshc (490 MB) from the upstream release..."
    fetch "$UPSTREAM/mantra_shaders.mshc" "$GAMEDIR/mantra_shaders.mshc" || return 1
    echo "$MSHC_SHA256  $GAMEDIR/mantra_shaders.mshc" | sha256sum -c - || return 1
  fi
  if [ ! -f "$GAMEDIR/asura_wrath" ]; then
    pm_message "Downloading the linux-aarch64 payload (55 MB)..."
    fetch "$UPSTREAM/asuras-wrath-recomp-f8dd791-linux-aarch64.tar.gz" \
          "$GAMEDIR/payload.tar.gz" || return 1
    echo "$PAYLOAD_SHA256  $GAMEDIR/payload.tar.gz" | sha256sum -c - || return 1
    tar -xzf "$GAMEDIR/payload.tar.gz" -C "$GAMEDIR" --strip-components=1 || return 1
    rm -f "$GAMEDIR/payload.tar.gz"
  fi
  if [ ! -f "$GAMEDIR/extracted/default.xex" ]; then
    iso=$(find "$GAMEDIR" /roms -maxdepth 2 -iname "*asura*.iso" 2>/dev/null | head -1)
    if [ -n "$iso" ] && command -v extract-xiso >/dev/null 2>&1; then
      pm_message "Extracting $iso..."
      mkdir -p "$GAMEDIR/extracted"
      (cd "$GAMEDIR/extracted" && extract-xiso "$iso") || return 1
    else
      pm_message "No game data yet. Either drop an Asura's Wrath ISO in this folder"
      pm_message "(with extract-xiso available), or copy an extract-xiso extraction"
      pm_message "(default.xex + BCGame/) to $GAMEDIR/extracted/"
    fi
  fi
  return 0
}

if [ "$1" = "--install-only" ]; then
  install_data && touch "$GAMEDIR/.installed"
  exit $?
fi

if [ ! -f "$GAMEDIR/.installed" ]; then
  if [ ! -f "$GAMEDIR/mantra_shaders.mshc" ] || [ ! -f "$GAMEDIR/asura_wrath" ] \
     || [ ! -f "$GAMEDIR/extracted/default.xex" ]; then
    install_data && touch "$GAMEDIR/.installed"
  fi
fi

# --- sway focus (standalone mode) ---------------------------------------------------
# The XWayland con has app_id=None; match on the title the game sets. The
# first map can take ~15 s (shader cache load), hence the poll loop.
if [ "$PM_MODE" = 0 ] && [ -n "$SWAYSOCK" ]; then
  (
    for _ in $(seq 1 40); do
      sleep 2
      if swaymsg '[title~"(?i)asura_wrath"] focus' >/dev/null 2>&1; then
        swaymsg '[title~"(?i)asura_wrath"] fullscreen enable' >/dev/null 2>&1
        break
      fi
    done
  ) &
fi

# --- launch ---------------------------------------------------------------------------
if [ "$PM_MODE" = 1 ]; then
  $GPTOKEYB "$GAMEDIR/asura_wrath" &
  pm_platform_helper "$GAMEDIR/asura_wrath"
fi

"$GAMEDIR/asura_wrath" --launcher=false --game_data_root="$GAMEDIR/extracted"

if [ "$PM_MODE" = 1 ]; then
  pm_finish
fi