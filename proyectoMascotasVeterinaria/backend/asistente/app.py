"""Servicio asistente: entiende la pregunta, consulta a pedidos y recomendar, y busca en el corpus."""

from flask import Flask, jsonify, request

from asistente import obtener_modelo, responder
from buscador import cargar_indice
from clientes import Consultas

app = Flask(__name__)
app.json.ensure_ascii = False

INDICE = cargar_indice()
obtener_modelo()  # se carga al arrancar para no tardar en la primera pregunta


@app.get("/salud")
def salud():
    return jsonify({
        "servicio": "asistente",
        "estado": "ok",
        "trozos": len(INDICE["trozos"]),
        "documentos": len({t["documento"] for t in INDICE["trozos"]}),
    })


@app.post("/preguntar")
def preguntar():
    cuerpo = request.get_json(silent=True)
    texto = cuerpo.get("mensaje") if isinstance(cuerpo, dict) else None
    if not isinstance(texto, str) or len(texto) > 500:
        return jsonify({"servicio": "asistente", "error": "mensaje es obligatorio (texto de máximo 500 caracteres)"}), 400
    return jsonify({"servicio": "asistente", **responder(texto, Consultas(), INDICE)})


if __name__ == "__main__":
    app.run(host="0.0.0.0", port=8003)
