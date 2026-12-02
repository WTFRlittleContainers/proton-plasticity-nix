# wip/26.2.9 — make 26.2.9 paint *inside this flake's approach*

This branch is for continuing the attempt without leaving crabdancing's
structure: `mkwindowsapp` plus a proton/GE wine, installed by the flake, run by
`nix run`. **No Bottles and no Steam here.** Those routes live on their own
branches because they stop being "this flake" and become instructions for
another tool.

## Goal

`nix run` produces a window that paints, with GPU acceleration, on 26.2.9.

Acceptance is deliberately concrete, because "it launches" is not it:

1. the window appears and stays painted (not a white or black rectangle);
2. `d3d11` and `vulkan` are both mapped in the Chromium GPU process, which is
   how GPU acceleration was verified elsewhere;
3. hovering the viewport highlights geometry (this exercises present/damage,
   not just first paint).

## Carried over: do not repeat these

From `failed/26.2.9`, all already measured:

- nixpkgs wine 10.0 / 10.18 / 11.8 with DXVK 2.3.1 – 2.7.1 → GPU process stack
  exhaustion at `Creating resource descriptor heap`;
- wine 10 / 11 with wined3d → `App ready`, never paints;
- GE-Proton 8-26 and 10-10 → same stack exhaustion;
- `--in-process-gpu`, `--disable-gpu`, `--use-angle=gl`,
  `--use-angle=swiftshader`, `--disable-direct-composition` → no effect;
- clean prefix, fresh install → identical.

## Candidate directions

Ordered by cost, cheapest first. None of these is known to work — they are the
next experiments, not conclusions.

1. **Raise the stack limit before exec.** The failure is literal stack
   exhaustion in the GPU process at 8 MB. If Chromium's GPU thread inherits
   `ulimit -s`, lifting it (or setting it per-process in the `mkwindowsapp`
   wrapper) is a one-line experiment with a clear signal: the overflow either
   moves or it does not.
2. **A newer wine-ge / GE-Proton** than the 8-26 and 10-10 already tested. The
   runner that eventually worked elsewhere was a wine 11 build with heavy
   patch sets; a current GE build is the closest thing obtainable inside this
   flake's own inputs.
3. **Try the wine that is known to work, by path.** `working/steam` reaches a
   working state with a particular wine build. Pointing `mkwindowsapp` at that
   same build is the most promising "stay in this repo" experiment, and it does
   not require Steam itself — only the runner.
4. **Chromium feature flags aimed at the GPU process**, e.g. disabling the
   feature that allocates the resource descriptor heap. Cheap to try, and the
   failure message names the exact subsystem.

## What would make this branch worth keeping

A commit here that changes the outcome, or a short note in
`docs/26.2.9-failure.md` explaining why direction 1–4 is a dead end too. Either
result is useful to the next person; silence is not.
