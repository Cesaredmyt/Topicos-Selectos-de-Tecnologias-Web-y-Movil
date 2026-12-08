"""Decide qué quiere la persona (modelo de intenciones) y arma la respuesta con datos o documentos."""

import re
from functools import lru_cache
from pathlib import Path

import joblib

from buscador import buscar

RUTA_MODELO = Path(__file__).resolve().parent / "modelo" / "modelo_asistente.joblib"

# Si el modelo no está al menos así de seguro, se toma como "no sé".
UMBRAL_CONFIANZA = 0.35
# Si el modelo dice "no sé" pero un documento se parece bastante, se contesta con el documento.
PARECIDO_PARA_RESCATAR = 0.41

PATRON_FOLIO = re.compile(r"\bMAS-[A-Z0-9]{4}\b", re.IGNORECASE)

# «¿Por qué me salió prioritaria?» habla de una solicitud ya hecha: se contesta con su folio.
PATRON_POR_QUE = re.compile(r"por\s*qu[eé].*(sali[oó]|qued[oó])", re.IGNORECASE)

PALABRAS_SOBRANTES = {
    "tienen", "quiero", "comprar", "busco", "para", "necesito", "venden", "ofrecen", "cuanto",
    "cuesta", "precio", "producto", "productos", "hay", "algo", "mostrar", "muestrame", "como",
    "donde", "encuentro", "interesa", "ver", "mis", "las", "los", "una", "que", "con", "por",
}

RESPUESTA_SALUDO = (
    "Hola. Puedo consultar una solicitud con su folio, buscar productos del catálogo y "
    "contestar dudas de la clínica: horarios, citas, cuidados y vacunas."
)
RESPUESTA_URGENCIA = (
    "No puedo decir qué tan urgente es: eso lo calcula el recomendador con los datos de tu mascota. "
    "Entra a la sección Atención y llena el formulario."
)
RESPUESTA_SIN_DOCUMENTO = "No encontré eso en los documentos de la clínica. Llama para confirmarlo."
RESPUESTA_FUERA_DE_DOMINIO = (
    "No tengo información sobre eso. Puedo ayudar con solicitudes (folio), productos del "
    "catálogo y dudas de la clínica."
)


@lru_cache(maxsize=1)
def obtener_modelo():
    return joblib.load(RUTA_MODELO)


def clasificar(texto):
    """Devuelve (intencion, confianza). Con poca confianza la intención es no_se."""
    modelo = obtener_modelo()
    probabilidades = modelo.predict_proba([texto])[0]
    mejor = probabilidades.argmax()
    confianza = float(probabilidades[mejor])
    intencion = str(modelo.classes_[mejor]) if confianza >= UMBRAL_CONFIANZA else "no_se"
    return intencion, confianza


def palabras_de_busqueda(texto):
    palabras = re.findall(r"\w+", texto.lower())
    # Se quita la "s" final para que "juguetes" encuentre "juguete".
    return [p.rstrip("s") for p in palabras if len(p) > 2 and p not in PALABRAS_SOBRANTES]


def _por_folio(folio, consultas):
    estado, pedido = consultas.solicitud(folio)
    if estado is None:
        return {"folio": folio, "respuesta": "No pude consultar tu solicitud ahora. Intenta en un rato."}
    if estado == 404:
        return {"folio": folio, "respuesta": f"No encontré la solicitud {folio}. Revisa que esté bien escrito."}
    if estado != 200:
        return {"folio": folio, "respuesta": "El servicio de solicitudes respondió con un error."}
    if pedido["plan_b"]:
        respuesta = (
            f"La solicitud {folio} quedó en nivel {pedido['nivel']}, pero sin evaluar: el recomendador "
            "no estaba disponible y se asignó ese nivel por precaución."
        )
    elif pedido["corregido_por_reglas"]:
        respuesta = f"La solicitud {folio} quedó en nivel {pedido['nivel']}. Motivo: {pedido['motivo']}."
    else:
        respuesta = (
            f"La solicitud {folio} quedó en nivel {pedido['nivel']}. Lo decidió el modelo "
            f"({pedido['motivo']}) y las reglas de seguridad no lo cambiaron."
        )
    return {"folio": folio, "pedido": pedido, "respuesta": respuesta}


