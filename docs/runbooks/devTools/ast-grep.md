# Runbook — ast-grep

**Qué es:** herramienta para **buscar, lintear y reescribir código por su AST**
(árbol de sintaxis), no por texto plano. En vez de regex, escribes *patrones de
código* con metavariables (`$A`, `$$$ARGS`) y ast-grep los matchea entendiendo
la estructura del lenguaje (tree-sitter). Ideal para refactors masivos y
codemods seguros.

**Versión instalada:** `ast-grep 0.37.0`
**Declarado en:** `darwinModules/development/devTools.nix:20` (`ast-grep`)

---

## Cómo se invoca (importante)

En muchos sistemas ast-grep ofrece el alias corto `sg`. **En esta instalación de
Nix `sg` NO existe** (colisiona con el `sg` de Unix para cambiar de grupo). Usa
siempre el comando completo:

```bash
ast-grep --version        # ✅ comando real
sg -p '...'               # ❌ no disponible aquí
```

```
/run/current-system/sw/bin/ast-grep
```

Si quieres tu propio alias, ponlo tú en tu shell (no viene de fábrica):

```bash
# en home-manager: programs.zsh.shellAliases.sg = "ast-grep";
```

---

## Conceptos en 30 segundos

- **Patrón**: un trozo de código de ejemplo. `console.log($A)` matchea cualquier
  `console.log(...)` con un argumento.
- **Metavariables**:
  - `$A`, `$NAME` → matchea **un** nodo y lo captura (reutilizable en el rewrite).
  - `$$$ARGS` → matchea **cero o más** nodos (listas de argumentos, statements…).
  - `$_` → comodín que matchea pero **no** captura.
- **Lenguaje**: ast-grep necesita saber el lenguaje. Lo deduce por la extensión
  del archivo; con `--stdin` o patrones ambiguos, pásalo con `-l/--lang`.
- **Dos modos de trabajo**:
  - `ast-grep run` → búsqueda/refactor puntual desde la línea de comandos.
  - `ast-grep scan` → linting por reglas YAML (proyecto con `sgconfig.yml`).

---

## `run` — búsqueda y refactor puntual

`run` es el comando por defecto, así que puedes omitirlo (`ast-grep -p ...`).

### Buscar

```bash
# Buscar en el directorio actual (recursivo, respeta .gitignore)
ast-grep -p 'console.log($A)' -l ts

# En rutas concretas
ast-grep -p 'console.log($A)' -l ts src/ lib/

# Con contexto alrededor del match
ast-grep -p 'TODO' -l ts -C 2
```

### Reescribir (codemod)

```bash
# Vista previa del cambio (NO toca archivos todavía)
ast-grep -p 'console.log($A)' -r 'logger.debug($A)' -l ts

# Aplicar a TODO sin confirmar
ast-grep -p 'console.log($A)' -r 'logger.debug($A)' -l ts -U

# Sesión interactiva: confirmas match por match
ast-grep -p 'console.log($A)' -r 'logger.debug($A)' -l ts -i
```

> **Flujo seguro recomendado:** primero corre sin `-r` para ver qué matchea,
> luego con `-r` (preview), y solo entonces `-i` (interactivo) o `-U` (aplicar
> todo). Ten el árbol limpio en git para poder revertir.

### Ejemplos de patrones útiles

```bash
# Capturar varios argumentos con $$$
ast-grep -p 'foo($$$ARGS)' -r 'bar($$$ARGS)' -l js

# Reordenar / envolver
ast-grep -p 'arr.map($A).filter($B)' -l ts        # encadenados
ast-grep -p 'if ($C) { $$$BODY }' -l ts           # bloques

# Python: print -> logging
ast-grep -p 'print($A)' -r 'logging.info($A)' -l py
```

### Salida estructurada (para scripts / CI)

```bash
ast-grep -p 'console.log($A)' -l ts --json=compact   # una línea, parseable
ast-grep -p 'console.log($A)' -l ts --json=stream    # un objeto JSON por línea
```

### Entender por qué un patrón (no) matchea

```bash
# Imprime el AST/CST de tu patrón — clave para depurar patrones que no pegan
ast-grep -p 'console.log($A)' -l ts --debug-query=ast
ast-grep -p 'console.log($A)' -l ts --debug-query=cst
```

### Búsqueda desde STDIN

