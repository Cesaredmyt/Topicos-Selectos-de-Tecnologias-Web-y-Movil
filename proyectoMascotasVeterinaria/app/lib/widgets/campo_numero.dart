import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../tema.dart';

String _formato(double numero) => numero == numero.truncateToDouble() ? numero.toInt().toString() : numero.toString();

// Etiqueta arriba, cuadro con la unidad a la derecha, ayuda y mensaje de error abajo.
class CampoNumero extends StatelessWidget {
  final TextEditingController control;
  final String etiqueta;
  final String nombre; // para el mensaje: «La distancia debe ser de al menos…»
  final String ejemplo;
  final String unidad;
  final String? ayuda;
  final double minimo;
  final double maximo;
  final bool entero;

  const CampoNumero({
    super.key,
    required this.control,
    required this.etiqueta,
    required this.nombre,
    required this.ejemplo,
    required this.unidad,
    required this.minimo,
    required this.maximo,
    this.ayuda,
    this.entero = false,
  });

  // Los mismos mensajes que muestra la página HTML.
  String? _validar(String? texto) {
    final limpio = (texto ?? '').trim();
    if (limpio.isEmpty) return 'Este dato es obligatorio.';
    final numero = double.tryParse(limpio.replaceAll(',', '.'));
    if (numero == null) return 'Escribe solo números.';
    if (entero && numero != numero.truncateToDouble()) return 'Debe ser un número entero, sin decimales.';
    if (numero < minimo) return '$nombre debe ser de al menos ${_formato(minimo)}.';
    if (numero > maximo) return '$nombre no puede pasar de ${_formato(maximo)}.';
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(etiqueta, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        TextFormField(
          controller: control,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],
          autovalidateMode: AutovalidateMode.onUserInteraction,
          validator: _validar,
          style: const TextStyle(fontSize: 14.7),
          decoration: decoracionCampo(pista: 'Ej. $ejemplo').copyWith(
            suffixText: unidad,
            suffixStyle: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: Colores.suave),
            helperText: ayuda,
            helperStyle: const TextStyle(fontSize: 12, color: Colores.suave),
            errorStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: Colores.error),
          ),
        ),
      ],
    );
  }
}
