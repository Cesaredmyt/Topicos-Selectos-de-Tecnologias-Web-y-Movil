"""Cliente del servicio recomendar. Pedidos no tiene el modelo: se lo pide a recomendar por red.

Aquí vive el Adapter del lado de pedidos: recomendar responde un JSON y el resto de la app
solo conoce `Sugerencia`. Si recomendar cambia su formato, solo se toca este archivo.
"""

from dataclasses import dataclass, field

import requests
from django.conf import settings


class RecomendarNoDisponible(Exception):
    """No respondió a tiempo, no hay conexión o contestó con un error suyo (500 o más)."""


class RecomendarRechazo(Exception):
    """Recomendar contestó que el caso viene mal armado (400). Es error de quien lo mandó."""

    def __init__(self, estado, detalle):
        super().__init__(f"recomendar rechazó el caso ({estado})")
        self.estado = estado
        self.detalle = detalle


@dataclass(frozen=True)
class Sugerencia:
    nivel: str
    confianza: float
    corregido_por_reglas: bool
    preferido_por_modelo: str
    motivo: str
    modelo: str
    modelo_nombre: str
    razones_reglas: list
    ranking: list
    proceso: list = field(default_factory=list)

    @classmethod
    def desde_json(cls, datos):
        return cls(
            nivel=datos["nivel"],
            confianza=datos["confianza"],
            corregido_por_reglas=datos["corregido_por_reglas"],
            preferido_por_modelo=datos["preferido_por_modelo"],
            motivo=datos["motivo"],
            modelo=datos["modelo"],
            modelo_nombre=datos["modelo_nombre"],
            razones_reglas=datos["razones_reglas"],
            ranking=datos["ranking"],
            proceso=datos["proceso"],
        )


def sugerir(caso, modelo):
    """Le pide a recomendar el nivel de atención. Lanza RecomendarNoDisponible o RecomendarRechazo."""
    cuerpo = {**caso, "modelo": modelo}
    try:
        respuesta = requests.post(
            f"{settings.RECOMENDAR_URL}/sugerir",
            json=cuerpo,
            timeout=settings.RECOMENDAR_ESPERA_SEGUNDOS,
        )
    except requests.RequestException as error:
        raise RecomendarNoDisponible("recomendar no respondió a tiempo") from error

    if respuesta.status_code >= 500:
        raise RecomendarNoDisponible(f"recomendar respondió con error {respuesta.status_code}")

    try:
        datos = respuesta.json()
    except ValueError as error:
        raise RecomendarNoDisponible("recomendar respondió algo que no es JSON") from error

    if respuesta.status_code != 200:
        raise RecomendarRechazo(respuesta.status_code, datos)

    try:
        return Sugerencia.desde_json(datos)
    except KeyError as error:
        raise RecomendarNoDisponible(f"recomendar respondió sin el campo {error}") from error
