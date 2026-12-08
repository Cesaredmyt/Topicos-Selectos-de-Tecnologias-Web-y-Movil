"""Entrena el clasificador de intenciones del asistente del comprador.

Lee preguntas_comprador.csv (texto, intencion) y guarda modelo_asistente.joblib en esta carpeta.
Después hay que copiarlo a ../asistente/modelo/.

Requiere: pip install pandas scikit-learn joblib

Uso:
    python entrenar_asistente.py
"""

from pathlib import Path

import joblib
import pandas as pd
from sklearn.feature_extraction.text import TfidfVectorizer
from sklearn.linear_model import LogisticRegression
from sklearn.metrics import classification_report
from sklearn.model_selection import train_test_split
from sklearn.pipeline import Pipeline

CARPETA = Path(__file__).resolve().parent


def main():
    # 1. Cargar las frases y su intención.
    datos = pd.read_csv(CARPETA / "preguntas_comprador.csv")
    print(f"Frases: {len(datos)}")
    print(datos["intencion"].value_counts().to_string(), end="\n\n")

    # 2. Apartar el 25 % para evaluar con frases que el modelo nunca vio.
    x_entreno, x_prueba, y_entreno, y_prueba = train_test_split(
        datos["texto"], datos["intencion"], test_size=0.25, random_state=42, stratify=datos["intencion"]
    )

    # 3. TF-IDF convierte cada frase en números (palabras y pares de palabras);
    #    la regresión logística decide la intención. Van juntos en un solo objeto.
    modelo = Pipeline([
        ("tfidf", TfidfVectorizer(ngram_range=(1, 2), min_df=1)),
        ("clasificador", LogisticRegression(C=10, max_iter=2000)),
    ])
    modelo.fit(x_entreno, y_entreno)

    # 4. Evaluar.
    prediccion = modelo.predict(x_prueba)
    print(f"Exactitud con frases de prueba: {(prediccion == y_prueba).mean():.1%}\n")
    print(classification_report(y_prueba, prediccion, zero_division=0))

    # 5. Guardar el modelo.
    joblib.dump(modelo, CARPETA / "modelo_asistente.joblib")
    print("Modelo guardado en modelo_asistente.joblib")


if __name__ == "__main__":
    main()
