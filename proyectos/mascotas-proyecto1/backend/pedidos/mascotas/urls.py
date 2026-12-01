from django.urls import path
from . import views

# La ruta /mascotas/recomendar/ ya no está aquí: el gateway la manda directo al servicio recomendar.
urlpatterns = [
    path("salud/", views.salud, name="salud"),
    path("productos/", views.productos, name="productos"),
    path("productos/<int:id_producto>/", views.producto, name="producto"),
    path("pedidos/", views.crear_pedido, name="crear_pedido"),
    path("pedidos/<str:folio>/", views.pedido, name="pedido"),
]
