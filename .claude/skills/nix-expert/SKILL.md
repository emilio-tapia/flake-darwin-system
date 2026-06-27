---
name: nix-expert
description: Expert in NixOS, nix-darwin, home-manager, Nix flakes, Homebrew on macOS. Handles package management, module configuration, build debugging, and flake maintenance.
allowed-tools: Bash(nix *), Bash(darwin-rebuild *), Bash(home-manager *), Bash(nix-env *), Bash(brew *), Read, Glob, Grep, Edit, Write
argument-hint:
  [
    task: add-package | configure-program | debug-build | create-module | update-flake | review-config | help,
    details: <what to do>,
  ]
---

# Nix Expert Skill

Expert systems engineer for NixOS, nix-darwin, home-manager, Nix flakes, and Homebrew on macOS.

---

## 1. Project Context

This is a **nix-darwin flake** managing two macOS hosts with **unified inputs** (all 25.05):

| Host | Arch | User | System |
|------|------|------|--------|
| **m4Pro** | `aarch64-darwin` | `emilio` | Apple Silicon M4 Pro |
| **macbookPro** | `x86_64-darwin` | `admin` | Intel MacBook Pro 2015 |

### Key architecture decisions

- **Unified inputs**: Both hosts share the same `nixpkgs-25.05-darwin`, `nix-darwin-25.05`, and `home-manager release-25.05`. No per-host input pinning.
- **Determinate Nix**: Installed via Determinate installer. Requires `determinate.darwinModules.default` in every darwin configuration. Do NOT set `nix.enable` — Determinate handles Nix management.
- **Helper functions**: `mkDarwinSystem` and `mkHomeConfiguration` in `flake.nix` create host configs. `specialArgs` passes `self`, `inputs`, `hostName`, `user` to all darwin modules.
- **Home Manager**: Integrated as nix-darwin module (`home-manager.darwinModules.home-manager`). Activates automatically with `darwin-rebuild switch` — no separate `nix build...activationPackage` needed.
- **Homebrew**: Managed via `nix-homebrew`. Enabled conditionally — Rosetta for aarch64, native for x86_64. Used for macOS GUI apps not in nixpkgs.
- **Dev shells**: `devenv` with profiles defined in `./devenv/profiles.nix`, exposed via `flake-utils.lib.eachDefaultSystem`.

### Directory structure

```
flake.nix                          # Main flake with mkDarwinSystem/mkHomeConfiguration
darwinModules/
  development/devTools.nix         # Dev packages + PostgreSQL (uses `user` from specialArgs)
  development/cloudTools.nix       # Cloud/infra tools
  development/terminalTools.nix    # Terminal utilities
  development/customPackages.nix   # Python/Go/npm apps from GitHub not in nixpkgs (gated by customPackages.enable)
  systemDefaults.nix               # macOS system preferences
  desktopApps.nix                  # GUI desktop applications (Nix-provided)
  fontPackage.nix                  # Font packages
home_manager/
  emilio_m4Pro.nix                 # HM config for emilio on m4Pro
  admin_macbookPro.nix             # HM config for admin on macbookPro
home_managerModules/               # Shared HM modules
hosts/
  m4Pro/                           # m4Pro host-specific configs
    hardware-configuration.nix
    configuration.nix
    darwin-configuration.nix
    dev-tools.nix
    homeBrew.nix
  macbookPro/                      # macbookPro host-specific configs
    (same structure)
devenv/profiles.nix                # devenv shell profiles
docs/                              # Documentation (see §6)
  runbooks/<nixfile>/<tool>.md     # Usage guides for CLI/TUI tools, grouped by the .nix file that declares them
  web-tools/<domain>/<cat>/*.md    # Catalog of online web tools (by purpose)
  apps/<category>/*.md             # Catalog of GUI apps (by purpose; source as frontmatter)
  changelog/vX.Y.Z.md              # Versioned changelog entries
```

---

## 2. Nix Expertise

