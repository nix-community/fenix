{ lib, symlinkJoin, stdenv, rustc }:

let
  inherit (lib) maintainers optionalString platforms;
in

name: paths:

symlinkJoin {
  inherit name paths;
  postBuild = ''
    for file in $(find $out/bin -xtype f -maxdepth 1); do
      install -m755 $(realpath "$file") $out/bin

      if [[ $file =~ /(rustfmt|cargo-fmt)$ ]]; then
        continue
      fi

      ${optionalString stdenv.hostPlatform.isLinux ''
        if isELF "$file"; then
          patchelf --set-rpath $out/lib${optionalString stdenv.hostPlatform.isi686 ":${stdenv.cc.cc.lib}/lib"} "$file" || true
        fi
      ''}

      ${optionalString stdenv.hostPlatform.isDarwin ''
        install_name_tool -add_rpath $out/lib "$file" || true
      ''}
    done

    for file in $(find $out/lib -name "librustc_driver-*"); do
      install $(realpath "$file") "$file"
    done
  '';
  meta = {
    maintainers = with maintainers; [ figsoda ];
    platforms = platforms.all;
  };
  passthru = {
    targetPlatforms = rustc.targetPlatform or lib.platforms.all;
    tier1TargetPlatforms = rustc.tier1TargetPlatforms or lib.platforms.all;
    badTargetPlatforms = rustc.badTargetPlatforms or [ ];
  };
}
