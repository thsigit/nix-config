# nix-lab branch workflow

*Updated: 2026-12-04.*

## One branch: `main`

`/srv/repo/nix-lab` uses a single branch. `main` is both active development and
the public rolling release.

- Local `main` tracks `origin/main`.
- Every commit is pushed to GitHub (`thsigit/nix-config`).
- The deployed system is built from `main`.

Work and publish:

```bash
git checkout main
# edit, commit
git push origin main
```

Deploy:

```bash
sudo nixos-rebuild switch --flake /srv/repo/nix-lab#workstation
```

## Why `dev` was retired

The repo previously used `dev` for private development and `main` for the
public release, a holdover from when `nix-lab` and `nix-config` were separate
repos with unrelated histories. In practice work landed directly on `main`:
`dev` fell behind (eventually by 8 commits), and `origin/dev` existed even
though the workflow claimed `dev` was local-only.

On 2026-12-04 the `dev` branch was retired — both the local branch and
`origin/dev` were deleted — and the docs were updated to a single-`main` model.
If private staging is ever needed, use a short-lived feature branch or local
commits instead of reviving a long-lived `dev` branch.
