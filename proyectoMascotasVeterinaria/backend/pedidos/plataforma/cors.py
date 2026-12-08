from django.http import HttpResponse


class CorsMiddleware:
    """Deja que Flutter en Chrome (otro puerto) lea las respuestas de la API."""

    def __init__(self, get_response):
        self.get_response = get_response

    def __call__(self, request):
        # El navegador pregunta con OPTIONS antes de un POST con JSON.
        if request.method == "OPTIONS":
            respuesta = HttpResponse(status=204)
        else:
            respuesta = self.get_response(request)
        respuesta["Access-Control-Allow-Origin"] = "*"
        respuesta["Access-Control-Allow-Methods"] = "GET, POST, OPTIONS"
        respuesta["Access-Control-Allow-Headers"] = "Content-Type"
        return respuesta
