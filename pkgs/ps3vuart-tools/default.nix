# ps3sm, ps3av, ps3dm: talk to the PS3's System Manager, AV and dispatcher
# managers over the char devices added by kernel patches 0060/0070/0080.
#   ps3sm get_temperature 0   # Cell, e.g. "62.50"
#   ps3sm get_temperature 1   # RSX
{ lib, stdenv, fetchFromGitHub }:

stdenv.mkDerivation {
  pname = "ps3vuart-tools";
  version = "0-unstable-2018-12-25";

  src = fetchFromGitHub {
    owner = "sguerrini97";
    repo = "ps3linux-ps3vuart-tools";
    rev = "af8af4c6d4bd47c8de5d3ab37d5bdb1e430d415e";
    hash = "sha256-/BdeZ5Sadj42l6EZC+IVDnv3Ojac07NgQwhal5PDcCc=";
  };

  strictDeps = true;

  makeFlags = [
    "CC=${stdenv.cc.targetPrefix}cc"
    "AR=${stdenv.cc.targetPrefix}ar"
    "PREFIX=$(out)"
  ];

  meta = {
    description = "PS3 System Manager / AV / dispatcher manager tools";
    homepage = "https://github.com/sguerrini97/ps3linux-ps3vuart-tools";
    license = lib.licenses.bsd2;
    platforms = [ "powerpc64-linux" ];
    mainProgram = "ps3sm";
  };
}
