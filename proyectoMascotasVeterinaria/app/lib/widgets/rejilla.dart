import 'dart:math';

import 'package:flutter/material.dart';

// Equivale al "grid-template-columns: repeat(auto-fit, minmax(X, 1fr))" del CSS:
// mete las columnas que quepan y reparte el ancho entre ellas.
class Rejilla extends StatelessWidget {
  final double anchoMinimo;
  final double espacio;
  final List<Widget> hijos;

  const Rejilla({super.key, required this.anchoMinimo, required this.hijos, this.espacio = 16});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, restricciones) {
      final columnas = max(1, ((restricciones.maxWidth + espacio) / (anchoMinimo + espacio)).floor());
      final ancho = (restricciones.maxWidth - espacio * (columnas - 1)) / columnas;
      return Wrap(
        spacing: espacio,
        runSpacing: espacio,
        children: [for (final hijo in hijos) SizedBox(width: ancho, child: hijo)],
      );
    });
  }
}
