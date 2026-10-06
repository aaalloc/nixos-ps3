# binutils for the Cell SPU, as ps3toolchain builds it (scripts/005-binutils-SPU.sh).
# Makes spu-as, spu-ld, ... (target "spu"). Runs on the PC or, cross-compiled, on the PS3.
{ stdenv, buildPackages, fetchurl, updateAutotoolsGnuConfigScriptsHook, zlib }:

let
  # Host GCC 16 defaults to C23; binutils 2.22 is K&R-era C (same flags as ps3toolchain)
  oldC = "-std=gnu17 -Wno-incompatible-pointer-types -Wno-int-conversion -Wno-implicit-function-declaration";
in
stdenv.mkDerivation {
  pname = "spu-binutils";
  version = "2.22";

  src = fetchurl {
    url = "mirror://gnu/binutils/binutils-2.22.tar.bz2";
    hash = "sha256-bHr47RyM+bS51ub+CaPh09R5/mOYS6i5smvzVrYxPKk=";
  };

  patches = [
    (fetchurl {
      url = "https://raw.githubusercontent.com/ps3dev/ps3toolchain/de85d7d5d11dc0a99d823ece3d440eea46c34d0f/patches/binutils-2.22-PS3.patch";
      hash = "sha256-TzEUqM7xbgXn2N8bOjdZXgPk72cN0mmn+KYkFDtciKg=";
    })
  ];

  # ps3toolchain also replaces config.sub: the 2011 one predates our PS3 triple (gnuabielfv2)
  nativeBuildInputs = [ updateAutotoolsGnuConfigScriptsHook ];
  depsBuildBuild = [ buildPackages.stdenv.cc ];   # build-side helpers when cross-compiled
  buildInputs = [ zlib ];

  env.NIX_CFLAGS_COMPILE = oldC;
  env.NIX_CFLAGS_COMPILE_FOR_BUILD = oldC;
  hardeningDisable = [ "format" ];

  configureFlags = [
    "--target=spu"
    "--disable-nls"
    "--disable-shared"
    "--disable-werror"
    "--enable-lto"
    "--with-system-zlib"
  ];

  # the tarball ships the .info files; don't let a newer makeinfo regenerate them
  makeFlags = [ "MAKEINFO=true" ];
  installFlags = [ "MAKEINFO=true" ];

  enableParallelBuilding = true;
}