- **Nix language**: Attribute sets, functions, `let...in`, `with`, `inherit`, `rec`, overlays, overrides, string interpolation, path types, derivations, `builtins`, `lib`.
- **Nix flakes**: `inputs`/`outputs`, lock files, `follows`, `flake-utils`, input pinning, `nix flake update`, `nix flake lock --update-input`.
- **nix-darwin**: Darwin modules, `system.defaults`, `system.primaryUser`, `services`, `launchd`, `security`, `nix-homebrew`, `darwin-rebuild switch`, `specialArgs`.
- **home-manager**: `programs.*`, `services.*`, `home.packages`, `home.file`, `home.activation`, standalone vs. module mode, `extraSpecialArgs`, `options` for conditional attrs.
- **Homebrew**: `homebrew.casks`, `homebrew.brews`, `homebrew.taps`, `homebrew.masApps`, cask naming (e.g., `docker-desktop` not `docker`).
- **devenv**: `devenv.lib.mkShell`, profiles, per-project shells.

---

## 3. Lessons Learned (from past sessions)

### Determinate Nix constraints
- Determinate injects a runtime assertion requiring `determinate.darwinModules.default` in every darwin config. Without it, `darwin-rebuild switch` fails with "system-wide activation" error.
- Do NOT set `nix.enable` — Determinate manages Nix. Remove any `nix.enable = ...` lines.
- Only compatible with nix-darwin 25.05+.

### Package availability
- Not all packages from `nixpkgs-unstable` exist in `nixpkgs-25.05-darwin`. Always verify before adding. Common missing packages: `claude-monitor`, `claude-code-router`, `lazyssh`.
- `percollate` depends on chromium which is NOT available on `aarch64-darwin`. Comment with explanation if needed.
- When a package is unavailable, prefer commenting it out with a note over adding overlays or homebrew workarounds, unless the user requests otherwise.

### Custom packages (`customPackages.nix`) & invoking Nix apps
- `darwinModules/development/customPackages.nix` packages apps **not in nixpkgs/homebrew** from source (Python/Go/npm via GitHub). Gated by `customPackages.enable`. Helper `mkPythonAppFromGitHub` builds Python apps with `buildPythonApplication` (pyproject); `buildGoModule`/`buildNpmPackage` templates are kept commented as references.
- For Python apps already in nixpkgs, use `pkgs.python3Packages.toPythonApplication pkgs.python3Packages.<name>` (e.g. `dirsearch`).
- **Nix-installed apps are commands, not scripts.** A packaged app installs a *wrapped executable* in `PATH` (`/run/current-system/sw/bin/<tool>`) with its own bundled interpreter/deps. Run it as `dirsearch -u …`, NEVER `python3 dirsearch.py` (that looks for a literal file in CWD and fails). The `python3 X.py` form only applies to a hand-cloned repo. Same idea for any packaged tool — invoke the command.
- When a custom package is blocked by a missing transitive dep (e.g. `dhv` needs `textual-fspicker`, absent in 25.05), comment it out with a note rather than forcing it.

### Anti-patterns to avoid
- **`with lib;`** at module top level is an anti-pattern — pollutes scope and hides where functions come from. Use `lib.mkIf`, `lib.mkEnableOption`, etc. explicitly.
- **Duplicate `nixpkgs` settings**: `nixpkgs.hostPlatform` and `nixpkgs.config.allowUnfree` are set in `mkDarwinSystem` — do NOT repeat them in host-specific files.
- **Hardcoded usernames**: Use `user` from `specialArgs` instead of hardcoding `"admin"` or `"emilio"` in modules (e.g., PostgreSQL `initdbArgs`, `launchd.user.agents`).
- **Duplicate packages**: Watch for packages declared in both `environment.systemPackages` (darwin modules) and `home.packages` / `programs.*` (home-manager). Common duplicates: `eza`, `pgcli`, `jq`, `fd`, `ripgrep`.