def _por_productos(texto, consultas):
    estado, datos = consultas.productos()
    if estado != 200:
        return {"productos": [], "respuesta": "No pude revisar el catálogo ahora. Intenta en un rato."}
    palabras = palabras_de_busqueda(texto)
    puntuados = []
    for producto in datos["productos"]:
        descripcion = f"{producto['nombre']} {producto['categoria']} {producto['especie']}".lower()
        puntos = sum(1 for palabra in palabras if palabra in descripcion)
        if puntos:
            puntuados.append((puntos, producto))
    if not puntuados:
        return {"productos": [], "respuesta": "No encontré productos con eso. Prueba con alimento, arena, antipulgas, juguete o kit."}
    # Solo los que mejor coinciden: así "arena para gato" no trae todo lo de gato.
    mejor = max(puntos for puntos, _ in puntuados)
    elegidos = [p for puntos, p in puntuados if puntos == mejor][:5]
    lista = "; ".join(
        f"{p['nombre']} (${p['precio']:.2f}{'' if p['existencias'] else ', agotado'})" for p in elegidos
    )
    return {"productos": elegidos, "respuesta": f"Esto encontré: {lista}."}


SEPARADOR = chr(10) * 2  # un renglón en blanco entre trozos


def _fuentes(trozos):
    return [{"documento": t["documento"], "titulo": t["titulo"], "parecido": t["parecido"]} for t in trozos]


def _texto(trozos):
    return SEPARADOR.join(t["texto"] for t in trozos)


def _por_documentos(trozos):
    if not trozos:
        return {"respuesta": RESPUESTA_SIN_DOCUMENTO}
    return {"respuesta": _texto(trozos), "fuentes": _fuentes(trozos)}


def responder(texto, consultas, indice):
    texto = texto.strip()
    salida = {"intencion": "no_se", "confianza": 0.0, "fuentes": []}
    if not texto:
        salida["respuesta"] = "Escribe una pregunta."
        return {**salida, "servicios": consultas.usados}

    folio = PATRON_FOLIO.search(texto)
    intencion, confianza = clasificar(texto)
    # Si viene un folio escrito, es una consulta de folio aunque el modelo dude.
    if folio or PATRON_POR_QUE.search(texto):
        intencion = "rastreo_folio"
    salida.update(intencion=intencion, confianza=round(confianza, 3))

    if intencion == "saludo":
        salida["respuesta"] = RESPUESTA_SALUDO
    elif intencion == "rastreo_folio":
        if folio:
            salida.update(_por_folio(folio.group(0).upper(), consultas))
        else:
            salida["respuesta"] = "Dime el folio de tu solicitud (por ejemplo MAS-4F2A) y la busco."
    elif intencion == "buscar_producto":
        salida.update(_por_productos(texto, consultas))
    elif intencion == "pregunta_urgencia":
        estado, _ = consultas.recomendador()
        respuesta = RESPUESTA_URGENCIA
        if estado != 200:
            respuesta += " Ahora mismo el recomendador no responde: si te preocupa, llama o ve a la clínica."
        trozos = buscar(indice, texto)
        if trozos:
            respuesta += f"{SEPARADOR}De nuestros documentos: {_texto(trozos)}"
            salida["fuentes"] = _fuentes(trozos)
        salida["respuesta"] = respuesta
    elif intencion == "info_clinica":
        salida.update(_por_documentos(buscar(indice, texto)))
    else:
        trozos = buscar(indice, texto)
        if trozos and trozos[0]["parecido"] >= PARECIDO_PARA_RESCATAR:
            salida["intencion"] = "info_clinica"
            salida.update(_por_documentos(trozos))
        else:
            salida["respuesta"] = RESPUESTA_FUERA_DE_DOMINIO
    return {**salida, "servicios": consultas.usados}
