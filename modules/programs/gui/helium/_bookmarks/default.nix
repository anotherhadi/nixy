# Managed bookmarks tree (general.nix lives in the bookmark bar instead)
# Items are {name, url} or folders {name, icon?, bookmarks = [...]}
(import ./tools.nix)
++ (import ./entertainment.nix)
++ (import ./infosec.nix)
++ (import ./other.nix)
++ (import ./jack.nix)
