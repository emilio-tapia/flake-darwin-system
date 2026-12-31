# Changelog

Todos los cambios notables de este proyecto serán documentados en este archivo.

Formato basado en [Keep a Changelog](https://keepachangelog.com/es-ES/1.1.0/).

## [Unreleased]

## [2.1.0] — 2026-12-31

### Added
- `darwinModules/maintenance.nix`: comando `limpiar` y tareas mensuales de launchd en m4Pro (cachés de gestores de paquetes, navegadores y apps; generaciones de Nix de más de 30 días + GC)
- `darwinModules/updates.nix`: comando `actualizar` y agente mensual que actualiza `flake.lock`, compila y notifica el diff sin activar nada; avisa de versiones nuevas de Determinate Nix
- `sudo` con Touch ID en m4Pro (también dentro de tmux)
- Workflows de GitHub: PR mensual con `flake.lock` actualizado y compilación de m4Pro en PRs y `master`
- Editores sin telemetría en m4Pro: VSCodium (ajustes declarados, portados de Cursor), Zed (telemetría apagada) y Helix
- Casks en m4Pro que estaban instalados a mano: `brave-browser`, `zoom`, `the-unarchiver`, `android-studio`, `arduino-ide`, `cmux`, `sync`, `tradingview`, `sysex-librarian`, `4k-video-downloader`, `4k-video-downloader+`; `sourcetree` en ambos hosts
- Runbooks `maintenance/limpieza.md` y `updates/actualizar.md`

### Fixed
- El switch abortaba en Homebrew: `taproom` y `rustnet` pasan de sus taps de terceros a `homebrew/core`
- Cask `cursor` renombrado a `grok-build-app` (nombre nuevo upstream)

## [2.0.0] — 2026-11-22

### Added
- `README.md` en la raíz: los dos hosts y sus releases, comandos de uso, estructura y dónde se añade cada cosa
- Índice maestro `docs/README.md` que enlaza todas las secciones de documentación (runbooks, web-tools, apps, changelog, code-review) e incluye la guía de dónde documentar cada herramienta
- Catálogo de apps GUI completado: categorías `media`, `design`, `development`, `communication`, `utilities`, `browsers`, `finance` (más `productivity`) con el inventario completo de las tres fuentes (Homebrew casks, Mac App Store y Nix `desktopApps.nix`); fichas dedicadas para `docker-desktop`, `dbeaver` y `appcleaner` (notas nix-vs-cask)
- Casks en m4Pro: `typewhisper` (dictado con IA), `royal-tsx` (conexiones remotas), `advanced-renamer` (renombrado por lotes), `qlmarkdown` (preview de Markdown en Quick Look) y `android-platform-tools` (`adb`/`fastboot`, instalado a mano y ahora declarado para que el cleanup no lo borre)
- Runbook de flujo `docs/runbooks/homeBrew/agregar-casks-y-brews.md`: cómo añadir o quitar un cask/brew sin romper `darwin-rebuild`, incluido el paso de `brew trust` para taps de terceros
- Web-tools: nuevo dominio `design` con la categoría `icons` (icons0) y categorías de `development` nuevas: `ui-components` (Evil Buttons, NeonBlade UI, Dot Matrix, Shark UI), `video` (Remocn) y `diagrams` (Mermaid Live Editor)
- `certificate-ripper` y `gocryptfs` anotados (comentados) en `terminalTools.nix` como herramientas candidatas

### Changed
- macbookPro usa `homebrew.onActivation.cleanup = "none"`: Homebrew instala y actualiza lo declarado pero no desinstala nada, para conservar las versiones ya instaladas de Chrome, Drive y Camunda Modeler (sus casks dejaron de soportar macOS 12). m4Pro sigue con `"zap"`
- Descripciones de `cloudTools.enable` y `terminalTools.enable` corregidas (eran un copy-paste de otro módulo)
- **Un solo archivo para todos los paquetes de Homebrew**: `darwinModules/homebrewPackages.nix` lista cada cask, brew y app del Mac App Store con los hosts que lo instalan (`both`, `onlyM4`, `onlyIntel`, `none`). Los `hosts/<host>/homeBrew.nix` conservan solo cómo corre Homebrew en ese host
- **`hosts/` simplificado**: cada host es un `default.nix` (hostName, stateVersion, usuario vía `${user}` e interruptores `*.enable` de los módulos) más su `homeBrew.nix`. Eliminados `hardware-configuration.nix`, `configuration.nix`, `darwin-configuration.nix` y `dev-tools.nix`, junto con las opciones que envolvían el propio archivo del host (`hardware.enable`, `siliconHomeBrew.enable`…); Homebrew se enciende con `homebrew.enable`
- `flake.nix`: eliminados el input `gitignore` y el argumento `modulesPath`, que no usaba nadie
- **Inputs por host.** `flake.nix` define dos releases: `current` (nixpkgs / nix-darwin / home-manager **26.05**) para m4Pro y `legacy` (25.05, fijado a revisiones exactas) para macbookPro. El MacBook 2015 corre macOS 12 y nixpkgs 25.11+ exige macOS 14, así que ese host queda congelado y `nix flake update` ya no lo mueve
- m4Pro sube a 26.05: Homebrew vuelve a `cleanup = "zap"` sin `extraFlags` ni `extraConfig` (nix-darwin 26.05 ya genera `--zap --force-cleanup` y marca cada entrada del Brewfile como `trusted: true`); `programs.zsh.dotDir` pasa a ruta absoluta y `programs.neovim.extraLuaConfig` a `initLua`
- Módulos compartidos adaptados a los dos releases: `archi` solo se instala en 25.05 (fue eliminado de nixpkgs) y la fuente Ubuntu usa `ubuntu-classic` donde existe; `oxker` se compila sin tests en 26.05 (sus snapshot tests fallan al compilar desde fuente)
- Eliminado el devShell `djangoReactStack` roto de `flake.nix` (importaba `./devenv/profiles.nix`, ruta inexistente) y los inputs `devenv` y `flake-utils` que solo usaba ese devShell
- Catálogo de apps GUI sincronizado con los cambios de casks de m4Pro (apps nuevas y hosts corregidos)
- Catálogo de apps GUI corregido: IINA, HTTPie y cool-retro-term pasan a `macbookPro`, DBeaver y Slack quedan marcados como sin instalar, y se añade Stirling-PDF (m4Pro)
- Entradas detalladas que faltaban en `docs/changelog/`: `v1.3.1.md` y `v1.4.0.md`
- Skill `nix-expert`: eliminadas las referencias a `devenv/profiles.nix` y `flake-utils`, documentado que `nix-homebrew` solo está activo en macbookPro y añadido el estado de soporte de Intel (macOS mínimo, fin de `x86_64-darwin`)

### Removed
- `eza` y `pgcli` de `environment.systemPackages`: ya los instala home-manager en ambos hosts
- `home_managerModules/lazyvim.nix`: estaba comentado entero y nadie lo importaba (LazyVim se configura desde el input `lazyvim`)
- macbookPro: casks `google-chrome`, `google-drive` y `camunda-modeler` (ya exigen macOS 13+ y el host corre macOS 12), `cool-retro-term` (cask deshabilitado por Homebrew) y `httpie` (el cask ya no existe con ese nombre). Dejan de estar declarados; las versiones ya instaladas se conservan (ver `cleanup = "none"` arriba)
- `docs/code-review.md`: era una copia idéntica de `docs/code-review_22032026.md`; queda solo el archivo fechado
- Casks `sourcetree`, `tradingview`, `losslesscut` y `handbrake-app` comentados en m4Pro (siguen en macbookPro salvo `tradingview`)
- `dbeaver-bin` y `slack` comentados en `desktopApps.nix`: ninguno de los dos hosts los instala ya desde nixpkgs
- Casks `iina`, `httpie-desktop` y `cool-retro-term` comentados en m4Pro

### Fixed
- macbookPro: el arreglo de Homebrew 7 se había aplicado también a este host, pero su Homebrew está fijado en 5.0.3 por nix-homebrew y no conoce `--force-cleanup`, así que `darwin-rebuild switch` habría abortado. Se quitan los flags y el `extraConfig` de trust que ese Homebrew no entiende
- `darwin-rebuild switch` fallaba con Homebrew 7.0 (`Calling the --cleanup switch is disabled!`): nix-darwin 25.05 sigue pasando `--cleanup` con `cleanup = "zap"`. Ambos hosts usan ahora `cleanup = "none"` + `extraFlags = [ "--zap" "--force-cleanup" ]`, el mismo comando que genera nix-darwin 26.05 (la limpieza con zap se mantiene). Volver a `cleanup = "zap"` al subir a 26.05
- Los taps de terceros (`gromgit/brewtils`, `domcyrus/rustnet`, `mikalv/mcdu`) perdían la confianza una y otra vez porque `~/.homebrew/trust.json` desaparecía. Ahora el Brewfile declara `tap "<user>/<repo>", trusted: true` (generado vía `homebrew.extraConfig` a partir de los `brews` con nombre completo) y `brew bundle` los vuelve a confiar en cada switch; ya no hace falta `brew trust` a mano para fórmulas
- Runbook de Homebrew actualizado con ambos cambios y con la solución al error de Full Disk Access al hacer zap de un cask

## [1.5.0] — 2026-06-27

### Added
- Sistema de documentación `docs/` con tres catálogos: `runbooks/` (CLI/TUI, agrupados por el archivo `.nix` que los declara), `web-tools/` (herramientas web online, por propósito) y `apps/` (apps GUI, por propósito). Cada carpeta tiene un README índice y cada herramienta una ficha con frontmatter; las facetas (fuente, lenguaje, host, precio) van como tags, no como carpetas
- Atajo `webtool`: función zsh en `programs.zsh.initContent` (ambos hosts) que lista las herramientas web del catálogo vía fzf (leyendo `name:`/`url:` del frontmatter) y abre la elegida en el navegador
- Cask `handy` (speech-to-text de cjpais) en m4Pro
- Fichas iniciales: runbooks de `dirsearch` y `ast-grep`; web-tools de exploradores AST/bytecode (Python Bytecode & AST Explorer, astexplorer.net, ast-explorer.dev) y `zperiod` (química); app `handy`

### Changed
- Skill `nix-expert` ampliada con la sección «Documentation & Catalogs», la regla de taxonomía (carpetas por propósito, facetas como tags) y la convención de invocar las apps de Nix como comando (no `python3 X.py`)

### Removed
- Bloque comentado de `dhv` en `darwinModules/development/customPackages.nix` (bloqueado por `textual-fspicker`, no disponible en nixpkgs 25.05)

## [1.4.0] — 2026-06-04

### Fixed
- tmux 3.4+ filtraba la respuesta a su consulta de color del terminal (OSC 10/11) dentro del panel al hacer attach, imprimiendo `10;rgb:.../11;rgb:...` antes del prompt en cada terminal nueva. Es un bug abierto de tmux sin fix ni opción para desactivar el feature ([tmux/tmux#4634](https://github.com/tmux/tmux/issues/4634)); se fija tmux a la última versión 3.3 (3.3a), anterior al feature, vía un overlay `tmuxPin` en `flake.nix` que aplica a darwin y home-manager en ambos hosts
- `darwin-rebuild switch` fallaba en el paso de Homebrew: Homebrew 5.1+ exige confirmación antes de `brew bundle --cleanup` y abortaba pidiendo `--force`/`--force-cleanup`/`$HOMEBREW_ASK`. Se añade `homebrew.onActivation.extraFlags = [ "--force-cleanup" ]` en ambos hosts para hacer el zap de forma no interactiva

### Changed
- `programs.tmux.mouse` desactivado (`false`) en ambos hosts: el mouse mode de tmux secuestraba la selección hacia su propio buffer y rompía Cmd+C. Ahora la selección con mouse y Cmd+C funcionan de forma nativa; el scroll usa el scrollback del terminal y el copy-mode de tmux queda por teclado

## [1.3.1] — 2026-06-02

### Fixed
- El auto-arranque de tmux creaba una sesión nueva por cada ventana de Alacritty/WezTerm (`exec tmux new-session`), que quedaban como sesiones detached huérfanas y se acumulaban sin límite. Ahora reutiliza la primera sesión libre (detached) y solo crea una nueva cuando todas están en uso, en ambos hosts

## [1.3.0] — 2026-06-02

### Added
- `programs.wezterm` declarativo en Nix en m4Pro y macbookPro, con fuente (`MesloLGS NF`) y paleta oceánica espejo de la configuración de Alacritty
- Auto-arranque de tmux al abrir Alacritty o WezTerm, vía `programs.zsh.initContent` (detección por `ALACRITTY_WINDOW_ID`/`TERM_PROGRAM`, sesión nueva e independiente por ventana), en ambos hosts
- Override de true color de tmux para WezTerm (`xterm-wezterm:RGB`/`:Tc`) en ambos hosts

### Changed
- WezTerm migrado de cask de Homebrew a Nix (`programs.wezterm`) en m4Pro
- `programs.tmux.terminal` corregido a `tmux-256color` en ambos hosts, eliminando la contradicción con el `default-terminal` del `extraConfig`
- En macbookPro el shell de Alacritty vuelve a ser zsh plano; tmux ahora se inicia desde el `.zshrc` en lugar del hack `zsh -l -c "tmux new -A -s main"`

### Removed
- `tmux` duplicado en `home.packages` de emilio (ya lo provee `programs.tmux`)

## [1.2.0] — 2026-05-14

### Added
- Módulo `customPackages` para empaquetar herramientas Python/Go/npm desde GitHub (helper `mkPythonAppFromGitHub` + plantillas para `buildGoModule` / `buildNpmPackage`), habilitado en m4Pro y macbookPro

### Changed
- pnpm movido de nix packages a Homebrew brew en ambos hosts (para acceder a la serie 11.x, no disponible en nixpkgs-25.05)
- `homebrew.onActivation.autoUpdate` activado en m4Pro y macbookPro

### Removed
- vscode deshabilitado en `darwinModules/desktopApps.nix` (en desuso)

## [1.1.1] — 2026-03-28

### Added
- Wezterm cask en m4Pro

### Changed
- Opencode movido de nix packages a Homebrew brew
- Skill version-control actualizado con gestión de changelog y versionamiento

## [1.1.0] — 2026-03-26

### Added
- Homebrew brews verificados: llmfit, models, whosthere, mole, snitch, bookokrat, dnspyre, cronboard, gittype
- Casks habilitados en macbookPro: cursor, figma, losslesscut, handbrake-app
- Code review analysis y Claude skills

### Changed
- Inputs del flake unificados a nixpkgs 25.05, nix-darwin 25.05, home-manager release-25.05
- Integración de `determinate.darwinModules.default` en ambas configuraciones
- Usuario dinámico de PostgreSQL vía `specialArgs`
- Sincronización de brews entre m4Pro y macbookPro
- Corrección de nombres de taps en Homebrew
- Docker-desktop deshabilitado en macbookPro

### Fixed
- `zsh.dotDir` corregido a ruta relativa en home-manager
- Guardas `optionalAttrs` para pgcli/jqp por compatibilidad de versión
- Paquetes no disponibles en 25.05 comentados con explicación
- Homebrew configs corregidos en ambos hosts

## [1.0.0]

### Added
- Flake nix-darwin para dos hosts: m4Pro (aarch64) y macbookPro (x86_64)
- Home Manager integrado como módulo de nix-darwin
- Homebrew gestionado vía nix-homebrew
- devenv con perfiles de desarrollo
- Sistema de versionamiento inicializado
