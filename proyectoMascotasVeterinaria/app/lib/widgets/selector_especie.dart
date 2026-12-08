import 'package:flutter/material.dart';

import '../tema.dart';
import 'dibujos.dart';
import 'rejilla.dart';

// La especie se elige tocando la carita.
class SelectorEspecie extends StatelessWidget {
  final Map<String, String> opciones; // valor → texto que se ve
  final String? valor;
  final bool mostrarError;
  final ValueChanged<String> alCambiar;

  const SelectorEspecie({
    super.key,
    required this.opciones,
    required this.valor,
    required this.mostrarError,
    required this.alCambiar,
  });

  @override
  Widget build(BuildContext context) {
    final conError = mostrarError && valor == null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Especie', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        Rejilla(
          anchoMinimo: 88,
          espacio: 10,
          hijos: [
            for (final opcion in opciones.entries)
              Semantics(
                button: true,
                selected: valor == opcion.key,
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => alCambiar(opcion.key),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    decoration: BoxDecoration(
                      color: valor == opcion.key ? Colores.acentoSuave : Colores.fondo,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: conError ? Colores.error : (valor == opcion.key ? Colores.acento : Colores.bordeFuerte),
                        width: valor == opcion.key ? 2 : 1,
                      ),
                    ),
                    child: Column(
                      children: [
                        CaraMascota(especie: opcion.key, tamano: 42),
                        const SizedBox(height: 4),
                        Text(opcion.value, style: const TextStyle(fontSize: 13.4, fontWeight: FontWeight.w600)),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
        if (conError)
          const Padding(
            padding: EdgeInsets.only(top: 5),
            child: Text('Elige una opción.', style: TextStyle(fontSize: 12, color: Colores.error)),
          ),
      ],
    );
  }
}
