{ lib, pkgs, ... }:
let
  # The disk GRUB is installed to. Set by the install script via TAPLAB_GRUB_DEVICE (requires --impure),
  # and remembered in /etc/grub-device for rebuilds. Falls back to /dev/sda.
  grubDevice =
    let
      d = builtins.getEnv "TAPLAB_GRUB_DEVICE";
    in
    if d != "" then d else "/dev/sda";

  # "uefi" or "bios". Set by the install script via TAPLAB_BOOT_MODE (requires --impure),
  # and remembered in /etc/boot-mode for rebuilds. Falls back to bios.
  uefi = builtins.getEnv "TAPLAB_BOOT_MODE" == "uefi";
in
{
  # Enables the GRUB bootloader (BIOS: installed to the disk's MBR, UEFI: installed to the ESP).
  boot.loader.grub = {
    enable = true;
    devices = if uefi then [ "nodev" ] else [ grubDevice ];
    efiSupport = uefi;
    efiInstallAsRemovable = uefi;
  };
  boot.loader.efi.canTouchEfiVariables = false;
  boot.loader.timeout = 1;

  # The EFI system partition (created by disko.nix on UEFI machines).
  fileSystems."/boot" = lib.mkIf uefi {
    device = "/dev/disk/by-label/boot";
    fsType = "vfat";
  };

  # Specifies the kernal to use.
  boot.kernelPackages = pkgs.linuxPackages_latest;

  # Enables NetworkManager.
  networking.networkmanager.enable = true;

  # Enables the OpenSSH server for remote access.
  services.openssh.enable = true;

  # Sets the system state version - this should not be changed.
  system.stateVersion = "25.11";

  # Sets the hostname and domain for the system.
  networking.hostName = "nixos";
  networking.domain = "taplab.nz";

  # Sets the network-facing hostname from the number in /etc/taplab-laptop-number, if it exists. This is used to identify the device on the network (e.g. via DHCP/SSH) without changing its local hostname from nixos
  systemd.services.set-network-hostname = {
    wantedBy = [ "multi-user.target" ];
    before = [ "network-pre.target" ];
    serviceConfig.Type = "oneshot";
    path = [ pkgs.nettools ];
    script = ''
      if [ -f /etc/taplab-laptop-number ]; then
        hostname "nixos-$(cat /etc/taplab-laptop-number)"
      else
        echo "taplab-laptop-number file not found"
      fi
    '';
  };

  # Also sends nixos-<number> as the DHCP hostname on wired and wifi connections.
  # The setting is stored per connection, so the first time one comes up it is
  # saved and the connection is reactivated once.
  networking.networkmanager.dispatcherScripts = [
    {
      type = "basic";
      source = pkgs.writeShellScript "taplab-dhcp-hostname" ''
        [ "$2" = "up" ] || exit 0
        [ -s /etc/taplab-laptop-number ] || exit 0

        nmcli=${pkgs.networkmanager}/bin/nmcli
        name="nixos-$(${pkgs.coreutils}/bin/tr -d '[:space:]' < /etc/taplab-laptop-number)"

        case "$($nmcli -g connection.type connection show "$CONNECTION_UUID")" in
          802-3-ethernet | 802-11-wireless) ;;
          *) exit 0 ;;
        esac

        # Already correct, so don't reconnect again.
        [ "$($nmcli -g ipv4.dhcp-hostname connection show "$CONNECTION_UUID")" = "$name" ] \
          && [ "$($nmcli -g ipv6.dhcp-hostname connection show "$CONNECTION_UUID")" = "$name" ] \
          && exit 0

        $nmcli connection modify "$CONNECTION_UUID" \
          ipv4.dhcp-hostname "$name" ipv6.dhcp-hostname "$name" || exit 1
        $nmcli --wait 0 connection up "$CONNECTION_UUID"
      '';
    }
  ];

  #Prevents NetworkManager from overriding the hostname
  networking.networkmanager.settings = {
    main.hostname-mode = "none";
  };

  # Configures timezone and locale settings for New Zealand.
  time.timeZone = "Pacific/Auckland";

  i18n.defaultLocale = "en_NZ.UTF-8";
  i18n.extraLocaleSettings = {
    LC_ADDRESS = "en_NZ.UTF-8";
    LC_IDENTIFICATION = "en_NZ.UTF-8";
    LC_MEASUREMENT = "en_NZ.UTF-8";
    LC_MONETARY = "en_NZ.UTF-8";
    LC_NAME = "en_NZ.UTF-8";
    LC_NUMERIC = "en_NZ.UTF-8";
    LC_PAPER = "en_NZ.UTF-8";
    LC_TELEPHONE = "en_NZ.UTF-8";
    LC_TIME = "en_NZ.UTF-8";
  };

  # Enables zsh.
  programs.zsh.enable = true;

  # Prevents the modification of user accounts outside of NixOS configuration.
  users.mutableUsers = false;

  # Sets up the taplab user account.
  users.users.taplab = {
    isNormalUser = true;
    description = "taplab";
    extraGroups = [
      "networkmanager"
      "dialout"
    ];
    shell = pkgs.zsh;
  };

  # Sets up the root user account with a hashed password.
  users.users.root = {
    shell = pkgs.zsh;
    hashedPassword = "$6$0qyksVNkFXpXLynw$PgzzPOc55e9eB.vxA6.oxKHe5nrmrBgo0zdltvLGM1T3gqF2sCTG3MF5BZ1UNK1/lxpaVYUmM3G4h0plt4Sy01";
  };

  # Enables the plymouth boot screen to hide some of the boot messages.
  boot = {
    plymouth = {
      enable = true;
      theme = "spinner";
    };

    kernelParams = [
      "quiet"
      "splash"
      "loglevel=3"
      "rd.systemd.show_status=false"
      "vt.global_cursor_default=0"
    ];
  };

  # Enables the CUPS printing system.
  services.printing.enable = true;

  # Enable the U2F PAM module and set the key file. Make U2F optional with a fallback to password.
  security.pam.u2f = {
    enable = true;
    control = "sufficient";
    settings.authfile = "/etc/Yubico/u2f_keys";
    
    # Lock the u2f origin to nixos to allow hostname changes.
    settings.origin = "pam://nixos";
    settings.appId = "pam://nixos";
  };

  # Copy the U2F key file to the appropriate location with correct permissions.
  environment.etc."Yubico/u2f_keys" = {
    source = ../resources/security/u2f_keys;
    user = "root";
    group = "root";
    mode = "0600";
  };

  # Enable U2F and set up cue
  security.pam.services.login.u2fAuth = true;
  security.pam.u2f.settings.cue = true;
  environment.systemPackages = with pkgs; [
    pam_u2f
  ];
}
