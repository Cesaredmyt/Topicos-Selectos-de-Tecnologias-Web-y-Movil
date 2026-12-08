"""Los 8 datos del caso y su validación del lado de pedidos.

Pedidos valida antes de guardar nada: la base de datos tiene columnas con tipo y no debe recibir
basura aunque recomendar no esté disponible (plan B). Recomendar valida por su cuenta (`recomendar/caso.py`)
porque es un servicio independiente y no confía en nadie. Son dos copias del mismo contrato.
"""

import json
import math

CAMPOS_NUMERICOS = ["edad_meses", "horas_sintoma", "come_y_toma", "sangrado_convulsion", "vacunas_al_dia"]
CAMPOS_TEXTO = ["especie", "sintoma", "medicacion"]
CAMPOS = CAMPOS_NUMERICOS + CAMPOS_TEXTO

OPCIONES = {
    "especie": ["perro", "gato", "otro"],
    "sintoma": ["picazon", "tos", "cojera", "diarrea", "vomito", "no_come", "herida",
                "letargo", "dificultad_respirar"],
    "medicacion": ["sin_medicacion", "con_medicacion", "ya_se_trato"],
}

LIMITES = {
    "edad_meses": (0, 300),
    "horas_sintoma": (0, 720),
    "come_y_toma": (0, 1),
    "sangrado_convulsion": (0, 1),
    "vacunas_al_dia": (0, 1),
}

MODELOS = ["arbol", "bosque", "red"]
MODELO_POR_DEFECTO = "bosque"


def leer_caso(cuerpo_crudo):
    """Devuelve (caso, modelo, None) si el cuerpo sirve, o (None, None, {"error": ...}) si no."""
    try:
        cuerpo = json.loads(cuerpo_crudo)
    except ValueError:  # JSON mal escrito (JSONDecodeError) o bytes que no son UTF-8 (UnicodeDecodeError)
        return None, None, {"error": "el cuerpo debe ser JSON en UTF-8"}
    if not isinstance(cuerpo, dict):
        return None, None, {"error": "el cuerpo debe ser un objeto JSON"}

    modelo = cuerpo.get("modelo") or MODELO_POR_DEFECTO
    if modelo not in MODELOS:
        return None, None, {"error": "modelo desconocido", "modelos": MODELOS}

    faltantes = [campo for campo in CAMPOS if campo not in cuerpo]
    if faltantes:
        return None, None, {"error": "faltan campos", "campos": faltantes}

    caso = {campo: cuerpo[campo] for campo in CAMPOS}

    for campo in CAMPOS_NUMERICOS:
        try:
            caso[campo] = float(caso[campo])
        except (TypeError, ValueError):
            return None, None, {"error": f"el campo {campo} debe ser un número"}
        minimo, maximo = LIMITES[campo]
        if not math.isfinite(caso[campo]) or not minimo <= caso[campo] <= maximo:
            return None, None, {"error": f"el campo {campo} debe estar entre {minimo} y {maximo}"}

    for campo, opciones in OPCIONES.items():
        if caso[campo] not in opciones:
            return None, None, {"error": f"el campo {campo} no es válido", "opciones": opciones}

    return caso, modelo, None
