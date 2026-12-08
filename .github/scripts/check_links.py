"""Comprueba los enlaces internos de los archivos Markdown del repositorio.

Revisa que cada enlace relativo apunte a un archivo o carpeta que existe y, si
lleva ancla (#seccion), que el documento destino tenga ese encabezado (con el
mismo algoritmo de anclas que usa GitHub). Ignora los enlaces externos
(http, https, mailto) y los que están dentro de bloques de código.

Uso (desde la raíz del repo): uv run --no-project python .github/scripts/check_links.py
En GitHub Actions se ejecuta con python3 del runner.
Sale con código 1 si encuentra algún enlace roto.
"""

from __future__ import annotations

import re
import sys
from pathlib import Path
from urllib.parse import unquote

RAIZ = Path.cwd()
CARPETAS_IGNORADAS = {".git", ".venv", "node_modules"}

ENLACE = re.compile(r"(?<!!)\[[^\]]*\]\(([^)\s]+)(?:\s+\"[^\"]*\")?\)")
IMAGEN = re.compile(r"!\[[^\]]*\]\(([^)\s]+)(?:\s+\"[^\"]*\")?\)")
ENCABEZADO = re.compile(r"^(#{1,6})\s+(.+?)\s*#*\s*$")
CERCA = re.compile(r"^\s*(```|~~~)")
CODIGO_EN_LINEA = re.compile(r"`[^`]*`")


def lineas_sin_codigo(texto: str):
    """Devuelve (número de línea, texto) saltando los bloques de código."""
    en_bloque = False
    for n, linea in enumerate(texto.splitlines(), start=1):
        if CERCA.match(linea):
            en_bloque = not en_bloque
            continue
        if not en_bloque:
            yield n, linea


def slug_github(encabezado: str) -> str:
    texto = re.sub(r"!?\[([^\]]*)\]\([^)]*\)", r"\1", encabezado)  # [texto](url) → texto
    texto = texto.strip().lower()
    texto = "".join(c for c in texto if c.isalnum() or c in "-_ ")
    return texto.replace(" ", "-")


_cache_anclas: dict[Path, set[str]] = {}


def anclas(archivo: Path) -> set[str]:
    if archivo not in _cache_anclas:
        vistos: dict[str, int] = {}
        resultado: set[str] = set()
        for _, linea in lineas_sin_codigo(archivo.read_text(encoding="utf-8")):
            m = ENCABEZADO.match(linea)
            if not m:
                continue
            base = slug_github(m.group(2))
            n = vistos.get(base, 0)
            resultado.add(base if n == 0 else f"{base}-{n}")
            vistos[base] = n + 1
        _cache_anclas[archivo] = resultado
    return _cache_anclas[archivo]


def revisar(archivo: Path) -> list[str]:
    errores = []
    texto = archivo.read_text(encoding="utf-8")
    for n, linea in lineas_sin_codigo(texto):
        linea = CODIGO_EN_LINEA.sub("", linea)
        for patron in (ENLACE, IMAGEN):
            for destino in patron.findall(linea):
                if re.match(r"^[a-z][a-z0-9+.-]*:", destino, re.I):
                    continue  # http:, https:, mailto:, etc.
                ruta, _, ancla = destino.partition("#")
                objetivo = (archivo.parent / unquote(ruta)).resolve() if ruta else archivo
                donde = f"{archivo.relative_to(RAIZ).as_posix()}:{n}"
                if not objetivo.exists():
                    errores.append(f"{donde}: no existe '{ruta}'")
                    continue
                if ancla and objetivo.is_file() and objetivo.suffix == ".md":
                    if unquote(ancla).lower() not in anclas(objetivo):
                        errores.append(f"{donde}: no existe el ancla '#{ancla}' en '{ruta or archivo.name}'")
    return errores


def main() -> int:
    archivos = sorted(
        p for p in RAIZ.rglob("*.md") if not CARPETAS_IGNORADAS.intersection(p.relative_to(RAIZ).parts)
    )
    errores = [e for archivo in archivos for e in revisar(archivo)]
    for e in errores:
        print(f"::error::{e}")
    print(f"{len(archivos)} archivos Markdown revisados, {len(errores)} enlaces rotos.")
    return 1 if errores else 0


if __name__ == "__main__":
    sys.exit(main())
