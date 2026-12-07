{ lib, buildLinux, fetchurl, ... }@args:

let
  # The version archpower's patches target (kth5/archpower@4bad892b8a3f)
  version = "6.12.62";

  ps3Patches = map (p: { name = baseNameOf p; patch = p; })
    (lib.filesystem.listFilesRecursive ./patches);
in
buildLinux (args // {
  inherit version;
  src = fetchurl {
    url = "mirror://kernel/linux/kernel/v6.x/linux-${version}.tar.xz";
    hash = "sha256-E+LGhayPq13Zkt0QVzJVTa5RSu81DCqMdBjnt062LBM=";
  };

  defconfig = "ps3_defconfig";
  enableCommonConfig = false;   # skip the nixpkgs desktop baseline
  autoModules = false;          # otherwise every tristate becomes =m
  ignoreConfigErrors = false;   # fail when an option below doesn't stick

  kernelPatches = ps3Patches ++ args.kernelPatches or [ ];

  structuredExtraConfig = with lib.kernel; {
    # archpower choices
    PPC64_BIG_ENDIAN_ELF_ABI_V2 = yes;
    PREEMPT = yes;
    HZ_250  = yes;
    PS3_LPM = yes;
    SPU_FS  = yes;
    SND_PS3 = module;

    # PS3 drivers, most of them added by ./patches
    PS3_VRAM           = yes;   # built-in thanks to 0460
    PS3_FLASH          = no;    # replaced by PS3_FLASH_NG
    PS3_FLASH_NG       = yes;
    PS3_NOR_FLASH      = yes;
    PARTITION_ADVANCED = yes;
    PS3_PARTITION      = yes;
    PS3_DISP_MANAGER   = yes;
    PS3_PHYSMEM        = yes;
    PS3_STRGMNGR       = yes;
    PS3_ENCDEC         = yes;
    PS3_LV1CALL        = yes;
    SPUISO_FS          = yes;
    SPULDR_FS          = yes;
    # Kconfig asks these before USB, while USB is still =m from ps3_defconfig,
    # so =y is rejected there; archpower builds them in
    PS3_JUPITER        = module;
    PS3_JUPITER_STA    = module;

    # GCC 16 (archpower uses 15) warns in arch/powerpc/platforms/ps3/repository.c
    # (-Wstringop-overread false positive), and arch/powerpc builds with -Werror
    PPC_DISABLE_WERROR = yes;

    # Without it, idle time shows up as ~100% "irq" in top. The timer interrupt
    # that wakes the CPU from lv1_pause() arrives while Linux has interrupts masked, 
    # so it is replayed later from inside another interrupt context, and the tick counts as irq
    IRQ_TIME_ACCOUNTING = yes;

    # ps3_defconfig ships with heavy debugging enabled
    PROVE_LOCKING   = no;
    DEBUG_LIST      = no;
    PM_DEBUG        = no;
    DEBUG_INFO_NONE = yes;

    # required by systemd (nixos/modules/system/boot/systemd.nix);
    # DMIID is on that list too but doesn't exist on powerpc
    SECCOMP              = yes;
    CGROUPS              = yes;
    DEVTMPFS             = yes;
    FHANDLE              = yes;
    INOTIFY_USER         = yes;
    CRYPTO_USER_API_HASH = yes;
    CRYPTO_HMAC          = yes;
    CRYPTO_SHA256        = yes;
    TMPFS_POSIX_ACL      = yes;
    TMPFS_XATTR          = yes;

    # NixOS's wpa_supplicant unit bind-mounts /dev/rfkill
    # without it the service fails with 226/NAMESPACE 
    # and NetworkManager can't start it
    RFKILL = yes;

    # built-in: no USB modules needed in the initrd
    USB          = yes;
    USB_EHCI_HCD = yes;
    USB_OHCI_HCD = yes;
  };
})
