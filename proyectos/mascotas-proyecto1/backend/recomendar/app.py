"""Servicio recomendar: tiene el .joblib y las reglas de seguridad. Solo recomienda el nivel.

No guarda nada ni conoce la base de datos: eso es del servicio pedidos.
"""

from flask import Flask, jsonify, request

from caso import validar
from recomendador import MODELO_POR_DEFECTO, MODELOS, modelos_disponibles, obtener_recomendador

app = Flask(__name__)
app.json.ensure_ascii = False

# Calentamiento: la primera vez que se carga un modelo, Python importa scikit-learn y eso
# tarda unos segundos, más que la espera de pedidos. Se hace al arrancar con el modelo por defecto.
# Los otros se cargan la primera vez que se piden.
try:
    obtener_recomendador(MODELO_POR_DEFECTO)
except FileNotFoundError:
    pass


@app.get("/salud")
def salud():
    return jsonify({
        "servicio": "recomendar",
        "estado": "ok",
        "modelo_por_defecto": MODELO_POR_DEFECTO,
        "modelos": modelos_disponibles(),
    })


@app.post("/sugerir")
def sugerir():
    cuerpo = request.get_json(silent=True)
    if not isinstance(cuerpo, dict):
        return jsonify({"servicio": "recomendar", "error": "el cuerpo debe ser JSON"}), 400

    cuerpo = dict(cuerpo)
    modelo_id = cuerpo.pop("modelo", MODELO_POR_DEFECTO) or MODELO_POR_DEFECTO
    if modelo_id not in MODELOS:
        return jsonify({
            "servicio": "recomendar",
            "error": "modelo desconocido",
            "modelos": list(MODELOS.keys()),
        }), 400

    caso, error = validar(cuerpo)
    if error:
        return jsonify({"servicio": "recomendar", **error}), 400

    try:
        resultado = obtener_recomendador(modelo_id).explicar(caso)
    except FileNotFoundError as error:
        return jsonify({"servicio": "recomendar", "error": str(error)}), 503

    respuesta = resultado.a_dict()
    respuesta["servicio"] = "recomendar"
    return jsonify(respuesta)


if __name__ == "__main__":
    app.run(host="0.0.0.0", port=8002)
