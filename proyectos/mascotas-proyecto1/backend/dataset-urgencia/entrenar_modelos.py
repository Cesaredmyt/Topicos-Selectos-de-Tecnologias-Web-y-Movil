"""Entrena el bosque aleatorio y la red neuronal que acompañan al árbol de decisión.

El árbol se entrena con entrenar_arbol.py (modelo_urgencia.joblib). Este script guarda los otros
dos, con el mismo dataset y la misma división de entrenamiento y prueba, para que se puedan comparar.

Requiere: pip install pandas scikit-learn joblib

Uso:
    python entrenar_modelos.py
    python entrenar_modelos.py --datos casos_urgencia.csv
"""

import argparse

import joblib
import pandas as pd
from sklearn.compose import ColumnTransformer
from sklearn.ensemble import RandomForestClassifier
from sklearn.metrics import recall_score
from sklearn.model_selection import train_test_split
from sklearn.neural_network import MLPClassifier
from sklearn.pipeline import Pipeline
from sklearn.preprocessing import OneHotEncoder, StandardScaler

NUMERICAS = ["edad_meses", "horas_sintoma", "come_y_toma", "sangrado_convulsion", "vacunas_al_dia"]
CATEGORICAS = ["especie", "sintoma", "medicacion"]
OBJETIVO = "nivel_atencion"


def armar(clasificador, escalar):
    # La red necesita los números en una escala parecida; el bosque no.
    numericas = StandardScaler() if escalar else "passthrough"
    preparacion = ColumnTransformer([
        ("numericas", numericas, NUMERICAS),
        ("categoricas", OneHotEncoder(handle_unknown="ignore"), CATEGORICAS),
    ])
    return Pipeline([("preparacion", preparacion), ("clasificador", clasificador)])


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--datos", default="casos_urgencia.csv")
    args = parser.parse_args()

    datos = pd.read_csv(args.datos)
    x = datos[NUMERICAS + CATEGORICAS]
    y = datos[OBJETIVO]
    x_entreno, x_prueba, y_entreno, y_prueba = train_test_split(
        x, y, test_size=0.2, stratify=y, random_state=42
    )

    modelos = {
        "modelo_bosque.joblib": armar(
            RandomForestClassifier(n_estimators=200, min_samples_leaf=3, random_state=42), escalar=False
        ),
        "modelo_red.joblib": armar(
            MLPClassifier(hidden_layer_sizes=(32, 16), max_iter=500, random_state=42), escalar=True
        ),
    }

    for archivo, modelo in modelos.items():
        modelo.fit(x_entreno, y_entreno)
        prediccion = modelo.predict(x_prueba)
        exactitud = (prediccion == y_prueba).mean()
        recall = recall_score(y_prueba, prediccion, labels=["urgente"], average=None)[0]
        joblib.dump(modelo, archivo, compress=3)
        print(f"{archivo}: exactitud {exactitud:.1%}, recall de urgente {recall:.1%}")


if __name__ == "__main__":
    main()
