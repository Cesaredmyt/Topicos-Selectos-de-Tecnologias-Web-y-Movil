import 'package:flutter/material.dart';

import '../modelos/producto.dart';
import '../servicios/api_mascotas.dart';
import '../tema.dart';
import '../widgets/rejilla.dart';
import 'detalle_producto.dart';

IconData iconoDeCategoria(String categoria) => switch (categoria) {
      'alimento' => Icons.restaurant,
      'antipulgas' => Icons.pest_control,
      'arena' => Icons.cleaning_services,
      'juguete' => Icons.toys,
      'kit' => Icons.inventory_2,
      _ => Icons.pets,
    };

String mayuscula(String texto) => texto.isEmpty ? texto : texto[0].toUpperCase() + texto.substring(1);

class Catalogo extends StatefulWidget {
  const Catalogo({super.key});

  @override
  State<Catalogo> createState() => _CatalogoState();
}

class _CatalogoState extends State<Catalogo> {
  final _busqueda = TextEditingController();
  late Future<List<Producto>> _productos = listarProductos('');

  @override
  void dispose() {
    _busqueda.dispose();
    super.dispose();
  }

  void _buscar() {
    // Con llaves: setState no acepta que el cuerpo devuelva un Future.
    setState(() {
      _productos = listarProductos(_busqueda.text.trim());
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _busqueda,
                onSubmitted: (_) => _buscar(),
                style: const TextStyle(fontSize: 14.7),
                decoration: decoracionCampo(
                  pista: 'Buscar producto (alimento, arena, juguete…)',
                  prefijo: const Icon(Icons.search, size: 20, color: Colores.acento),
                  radio: 16,
                ),
              ),
            ),
            const SizedBox(width: 8),
            FilledButton(
              onPressed: _buscar,
              style: FilledButton.styleFrom(
                backgroundColor: Colores.acento,
                padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 19),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
              child: const Text('Buscar'),
            ),
          ],
        ),
        const SizedBox(height: 20),
        FutureBuilder<List<Producto>>(
          future: _productos,
          builder: (context, estado) {
            if (estado.connectionState != ConnectionState.done) {
              return const Padding(
                padding: EdgeInsets.symmetric(vertical: 60),
                child: Center(child: CircularProgressIndicator(color: Colores.acento)),
              );
            }
            if (estado.hasError) {
              return _Mensaje(
                icono: Icons.cloud_off,
                titulo: 'No se pudo cargar el catálogo',
                texto: '${estado.error}',
                boton: OutlinedButton(onPressed: _buscar, child: const Text('Reintentar')),
              );
            }
            final productos = estado.data!;
            if (productos.isEmpty) {
              return const _Mensaje(
                icono: Icons.search_off,
                titulo: 'Sin resultados',
                texto: 'No hay productos con ese nombre.',
              );
            }
            return Rejilla(
              anchoMinimo: 250,
              hijos: [for (final producto in productos) _TarjetaProducto(producto: producto)],
            );
          },
        ),
      ],
    );
  }
}

class _Mensaje extends StatelessWidget {
  final IconData icono;
  final String titulo;
  final String texto;
  final Widget? boton;

  const _Mensaje({required this.icono, required this.titulo, required this.texto, this.boton});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 20),
      decoration: BoxDecoration(
        color: Colores.fondo,
        border: Border.all(color: Colores.borde),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        children: [
          Icon(icono, size: 34, color: Colores.bordeFuerte),
          const SizedBox(height: 10),
          Text(titulo, style: const TextStyle(fontSize: 14.4, fontWeight: FontWeight.w600)),
          const SizedBox(height: 4),
          Text(texto, textAlign: TextAlign.center, style: const TextStyle(fontSize: 13.6, color: Colores.suave)),
          if (boton != null) ...[const SizedBox(height: 14), boton!],
        ],
      ),
    );
  }
}

class _TarjetaProducto extends StatelessWidget {
  final Producto producto;

  const _TarjetaProducto({required this.producto});

  @override
  Widget build(BuildContext context) {
    final agotado = producto.existencias == 0;
    return Material(
      color: Colores.fondo,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: const BorderSide(color: Colores.borde)),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => DetalleProducto(id: producto.id))),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(iconoDeCategoria(producto.categoria), size: 20, color: Colores.acento),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '${mayuscula(producto.categoria)} · ${mayuscula(producto.especie)}',
                      style: const TextStyle(fontSize: 12, color: Colores.suave),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              // Alto mínimo de dos líneas para que las tarjetas queden parejas.
              ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 40),
                child: Text(
                  producto.nombre,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 14.7, height: 1.3, fontWeight: FontWeight.w600),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Text('\$${producto.precio.toStringAsFixed(2)}',
                      style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                  const Spacer(),
                  Text(
                    agotado ? 'Agotado' : '${producto.existencias} disponibles',
                    style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w500, color: agotado ? Colores.error : Colores.suave),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
