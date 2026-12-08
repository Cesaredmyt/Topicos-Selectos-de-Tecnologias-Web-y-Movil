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

  Widget _enlace(int i, {bool apilado = false}) {
    final activa = elegida == i;
    final color = activa ? Colores.acentoOscuro : Colores.pagina;
    return Semantics(
      button: true,
      selected: activa,
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: () => alElegir(i),
        child: Container(
          // Con cuatro secciones, en el celular cada una necesita ir más apretada.
          margin: const EdgeInsets.only(left: 4),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
          decoration: BoxDecoration(
            color: activa ? Colores.acentoSuave : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Flex(
            // En el celular el icono va arriba del nombre para que se lea completo.
            direction: apilado ? Axis.vertical : Axis.horizontal,
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(secciones[i].$1, size: 17, color: color),
              const SizedBox(width: 6, height: 3),
              Flexible(
                child: Text(
                  secciones[i].$2,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 13, fontWeight: activa ? FontWeight.w700 : FontWeight.w500, color: color),
                ),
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
                      Row(children: [for (var i = 0; i < secciones.length; i++) Expanded(child: _enlace(i, apilado: true))]),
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
