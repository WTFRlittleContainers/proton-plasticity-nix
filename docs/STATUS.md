# STATUS — resume here

Last updated: 2026-12-02. This file is the entry point for anyone (human or
agent) picking this work up cold. Read it before touching anything.

## Where the work lives

Repo: `~/git/WTFRlittleContainers_git/proton-plasticity-nix`, published to
`github.com/WTFRlittleContainers/proton-plasticity-nix`. All six branches are on
the remote. Commit identities were rewritten to the WTFR noreply before the
first push; upstream history and authorship are untouched (their commits keep
their original SHAs).

| branch | purpose |
|---|---|
| `master` | upstream crabdancing history, untouched |
| `failed/26.2.9` | the record: version bump + why the stack fails |
| **`wip/26.2.9`** | **where work continues** — plan, rung 0 results, evidence |
| `wip/bottles` | the Bottles route and what it proved |
| `working/steam` | the route that works today (Steam + Proton runner) |
| `use/steam` | clean standalone branch for later packaging |

## Rules of engagement (already decided — do not re-litigate)

- **Local only.** A repo-local pre-push hook refuses to push any commit authored
  with the personal address; keep it until the history is rewritten.
- **Before publishing:** rewrite authors/committers to the WTFR noreply
  (`332608792+WTFRlittleContainers@users.noreply.github.com`), then the hook
  passes.
- **Agnosticism bar:** target stock NixOS + stock Steam. No personal paths,
  appids, hostnames, monitor geometry, or dependency on the dotfiles. If a
  blocker makes that impractical, a documented manual dependency is an
  acceptable fallback — but it must be in the README, not implied.
- **System safety:** never `nixos-rebuild switch` for this work. Experiments
  write only to `~/.cache/mkWindowsApp` and `/tmp/*.mkwindowsapp`.
- **Ask before running the app.** It installs into a prefix and opens a window;
  the user has approved one run at a time so far.
- **One session per attempt**, then decide whether to continue or document the
  dead end.

## What is proven, as of 2026-12-02

| configuration | outcome |
|---|---|
| default (`enableVulkan = false` → wine-opengl, wined3d) | installs, `App ready`, loads `app_window/index.html`, **no window**, `CrGpuMain` absent |
| `enableVulkan = true` (DXVK 2.4 actually installed) | **same**: no window, no `CrGpuMain`, and **no stack overflow** |
| `mkWindowsApp` DXVK setup | **broken**: `setup_dxvk.sh` aborts on `COLUMNS: unbound variable` under `set -eu`, silently leaving wined3d in place; it also needs `wineboot`, which the Proton tarball does not ship |
| runner | `wine-ge-full-Proton8-26` = wine-staging **8.0** (≈2023), vs Electron 42 / Chromium 148 |
| **rung 2: Proton 11 + DXVK, X11** | **no window.** `CrGpuMain` never exists; UI thread overflows its stack after 4628 `uisettings2_get_TextScaleFactor` stubs; then `GLX X_GLXMakeCurrent` → `BadAlloc`. Unchanged by `--force-device-scale-factor=1` or `--disable-gpu-compositing` |
| **rung 2: Proton 11, `Graphics=wayland`** | winewayland.drv loads, its explorer cannot start → `nodrv_CreateWindow` → Chromium `hwnd_util.cc:65 FATAL 1400` |

The November record's `Creating resource descriptor heap` stack exhaustion came
from **newer runners** (nixpkgs wine 10/11, GE-Proton 10-10) and does not
reproduce on this branch's runner.

## Rung 2 is done: the runner is not the reason

See [`rung-2-proton11.md`](rung-2-proton11.md). The flake now runs the same
Proton 11 build that renders under Steam, and it still never maps a window. The
crash signature changed (wine 11 overflows the UI thread's stack in
`uisettings2_get_TextScaleFactor`; wine-staging 8.0 did not), but the no-paint did
not.

Two build bugs were found and fixed on the way, both silent: `setup_dxvk.sh`
needs `wineboot` (absent from the Proton tarball, so DXVK never installed), and
the dlopen'd display drivers need their libs via RPATH (otherwise
`nodrv_CreateWindow`). `regedit` is also absent, so the MSI-phase registry tweaks
do nothing.

**Closed for 26.2.9.** Three diagnostics were agreed and run — Chromium sandbox
flags, a prefix-hive swap, and a `/proc` capture of the working Steam instance —
and all three are negative. See [`diagnosis-A-B-C.md`](diagnosis-A-B-C.md).

The delta is the launch context itself (Proton's `proton` script,
pressure-vessel, the Steam Runtime), not the runner, renderer, flags, prefix
state, an exportable env var, or the driver stack. Reopening the flake route
would mean reimplementing Steam's launcher, which defeats its purpose.

Rung 1 (stack limit) and rung 4 (descriptor-heap flags) are off the path: the GPU
process never starts, so there is no heap to allocate, and a bigger stack only
lets the recursion run longer.

