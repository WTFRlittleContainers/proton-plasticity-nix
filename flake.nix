{
  description = "A Nix flake for Windows Plasticity";

  inputs.erosanix.url = "github:emmanuelrosa/erosanix";
  inputs.nixpkgs.url = "github:NixOS/nixpkgs/master";
  inputs.nix-gaming.url = "github:fufexan/nix-gaming";

  outputs = {
    self,
    nixpkgs,
    erosanix,
    ...
  }: {
    packages.x86_64-linux = let
      pkgs = import "${nixpkgs}" {
        system = "x86_64-linux";
      };

      # I have tried unstable, and wine-ge can not seem to find it :(
      # sources = (import "${self.inputs.nixpkgs}/pkgs/applications/emulators/wine/sources.nix" {inherit pkgs;}).unstable;
      # mono = pkgs.fetchurl rec {
      #   version = "8.1.0";
      #   url = "https://dl.winehq.org/wine/wine-mono/${version}/wine-mono-${version}-x86.msi";
      #   hash = "sha256-DtPsUzrvebLzEhVZMc97EIAAmsDFtMK8/rZ4rJSOCBA=";
      # };

      # Rung 2: the runner is the suspect. nix-gaming's wine-ge is
      # wine-staging 8.0 (2023), years older than this Electron 42 app; the
      # Steam route runs the same MSI on Proton 11 and paints. Substitute a
      # modern prebuilt Proton wine, wrapped to look like a normal wine package
      # (see wine-proton.nix). Keep the old line below for the failed/ branch.
      wine = pkgs.callPackage ./wine-proton.nix { };
      baseProtonPlasticity = pkgs.callPackage ./plasticity.nix {
        inherit self;
        inherit (erosanix.lib.x86_64-linux) mkWindowsApp makeDesktopIcon copyDesktopIcons;
        inherit wine;
      };
    in {
      protonPlasticityBigDPI = baseProtonPlasticity.override {
        setDPI = 90;
      };
      protonPlasticity =
        baseProtonPlasticity.override {
        };
      default = self.packages.x86_64-linux.protonPlasticity;

      inherit baseProtonPlasticity;
      inherit wine;
    };

    apps.x86_64-linux.plasticity = {
      type = "app";
      program = "${self.packages.x86_64-linux.plasticity}/bin/plasticity";
    };

    apps.x86_64-linux.default = self.apps.x86_64-linux.plasticity;
  };
}
