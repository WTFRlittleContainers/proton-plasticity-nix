{ pkgs, lib, ... }:

# NixOS module fragment for running Plasticity 26.2.9 through Steam.
#
# This does NOT install Plasticity or fetch the MSI: that is a one-time GUI
# wizard inside the game's prefix (see docs/steam.md). What it does is make the
# working runner available to Steam as a compatibility tool.
#
# Import it from a host configuration:
#   imports = [ /path/to/steam/plasticity-steam.nix ];
{
  programs.steam = {
    enable = true;

    # Uncomment and point at the runner you have. The build that worked was a
    # Wine 11 runner with heavy patch sets, packaged in nixpkgs as
    # proton-wineland-wow64-bin. If your nixpkgs predates that attribute, pin
    # the same tarball locally and reference your package here — do not fall
    # back to plain wine, which fails (see failed/26.2.9).
    extraCompatPackages = [
      # pkgs.proton-wineland-wow64-bin
    ];
  };

  # Any Steam game needs 32-bit graphics libraries; Proton runners are no
  # exception. This is on by default on most desktop configs already.
  hardware.graphics.enable32Bit = lib.mkDefault true;
}
