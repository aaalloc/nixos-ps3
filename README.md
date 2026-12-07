# nixos-ps3
A PS3 NixOS config for my personnal usage

## Needed
- a jailbroken ps3 
  - https://ps3tool.com/ and https://consolemods.org/wiki/PS3:Firmwares is your friend
- petitboot installed on your ps3
- a .wifi conf present at `~/.wifi` (feel free to update the conf to change that) with `WIFI_SSID=...` and `WIFI_PSK=...`
- a usb drive

## Build
From PC
```bash
sudo mkfs.ext3 -L nixos-usb /dev/sdX1 # format your usb
sudo mount /dev/sdX1 /mnt
nix shell nixpkgs#nixos-install-tools
sys=$(nix build --impure --print-out-paths .#toplevel)
sudo env PATH="$PATH" nixos-install --root /mnt --system "$sys" --no-root-passwd --no-channel-copy
sudo umount /mnt
```


## Installation (if you have /dev/ps3dd)
If you never formatted your `ps3dd` partition
(from petitboot shell)
```bash
mkfs.ext3 -L rootfs /dev/ps3dd
```

From petitboot shell
```bash
umount /tmp/petitboot/mnt/dev/ps3dd # we umount because it is read only
mount /dev/ps3dd /tmp/petitboot/mnt/dev/ps3dd
cp -a /tmp/petitboot/mnt/dev/sda1/. /tmp/petitboot/mnt/dev/ps3dd
sync
# good to go, lets reboot
reboot now
```

And it should appear as first entry from petitboot, `user:password` is `nixos:nixos`

# Live usb ?
No

## Remote update
if your `~/.wifi` is good, the ps3 will auto connect to your wifi and you can ssh into your ps3.

```bash
nix run nixpkgs#nixos-rebuild-ng -- switch --flake .#ps3 --target-host root@IP_PS3 --impure
```
