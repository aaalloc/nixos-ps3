{ lib, pkgs, modulesPath, ... }:
let
  # Wi-Fi from the build machine's ~/.wifi (WIFI_SSID=..., WIFI_PSK=..., no quotes),
  # read when the config is evaluated: build with --impure.
  # The PSK ends up in /nix/store.
  home = builtins.getEnv "HOME";
  lines = lib.splitString "\n" (builtins.readFile "${home}/.wifi");
  parse = l: builtins.match "([A-Za-z_]+)=(.*)" l;
  wifi =
    if home == "" then throw "reading ~/.wifi needs --impure"
    else lib.listToAttrs (map (l: lib.nameValuePair (lib.elemAt (parse l) 0) (lib.elemAt (parse l) 1))
      (builtins.filter (l: parse l != null) lines));
in
{
  imports = [ "${modulesPath}/profiles/minimal.nix" ];


  fileSystems."/" = {
    device = "/dev/ps3dd";
    fsType = "ext3";
  };

  # Nothing is evaluated on the PS3 (256 MB RAM). Rebuild from the PC:
  #   nixos-rebuild switch --flake .#ps3 --target-host root@ps3
  # That needs nix and ssh here, but not nixos-rebuild or a copy of nixpkgs.
  system.disableInstallerTools = true;      # nixos-rebuild (python), nixos-option (man-db)
  nixpkgs.flake.setFlakeRegistry = false;   # a 200 MB copy of nixpkgs
  nixpkgs.flake.setNixPath = false;

  # No X11 and no fonts on this system
  fonts.fontconfig.enable = false;                              # fontconfig, freetype, dejavu
  security.pam.services.su.forwardXAuth = lib.mkForce false;    # xauth, libXmu, libXt
  # dbus without X11 autolaunch (libX11, libxcb). PS3 packages only: the
  # build machine keeps the cached dbus.
  nixpkgs.overlays = [ (final: prev: {
    dbus = if prev.stdenv.hostPlatform.isPower64
      then prev.dbus.override { x11Support = false; }
      else prev.dbus;
  }) ];

  boot.kexec.enable = false;
  services.lvm.enable = false;

  networking.hostName = "ps3";
  networking.firewall.enable = false;

  # Keep the kernel's interface names (eth0, wlan0)
  networking.usePredictableInterfaceNames = false;

  # NetworkManager does DHCP on eth0 and wlan0
  networking.modemmanager.enable = false;
  networking.networkmanager.enable = true;

  # not networkmanager.ensureProfiles because that one runs envsubst with Go
  environment.etc."NetworkManager/system-connections/wifi.nmconnection" = {
    mode = "0600";   # NetworkManager ignores keyfiles others can read
    text = lib.generators.toINI { } {
        connection = {
          id = "wifi";
          type = "wifi";
          autoconnect = true;
        };

        wifi = {
          mode = "infrastructure";
          ssid = wifi.WIFI_SSID;
          hidden = true;          # nothing is scanned (ap_scan=2): don't wait to see it
        };

        wifi-security = {
          key-mgmt = "wpa-psk";   # WPA2: Jupiter has no WPA3 (sae)
          psk = wifi.WIFI_PSK;
          # No scan to learn the AP's security, so spell it out
          # (what connected on the PS3): WPA2, CCMP only
          proto = "rsn";
          pairwise = "ccmp";
          group = "ccmp";
          pmf = 1;                # disabled: Jupiter has no MFP
        };
    };
  };

  services.openssh = {
    enable = true;
    settings.PermitRootLogin = "yes";
  };
  users.users.root.initialPassword = "nixos";

  # System info like neofetch (removed from nixpkgs); a shell script, no build
  environment.systemPackages = [
    pkgs.git
    pkgs.pfetch
    (pkgs.htop.override { sensorsSupport = false; })   # no hwmon in the kernel: lm-sensors would be dead weight

    pkgs.gnumake
    pkgs.spu-binutils
    pkgs.spu-gcc
    pkgs.libspe2 # for running SPU programs
    pkgs.spu-tools # spu-top, spu-ps
  ];
  environment.pathsToLink = [ "/include" ];   # libspe2.h in /run/current-system/sw/include

  # libspe2 runs SPU programs through spufs
  fileSystems."/spu" = {
    device = "spufs";
    fsType = "spufs";
  };

  # Daily user: root commands go through sudo (password: nixos)
  users.users.nixos = {
    isNormalUser = true;
    extraGroups = [ "wheel" ];
    initialPassword = "nixos";
  };

  system.stateVersion = "26.11";
}
