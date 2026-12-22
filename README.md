# nix-lab

Personal NixOS flake for **one** physical machine — a Toshiba Portege R30-C —
used in several roles. Every flake output builds that same machine; the
differences between outputs are role policies, not different hardware. GitHub
mirror: [thsigit/nix-config](https://github.com/thsigit/nix-config).

Managed by [Sigit Prasetyo](https://github.com/thsigit).

## Roles (flake outputs)

| Output        | Layers                          | Distinction                        |
|---------------|---------------------------------|------------------------------------|
| `system`      | `system/`                       | base OS only, no daemons           |
| `server`      | `system/` + `common/`           | headless, base daemons, **no AI**  |
| `ai-gateway`  | `system/` + `common/` + `ai-common/` | headless + full AI stack      |
| `workstation` | `system/` + `common/` + `ai-common/` + desktop | KDE Plasma 6 desktop + AI stack |
| `failsafe`    | nothing (independent)           | minimal recovery, ignores `system/`|

Roles cascade when you *read* them — `ai-gateway` is `server` plus AI,
`workstation` is that plus a desktop — but the **code is flat**: profiles never
import each other. Each one names the layers it wants directly. Inheriting from
a sibling profile drags along that profile's policy, which is how an early
attempt produced an `services.xserver.enable` conflict that only survived via a
`lib.mkDefault` hack. If a `mkDefault` is needed to tolerate your own import
graph, the graph is wrong.

## Live status

| | |
|---|---|
| Live profile | **`workstation`** (KDE Plasma 6 + AI) |
| NixOS | `26.11.20261220.1fbe61b` (Zokor) |
| Kernel | `6.18.70` (installed; reboot needed if still running previous kernel) |
| Bootloader | GRUB 2.12 (UEFI, ESP `/boot`) since 2026-12-22; systemd-boot commented out in `system/boot.nix` |
| `system.stateVersion` | `25.11` (system default; keep unless intentionally migrating) |

`#server` is the headless, no-AI *alternative* — not the current state.

## Layout

```
├── flake.nix              # nixpkgs 26.11, sops-nix, home-manager, litellm-cli, opencode
├── system/                # Base OS layer
│   ├── boot.nix           #   bootloader (GRUB since 2026-12-22; systemd-boot commented out)
│   ├── kernel.nix         #   kernel + packages
│   ├── locale.nix         #   locale, timezone
│   ├── networking.nix     #   interfaces, NetworkManager
│   ├── users.nix          #   user accounts, groups
│   ├── ssh.nix            #   OpenSSH hardening
│   ├── firewall.nix       #   nftables
│   ├── power.nix          #   TLP
│   ├── bluetooth.nix      #
│   ├── shell.nix          #
│   ├── sudo.nix           #   sudo rules (nixos-rebuild requires a password)
│   ├── swap.nix           #   zram + /swapfile (two-tier swap)
│   └── grub-failsafe.nix  #   recovery boot path
├── common/                # Long-running daemons
│   ├── ai/                #   deprecated re-export shim → ai-common (unused)
│   ├── ap/                #   hostapd, FreeRADIUS
│   ├── db/                #   legacy: only default.nix.old, imported by nothing
│   ├── mail/              #   mailpit SMTP sink
│   ├── media/             #   navidrome, calibre-web, mpd, linkding-podman
│   ├── monitoring/        #   cockpit, darkstat
│   ├── network/           #   tailscale, zerotier, dnsmasq, resolved
│   ├── packages/          #
│   ├── security/          #   SOPS, internal PKI
│   ├── storage/           #   samba, vsftpd, copyparty
│   └── web/               #   caddy, journal, blog, article, academic
├── ai-common/             # AI gateway stack
│   ├── litellm/           #   litellm.nix, admin.nix, stats.nix, litellm-cli.nix, config.yaml
│   ├── kaggle-proxy.nix   #   publishes the WSL Kaggle proxy at kaggle.home.arpa
│   ├── llama-cpp.nix      #   local LLM runner
│   ├── open-webui.nix     #   chat front-end
│   ├── opencode.nix       #   AI coding agent
│   └── whisper.nix        #   whisper.cpp STT
├── machines/              # Per-hardware configs
│   ├── portege-r30c/      #   the only machine a flake output builds (default.nix + hardware)
│   └── vantage-v14g4/     #   placeholder, not referenced by any output
├── profiles/              # Role compositions (one dir per flake output)
│   ├── ai-gateway/        #   system + common + ai-common
│   ├── failsafe/          #   independent recovery profile
│   ├── server/            #   system + common
│   ├── system/            #   system only
│   └── workstation/       #   system + common + ai-common, + home.nix, packages.nix, kde.nix
├── secrets/               # SOPS + age encrypted (dotenv/yaml)
├── settings/              # Single source of truth: user, paths, domain, network, AP
└── assets/                # Wallpaper and other static files
```

Layering notes:

- `system/` and `common/` are shared; `ai-common/` was graduated out of
  `common/ai/` on 2026-10-04 so `server` could shed it. Do not re-add it to
  `server`.
- `ai-common/default.nix` owns the `extraHosts` giving name resolution to the AI
  vhosts — those hostnames are the names the services are *published under*,
  so they belong to the stack, not to the profile named `ai-gateway`.
- `common/ai/default.nix` is a deprecated re-export shim. Nothing imports it.
  `common/db/` holds only `default.nix.old` and is imported by nothing.

## Services

- **Reverse proxy** — Caddy. `*.home.arpa` on the LAN, `*.basa-komodo.ts.net`
  over Tailscale. Services publish vhosts; they do not each configure Caddy.
- **AI gateway** — LiteLLM as a unified OpenAI-compatible endpoint, plus
  Open WebUI, llama.cpp, whisper.cpp and the opencode agent, published at
  `ai.`, `chat.`, `llama.`, `whisper.` and `ai-gateway.home.arpa`. The WSL-hosted
  Kaggle LLM proxy is published at `kaggle.home.arpa` (loopback via an SSH
  reverse tunnel).
- **Writing channels** — zensical-built static sites served via Caddy:
  `journal`, `blog`, `article`, and `academic`.
- **Internal PKI** — local CA plus a wildcard cert, issued by FreeRADIUS.
- **Secrets** — SOPS + age, encrypted at rest in `secrets/`. LiteLLM and Caddy
  also read `/srv/appdata/litellm/providers.env` *after* the sops secret, so an
  ad-hoc provider key added there overrides sops per variable with no rebuild
  (edit, then `sudo systemctl restart litellm`).
- **VPN** — Tailscale and ZeroTier.
- **Access point** — hostapd + FreeRADIUS on a dedicated wireless interface.

`karakeep.nix` and `trilium.nix` are present in `common/media/` but commented
out of `default.nix`, so they are not currently deployed.

## Platform

- `x86_64-linux`
- NixOS / nixpkgs `nixos-26.11` (migrating from 26.05), `system.stateVersion` kept as-is per module
- Unfree packages allowed: `google-chrome`, `open-webui`, `trilium-server`
- One permitted insecure package: `pnpm-9.15.9`
- Home Manager `release-26.11` (workstation only)
- `litellm-cli` is a **path input** (`path:/srv/repo/litellm-cli`, `flake=false`),
  so editing that repo changes this flake's inputs

## Deployment

No CI/CD — deployments are manual, and the owner runs them:

```bash
sudo nixos-rebuild switch --flake /srv/repo/nix-lab#workstation
```

Two rules that are deliberate, not oversights:

- `sudo` is passwordless for everything **except** `nixos-rebuild`, which
  requires a password (`system/sudo.nix`).
- Only `#workstation` is ever `switch`ed. Switching to `#server` would tear down
  KDE Plasma, Chrome and the AI stack from the live machine. To validate any
  other profile, use `nixos-rebuild build`, not `switch`.

## Branching

One repo, one branch:

```
main  → active development and public rolling release (the deployed end product)
```

Publishing is a normal push, per `WORKFLOW.md`:

```bash
git push origin main
```

GitHub: [thsigit/nix-config](https://github.com/thsigit/nix-config) — `main` is
a rolling release of whatever is currently deployed.

The old `dev` branch was retired on 2026-12-04; see `WORKFLOW.md`.

## Agent notes

`AGENTS.md` is the operational guide for coding agents working in this repo
(module conventions, verified standing facts, and hard operating constraints).
`WORKFLOW.md` covers the branch flow. Read `AGENTS.md` before editing anything.
