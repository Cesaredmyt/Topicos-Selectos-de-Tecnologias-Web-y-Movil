import 'package:flutter/material.dart';

import '../tema.dart';

// Barra fija con el nombre y las secciones. En el celular las secciones van debajo del nombre.
class BarraSuperior extends StatelessWidget {
  final List<(IconData, String)> secciones;
  final int elegida;
  final ValueChanged<int> alElegir;

  final Widget accion; // el botón de servicios, al final de la barra

  const BarraSuperior({
    super.key,
    required this.secciones,
    required this.elegida,
    required this.alElegir,
    required this.accion,
  });

  Widget _enlace(int i) {
    final activa = elegida == i;
    final color = activa ? Colores.acentoOscuro : Colores.pagina;
    return Semantics(
      button: true,
      selected: activa,
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: () => alElegir(i),
        child: Container(
          margin: const EdgeInsets.only(left: 8),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: activa ? Colores.acentoSuave : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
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
        CircleAvatar(
          radius: 18,
          backgroundColor: Colores.pagina,
          child: Icon(Icons.pets, color: Colores.acento, size: 20),
        ),
        SizedBox(width: 10),
        Text('Mascotas', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: Colores.pagina)),
      ],
    );

    return Material(
      color: Colores.acento,
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1140),
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: chico ? 12 : 28, vertical: 10),
            child: chico
                ? Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Row(children: [marca, const Spacer(), accion]),
                      ),
                      Row(children: [for (var i = 0; i < secciones.length; i++) Expanded(child: _enlace(i))]),
                    ],
                  )
                : Row(
                    children: [
                      marca,
                      const Spacer(),
                      for (var i = 0; i < secciones.length; i++) _enlace(i),
                      const SizedBox(width: 16),
                      accion,
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}
