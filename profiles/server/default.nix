# profiles/server/default.nix
# Headless base system with REA/Android toolchain — **no AI stack**.
#
# Composition: `system/` + `common/` + `rea-tools`.
# Use: sudo nixos-rebuild switch --flake /srv/repo/nix-lab#server
#
# ⚠️ WARNING: Switching to `.#server` drops the entire AI stack:
#   - llama-cpp (llama.home.arpa)
#   - litellm proxy (ai.home.arpa) + Caddy envfile
#   - Open WebUI (chat.home.arpa)
#   - whisper.cpp (whisper.home.arpa)
#   - kaggle-proxy (kaggle.home.arpa)
#   - opencode agent
#   - DNS vhost entries for all AI services
# This profile is meant as a memory-saving fallback (no resident models),
# not a daily deploy target. The durable day-to-day profile is `#workstation`.
#
# Deliberately NOT importing `../ai-gateway`: profiles are alternatives you pick
# between, not layers to inherit. See AGENTS.md, "Layering".

{ config, lib, pkgs, ... }:

{
  imports = [
    ../../system
    ../../common
    # REA/Android toolchain (see common/rea-tools/README.md).
    ../../common/rea-tools
  ];

  services.rea-tools = {
    enable = true;
    general.enable = true;
    android = {
      enable = true;
      withEmulator = false;
    };
    rea = {
      enable = true;
      fullSuite = true;
    };
  };
}
