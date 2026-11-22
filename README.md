# nix-darwin flake

Configuración declarativa de dos Macs con [nix-darwin](https://github.com/nix-darwin/nix-darwin),
[home-manager](https://github.com/nix-community/home-manager) y Homebrew.

## Hosts

| Host | Máquina | Usuario | Release | Estado |
|------|---------|---------|---------|--------|
| `m4Pro` | Apple Silicon M4 Pro (`aarch64-darwin`) | `emilio` | nixpkgs / nix-darwin / home-manager **26.05** | Se actualiza con `nix flake update` |
| `macbookPro` | MacBook Pro 2015 Intel (`x86_64-darwin`), macOS 12 | `admin` | **25.05**, fijado a commits exactos | Congelado: nixpkgs 25.11+ exige macOS 14 |

Cada host usa su propio trío de inputs (`releases.current` / `releases.legacy` en
`flake.nix`). Los módulos de `darwinModules/` son compartidos, pero cada host los
evalúa con su release.

## Uso

```bash
# Aplicar la configuración (home-manager se activa solo)
sudo darwin-rebuild switch --flake ~/.config/nix-darwin#m4Pro
sudo darwin-rebuild switch --flake ~/.config/nix-darwin#macbookPro

# Probar sin activar
nix build .#darwinConfigurations.m4Pro.system --no-link

# Actualizar m4Pro (macbookPro no se mueve)
nix flake update
```

## Estructura

```
flake.nix                        inputs por release + mkDarwinSystem
hosts/<host>/default.nix         hostName, usuario e interruptores de módulos (*.enable)
hosts/<host>/homeBrew.nix        cómo corre Homebrew en ese host (cleanup, upgrade)
darwinModules/                   módulos compartidos (paquetes, defaults de macOS, fuentes)
darwinModules/homebrewPackages.nix   todos los casks/brews/MAS y en qué host va cada uno
home_manager/<user>_<host>.nix   configuración de usuario (zsh, tmux, terminales, git…)
docs/                            runbooks, catálogos de apps y web-tools, changelog
```

## ¿Dónde añado…?

| Quiero | Archivo |
|--------|---------|
| Una CLI de nixpkgs | `darwinModules/development/*.nix` |
| Una app GUI de nixpkgs | `darwinModules/desktopApps.nix` |
| Un cask, brew o app del Mac App Store | `darwinModules/homebrewPackages.nix` — una línea: `"nombre" = both \| onlyM4 \| onlyIntel \| none;` |
| Apagar un módulo entero en un host | `hosts/<host>/default.nix` → `<módulo>.enable = false;` |
| Configuración de un programa de usuario | `home_manager/<user>_<host>.nix` |

Antes de dar un cask a `macbookPro`, comprueba su macOS mínimo con
`brew info --cask <nombre>`. Tras tocar un módulo compartido, evalúa **los dos**
hosts.

## Documentación

Índice en [`docs/README.md`](docs/README.md). Historial en [`CHANGELOG.md`](CHANGELOG.md);
versión actual en [`VERSION`](VERSION).
