import 'package:flutter/material.dart';

import '../tema.dart';
import 'dibujos.dart';

// Franja de cada sección: título, una línea de explicación y las mascotas a un lado.
class Encabezado extends StatelessWidget {
  final String titulo;
  final String texto;

  const Encabezado({super.key, required this.titulo, required this.texto});

  @override
  Widget build(BuildContext context) {
    final chico = MediaQuery.sizeOf(context).width <= 640;
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(color: Colores.acentoSuave, border: Border(bottom: BorderSide(color: Colores.borde))),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1140),
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: chico ? 16 : 28, vertical: chico ? 18 : 24),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        titulo,
                        style: TextStyle(fontSize: chico ? 22 : 28, fontWeight: FontWeight.w800, color: Colores.acentoOscuro),
                      ),
                      const SizedBox(height: 4),
                      Text(texto, style: TextStyle(fontSize: chico ? 13 : 14.5, color: Colores.suave)),
                    ],
                  ),
                ),
                // En el celular no caben junto al texto.
                if (!chico)
                  for (final especie in const ['perro', 'gato'])
                    Container(
                      margin: const EdgeInsets.only(left: 12),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colores.fondo,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colores.anillo),
                      ),
                      child: CaraMascota(especie: especie, tamano: 52),
                    ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
