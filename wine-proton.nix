# A modern Wine, packaged so mkWindowsApp can use it.
#
# The Proton-Wineland tarball is a prebuilt Proton distribution: its Wine lives
# in files/bin/wine (a wow64 build, so there is no separate wine64). Two things
# stop it from working under a bare mkWindowsApp launch on NixOS, both fixed
# here.
#
# 1. Its display drivers are dlopen'd, so their dependencies are in no RPATH:
#    winewayland.so needs libwayland/libxkbcommon/libdrm, winex11.so needs
#    libX11/libXext. Without them Wine says
#    "nodrv_CreateWindow ... no driver could be loaded" and Chromium dies in
#    hwnd_util.cc before a GPU process exists. Steam supplies these through
#    pressure-vessel; mkWindowsApp does not. We patch the RPATH rather than
#    export LD_LIBRARY_PATH, because LD_LIBRARY_PATH also applies to wineserver
#    and to Wine's own loader, which then fails to find its private libraries.
#
# 2. Wine dispatches on argv[0] (wineboot, winecfg, ...). The aliases are made
#    with relative symlinks *inside* the distribution, so the real path still
#    ends at files/bin/wine and Wine finds its own libraries; a wrapper script
#    with `exec -a` does not, and wineboot then fails with
#    "Cannot get server thread queue".
{ lib, stdenv, fetchzip, patchelf, xorg, wayland, libxkbcommon, libdrm
, libdecor, freetype, libGL, vulkan-loader }:

let
  # Everything the dlopen'd drivers and the font backend need at runtime.
  runtimeLibs = [
    xorg.libX11
    xorg.libXext
    xorg.libXcursor
    xorg.libXrandr
    xorg.libXi
    xorg.libXinerama
    xorg.libXfixes
    xorg.libXrender
    wayland
    # libxkbcommon ships libxkbregistry.so in the same output.
    libxkbcommon
    libdrm
    libdecor
    freetype
    libGL
    vulkan-loader
  ];
  libPath = lib.makeLibraryPath runtimeLibs;
in
stdenv.mkDerivation (finalAttrs: {
  pname = "proton-wine-for-mkwindowsapp";
  version = "11.0-20261117";

  src = fetchzip {
    url = "https://github.com/nanomatters/proton-salkim/releases/download/wineland-11.0-20261117/proton-wineland-11.0-20261117-x86_64_wow64.tar.xz";
    hash = "sha256-lN7FZ00ag/CCJSR4b+06wrmCaz3ezbEZsVNPbWW6aZg=";
  };

  nativeBuildInputs = [ patchelf ];

  dontConfigure = true;
  dontBuild = true;

  installPhase = ''
    runHook preInstall
    mkdir -p $out
    cp -a . $out/proton

    # Make the display drivers find their dependencies. The unix half of Wine is
    # where the dlopen'd drivers live; the PE side needs nothing.
    for so in $out/proton/files/lib/wine/x86_64-unix/*.so; do
      patchelf --add-rpath ${libPath} "$so"
    done
    # freetype is dlopen'd by the wine binary itself, for fonts.
    patchelf --add-rpath ${libPath} $out/proton/files/bin/wine

    # Wine's argv[0] aliases. Relative symlinks next to the real binary keep the
    # resolution chain inside files/bin, so Wine still finds lib/wine.
    for b in wine64 wineboot winecfg winepath wineconsole mscoree; do
      ln -sf wine $out/proton/files/bin/$b
    done

    mkdir -p $out/bin
    for b in wine wine64 wineboot winecfg winepath wineconsole wineserver msidb; do
      ln -s $out/proton/files/bin/$b $out/bin/$b
    done
    runHook postInstall
  '';

  meta = {
    description = "Proton 11 Wine (wow64) wrapped for mkWindowsApp";
    license = lib.licenses.lgpl21Plus;
    platforms = [ "x86_64-linux" ];
  };
})
