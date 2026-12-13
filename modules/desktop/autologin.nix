# Autologin at boot: greetd starts sway directly on the first VT
{
  flake.modules.nixos.autologin = {
    pkgs,
    config,
    lib,
    ...
  }: {
    services.greetd.settings.initial_session = {
      command = "${pkgs.uwsm}/bin/uwsm start -F -- /run/current-system/sw/bin/sway";
      user = config.nixy.username;
    };

    security.pam.services.greetd.rules.session.fde_boot_pw = {
      order = 10000;
      control = "optional";
      modulePath = "${pkgs.pam_fde_boot_pw}/lib/security/pam_fde_boot_pw.so";
      args = ["inject_for=gkr"];
    };

    systemd.services.greetd = {
      after = ["systemd-udevd.service"];
      serviceConfig = {
        KeyringMode = lib.mkForce "shared";
        ExecStartPre = "${pkgs.systemd}/bin/udevadm settle --timeout=10";
      };
    };
  };
}
