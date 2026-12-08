const descripcionNivel = {
  'leve': 'No es grave, puede esperar o ser una revisión de rutina.',
  'normal': 'Necesita atención, pero puede esperar uno a tres días.',
  'prioritaria': 'Atención lo más pronto posible, el mismo día.',
  'urgente': 'Atención ahora mismo.',
};

class ItemRanking {
  final String nivel;
  final double confianza;

  const ItemRanking({required this.nivel, required this.confianza});

  factory ItemRanking.fromJson(Map<String, dynamic> json) => ItemRanking(
        nivel: json['nivel'] as String,
        confianza: (json['confianza'] as num).toDouble(),
      );
}

// Un paso del «Proceso paso a paso» que devuelve el servicio recomendar.
class PasoProceso {
  final int numero;
  final String titulo;
  final String detalle;
  final List<ItemRanking> ranking;

  const PasoProceso({
    required this.numero,
    required this.titulo,
    required this.detalle,
    required this.ranking,
  });

  factory PasoProceso.fromJson(Map<String, dynamic> json) => PasoProceso(
        numero: json['paso'] as int,
        titulo: json['titulo'] as String,
        detalle: json['detalle'] as String,
        ranking: (json['ranking'] as List<dynamic>? ?? [])
            .map((item) => ItemRanking.fromJson(item as Map<String, dynamic>))
            .toList(),
      );
}

// Sirve para las tres respuestas del servidor:
//  - POST /mascotas/recomendar/ (sin folio),
//  - POST /mascotas/pedidos/ (con folio; con plan B no trae ranking ni proceso),
//  - GET /mascotas/pedidos/<folio>/ (con folio; sin ranking ni proceso).
// Lo que no llega queda vacío.
class Recomendacion {
  final String nivel;
  final double confianza;
  final bool corregidoPorReglas;
  final String preferidoPorModelo;
  final String motivo;
  final String? modeloNombre;
  final List<String> razonesReglas;
  final List<ItemRanking> ranking;
  final List<PasoProceso> proceso;
  final String? folio;
  final bool planB;
  final List<String> recorrido;
  final Map<String, dynamic> crudo;

  const Recomendacion({
    required this.nivel,
    required this.confianza,
    required this.corregidoPorReglas,
    required this.preferidoPorModelo,
    required this.motivo,
    required this.modeloNombre,
    required this.razonesReglas,
    required this.ranking,
    required this.proceso,
    required this.folio,
    required this.planB,
    required this.recorrido,
    required this.crudo,
  });

  factory Recomendacion.fromJson(Map<String, dynamic> json) => Recomendacion(
        nivel: json['nivel'] as String,
        confianza: (json['confianza'] as num).toDouble(),
        corregidoPorReglas: json['corregido_por_reglas'] as bool,
        preferidoPorModelo: json['preferido_por_modelo'] as String? ?? '',
        motivo: json['motivo'] as String? ?? '',
        modeloNombre: json['modelo_nombre'] as String?,
        razonesReglas: (json['razones_reglas'] as List<dynamic>? ?? []).map((item) => item as String).toList(),
        ranking: (json['ranking'] as List<dynamic>? ?? [])
            .map((item) => ItemRanking.fromJson(item as Map<String, dynamic>))
            .toList(),
        proceso: (json['proceso'] as List<dynamic>? ?? [])
            .map((item) => PasoProceso.fromJson(item as Map<String, dynamic>))
            .toList(),
        folio: json['folio'] as String?,
        planB: json['plan_b'] as bool? ?? false,
        recorrido: (json['recorrido'] as List<dynamic>? ?? []).map((item) => item as String).toList(),
        crudo: json,
      );

  bool get registrada => folio != null;
}
