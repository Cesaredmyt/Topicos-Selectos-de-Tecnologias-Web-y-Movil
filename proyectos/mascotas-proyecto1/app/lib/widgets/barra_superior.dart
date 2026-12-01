import 'package:flutter/material.dart';

import '../tema.dart';

// Barra fija con el nombre y las secciones. En el celular las secciones van debajo del nombre.
class BarraSuperior extends StatelessWidget {
  final List<(IconData, String)> secciones;
  final int elegida;
  final ValueChanged<int> alElegir;

  const BarraSuperior({super.key, required this.secciones, required this.elegida, required this.alElegir});

  Widget _enlace(int i) {
    final activa = elegida == i;
    final color = activa ? Colores.acentoOscuro : Colores.suave;
    return Semantics(
      button: true,
      selected: activa,
      child: InkWell(
        onTap: () => alElegir(i),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: activa ? Colores.acento : Colors.transparent, width: 2)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(secciones[i].$1, size: 17, color: color),
              const SizedBox(width: 6),
              Text(
                secciones[i].$2,
                style: TextStyle(fontSize: 14, fontWeight: activa ? FontWeight.w700 : FontWeight.w500, color: color),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final chico = MediaQuery.sizeOf(context).width <= 640;
    const marca = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.pets, color: Colores.acento, size: 24),
        SizedBox(width: 10),
        Text('Mascotas', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: Colores.acentoOscuro)),
      ],
    );

    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(color: Colores.fondo, border: Border(bottom: BorderSide(color: Colores.borde))),
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1140),
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: chico ? 12 : 28),
            child: chico
                ? Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Padding(padding: EdgeInsets.only(top: 12), child: marca),
                      Row(children: [for (var i = 0; i < secciones.length; i++) Expanded(child: _enlace(i))]),
                    ],
                  )
                : Row(
                    children: [
                      marca,
                      const Spacer(),
                      for (var i = 0; i < secciones.length; i++) _enlace(i),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}
