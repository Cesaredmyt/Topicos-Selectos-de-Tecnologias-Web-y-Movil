import 'package:flutter_test/flutter_test.dart';
import 'package:mascotas_app/modelos/caso.dart';
import 'package:mascotas_app/modelos/producto.dart';
import 'package:mascotas_app/modelos/recomendacion.dart';

void main() {
  const caso = Caso(
    especie: 'perro',
    edadMeses: 36,
    sintoma: 'picazon',
    horasSintoma: 30,
    comeYToma: false,
    sangradoConvulsion: false,
    vacunasAlDia: true,
    medicacion: 'sin_medicacion',
  );

  test('Caso arma el JSON con booleanos como 0/1', () {
    final json = caso.toJson();

    expect(json.length, 8);
    expect(json['come_y_toma'], 0);
    expect(json['vacunas_al_dia'], 1);
  });

  test('Caso agrega el modelo elegido solo si se pide', () {
    expect(caso.toJson().containsKey('modelo'), false);
    expect(caso.toJson(modelo: 'red')['modelo'], 'red');
  });

  test('Recomendacion lee nivel, corrección, ranking y proceso', () {
    final recomendacion = Recomendacion.fromJson({
      'nivel': 'prioritaria',
      'confianza': 0.059,
      'corregido_por_reglas': true,
      'preferido_por_modelo': 'normal',
      'motivo': 'las reglas de seguridad subieron el nivel',
      'modelo_nombre': 'Random Forest',
      'razones_reglas': ['más de 24 horas sin comer ni tomar agua'],
      'ranking': [
        {'nivel': 'normal', 'confianza': 0.941},
        {'nivel': 'prioritaria', 'confianza': 0.059},
      ],
      'proceso': [
        {'paso': 1, 'titulo': 'Caso recibido', 'detalle': '...'},
      ],
    });

    expect(recomendacion.corregidoPorReglas, true);
    expect(recomendacion.ranking.length, 2);
    expect(recomendacion.proceso.single.numero, 1);
    expect(recomendacion.registrada, false);
    expect(descripcionNivel[recomendacion.nivel], isNotNull);
  });

  test('Recomendacion con plan B llega sin ranking ni proceso pero con folio', () {
    final recomendacion = Recomendacion.fromJson({
      'folio': 'MAS-4F2A',
      'nivel': 'urgente',
      'confianza': 0.0,
      'corregido_por_reglas': false,
      'plan_b': true,
      'recorrido': ['gateway', 'pedidos', 'recomendar (sin respuesta)'],
    });

    expect(recomendacion.registrada, true);
    expect(recomendacion.planB, true);
    expect(recomendacion.ranking, isEmpty);
    expect(recomendacion.recorrido.length, 3);
  });

  test('Producto lee el precio aunque llegue entero', () {
    final producto = Producto.fromJson({
      'id': 1,
      'nombre': 'Pelota',
      'categoria': 'juguete',
      'especie': 'perro',
      'precio': 59,
      'existencias': 3,
      'descripcion': 'Pelota de goma',
    });

    expect(producto.precio, 59.0);
  });
}
