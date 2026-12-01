from django.db import models


class Producto(models.Model):
    nombre = models.CharField(max_length=100)
    categoria = models.CharField(max_length=30)
    especie = models.CharField(max_length=20)
    precio = models.DecimalField(max_digits=8, decimal_places=2)
    existencias = models.PositiveIntegerField()
    descripcion = models.TextField()

    def __str__(self):
        return self.nombre


class Pedido(models.Model):
    """Solicitud de atención: guarda los datos del caso y lo que recomendó el servicio recomendar."""

    folio = models.CharField(max_length=12, unique=True)
    especie = models.CharField(max_length=20)
    edad_meses = models.PositiveIntegerField()
    sintoma = models.CharField(max_length=30)
    horas_sintoma = models.PositiveIntegerField()
    come_y_toma = models.BooleanField()
    sangrado_convulsion = models.BooleanField()
    vacunas_al_dia = models.BooleanField()
    medicacion = models.CharField(max_length=20)
    nivel = models.CharField(max_length=20)
    confianza = models.FloatField()
    corregido_por_reglas = models.BooleanField()
    # Lo que se agregó al separar recomendar en su propio servicio:
    modelo = models.CharField(max_length=20, default="")
    preferido_por_modelo = models.CharField(max_length=20, default="")
    motivo = models.TextField(default="")
    # True si recomendar no respondió y el nivel salió del plan B, no del modelo.
    plan_b = models.BooleanField(default=False)
    creado_en = models.DateTimeField(auto_now_add=True)

    def __str__(self):
        return self.folio
