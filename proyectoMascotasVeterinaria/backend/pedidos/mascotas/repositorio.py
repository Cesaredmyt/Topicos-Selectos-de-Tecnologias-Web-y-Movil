import uuid

from .models import Pedido, Producto


def listar_productos(texto=""):
    productos = Producto.objects.all().order_by("nombre")
    if texto:
        productos = productos.filter(nombre__icontains=texto)
    return productos


def obtener_producto(id_producto):
    return Producto.objects.filter(pk=id_producto).first()


def contar_productos():
    return Producto.objects.count()


def _nuevo_folio():
    while True:
        folio = f"MAS-{uuid.uuid4().hex[:4].upper()}"
        if not Pedido.objects.filter(folio=folio).exists():
            return folio


def crear_pedido(caso, modelo, resultado):
    """Guarda la solicitud. `resultado` trae nivel, confianza, corregido_por_reglas,
    preferido_por_modelo, motivo y plan_b (sea del modelo o del plan B)."""
    return Pedido.objects.create(
        folio=_nuevo_folio(),
        especie=caso["especie"],
        edad_meses=int(caso["edad_meses"]),
        sintoma=caso["sintoma"],
        horas_sintoma=int(caso["horas_sintoma"]),
        come_y_toma=bool(caso["come_y_toma"]),
        sangrado_convulsion=bool(caso["sangrado_convulsion"]),
        vacunas_al_dia=bool(caso["vacunas_al_dia"]),
        medicacion=caso["medicacion"],
        modelo=modelo,
        nivel=resultado["nivel"],
        confianza=resultado["confianza"],
        corregido_por_reglas=resultado["corregido_por_reglas"],
        preferido_por_modelo=resultado["preferido_por_modelo"],
        motivo=resultado["motivo"],
        plan_b=resultado["plan_b"],
    )


def listar_pedidos(limite=50):
    """Las solicitudes más recientes primero."""
    return Pedido.objects.all().order_by("-creado_en")[:limite]


def obtener_pedido(folio):
    return Pedido.objects.filter(folio=folio.upper()).first()
