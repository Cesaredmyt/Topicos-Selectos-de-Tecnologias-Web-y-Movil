class Producto {
  final int id;
  final String nombre;
  final String categoria;
  final String especie;
  final double precio;
  final int existencias;
  final String descripcion;

  const Producto({
    required this.id,
    required this.nombre,
    required this.categoria,
    required this.especie,
    required this.precio,
    required this.existencias,
    required this.descripcion,
  });

  factory Producto.fromJson(Map<String, dynamic> json) => Producto(
        id: json['id'] as int,
        nombre: json['nombre'] as String,
        categoria: json['categoria'] as String,
        especie: json['especie'] as String,
        precio: (json['precio'] as num).toDouble(),
        existencias: json['existencias'] as int,
        descripcion: json['descripcion'] as String,
      );
}