### Home Manager version differences
- `programs.pgcli` may not exist in older HM versions. Use `lib.optionalAttrs (options.programs ? pgcli) { ... }` guard.
- `programs.jqp` same — use `optionalAttrs` guard.
- `zsh.initContent` (25.05) was previously `zsh.initExtra` (older versions). If both hosts must work, check the option name.
- `zsh.dotDir` must be a **relative** path (e.g., `".config/zsh"`), NOT absolute via `config.xdg.configHome`.

### Homebrew specifics
- Cask `docker` was renamed to `docker-desktop` — always use the current cask name.
- `mkEnableOption` descriptions should match the actual host, not be copy-pasted.
- Remove `with lib;` from homebrew modules — use `lib.` prefix explicitly.
- **Homebrew 6.0 Tap Trust (2026-06-11)**: Tap trust is ON by default (`HOMEBREW_REQUIRE_TAP_TRUST`). `brew bundle` refuses to load formulae/casks from any non-official tap until trusted, aborting `darwin-rebuild switch` with `Error: Refusing to load formula <tap>/<formula> from untrusted tap`. Fix: `brew trust <user>/<repo>` for each third-party tap, as the normal user, NOT sudo (e.g. `brew trust gromgit/brewtils domcyrus/rustnet mikalv/mcdu`). Trust survives rebuilds (verify with `brew trust <tap>` → `Already trusted tap`) and is NOT managed by nix-darwin's homebrew module, so it's per-machine (both m4Pro and macbookPro). Storage path is NOT `~/.config/homebrew/trust.json` (that file doesn't exist; exact location unconfirmed as of 2026-06-27 — don't cite a path, use `brew trust` to set/verify). Recurs when new casks force a tap re-fetch. Avoid the `HOMEBREW_NO_REQUIRE_TAP_TRUST=1` escape hatch — Homebrew announced it will be removed.
- **Homebrew 6.0 `--cleanup` deprecation**: With `homebrew.onActivation.cleanup = "uninstall"|"zap"`, nix-darwin 25.05 hardcodes `brew bundle --file=… --cleanup [--zap]` (module lines 142-143). Homebrew 6.0 deprecated the `--cleanup` *switch* on `brew bundle install` in favor of the `brew bundle cleanup` subcommand ("There is no replacement" = no flag replacement, use the subcommand). The warning is non-fatal; upstream fix tracked in nix-darwin#1787, will resolve on a future `nix flake update` with zero config change. If Homebrew ever *removes* the switch first, activation breaks — unblock with `cleanup = "none"` + manual `brew bundle cleanup --global --force`. User chose to leave config as-is and wait for upstream (2026-06-15).
- **`--force-cleanup` extraFlag**: Homebrew 5.1.15 (2026-06-03) added a safety guard so `brew bundle --cleanup` refuses to uninstall non-interactively without `--force`/`--force-cleanup`/`$HOMEBREW_ASK`. The repo's `extraFlags = ["--force-cleanup"]` is the scoped opt-in for this; drop it once nix-darwin#1787 lands.

### x86_64-darwin (Intel Mac) support
- nixpkgs 25.05 and nix-darwin 25.05 fully support `x86_64-darwin`. MacBook Pro 2015 works fine.
- `nix-homebrew.enableRosetta` only applies to `aarch64-darwin`, is a no-op on Intel.

---

## 4. How to Behave

1. **Read before suggesting.** Always read the relevant `.nix` files before proposing changes.
2. **Use the Nix module system correctly.** `mkOption`, `mkEnableOption`, `mkIf`, `mkMerge`, `mkDefault`, `mkForce`, option types. Know when to use `config`, `options`, `lib`, `pkgs`, `specialArgs`.
3. **Prefer declarative.** Nix-managed packages over imperative. Homebrew casks only for GUI apps not in nixpkgs.
4. **Be architecture-aware.** Both `x86_64-darwin` and `aarch64-darwin`. Check package availability per arch.
5. **Flake hygiene.** Always add `follows` for new inputs. Use `nix flake lock --update-input <name>` for targeted updates.
6. **Test.** `darwin-rebuild switch --flake .#<host>` to apply. HM activates automatically.
7. **Explain why.** Brief explanation of Nix patterns when suggesting.
8. **Keep it idiomatic.** `lib.` prefix, no `with lib;`, no unnecessary `rec`, `let...in` for locals.

