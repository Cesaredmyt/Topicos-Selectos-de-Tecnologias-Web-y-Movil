import json
from unittest.mock import MagicMock, patch

import requests
from django.test import TestCase
from django.urls import reverse

from . import cliente_recomendar
from .caso import leer_caso
from .cliente_recomendar import RecomendarNoDisponible, RecomendarRechazo, Sugerencia

CASO_LEVE = {
    "especie": "perro", "edad_meses": 36, "sintoma": "picazon", "horas_sintoma": 5,
    "come_y_toma": 1, "sangrado_convulsion": 0, "vacunas_al_dia": 1, "medicacion": "sin_medicacion",
}
# Es el caso donde las reglas corrigen al modelo (se prueba de verdad en recomendar/tests.py).
CASO_CORREGIDO = {
    "especie": "perro", "edad_meses": 36, "sintoma": "picazon", "horas_sintoma": 30,
    "come_y_toma": 0, "sangrado_convulsion": 0, "vacunas_al_dia": 1, "medicacion": "sin_medicacion",
}

# Lo que contesta el servicio recomendar para CASO_CORREGIDO.
JSON_RECOMENDAR = {
    "servicio": "recomendar",
    "nivel": "prioritaria",
    "confianza": 0.06,
    "corregido_por_reglas": True,
    "preferido_por_modelo": "normal",
    "motivo": "las reglas de seguridad subieron el nivel de normal a prioritaria: más de 24 horas sin comer ni tomar agua",
    "modelo": "bosque",
    "modelo_nombre": "Random Forest",
    "razones_reglas": ["más de 24 horas sin comer ni tomar agua"],
    "ranking": [
        {"nivel": "normal", "confianza": 0.94},
        {"nivel": "prioritaria", "confianza": 0.06},
        {"nivel": "leve", "confianza": 0.0},
        {"nivel": "urgente", "confianza": 0.0},
    ],
    "proceso": [{"paso": 1, "titulo": "Caso recibido", "detalle": "..."}],
}

SUGERENCIA = Sugerencia.desde_json(JSON_RECOMENDAR)
RECOMENDAR_CAIDO = RecomendarNoDisponible("recomendar no respondió a tiempo")


class CasoTests(TestCase):
    def test_caso_valido(self):
        caso, modelo, error = leer_caso(json.dumps(CASO_LEVE))
        self.assertIsNone(error)
        self.assertEqual(modelo, "bosque")
        self.assertEqual(caso["edad_meses"], 36.0)

    def test_modelo_elegido(self):
        _, modelo, error = leer_caso(json.dumps({**CASO_LEVE, "modelo": "red"}))
        self.assertIsNone(error)
        self.assertEqual(modelo, "red")

    def test_datos_malos(self):
        for cuerpo in ({}, {**CASO_LEVE, "especie": "dragon"}, {**CASO_LEVE, "edad_meses": "abc"},
                       {**CASO_LEVE, "horas_sintoma": -1}, {**CASO_LEVE, "modelo": "magia"}, []):
            self.assertIsNotNone(leer_caso(json.dumps(cuerpo))[2], cuerpo)
        self.assertIsNotNone(leer_caso("no es json")[2])


class ClienteRecomendarTests(TestCase):
    """El adaptador entre el JSON de recomendar y Sugerencia, sin red de verdad."""

    def _respuesta(self, estado, datos):
        respuesta = MagicMock(status_code=estado)
        respuesta.json.return_value = datos
        return respuesta

    @patch("mascotas.cliente_recomendar.requests.post")
    def test_traduce_el_json_a_sugerencia(self, post):
        post.return_value = self._respuesta(200, JSON_RECOMENDAR)
        sugerencia = cliente_recomendar.sugerir(CASO_CORREGIDO, "bosque")
        self.assertEqual(sugerencia.nivel, "prioritaria")
        self.assertTrue(sugerencia.corregido_por_reglas)
        self.assertEqual(post.call_args.kwargs["json"]["modelo"], "bosque")

    @patch("mascotas.cliente_recomendar.requests.post", side_effect=requests.ConnectionError)
    def test_sin_conexion_es_no_disponible(self, _):
        with self.assertRaises(RecomendarNoDisponible):
            cliente_recomendar.sugerir(CASO_LEVE, "bosque")

    @patch("mascotas.cliente_recomendar.requests.post")
    def test_error_500_es_no_disponible(self, post):
        post.return_value = self._respuesta(500, {})
        with self.assertRaises(RecomendarNoDisponible):
            cliente_recomendar.sugerir(CASO_LEVE, "bosque")

    @patch("mascotas.cliente_recomendar.requests.post")
    def test_error_400_es_rechazo(self, post):
        post.return_value = self._respuesta(400, {"error": "faltan campos"})
        with self.assertRaises(RecomendarRechazo):
            cliente_recomendar.sugerir(CASO_LEVE, "bosque")


