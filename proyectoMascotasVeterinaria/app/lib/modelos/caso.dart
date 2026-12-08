class Caso {
  final String especie;
  final int edadMeses;
  final String sintoma;
  final int horasSintoma;
  final bool comeYToma;
  final bool sangradoConvulsion;
  final bool vacunasAlDia;
  final String medicacion;

  const Caso({
    required this.especie,
    required this.edadMeses,
    required this.sintoma,
    required this.horasSintoma,
    required this.comeYToma,
    required this.sangradoConvulsion,
    required this.vacunasAlDia,
    required this.medicacion,
  });

  // Con "modelo" se elige cuál de los tres modelos decide (arbol, bosque o red).
  Map<String, dynamic> toJson({String? modelo}) => {
        'especie': especie,
        'edad_meses': edadMeses,
        'sintoma': sintoma,
        'horas_sintoma': horasSintoma,
        'come_y_toma': comeYToma ? 1 : 0,
        'sangrado_convulsion': sangradoConvulsion ? 1 : 0,
        'vacunas_al_dia': vacunasAlDia ? 1 : 0,
        'medicacion': medicacion,
        'modelo': ?modelo,
      };
}
