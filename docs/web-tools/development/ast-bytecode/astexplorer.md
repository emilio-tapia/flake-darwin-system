---
name: AST Explorer
url: https://astexplorer.net/
domain: development
category: ast-bytecode
type: explorer
languages: [multi]
price: free
signup: false
tags: [ast, javascript, typescript, python, css, multi-parser]
---

# AST Explorer (astexplorer.net)

Explorador de AST **multi-lenguaje** con selector de parser. Soporta JS/TS,
Python, CSS, HTML, JSON, Markdown, GraphQL, Rust, Go y más; cada lenguaje con
varios parsers seleccionables.

## Para qué sirve

- Inspeccionar el AST de casi cualquier lenguaje.
- Elegir el parser concreto (p. ej. para JS: acorn, babel, espree, …).
- Base para escribir reglas de ESLint, codemods y transformaciones AST.

## Cómo se usa

1. Abre la URL.
2. Elige lenguaje y parser en la barra superior.
3. Pega el código; el AST aparece a la derecha. Al hacer clic en un nodo, se
   resalta el fragmento de código correspondiente.

## Relacionadas

- [Python Bytecode & AST Explorer](python-bytecode-ast-explorer.md) — además da bytecode (solo Python).
- [ast-explorer.dev](ast-explorer-dev.md) — alternativa.
