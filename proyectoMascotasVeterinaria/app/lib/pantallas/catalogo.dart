import 'dart:async';

import 'package:flutter/material.dart';

import '../modelos/producto.dart';
import '../servicios/api_mascotas.dart';
import '../tema.dart';
import '../widgets/dibujos.dart';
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

  Timer? _espera;

  @override
  void dispose() {
    _espera?.cancel();
    _busqueda.dispose();
    super.dispose();
  }

  // Busca mientras se escribe: espera una pausa corta para no pedir una vez por cada letra.
  void _alEscribir(String _) {
    _espera?.cancel();
    _espera = Timer(const Duration(milliseconds: 300), _buscar);
    setState(() {}); // para mostrar u ocultar la X de borrar
  }

  void _borrar() {
    _espera?.cancel();
    _busqueda.clear();
    _buscar();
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
        TextField(
          controller: _busqueda,
          onChanged: _alEscribir,
          style: const TextStyle(fontSize: 14.7),
          decoration: decoracionCampo(
            pista: 'Buscar producto por nombre',
            prefijo: const Icon(Icons.search, size: 20, color: Colores.acento),
            radio: 16,
          ).copyWith(
            suffixIcon: _busqueda.text.isEmpty
                ? null
                : IconButton(tooltip: 'Borrar', onPressed: _borrar, icon: const Icon(Icons.close, size: 18)),
          ),
        ),
        const SizedBox(height: 20),
        FutureBuilder<List<Producto>>(
          future: _productos,
          builder: (context, estado) {
            // El círculo solo la primera vez: al escribir se deja la lista anterior para que no parpadee.
            if (estado.connectionState != ConnectionState.done && !estado.hasData) {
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
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18), side: const BorderSide(color: Colores.borde)),
      child: InkWell(
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => DetalleProducto(id: producto.id))),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            PortadaProducto(producto: producto, alto: 96),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
              Text(
                '${mayuscula(producto.categoria)} · ${mayuscula(producto.especie)}',
                style: const TextStyle(fontSize: 12, color: Colores.suave),
              ),
              const SizedBox(height: 6),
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
          ],
        ),
      ),
    );
  }
}

// La parte de arriba de un producto: el icono de su categoría y la carita de la especie.
class PortadaProducto extends StatelessWidget {
  final Producto producto;
  final double alto;

  const PortadaProducto({super.key, required this.producto, required this.alto});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: alto,
      color: Colores.acentoSuave,
      child: Stack(
        children: [
          Center(child: Icon(iconoDeCategoria(producto.categoria), size: alto * 0.42, color: Colores.acento)),
          Positioned(
            right: 10,
            bottom: 8,
            child: CircleAvatar(
              radius: 18,
              backgroundColor: Colores.fondo,
              child: CaraMascota(especie: producto.especie, tamano: 26),
            ),
          ),
        ],
      ),
    );
  }
}
