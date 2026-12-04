{ ... }:

{
  # Services to allow VM integration.
  services.qemuGuest.enable = true;
  services.spice-vdagentd.enable = true;

  # My SSH public key for passwordless login.
  users.users.taplab.openssh.authorizedKeys.keys = [
    "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIH/sXIx+I7BCq6T4QfiEWqvh+E1d9+y4CrTijURf5Wsq clamt"
    "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIKo8ils310ISB82fo6XnYT1XsO7HoHWpk9553N0RJD5n alex-taplab@taplab-204e"
    "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIBFn+khwYLSN6MY0YlyGT2ZMi1Ho2MoVvNueIpm3ruE5 nixos@ansible"
  ];
  users.users.root.openssh.authorizedKeys.keys = [
    "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIH/sXIx+I7BCq6T4QfiEWqvh+E1d9+y4CrTijURf5Wsq clamt"
    "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIKo8ils310ISB82fo6XnYT1XsO7HoHWpk9553N0RJD5n alex-taplab@taplab-204e"
    "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIBFn+khwYLSN6MY0YlyGT2ZMi1Ho2MoVvNueIpm3ruE5 nixos@ansible"
  ];

  # Needed to run the VSCode SSH server.
  programs.nix-ld.enable = true;
}
