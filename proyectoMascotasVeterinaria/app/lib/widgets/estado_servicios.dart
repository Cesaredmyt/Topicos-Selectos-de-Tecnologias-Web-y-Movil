import 'package:flutter/material.dart';

import '../tema.dart';

enum EstadoServicio { pendiente, revisando, ok, mal }

Color _colorDe(EstadoServicio estado) => switch (estado) {
      EstadoServicio.ok => Colores.ok,
      EstadoServicio.mal => Colores.error,
      _ => Colores.pista,
    };

// El botón pequeño de la barra: un punto de color que resume cómo están los servicios.
class BotonServicios extends StatelessWidget {
  final Map<String, EstadoServicio> estados;
  final VoidCallback alTocar;

  const BotonServicios({super.key, required this.estados, required this.alTocar});

  @override
  Widget build(BuildContext context) {
    final valores = estados.values;
    final resumen = valores.contains(EstadoServicio.mal)
        ? EstadoServicio.mal
        : valores.isNotEmpty && valores.every((e) => e == EstadoServicio.ok)
            ? EstadoServicio.ok
            : EstadoServicio.revisando;
    return Tooltip(
      message: 'Estado de los servicios',
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: alTocar,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(color: Colores.fondo, borderRadius: BorderRadius.circular(999)),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.circle, size: 9, color: _colorDe(resumen)),
              const SizedBox(width: 6),
              const Text('Servicios',
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: Colores.acentoOscuro)),
            ],
          ),
        ),
      ),
    );
  }
}

// Lo que se ve dentro de la ventana: qué hace cada servicio y qué reporta.
class DetalleServicios extends StatelessWidget {
  final Map<String, EstadoServicio> estados;
  final Map<String, Map<String, dynamic>?> datos; // lo que contesta /salud/<servicio>

  const DetalleServicios({super.key, required this.estados, required this.datos});

  String _detallePedidos() {
    final d = datos['pedidos'];
    if (d == null) return 'No se puede registrar, ver folios ni el catálogo.';
    final base = d['base_de_datos'] == 'postgresql' ? 'PostgreSQL' : 'SQLite';
    return 'Base de datos $base · ${d['productos']} productos';
  }

  String _detalleRecomendar() {
    final d = datos['recomendar'];
    if (d == null) return 'No se pueden pedir recomendaciones nuevas.';
    final nombres = [
      for (final m in d['modelos'] as List<dynamic>)
        if ((m as Map<String, dynamic>)['listo'] == true) m['nombre'],
    ];
    return 'Modelos listos: ${nombres.join(', ')}';
  }

  String _detalleAsistente() {
    final d = datos['asistente'];
    if (d == null) return 'El chat no puede contestar; lo demás sigue funcionando.';
    return '${d['documentos']} documentos en el índice (${d['trozos']} trozos)';
  }

  Widget _servicio(String clave, String nombre, String funcion, String detalle) {
    final estado = estados[clave] ?? EstadoServicio.pendiente;
    final (texto, revisado) = switch (estado) {
      EstadoServicio.ok => ('En línea', true),
      EstadoServicio.mal => ('Sin respuesta', true),
      _ => ('Revisando', false),
    };
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.circle, size: 10, color: _colorDe(estado)),
              const SizedBox(width: 8),
              Expanded(child: Text(nombre, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800))),
              Text(texto, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: _colorDe(estado))),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(left: 18, top: 3),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(funcion, style: const TextStyle(fontSize: 13)),
                Text(revisado ? detalle : 'Un momento…', style: const TextStyle(fontSize: 12.5, color: Colores.suave)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 360,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _servicio('pedidos', 'Pedidos', 'Catálogo, solicitudes y folios', _detallePedidos()),
          const Divider(height: 1, color: Colores.borde),
          _servicio('recomendar', 'Recomendar', 'Modelos y reglas de seguridad', _detalleRecomendar()),
          const Divider(height: 1, color: Colores.borde),
          _servicio('asistente', 'Asistente', 'Chat: intenciones y documentos', _detalleAsistente()),
        ],
      ),
    );
  }
}
