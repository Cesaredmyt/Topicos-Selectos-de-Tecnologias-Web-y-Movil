import 'package:flutter/material.dart';

import '../tema.dart';

// Avisos que se repiten en varias pantallas: aviso flotante, ventana con mensaje y ventana de carga.

void mostrarAviso(BuildContext context, String texto, {bool ok = true}) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      behavior: SnackBarBehavior.floating,
      backgroundColor: Colores.fondo,
      width: 360,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: const BorderSide(color: Colores.borde)),
      content: Row(
        children: [
          Icon(ok ? Icons.check_circle : Icons.warning_amber_rounded, color: ok ? Colores.ok : Colores.aviso),
          const SizedBox(width: 10),
          Expanded(child: Text(texto, style: const TextStyle(color: Colores.texto))),
        ],
      ),
    ),
  );
}

Future<void> mostrarModal(BuildContext context, IconData icono, Color color, String titulo, String texto) {
  return showDialog<void>(
    context: context,
    builder: (contexto) => AlertDialog(
      icon: Icon(icono, color: color, size: 44),
      title: Text(titulo, textAlign: TextAlign.center, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600)),
      content: Text(texto, textAlign: TextAlign.center),
      actionsAlignment: MainAxisAlignment.center,
      actions: [
        FilledButton(
          onPressed: () => Navigator.pop(contexto),
          style: FilledButton.styleFrom(
            backgroundColor: Colores.acento,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
          child: const Text('Entendido'),
        ),
      ],
    ),
  );
}

// Se cierra con Navigator.pop(context) cuando termina la petición.
void mostrarCarga(BuildContext context, String titulo, String texto) {
  showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => PopScope(
      canPop: false,
      child: AlertDialog(
        title: Text(titulo, textAlign: TextAlign.center, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(texto),
            const SizedBox(height: 16),
            const CircularProgressIndicator(color: Colores.acento),
          ],
        ),
      ),
    ),
  );
}
