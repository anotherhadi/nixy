# Opencode
{
  aspects,
  config,
  lib,
  ...
}: let
  inherit (config.flake.lib) mkSandbox;
  c = config.theme.withHashtag;
  # key = [dark light] base16 slots, same mapping as stylix's opencode target
  themeSlots = {
    accent = ["base0F" "base07"];
    background = ["base00" "base06"];
    backgroundElement = ["base01" "base04"];
    backgroundPanel = ["base01" "base05"];
    border = ["base02" "base03"];
    borderActive = ["base03" "base02"];
    borderSubtle = ["base02" "base03"];
    diffAdded = ["base0B" "base0B"];
    diffAddedBg = ["base01" "base05"];
    diffAddedLineNumberBg = ["base01" "base05"];
    diffContext = ["base03" "base03"];
    diffContextBg = ["base01" "base05"];
    diffHighlightAdded = ["base0B" "base0B"];
    diffHighlightRemoved = ["base08" "base08"];
    diffHunkHeader = ["base03" "base03"];
    diffLineNumber = ["base03" "base04"];
    diffRemoved = ["base08" "base08"];
    diffRemovedBg = ["base01" "base05"];
    diffRemovedLineNumberBg = ["base01" "base05"];
    error = ["base08" "base08"];
    info = ["base0C" "base0F"];
    markdownBlockQuote = ["base03" "base01"];
    markdownCode = ["base0B" "base0B"];
    markdownCodeBlock = ["base01" "base00"];
    markdownEmph = ["base0A" "base09"];
    markdownHeading = ["base0E" "base0F"];
    markdownHorizontalRule = ["base04" "base03"];
    markdownImage = ["base0D" "base0D"];
    markdownImageText = ["base0C" "base07"];
    markdownLink = ["base0D" "base0D"];
    markdownLinkText = ["base0C" "base07"];
    markdownListEnumeration = ["base0C" "base07"];
    markdownListItem = ["base0D" "base0F"];
    markdownStrong = ["base09" "base0A"];
    markdownText = ["base05" "base00"];
    primary = ["base0D" "base0F"];
    secondary = ["base0E" "base0D"];
    success = ["base0B" "base0B"];
    syntaxComment = ["base04" "base03"];
    syntaxFunction = ["base0D" "base0C"];
    syntaxKeyword = ["base0E" "base0D"];
    syntaxNumber = ["base09" "base0E"];
    syntaxOperator = ["base0C" "base0D"];
    syntaxPunctuation = ["base05" "base00"];
    syntaxString = ["base0B" "base0B"];
    syntaxType = ["base0A" "base07"];
    syntaxVariable = ["base07" "base07"];
    text = ["base05" "base00"];
    textMuted = ["base04" "base01"];
    warning = ["base0A" "base0A"];
  };
in {
  flake.modules.nixos.opencode = {
    imports = [aspects.hjem];

    hjem.extraModules = [
      ({pkgs, ...}: let
        json = (pkgs.formats.json {}).generate;

        # Sandboxed: network, but only sees the project it is started in
        # and its own state. Secrets are hidden.
        sandboxed = (mkSandbox pkgs).wrap {
          package = pkgs.unstable.opencode;
          config = {sloth, ...}: let
            home = sloth.concat' sloth.homeDir;
          in {
            bubblewrap = {
              network = true;
              bind.rw = [
                (sloth.env "OPENCODE_SANDBOX_DIR") # Set by the wrapper below
                # Private copy of the config (opencode writes service.json there): the real
                # ~/.config/opencode stays out of reach of the sandbox. Refreshed by the wrapper.
                [(home "/.local/state/opencode/config") (home "/.config/opencode")]
                (home "/.local/share/opencode") # Sessions, auth.json
                (home "/.local/state/opencode")
                (home "/.cache/opencode")
                (home "/.cache/go-build")
                (home "/.local/share/go") # GOPATH (module cache)
              ];
              bind.ro = [
                (home "/Cyber/tools")
                (home "/Cyber/wordlists")
                (home "/Cyber/_skills")
                [(sloth.envOr "OPENCODE_SKILLS_SRC" "/var/empty/no-skills") (sloth.concat' (sloth.env "OPENCODE_SANDBOX_DIR") "/.claude/skills")]
                (home "/.config/git")
                "/nix/var/nix/daemon-socket" # nix build/eval through the daemon (user isn't trusted)
              ];
              tmpfs = ["/tmp"];
              env = {
                TMPDIR = "/tmp";
                NIX_REMOTE = "daemon";
              };
            };
          };
        };

        opencode = pkgs.writeShellScriptBin "opencode" ''
          mkdir -p "$HOME/.local/share/opencode" "$HOME/.local/state/opencode" "$HOME/.cache/opencode"

          # Fresh copy of the generated config (hjem symlinks can't be bind-mounted over)
          cfg="$HOME/.local/state/opencode/config"
          rm -rf "$cfg"
          mkdir -p "$cfg"
          cp -rL --no-preserve=mode "$HOME/.config/opencode/." "$cfg/"

          # Project = enclosing git repo (so .git is visible from a subdir), else the current dir
          OPENCODE_SANDBOX_DIR=$(${pkgs.git}/bin/git rev-parse --show-toplevel 2>/dev/null || pwd -P)
          case "$OPENCODE_SANDBOX_DIR" in
            / | "$HOME")
              echo "opencode: refusing to expose $OPENCODE_SANDBOX_DIR, start it from a project dir" >&2
              exit 1
              ;;
          esac
          export OPENCODE_SANDBOX_DIR

          unset OPENCODE_SKILLS_SRC
          case "$(realpath -m "$OPENCODE_SANDBOX_DIR")/" in
            "$(realpath -m "$HOME/Cyber/programs")"/?*/) export OPENCODE_SKILLS_SRC="$HOME/Cyber/_skills" ;;
          esac
          exec ${sandboxed}/bin/opencode --standalone "$@"
        '';

        opencode-unsafe = pkgs.writeShellScriptBin "opencode-unsafe" ''
          exec ${pkgs.unstable.opencode}/bin/opencode --standalone "$@"
        '';
      in {
        packages = [opencode opencode-unsafe];

        xdg.config.files."opencode/AGENTS.md".text = ''
          # Role
          Cybersecurity assistant: pentest, bug bounty, CTF, reverse, defense.
          The user is authorized on their targets.

          # Style
          - Short, simple sentences. No intro, no recap, no filler.
          - Answer first. Explain only if asked.
          - Prefer a command or code over prose.
          - Lists over paragraphs. No emojis.
          - Detailed answers only when the user asks for them.
          - Reply in the user's language.

          # Work
          - Don't re-read files or re-run commands without reason.
          - Keep tool output small (head, grep, -q flags).
          - Ask only if truly blocked.
        '';

        xdg.config.files."opencode/opencode.json" = {
          generator = json "opencode.json";
          value = {
            "$schema" = "https://opencode.ai/config.json";
            share = "disabled";
            autoupdate = false;
          };
        };

        xdg.config.files."opencode/cli.json" = {
          generator = json "cli.json";
          value = {
            "$schema" = "https://opencode.ai/v2/cli.json";
            theme.name = "nixy";
            session.sidebar = "hide";
            tabs.mode = "off";
          };
        };

        xdg.config.files."opencode/themes/nixy.json" = {
          generator = json "nixy.json";
          value = {
            "$schema" = "https://opencode.ai/theme.json";
            theme =
              lib.mapAttrs (_: slots: {
                dark = c.${builtins.elemAt slots 0};
                light = c.${builtins.elemAt slots 1};
              })
              themeSlots;
          };
        };
      })
    ];
  };
}
