# profiles/workstation/xfwm4-theme.nix
# Catppuccin Mocha/Mauve xfwm4 window-decoration theme.
#
# catppuccin-gtk ships only xfwm4/themerc (no PNG assets), so xfwm4 cannot draw
# borders with it. This derivation takes the geometry/button glyphs from
# mint-themes' Mint-Y-Dark-Purple xfwm4 theme and recolors its PNG palettes to
# the user's mauve (#E0B0FF) for active windows and Catppuccin Mocha dark
# (#1e1e2e) for inactive windows. Fully deterministic, stdlib Python only.
{ pkgs, ... }:

let
  recolorScript = pkgs.writeText "recolor-xfwm4.py" (
    builtins.readFile ./assets/recolor-xfwm4.py
  );
in
pkgs.runCommand "catppuccin-mocha-mauve-xfwm4" {
  nativeBuildInputs = [ pkgs.python3 ];
  meta.description = "Mauve (#E0B0FF) xfwm4 window-decoration theme";
} ''
  mkdir -p "$out/share/themes/catppuccin-mocha-mauve-xfwm4"
  ${pkgs.python3}/bin/python3 ${recolorScript} \
    ${pkgs.mint-themes}/share/themes/Mint-Y-Dark-Purple/xfwm4 \
    "$out/share/themes/catppuccin-mocha-mauve-xfwm4"
''
