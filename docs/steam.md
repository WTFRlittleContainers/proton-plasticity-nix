# Plasticity 26.2.9 via Steam and a Proton runner

This is the route that works, and it is **not** a flake. It is a NixOS module
fragment plus a recipe: Steam owns the prefix, a Proton build provides the wine,
and Plasticity is a non-Steam shortcut pointing at the installed MSI.

Use this if you want 26.2.9 running today. Use `master` if you want the
reproducible-flake route at 24.2.2.

## Why Steam

Three things were established on the branches below this one:

- the failure follows the **wine build**, not the assembly (see `wip/bottles`);
- every nixpkgs wine 10/11 and the GE-Proton builds tested die in the GPU
  process at `Creating resource descriptor heap` (see `failed/26.2.9`);
- a wine 11 build with heavy patch sets — the kind shipped as a Proton runner —
  gets past that point and renders.

Steam is simply the least-effort way to obtain, install and update such a
runner, and it supplies the runtime libraries the bare tarball lacks.

## The module

`plasticity-steam.nix` enables Steam and registers an extra compatibility tool.
It does not install Plasticity: that is a one-time wizard inside the prefix.

```nix
# NixOS configuration
imports = [ /path/to/steam/plasticity-steam.nix ];
```

## The one-time setup

1. Install the MSI **into the game's prefix**, not the default one:
   `compatdata/<appid>/pfx`. Adding Plasticity as a non-Steam shortcut first
   gives you that appid.
2. In the shortcut's properties, force the compatibility tool to the working
   Proton build.
3. Launch from the Steam UI. A non-Steam shortcut **cannot** be started from the
   command line: `steam -applaunch <id>` resolves a different appid and fails
   with `AppError_9`, and `steam steam://rungameid/<id>` refuses with
   `Unknown GameID type`.

## Launch options

```
%command% --force-device-scale-factor=1
```

That is the whole configuration. Everything below explains why each part is
there, and what was tried before it.

## What was learned the hard way

**Device pixel ratio must be 1.** The app computes hover picking against device
pixels while the pointer arrives in CSS pixels, so any DPR other than 1 makes
selection land away from the cursor, and at high enough DPR a fast sweep stops
registering at all. Scale the interface with the app's own
`Appearance > Zoom Factor` (CSS-level, coordinate-safe), not with density.
`--force-device-scale-factor=1` pins DPR at 1 and, measured, *overrides* a Wine
`LogPixels` setting rather than multiplying with it.

**Native Wayland works, and is the better path.** With this runner the app runs
on `winewayland.drv` (no `winex11`, compositor reports a native Wayland window)
and stays painted. Earlier notes that it "paints only while being resized" were
a stale-damage defect, not a Wayland incompatibility.

**Stale overlays are an X11 problem, not a compositing-mode problem.** Symptoms:
the hover highlight lands after the cursor passes, a marquee stays on screen a
second after release, and frame rate collapses to ~1 fps while hovering while
rotation stays smooth. Cause: `winex11.drv` fails to damage the window for small
overlay updates.

| transport | GPU compositing | overlays |
|---|---|---|
| X11 | on | stale |
| X11 | `--disable-gpu-compositing` | correct (workaround) |
| Wayland | on | correct |

So prefer Wayland; if you must stay on X11, `--disable-gpu-compositing` fixes it
at the cost of software-blending the whole window.

**No overlay HUD works.** DXVK's HUD and MangoHud both hook a present path that
this app never uses (it presents through GL/EGL), so `DXVK_HUD=fps` and
`MANGOHUD=1` show nothing even though the layers load. Do not spend time on it;
judge performance by interaction.

## Known rough edges

- Licence activation UI renders correctly; the app itself needs DPR 1 as above.
- Wine's own file dialogs cannot be delegated to a Linux file manager (by
  design, upstream). Drag and drop from your file manager works instead.
- The shortcut id is Steam's signed non-Steam id and changes if you re-add the
  entry; scripts that reference the prefix by path will break when it does.
