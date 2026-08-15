# microsandbox CLI (`msb`), packaged for nix machines
{
  lib,
  stdenv,
  fetchurl,
  autoPatchelfHook,
  libcap_ng,
}:
stdenv.mkDerivation (finalAttrs: {
  pname = "microsandbox";
  version = "0.6.9";

  src = fetchurl {
    url = "https://github.com/superradcompany/microsandbox/releases/download/v${finalAttrs.version}/microsandbox-linux-x86_64.tar.gz";
    hash = "sha256-jpDq3+EhZrH02TOVSlSG+tFEwGNmwoSmDwMNwdqg3rY=";
  };

  nativeBuildInputs = [
    autoPatchelfHook
    libcap_ng
    stdenv.cc.cc.lib
  ];

  unpackPhase = ''
    tar xf $src
  '';

  installPhase = ''
    runHook preInstall
    mkdir -p $out/bin $out/lib
    install -m 755 msb $out/bin/msb
    ln -s msb $out/bin/microsandbox

    libkrunfw="$(basename "$(ls libkrunfw.so.*.*.*)")"
    install -m 644 "$libkrunfw" "$out/lib/$libkrunfw"
    ln -s "$libkrunfw" "$out/lib/libkrunfw.so"

    runHook postInstall
  '';

  meta = with lib; {
    description = "Microsandbox CLI (msb) - easy, fast, local microVMs for untrusted workloads";
    homepage = "https://github.com/superradcompany/microsandbox";
    license = licenses.asl20;
    platforms = ["x86_64-linux"];
    mainProgram = "msb";
  };
})