**Next work is the Steam deliverable**, not more diagnosis: a standalone flake
exporting a NixOS/home-manager module, with the MSI step documented, and an
honest note about the current working layout (the app runs from the November
manual prefix through `Z:` — see the diagnosis file).

## Steam layout test — PASSED (2026-12-02)

Question: is the Z: layout load-bearing (the exe living in the November manual
prefix, reached through the host-root drive), or is it an accident?

Results, same shortcut, same runner, same launch options throughout:

| target | result |
|---|---|
| `Z:\home\magoose\.wine11-plasticity\...\app-26.2.9\Plasticity.exe` (old layout) | working instance |
| `…/pfx/drive_c/Program Files/Plasticity/app-26.2.9/Plasticity.exe` (inside the prefix, with a space) | **exits in ~5 s**, no window. Proton log: `err:steam:run_process Failed to execute L"\"C:\\Program\""` — the path was split at the space before the exe ran |
| `…/pfx/drive_c/Plasticity/app-26.2.9/Plasticity.exe` (inside the prefix, no spaces) | **works**: `CrGpuMain` present, window mapped, native Wayland (`xwayland=false`), document loaded |

Conclusions:

- The exe's location is **not** load-bearing; the Z: layout was an accident and is
  retired. A copy inside the Steam prefix renders identically.
- What *is* load-bearing is the **space in the path**. A path inside the prefix
  becomes `C:\…` and goes through Proton's `steam.exe` shim, which mis-quotes it
  and dies before the app starts. A path outside the prefix stays `Z:\…` and is
  launched differently, which is why the old layout survived a space in
  `Program Files`.
- **Canonical recipe:** install into the Steam prefix at a **space-free** path.
  Do not use `C:\Program Files` under Proton.

Confirmed by hand, 2026-12-02: hover highlighting works, the marquee clears on
release, and the profile loaded (the previous document was restored). Clean pass.

### Packaging requirements (decided 2026-12-02 — do not lose these)

1. **Bake the install path in as a named constant**, e.g.
   `plasticityPath = "C:\\Plasticity"`, with a comment explaining that
   `C:\Program Files` breaks Proton's launcher (`err:steam:run_process Failed to
   execute L"\"C:\\Program\""` — the path is split at the space). Without that
   comment a future contributor will "fix" it to the conventional location.
2. **README, first screen:** "Do not install into `C:\Program Files`. The
   launcher's process spawning does not quote the path."
3. **Do not ship the `Z:` layout.** The canonical install lives inside the Steam
   prefix at a space-free path.
4. Mechanism, stated honestly: the in-prefix `C:\…` form fails with a space,
   the out-of-prefix `Z:\…` form did not — the trigger is the path form, and
   the internal step has not been proven. Remove the space regardless.

### Deliverable status (2026-12-02)

Published: `github.com/WTFRlittleContainers/plasticity-steam-nix` (`main`,
GPL-3.0), local clone at `~/git/WTFRlittleContainers_git/plasticity-steam-nix`.

- `module.nix` — enables Steam and 32-bit graphics, registers the pinned
  Proton-Wineland runner, installs `plasticity-steam-setup` (the printed guide).
- `installPath` option, default `C:\Plasticity`, carrying the space warning in
  its description.
- `README.md` leads with "Do not install into `C:\Program Files`".
- Verified: `nix flake check --no-build` passes from a cold clone; the runner
  builds with both `out` and `steamcompattool`, the latter holding
  `compatibilitytool.vdf` and an executable `proton`.
- **End-to-end on a fresh Steam prefix: done 2026-12-03.** In a throwaway
  non-Steam entry (appid 4133823303) with the pinned runner: the MSI cannot be
  installed through Steam (Steam execs the `.msi` directly — no `msiexec`, no
  Proton — and it exits in under a second); installing with the runner's own Wine
  (`msiexec /i … APPLICATIONROOTDIRECTORY='C:\Plasticity'`) put the app at
  `C:\Plasticity` with no `Program Files` tree; the **license window renders
  white without `--disable-gpu-compositing`** and paints with it; activation
  succeeded and the editor then painted **without** the flag, so the flag is
  licence-UI-only.
- **Licensing, measured on the vendor portal:** the throwaway prefix appeared as a
  second device (marked Current) beside the existing one, "Using 2 of 4 seats";
  Studio plan, 8 total activations. A new prefix is a new device; deactivate in
  the portal to reclaim a seat.
- **Version update in an existing prefix: measured 2026-12-03.** 26.2.12
  installed over 26.2.9 in `4133823303`: side-by-side (new `app-26.2.12`, new
  product code; old dirs remain), launched straight to the editor with no licence
  prompt, portal still 2 of 4. Old `app-<version>` directories are not removed.
- **Prefix identity is per prefix and travels with a copy: measured 2026-12-03.**
  A full copy of `compatdata/4133823303` into a new appid (`3881169327`, same
  `MachineGuid`, different path) opened straight to the editor; portal still 2 of
  4 seats, two devices. So a copied/restored prefix costs no activation. Copy the
  whole appid directory: Proton needs `version`, `config_info` and `tracked_files`
  beside `pfx`, or it exits before Wine starts.
- **The licence UI needs `--disable-gpu-compositing`.** Activation and the Manage
  License dialog both paint white without it; the editor renders either way.
- **Tier 1.5 implemented 2026-12-03.** `plasticity-msi` is a hash-pinned
  `fetchurl` (`nix build .#plasticity-msi`; the file's sha256 matches the
  published `dae927cf…175af9`). `plasticity-install` discovers the prefix,
  refuses one with no `MachineGuid` unless `--new-prefix --yes`, supports
  `--dry-run`, installs with `APPLICATIONROOTDIRECTORY`, and verifies
  `.installInfo.json`. Guard tested: exit 2 on an uninitialised dir and on
  `--new-prefix` without `--yes`; end-to-end run against `4133823303` printed
  `installed version: 26.2.12`. `nix flake check` passes from a cold clone.
  Spec: `plasticity-steam-nix/docs/DESIGN-tier-1.5.md`.
