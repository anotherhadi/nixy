{config, ...}: {
  imports = [
    # CHANGEME: You should probably remove those things:
    ./_secrets

    # You should let those lines as is
    ./_hardware-configuration.nix
  ];

  hjem.users.${config.nixy.username} = {
    lib,
    pkgs,
    ...
  }: {
    enable = true;

    sway.config = ''
      output "Philips Consumer Electronics Company PHL 252B9 UHB2223003334" position 0 0 scale 1
    '';

    # Work identity everywhere, personal identity on GitHub remotes
    xdg.config.files."git/config".value.includeIf = let
      identity = name: email: pkgs.writeText "gitconfig-${name}" (lib.generators.toGitINI {user = {inherit name email;};});
    in {
      "hasconfig:remote.*.url:**".path = identity "Hadrien" "hadi@example.fr";
      "hasconfig:remote.*.url:git@github.com:*/**".path = identity config.nixy.git.name config.nixy.git.email;
    };
  };

  users.users.${config.nixy.username}.hashedPassword = "$y$j9T$quUlRuvuYJ18asD8SUrh11$0mHCP7ZRIOYjNHY0oT.aFfVho1V0M65eClLzVo0RARD"; # CHANGEME: This is my password

  # USB devices allowed on this machine (modules/system/usbguard.nix)
  services.usbguard = {
    rules = ''
      allow id 8087:0b40 hash "DUBZOlz8w3hA6Z3XcyG1XyGcKn/1zRj640NOV9KO1W8=" name "USB3.0 Hub"
      allow id 17ef:30ba hash "zgRuBkoOVD6C344a7PjQ3uuHeE3wzslavAxqm8ENJRI=" name "V1003"
      allow id 17ef:30b6 hash "tKvk0SdzChVoyHrsu5m+E2+s13OUapE2ZNuD7wEBQLU=" name "USB3.1 Hub             "
      allow id 17ef:30b4 hash "wTivi5KX0d/LhwUniGXUNMNso8l9DjAOCYdgVEz9neQ=" name "ThinkPad Thunderbolt 4 Dock MCU Contoller"
      allow id 17ef:30b5 hash "lyjrzsUncFFvs5HhL5cTrapEeIeSQaMkeNlT0xg77AI=" name "40B1"
      allow id 31e3:1322 hash "hp6rsCH8Tcol8aUuwgisHSiBLN9zmc0tutgjWgCwd6Y=" name "Wooting 60HE+"
      allow id 17ef:30b7 hash "1iWU6E29bI6jNWGPBwznsns0AHykTzp8+9HVGbdoh7I=" name "USB2.0 Hub             "
      allow id 17ef:30b8 hash "68dErHOZ+4Ih+JrGHhh/GrPc96qB9datruH/kEoYw0w=" name "USB3.1 Hub             "
      allow id 17ef:30b9 hash "RGu7QEBL9apa5iULyuu1zTFnjtB+/EruGxUz041EeHw=" name "USB2.0 Hub             "
      allow id 0bda:8153 hash "ujM6o8/q5e+WgJ6qtTY1cNtCBlGfJrL5fdwbkmLsL2c=" name "USB 10/100/1000 LAN"
      allow id 17ef:30bb hash "ou3vbptyzD+cLeIXpyiQHz8KQ5t5oY9FLGOwGapZMz4=" name "ThinkPad Thunderbolt 4 Dock USB Audio"
      allow id 0461:554a hash "W4oTIFHkUliQe6PJjuFSoTp1wDGlVp/TI/CiqxfIg14=" name "HP 125 Wired Keyboard"
      allow id 0461:574a hash "XtcP0TdW6M1Xo39yJIinOQh7Gn3yeb9x8DIIN7ehdPU=" name "HP 125 USB Optical Mouse"
    '';
  };

  # Don't touch this
  system.stateVersion = "26.05";
}
