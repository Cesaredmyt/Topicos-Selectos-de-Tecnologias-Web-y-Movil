"""Construye el índice del corpus. Se corre cada vez que cambia un documento: python indexar.py

Guarda indice/indice.joblib (el que usa el servicio) e indice/indice.md (para leerlo uno).
"""

import joblib

from buscador import RUTA_INDICE, construir_indice


def main():
    indice = construir_indice()
    RUTA_INDICE.parent.mkdir(exist_ok=True)
    joblib.dump(indice, RUTA_INDICE)

    filas = ["# Índice del corpus", "", "| # | Documento | Trozo |", "| --- | --- | --- |"]
    filas += [f"| {n} | `{t['documento']}` | {t['titulo']} |" for n, t in enumerate(indice["trozos"], 1)]
    (RUTA_INDICE.parent / "indice.md").write_text("\n".join(filas) + "\n", encoding="utf-8")
    print(f"Índice con {len(indice['trozos'])} trozos en {RUTA_INDICE}")


if __name__ == "__main__":
    main()
