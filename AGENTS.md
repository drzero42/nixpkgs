# AGENTS.md

## Purpose

Public Nix flake exposing a small overlay of packages; `perSystem.packages` in `flake.nix` is the list. Consumed as a flake input; auto-updated every six hours by GitHub Actions.

## Layout

```
nixpkgs/
├── flake.nix                   # flake-parts entry point
├── overlay.nix                 # nixpkgs overlay
├── README.md
├── LICENSE
├── AGENTS.md
├── .envrc                      # direnv → devenv
├── devenv.{nix,yaml}           # dev shell
├── .claude/settings.json       # enables nixd LSP
├── packages/<name>/
│   ├── default.nix             # package derivation
│   ├── update.sh               # (optional) auto-update script
│   └── ...                     # patches, lockfiles, etc.
└── .github/workflows/update.yml
```

## Adding a new package

1. `mkdir packages/<name>/` and write `packages/<name>/default.nix` — a standard callPackage-shaped function.
2. If upstream is trackable, add `packages/<name>/update.sh` — mirror an existing one (e.g. `packages/kagi-cli/`) and substitute the name. Read the pin from `packages/.nix-update-version`; don't hardcode the nix-update version. Then `chmod +x packages/<name>/update.sh`.
3. Register in `flake.nix` under `perSystem.packages`:

   ```nix
   <name> = pkgs.callPackage ./packages/<name> {};
   ```

   `overlay.nix` re-exports `perSystem.packages` as-is, so there's nothing to add there.
4. Audit `meta.platforms` in `default.nix` so unsupported systems fail at eval, not build.
5. `git add packages/<name>/ flake.nix`, run `nix build .#<name>`, commit.

## Updating manually

```bash
./packages/<name>/update.sh
nix build .#<name>
```

## Formatting

