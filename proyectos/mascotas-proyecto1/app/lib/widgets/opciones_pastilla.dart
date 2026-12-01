import 'package:flutter/material.dart';

import '../tema.dart';
import 'rejilla.dart';

// Opciones en forma de pastilla (como los radios de la página). Solo se puede elegir una.
class OpcionesPastilla extends StatelessWidget {
  final String etiqueta;
  final Map<String, String> opciones; // valor → texto que se ve
  final Map<String, IconData> iconos; // valor → icono (opcional)
  final String? valor;
  final bool mostrarError;
  final ValueChanged<String> alCambiar;
  final bool enRejilla; // todas del mismo ancho, en columnas

  const OpcionesPastilla({
    super.key,
    required this.etiqueta,
    required this.opciones,
    this.iconos = const {},
    required this.valor,
    required this.mostrarError,
    required this.alCambiar,
    this.enRejilla = false,
  });

  Widget _opcion(MapEntry<String, String> opcion, bool conError) {
    final elegida = valor == opcion.key;
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: () => alCambiar(opcion.key),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        decoration: BoxDecoration(
          color: elegida ? Colores.acento : Colores.fondo,
          border: Border.all(color: conError ? Colores.error : (elegida ? Colores.acento : Colores.bordeFuerte)),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          mainAxisSize: enRejilla ? MainAxisSize.max : MainAxisSize.min,
          children: [
            if (iconos[opcion.key] != null) ...[
              Icon(iconos[opcion.key], size: 17, color: elegida ? Colors.white : Colores.acento),
              const SizedBox(width: 8),
            ],
            Flexible(
              child: Text(
                opcion.value,
                style: TextStyle(fontSize: 13.4, fontWeight: FontWeight.w600, color: elegida ? Colors.white : Colores.texto),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final conError = mostrarError && valor == null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(etiqueta, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        if (enRejilla)
          Rejilla(anchoMinimo: 140, espacio: 8, hijos: [for (final opcion in opciones.entries) _opcion(opcion, conError)])
        else
          Wrap(spacing: 8, runSpacing: 8, children: [for (final opcion in opciones.entries) _opcion(opcion, conError)]),
        if (conError)
          const Padding(
            padding: EdgeInsets.only(top: 5),
            child: Text('Elige una opción.', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: Colores.error)),
          ),
      ],
    );
  }
}
