# spu-top, spu-ps: what runs on the SPUs, like top and ps. Shipped in libspe2's tree.
{ stdenv, libspe2, ncurses }:

stdenv.mkDerivation {
  pname = "spu-tools";
  inherit (libspe2) version src;
  sourceRoot = "${libspe2.src.name}/tools/spu-tools/src";

  strictDeps = true;
  buildInputs = [ ncurses ];

  makeFlags = [ "CC=${stdenv.cc.targetPrefix}cc" ];
  env.NIX_CFLAGS_COMPILE = "-std=gnu89";   # old C: K&R `()` handlers, GNU inline; GCC 16 defaults to C23
  hardeningDisable = [ "format" ];          # printf(str) in spu-ps.c
  buildFlags = [ "spu-top" "spu-ps" ];   # not "man": help2man would run the PS3 binaries here

  installPhase = ''
    install -Dm755 -t $out/bin spu-top spu-ps
  '';
}
