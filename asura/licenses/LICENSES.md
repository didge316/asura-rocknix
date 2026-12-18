# Licenses

Everything shipped by, or linked into, the port. Full texts in this folder;
component → file map below. The game data itself (the extracted Xbox 360 ISO:
`default.xex` + `BCGame/`) is **not shipped** — the user supplies it from a disc
they own — so it carries no license file here.

| Component | Shipped as | License | File |
|---|---|---|---|
| asuras-wrath-recomp (game recomp, mantra renderer, UI, launcher) | `asura_wrath` binary, `assets/`, `mantra_shadergen` | MIT (c) 2026 Paulo Ubirajara | `asuras-wrath-recomp-LICENSE` |
| ReXGlue runtime (thirdparty/rexglue, statically linked) | inside `librexruntime.so` | BSD-3-Clause (Tom Clay; derived from Xenia, (c) 2022 Ben Vanik and Xenia contributors) | `rexglue-LICENSE` |
| XenosRecomp (build-time codegen only, not shipped at runtime) | — | MIT (c) 2025 hedge-dev and contributors | `XenosRecomp-LICENSE` |
| FFmpeg decoders (`libavcodec/bink.c`, `binkdsp.c`, `blockdsp.c`, `hpeldsp.c` and their deps, compiled from the ReXGlue SDK's vendored FFmpeg tree) | statically linked into `asura_wrath` | LGPL 2.1+ (FFmpeg default license; the Bink decoder files are LGPL) | `ffmpeg-LGPL-2.1` |
| SDL3 (statically linked; video/input/gamepad) | inside `asura_wrath` | zlib | `SDL3-LICENSE.txt` |
| libdxcompiler.so (DirectXShaderCompiler, LLVM) | `libdxcompiler.so` | Apache-2.0 WITH LLVM-exception | `libdxcompiler-LLVM-LICENSE.txt` |
| librenderdoc.so (**our** zero-symbol shadow stub, not RenderDoc — see note below) | `librenderdoc.so` | same MIT as the port (original file) | this file |
| extract-xiso (game-data extraction tool; runs on the host or device, not linked) | user-run tool | GPL-2.0 (see upstream `LICENSE.TXT`) | `extract-xiso-LICENSE.txt` |

## The RenderDoc stub

ROCKNIX ships `/usr/lib/librenderdoc.so` plus an implicit Vulkan layer json for
it. rexglue's `RenderDocAPI::CreateIfConnected()` dlopens `"librenderdoc.so"`
with the desktop assumption *"if RenderDoc is not attached the load fails"* —
true on a desktop (the library lives in the RenderDoc install dir, not the
system path), false on ROCKNIX: it loads, and the library self-installs the
capture layer, painting a `Capturing Vulkan. Frame: N…` overlay over the game.
Our port dir therefore carries a **valid, zero-symbol aarch64 shared object**
named `librenderdoc.so`, and the launch script puts `$GAMEDIR` first in
`LD_LIBRARY_PATH` (checked before the cache/system dirs; a bare `$ORIGIN` stub
would be skipped because the dlopen call site lives in `librexruntime.so`,
which has no RUNPATH). `Load()` then succeeds, `RENDERDOC_GetAPI` is absent,
`CreateIfConnected()` returns nullptr, and the real library is never touched.
`DISABLE_VULKAN_RENDERDOC_CAPTURE_1_44=1` is exported as belt-and-braces for
the loader-json path.

## FFmpeg

Only the decoder files above are compiled in (the SDK's libavcodec/libavutil
builds leave the Bink decoder out). They are LGPL; the build links them
statically into `asura_wrath`. Source tree: the ReXGlue SDK's
`thirdparty/FFmpeg` (read-only), license text copied from there
(`COPYING.LGPLv2.1`).