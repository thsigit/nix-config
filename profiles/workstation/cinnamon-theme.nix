# profiles/workstation/cinnamon-theme.nix
# Mauve (#E0B0FF) active / Mocha dark inactive window decorations for Cinnamon.
#
# Cinnamon 6.x / Muffin draws server-side window borders from
# metacity-1/metacity-theme-3.xml, whose active (`*_focused`) and inactive
# (`*_unfocused`) frame styles read `@define-color wm_*` from the GTK theme's
# gtk-3.0/gtk.css. catppuccin-mocha-mauve-standard already has the full
# focused/unfocused Metacity geometry; this derivation only overrides those
# color definitions (plus CSD .titlebar rules) to match XFCE's mauve/dark split.
{ pkgs, ... }:

let
  base = pkgs.catppuccin-gtk.override {
    variant = "mocha";
    accents = [ "mauve" ];
  };
  srcName = "catppuccin-mocha-mauve-standard";
  outName = "catppuccin-mocha-mauve-borders";

  cssOverrides = ''
    /* Mauve active / Mocha dark inactive window decorations (#E0B0FF) */
    @define-color wm_bg #e0b0ff;
    @define-color wm_unfocused_bg #1e1e2e;
    @define-color wm_title #11111b;
    @define-color wm_unfocused_title #a6adc8;
    @define-color wm_border #c79ae8;
    @define-color wm_highlight rgba(255, 255, 255, 0.25);

    /* CSD/GTK headerbars match Muffin server-side decorations */
    .titlebar,
    .csd .titlebar,
    headerbar,
    .csd headerbar {
      background-color: #e0b0ff;
      color: #11111b;
      border-color: #c79ae8;
    }
    .titlebar:backdrop,
    .csd .titlebar:backdrop,
    headerbar:backdrop,
    .csd headerbar:backdrop {
      background-color: #1e1e2e;
      color: #a6adc8;
      border-color: #1e1e2e;
    }
  '';
in
pkgs.runCommand outName {
  meta.description = "Catppuccin Mocha/Mauve GTK+Cinnamon theme with #E0B0FF active borders";
} ''
  mkdir -p "$out/share/themes"
  cp -r ${base}/share/themes/${srcName} "$out/share/themes/${outName}"
  chmod -R u+w "$out/share/themes/${outName}"

  cat >> "$out/share/themes/${outName}/gtk-3.0/gtk.css" <<'EOF'
${cssOverrides}
EOF
  cat >> "$out/share/themes/${outName}/gtk-4.0/gtk.css" <<'EOF'
${cssOverrides}
EOF

  sed -i \
    -e 's/^Name=.*/Name=${outName}/' \
    -e 's/^GtkTheme=.*/GtkTheme=${outName}/' \
    -e 's/^MetacityTheme=.*/MetacityTheme=${outName}/' \
    "$out/share/themes/${outName}/index.theme"
''
