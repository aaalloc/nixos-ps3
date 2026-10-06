{ lib, pkgs, ... }: {
  boot.kernelPackages = pkgs.linuxPackagesFor (pkgs.callPackage ../pkgs/kernel { });
  boot.loader.grub.enable = false;
  # The default initrd module list (ahci, nvme, xhci_pci, ...) isn't built for
  # the PS3; storage, network and USB drivers are built in.
  boot.initrd.includeDefaultModules = false;
  boot.initrd.availableKernelModules = [ "usbhid" ];   # keyboard for an emergency shell
  boot.initrd.systemd.emergencyAccess = true;
  
  boot.kernelParams = [ "console=tty0" ];

  # Jupiter Wi-Fi is =m (see pkgs/kernel); ps3_jupiter_sta pulls in ps3_jupiter
  boot.kernelModules = [ "ps3_jupiter_sta" ];

  # ps3sm (temperatures, fan, buzzer) through /dev/ps3sysmngr (patch 0060)
  environment.systemPackages = [ (pkgs.callPackage ../pkgs/ps3vuart-tools { }) ];

  # The RSX's spare video RAM as swap (ps3vram is built in, see patch 0460).
  swapDevices = [ {
    device = "/dev/ps3vram";
    options = [ "x-systemd.makefs" "nofail" ];
  } ];

  # Jupiter only speaks wireless extensions (deprecated in NM 1.58, still there
  # with -Dwext=force) and refuses wpa_supplicant's scans: the patch makes NM
  # use ap_scan=2 and no bgscan (see the patch header)
  networking.networkmanager.package = pkgs.networkmanager.overrideAttrs (old: {
    mesonFlags = old.mesonFlags ++ [ "-Dwext=force" ];
    patches = old.patches ++ [ ../pkgs/networkmanager/jupiter.patch ];
  });
  # NM changes the MAC address while scanning; keep the chip out of that
  networking.networkmanager.wifi.scanRandMacAddress = false;

  system.build.installBootLoader = let
    jq = "cat /nix/var/nix/profiles/system/boot.json | ${pkgs.jq}/bin/jq -r";
  in pkgs.writeShellScript "install.sh" ''
    # nixos-rebuild runs this through systemd-run, whose PATH has no coreutils
    PATH=${lib.makeBinPath [ pkgs.coreutils ]}:$PATH
    label=$(${jq} '.["org.nixos.bootspec.v1"].label')
    kernel=$(${jq} '.["org.nixos.bootspec.v1"].kernel')
    kernel_cmdline=$(${jq} '.["org.nixos.bootspec.v1"].kernelParams | join(" ")')
    init=$(${jq} '.["org.nixos.bootspec.v1"].init')
    initrd=$(${jq} '.["org.nixos.bootspec.v1"].initrd')

    cat <<EOF > /kboot.conf
    timeout=100
    default=nixos

    nixos="$kernel arch=ppc64 initrd=$initrd init=$init $kernel_cmdline"
    EOF
  '';

}
