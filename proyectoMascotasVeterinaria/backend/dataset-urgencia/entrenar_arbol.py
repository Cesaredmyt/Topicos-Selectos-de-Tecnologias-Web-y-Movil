"""Entrena un árbol de decisión que recomienda el nivel de atención y lo guarda en un archivo.

Requiere: pip install pandas scikit-learn joblib

Uso:
    python entrenar_arbol.py
    python entrenar_arbol.py --profundidad 6 --salida modelo_urgencia.joblib
"""

import argparse

import joblib
import pandas as pd
from sklearn.compose import ColumnTransformer
from sklearn.metrics import classification_report, confusion_matrix
from sklearn.model_selection import train_test_split
from sklearn.pipeline import Pipeline
from sklearn.preprocessing import OneHotEncoder
from sklearn.tree import DecisionTreeClassifier

NUMERICAS = ["edad_meses", "horas_sintoma", "come_y_toma", "sangrado_convulsion", "vacunas_al_dia"]
CATEGORICAS = ["especie", "sintoma", "medicacion"]
OBJETIVO = "nivel_atencion"


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--datos", default="casos_urgencia.csv")
    parser.add_argument("--profundidad", type=int, default=8)
    parser.add_argument("--salida", default="modelo_urgencia.joblib")
    args = parser.parse_args()

    # 1. Cargar los datos y separar lo que el modelo ve (x) de lo que debe adivinar (y).
    datos = pd.read_csv(args.datos)
    x = datos[NUMERICAS + CATEGORICAS]
    y = datos[OBJETIVO]
    print(f"Casos: {len(datos)}")

    # 2. Apartar el 20 % para evaluar con casos que el modelo nunca vio.
    x_entreno, x_prueba, y_entreno, y_prueba = train_test_split(
        x, y, test_size=0.2, stratify=y, random_state=42
    )

    # 3. Las categorías se convierten en columnas de 0 y 1 (one-hot).
    preparacion = ColumnTransformer([
        ("numericas", "passthrough", NUMERICAS),
        ("categoricas", OneHotEncoder(handle_unknown="ignore"), CATEGORICAS),
    ])

    # 4. Preparación y árbol en un solo objeto: al usarlo basta con dar los datos como vienen.
    modelo = Pipeline([
        ("preparacion", preparacion),
        ("arbol", DecisionTreeClassifier(
            max_depth=args.profundidad, min_samples_leaf=5, random_state=42
        )),
    ])

    # 5. Entrenar y evaluar.
    modelo.fit(x_entreno, y_entreno)
    prediccion = modelo.predict(x_prueba)
    print(f"Exactitud con datos de prueba: {(prediccion == y_prueba).mean():.1%}\n")
    print(classification_report(y_prueba, prediccion, digits=3))

    etiquetas = ["leve", "normal", "prioritaria", "urgente"]
    print("Matriz de confusión (filas: real, columnas: predicción):")
    print(pd.DataFrame(
        confusion_matrix(y_prueba, prediccion, labels=etiquetas),
        index=etiquetas, columns=etiquetas,
    ), end="\n\n")

    # 6. Guardar el modelo entrenado.
    joblib.dump(modelo, args.salida)
    print(f"Modelo guardado en {args.salida}")


if __name__ == "__main__":
    main()
