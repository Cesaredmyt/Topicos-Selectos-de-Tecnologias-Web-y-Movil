"""Compara varios algoritmos con el mismo dataset y los mismos datos de prueba.

Sirve para decidir con números qué algoritmo se queda en el servicio recomendar.
Se mira la exactitud general y también el recall de «urgente», porque lo peor que puede
hacer el sistema es dejar pasar un caso urgente.

Uso:
    python comparar_algoritmos.py
"""

import argparse
import time

import pandas as pd
from sklearn.compose import ColumnTransformer
from sklearn.ensemble import GradientBoostingClassifier, RandomForestClassifier
from sklearn.linear_model import LogisticRegression
from sklearn.metrics import recall_score
from sklearn.model_selection import cross_val_score, train_test_split
from sklearn.neural_network import MLPClassifier
from sklearn.pipeline import Pipeline
from sklearn.preprocessing import OneHotEncoder, StandardScaler
from sklearn.tree import DecisionTreeClassifier

NUMERICAS = ["edad_meses", "horas_sintoma", "come_y_toma", "sangrado_convulsion", "vacunas_al_dia"]
CATEGORICAS = ["especie", "sintoma", "medicacion"]
OBJETIVO = "nivel_atencion"


def preparacion(escalar=False):
    numericas = StandardScaler() if escalar else "passthrough"
    return ColumnTransformer([
        ("numericas", numericas, NUMERICAS),
        ("categoricas", OneHotEncoder(handle_unknown="ignore"), CATEGORICAS),
    ])


ALGORITMOS = {
    "Árbol de decisión (prof. 8)": (DecisionTreeClassifier(max_depth=8, min_samples_leaf=5, random_state=42), False),
    "Regresión logística": (LogisticRegression(max_iter=2000), True),
    "Random Forest": (RandomForestClassifier(n_estimators=200, min_samples_leaf=3, random_state=42), False),
    "Gradient Boosting": (GradientBoostingClassifier(random_state=42), False),
    "Red neuronal (MLP)": (MLPClassifier(hidden_layer_sizes=(32, 16), max_iter=500, random_state=42), True),
}


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--datos", default="casos_urgencia.csv")
    args = parser.parse_args()

    datos = pd.read_csv(args.datos)
    x = datos[NUMERICAS + CATEGORICAS]
    y = datos[OBJETIVO]

    print("Reparto de clases en el dataset:")
    print((y.value_counts(normalize=True).reindex(["leve", "normal", "prioritaria", "urgente"]) * 100).round(1).to_string())
    print()

    x_entreno, x_prueba, y_entreno, y_prueba = train_test_split(
        x, y, test_size=0.2, stratify=y, random_state=42
    )

    filas = []
    for nombre, (clasificador, escalar) in ALGORITMOS.items():
        modelo = Pipeline([("preparacion", preparacion(escalar)), ("clasificador", clasificador)])
        inicio = time.perf_counter()
        modelo.fit(x_entreno, y_entreno)
        segundos = time.perf_counter() - inicio
        prediccion = modelo.predict(x_prueba)
        validacion = cross_val_score(modelo, x, y, cv=5)
        filas.append({
            "algoritmo": nombre,
            "exactitud": round((prediccion == y_prueba).mean(), 3),
            "validacion_cruzada": f"{validacion.mean():.3f} ± {validacion.std():.3f}",
            "recall_urgente": round(recall_score(y_prueba, prediccion, labels=["urgente"], average=None)[0], 3),
            "segundos_entrenando": round(segundos, 2),
        })

    print(pd.DataFrame(filas).to_string(index=False))


if __name__ == "__main__":
    main()
