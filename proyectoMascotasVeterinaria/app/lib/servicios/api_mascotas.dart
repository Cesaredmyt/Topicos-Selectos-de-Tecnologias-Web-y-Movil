import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../modelos/caso.dart';
import '../modelos/mensaje.dart';
import '../modelos/producto.dart';
import '../modelos/recomendacion.dart';
import '../modelos/solicitud.dart';

// La app solo habla con el gateway (una sola puerta). Nunca con la IP de pedidos o recomendar.
// Chrome: 127.0.0.1 | emulador Android: 10.0.2.2 | celular físico: IP de la PC en el WiFi.
// Se cambia al correr: flutter run --dart-define=URL_BASE=http://10.0.2.2:8080
const urlBase = String.fromEnvironment('URL_BASE', defaultValue: 'http://127.0.0.1:8080');

class ErrorApi implements Exception {
  final String mensaje;

  const ErrorApi(this.mensaje);

  @override
  String toString() => mensaje;
}

// Hace la llamada y devuelve (código, JSON). Cualquier fallo de red sale como ErrorApi con un mensaje claro.
Future<(int, Map<String, dynamic>)> _llamarCrudo(Future<http.Response> Function() peticion) async {
  final http.Response respuesta;
  try {
    respuesta = await peticion().timeout(const Duration(seconds: 10));
  } on TimeoutException {
    throw const ErrorApi('El servidor tardó demasiado en responder.');
  } catch (_) {
    throw ErrorApi('No se pudo conectar con $urlBase. ¿Está corriendo docker compose?');
  }

  try {
    final datos = jsonDecode(utf8.decode(respuesta.bodyBytes)) as Map<String, dynamic>;
    return (respuesta.statusCode, datos);
  } catch (_) {
    throw ErrorApi('El gateway respondió ${respuesta.statusCode} sin datos. ¿Algún servicio está apagado?');
  }
}

// Igual que _llamarCrudo, pero cualquier código de 400 para arriba es un error.
Future<Map<String, dynamic>> _llamar(Future<http.Response> Function() peticion) async {
  final (estado, datos) = await _llamarCrudo(peticion);
  if (estado >= 400) {
    throw ErrorApi('Error $estado: ${datos['error'] ?? 'respuesta inesperada'}');
  }
  return datos;
}

// Pregunta al gateway si un servicio responde ('pedidos' o 'recomendar'). Si no, lanza ErrorApi.
Future<Map<String, dynamic>> pedirSalud(String servicio) async {
  try {
    final respuesta = await http.get(Uri.parse('$urlBase/salud/$servicio')).timeout(const Duration(seconds: 5));
    if (respuesta.statusCode != 200) {
      throw ErrorApi('$servicio no responde (HTTP ${respuesta.statusCode})');
    }
    return jsonDecode(utf8.decode(respuesta.bodyBytes)) as Map<String, dynamic>;
  } on ErrorApi {
    rethrow;
  } catch (_) {
    throw ErrorApi('$servicio no responde');
  }
}

Future<List<Producto>> listarProductos(String texto) async {
  final url = Uri.parse('$urlBase/mascotas/productos/').replace(queryParameters: {'q': texto});
  final datos = await _llamar(() => http.get(url));
  return (datos['productos'] as List<dynamic>)
      .map((item) => Producto.fromJson(item as Map<String, dynamic>))
      .toList();
}

Future<Producto> obtenerProducto(int id) async {
  final datos = await _llamar(() => http.get(Uri.parse('$urlBase/mascotas/productos/$id/')));
  return Producto.fromJson(datos);
}

Future<Map<String, dynamic>> _enviarCaso(String ruta, Caso caso, String modelo) {
  return _llamar(() => http.post(
        Uri.parse('$urlBase/mascotas/$ruta/'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(caso.toJson(modelo: modelo)),
      ));
}

// Pide la recomendación sin guardar nada (el gateway la manda directo al servicio recomendar).
Future<Recomendacion> recomendar(Caso caso, String modelo) async {
  return Recomendacion.fromJson(await _enviarCaso('recomendar', caso, modelo));
}

// Registra la solicitud y devuelve el resultado con folio.
// 201 = normal. 503 con plan_b = la solicitud sí se registró, pero recomendar no respondió.
Future<Recomendacion> crearPedido(Caso caso, String modelo) async {
  final (estado, datos) = await _llamarCrudo(() => http.post(
        Uri.parse('$urlBase/mascotas/pedidos/'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(caso.toJson(modelo: modelo)),
      ));
  final planB = estado == 503 && datos['plan_b'] == true;
  if (estado == 201 || planB) {
    return Recomendacion.fromJson(datos);
  }
  throw ErrorApi('Error $estado: ${datos['error'] ?? 'respuesta inesperada'}');
}

// Las solicitudes registradas, las más recientes primero.
Future<List<Solicitud>> listarSolicitudes() async {
  final datos = await _llamar(() => http.get(Uri.parse('$urlBase/mascotas/pedidos/')));
  return (datos['pedidos'] as List<dynamic>)
      .map((item) => Solicitud.fromJson(item as Map<String, dynamic>))
      .toList();
}

Future<RespuestaAsistente> preguntarAsistente(String mensaje) async {
  final datos = await _llamar(() => http.post(
        Uri.parse('$urlBase/mascotas/asistente/'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'mensaje': mensaje}),
      ));
  return RespuestaAsistente.fromJson(datos);
}

Future<Recomendacion> consultarFolio(String folio) async {
  final datos = await _llamar(() => http.get(Uri.parse('$urlBase/mascotas/pedidos/${Uri.encodeComponent(folio)}/')));
  return Recomendacion.fromJson(datos);
}
