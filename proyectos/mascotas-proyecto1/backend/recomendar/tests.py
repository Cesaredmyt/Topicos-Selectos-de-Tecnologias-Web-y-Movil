"""Pruebas del servicio recomendar. Se corren con: python -m unittest tests -v"""

import unittest

from app import app
from reglas import nivel_minimo

CASO_LEVE = {
    "especie": "perro", "edad_meses": 36, "sintoma": "picazon", "horas_sintoma": 5,
    "come_y_toma": 1, "sangrado_convulsion": 0, "vacunas_al_dia": 1, "medicacion": "sin_medicacion",
}
# El árbol dice "normal" (la picazón pesa poco); la regla de 24 horas sin comer lo sube a prioritaria.
CASO_CORREGIDO = {
    "especie": "perro", "edad_meses": 36, "sintoma": "picazon", "horas_sintoma": 30,
    "come_y_toma": 0, "sangrado_convulsion": 0, "vacunas_al_dia": 1, "medicacion": "sin_medicacion",
}


class ReglasTests(unittest.TestCase):
    def test_sin_riesgo_no_exige_nada(self):
        self.assertEqual(nivel_minimo(CASO_LEVE), ("leve", []))

    def test_sangrado_exige_urgente(self):
        minimo, razones = nivel_minimo({**CASO_LEVE, "sangrado_convulsion": 1})
        self.assertEqual(minimo, "urgente")
        self.assertEqual(razones, ["sangrado o convulsión"])

    def test_dificultad_para_respirar_exige_urgente(self):
        self.assertEqual(nivel_minimo({**CASO_LEVE, "sintoma": "dificultad_respirar"})[0], "urgente")

    def test_cria_con_vomito_exige_prioritaria(self):
        caso = {**CASO_LEVE, "edad_meses": 2, "sintoma": "vomito", "horas_sintoma": 13}
        self.assertEqual(nivel_minimo(caso)[0], "prioritaria")

    def test_mas_de_24_horas_sin_comer_exige_prioritaria(self):
        self.assertEqual(nivel_minimo(CASO_CORREGIDO)[0], "prioritaria")


class ServicioTests(unittest.TestCase):
    def setUp(self):
        self.cliente = app.test_client()

    def _sugerir(self, cuerpo):
        return self.cliente.post("/sugerir", json=cuerpo)

    def test_salud_lista_los_tres_modelos_listos(self):
        datos = self.cliente.get("/salud").get_json()
        self.assertEqual(datos["estado"], "ok")
        self.assertEqual({m["id"] for m in datos["modelos"]}, {"arbol", "bosque", "red"})
        self.assertTrue(all(m["listo"] for m in datos["modelos"]))

    def test_sugerir_devuelve_nivel_confianza_ranking_y_proceso(self):
        respuesta = self._sugerir(CASO_LEVE)
        datos = respuesta.get_json()
        self.assertEqual(respuesta.status_code, 200)
        self.assertEqual(len(datos["ranking"]), 4)
        self.assertEqual(datos["modelo"], "bosque")
        self.assertFalse(datos["corregido_por_reglas"])
        self.assertEqual([paso["paso"] for paso in datos["proceso"]], [1, 2, 3, 4, 5])

    def test_las_reglas_corrigen_al_modelo(self):
        datos = self._sugerir({**CASO_CORREGIDO, "modelo": "arbol"}).get_json()
        self.assertTrue(datos["corregido_por_reglas"])
        self.assertEqual(datos["nivel"], "prioritaria")
        self.assertEqual(datos["preferido_por_modelo"], "normal")
        self.assertEqual(datos["razones_reglas"], ["más de 24 horas sin comer ni tomar agua"])

    def test_las_reglas_nunca_bajan_el_nivel(self):
        for modelo in ("arbol", "bosque", "red"):
            datos = self._sugerir({**CASO_LEVE, "sangrado_convulsion": 1, "modelo": modelo}).get_json()
            self.assertEqual(datos["nivel"], "urgente", modelo)

    def test_los_tres_modelos_responden(self):
        for modelo in ("arbol", "bosque", "red"):
            respuesta = self._sugerir({**CASO_LEVE, "modelo": modelo})
            self.assertEqual(respuesta.status_code, 200, modelo)
            self.assertEqual(respuesta.get_json()["modelo"], modelo)

    def test_rechaza_modelo_desconocido(self):
        self.assertEqual(self._sugerir({**CASO_LEVE, "modelo": "magia"}).status_code, 400)

    def test_rechaza_datos_malos(self):
        self.assertEqual(self._sugerir({}).status_code, 400)
        self.assertEqual(self._sugerir({**CASO_LEVE, "especie": "dragon"}).status_code, 400)
        self.assertEqual(self._sugerir({**CASO_LEVE, "edad_meses": "abc"}).status_code, 400)
        self.assertEqual(self._sugerir({**CASO_LEVE, "horas_sintoma": -1}).status_code, 400)
        self.assertEqual(self.cliente.post("/sugerir", data="no es json").status_code, 400)


if __name__ == "__main__":
    unittest.main()
