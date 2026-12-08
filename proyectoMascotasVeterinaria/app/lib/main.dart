import 'package:flutter/material.dart';

import 'pantallas/atencion.dart';
import 'pantallas/catalogo.dart';
import 'pantallas/chat_asistente.dart';
import 'pantallas/folios.dart';
import 'servicios/api_mascotas.dart';
import 'tema.dart';
import 'widgets/barra_superior.dart';
import 'widgets/caja_pagina.dart';
import 'widgets/encabezado.dart';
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
  (Icons.confirmation_number_outlined, 'Folios'),
  (Icons.chat_bubble_outline, 'Asistente'),
];

const _titulos = [
  ('Atención veterinaria', 'Consulta qué tan pronto necesita atención tu mascota.'),
  ('Catálogo', 'Alimento, antipulgas, arena, juguetes y kits para perro y gato.'),
  ('Folios', 'Las solicitudes registradas, las más recientes primero.'),
  ('Asistente', 'Resuelve dudas de la clínica, tu folio y el catálogo.'),
];

class Inicio extends StatefulWidget {
  const Inicio({super.key});

  @override
  State<Inicio> createState() => _InicioState();
}

class _InicioState extends State<Inicio> {
  int _pestana = 0;
  Map<String, EstadoServicio> _servicios = {};
  Map<String, Map<String, dynamic>?> _datosServicios = {};
  Map<String, bool> _modeloListo = {};
  bool _revisando = false;
  final _desplazamiento = ScrollController();
  final _atencion = GlobalKey<AtencionState>();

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

  // La ventana con el detalle de cada servicio.
  void _verServicios() {
    showDialog<void>(
      context: context,
      builder: (contexto) => StatefulBuilder(
        builder: (contexto, redibujar) => AlertDialog(
          title: const Text('Estado de los servicios', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          content: DetalleServicios(estados: _servicios, datos: _datosServicios),
          actions: [
            TextButton.icon(
              onPressed: _revisando
                  ? null
                  : () async {
                      final revision = _revisarServicios();
                      redibujar(() {});
                      await revision;
                      if (contexto.mounted) redibujar(() {});
                    },
              icon: const Icon(Icons.refresh, size: 18),
              label: const Text('Revisar servicios'),
            ),
            FilledButton(onPressed: () => Navigator.pop(contexto), child: const Text('Cerrar')),
          ],
        ),
      ),
    );
  }

  Future<void> _revisarServicios() async {
    setState(() {
      _revisando = true;
      _servicios = {
        'pedidos': EstadoServicio.revisando,
        'recomendar': EstadoServicio.revisando,
        'asistente': EstadoServicio.revisando,
      };
    });
    final pedidos = _salud('pedidos');
    final recomendar = _salud('recomendar');
    final asistente = _salud('asistente');
    await Future<void>.delayed(const Duration(milliseconds: 700)); // para que se alcance a ver que revisa
    final saludPedidos = await pedidos;
    final saludRecomendar = await recomendar;
    final saludAsistente = await asistente;
    if (!mounted) return;

    setState(() {
      _revisando = false;
      _datosServicios = {'pedidos': saludPedidos, 'recomendar': saludRecomendar, 'asistente': saludAsistente};
      _servicios = {
        'pedidos': saludPedidos != null ? EstadoServicio.ok : EstadoServicio.mal,
        'recomendar': saludRecomendar != null ? EstadoServicio.ok : EstadoServicio.mal,
        'asistente': saludAsistente != null ? EstadoServicio.ok : EstadoServicio.mal,
      };
      // El selector de modelos se ajusta a los que recomendar tiene instalados.
      _modeloListo = {
        for (final modelo in (saludRecomendar?['modelos'] as List<dynamic>? ?? []))
          (modelo as Map<String, dynamic>)['id'] as String: modelo['listo'] as bool,
      };
    });
  }

  @override
  Widget build(BuildContext context) {
    final pantallas = [
      Atencion(key: _atencion, modeloListo: _modeloListo),
      const Catalogo(),
    ];
    return Scaffold(
      // Siempre a la vista en Atención, para no bajar hasta el final del formulario.
      floatingActionButton: _pestana == 0
          ? FloatingActionButton.extended(
              onPressed: () => _atencion.currentState?.consultar(),
              icon: const Icon(Icons.search),
              label: const Text('Ver recomendación', style: TextStyle(fontWeight: FontWeight.w700)),
              backgroundColor: Colores.acento,
              foregroundColor: Colors.white,
            )
          : null,
      body: SafeArea(
        child: Column(
          children: [
            // La barra se queda fija; lo demás se desplaza.
            BarraSuperior(
              secciones: _secciones,
              elegida: _pestana,
              alElegir: _irA,
              accion: BotonServicios(estados: _servicios, alTocar: _verServicios),
            ),
            Expanded(
              child: SingleChildScrollView(
                controller: _desplazamiento,
                child: Column(
                  children: [
                    Encabezado(titulo: _titulos[_pestana].$1, texto: _titulos[_pestana].$2),
                    CajaPagina(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Visibility con maintainState: al cambiar de sección no se pierde lo escrito.
                          for (var i = 0; i < pantallas.length; i++)
                            Visibility(visible: _pestana == i, maintainState: true, child: pantallas[i]),
                          // Folios se vuelve a crear cada vez que se entra, para traer los nuevos.
                          if (_pestana == 2) const Folios(),
                          Visibility(visible: _pestana == 3, maintainState: true, child: ChatAsistente(alIrAAtencion: () => _irA(0))),
                          // Espacio para que el botón flotante no tape lo último.
                          if (_pestana == 0) const SizedBox(height: 64),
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
