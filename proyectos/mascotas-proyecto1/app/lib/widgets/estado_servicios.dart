import 'package:flutter/material.dart';

import '../tema.dart';

enum EstadoServicio { pendiente, revisando, ok, mal }

// Barra de estado: dice en palabras si todo funciona, con las pastillas «Pedidos» y «Recomendar»
// y el botón «Revisar servicios».
class EstadoServicios extends StatelessWidget {
  final Map<String, EstadoServicio> estados;
  final bool revisando;
  final VoidCallback alRevisar;

  const EstadoServicios({super.key, required this.estados, required this.revisando, required this.alRevisar});

  @override
  Widget build(BuildContext context) {
    final pedidos = estados['pedidos'] ?? EstadoServicio.pendiente;
    final recomendar = estados['recomendar'] ?? EstadoServicio.pendiente;
    final sinPedidos = pedidos == EstadoServicio.mal;
    final sinRecomendar = recomendar == EstadoServicio.mal;
    final todoBien = pedidos == EstadoServicio.ok && recomendar == EstadoServicio.ok;

    final (icono, color, fondo, borde, titulo, detalle) = sinPedidos && sinRecomendar
        ? (Icons.error_outline, Colores.error, Colores.errorFondo, Colores.errorBorde, 'Sin conexión con los servicios',
            'Por ahora no se puede consultar ni ver el catálogo.')
        : sinRecomendar
            ? (Icons.warning_amber_rounded, Colores.aviso, Colores.avisoFondo, Colores.avisoBorde, 'Recomendar no responde',
                'No se pueden pedir recomendaciones nuevas. El catálogo y los folios sí funcionan.')
            : sinPedidos
                ? (Icons.warning_amber_rounded, Colores.aviso, Colores.avisoFondo, Colores.avisoBorde, 'Pedidos no responde',
                    'Puedes pedir recomendaciones, pero no registrar, buscar folios ni ver el catálogo.')
                : todoBien
                    ? (Icons.check_circle_outline, Colores.ok, Colores.fondo, Colores.borde, 'Todo está funcionando',
                        'Puedes consultar, registrar y ver el catálogo.')
                    : (Icons.sync, Colores.suave, Colores.fondo, Colores.borde, 'Revisando los servicios…', 'Un momento.');

    final resumen = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icono, color: color, size: 28),
        const SizedBox(width: 12),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(titulo, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
              Text(detalle, style: const TextStyle(fontSize: 12.5, color: Colores.suave)),
            ],
          ),
        ),
      ],
    );

    final controles = Wrap(
      spacing: 8,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        _Pastilla(texto: 'Pedidos', estado: pedidos),
        _Pastilla(texto: 'Recomendar', estado: recomendar),
        TextButton.icon(
          onPressed: revisando ? null : alRevisar,
          icon: const Icon(Icons.refresh, size: 17),
          label: const Text('Revisar servicios'),
          style: TextButton.styleFrom(
            foregroundColor: Colores.acentoOscuro,
            textStyle: const TextStyle(fontSize: 12.8, fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );

    // El mensaje solo se muestra cuando algo falla; si no, bastan las pastillas.
    if (!sinPedidos && !sinRecomendar) {
      return Align(alignment: Alignment.centerRight, child: controles);
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(color: fondo, border: Border.all(color: borde), borderRadius: BorderRadius.circular(18)),
      child: LayoutBuilder(
        builder: (context, medidas) => medidas.maxWidth >= 760
            ? Row(children: [Expanded(child: resumen), const SizedBox(width: 16), controles])
            : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [resumen, const SizedBox(height: 10), controles]),
      ),
    );
  }
}

class _Pastilla extends StatelessWidget {
  final String texto;
  final EstadoServicio estado;

  const _Pastilla({required this.texto, required this.estado});

  @override
  Widget build(BuildContext context) {
    final (fondo, borde, color) = switch (estado) {
      EstadoServicio.ok => (Colores.okFondo, Colores.okBorde, Colores.ok),
      EstadoServicio.mal => (Colores.errorFondo, Colores.errorBorde, Colores.error),
      _ => (Colores.seccion, Colores.borde, Colores.suave),
    };
    final punto = switch (estado) {
      EstadoServicio.ok => Colores.ok,
      EstadoServicio.mal => Colores.error,
      _ => Colores.bordeFuerte,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 6),
      decoration: BoxDecoration(
        color: fondo,
        border: Border.all(color: borde),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(width: 8, height: 8, decoration: BoxDecoration(color: punto, shape: BoxShape.circle)),
          const SizedBox(width: 7),
          Text(texto, style: TextStyle(fontSize: 12.8, fontWeight: FontWeight.w600, color: color)),
        ],
      ),
    );
  }
}
