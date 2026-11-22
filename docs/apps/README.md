# Catálogo de aplicaciones (GUI)

Inventario de **apps de escritorio** gestionadas por este flake. A diferencia de:

- [`docs/runbooks/`](../runbooks/) → herramientas **CLI/TUI** (cómo usarlas: flags, recetas).
- [`docs/web-tools/`](../web-tools/) → herramientas **web** (online, sin instalar).

…aquí documentamos **apps GUI**: qué son, por qué las tengo, de qué **fuente**
vienen y dónde se declaran para gestionarlas.

---

## Fuentes (de dónde sale cada app)

| `source` | Dónde se declara | Para qué |
|----------|------------------|----------|
| `homebrew-cask` | `darwinModules/homebrewPackages.nix` → `casks` (una línea por app, con sus hosts) | Apps GUI no disponibles en nixpkgs |
| `mas` | `darwinModules/homebrewPackages.nix` → `masApps` | Apps del Mac App Store (requiere el brew `mas`) |
| `nix` | `darwinModules/desktopApps.nix` → `environment.systemPackages` | Apps GUI disponibles en nixpkgs (declarativas puras) |

---

## Taxonomía

Igual que en [web-tools](../web-tools/README.md#taxonomía): **las carpetas son por
propósito; la fuente, el host y el precio son facetas en el frontmatter, no carpetas.**

```
apps/<categoría>[/<subcategoría>]/<app>.md
```

> Motivo: el mismo propósito vive en varias fuentes (reproductor de vídeo: IINA es
> cask, VLC es nix). Si la fuente fuera carpeta, "media" quedaría partido en tres.

- Cada categoría tiene un `README.md` = índice (tabla) de sus apps.
- Cada app = un `.md` con frontmatter + nota corta (más larga solo si hay config/setup que recordar).

### Frontmatter de cada app

```yaml
---
name: Handy
source: homebrew-cask        # homebrew-cask | mas | nix
cask: handy                  # nombre del cask (o `nixpkg:` / `masId:` según fuente)
host: [m4Pro]                # [m4Pro] | [macbookPro] | both
category: productivity
homepage: https://handy.computer/
price: free                  # free | freemium | paid
license: open-source         # open-source | propietario
tags: [speech-to-text, dictation]
---
```

---

## Categorías

| Categoría | Qué incluye | Índice |
|-----------|-------------|--------|
| productivity | Notas, dictado, snippets, calendario… | [productivity/](productivity/README.md) |
| media | Vídeo/audio: reproductores, edición, conversión | [media/](media/README.md) |
| design | Figma, fuentes, iconos… | [design/](design/README.md) |
| development | IDEs, DB, API clients, contenedores, modelado | [development/](development/README.md) |
| communication | Slack, Teams, WhatsApp, correo… | [communication/](communication/README.md) |
| utilities | Limpieza, transferencia de archivos, torrents, drive | [utilities/](utilities/README.md) |
| browsers | Navegadores | [browsers/](browsers/README.md) |
| finance | Mercados, trading *(sin apps activas)* | [finance/](finance/README.md) |

*(Crea una categoría nueva como subcarpeta con su `README.md`.)*

---

## Cómo añadir una app

1. Decide **categoría** (propósito). Si no existe, créala con su `README.md`.
2. Crea `<app>.md` con el frontmatter de arriba (incluye `source` y `host`).
3. Añade una fila a la tabla del `README.md` de la categoría.
4. Asegúrate de que la app esté **declarada** en su fuente (cask/mas/nix).
