{
  description = "PS3 NixOS";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs = { self, nixpkgs }:
    let
      pkgs = nixpkgs.legacyPackages.x86_64-linux;   # the build machine
      ps3 = self.nixosConfigurations.ps3;
    in
    {
      nixosConfigurations.ps3 = nixpkgs.lib.nixosSystem {
        modules = [
          {
            nixpkgs.buildPlatform = "x86_64-linux";
            nixpkgs.hostPlatform = nixpkgs.lib.systems.examples.ppc64 // {
              # nixpkgs maps big-endian ppc64 to Rust's ELFv1 target; we're ELFv2
              rust.rustcTarget = "powerpc64-unknown-linux-gnuelfv2";
            };
            nixpkgs.overlays = [ (final: prev: {
              spu-binutils = final.callPackage ./pkgs/spu-binutils { };
              spu-gcc      = final.callPackage ./pkgs/spu-gcc { };
              libspe2      = final.callPackage ./pkgs/libspe2 { };
              spu-tools    = final.callPackage ./pkgs/spu-tools { };
            }) ];
          }
          ./modules/ps3.nix
          ./hosts/ps3.nix
        ];
      };

      # PS3 packages come from the system's package set (ps3.pkgs): one
      # toolchain, and `nix build .#kernel` is the kernel NixOS boots
      packages.x86_64-linux = {
        kernel   = ps3.config.boot.kernelPackages.kernel;
        toplevel = ps3.config.system.build.toplevel;
        initrd   = ps3.config.system.build.initialRamdisk;
        ps3vuart-tools = ps3.pkgs.callPackage ./pkgs/ps3vuart-tools { };
        libspe2        = ps3.pkgs.libspe2;

        spu-binutils = ps3.pkgs.buildPackages.spu-binutils;
        spu-gcc      = ps3.pkgs.buildPackages.spu-gcc;
      };

      devShells.x86_64-linux.default = pkgs.mkShell {
        packages = with pkgs; [
          pkgsCross.ppc64.buildPackages.gcc
          bison flex bc perl openssl elfutils ncurses pkg-config
        ];
        # The cc-wrapper's hardening flags (-O2, -fPIC, fortify, ...) leak into the
        # kernel build; the Nix build uses the unwrapped compiler.
        hardeningDisable = [ "all" ];
      };
    };
}
