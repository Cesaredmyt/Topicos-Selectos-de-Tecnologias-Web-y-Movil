"""Lo que el asistente les pregunta a los otros servicios. Cada consulta queda anotada para mostrarla."""

import os

import requests

PEDIDOS_URL = os.environ.get("PEDIDOS_URL", "http://localhost:8000")
RECOMENDAR_URL = os.environ.get("RECOMENDAR_URL", "http://localhost:8002")
ESPERA_SEGUNDOS = 3


class Consultas:
    """Una por pregunta: así se sabe qué servicios se usaron para contestarla."""

    def __init__(self):
        self.usados = []

    def _pedir(self, servicio, para, url):
        """Devuelve (código, JSON) o (None, None) si el servicio no respondió."""
        try:
            respuesta = requests.get(url, timeout=ESPERA_SEGUNDOS)
            datos = respuesta.json()
        except (requests.RequestException, ValueError):
            self.usados.append({"servicio": servicio, "para": para, "ok": False})
            return None, None
        self.usados.append({"servicio": servicio, "para": para, "ok": respuesta.status_code < 500})
        return respuesta.status_code, datos

    def solicitud(self, folio):
        return self._pedir("pedidos", f"consultar el folio {folio}", f"{PEDIDOS_URL}/mascotas/pedidos/{folio}/")

    def productos(self):
        return self._pedir("pedidos", "revisar el catálogo", f"{PEDIDOS_URL}/mascotas/productos/")

    def recomendador(self):
        return self._pedir("recomendar", "ver si el recomendador está disponible", f"{RECOMENDAR_URL}/salud")