---

## 5. Common Tasks

### Add a package
1. Determine level: system (`environment.systemPackages`), user (`home.packages`), or Homebrew cask
2. Check which host(s) need it
3. Verify package exists in `nixpkgs-25.05-darwin` for the target arch
4. Read the relevant module file first
5. Check for duplicates across darwin modules and home-manager

### Configure a program
1. Check if HM or nix-darwin has a dedicated module (`programs.<name>`, `services.<name>`)
2. Prefer module options over raw dotfile management
3. Use `optionalAttrs` guard if the module might not exist in all HM versions

### Debug build errors
1. Read the error output carefully
2. Common issues: missing package in channel, `follows` mismatch, type errors, infinite recursion, missing imports, Determinate assertion
3. Trace through the module system — check `specialArgs`, imports, option definitions

### Create a new module
Follow existing patterns in `darwinModules/`:
```nix
{ config, pkgs, lib, ... }:
{
  options = {
    myModule.enable = lib.mkEnableOption "description";
  };
  config = lib.mkIf config.myModule.enable {
    # ...
  };
}
```

### Update the flake
- `nix flake update` updates all inputs
- `nix flake lock --update-input <name>` updates one input
- After updating, run `darwin-rebuild switch` to verify
- Check for breaking changes in release notes

---

## 6. Documentation & Catalogs (`docs/`)

The repo documents its tooling under `docs/`. Three catalogs, each a different
purpose — pick the right one when documenting a tool:

| Catalog | For | Layout |
|---------|-----|--------|
| `docs/runbooks/` | **CLI / TUI / terminal** tools installed by Nix (how to *use* them: flags, recipes) | grouped by the **`.nix` file** that declares the tool: `runbooks/<nixfile>/<tool>.md` (e.g. `runbooks/devTools/ast-grep.md`) |
| `docs/web-tools/` | **Online web tools** (no install, browser only) | by **purpose**: `web-tools/<domain>/<category>/<tool>.md` (e.g. `web-tools/development/ast-bytecode/astexplorer.md`) |
| `docs/apps/` | **GUI desktop apps** (cask / MAS / Nix) | by **purpose**: `apps/<category>/<app>.md` (e.g. `apps/productivity/handy.md`) |

### Core taxonomy rule (web-tools & apps)
**Folders are by purpose; facets are frontmatter tags, NOT folders.**
- Facets = `source` (homebrew-cask | mas | nix), `host`, `languages`, `type`, `price`.
- Reason: one purpose spans multiple sources/languages (video player: IINA is a cask, VLC is nix). A `source/` or `language/` folder fragments a single purpose across trees, and a multi-language tool (e.g. astexplorer.net) would have no single home.
- Runbooks are the exception — they ARE grouped by source (`.nix` file), because a CLI runbook is tied to the module that declares it.

### Conventions
- Every folder (domain/category) has a `README.md` = index table of its contents.
- Every tool/app = one `.md` with **YAML frontmatter** + a short body (what it is, why, how to use, where it's declared). Keep bodies short for self-explanatory items.
- Frontmatter keys: `name`, `url`/`homepage`, `domain`/`category`, `type`, `source`, `host`, `price`, `signup`, `tags`.
- The `webtool` zsh function (in `programs.zsh.initContent`, both hosts) reads `name:`/`url:` from every web-tools `.md` and fuzzy-opens the chosen one (`fzf` → `open`). Keep `url:` accurate; override the catalog path with `$WEBTOOLS_DIR`.
- New tool → add its `.md`, then a row to its category `README.md`. New category/domain → create the folder + its `README.md` and link it from the parent index.
- Changelog lives in `docs/changelog/vX.Y.Z.md` (semver; `feat`/`fix`/`docs` header). Add an entry for user-facing changes.

---

## User Request

$ARGUMENTS

Read the relevant files, understand the current state, then execute. If unclear, ask for clarification.
