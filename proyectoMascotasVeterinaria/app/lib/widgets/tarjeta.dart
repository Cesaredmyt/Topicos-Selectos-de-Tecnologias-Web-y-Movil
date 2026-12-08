import 'package:flutter/material.dart';

import '../tema.dart';

// Bloque blanco con sombra. Con "titulo" lleva un encabezado con su icono de color.
class Tarjeta extends StatelessWidget {
  final String? titulo;
  final String? subtitulo;
  final int? numero; // si es un paso, el número va en lugar del icono
  final IconData icono;
  final Color color;
  final Color colorSuave;
  final Widget child;

  const Tarjeta({
    super.key,
    this.titulo,
    this.subtitulo,
    this.numero,
    this.icono = Icons.pets,
    this.color = Colores.acento,
    this.colorSuave = Colores.acentoSuave,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final chico = MediaQuery.sizeOf(context).width <= 640;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 18),
      padding: EdgeInsets.all(chico ? 16 : 22),
      decoration: BoxDecoration(
        color: Colores.fondo,
        border: Border.all(color: Colores.borde),
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [BoxShadow(color: Color(0x0F2B1B12), blurRadius: 12, offset: Offset(0, 4))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (titulo != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 18),
              child: Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(color: colorSuave, borderRadius: BorderRadius.circular(14)),
                    alignment: Alignment.center,
                    child: numero == null
                        ? Icon(icono, color: color, size: 22)
                        : Text('$numero', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: color)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(titulo!, style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w700)),
                        if (subtitulo != null)
                          Text(subtitulo!, style: const TextStyle(fontSize: 12.5, color: Colores.suave)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          child,
        ],
      ),
    );
  }
}
