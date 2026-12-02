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
| `mkWindowsApp` DXVK setup | **broken**: `setup_dxvk.sh` aborts on `COLUMNS: unbound variable` under `set -eu`, silently leaving wined3d in place |
| runner | `wine-ge-full-Proton8-26` = wine-staging **8.0** (≈2023), vs Electron 42 / Chromium 148 |

The November record's `Creating resource descriptor heap` stack exhaustion came
from **newer runners** (nixpkgs wine 10/11, GE-Proton 10-10) and does not
reproduce on this branch's runner.

## Next step: rung 2 — change the runner

The runner is the only variable that has ever changed the outcome. Use a modern
**prebuilt** wine so the test costs a download, not a compile:

- candidate: the Wine 11 build pinned in `modules/system/gaming/default.nix` of
  the dotfiles (Proton-Wineland tarball, prebuilt, known to render under Steam);
- fallback: a recent GE-Proton release tarball.

Then re-test **both** renderer paths (`enableVulkan` false and true). Expected
outcomes and what each means:

- stack overflow returns → rung 1 (stack limit / `ulimit -s`) finally has a
  target;
- window paints → the flake route is alive, proceed to packaging;
- neither → the no-paint path is the only target, and the honest conclusion is
  that this approach is a dead end for 26.2.9; `working/steam` is the answer.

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
- The Bottles branch already answered "is it the assembly or the runner?" — it
  is the runner. Do not re-run Bottles to find that out.
