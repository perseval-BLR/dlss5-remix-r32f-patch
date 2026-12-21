# dlss5-bridge — RTX Remix R32_SFLOAT depth fix

[![Buy me a coffee](https://img.shields.io/badge/Buy_me_a_coffee-Boosty-F15F2C?logo=boosty&logoColor=white)](https://boosty.to/perseval/donate) [![Support the project](https://img.shields.io/badge/Support_the_project-Boosty-F15F2C?logo=boosty&logoColor=white)](https://boosty.to/perseval)

A minimal patch for [NIGos/dlss5-bridge](https://github.com/NIGos/dlss5-bridge) v1.3.0
that makes the Vulkan mirror work with **RTX Remix** games. The same fix is
submitted upstream as [PR #21](https://github.com/NIGos/dlss5-bridge/pull/21)
(against current main, where the exposure texture is already mirrored natively).

## The problem

RTX Remix hands NGX its depth as a **colour image in `R32_SFLOAT`**
(`VkFormat 100`, aspect `COLOR`). The stock bridge only accepted real depth
formats (`D32_SFLOAT` 126, `D24_UNORM_S8_UINT` 129, `D32_SFLOAT_S8_UINT` 130)
and bailed out with `the mirror does nothing` — so the DLSS 5 Neural Rendering
add-on never received a depth texture and no NR pass ran.

## The fix

15 lines in `src/vkmirror.inc`:

- accept `VkFormat 100` (`R32_SFLOAT`) as a valid depth slot;
- copy it with `CmdCopyImageToBuffer` and barrier it with the **COLOR** aspect
  instead of DEPTH (a DEPTH barrier on a colour image is invalid);
- the bytes are already `R32_FLOAT`, so the same shared-texture path as
  `D32_SFLOAT` applies — no unpack, no conversion.

The patched add-on is prebuilt in `build/dlss5-bridge.addon64` (built with
MSVC, `/O2 /MT /std:c++17`). The full source is in `src/` and rebuilds with a
single `cl` command — see `src/BUILD.txt` (MSVC only, no Vulkan SDK needed).

Also required for Remix games, in `dlss5-bridge.cfg`:

```
flags=67
```

(`3` game flags | `0x40` AutoExposure — without it the mirror dies on the
exposure texture, which the build does not mirror.)

## Quick reference — which game needs what

| | **Half-Life 2 RTX** | **Painkiller RTX** |
| --- | --- | --- |
| Remix version | 0.13 | 0.15 |
| RenoDX | v4.7 (works) | **v4.5 (required — v4.7 hangs)** |
| Ray Reconstruction | **must be OFF** | can stay ON |
| Frame Generation | keep OFF | **keep OFF** (breaks overlay + NR) |
| Opacity Micromap | — | **OFF** (frees ~5 GB VRAM) |
| Vulkan layer | `VK_LAYER_reshade_hl2` | `VK_LAYER_reshade_pk` |
| Launcher | `scripts\hl2rtx_dlss5.bat` | `scripts\painkiller_dlss5.bat` |

Both games: patched `dlss5-bridge.addon64` from `build\` + `flags=67` in
`dlss5-bridge.cfg` + launch **only** via the bat (plain `.exe` = no env vars =
no ReShade layer).

## Verified on

| Game | Remix | RenoDX | Result |
| --- | --- | --- | --- |
| Half-Life 2 RTX | 0.13 | v4.7 | full NR, `feature 18 evaluation succeeded (count=60+)` |
| Painkiller RTX | 0.15 | v4.5 | NR running (`count=60`, `workset pool exhausted: 0`) |

## Installation

> **Requires:** RTX 50-series GPU, NVIDIA driver 616.56+, the leaked
> `nvngx_dlssnr.dll` 310.8.0, and a DLSS 5 Neural Rendering add-on
> (e.g. RenoDX `renodx-dlss5.addon64`). This repo only patches the bridge —
> it does not ship the NVIDIA DLLs.

### Half-Life 2 RTX (Remix 0.13)

1. In `bin\.trex` (next to `hl2.exe`'s `bin` folder), replace
   `dlss5-bridge.addon64` with the one from `build\`.
2. Make sure `dlss5-bridge.cfg` contains `flags=67` (and `vk_mirror=1`).
3. **Ray Reconstruction must be OFF** (`rtx.enableRayReconstruction = False` in
   the Remix menu) — otherwise the SR feature is not created.
4. ReShade must load as an isolated Vulkan layer (env-gated, e.g.
   `VK_LAYER_reshade_hl2`), launched via `scripts\hl2rtx_dlss5.bat` — a plain
   `.exe` launch does not set the env vars, so no layer, no ReShade menu.
5. Launch via the bat. In-game: **Home** — ReShade menu, **F6** — NR on/off,
   **Alt+X** — Remix menu. Do **not** enable Frame Generation in Remix.

### Painkiller RTX (Remix 0.15)

1. In `Bin\.trex`, replace `dlss5-bridge.addon64` with the one from `build\`.
2. `dlss5-bridge.cfg`: `flags=67`, `vk_mirror=1`.
3. **RenoDX v4.5 is required** — v4.7 hangs with `workset pool exhausted`
   after 1 frame (its GPU-fence recycling does not flush under Remix 0.15).
4. **Frame Generation must stay OFF** (`rtx.dlfg.enable = False`) — it breaks
   the ReShade overlay and NR.
5. **Opacity Micromap OFF** (`rtx.opacityMicromap.enable = False`) — frees
   ~5 GB VRAM.
6. Ray Reconstruction can stay ON (unlike HL2 RTX, the SR feature is created
   anyway).
7. Launch via `scripts\painkiller_dlss5.bat` (env-gated layer
   `VK_LAYER_reshade_pk`).

## What was blocking, in order (the "onion layers")

1. Ray Reconstruction killed the SR feature → RR off (HL2 RTX only).
2. Exposure texture → `flags=67`.
3. `R32_SFLOAT` depth not mirrored → **this patch** (the main work).
4. The synth path (`vk_mirror=0`) does not arm under Remix — dead end, do not use.
5. Painkiller: VRAM (OMM off), RenoDX v4.7 hangs → v4.5, launching past the
   bat, accidental Frame Gen.

## Files

```
patch/vkmirror-r32sfloat-remix.patch   the diff (apply to src/vkmirror.inc)
patch/vkmirror.inc.patched             patched file, ready to drop in
build/dlss5-bridge.addon64             prebuilt patched add-on
src/                                   full rebuildable source + BUILD.txt
scripts/hl2rtx_dlss5.bat               HL2 RTX launcher (env-gated layer)
scripts/painkiller_dlss5.bat           Painkiller RTX launcher
```

## License

MIT — same as the original bridge (see `LICENSE`). Upstream:
[NIGos/dlss5-bridge](https://github.com/NIGos/dlss5-bridge) (MIT, abandoned).

## Author

**Perseval** — https://youtube.com/@perseval_BLR
