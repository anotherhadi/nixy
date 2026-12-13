# Rmpc is a TUI client for MPD (Music Player Daemon), plus the MPD user service it talks to
{
  aspects,
  config,
  ...
}: let
  inherit (config.flake.lib) mkSandbox;
  c = config.theme.withHashtag;
in {
  flake.modules.nixos.rmpc = {
    imports = [aspects.hjem];

    systemd.user.tmpfiles.rules = ["d %h/.cache/rmpc 0700 - - -"];

    hjem.extraModules = [
      ({
        config,
        pkgs,
        scripts,
        ...
      }: let
        home = config.directory;
        stateDir = "${home}/.local/state/mpd";
        socket = "${stateDir}/socket"; # Unix socket only: no TCP port, so the sandbox needs no network

        # Sandboxed: no network, only the MPD socket and its own config/cache.
        # The music itself is read by MPD, rmpc gets tags and album art through the socket
        rmpc = (mkSandbox pkgs).wrap {
          package = pkgs.rmpc;
          config = {sloth, ...}: let
            h = d: sloth.concat' sloth.homeDir "/${d}";
          in {
            bubblewrap = {
              bind.ro = [(h ".config/rmpc")];
              bind.rw = [(h ".cache/rmpc") (h ".local/state/mpd")];
              tmpfs = ["/tmp"];
            };
          };
        };
      in {
        packages = [
          rmpc
          (pkgs.makeDesktopItem {
            name = "rmpc";
            desktopName = "Music Player";
            exec = "${scripts.term}/bin/term ${rmpc}/bin/rmpc";
            comment = "MPD client in the terminal";
            categories = ["Audio" "Music"];
            terminal = false;
            keywords = ["rmpc" "mpd" "player" "music" "lofi"];
          })
        ];

        # Database, saved queue state and playlists, and the music itself
        persist.directories = [".local/state/mpd" "Music"];

        xdg.config.files = {
          "mpd/mpd.conf".text = ''
            music_directory "${home}/Music"
            playlist_directory "${stateDir}/playlists"
            db_file "${stateDir}/database"
            state_file "${stateDir}/state"
            sticker_file "${stateDir}/sticker.sql"

            bind_to_address "${socket}"
            auto_update "yes"
            restore_paused "yes"

            audio_output {
              type "pipewire"
              name "PipeWire"
            }
          '';

          "rmpc/config.ron".text = ''
            #![enable(implicit_some)]
            #![enable(unwrap_newtypes)]
            #![enable(unwrap_variant_newtypes)]
            (
              address: "${socket}",
              theme: "nixos",
              cache_dir: "${home}/.cache/rmpc",
              enable_config_hot_reload: false,
            )
          '';

          # Partial theme: everything not set here keeps rmpc's default (layout, formats...)
          "rmpc/themes/nixos.ron".text = ''
            #![enable(implicit_some)]
            #![enable(unwrap_newtypes)]
            #![enable(unwrap_variant_newtypes)]
            (
              background_color: "${c.base00}",
              text_color: "${c.base05}",
              header_background_color: "${c.base00}",
              modal_background_color: "${c.base01}",
              preview_label_style: (fg: "${c.base0A}"),
              preview_metadata_group_style: (fg: "${c.base0A}", modifiers: "Bold"),
              highlighted_item_style: (fg: "${c.base0D}", modifiers: "Bold"),
              current_item_style: (fg: "${c.base00}", bg: "${c.base0D}", modifiers: "Bold"),
              borders_style: (fg: "${c.base03}"),
              highlight_border_style: (fg: "${c.base0D}"),
              level_styles: (
                info: (fg: "${c.base0D}", bg: "${c.base00}"),
                warn: (fg: "${c.base0A}", bg: "${c.base00}"),
                error: (fg: "${c.base08}", bg: "${c.base00}"),
                debug: (fg: "${c.base0B}", bg: "${c.base00}"),
                trace: (fg: "${c.base0E}", bg: "${c.base00}"),
              ),
              progress_bar: (
                symbols: ["█", "█", "█", " ", "█"],
                track_style: (fg: "${c.base02}"),
                elapsed_style: (fg: "${c.base0D}"),
                thumb_style: (fg: "${c.base0D}"),
              ),
              scrollbar: (
                symbols: ["│", "█", "▲", "▼"],
                track_style: (fg: "${c.base02}"),
                ends_style: (fg: "${c.base03}"),
                thumb_style: (fg: "${c.base0D}"),
              ),
              tab_bar: (
                active_style: (fg: "${c.base00}", bg: "${c.base0D}", modifiers: "Bold"),
                inactive_style: (fg: "${c.base04}"),
              ),
            )
          '';
        };

        systemd.services = {
          mpd = {
            description = "Music Player Daemon";
            documentation = ["man:mpd(1)" "man:mpd.conf(5)"];
            after = ["graphical-session.target"];
            partOf = ["graphical-session.target"];
            wantedBy = ["graphical-session.target"];
            serviceConfig = {
              ExecStart = "${pkgs.mpd}/bin/mpd --systemd --no-daemon ${home}/.config/mpd/mpd.conf";
              Restart = "on-failure";
              # ~/.local/state/mpd (+ playlists), created on start
              StateDirectory = ["mpd" "mpd/playlists"];
              StateDirectoryMode = "0700";
              # Only reads ~/Music and talks to PipeWire (unix socket)
              NoNewPrivileges = true;
              PrivateTmp = true;
              ProtectSystem = "strict";
              ProtectKernelTunables = true;
              ProtectControlGroups = true;
              RestrictAddressFamilies = ["AF_UNIX"];
              RestrictNamespaces = true;
              LockPersonality = true;
              RestrictRealtime = true;
            };
          };

          # Exposes MPD on D-Bus (org.mpris.MediaPlayer2.mpd): media keys, playerctl, bar, swaync
          mpd-mpris = {
            description = "MPRIS bridge for MPD";
            after = ["mpd.service"];
            bindsTo = ["mpd.service"];
            partOf = ["graphical-session.target"];
            wantedBy = ["mpd.service"];
            serviceConfig = {
              ExecStart = "${pkgs.mpd-mpris}/bin/mpd-mpris -no-instance -network unix -host ${socket}";
              Restart = "on-failure";
              NoNewPrivileges = true;
              PrivateTmp = true;
              ProtectSystem = "strict";
              ProtectHome = "read-only";
              RestrictAddressFamilies = ["AF_UNIX"];
            };
          };
        };
      })
    ];
  };
}
