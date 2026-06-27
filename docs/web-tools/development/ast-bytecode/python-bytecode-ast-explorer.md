---
name: Python Bytecode & AST Explorer
url: https://kuterdinel.com/python-bytecode-and-ast-explorer.html
domain: development
category: ast-bytecode
type: explorer
languages: [python]
price: free
signup: false
tags: [ast, bytecode, python, godbolt-style]
---

# Python Bytecode & AST Explorer

Explorador web estilo Godbolt para **Python**: pegas código a la izquierda y ves
su **AST** y su **bytecode (disassembly)** a la derecha, actualizándose en vivo.

## Para qué sirve

- Entender en qué se traduce tu código Python (cómo se parsea y compila).
- Aprender de forma visual los módulos `ast` y `dis` de la stdlib.
- Es el equivalente web de la TUI `dhv`, sin instalar nada.

## Cómo se usa

1. Abre la URL.
2. Escribe o pega Python en el editor.
3. Alterna entre la vista de AST y la de bytecode.

## Equivalente local (sin navegador)

Tienes Python 3.14, así que estos módulos built-in dan lo mismo sin instalar nada:

```bash
python3 -m ast archivo.py    # AST
python3 -m dis archivo.py    # bytecode
```

## Relacionadas

- [AST Explorer (astexplorer.net)](astexplorer.md) — AST multi-lenguaje.
- [ast-explorer.dev](ast-explorer-dev.md) — alternativa multi-parser.
