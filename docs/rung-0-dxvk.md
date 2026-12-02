# Rung 0 — DXVK instead of wine-opengl

Date: 2026-12-02. Branch: `wip/26.2.9`. Runner: `wine-ge-full-Proton8-26`
(wine-staging 8.0, from this flake's nix-gaming pin).

## Change

`plasticity.nix`: `enableVulkan = true` on the `mkWindowsApp` call. That selects
`renderer = "dxvk-vulkan"`, which installs DXVK and sets native DLL overrides,
instead of the default `wine-opengl` (`renderer=gl`, wined3d).

## First run: did not actually enable DXVK

```
/nix/store/…-dxvk-2.4/bin/setup_dxvk.sh: line 270: COLUMNS: unbound variable
```

`setup_dxvk.sh` uses `fold -w $COLUMNS` to print a warning, and `mkWindowsApp`
runs its setup script under `set -eu`, so the whole DXVK installation aborted
before copying a single DLL. The run's `d3d11` messages were wined3d's, so the
result was indistinguishable from the wine-opengl baseline.

**This is an upstream bug in the DXVK path of `mkWindowsApp`, not in Plasticity.**
Workaround for testing: run the launcher with `COLUMNS=80` exported. A cleaner
fix would be for the setup script to default `COLUMNS` (`${COLUMNS:-80}`).

The failed app layer is cached by hash (`~/.cache/mkWindowsApp/28930487…`), so
a re-run silently skips the setup — the layer must be deleted to retest.

## Second run: DXVK genuinely installed

DXVK 2.4 DLLs copied into `system32` and `syswow64` (d3d8, d3d9, d3d11, dxgi).

Result:

| check | result |
|---|---|
| windows mapped | **0** |
| `CrBrowserMain` | alive |
| `CrRendererMain` | alive |
| `CrGpuMain` | **absent** |
| `resource descriptor` / stack overflow | **not present in the log** |
| renderer | DXVK |

So with a real DXVK install the app still reaches `App ready`, loads
`app_window/index.html`, and never maps a window — and it does **not** reproduce
the `Creating resource descriptor heap` stack exhaustion recorded in November.

## What that means

The November stack-overflow observation came from **other runners** — nixpkgs
wine 10.0/10.18/11.8 with DXVK, and GE-Proton 8-26/10-10 inside Bottles. This
branch's own runner is `wine-staging 8.0`, which is roughly three years older
than the Electron 42 / Chromium 148 that Plasticity 26.2.9 ships.

The runner is therefore the variable worth changing next, before the
stack-limit experiment: that experiment has no crash to act on yet. And the
runner that is known to render is the one in `working/steam` — a Wine 11 build
distributed as a prebuilt Proton tarball, so testing it costs a download rather
than an hour-long compile.

## Cache note

Each renderer/layer combination persists in `~/.cache/mkWindowsApp`
(≈6 GB after these experiments). Layers are keyed by hash and safe to delete;
there is no config state there.
