// Una solicitud ya registrada, como la devuelve la lista de folios.
class Solicitud {
  final String folio;
  final String nivel;
  final bool planB;
  final bool corregida;
  final String motivo;
  final DateTime creadoEn;
  final String especie;
  final String sintoma;
  final int edadMeses;
  final int horasSintoma;

  const Solicitud({
    required this.folio,
    required this.nivel,
    required this.planB,
    required this.corregida,
    required this.motivo,
    required this.creadoEn,
    required this.especie,
    required this.sintoma,
    required this.edadMeses,
    required this.horasSintoma,
  });

  factory Solicitud.fromJson(Map<String, dynamic> json) {
    final caso = json['caso'] as Map<String, dynamic>;
    return Solicitud(
      folio: json['folio'] as String,
      nivel: json['nivel'] as String,
      planB: json['plan_b'] as bool,
      corregida: json['corregido_por_reglas'] as bool,
      motivo: json['motivo'] as String,
      creadoEn: DateTime.parse(json['creado_en'] as String).toLocal(),
      especie: caso['especie'] as String,
      sintoma: caso['sintoma'] as String,
      edadMeses: (caso['edad_meses'] as num).toInt(),
      horasSintoma: (caso['horas_sintoma'] as num).toInt(),
    );
  }
}
