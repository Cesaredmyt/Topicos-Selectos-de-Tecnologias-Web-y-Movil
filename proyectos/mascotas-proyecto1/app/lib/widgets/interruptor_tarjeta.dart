import 'package:flutter/material.dart';

import '../tema.dart';

class InterruptorTarjeta extends StatelessWidget {
  final String titulo;
  final String descripcion;
  final bool valor;
  final ValueChanged<bool> alCambiar;

  const InterruptorTarjeta({
    super.key,
    required this.titulo,
    required this.descripcion,
    required this.valor,
    required this.alCambiar,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () => alCambiar(!valor),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
        decoration: BoxDecoration(
          color: valor ? Colores.seccion : Colores.fondo,
          border: Border.all(color: valor ? Colores.acentoClaro : Colores.bordeFuerte),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            Switch(
              value: valor,
              onChanged: alCambiar,
              thumbColor: const WidgetStatePropertyAll(Colors.white),
              trackColor: WidgetStateProperty.resolveWith(
                (estados) => estados.contains(WidgetState.selected) ? Colores.acento : Colores.bordeFuerte,
              ),
              trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(titulo, style: const TextStyle(fontSize: 13.6, fontWeight: FontWeight.w600)),
                  Text(descripcion, style: const TextStyle(fontSize: 12, color: Colores.suave)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
