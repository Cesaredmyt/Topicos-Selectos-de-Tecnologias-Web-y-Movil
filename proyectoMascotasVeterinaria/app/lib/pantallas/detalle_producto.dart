import 'package:flutter/material.dart';

import '../modelos/producto.dart';
import '../servicios/api_mascotas.dart';
import '../tema.dart';
import '../widgets/caja_pagina.dart';
import 'catalogo.dart';

class DetalleProducto extends StatefulWidget {
  final int id;

  const DetalleProducto({super.key, required this.id});

  @override
  State<DetalleProducto> createState() => _DetalleProductoState();
}

class _DetalleProductoState extends State<DetalleProducto> {
  // Se guarda el Future para que no se vuelva a pedir cada vez que se redibuja la pantalla.
  late final Future<Producto> _producto = obtenerProducto(widget.id);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          child: CajaPagina(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextButton.icon(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.arrow_back, size: 18),
                  label: const Text('Volver al catálogo'),
                  style: TextButton.styleFrom(foregroundColor: Colores.acentoOscuro),
                ),
                const SizedBox(height: 8),
                FutureBuilder<Producto>(
                  future: _producto,
                  builder: (context, estado) {
                    if (estado.connectionState != ConnectionState.done) {
                      return const Padding(
                        padding: EdgeInsets.symmetric(vertical: 60),
                        child: Center(child: CircularProgressIndicator(color: Colores.acento)),
                      );
                    }
                    if (estado.hasError) {
                      return Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: Colores.errorFondo,
                          border: Border.all(color: Colores.errorBorde),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text('${estado.error}', style: const TextStyle(color: Colores.error)),
                      );
                    }
                    return _Contenido(producto: estado.data!);
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Contenido extends StatelessWidget {
  final Producto producto;

  const _Contenido({required this.producto});

  @override
  Widget build(BuildContext context) {
    final agotado = producto.existencias == 0;
    return Container(
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Colores.fondo,
        border: Border.all(color: Colores.borde),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PortadaProducto(producto: producto, alto: 160),
          Padding(
            padding: const EdgeInsets.all(22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(producto.nombre, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, letterSpacing: -0.3)),
                const SizedBox(height: 8),
                Text(
                  '\$${producto.precio.toStringAsFixed(2)}',
                  style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: Colores.acentoOscuro),
                ),
                const SizedBox(height: 10),
                Text(producto.descripcion, style: const TextStyle(fontSize: 14.7)),
                const SizedBox(height: 18),
                _Fila(etiqueta: 'Categoría', valor: mayuscula(producto.categoria)),
                _Fila(etiqueta: 'Para', valor: mayuscula(producto.especie)),
                _Fila(
                  etiqueta: 'Existencias',
                  valor: agotado ? 'Sin existencias por ahora' : '${producto.existencias}',
                  color: agotado ? Colores.error : null,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Fila extends StatelessWidget {
  final String etiqueta;
  final String valor;
  final Color? color;

  const _Fila({required this.etiqueta, required this.valor, this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: const BoxDecoration(border: Border(top: BorderSide(color: Colores.borde))),
      child: Row(
        children: [
          SizedBox(width: 110, child: Text(etiqueta, style: const TextStyle(fontSize: 13.6, color: Colores.suave))),
          Expanded(child: Text(valor, style: TextStyle(fontSize: 14.4, fontWeight: FontWeight.w600, color: color))),
        ],
      ),
    );
  }
}
