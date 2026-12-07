# Kimi Code: Moonshot's agentic coding CLI
{
  aspects,
  config,
  ...
}: let
  inherit (config.flake.lib) mkSandbox;
in {
  flake.modules.nixos.kimi-code = {
    imports = [aspects.hjem];

    hjem.extraModules = [
      ({pkgs, ...}: let
        package = pkgs.stdenv.mkDerivation rec {
          pname = "kimi-code";
          version = "2.8.1";
          src = pkgs.fetchurl {
            url = "https://code.kimi.ai/kimi-code/binaries/${version}/kimi-code-linux-x64.tar.gz";
            hash = "sha256-XW/CL8SbTEoc/I1h4/565kokdjbepzeWAphA4cu379s=";
          };
          sourceRoot = ".";
          nativeBuildInputs = [pkgs.autoPatchelfHook];
          buildInputs = [pkgs.stdenv.cc.cc.lib];
          dontStrip = true; # Would drop the embedded JS blob
          installPhase = ''
            install -Dm755 kimi $out/bin/kimi
          '';
          meta.mainProgram = "kimi";
        };

        # Sandboxed: network, but only sees the project it is started in and its own state.
        # Secrets (~/.ssh, gh...) are hidden, so no push nor signed commits from inside.
        sandboxed = (mkSandbox pkgs).wrap {
          inherit package;
          config = {sloth, ...}: let
            home = sloth.concat' sloth.homeDir;
          in {
            bubblewrap = {
              network = true;
              bind.rw = [
                (sloth.env "KIMI_SANDBOX_DIR") # Set by the wrapper below
                (home "/.kimi-code") # Config, credentials, sessions
                (home "/.cache/go-build")
                (home "/.local/share/go") # GOPATH (module cache)
              ];
              bind.ro = [
                (home "/Cyber/tools")
                (home "/Cyber/wordlists")
                (home "/Cyber/_skills")
                (home "/.config/git")
                (home "/.local/share/spilltea/ca/mitmproxy-ca-cert.pem") # Proxy CA (public cert only, not the key), for the bugbounty .envrc
                "/bin" # /bin/sh, hardcoded by kimi's shell tool
                "/usr/bin" # /usr/bin/env shebangs
                "/nix/var/nix/daemon-socket" # nix build/eval through the daemon (user isn't trusted)
              ];
              tmpfs = ["/tmp"];
              env = {
                TMPDIR = "/tmp";
                NIX_REMOTE = "daemon";
                KIMI_CODE_NO_AUTO_UPDATE = "1"; # Managed by Nix
                KIMI_DISABLE_TELEMETRY = "1";
              };
            };
          };
        };

        kimi = pkgs.writeShellScriptBin "kimi" ''
          mkdir -p "$HOME/.kimi-code"

          # Project = enclosing git repo (so .git is visible from a subdir), else the current dir
          KIMI_SANDBOX_DIR=$(${pkgs.git}/bin/git rev-parse --show-toplevel 2>/dev/null || pwd -P)
          case "$KIMI_SANDBOX_DIR" in
            / | "$HOME")
              echo "kimi: refusing to expose $KIMI_SANDBOX_DIR, start it from a project dir" >&2
              exit 1
              ;;
          esac
          export KIMI_SANDBOX_DIR
          exec ${sandboxed}/bin/kimi "$@"
        '';

        kimi-unsafe = pkgs.writeShellScriptBin "kimi-unsafe" ''
          export KIMI_CODE_NO_AUTO_UPDATE=1 KIMI_DISABLE_TELEMETRY=1
          exec ${package}/bin/kimi "$@"
        '';
      in {
        packages = [kimi kimi-unsafe];

        files.".kimi-code/AGENTS.md".text = ''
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

        persist.directories = [".kimi-code"];
      })
    ];
  };
}
