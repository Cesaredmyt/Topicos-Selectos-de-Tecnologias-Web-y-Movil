// De dónde salió una respuesta, dicho en palabras para la persona.
class Origen {
  final String tipo; // 'pedidos', 'recomendar' o 'documento'
  final String texto;

  const Origen(this.tipo, this.texto);
}

const _titulosDocumento = {
  'horarios_clinica.md': 'Horarios de la clínica',
  'politica_citas.md': 'Política de citas',
  'guia_cuidados.md': 'Guía de cuidados',
  'calendario_vacunacion.md': 'Calendario de vacunación',
  'faq_urgencias.md': 'Preguntas sobre urgencias',
};

Origen _deServicio(Map<String, dynamic> s) {
  final servicio = s['servicio'] as String;
  final para = s['para'] as String;
  final bien = s['ok'] == true;
  if (servicio == 'recomendar') {
    return Origen(servicio, bien ? 'Servicio Recomendar: está disponible' : 'Servicio Recomendar: no respondió');
  }
  final que = para.contains('folio') ? 'revisé tu solicitud' : 'revisé el catálogo';
  return Origen(servicio, bien ? 'Servicio Pedidos: $que' : 'Servicio Pedidos: no respondió');
}

class Mensaje {
  final bool delComprador;
  final String texto;
  final List<Origen> origenes;
  final bool llevaAAtencion; // preguntó por urgencia: se ofrece ir al recomendador

  const Mensaje({
    required this.delComprador,
    required this.texto,
    this.origenes = const [],
    this.llevaAAtencion = false,
  });
}

class RespuestaAsistente {
  final String intencion;
  final String respuesta;
  final List<Origen> origenes;

  const RespuestaAsistente({required this.intencion, required this.respuesta, this.origenes = const []});

  factory RespuestaAsistente.fromJson(Map<String, dynamic> json) => RespuestaAsistente(
        intencion: json['intencion'] as String,
        respuesta: json['respuesta'] as String,
        origenes: [
          for (final s in (json['servicios'] as List<dynamic>? ?? []).cast<Map<String, dynamic>>()) _deServicio(s),
          for (final documento in {for (final f in (json['fuentes'] as List<dynamic>? ?? [])) (f as Map<String, dynamic>)['documento'] as String})
            Origen('documento', _titulosDocumento[documento] ?? documento),
        ],
      );
}
