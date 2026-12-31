# Runbooks de herramientas

Guías prácticas de uso de las herramientas instaladas en este flake (CLI de
seguridad, dev, infra…). Cada runbook documenta **cómo se invoca la herramienta
tal como la instala Nix** (no como en su repo original) y los flujos de uso más
comunes.

## Convención clave (Nix)

Las herramientas instaladas declarativamente viven como **ejecutables en el
`PATH`** (`/run/current-system/sw/bin/<tool>`), no como scripts sueltos. Se
llaman como comando:

```bash
dirsearch -u https://ejemplo.com      # ✅ así
python3 dirsearch.py -u ...            # ❌ eso es solo cuando clonas el repo
```

## Organización

Los runbooks se agrupan en subcarpetas **según el archivo `.nix` donde está
declarada la herramienta**, de modo que la estructura de `docs/runbooks/` espeja
la de `darwinModules/`:

```
docs/runbooks/
├── customPackages/   ← tools de darwinModules/development/customPackages.nix
│   └── dirsearch.md
├── devTools/         ← tools de darwinModules/development/devTools.nix
│   └── ast-grep.md
├── homeBrew/         ← lo declarado en darwinModules/homebrewPackages.nix
│   └── agregar-casks-y-brews.md
├── maintenance/      ← lo declarado en darwinModules/maintenance.nix
│   └── limpieza.md
└── updates/          ← lo declarado en darwinModules/updates.nix
    └── actualizar.md
```

Además de runbooks de herramientas, esta carpeta admite **runbooks de flujo**:
procedimientos operativos ligados a un `.nix` concreto (p. ej. cómo añadir algo
a Homebrew sin romper el `darwin-rebuild`).

## Índice

| Herramienta / flujo | Categoría | Declarada en | Runbook |
|---------------------|-----------|--------------|---------|
| dirsearch   | Web — fuzzing de rutas/directorios | `customPackages.nix` | [customPackages/dirsearch.md](customPackages/dirsearch.md) |
| ast-grep    | Dev — búsqueda/refactor por AST | `devTools.nix` | [devTools/ast-grep.md](devTools/ast-grep.md) |
| Añadir cask / brew | Flujo — instalar apps vía Homebrew (incluye el `brew trust` que rompe el switch) | `homeBrew.nix` | [homeBrew/agregar-casks-y-brews.md](homeBrew/agregar-casks-y-brews.md) |
| Limpieza de disco | Flujo — cachés y generaciones de Nix (comando `limpiar` + tareas mensuales) | `maintenance.nix` | [maintenance/limpieza.md](maintenance/limpieza.md) |
| Actualizaciones | Flujo — update mensual preparado (comando `actualizar` + tarea mensual + PR en GitHub) | `updates.nix` | [updates/actualizar.md](updates/actualizar.md) |

> ⚠️ Las herramientas ofensivas de esta carpeta son **solo para pruebas
> autorizadas** (pentest con permiso, CTF, laboratorios propios). Escanear
> sistemas de terceros sin consentimiento es ilegal.

## Cómo añadir un runbook

1. Localiza el `.nix` donde está declarada la tool (`grep -rn "<tool>" --include="*.nix"`).
2. Crea `docs/runbooks/<nombre-del-nix-sin-extensión>/<herramienta>.md`.
3. Documenta: qué es, cómo se invoca en Nix, recetas comunes, flags útiles,
   dónde quedan los reportes/configs y dónde está declarada en el flake.
4. Añádela a la tabla del índice de arriba.
