# Catálogo de herramientas web

Herramientas **online** (sin instalar nada, solo navegador). A diferencia de
[`docs/runbooks/`](../runbooks/) —que documenta herramientas **instaladas** por
este flake— aquí solo hay fichas de servicios web.

> ℹ️ Esto es **documentación/datos en git**, no algo gestionado por Nix. Lo único
> "Nix" posible es el atajo opcional `webtool` (ver al final).

---

## Taxonomía

Ruta de cada herramienta:

```
web-tools/<dominio>/<categoría>[/<subcategoría>]/<herramienta>.md
```

- **Dominio** (nivel 1): área grande — `development/`, `design/`, `ux/`, …
- **Categoría** (nivel 2): tema concreto — `ast-bytecode/`, `regex/`, `color/`, …
- **Subcategoría** (nivel 3, *opcional*): solo si una categoría supera ~8–10 tools.
- Cada carpeta tiene un `README.md` = índice (tabla) de lo que contiene.
- Cada herramienta = un `.md` con frontmatter + descripción.

### Lo que NO va en la ruta: facetas → tags

**Lenguaje, tipo y precio NO son carpetas; van como tags en el frontmatter.**
Motivo: una tool multi-lenguaje (p. ej. `astexplorer.net`) no cabe en una sola
carpeta `python/`. El lenguaje es un *filtro*, no una *ubicación*.

> ❌ `development/ast-bytecode/explorers/python/...`
> ✅ `development/ast-bytecode/astexplorer.md` con `languages: [multi]`, `type: explorer`

Si algún día una faceta domina una categoría enorme, se "promueve" a subcarpeta.
Hasta entonces, tags.

### Frontmatter de cada herramienta

```yaml
---
name: Python Bytecode & AST Explorer
url: https://kuterdinel.com/python-bytecode-and-ast-explorer.html
domain: development
category: ast-bytecode
type: explorer            # explorer | playground | linter | generator | converter | reference
languages: [python]       # [multi] si es multi-lenguaje; [] si no aplica
price: free               # free | freemium | paid
signup: false
tags: [ast, bytecode]
---
```

El campo `url:` es lo que hace posible el atajo `webtool` de abajo.

---

## Dominios

| Dominio | Qué incluye | Índice |
|---------|-------------|--------|
| development | AST/bytecode, regex, APIs, formatos, conversores… | [development/](development/README.md) |
| science | Química (tabla periódica, calculadoras), física, mates… | [science/](science/README.md) |
| design | Iconos, *(pendiente: color, tipografía, gradientes…)* | [design/](design/README.md) |
| ux | *(pendiente)* research, accesibilidad, copy… | — |

*(Añade dominios nuevos como subcarpeta con su `README.md`.)*

---

## Convenciones de nombres

- Carpetas y archivos en `kebab-case`, en inglés, cortos.
- El nombre del archivo ≈ el dominio del servicio (`astexplorer.md`, no `ast-explorer-net-website.md`).
- Un archivo por herramienta.

## Cómo añadir una herramienta

1. Identifica **dominio + categoría**. Si la categoría no existe, créala con su `README.md`.
2. Crea `<herramienta>.md` con el frontmatter de arriba.
3. Añade una fila a la tabla del `README.md` de esa categoría.

---

## Atajo `webtool` (fzf) — guía de uso

`webtool` es una función zsh **ya activa en ambos hosts** (gestionada en
home-manager → `programs.zsh.initContent`) que lista todas las herramientas de
este catálogo y abre la que elijas en el navegador. Así no memorizas URLs.

### Uso

1. En una terminal **nueva** (o tras `exec zsh`), escribe y pulsa Enter:
   ```bash
   webtool
   ```
2. Aparece un selector fzf con los **nombres** de las herramientas (campo `name`
   del frontmatter). Teclea para filtrar (búsqueda difusa):
   - `ast` → los exploradores AST/bytecode
   - `zper` o `quim` → Zperiod
3. **Enter** sobre la resaltada → abre su `url:` en el navegador por defecto.
4. **Esc** / **Ctrl-C** → salir sin abrir nada.

### Teclas dentro de fzf

| Tecla | Acción |
|-------|--------|
| escribir | filtra (fuzzy) |
| `'palabra` | fuerza match **exacto** de "palabra" |
| ↑ / ↓ · Ctrl-J / Ctrl-K | mover la selección |
| Enter | abrir la herramienta seleccionada |
| Esc · Ctrl-C · Ctrl-G | cancelar |

### Detalles útiles

- **Qué lista:** todo `.md` bajo `docs/web-tools/` que tenga `url:` en el
  frontmatter. Los `README.md` de índice no tienen `url:`, así que se ignoran solos.
- **Añadir una herramienta al selector:** crea su ficha con `name:` y `url:` (ver
  [frontmatter](#frontmatter-de-cada-herramienta)). Aparece al instante, sin
  reconstruir nada (lee los `.md` en vivo).
- **Otro catálogo:** exporta `WEBTOOLS_DIR=/ruta` antes de llamar a `webtool`
  (por defecto `~/.config/nix-darwin/docs/web-tools`).
- **Forzar Chrome** en vez del navegador por defecto: en la definición cambia
  `open "$url"` por `open -a "Google Chrome" "$url"`.

### Definición (referencia)

Vive en `home_manager/emilio_m4Pro.nix` y `home_manager/admin_macbookPro.nix`
(`programs.zsh.initContent`):

```bash
webtool() {
  local dir="${WEBTOOLS_DIR:-$HOME/.config/nix-darwin/docs/web-tools}"
  local line url
  line=$(
    for f in "$dir"/**/*.md(.N); do
      name=$(grep -m1 '^name:' "$f" | sed 's/^name:[[:space:]]*//')
      u=$(grep -m1 '^url:'  "$f" | sed 's/^url:[[:space:]]*//')
      [[ -n "$u" ]] && printf '%s\t%s\n' "$name" "$u"
    done | fzf --with-nth=1 --delimiter='\t' --prompt='web-tool> '
  )
  url=${line##*$'\t'}
  [[ -n "$url" ]] && open "$url"   # open -a "Google Chrome" "$url" para forzar Chrome
}
```
