{
  alsa-lib,
  autoPatchelfHook,
  bash,
  copyDesktopItems,
  curl,
  fetchurl,
  ffmpeg,
  gnutar,
  gtk3,
  lame,
  lib,
  libjack2,
  libxml2,
  makeDesktopItem,
  makeWrapper,
  openssl,
  pulseaudio,
  reaper,
  stdenv,
  vlc,
  which,
  xdg-utils,
  xdotool,
}:
stdenv.mkDerivation (finalAttrs: {
  pname = "ultraschall";
  version = "5.2.0_15_202612231039";
  src =
    fetchurl
    {
      aarch64-linux = {
        url = "https://github.com/Ultraschall/ultraschall-installer/releases/download/V${finalAttrs.version}/Ultraschall-5.2.0-aarch64.tar.gz";
        hash = "sha256-ie2lon61M82a1j3+acahdGZOeg9Lx3Qe84cAKVcgy4w=";
      };
      x86_64-linux = {
        url = "https://github.com/Ultraschall/ultraschall-installer/releases/download/V${finalAttrs.version}/Ultraschall-5.2.0-x86_64.tar.gz";
        hash = "sha256-iCLELMLnYn7yr1Hd0va2vP3EaaQ7T7QxgRCPzqaiGCA=";
      };
    }.${
      stdenv.system
    };

  nativeBuildInputs = [autoPatchelfHook copyDesktopItems makeWrapper xdg-utils which];
  buildInputs = [alsa-lib stdenv.cc.cc.lib gtk3 openssl curl];
  runtimeDependencies = [gtk3 libjack2 pulseaudio reaper];

  buildPhase = let
    reaperPackage = reaper.overrideAttrs (_: {
      version = "7.86"; # Ultraschall demands this version
      src =
        fetchurl
        {
          aarch64-linux = {
            url = "https://dlcf.reaper.fm/7.x/reaper786_linux_aarch64.tar.xz";
            sha256 = "0mk68yrqqzcl1a9ls5nbpm6xyy4pbdvfnjdlf90zghfsnlfvacsv";
          };
          x86_64-linux = {
            url = "https://dlcf.reaper.fm/7.x/reaper786_linux_x86_64.tar.xz";
            sha256 = "1nxy0gxksgqa81r6vbp7c5kjqdbf3hg4b0ivk5sn3p6iddhxiyf2";
          };
        }.${
          stdenv.system
        };
    });
    icon = fetchurl {
      url = "https://raw.githubusercontent.com/Ultraschall/ultraschall-assets/refs/heads/master/images/Ultraschall-5-Logo.png";
      hash = "sha256-yIuWkWB2aoJWT7sa9XGe276saUXgacJ6SQhCdQ6x4Dg=";
    };
  in ''
    runHook preBuild

    cp "${icon}" ultraschall.png

    cat <<'EOF' > ultraschall
      #! ${lib.getExe bash}
      set euo pipefail
      DIR="${builtins.placeholder "out"}"
      # check if this script ran before for this ultraschall package:
      if [ -f "$HOME/.config/ULTRASCHALL/installedversion" ] && [[ "$(< "$HOME/.config/ULTRASCHALL/installedversion")" == "${finalAttrs.version}" ]] ; then
        echo "Starting Ultraschall."
      else
        echo "Setting up Ultraschall for the first time. Installing everything to ~/.config/ULTRASCHALL."
        mkdir -p "$HOME"/.config/ULTRASCHALL/{UserPlugins/FX,Scripts}
        cp -fr "$DIR/themes"/* "$HOME/.config/ULTRASCHALL"
        cp -fr "$DIR/scripts"/* "$HOME/.config/ULTRASCHALL/Scripts"
        cp -fr "$DIR/plugins"/* "$HOME/.config/ULTRASCHALL/UserPlugins"
        cp -fr "$DIR/custom-plugins"/* "$HOME/.config/ULTRASCHALL/UserPlugins/FX"

        # if [[ "${stdenv.system}" == "aarch64-linux" ]] ; then
        #   suffix="_arm64"
        # else
        #   suffix=""
        # fi

        cp -f "$DIR"/themes/libSwell.colortheme "$HOME/.config/ULTRASCHALL/libSwell-user.colortheme"
        echo "${finalAttrs.version}" > "$HOME/.config/ULTRASCHALL/installedversion"
        chmod -R +w "$HOME/.config/ULTRASCHALL"
      fi
      export LD_LIBRARY_PATH="${lib.makeLibraryPath [curl lame libxml2 ffmpeg vlc xdotool stdenv.cc.cc.lib]}"''${LD_LIBRARY_PATH:+':'}$LD_LIBRARY_PATH
      exec -a "$0" "${reaperPackage}/opt/REAPER/reaper" -cfgfile "$HOME/.config/ULTRASCHALL/reaper.ini" "$@"
    EOF

    runHook postBuild
  '';

  installPhase = ''
    runHook preInstall

    mkdir -p "$out/bin"
    mkdir -p "$out/share/icons/hicolor/512x512/apps"
    mv ultraschall.png "$out/share/icons/hicolor/512x512/apps/ultraschall.png"
    mv ultraschall "$out/bin/ultraschall" && chmod +x "$out/bin/ultraschall"
    cp -r * "$out"
    ${lib.getExe gnutar} xf themes/ultraschall-theme.tar -C "$out/themes/" && rm "$out/themes/ultraschall-theme.tar"

    # delete plugins, that are in the wrong format
    if [[ "${stdenv.system}" == "aarch64-linux" ]] ; then
      rm "$out"/plugins/reaper_js_ReaScriptAPI64.so
      rm "$out"/plugins/reaper_sws-{armv7l,i686,x86_64}.so
    else
      rm "$out"/plugins/reaper_js_ReaScriptAPI64ARM.so
      rm "$out"/plugins/reaper_sws-{aarch64,armv7l,i686}.so
    fi

    rm "$out"/install.sh
    rm -rf "$out"/themes/UserPlugins/*

    runHook postInstall
  '';

  desktopItems = [
    (makeDesktopItem {
      name = "Ultraschall";
      exec = "ultraschall";
      icon = "ultraschall";
      desktopName = "Ultraschall";
      comment = "Ultraschall – High-end podcasting for the rest of us";
      categories = ["Audio" "AudioVideo" "AudioVideoEditing" "Recorder" "Video"];
    })
  ];

  meta = with lib; {
    description = "Ultraschall is a extension of the reaper DAW for podcasting";
    homepage = "https://www.ultraschall.fm/";
    changelog = "https://github.com/Ultraschall/ultraschall-portable/wiki/Ultraschall-5.1---Release-Notes";
    license = licenses.mit;
    mainProgram = "ultraschall";
    maintainers = with maintainers; [fernsehmuell];
    platforms = ["x86_64-linux" "aarch64-linux"];
  };
})
