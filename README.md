# Asura's Wrath

Asura's Wrath (Capcom / CyberConnect2, 2012), the cel-shaded QTE brawler where
a god of wrath walks the twelve chapters of his revenge — **statically
recompiled from Xbox 360 PowerPC to C++23** with [asuras-wrath-recomp][recomp]
(ReXGlue) and rendered natively on Vulkan by the in-repo **mantra** renderer.
No emulation layer: the game's own code, the game's own assets.

This package is the PortMaster-shape port (launcher script + `asura/` port
directory) as deployed on a **Retroid Pocket Flip 2 / ROCKNIX** (Adreno 650,
Turnip, glibc 2.44, Vulkan 1.3): widescreen 1920×1080, native Bink movie
decoding, 30 fps cap, controller via SDL gamecontrollerdb, saves in the port
directory.

## Notes

- **First run installs the payload.** The binaries are *not* in this repo:
  `AsuraWrath.sh` downloads the upstream linux-aarch64 release (55 MB) and the
  cross-platform mantra shader cache (490 MB), sha256-verified, on first
  launch (or `./AsuraWrath.sh --install-only`). Pre-stage manually if you
  prefer.
- **Game data is user-supplied.** The extracted Xbox 360 disc (`default.xex` +
  `BCGame/`, ~6.6 GB) goes in `asura/extracted/`. Drop an ISO in `asura/` with
  `extract-xiso` on PATH and the script extracts it for you; or extract on a
  PC and copy the folder. A byte-verified rip reference (two independent rips,
  sha256 `b94db72a…87fd423`) is documented in the source workspace.
- **X11/XWayland on purpose.** rexglue's wayland presenter deadlocks on
  unmapped surfaces (zero-area swapchain retry with no resize event); the
  script picks `SDL_VIDEODRIVER=x11` whenever an X display exists. On X11
  CFWs this is a no-op.
- **No overlays.** `DISABLE_MANGOHUD=1` (ROCKNIX wraps ports in mangohud) and
  a zero-symbol `librenderdoc.so` stub shadowing ROCKNIX's system-wide
  RenderDoc (see `asura/licenses/LICENSES.md`).
- **Fullscreen is game-side.** The game's `fullscreen` cvar (`launcher.cfg`);
  sway's `fullscreen enable` is reverted by the SDL X11 client.
- Shader cache is cross-platform (format v11, 27 285 shaders); ~5 draws miss
  it and compile on first use (upstream cosmetic).
- Tested: ROCKNIX (Flip 2, Adreno 650 / Turnip). Vulkan 1.3 and glibc ≥ 2.38
  required; SDL3 is statically linked, so nothing else is needed on-device.

## Controls

Standard Xbox layout (game uses SDL gamecontrollerdb; remap in the launcher's
**Controls › Setup**, saved as `controller_mappings.txt`):

| Button | Action |
|---|---|
| Left stick | Move / reticle |
| A | Jump / recover after being hit |
| B | Attack (hold: dash attack, dive attack in air) |
| X | Fire / rapid fire |
| Y | Heavy attack / special on downed enemy |
| LB | Lock-on |
| LT | Unlimited mode |
| RB | Evade |
| RT | Burst |
| Right stick | Camera (click: reset) |
| START | Pause |
| BACK | Skip movie |

## Install

1. Put this package under `/roms/ports/` (script + `asura/` side by side), or
   let PortMaster install it.
2. First launch: payload + shader cache download automatically.
3. Game data: ISO in `asura/` (with extract-xiso) or extracted folder in
   `asura/extracted/`.
4. Play. Saves land in `asura/conf/`.

## Compile

The payload is upstream's release build; cross-compile your own with:

```
git clone --recursive https://github.com/PauloUbirajara/asuras-wrath-recomp
cd asuras-wrath-recomp
./tools/setup_linux_arm64_cross.sh   # noble sysroot, clang-20/lld-20
./build.sh --arm64                   # cmake preset linux-arm64-release-cross
```

## Thanks

- **Paulo Ubirajara** — for [asuras-wrath-recomp][recomp], the recompilation
  itself, and the aarch64 release builds without which this port wouldn't
  exist.
- **Tom Clay** — ReXGlue, the recompilation framework.
- **hedge-dev and contributors** — XenosRecomp.
- **Ben Vanik and the Xenia contributors** — the lineage this all grows from.
- **Capcom / CyberConnect2** — for Asura's Wrath.

[recomp]: https://github.com/PauloUbirajara/asuras-wrath-recomp

## Licenses

See [`asura/licenses/`](asura/licenses/): MIT (recomp), BSD-3 (ReXGlue),
MIT (XenosRecomp), LGPL 2.1 (FFmpeg Bink decoders), zlib (SDL3),
Apache-2.0-with-LLVM-exception (libdxcompiler), GPL-2.0 (extract-xiso, tool
only), plus our RenderDoc shadow stub.