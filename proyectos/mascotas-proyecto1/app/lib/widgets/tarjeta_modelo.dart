import 'package:flutter/material.dart';

import '../tema.dart';

class TarjetaModelo extends StatelessWidget {
  final String nombre;
  final String descripcion;
  final bool elegido;
  final bool habilitado;
  final VoidCallback alTocar;

  const TarjetaModelo({
    super.key,
    required this.nombre,
    required this.descripcion,
    required this.elegido,
    required this.habilitado,
    required this.alTocar,
  });

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: habilitado ? 1 : 0.45,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: habilitado ? alTocar : null,
        child: Container(
          padding: const EdgeInsets.all(13),
          decoration: BoxDecoration(
            color: elegido ? Colores.acentoSuave : Colores.fondo,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: elegido ? Colores.acento : Colores.bordeFuerte, width: elegido ? 2 : 1),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(nombre, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
              const SizedBox(height: 2),
              Text(descripcion, style: const TextStyle(fontSize: 12, color: Colores.suave)),
            ],
          ),
        ),
      ),
    );
  }
}
