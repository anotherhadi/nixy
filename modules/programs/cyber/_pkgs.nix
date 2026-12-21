{pkgs, ...}: (with pkgs; [
  # Web
  pkgs.unstable.ffuf
  pkgs.unstable.uro
  pkgs.unstable.katana
  pkgs.unstable.whatweb
  pkgs.unstable.httpx
  pkgs.unstable.dnsx
  pkgs.unstable.shuffledns
  pkgs.unstable.subfinder
  pkgs.unstable.urlfinder
  pkgs.unstable.cdncheck
  pkgs.unstable.naabu
  pkgs.unstable.alterx
  pkgs.unstable.interactsh
  pkgs.unstable.dalfox
  pkgs.unstable.nuclei
  pkgs.unstable.vulnx

  # Android app
  pkgs.unstable.jadx
  apkeep
  apktool
  apkleaks

  # Hashes
  hashcat
  haiti

  # Network
  inetutils
  whois
  dig

  # Reverse
  # binsider # Analyzer of executables using a terminal user interface

  # Misc
  # zizmor # CI/CD Pipelines
  pkgs.unstable.trufflehog # Look for secrets
  pkgs.nur.repos.anotherhadi.default-creds-tui
  pkgs.nur.repos.anotherhadi.cvss-tui
  qsreplace # Replace query strings
  anewer
  exiftool
  (writeShellScriptBin "anew" ''exec ${anewer}/bin/anewer "$@"'')
])
