{pkgs, ...}: (with pkgs; [
  # Web
  ffuf
  sqlmap
  nosqli
  pkgs.unstable.kiterunner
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
  massdns

  # Android app
  pkgs.unstable.jadx
  apkeep
  apktool

  # Hashes
  hashcat
  haiti
  john

  # Databases
  mariadb
  redis

  # Network
  wtfis # Passive hostname, domain and IP lookup tool
  inetutils
  whois
  dig
  nmap
  samba

  # Reverse
  binsider # Analyzer of executables using a terminal user interface

  # Misc
  metasploit
  openvpn
  zizmor # CI/CD Pipelines
  trufflehog # Look for secrets
  pkgs.nur.repos.anotherhadi.default-creds-tui
  pkgs.nur.repos.anotherhadi.cvss-tui
  qsreplace # Replace query strings
  anewer
  (writeShellScriptBin "anew" ''exec ${anewer}/bin/anewer "$@"'')
])