- **Still not done:** a fresh *machine* (stock NixOS, no existing Steam state) and
  the module itself in a system closure. The recipe is proven at the prefix
  level, not yet on alien hardware.

### Installer facts, measured 2026-12-02

`msiinfo` on the 26.2.9 MSI:

- `WixUI_Mode=FeatureTree` — **there is no directory page.** The wizard cannot be
  told where to install; it proposes `C:\Program Files\Plasticity`.
- `Directory` table: `APPLICATIONROOTDIRECTORY` and `INSTALLFOLDER` both default
  to `ProgramFiles64Folder\Plasticity`.
- `ARPSYSTEMCOMPONENT=1` — no Add/Remove Programs entry (so no uninstall key to
  delete, and no user-facing uninstall).

`APPLICATIONROOTDIRECTORY` is honoured. A scratch-prefix install with

    msiexec /i Plasticity.msi /qn APPLICATIONROOTDIRECTORY='C:\Plasticity'

lands at `C:\Plasticity` (log: `Property(S): APPLICATIONROOTDIRECTORY =
C:\Plasticity\`) and leaves no `Program Files` tree. So relocation is a
command-line property, not a wizard step, and "install then move" is only the
GUI-only fallback. Passing the property through Steam's UI (launch options vs an
`msiexec.exe` shortcut) is still untested.

## How to rebuild and run

```bash
cd ~/git/WTFRlittleContainers_git/proton-plasticity-nix
git switch wip/26.2.9
nix build --print-out-paths .#protonPlasticity        # wine is cached now
COLUMNS=80 ./result/bin/proton-plasticity 2>&1 | tee /tmp/plasticity-run.log
```

`COLUMNS=80` is required only until the upstream DXVK bug is fixed; without it
`setup_dxvk.sh` aborts. If you change `enableVulkan`, delete the stale app layer
first or the install is skipped by hash — layer paths are printed at the top of
every run.

## Cleaning up after a run

```bash
ps -eo pid,comm --no-headers | awk '$2 ~ /^Cr|wineserver|winedevice/ {print $1}' | xargs -r kill
for b in /tmp/*.mkwindowsapp; do
  mountpoint -q "$b/wineprefix" && fusermount -u "$b/wineprefix"
  rm -rf "$b"
done
```

Layers in `~/.cache/mkWindowsApp` (≈6 GB) are hash-keyed and safe to delete;
they hold no configuration.

## Where prior work and evidence live

| what | where |
|---|---|
| this session's run logs | `docs/evidence/*.log.gz` (in this repo, deliberate) |
| Steam route findings: launch options, DPR, stale overlays, HUD blindness | `~/.dotfiles/modules/user/proton-plasticity/README.md` (179 lines) |
| deployed module (26.2.9, wine-opengl) | `~/.dotfiles/modules/user/proton-plasticity/default.nix` |
| Bottles module | `~/.dotfiles/modules/user/plasticity-bottles/default.nix` |
| November manual prefixes (wine11, proton) | `~/.wine11-plasticity/`, `~/.proton-plasticity/` |
| layer cache | `~/.cache/mkWindowsApp/` |

## Avoid redoing work — single source of truth

- **Flake experiments belong in this repo** (`plasticity.nix`). The dotfiles
  module is a separate, deployed copy: do not edit it while experimenting, and
  do not assume a change there reaches this repo.
- **Findings are split on purpose:** this repo documents the flake attempts;
  the dotfiles README documents the working Steam configuration. If you learn
  something that belongs in both, write it here first, then port it.
- Bottles proved the failure follows the *runner packaging*, not the assembly.
  Rung 2 then showed that even the working runner (Proton 11) fails inside
  `mkWindowsApp`, so "it is the runner" is not the whole answer and must not be
  restated as one. Do not re-run Bottles.
