"""Genera un dataset sintético de casos de mascotas con el nivel de atención recomendado.

Cada fila es un caso. La etiqueta (nivel_atencion) se calcula con un puntaje de gravedad
que imita el criterio de un veterinario, y después se agrega ruido para que no sea una
tabla de reglas perfecta.

Uso:
    python generar_dataset.py
    python generar_dataset.py --filas 20000 --semilla 7 --salida casos_urgencia.csv
"""

import argparse
import csv
import random

NIVELES = ("leve", "normal", "prioritaria", "urgente")

ESPECIES = (("perro", 0.50), ("gato", 0.40), ("otro", 0.10))
SINTOMAS = (
    ("picazon", 0.14), ("tos", 0.10), ("cojera", 0.12), ("diarrea", 0.14), ("vomito", 0.16),
    ("no_come", 0.12), ("herida", 0.08), ("letargo", 0.09), ("dificultad_respirar", 0.05),
)
MEDICACIONES = (("sin_medicacion", 0.60), ("con_medicacion", 0.25), ("ya_se_trato", 0.15))

# Puntos de gravedad por síntoma.
PUNTOS_SINTOMA = {
    "picazon": 0, "tos": 1, "cojera": 1, "diarrea": 1.5, "vomito": 2,
    "no_come": 2, "herida": 2, "letargo": 3, "dificultad_respirar": 5,
}

COLUMNAS = [
    "id_caso", "especie", "edad_meses", "sintoma", "horas_sintoma", "come_y_toma",
    "sangrado_convulsion", "vacunas_al_dia", "medicacion", "nivel_atencion",
]


def elegir(rng, opciones):
    valores, pesos = zip(*opciones)
    return rng.choices(valores, weights=pesos, k=1)[0]


def generar_caso(rng):
    edad = round(min(max(rng.lognormvariate(3.4, 0.9), 1), 220))
    sintoma = elegir(rng, SINTOMAS)
    horas = round(min(max(rng.lognormvariate(2.8, 1.0), 1), 240))
    return {
        "especie": elegir(rng, ESPECIES),
        "edad_meses": edad,
        "sintoma": sintoma,
        "horas_sintoma": horas,
        "come_y_toma": int(rng.random() < 0.75),
        "sangrado_convulsion": int(rng.random() < 0.04),
        "vacunas_al_dia": int(rng.random() < 0.65),
        "medicacion": elegir(rng, MEDICACIONES),
    }


def puntaje(c, rng):
    """Gravedad estimada. Mayor es más grave."""
    total = PUNTOS_SINTOMA[c["sintoma"]]
    if c["horas_sintoma"] > 24:
        total += 1
    if c["horas_sintoma"] > 72:
        total += 1
    if c["sintoma"] in ("vomito", "diarrea") and c["horas_sintoma"] > 12:
        total += 1
    if c["edad_meses"] < 4 or c["edad_meses"] > 120:
        total += 1
    if not c["come_y_toma"]:
        total += 1.5
    if not c["vacunas_al_dia"]:
        total += 1 if c["edad_meses"] < 12 else 0.5
    if c["medicacion"] == "ya_se_trato":
        total -= 1
    elif c["medicacion"] == "con_medicacion":
        total += 0.5
    if c["sangrado_convulsion"]:
        total += 6
    # Lo que depende de la especie (las mismas situaciones que las reglas de recomendar/reglas.py).
    sin_comer = c["sintoma"] == "no_come" or not c["come_y_toma"]
    if c["especie"] == "gato" and sin_comer and c["horas_sintoma"] >= 24:
        total += 1.5
    if (c["especie"] == "perro" and c["edad_meses"] <= 6 and not c["vacunas_al_dia"]
            and c["sintoma"] in ("vomito", "diarrea", "letargo", "no_come")):
        total += 3
    # Ruido: dos veterinarios con el mismo caso no siempre deciden igual.
    return total + rng.gauss(0, 0.5)


def nivel_de(valor):
    if valor < 1.5:
        return "leve"
    if valor < 3.5:
        return "normal"
    if valor < 5.5:
        return "prioritaria"
    return "urgente"


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--filas", type=int, default=10000)
    parser.add_argument("--semilla", type=int, default=42)
    parser.add_argument("--ruido", type=float, default=0.03,
                        help="proporción de etiquetas cambiadas por un nivel vecino (0.03 = 3%%)")
    parser.add_argument("--salida", default="casos_urgencia.csv")
    args = parser.parse_args()

    rng = random.Random(args.semilla)
    conteo = {n: 0 for n in NIVELES}

    with open(args.salida, "w", newline="", encoding="utf-8") as archivo:
        escritor = csv.DictWriter(archivo, fieldnames=COLUMNAS)
        escritor.writeheader()
        for i in range(1, args.filas + 1):
            caso = generar_caso(rng)
            posicion = NIVELES.index(nivel_de(puntaje(caso, rng)))
            if rng.random() < args.ruido:
                posicion = min(max(posicion + rng.choice((-1, 1)), 0), len(NIVELES) - 1)
            nivel = NIVELES[posicion]
            conteo[nivel] += 1
            escritor.writerow({"id_caso": f"CAS-{i:06d}", **caso, "nivel_atencion": nivel})

    print(f"Se escribieron {args.filas} filas en {args.salida}")
    for nivel, n in conteo.items():
        print(f"  {nivel:<12} {n:>6}  ({n / args.filas:.1%})")


if __name__ == "__main__":
    main()
