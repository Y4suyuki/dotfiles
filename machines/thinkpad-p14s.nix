{ inputs, ... }:

{
  imports = [
    ./common.nix
    ./hardware/thinkpad-p14s.nix
    inputs.nixos-hardware.nixosModules.lenovo-thinkpad-p14s-amd-gen2
  ];

  networking.hostName = "thinkpad-p14s";

  # Laptop power management & firmware updates
  services.fwupd.enable = true;
  services.upower.enable = true;
  services.tlp = {
    enable = true;
    settings = {
      CPU_SCALING_GOVERNOR_ON_AC = "performance";
      CPU_SCALING_GOVERNOR_ON_BAT = "powersave";
      CPU_ENERGY_PERF_POLICY_ON_AC = "balance_performance";
      CPU_ENERGY_PERF_POLICY_ON_BAT = "power";
      # Uncomment to extend ThinkPad battery lifespan:
      # START_CHARGE_THRESH_BAT0 = 75;
      # STOP_CHARGE_THRESH_BAT0 = 80;
    };
  };

  # Touchpad & TrackPoint support
  services.libinput = {
    enable = true;
    touchpad.tapping = true;
  };

  # Do NOT change this value unless you know what you're doing.
  system.stateVersion = "26.05";
}
