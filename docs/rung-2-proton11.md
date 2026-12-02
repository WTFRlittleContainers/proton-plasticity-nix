# Rung 2 — a modern runner (Proton 11)

Date: 2026-12-02. Hypothesis under test: **the runner is the reason 26.2.9 never
paints.** The flake pins wine-staging 8.0 (≈2023) for an Electron 42 / Chromium
148 app; the Steam route runs the same MSI on Proton 11 and renders.

If the hypothesis were right, swapping in Proton 11 would make the flake route
paint. It does not. The result also rules out several things that were suspects.

## What was built

- `wine-proton.nix` — wraps the prebuilt Proton-Wineland 11 tarball (the exact
  build the dotfiles pin for Steam) into a normal-looking wine package:
  - `files/bin/wine` is a **wow64** binary: no separate `wine64`, no `wineboot`.
    The wrapper creates the argv[0] aliases (`wine64`, `wineboot`, `winecfg`,
    `winepath`, `wineconsole`) as relative symlinks **inside** the distribution,
    so Wine still resolves its own `lib/wine` and dispatches on argv[0].
  - The display drivers are dlopen'd and their dependencies are in no RPATH.
    The wrapper adds the runtime libs (`libwayland*`, `libxkbcommon`, `libdrm`,
    `libX11`, `libXext`, `libGL`, freetype, vulkan-loader) with `patchelf
    --add-rpath` on `lib/wine/x86_64-unix/*.so` and on the wine binary.
- `flake.nix` — `wine = pkgs.callPackage ./wine-proton.nix { }` in place of
  nix-gaming's `wine-ge`.
- `plasticity.nix` — launch flags and a Wayland test, both described below.

## Two real bugs found on the way (both silent)

1. **`wineboot` missing silently skipped DXVK.** `setup_dxvk.sh` calls
   `wineboot`; Proton ships only `wine`, so it failed with
   `line 171: wineboot: command not found` and the run continued on wined3d
   while `enableVulkan = true` said otherwise. The app layer is cached by hash,
   so later runs skipped the install too.
2. **Display drivers could not load their libraries.** With the tarball alone,
   `winewayland.so` and `winex11.so` both report `not found` for their deps, and
   Wine falls back to `nodrv_CreateWindow: Application tried to create a window,
   but no driver could be loaded`. Steam hides this because pressure-vessel
   supplies the libraries.
3. (Minor) `regedit` is also missing, so the MSI-phase registry tweaks (dark
   mode, DPI) silently do nothing.

## Results

All runs use `enableVulkan = true` (DXVK 2.4 confirmed installed: `d3d11.dll`
replaced in `system32`), `wineArch = win64`, and reach `App ready`.

| configuration | outcome |
|---|---|
| Proton 11 + DXVK, X11 | **no window.** `CrGpuMain` never exists; one `virtual_setup_exception stack overflow` in the UI thread after **4628** identical `uisettings2_get_TextScaleFactor ... stub!` calls; then `X Error ... BadAlloc ... GLX ... X_GLXMakeCurrent` |
| + `--force-device-scale-factor=1` | identical (4627 calls) — the scale flag does not stop the recursion |
| + `--disable-gpu-compositing` | identical |
| `Graphics=wayland` (winewayland.drv) | driver loads and initialises; its **explorer cannot start**, so `nodrv_CreateWindow`, then Chromium `FATAL:ui/gfx/win/hwnd_util.cc:65 1400` and exit |
| X11 + `libX11`/`libXext` reachable | identical to the first row — the libs were never the X11 blocker |

The stack overflow is **runner-dependent, not universal**: wine-staging 8.0
never overflowed (rung 0b), Proton 11 does. The no-paint is universal.

## Conclusion

**The runner is not the variable.** The flake route fails on the same Wine build
that renders under Steam, so whatever Steam provides is not the Wine version. The
remaining differences are the execution context: Proton's `proton` script,
pressure-vessel, and the Steam Runtime, plus whatever the Steam prefix carries
(it was created by Steam, not by `wineboot`).

Consequences for the plan:

- Rung 1 (raise the stack limit) now has a target — the recursion above. Raising
  the stack would let the UI thread keep recursing; it would not create a GPU
  process. Not worth trying before the context question is settled.
- Rung 4 (Chromium flags at descriptor-heap allocation) is moot: the GPU process
  never starts, so nothing allocates a descriptor heap.
- The honest next options are: (a) stop the flake route for 26.2.9 and ship the
  Steam route, or (b) the large job — run the app through a Proton-shaped
  context (the `proton` script + a Steam-like runtime) instead of `mkWindowsApp`.
  Option (b) stops being a flake wrapper and becomes a reimplementation of
  Steam's launcher, which contradicts the "stock Steam" agnosticism bar: at that
  point the user may as well use Steam.

## Re-running

```bash
cd ~/git/WTFRlittleContainers_git/proton-plasticity-nix
git switch wip/26.2.9
nix build --print-out-paths .#protonPlasticity      # ~7 s with the cache warm
COLUMNS=80 ./result/bin/proton-plasticity 2>&1 | tee /tmp/rung2.log
```

`COLUMNS=80` still matters: the DXVK install aborts without it. If you change
the wine wrapper, the layer hash changes and the MSI is reinstalled (a minute or
two); the layer paths are printed at the top of every run.

## Cleanup

```bash
ps -eo pid,comm --no-headers | awk '$2 ~ /^Cr|wineserver|winedevice/ {print $1}' | xargs -r kill
for b in /tmp/*.mkwindowsapp; do
  mountpoint -q "$b/wineprefix" && fusermount -u "$b/wineprefix"
  rm -rf "$b"
done
```