`nix fmt` — runs `nixfmt-tree` (the flake's `formatter`) over all tracked `.nix` files.

## Devshell

`direnv allow` activates automatically on entering the directory. Provides `nixfmt-rfc-style`, `nix-update`, `jq`, `curl`.

## CI Behavior

Scheduled workflow runs at 00:17, 06:17, 12:17, 18:17 UTC. It invokes every package's `update.sh`, runs `nix flake update`, and — if anything changed — commits directly to `main` as `github-actions[bot]`. `build.yml` then builds every `x86_64-linux` package and pushes it to drzero42.cachix.org.

A failed updater has its edits reverted while the others proceed, and successful updates are still committed. The run only fails (and emails) once the same updater has failed 4 runs in a row (24h), so upstream lag and network blips stay quiet. The streak is read from earlier runs' `<pkg> update failed` warning annotations.

Manual trigger: Actions tab → "Scheduled update" → Run workflow.

## Gotchas

- `nixpkgs` tracks the current stable release branch (`nixos-26.11`), matching the consumer (`nix-config`), so the overlay's packages share their runtime closure with the system. Bump it in `flake.nix` when `nix-config` moves to the next release (e.g. `nixos-27.05`); `nix flake update` never changes branches. If an upstream needs a newer toolchain than stable ships, build just that package from a separate `nixos-unstable` input rather than moving everything back.
- Use `nix hash convert --to sri --hash-algo sha256 <base32>` — the older `nix hash to-sri` is deprecated.
- `nix-update`'s `--override-filename` path is relative to the repo root, e.g. `packages/claude-code/default.nix`.
- Set `meta.platforms` on each package — unsupported systems should fail at eval, not build.
- GitHub tarballs of repos using `export-subst` in `.gitattributes` aren't reproducible: substituted placeholders like `$Format:%D$` change whenever upstream branches move, so the `src` hash drifts with no new release. Strip the substituted file in `fetchFromGitHub`'s `postFetch` (see `packages/holmesgpt/default.nix`).
- `holmesgpt` is built with uv2nix from a vendored `uv.lock` that `update.sh` generates from upstream's `poetry.lock` (via `migrate-to-uv`). If a new upstream release pulls in an sdist-only dependency that doesn't declare its build backend, the scheduled update still commits but the build fails (e.g. `ModuleNotFoundError: No module named 'setuptools'`). Fix: add an override next to the `clickhouse-sqlalchemy` one in `packages/holmesgpt/default.nix`, adding `final.resolveBuildSystem { setuptools = [ ]; }` (or whatever backend it needs) to `nativeBuildInputs`.
- `unifi-network-mcp` (sirkirby/unifi-mcp's Network server) is also uv2nix, but from PyPI wheels: `packages/unifi-network-mcp/pyproject.toml` is a virtual project pinning `unifi-network-mcp==X`, and `update.sh` bumps the pin from PyPI and relocks with `uv lock --upgrade` only when the release changes (relocking every run would churn transitive pins). The version comes from `uv.lock`. Upstream is a monorepo whose packages take their versions from git tags (hatch-vcs), so building from source would need per-package version stamping; the wheels avoid that and keep upstream's exact pins (`aiounifi==95`, `aiohttp==3.14.5`), which nixpkgs' python set doesn't match.
- `konveyor` is consumer-built: a KWin plugin must match the consumer's KWin/Qt, so `overlay.nix` drops it. It's still pushed to cachix, so CI only rebuilds it (and reruns its unit tests, the only run of them under Nix, since upstream doesn't use it) when it or `flake.lock` changes. It's registered in `flake.nix` only so CI builds it. It and `konveyor-widgets` share `packages/konveyor/source.nix` (pinned to DevL0rd/Konveyor `main`; no releases), bumped by `packages/konveyor/update.sh`; `update.yml` builds both on a bump. `konveyor-widgets` is plain QML + Python and is cached and in the overlay like the rest. Plasmoids or commands moved between the two must not ship in both (they'd collide in the consumer's share/plasma/plasmoids).
- `opencode` (v2) and `opencode-desktop` are thin wrappers around upstream's own `nix/opencode.nix` / `nix/desktop.nix`, imported from the fetched `src` (import-from-derivation), `nix-update` can't evaluate IFD, so `packages/opencode/update.sh` bumps `version`/`hash` itself from npm's `@opencode/cli` `latest`. It also computes x86_64-linux's `nodeModulesHash` (fake-hash build, take `got:`), because a tag's `nix/hashes.json` is usually stale: upstream's bot refreshes it on `dev` after tagging. Other systems still use `hashes.json`. The desktop app's hashes in the tag's `hashes.json` (`desktop.cargoGit`, `ghosttyVtZigCache`) lag the same way, and upstream's `desktop.nix` silently falls back to `lib.fakeHash` for a missing entry. So `update.sh` also writes `packages/opencode/desktop-hashes.json`: it computes those hashes from upstream's `passthru.updaters` (fake-hash builds, take `got:`) and converts the archive pins (`pinnedArchiveSha256`) to SRI. `opencode-desktop` passes that file as `desktopHashes`. It lives under `packages/opencode/` so a failed opencode bump reverts it too.
- `obsidian-livesync` packages the release's prebuilt `main.js`/`manifest.json`/`styles.css` as a flat dir (Home Manager `programs.obsidian` community-plugin shape; `passthru.manifestId` spares HM reading `manifest.json` at eval). nix-update bumps only one hash per derivation, so `packages/obsidian-livesync/update.sh` takes `releases/latest` (skips upstream's pre-releases) and prefetches all three itself. The install check fails the build if `manifest.json`'s id/version don't match the pin.
- `obsidian-notebook-navigator` and `obsidian-tag-wrangler` follow the same pattern as `obsidian-livesync` (prebuilt release assets, flat dir, `passthru.manifestId`, own `update.sh`). Notebook Navigator also ships `languages.json`, which Obsidian does not load, so it is left out.
- `ktailctl` is upstream's release plus our tray Accounts menu fix (`tray-accounts-switch.patch`, merged upstream as f-koehler/KTailctl#747 after v0.23.1), from nixpkgs' recipe plus `threadweaver` and the project's tests in `checkPhase`. The patch applies only to 0.23.1, so the next release builds without it; delete the patch then, and drop the package once `nixos-26.11` (or its successor) ships a release with the fix. Upstream's go.mod may require a newer Go patch release than stable nixpkgs has, which fails the updater until nixpkgs catches up.
- `terrakube-cli` has only pre-release tags upstream (`v1.0.0-rc.N`), so its `update.sh` passes `--version=unstable`; without it nix-update ignores every release and the updater fails each run. Drop the flag once 1.0.0 is released.
- `conjur-cli`: upstream's go.mod has `replace github.com/cyberark/conjur-api-go => ... latest`, resolved by `go mod tidy` at release time, and the committed go.sum lags far behind (9.4.0's v0.16.1 doesn't build). `conjurApiVersion` in `default.nix` pins it; `update.sh` sets it to the conjur-api-go release that was newest when the CLI release was published, then runs nix-update. The modules derivation runs `go mod tidy` and hands the tidied go.mod/go.sum to the build via `vendor/.tidy/`. Because a fixed-output path depends only on name and hash, changing `conjurApiVersion` or the tidy step by hand needs `vendorHash = lib.fakeHash` first, or the old vendor dir is reused. `postPatch` also lowers go.mod's `go` line to nixpkgs' Go (upstream pins the newest patch release). `GOFIPS140=latest` matches upstream's release build (a test checks it).

## Agent skills

### Issue tracker

GitHub Issues at `github.com/drzero42/nixpkgs` via the `gh` CLI. External PRs ARE a triage surface. See `docs/agents/issue-tracker.md`.

### Triage labels

Default five-label vocabulary, no overrides. See `docs/agents/triage-labels.md`.

### Domain docs

Single-context: one `GLOSSARY.md` + `docs/adr/` at the repo root. See `docs/agents/domain.md`.
