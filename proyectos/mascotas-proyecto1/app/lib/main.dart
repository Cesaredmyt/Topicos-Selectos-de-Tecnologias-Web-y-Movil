import 'package:flutter/material.dart';

import 'pantallas/atencion.dart';
import 'pantallas/catalogo.dart';
import 'servicios/api_mascotas.dart';
import 'tema.dart';
import 'widgets/avisos.dart';
import 'widgets/barra_superior.dart';
import 'widgets/caja_pagina.dart';
import 'widgets/estado_servicios.dart';

void main() {
  runApp(const AppMascotas());
}

class AppMascotas extends StatelessWidget {
  const AppMascotas({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Mascotas',
      debugShowCheckedModeBanner: false,
      theme: crearTema(),
      home: const Inicio(),
    );
  }
}

const _secciones = [
  (Icons.medical_services_outlined, 'Atención'),
  (Icons.storefront_outlined, 'Catálogo'),
];

class Inicio extends StatefulWidget {
  const Inicio({super.key});

  @override
  State<Inicio> createState() => _InicioState();
}

class _InicioState extends State<Inicio> {
  int _pestana = 0;
  Map<String, EstadoServicio> _servicios = {};
  Map<String, bool> _modeloListo = {};
  bool _revisando = false;
  final _desplazamiento = ScrollController();

  @override
  void initState() {
    super.initState();
    _revisarServicios();
  }

  @override
  void dispose() {
    _desplazamiento.dispose();
    super.dispose();
  }

  // Cada sección empieza desde arriba.
  void _irA(int seccion) {
    setState(() => _pestana = seccion);
    if (_desplazamiento.hasClients) _desplazamiento.jumpTo(0);
  }

  Future<Map<String, dynamic>?> _salud(String servicio) async {
    try {
      return await pedirSalud(servicio);
    } on ErrorApi {
      return null;
    }
  }

  Future<void> _revisarServicios({bool avisar = false}) async {
    setState(() {
      _revisando = true;
      _servicios = {'pedidos': EstadoServicio.revisando, 'recomendar': EstadoServicio.revisando};
    });
    final pedidos = _salud('pedidos');
    final recomendar = _salud('recomendar');
    await Future<void>.delayed(const Duration(milliseconds: 700)); // para que se alcance a ver que revisa
    final saludPedidos = await pedidos;
    final saludRecomendar = await recomendar;
    if (!mounted) return;

    setState(() {
      _revisando = false;
      _servicios = {
        'pedidos': saludPedidos != null ? EstadoServicio.ok : EstadoServicio.mal,
        'recomendar': saludRecomendar != null ? EstadoServicio.ok : EstadoServicio.mal,
      };
      // El selector de modelos se ajusta a los que recomendar tiene instalados.
      _modeloListo = {
        for (final modelo in (saludRecomendar?['modelos'] as List<dynamic>? ?? []))
          (modelo as Map<String, dynamic>)['id'] as String: modelo['listo'] as bool,
      };
    });

    if (avisar) {
      final caidos = [
        if (saludPedidos == null) 'Pedidos',
        if (saludRecomendar == null) 'Recomendar',
      ];
      mostrarAviso(context, caidos.isEmpty ? 'Los dos servicios responden' : 'No responde: ${caidos.join(' y ')}', ok: caidos.isEmpty);
    }
  }

  @override
  Widget build(BuildContext context) {
    final pantallas = [
      Atencion(modeloListo: _modeloListo),
      const Catalogo(),
    ];
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // La barra se queda fija; lo demás se desplaza.
            BarraSuperior(secciones: _secciones, elegida: _pestana, alElegir: _irA),
            Expanded(
              child: SingleChildScrollView(
                controller: _desplazamiento,
                child: Column(
                  children: [
                    CajaPagina(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          EstadoServicios(
                            estados: _servicios,
                            revisando: _revisando,
                            alRevisar: () => _revisarServicios(avisar: true),
                          ),
                          const SizedBox(height: 18),
                          // Visibility con maintainState: al cambiar de sección no se pierde lo escrito.
                          for (var i = 0; i < pantallas.length; i++)
                            Visibility(visible: _pestana == i, maintainState: true, child: pantallas[i]),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
