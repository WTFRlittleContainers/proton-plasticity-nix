# Diagnosis A/B/C — why the flake route is closed for 26.2.9

Date: 2026-12-02. Three diagnostics, agreed before running, with a hard stop
after the third. All three are negative. This file is the record; `STATUS.md`
carries the conclusion.

## A — Chromium's GPU sandbox (negative)

Hypothesis: the GPU process disappears with no Wine error, which is what a
seccomp/namespace refusal looks like.

| run | flags | result |
|---|---|---|
| A1 | `--disable-gpu-sandbox` | identical: `App ready`, 4,627 `TextScaleFactor` polls, stack overflow, no window, no `CrGpuMain` |
| A2 | A1 + `--in-process-gpu` | polls 4,627 → **1,407**, stack overflow **gone**, `GLX BadAlloc` remains, no window |

The change in shape without a change in outcome says the GPU process is not
being killed by a sandbox; it says the process model differs. A2 also removes
the overflow as a suspect, because the app still fails without it.

## B — prefix state (negative, but informative)

SID gate (required before the swap means anything): **passed**, and for a
non-obvious reason. `mkWindowsApp`'s prefix is created with user `steamuser` and
SID `S-1-5-21-2397949576-959332681-1000-1000` — identical to Steam's — because
Proton's Wine build defaults to that user. HKCU keys therefore resolve.

Swap: the three registry hives from the working Steam prefix
(`compatdata/2740165846/pfx`) were copied into the generated prefix at
`winAppPreRun`, after killing `wineserver`; nothing else was changed. Proof the
copy landed: `userdef.reg` is byte-identical to Steam's afterwards (Wine rewrites
`system.reg`/`user.reg` on launch, as expected).

Result: `GLX BadAlloc` **disappeared**, the 4,627-poll overflow and the missing
window **remained**. Prefix state is not the differentiator either.

## C — execution environment (negative)

Read-only capture of the running Steam instance (`/proc` only, no attach, no
signal): `CrBrowserMain` 564351, **`CrGpuMain` 564386**, `CrRendererMain` 564409.

What the working process has that the flake does not:

| Steam | flake | note |
|---|---|---|
| `WINE_GRAPHICS_DRIVER=wayland` | — | the real selector; the registry `Graphics` key tried earlier is not it |
| `WINEDLLOVERRIDES=…winex11.drv=d` | `winemenubuilder.exe=d` only | X11 driver disabled outright |
| `WINE_USE_EGL=1` | — | EGL, not GLX — the call that was failing |
| `WINEPRELOADRESERVE=140000000-14eeb1000` | — | Proton's fixed address-space reservation |
| `WINEESYNC=1`, `WINEFSYNC=1`, `WINE_LARGE_ADDRESS_AWARE=1` | — | sync and addressing |
| host `nvidia-x11-590.44.01`, `mesa-25.3.2`, pressure-vessel `/usr/lib` | our rpath'd stack | driver and runtime match |
| `PROTON_*`, `STEAM_COMPAT_*`, `WINE_LD_PRELOAD=libextest.so` | — | Proton script and Steam Runtime |

One confirming run with the whole env bundle (`WINE_GRAPHICS_DRIVER=wayland`,
`WINE_USE_EGL=1`, `winex11.drv=d`, `WINEPRELOADRESERVE`, esync/fsync, large
address aware): **unchanged** — `App ready`, wined3d init, 4,627 polls,
overflow, no window.

### Confound recorded and removed

The agent's shell exported an `LD_LIBRARY_PATH` containing
`nvidia-x11-545.29.02` and `mesa-23.1.9` while the kernel module is 590.44.01
(`nvidia-smi` reported "Driver/library version mismatch"). Every run up to that
point inherited it. A clean run — `LD_LIBRARY_PATH` unset, cache wiped, full
reinstall, host driver stack — fails **identically**. The stale driver stack was
a red herring, and no conclusion rests on those contaminated runs.

## Verdict

The delta is the **launch context itself**: Proton's `proton` script,
pressure-vessel, and the Steam Runtime. It is not the runner, the renderer, the
flags, the prefix hives, an env var we can export, or the driver stack.

**The flake route is closed for 26.2.9.** Rungs 1 and 4 stay off the path (no GPU
process means no descriptor heap; a bigger stack only lets the recursion run
longer). Reopening it would mean reimplementing Steam's launcher, which defeats
the purpose of a Steam-free flake.

## A finding that affects the deliverable

The working Steam setup runs
`Z:\home\magoose\.wine11-plasticity\drive_c\Program Files\Plasticity\app-26.2.9\Plasticity.exe`
with `WINEPREFIX` in `compatdata/2740165846/pfx`. That is the **November manual
prefix**, reached through `Z:`, not an install inside the Steam prefix. A
published recipe must either document that layout explicitly or install into the
Steam prefix properly; it must not imply that stock Steam alone reproduces the
current working state.

## Re-running any of this

Builds and flags are in `plasticity.nix`; the A flags were removed after the
test, B's hive copy was reverted (it referenced a personal path and must never
be committed). The C capture script lives outside the repo at
`~/.hermes/cache/scratch/c-capture.sh` and is read-only by construction.
