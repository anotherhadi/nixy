# Calcure is a modern TUI calendar and task manager
{
  aspects,
  config,
  ...
}: let
  inherit (config.flake.lib) mkSandbox;
in {
  flake.modules.nixos.calcure = {
    imports = [aspects.hjem];

    systemd.user.tmpfiles.rules = ["d %h/.local/share/calcure 0700 - - -"];

    hjem.extraModules = [
      ({
        config,
        lib,
        pkgs,
        scripts,
        ...
      }: let
        home = config.directory;
        dataDir = "${home}/.local/share/calcure"; # events.csv, tasks.csv, info.log

        # Sandboxed: no network, only its read-only config and its own data folder
        calcure = (mkSandbox pkgs).wrap {
          package = pkgs.calcure;
          config = {sloth, ...}: let
            h = d: sloth.concat' sloth.homeDir "/${d}";
          in {
            bubblewrap = {
              bind.ro = [(h ".config/calcure")];
              bind.rw = [(h ".local/share/calcure")];
              tmpfs = ["/tmp"];
            };
          };
        };
      in {
        packages = [
          calcure
          # hiPrio: the sandbox wrapper ships its own calcure.desktop, which would win
          (lib.hiPrio (pkgs.makeDesktopItem {
            name = "calcure";
            desktopName = "Calendar";
            exec = "${scripts.term}/bin/term ${calcure}/bin/calcure";
            comment = "Calendar and tasks in the terminal";
            categories = ["Office" "Calendar"];
            terminal = false;
            keywords = ["calcure" "calendar" "agenda" "tasks" "todo"];
          }))
        ];

        scripts.calendar = pkgs.writeShellScript "calendar" ''
          exec ${scripts.term}/bin/term ${calcure}/bin/calcure
        '';

        persist.directories = [".local/share/calcure"];

        xdg.config.files."calcure/config.ini".text = ''
          [Parameters]
          folder_with_datafiles = ${dataDir}
          log_file = ${dataDir}/info.log
          language = en
          birthdays_from_abook = No
          holiday_country = France
          start_week_day = 1
          weekend_days = 6,7
          use_24_hour_format = Yes
          show_week_numbers = No
          split_screen = No
          show_current_time = Yes
          show_keybindings = Yes
          ask_confirmation_to_quit = No
        '';
      })
    ];
  };
}