class ApiTests(TestCase):
    fixtures = ["productos.json"]

    def _post(self, nombre, cuerpo):
        return self.client.post(reverse(nombre), json.dumps(cuerpo), content_type="application/json")

    @patch("mascotas.views.cliente_recomendar.sugerir", return_value=SUGERENCIA)
    def test_pedido_se_guarda_con_lo_que_dijo_recomendar(self, sugerir):
        creado = self._post("crear_pedido", CASO_CORREGIDO)
        datos = creado.json()
        self.assertEqual(creado.status_code, 201)
        self.assertTrue(datos["folio"].startswith("MAS-"))
        self.assertEqual(datos["nivel"], "prioritaria")
        self.assertTrue(datos["corregido_por_reglas"])
        self.assertFalse(datos["plan_b"])
        self.assertEqual(datos["recorrido"], ["gateway", "pedidos", "recomendar"])
        self.assertEqual(len(datos["ranking"]), 4)
        sugerir.assert_called_once()

        consultado = self.client.get(reverse("pedido", args=[datos["folio"]]))
        self.assertEqual(consultado.status_code, 200)
        self.assertEqual(consultado.json()["nivel"], "prioritaria")
        self.assertEqual(consultado.json()["modelo"], "bosque")

    @patch("mascotas.views.cliente_recomendar.sugerir", side_effect=RECOMENDAR_CAIDO)
    def test_plan_b_si_recomendar_no_responde(self, _):
        creado = self._post("crear_pedido", CASO_LEVE)
        datos = creado.json()
        self.assertEqual(creado.status_code, 503)
        self.assertTrue(datos["plan_b"])
        self.assertEqual(datos["nivel"], "urgente")
        self.assertEqual(datos["recorrido"][-1], "recomendar (sin respuesta)")
        # La solicitud sí quedó registrada y se puede consultar.
        consultado = self.client.get(reverse("pedido", args=[datos["folio"]])).json()
        self.assertTrue(consultado["plan_b"])
        self.assertEqual(consultado["confianza"], 0.0)

    @patch("mascotas.views.cliente_recomendar.sugerir", side_effect=RecomendarRechazo(400, {"error": "faltan campos"}))
    def test_si_recomendar_rechaza_no_se_crea_la_solicitud(self, _):
        respuesta = self._post("crear_pedido", CASO_LEVE)
        self.assertEqual(respuesta.status_code, 400)
        self.assertEqual(self.client.get(reverse("pedido", args=["MAS-0000"])).status_code, 404)

    @patch("mascotas.views.cliente_recomendar.sugerir")
    def test_datos_malos_ni_siquiera_llegan_a_recomendar(self, sugerir):
        self.assertEqual(self._post("crear_pedido", {}).status_code, 400)
        self.assertEqual(self._post("crear_pedido", {**CASO_LEVE, "especie": "dragon"}).status_code, 400)
        sugerir.assert_not_called()

    def test_folio_inexistente_da_404(self):
        self.assertEqual(self.client.get(reverse("pedido", args=["MAS-0000"])).status_code, 404)

    def test_productos_lista_busca_y_detalla(self):
        self.assertEqual(len(self.client.get(reverse("productos")).json()["productos"]), 12)
        busqueda = self.client.get(reverse("productos"), {"q": "arena"}).json()["productos"]
        self.assertEqual(len(busqueda), 2)
        self.assertEqual(self.client.get(reverse("producto", args=[1])).json()["id"], 1)
        self.assertEqual(self.client.get(reverse("producto", args=[999])).status_code, 404)

    def test_salud(self):
        datos = self.client.get(reverse("salud")).json()
        self.assertEqual(datos["estado"], "ok")
        self.assertEqual(datos["productos"], 12)

    def test_bytes_que_no_son_utf8_dan_400_y_no_500(self):
        # Lo que manda un cliente mal configurado (por ejemplo curl en Windows con acentos).
        cuerpo = '{"especie": "perro", "sintoma": "vómito"}'.encode("cp1252")
        respuesta = self.client.post(reverse("crear_pedido"), cuerpo, content_type="application/json")
        self.assertEqual(respuesta.status_code, 400)
