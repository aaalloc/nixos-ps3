# gcc + newlib for the Cell SPU, as ps3toolchain builds it (scripts/006-gcc-newlib-SPU.sh).
# gcc 9.5 is the last release with the SPU port (removed in GCC 10).
# Runs on the PC or, cross-compiled, on the PS3.
{ lib, stdenv, buildPackages, fetchurl, gmp, mpfr, libmpc, zlib, spu-binutils }:

let
  cross = stdenv.buildPlatform != stdenv.hostPlatform;

  ps3toolchainPatch = name: hash: fetchurl {
    url = "https://raw.githubusercontent.com/ps3dev/ps3toolchain/de85d7d5d11dc0a99d823ece3d440eea46c34d0f/patches/${name}";
    inherit hash;
  };
  newlibPatch = ps3toolchainPatch "newlib-1.20.0-PS3.patch" "sha256-iy0a3bAJHKLFiuYuwYnKbhcgc1cyMYyMO+QQpw4q6i4=";
in
stdenv.mkDerivation {
  pname = "spu-gcc";
  version = "9.5.0";

  srcs = [
    (fetchurl {
      url = "mirror://gcc/releases/gcc-9.5.0/gcc-9.5.0.tar.xz";
      hash = "sha256-J3afZO8dTNXivoaCwMk/mIeYPmz9GpJ85aCikVqVz48=";
    })
    (fetchurl {
      url = "https://sourceware.org/pub/newlib/newlib-1.20.0.tar.gz";
      hash = "sha256-xkSyhHJEJ4xXvsLd2mnY+rWnx2fzua9pqnqj2oI/9pI=";
    })
  ];
  sourceRoot = "gcc-9.5.0";

  # newlib is built in gcc's tree, like ps3toolchain's symlinks
  postUnpack = ''
    ln -s ../newlib-1.20.0/newlib gcc-9.5.0/newlib
    ln -s ../newlib-1.20.0/libgloss gcc-9.5.0/libgloss
  '';

  patches = [ (ps3toolchainPatch "gcc-9.5.0-PS3.patch" "sha256-Yytjp1oFzSRqWmM9eTQFTAjO14Rz9xJ1irU8HSJpwx4=") ];
  postPatch = ''
    patch -p1 -d ../newlib-1.20.0 < ${newlibPatch}
  '';

  depsBuildBuild = [ buildPackages.stdenv.cc ];   # gcc's gen* helpers
  # spu-as, spu-ar, ... of the PC, for the SPU libraries. A gcc built for the
  # PS3 can't run here, so the PC's spu-gcc compiles libgcc and newlib.
  nativeBuildInputs = [ spu-binutils ] ++ lib.optional cross buildPackages.spu-gcc;
  buildInputs = [ gmp mpfr libmpc zlib ];

  # Host GCC 16 defaults to C23 and C++20; gcc 9.5 is older code.
  # A cross build doesn't pass these to the SPU libraries (they get *_FOR_TARGET).
  env.CFLAGS = "-O2 -std=gnu17 -Wno-int-conversion";
  env.CXXFLAGS = "-O2 -std=gnu++14";
  env.CFLAGS_FOR_BUILD = "-O2 -std=gnu17 -Wno-int-conversion";
  env.CXXFLAGS_FOR_BUILD = "-O2 -std=gnu++14";
  env.CFLAGS_FOR_TARGET = "-Os -fpic -ffast-math -ftree-vectorize -funroll-loops -fschedule-insns -mdual-nops -mwarn-reloc";
  env.enable_obsolete = "yes";
  hardeningDisable = [ "format" ];

  preConfigure = ''
    mkdir build && cd build
  '';
  configureScript = "../configure";
  dontDisableStatic = true;

  configureFlags = [
    "--target=spu"
    "--disable-libcc1"
    "--disable-libssp"
    "--disable-multilib"
    "--disable-nls"
    "--disable-shared"
    "--enable-languages=c,c++"
    "--enable-lto"
    "--enable-threads"
    "--with-newlib"
    "--enable-newlib-multithread"
    "--enable-newlib-hw-fp"
    "--with-system-zlib"
    "--enable-obsolete"
    "--with-pic"
  ];

  installFlags = [ "MULTIOSDIR=." ];
  enableParallelBuilding = true;
  enableParallelInstalling = false;   # libgloss installs into spu/lib before newlib creates it

  # gcc looks for as and ld in <prefix>/spu/bin, like ps3toolchain's single $PS3DEV/spu
  postInstall = ''
    mkdir -p $out/spu/bin
    ln -s ${spu-binutils}/spu/bin/* $out/spu/bin/
  '';

  # lib/ and spu/ hold SPU objects; only strip the host programs
  stripDebugList = [ "bin" "libexec" ];
}
