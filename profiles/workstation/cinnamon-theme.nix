# profiles/workstation/cinnamon-theme.nix
# Mauve (#E0B0FF) active / Mocha dark inactive window decorations for Cinnamon.
#
# Cinnamon 6.6 / Muffin does NOT use xfwm4 PNGs or metacity-theme-3.xml: its
# frames.c builds a GtkStyleContext with widget path `window.ssd >
# headerbar.titlebar.horizontal.default-decoration` and loads CSS via
# gtk_css_provider_get_named(gtk-theme-name, "dark") — i.e.
# gtk-3.0/gtk-dark.css. Colors are overridden in-place for all GTK CSS variants
# and with `!important` on the titlebar/headerbar selectors so specificity
# cannot lose to catppuccin's `.titlebar.default-decoration` rules. Active
# frames get #E0B0FF mauve (dark title text); inactive (:backdrop) frames get
# #1E1E2E Mocha dark (light title text), matching the XFCE xfwm4 theme.
{ pkgs, ... }:

let
  base = pkgs.catppuccin-gtk.override {
    variant = "mocha";
    accents = [ "mauve" ];
  };
  srcName = "catppuccin-mocha-mauve-standard";
  outName = "catppuccin-mocha-mauve-borders";

  colorVars = ''
    @define-color wm_bg #e0b0ff;
    @define-color wm_unfocused_bg #1e1e2e;
    @define-color wm_title #11111b;
    @define-color wm_unfocused_title #a6adc8;
    @define-color wm_border #c79ae8;
    @define-color wm_highlight rgba(255, 255, 255, 0.25);
  '';

  # GTK3's CSS parser does not support `!important`; use higher specificity
  # than catppuccin's `.titlebar.default-decoration` and append last so the
  # cascade picks these rules. Muffin's frame path is
  # `window.ssd > headerbar.titlebar.horizontal.default-decoration`.
  cssOverrides = ''
    /* Mauve active / Mocha dark inactive window decorations (#E0B0FF) */
    window.ssd > headerbar.titlebar.horizontal.default-decoration,
    headerbar.titlebar.default-decoration,
    .titlebar.default-decoration,
    headerbar.default-decoration,
    .titlebar,
    headerbar {
      background-color: #e0b0ff;
      color: #11111b;
      border-color: #c79ae8;
    }
    window.ssd > headerbar.titlebar.horizontal.default-decoration:backdrop,
    headerbar.titlebar.default-decoration:backdrop,
    .titlebar.default-decoration:backdrop,
    headerbar.default-decoration:backdrop,
    .titlebar:backdrop,
    headerbar:backdrop {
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

  for css in \
    "$out/share/themes/${outName}/gtk-3.0/gtk.css" \
    "$out/share/themes/${outName}/gtk-3.0/gtk-dark.css" \
    "$out/share/themes/${outName}/gtk-4.0/gtk.css" \
    "$out/share/themes/${outName}/gtk-4.0/gtk-dark.css"
  do
    # Replace existing wm_* definitions in-place (first-match parsers see the
    # mauve values) and append the titlebar/headerbar overrides last.
    sed -i \
      -e 's/^@define-color wm_bg .*/@define-color wm_bg #e0b0ff;/' \
      -e 's/^@define-color wm_unfocused_bg .*/@define-color wm_unfocused_bg #1e1e2e;/' \
      -e 's/^@define-color wm_title .*/@define-color wm_title #11111b;/' \
      -e 's/^@define-color wm_unfocused_title .*/@define-color wm_unfocused_title #a6adc8;/' \
      -e 's/^@define-color wm_border .*/@define-color wm_border #c79ae8;/' \
      -e 's/^@define-color wm_highlight .*/@define-color wm_highlight rgba(255, 255, 255, 0.25);/' \
      "$css"
    cat >> "$css" <<'EOF'
${colorVars}
${cssOverrides}
EOF
  done

  sed -i \
    -e 's/^Name=.*/Name=${outName}/' \
    -e 's/^GtkTheme=.*/GtkTheme=${outName}/' \
    -e 's/^MetacityTheme=.*/MetacityTheme=${outName}/' \
    "$out/share/themes/${outName}/index.theme"
''
