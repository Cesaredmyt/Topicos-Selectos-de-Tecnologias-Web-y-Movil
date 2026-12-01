import 'package:flutter/material.dart';

// Paleta cálida tomada de https://github.com/TonyMed12/Adopciones-CAAM (terracota, café y crema).
class Colores {
  static const pagina = Color(0xFFFFFBF7);
  static const fondo = Color(0xFFFFFFFF);
  static const seccion = Color(0xFFFFF7EF);
  static const texto = Color(0xFF2B1B12);
  static const suave = Color(0xFF7A5C49);
  static const borde = Color(0xFFEADACB);
  static const bordeFuerte = Color(0xFFD7C4B2);
  static const pista = Color(0xFFA78D7B);
  static const acento = Color(0xFFBC5F36); // terracota: barra superior y botones
  static const acentoOscuro = Color(0xFF8B4513); // café: títulos y marca
  static const acentoClaro = Color(0xFFE8915C);
  static const acentoSuave = Color(0xFFFFF1E6);
  static const anillo = Color(0xFFF3D6BB);
  static const naranja = Color(0xFFD97706);
  static const miel = Color(0xFFFDE68A);
  static const ok = Color(0xFF15803D);
  static const okFondo = Color(0xFFF0FDF4);
  static const okBorde = Color(0xFFBBF7D0);
  static const aviso = Color(0xFF92400E);
  static const avisoFondo = Color(0xFFFFFBEB);
  static const avisoBorde = Color(0xFFFCD34D);
  static const error = Color(0xFFB91C1C);
  static const errorFondo = Color(0xFFFEF2F2);
  static const errorBorde = Color(0xFFFECACA);
  static const info = Color(0xFF1D4ED8);
  static const infoFondo = Color(0xFFEFF6FF);
  static const infoBorde = Color(0xFFBFDBFE);
}

// Cómo se ve cada nivel de atención: leve (verde), normal (azul), prioritaria (ámbar), urgente (rojo).
class EstiloNivel {
  final String etiqueta;
  final IconData icono;
  final Color texto;
  final Color fondo;
  final Color borde;

  const EstiloNivel(this.etiqueta, this.icono, this.texto, this.fondo, this.borde);
}

const _estilos = {
  'leve': EstiloNivel('Leve', Icons.sentiment_satisfied_alt, Colores.ok, Colores.okFondo, Colores.okBorde),
  'normal': EstiloNivel('Normal', Icons.event_available, Colores.info, Colores.infoFondo, Colores.infoBorde),
  'prioritaria': EstiloNivel('Prioritaria', Icons.schedule, Colores.aviso, Colores.avisoFondo, Colores.avisoBorde),
  'urgente': EstiloNivel('Urgente', Icons.emergency, Colores.error, Colores.errorFondo, Colores.errorBorde),
};

EstiloNivel estiloDeNivel(String nivel) =>
    _estilos[nivel] ?? const EstiloNivel('—', Icons.help_outline, Colores.suave, Colores.seccion, Colores.borde);

// El mismo cuadro de texto en toda la app.
InputDecoration decoracionCampo({String? pista, Widget? prefijo, double radio = 14}) {
  OutlineInputBorder borde(Color color, [double ancho = 1]) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(radio),
        borderSide: BorderSide(color: color, width: ancho),
      );
  return InputDecoration(
    isDense: true,
    filled: true,
    fillColor: Colores.fondo,
    hintText: pista,
    hintStyle: const TextStyle(color: Colores.pista),
    prefixIcon: prefijo,
    contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 14),
    border: borde(Colores.bordeFuerte),
    enabledBorder: borde(Colores.bordeFuerte),
    focusedBorder: borde(Colores.acento, 1.8),
    errorBorder: borde(Colores.error),
    focusedErrorBorder: borde(Colores.error, 1.8),
  );
}

ThemeData crearTema() {
  return ThemeData(
    useMaterial3: true,
    scaffoldBackgroundColor: Colores.pagina,
    colorScheme: const ColorScheme.light(
      primary: Colores.acento,
      onPrimary: Colors.white,
      surface: Colores.fondo,
      onSurface: Colores.texto,
      error: Colores.error,
    ),
    textTheme: Typography.blackMountainView.apply(bodyColor: Colores.texto, displayColor: Colores.texto),
    dialogTheme: DialogThemeData(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
    ),
  );
}
