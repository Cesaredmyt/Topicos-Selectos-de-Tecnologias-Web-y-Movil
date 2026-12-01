from django.contrib import admin

from .models import Pedido, Producto

admin.site.register(Producto)
admin.site.register(Pedido)
