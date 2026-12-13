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
        lib,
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
          # hiPrio: the sandbox wrapper ships its own rmpc.desktop (Exec=rmpc, Terminal=true), which would win
          (lib.hiPrio (pkgs.makeDesktopItem {
            name = "rmpc";
            desktopName = "Music";
            exec = "${scripts.term}/bin/term ${rmpc}/bin/rmpc";
            comment = "MPD client in the terminal";
            categories = ["Audio" "Music"];
            terminal = false;
            keywords = ["rmpc" "mpd" "player" "music" "lofi"];
          }))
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
              // No borders (the album art is in the base layout, see the theme).
              // The first tab is the one shown at startup
              tabs: [
                (name: "Directories", pane: Pane(Directories)),
                (name: "Queue", pane: Split(
                  direction: Vertical,
                  panes: [
                    (size: "1", pane: Pane(QueueHeader())),
                    (size: "100%", pane: Pane(Queue)),
                  ],
                )),
                (name: "Artists", pane: Pane(Artists)),
                (name: "Album Artists", pane: Pane(AlbumArtists)),
                (name: "Albums", pane: Pane(Albums)),
                (name: "Playlists", pane: Pane(Playlists)),
                (name: "Search", pane: Pane(Search)),
              ],
            )
          '';

          # Nerd Font icons, no borders, album art on the left of the header.
          # Everything not set here keeps rmpc's default (formats, column widths...)
          "rmpc/themes/nixos.ron".text = ''
            #![enable(implicit_some)]
            #![enable(unwrap_newtypes)]
            #![enable(unwrap_variant_newtypes)]
            (
              background_color: "${c.base00}",
              text_color: "${c.base05}",
              header_background_color: "${c.base00}",
              modal_background_color: "${c.base01}",
              modal_backdrop: true,
              preview_label_style: (fg: "${c.base0A}"),
              preview_metadata_group_style: (fg: "${c.base0A}", modifiers: "Bold"),
              highlighted_item_style: (fg: "${c.base0D}", modifiers: "Bold"),
              current_item_style: (fg: "${c.base00}", bg: "${c.base0D}", modifiers: "Bold"),
              borders_style: (fg: "${c.base03}"),
              highlight_border_style: (fg: "${c.base0D}"),
              symbols: (
                song: "󰝚 ",
                dir: " ",
                playlist: "󰲸 ",
                marker: " ",
                ellipsis: "…",
                song_style: (fg: "${c.base0D}"),
                dir_style: (fg: "${c.base0A}"),
                playlist_style: (fg: "${c.base0E}"),
              ),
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
              layout: Split(
                direction: Vertical,
                panes: [
                  (
                    size: "7",
                    pane: Split(
                      direction: Horizontal,
                      panes: [
                        (size: "16", pane: Pane(AlbumArt)),
                        (size: "2", pane: Pane(Empty())),
                        (
                          size: "100%",
                          pane: Split(
                            direction: Vertical,
                            panes: [
                              (size: "3", pane: Component("header")),
                              (size: "1", pane: Pane(Empty())),
                              (size: "1", pane: Pane(ProgressBar)),
                              (size: "1", pane: Pane(Empty())),
                              (size: "1", pane: Pane(Tabs)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  (size: "1", pane: Pane(Empty())),
                  (size: "100%", pane: Pane(TabContent)),
                ],
              ),
              components: {
                "header": Split(
                  direction: Vertical,
                  panes: [
                    (size: "1", pane: Split(
                      direction: Horizontal,
                      panes: [
                        (size: "100%", pane: Component("title")),
                        (size: "8", pane: Component("volume")),
                      ],
                    )),
                    (size: "1", pane: Component("artist_and_album")),
                    (size: "1", pane: Split(
                      direction: Horizontal,
                      panes: [
                        (size: "100%", pane: Component("state_and_time")),
                        (size: "12", pane: Component("modes")),
                      ],
                    )),
                  ],
                ),
                "title": Pane(Property(
                  content: [
                    (kind: Property(Song(Title)), style: (fg: "${c.base05}", modifiers: "Bold"),
                      default: (kind: Text("Nothing playing"), style: (fg: "${c.base04}", modifiers: "Bold"))),
                  ],
                  align: Left, scroll_speed: 1,
                )),
                "artist_and_album": Pane(Property(
                  content: [
                    (kind: Property(Song(Artist)), style: (fg: "${c.base0A}"),
                      default: (kind: Text("Unknown artist"), style: (fg: "${c.base0A}"))),
                    (kind: Text(" · "), style: (fg: "${c.base03}")),
                    (kind: Property(Song(Album)), style: (fg: "${c.base04}"),
                      default: (kind: Text("Unknown album"), style: (fg: "${c.base04}"))),
                  ],
                  align: Left, scroll_speed: 1,
                )),
                "state_and_time": Pane(Property(
                  content: [
                    (kind: Property(Status(StateV2(
                      playing_label: "󰐊", paused_label: "󰏤", stopped_label: "󰓛",
                      playing_style: (fg: "${c.base0B}"),
                      paused_style: (fg: "${c.base0A}"),
                      stopped_style: (fg: "${c.base08}"),
                    )))),
                    (kind: Text("  ")),
                    (kind: Property(Status(Elapsed)), style: (fg: "${c.base05}")),
                    (kind: Text(" / "), style: (fg: "${c.base03}")),
                    (kind: Property(Status(Duration)), style: (fg: "${c.base04}")),
                  ],
                  align: Left,
                )),
                "volume": Pane(Property(
                  content: [
                    (kind: Text("󰕾 "), style: (fg: "${c.base0D}")),
                    (kind: Property(Status(Volume)), style: (fg: "${c.base0D}")),
                    (kind: Text("%"), style: (fg: "${c.base0D}")),
                  ],
                  align: Right,
                )),
                "modes": Pane(Property(
                  content: [
                    (kind: Property(Status(RepeatV2(
                      on_label: "󰑖 ", off_label: "󰑖 ",
                      on_style: (fg: "${c.base0A}", modifiers: "Bold"), off_style: (fg: "${c.base03}"),
                    )))),
                    (kind: Property(Status(RandomV2(
                      on_label: "󰒝 ", off_label: "󰒝 ",
                      on_style: (fg: "${c.base0A}", modifiers: "Bold"), off_style: (fg: "${c.base03}"),
                    )))),
                    (kind: Property(Status(ConsumeV2(
                      on_label: "󰆴 ", off_label: "󰆴 ", oneshot_label: "󰆴 ",
                      on_style: (fg: "${c.base0A}", modifiers: "Bold"), off_style: (fg: "${c.base03}"),
                      oneshot_style: (fg: "${c.base08}"),
                    )))),
                    (kind: Property(Status(SingleV2(
                      on_label: "󰑘", off_label: "󰑘", oneshot_label: "󰑘",
                      on_style: (fg: "${c.base0A}", modifiers: "Bold"), off_style: (fg: "${c.base03}"),
                      oneshot_style: (fg: "${c.base08}"),
                    )))),
                  ],
                  align: Right,
                )),
              },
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
