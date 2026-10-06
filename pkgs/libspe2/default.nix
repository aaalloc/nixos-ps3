# libspe2: IBM's SPE Runtime Management Library. Runs on the PPU and loads/runs
# SPU programs (built with spu-gcc) through spufs. Also builds the old libspe 1.2.
{ lib, stdenv, fetchFromGitHub }:

stdenv.mkDerivation {
  pname = "libspe2";
  version = "2.3.0.135";

  # IBM's SourceForge tarballs are gone; this repo imports them release by release
  src = fetchFromGitHub {
    owner = "grepwood";
    repo = "libspe2";
    rev = "ca4fdcce6029501ebac0cfb3ebb340d82d16d0a0";   # "Added 2.3.0.135"
    hash = "sha256-Eqc2Iqhjvcvi59P6rY6V/NDHnhJXApds8Rdth2VlQG8=";
  };

  strictDeps = true;

  # libspe12 calls a bare `ar`
  postPatch = ''
    substituteInPlace libspe12/Makefile --replace-fail ' ar -r' ' $(CROSS)ar -r'
  '';

  makeFlags = [
    "CROSS=${stdenv.cc.targetPrefix}"
    "SYSROOT="               # make.defines defaults to ../../../sysroot when cross
    "prefix=$(out)"
    "INSTALL=install"        # instead of /usr/bin/install
  ];

  # libspe12 links ../spebase/*.o: with -j that glob races spebase's own build
  enableParallelBuilding = false;

  meta = {
    description = "SPE Runtime Management Library for the Cell Broadband Engine";
    homepage = "https://github.com/grepwood/libspe2";
    license = lib.licenses.lgpl21Plus;
    platforms = [ "powerpc64-linux" ];
  };
}
