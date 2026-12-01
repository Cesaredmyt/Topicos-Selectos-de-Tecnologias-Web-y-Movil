"""Los 8 datos del caso y su validación. El servicio recomendar no confía en quien le escribe."""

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


def validar(cuerpo):
    """Devuelve (caso, None) si el cuerpo sirve, o (None, {"error": ..., ...}) si no."""
    if not isinstance(cuerpo, dict):
        return None, {"error": "el cuerpo debe ser un objeto JSON"}

    faltantes = [campo for campo in CAMPOS if campo not in cuerpo]
    if faltantes:
        return None, {"error": "faltan campos", "campos": faltantes}

    caso = {campo: cuerpo[campo] for campo in CAMPOS}

    for campo in CAMPOS_NUMERICOS:
        try:
            caso[campo] = float(caso[campo])
        except (TypeError, ValueError):
            return None, {"error": f"el campo {campo} debe ser un número"}
        minimo, maximo = LIMITES[campo]
        if not math.isfinite(caso[campo]) or not minimo <= caso[campo] <= maximo:
            return None, {"error": f"el campo {campo} debe estar entre {minimo} y {maximo}"}

    for campo, opciones in OPCIONES.items():
        if caso[campo] not in opciones:
            return None, {"error": f"el campo {campo} no es válido", "opciones": opciones}

    return caso, None
