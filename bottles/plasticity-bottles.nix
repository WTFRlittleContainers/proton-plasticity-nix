{ pkgs, lib, config, ... }:

# Home-manager module: Plasticity for Windows inside a Bottles bottle.
#
# This is NOT a NixOS module and NOT part of the flake — it is the Bottles route
# kept for the record. Import it from a home-manager configuration:
#
#   imports = [ /path/to/plasticity-bottles.nix ];
#   plasticity-bottles.enable = true;
#
# The bottle itself is imperative (a Bottles bottle is user state, not config),
# which is half the reason this route was abandoned. See README.md.
let
  cfg = config.plasticity-bottles;
in
{
  options.plasticity-bottles.enable =
    lib.mkEnableOption "Plasticity (Windows build, for xNURBS) via Bottles";

  config = lib.mkIf cfg.enable {
    home.packages = with pkgs; [
      bottles

      (writeShellScriptBin "plasticity" ''
        #!/bin/sh
        BOTTLE="''${PLASTICITY_BOTTLE:-Plasticity}"
        PROGRAM="''${PLASTICITY_PROGRAM:-Plasticity}"

        if [ "$1" = "--setup" ]; then
          cat <<'EOF'
        Plasticity via Bottles, one-time setup
          1. curl -LO https://github.com/nkallen/plasticity/releases/download/v26.2.9/Plasticity.msi
          2. bottles   (create a bottle named "Plasticity": Windows 10, 64-bit, DXVK on)
          3. install Plasticity.msi inside that bottle
          4. bottles-cli programs -b Plasticity    # confirm the program name
        Then:  plasticity [file.plasticity]
        Overrides: PLASTICITY_BOTTLE, PLASTICITY_PROGRAM
        EOF
          exit 0
        fi

        if ! bottles-cli list bottles 2>/dev/null | grep -qF "$BOTTLE"; then
          echo "plasticity: no Bottles bottle named '$BOTTLE'." >&2
          echo "plasticity: run 'plasticity --setup' for the one-time steps." >&2
          exit 1
        fi

        if [ -n "$1" ]; then
          exec bottles-cli run -b "$BOTTLE" -p "$PROGRAM" -- "$1"
        fi
        exec bottles-cli run -b "$BOTTLE" -p "$PROGRAM"
      '')

      (makeDesktopItem {
        name = "plasticity";
        desktopName = "Plasticity (xNURBS)";
        exec = "plasticity %U";
        terminal = false;
        type = "Application";
        icon = "plasticity";
        genericName = "3D CAD modelling";
        categories = [ "Graphics" "Viewer" "Engineering" ];
      })

      (runCommand "plasticity-icon" { } ''
        mkdir -p $out/share/pixmaps
        cp ${../icon_256x256.png} $out/share/pixmaps/plasticity.png
      '')
    ];
  };
}
