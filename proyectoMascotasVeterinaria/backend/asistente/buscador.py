"""Recuperación: parte los documentos en trozos, los indexa y busca el más parecido a una pregunta."""

from pathlib import Path

import joblib
from sklearn.feature_extraction.text import TfidfVectorizer
from sklearn.metrics.pairwise import cosine_similarity

CARPETA = Path(__file__).resolve().parent
CARPETA_CORPUS = CARPETA / "corpus"
RUTA_INDICE = CARPETA / "indice" / "indice.joblib"

# Parecido mínimo (de 0 a 1) para contestar con un trozo. Por debajo se dice que no se encontró.
# Se ajustó probando: las preguntas con respuesta salen de 0.36 para arriba y las que no la tienen
# (precios de consulta, orden en recepción) salen de 0.23 para abajo.
PARECIDO_MINIMO = 0.28

# Palabras que están en casi todas las preguntas y no ayudan a distinguir documentos.
PALABRAS_VACIAS = {
    "a", "al", "como", "con", "cual", "cuando", "de", "del", "el", "en", "es", "esta", "hay", "la", "las", "le", "lo",
    "los", "mi", "mis", "para", "por", "puedo", "que", "se", "si", "su", "tu", "un", "una", "y", "o", "debo", "hago",
    "tengo", "tiene", "mascota", "perro", "gato",
}


def leer_documento(ruta):
    """Devuelve (datos del encabezado, [(título, texto), ...]). Cada título «##» es un trozo."""
    encabezado, trozos = {}, []
    for linea in ruta.read_text(encoding="utf-8").splitlines():
        if linea.startswith("## "):
            trozos.append([linea[3:].strip(), ""])
        elif trozos:
            trozos[-1][1] = f"{trozos[-1][1]} {linea.strip()}".strip()
        elif ":" in linea:
            clave, valor = linea.split(":", 1)
            encabezado[clave.strip().lower()] = valor.strip()
    return encabezado, trozos


def leer_corpus():
    """Los trozos que pueden entrar al índice: solo los documentos para el comprador."""
    trozos = []
    for ruta in sorted(CARPETA_CORPUS.glob("*.md")):
        encabezado, secciones = leer_documento(ruta)
        if encabezado.get("audiencia") != "comprador":
            continue
        for titulo, texto in secciones:
            trozos.append({
                "documento": ruta.name,
                "titulo": titulo,
                "texto": texto,
                "actualizado": encabezado.get("actualizado", ""),
            })
    return trozos


def _normalizar(texto):
    sin_acentos = texto.lower().translate(str.maketrans("áéíóúüñ¿?¡!.,;:", "aeiouun        "))
    return " ".join(p for p in sin_acentos.split() if p not in PALABRAS_VACIAS)


def construir_indice():
    """TF-IDF por grupos de letras, para que «vacuna», «vacunan» y «vacunación» se parezcan."""
    trozos = leer_corpus()
    # El título se repite para que pese más que el resto del texto.
    textos = [_normalizar(f"{t['titulo']} {t['titulo']} {t['texto']}") for t in trozos]
    vectorizador = TfidfVectorizer(analyzer="char_wb", ngram_range=(3, 5), sublinear_tf=True)
    return {"trozos": trozos, "vectorizador": vectorizador, "matriz": vectorizador.fit_transform(textos)}


def cargar_indice():
    return joblib.load(RUTA_INDICE) if RUTA_INDICE.exists() else construir_indice()


def buscar(indice, pregunta):
    """Devuelve el trozo más parecido (con su «parecido») o None si ninguno alcanza el mínimo."""
    limpia = _normalizar(pregunta)
    if not limpia:
        return None
    parecidos = cosine_similarity(indice["vectorizador"].transform([limpia]), indice["matriz"])[0]
    mejor = parecidos.argmax()
    if parecidos[mejor] < PARECIDO_MINIMO:
        return None
    return {**indice["trozos"][mejor], "parecido": round(float(parecidos[mejor]), 3)}
