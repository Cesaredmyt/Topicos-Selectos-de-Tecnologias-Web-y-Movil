import 'dart:math';

import 'package:flutter/material.dart';

import '../tema.dart';

// Caritas de perro y gato dibujadas con código. Para "otro" se usa una huella.
class CaraMascota extends StatelessWidget {
  final String especie;
  final double tamano;

  const CaraMascota({super.key, required this.especie, this.tamano = 48});

  @override
  Widget build(BuildContext context) {
    if (especie != 'perro' && especie != 'gato') {
      return Icon(Icons.pets, size: tamano, color: Colores.acentoClaro);
    }
    return CustomPaint(size: Size.square(tamano), painter: _Cara(especie));
  }
}

class _Cara extends CustomPainter {
  final String especie;

  const _Cara(this.especie);

  static const _oscuro = Color(0xFF3B2A20);
  static const _rosa = Color(0xFFF28B93);

  @override
  void paint(Canvas canvas, Size size) {
    // Se dibuja en una cuadrícula de 100 x 100 y se escala al tamaño pedido.
    canvas.scale(size.width / 100);
    especie == 'perro' ? _perro(canvas) : _gato(canvas);
  }

  Paint _color(Color color) => Paint()..color = color;

  Paint _linea(double ancho) => Paint()
    ..color = _oscuro
    ..style = PaintingStyle.stroke
    ..strokeWidth = ancho
    ..strokeCap = StrokeCap.round;

  void _ovalo(Canvas canvas, double x, double y, double ancho, double alto, Color color, [double giro = 0]) {
    canvas.save();
    canvas.translate(x, y);
    canvas.rotate(giro);
    canvas.drawOval(Rect.fromCenter(center: Offset.zero, width: ancho, height: alto), _color(color));
    canvas.restore();
  }

  void _ojos(Canvas canvas, double y) {
    for (final x in [36.0, 64.0]) {
      canvas.drawCircle(Offset(x, y), 5.5, _color(_oscuro));
      canvas.drawCircle(Offset(x + 1.8, y - 1.8), 1.8, _color(Colors.white));
    }
  }

  void _boca(Canvas canvas, double y) {
    canvas.drawArc(Rect.fromLTWH(40, y - 6, 10, 10), 0, pi, false, _linea(2.4));
    canvas.drawArc(Rect.fromLTWH(50, y - 6, 10, 10), 0, pi, false, _linea(2.4));
  }

  void _perro(Canvas canvas) {
    const orejas = Color(0xFFA9672F);
    _ovalo(canvas, 50, 55, 70, 70, const Color(0xFFE9A860));
    _ovalo(canvas, 17, 48, 24, 50, orejas, 0.35);
    _ovalo(canvas, 83, 48, 24, 50, orejas, -0.35);
    _ovalo(canvas, 50, 70, 42, 32, const Color(0xFFFFF1DE));
    _ojos(canvas, 47);
    _ovalo(canvas, 50, 86, 12, 14, _rosa);
    _boca(canvas, 76);
    _ovalo(canvas, 50, 63, 16, 11, _oscuro);
  }

  void _gato(Canvas canvas) {
    const pelo = Color(0xFF9AA8B8);
    for (final lado in [1.0, -1.0]) {
      double x(double valor) => lado == 1 ? valor : 100 - valor;
      canvas.drawPath(Path()..addPolygon([Offset(x(14), 52), Offset(x(17), 8), Offset(x(46), 28)], true), _color(pelo));
      canvas.drawPath(Path()..addPolygon([Offset(x(21), 38), Offset(x(22), 19), Offset(x(36), 29)], true),
          _color(const Color(0xFFF7C5C9)));
    }
    _ovalo(canvas, 50, 57, 76, 66, pelo);
    _ovalo(canvas, 50, 71, 34, 24, const Color(0xFFF4F6F8));
    _ojos(canvas, 52);
    canvas.drawPath(Path()..addPolygon(const [Offset(45, 63), Offset(55, 63), Offset(50, 69)], true), _color(_rosa));
    _boca(canvas, 74);
    for (final lado in [1.0, -1.0]) {
      double x(double valor) => lado == 1 ? valor : 100 - valor;
      canvas.drawLine(Offset(x(30), 68), Offset(x(5), 64), _linea(1.6));
      canvas.drawLine(Offset(x(30), 74), Offset(x(6), 77), _linea(1.6));
    }
  }

  @override
  bool shouldRepaint(_Cara anterior) => anterior.especie != especie;
}