```bash
cat archivo.ts | ast-grep -p 'console.log($A)' -l ts --stdin
```

---

## `scan` — linting por reglas (proyecto)

Para reglas reutilizables (codebase grande, CI), ast-grep usa YAML.

### Arrancar un proyecto

```bash
ast-grep new            # crea sgconfig.yml + carpetas rules/ y rule-tests/
ast-grep new rule       # crea una regla nueva interactivamente
ast-grep scan           # corre todas las reglas del proyecto
```

### Regla suelta sin proyecto

```bash
# Desde un archivo YAML
ast-grep scan -r mi-regla.yml

# Inline, sin crear archivo (ideal para probar)
ast-grep scan --inline-rules '
id: no-console-log
language: ts
rule:
  pattern: console.log($A)
message: No dejes console.log en producción
severity: warning
'
```

### Filtrar y ajustar severidad

```bash
ast-grep scan --filter 'no-console.*'      # solo reglas cuyo id matchea el regex
ast-grep scan --error=no-console-log       # subir esa regla a error (útil en CI)
ast-grep scan --report-style short         # salida compacta
ast-grep scan --format github              # anotaciones para GitHub Actions
```

### Probar reglas

```bash
ast-grep test           # corre los casos de rule-tests/
```

---

## Flags de referencia rápida (`run`)

| Flag | Significado |
|------|-------------|
| `-p, --pattern` | patrón de código a buscar |
| `-r, --rewrite` | string de reemplazo (codemod) |
| `-l, --lang` | lenguaje del patrón (ts, js, py, go, rust, …) |
| `-U, --update-all` | aplicar todos los rewrites sin confirmar |
| `-i, --interactive` | sesión interactiva (confirmar/editar match a match) |
| `--json[=pretty\|stream\|compact]` | salida JSON estructurada |
| `-A/-B/-C <N>` | líneas después / antes / alrededor del match |
| `--debug-query[=pattern\|ast\|cst\|sexp]` | inspeccionar cómo se parsea el patrón |
| `--selector <KIND>` | acotar el patrón a un tipo de nodo concreto |
| `--strictness <cst\|smart\|ast\|relaxed\|signature>` | rigor del match |
| `--globs <GLOB>` | incluir/excluir rutas (`!` para excluir) |
| `--no-ignore <hidden\|dot\|vcs\|…>` | no respetar .gitignore/ocultos |
| `--stdin` | leer código desde STDIN |
| `-j, --threads <N>` | número de hilos |

`scan`: `-r/--rule`, `--inline-rules`, `--filter <regex>`, `--error/--warning/--info`,
`--report-style <rich\|medium\|short>`, `--format github`.

Ayuda completa: `ast-grep --help`, `ast-grep run --help`, `ast-grep scan --help`.

---

## Lenguajes

Soporta los principales (ts, tsx, js, jsx, py, go, rust, java, c, cpp, c#, ruby,
php, html, css, yaml, json, bash…). Lista completa y nombres exactos:
<https://ast-grep.github.io/reference/languages.html>

---

## Solución de problemas

| Síntoma | Causa / arreglo |
|---------|-----------------|
| `sg: command not found` | El alias corto no existe en Nix. Usa `ast-grep`. |
| El patrón no matchea nada | Falta `-l/--lang`, o el patrón no es código válido del lenguaje. Depura con `--debug-query=ast`. |
| No encuentra archivos esperados | Están en `.gitignore`/ocultos. Usa `--no-ignore hidden` o `--globs`. |
| El rewrite no se aplica | Sin `-i` ni `-U` solo muestra preview. Añade `-U` (todo) o `-i` (interactivo). |
| Quiero reglas persistentes en vez de one-liners | Pasa a `ast-grep scan` con `sgconfig.yml` (`ast-grep new`). |

---

## Relación con el flake

- Se instala en `darwinModules/development/devTools.nix` dentro de
  `environment.systemPackages` (paquete `ast-grep` de nixpkgs).
- Se actualiza con el resto de nixpkgs: `nix flake update` + `darwin-rebuild switch`.
- No requiere configuración global; `sgconfig.yml` y reglas YAML viven en cada
  proyecto donde uses `ast-grep scan`, no en este flake.

## Más

- Playground interactivo para afinar patrones: <https://ast-grep.github.io/playground.html>
- Guía de reglas YAML: <https://ast-grep.github.io/guide/rule-config.html>
