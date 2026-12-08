from dataclasses import asdict

from django.conf import settings
from django.http import JsonResponse
from django.views.decorators.csrf import csrf_exempt
from django.views.decorators.http import require_GET, require_POST

from . import cliente_recomendar, repositorio
from .caso import leer_caso

# Si recomendar no responde, el nivel más alto nunca queda por debajo de lo que exigen las reglas
# (igual que en el proyecto de entregas la camioneta es el medio que nunca rompe una regla).
NIVEL_POR_DEFECTO = "urgente"


def _json(datos, status=200):
    return JsonResponse(datos, status=status, json_dumps_params={"ensure_ascii": False})


def _error(mensaje, status=400, **extra):
    return _json({"servicio": "pedidos", "error": mensaje, **extra}, status)


def _producto_a_dict(producto):
    return {
        "id": producto.id,
        "nombre": producto.nombre,
        "categoria": producto.categoria,
        "especie": producto.especie,
        "precio": float(producto.precio),
        "existencias": producto.existencias,
        "descripcion": producto.descripcion,
    }


def _pedido_a_dict(pedido):
    return {
        "folio": pedido.folio,
        "nivel": pedido.nivel,
        "confianza": pedido.confianza,
        "corregido_por_reglas": pedido.corregido_por_reglas,
        "preferido_por_modelo": pedido.preferido_por_modelo,
        "motivo": pedido.motivo,
        "modelo": pedido.modelo,
        "plan_b": pedido.plan_b,
        "creado_en": pedido.creado_en.isoformat(),
        "caso": {
            "especie": pedido.especie,
            "edad_meses": pedido.edad_meses,
            "sintoma": pedido.sintoma,
            "horas_sintoma": pedido.horas_sintoma,
            "come_y_toma": pedido.come_y_toma,
            "sangrado_convulsion": pedido.sangrado_convulsion,
            "vacunas_al_dia": pedido.vacunas_al_dia,
            "medicacion": pedido.medicacion,
        },
    }


@require_GET
def salud(request):
    return _json({
        "servicio": "pedidos",
        "estado": "ok",
        "recomendar_url": settings.RECOMENDAR_URL,
        "base_de_datos": settings.DATABASES["default"]["ENGINE"].rsplit(".", 1)[-1],
        "productos": repositorio.contar_productos(),
    })


@require_GET
def productos(request):
    texto = (request.GET.get("q") or "").strip()
    lista = repositorio.listar_productos(texto)
    return _json({"productos": [_producto_a_dict(p) for p in lista]})


@require_GET
def producto(request, id_producto):
    encontrado = repositorio.obtener_producto(id_producto)
    if encontrado is None:
        return _error("producto no encontrado", 404)
    return _json(_producto_a_dict(encontrado))


# La misma ruta sirve para dos cosas: GET lista las solicitudes y POST registra una nueva.
@csrf_exempt
def pedidos(request):
    if request.method == "GET":
        return _json({"pedidos": [_pedido_a_dict(p) for p in repositorio.listar_pedidos()]})
    return crear_pedido(request)


@require_POST
def crear_pedido(request):
    caso, modelo, error = leer_caso(request.body)
    if error:
        return _json({"servicio": "pedidos", **error}, 400)

    recorrido = ["gateway", "pedidos"]

    try:
        sugerencia = cliente_recomendar.sugerir(caso, modelo)
    except cliente_recomendar.RecomendarNoDisponible as causa:
        return _plan_b(caso, modelo, recorrido, str(causa))
    except cliente_recomendar.RecomendarRechazo as rechazo:
        # El caso viene mal armado: es error de quien lo mandó. El plan B escondería el problema,
        # así que NO se crea la solicitud.
        return _error("recomendar rechazó el caso", rechazo.estado, detalle=rechazo.detalle)

    resultado = {**asdict(sugerencia), "plan_b": False}
    pedido = repositorio.crear_pedido(caso, modelo, resultado)
    respuesta = _pedido_a_dict(pedido)
    respuesta.update({
        "servicio": "pedidos",
        "modelo_nombre": sugerencia.modelo_nombre,
        "razones_reglas": sugerencia.razones_reglas,
        "ranking": sugerencia.ranking,
        "proceso": sugerencia.proceso,
        "recorrido": recorrido + ["recomendar"],
    })
    return _json(respuesta, 201)


def _plan_b(caso, modelo, recorrido, causa):
    motivo = f"{causa}; se asignó el nivel {NIVEL_POR_DEFECTO} por precaución, sin evaluar el caso"
    pedido = repositorio.crear_pedido(caso, modelo, {
        "nivel": NIVEL_POR_DEFECTO,
        "confianza": 0.0,
        "corregido_por_reglas": False,
        "preferido_por_modelo": "",
        "motivo": motivo,
        "plan_b": True,
    })
    respuesta = _pedido_a_dict(pedido)
    respuesta.update({
        "servicio": "pedidos",
        "error": "el servicio recomendar no estuvo disponible",
        "recorrido": recorrido + ["recomendar (sin respuesta)"],
    })
    # 503 avisa que recomendar falló; la solicitud sí quedó registrada, con su folio.
    return _json(respuesta, 503)


@require_GET
def pedido(request, folio):
    encontrado = repositorio.obtener_pedido(folio)
    if encontrado is None:
        return _error("folio no encontrado", 404)
    return _json(_pedido_a_dict(encontrado))
