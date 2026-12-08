import 'dart:convert';

import 'package:flutter/material.dart';

import '../modelos/recomendacion.dart';
import '../tema.dart';
import 'dibujos.dart';

String _mayuscula(String texto) => texto.isEmpty ? texto : texto[0].toUpperCase() + texto.substring(1);

// Panel de la derecha: vacío al principio, con la recomendación después y con el folio al registrar.
class PanelResultado extends StatelessWidget {
  final Recomendacion? resultado;
  final bool registrando;
  final VoidCallback alRegistrar;
  final VoidCallback alLimpiar;

  const PanelResultado({
    super.key,
    required this.resultado,
    required this.registrando,
    required this.alRegistrar,
    required this.alLimpiar,
  });

  @override
  Widget build(BuildContext context) {
    final resultado = this.resultado;
    if (resultado == null) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 20),
        child: Center(
          child: Column(
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CaraMascota(especie: 'perro', tamano: 52),
                  SizedBox(width: 12),
                  CaraMascota(especie: 'gato', tamano: 52),
                ],
              ),
              SizedBox(height: 12),
              Text(
                'Aquí aparecerá la recomendación',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 14, color: Colores.suave),
              ),
            ],
          ),
        ),
      );
    }

    final estilo = estiloDeNivel(resultado.nivel);
    final planB = resultado.planB;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _Insignia(registrada: resultado.registrada, planB: planB),
        if (resultado.folio != null) ...[
          const SizedBox(height: 11),
          const Text('Folio', style: TextStyle(fontSize: 12.5, color: Colores.suave)),
          SelectableText(
            resultado.folio!,
            style: const TextStyle(fontSize: 25.6, fontWeight: FontWeight.w700, letterSpacing: 1.3),
          ),
        ],
        Container(
          width: double.infinity,
          margin: const EdgeInsets.symmetric(vertical: 16),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: estilo.fondo,
            border: Border.all(color: estilo.borde),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Nivel de atención', style: TextStyle(fontSize: 12.5, color: Colores.suave)),
              const SizedBox(height: 2),
              Row(
                children: [
                  Icon(estilo.icono, color: estilo.texto, size: 26),
                  const SizedBox(width: 8),
                  Text(
                    estilo.etiqueta,
                    style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: estilo.texto),
                  ),
                ],
              ),
              const SizedBox(height: 2),
              Text(descripcionNivel[resultado.nivel] ?? '', style: const TextStyle(fontSize: 13.6, color: Colores.texto)),
              const SizedBox(height: 12),
              if (planB)
                const Text('Sin evaluar por el modelo', style: TextStyle(fontSize: 12.5, color: Colores.suave))
              else ...[
                Text(
                  'Confianza del modelo en este nivel: ${(resultado.confianza * 100).round()}%',
                  style: const TextStyle(fontSize: 12.5, color: Colores.suave),
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: resultado.confianza,
                    minHeight: 7,
                    backgroundColor: Colors.white,
                    color: estilo.texto,
                  ),
                ),
              ],
            ],
          ),
        ),
        if (resultado.motivo.isNotEmpty) _Dato(etiqueta: 'Motivo: ', valor: resultado.motivo),
        if (resultado.modeloNombre != null) _Dato(etiqueta: 'Modelo usado: ', valor: resultado.modeloNombre!),
        if (planB || resultado.corregidoPorReglas)
          Container(
            width: double.infinity,
            margin: const EdgeInsets.symmetric(vertical: 14),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            decoration: BoxDecoration(
              color: Colores.avisoFondo,
              border: const Border(left: BorderSide(color: Colores.avisoBorde, width: 3)),
              borderRadius: const BorderRadius.only(topRight: Radius.circular(10), bottomRight: Radius.circular(10)),
            ),
            child: Text.rich(
              TextSpan(
                style: const TextStyle(fontSize: 13.6, color: Colores.aviso),
                children: planB
                    ? const [
                        TextSpan(
                          text: 'La solicitud se registró, pero sin la recomendación del modelo: el servicio '
                              'Recomendar no estuvo disponible y se asignó el nivel más alto por precaución.',
                        ),
                      ]
                    : [
                        const TextSpan(text: 'El modelo prefería '),
                        TextSpan(text: resultado.preferidoPorModelo, style: const TextStyle(fontWeight: FontWeight.w700)),
                        const TextSpan(text: ', pero las reglas de seguridad subieron el nivel'),
                        // Al consultar por folio no llegan las razones sueltas (ya vienen en «Motivo»).
                        if (resultado.razonesReglas.isNotEmpty) TextSpan(text: ': ${resultado.razonesReglas.join(', ')}'),
                        const TextSpan(text: '. El modelo sugiere, las reglas de seguridad deciden.'),
                      ],
              ),
            ),
          ),
        if (resultado.recorrido.isNotEmpty) _Recorrido(pasos: ['app', ...resultado.recorrido]),
        if (resultado.ranking.isNotEmpty)
          _Detalle(
            titulo: 'Ranking del modelo',
            hijo: _Barras(ranking: resultado.ranking, elegido: resultado.nivel),
          ),
        if (resultado.proceso.isNotEmpty)
          _Detalle(titulo: 'Proceso paso a paso', hijo: _Proceso(pasos: resultado.proceso, elegido: resultado.nivel)),
        _Detalle(
          titulo: 'JSON completo',
          hijo: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(13),
            decoration: BoxDecoration(
              color: Colores.fondo,
              border: Border.all(color: Colores.borde),
              borderRadius: BorderRadius.circular(10),
            ),
            child: SelectableText(
              const JsonEncoder.withIndent('  ').convert(resultado.crudo),
              style: const TextStyle(fontSize: 11.8, fontFamily: 'monospace'),
            ),
          ),
        ),
        const SizedBox(height: 14),
        const Text(
          'Esto es una orientación, no un diagnóstico. Ante la duda, acude con un veterinario.',
          style: TextStyle(fontSize: 12.5, color: Colores.suave),
        ),
        const SizedBox(height: 14),
        if (!resultado.registrada)
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: registrando ? null : alRegistrar,
              icon: registrando
                  ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Icon(Icons.assignment_turned_in_outlined, size: 18),
              label: const Text('Registrar solicitud'),
              style: FilledButton.styleFrom(
                backgroundColor: Colores.acento,
                padding: const EdgeInsets.symmetric(vertical: 16),
                textStyle: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
            ),
          )
        else
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: alLimpiar,
              style: OutlinedButton.styleFrom(
                foregroundColor: Colores.texto,
                side: const BorderSide(color: Colores.bordeFuerte),
                padding: const EdgeInsets.symmetric(vertical: 16),
                textStyle: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
              child: const Text('Nueva consulta'),
            ),
          ),
      ],
    );
  }
}

class _Insignia extends StatelessWidget {
  final bool registrada;
  final bool planB;

  const _Insignia({required this.registrada, required this.planB});

  @override
  Widget build(BuildContext context) {
    final (texto, fondo, borde, color) = planB
        ? ('Registrada con plan B', Colores.avisoFondo, Colores.avisoBorde, Colores.aviso)
        : registrada
            ? ('Solicitud registrada', Colores.okFondo, Colores.okBorde, Colores.ok)
            : ('Recomendación · aún sin registrar', Colores.seccion, Colores.bordeFuerte, Colores.suave);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: fondo,
        border: Border.all(color: borde),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(texto, style: TextStyle(fontSize: 11.8, fontWeight: FontWeight.w600, color: color)),
    );
  }
}

class _Dato extends StatelessWidget {
  final String etiqueta;
  final String valor;

  const _Dato({required this.etiqueta, required this.valor});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Text.rich(
        TextSpan(
          style: const TextStyle(fontSize: 14),
          children: [
            TextSpan(text: etiqueta, style: const TextStyle(fontWeight: FontWeight.w600)),
            TextSpan(text: valor),
          ],
        ),
      ),
    );
  }
}

class _Recorrido extends StatelessWidget {
  final List<String> pasos;

  const _Recorrido({required this.pasos});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Wrap(
        spacing: 6,
        runSpacing: 6,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          for (var i = 0; i < pasos.length; i++) ...[
            if (i > 0) const Text('→', style: TextStyle(fontSize: 12.5, color: Colores.suave)),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
              decoration: BoxDecoration(
                color: Colores.fondo,
                border: Border.all(color: pasos[i].contains('sin respuesta') ? Colores.error : Colores.bordeFuerte),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                _mayuscula(pasos[i]),
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w500,
                  color: pasos[i].contains('sin respuesta') ? Colores.error : Colores.texto,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// Sección que se abre y se cierra, con una línea arriba (como <details> en HTML).
class _Detalle extends StatelessWidget {
  final String titulo;
  final Widget hijo;

  const _Detalle({required this.titulo, required this.hijo});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 11),
      decoration: const BoxDecoration(border: Border(top: BorderSide(color: Colores.bordeFuerte))),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding: EdgeInsets.zero,
          childrenPadding: const EdgeInsets.only(bottom: 8),
          expandedAlignment: Alignment.centerLeft,
          title: Text(titulo, style: const TextStyle(fontSize: 13.6, fontWeight: FontWeight.w500)),
          children: [hijo],
        ),
      ),
    );
  }
}

class _Barras extends StatelessWidget {
  final List<ItemRanking> ranking;
  final String elegido;

  const _Barras({required this.ranking, required this.elegido});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (final item in ranking)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              children: [
                SizedBox(
                  width: 88,
                  child: Text(
                    estiloDeNivel(item.nivel).etiqueta,
                    style: TextStyle(fontSize: 12.5, fontWeight: item.nivel == elegido ? FontWeight.w700 : FontWeight.w400),
                  ),
                ),
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: LinearProgressIndicator(
                      value: item.confianza,
                      minHeight: 7,
                      backgroundColor: Colores.borde,
                      color: estiloDeNivel(item.nivel).texto,
                    ),
                  ),
                ),
                SizedBox(
                  width: 40,
                  child: Text(
                    '${(item.confianza * 100).round()}%',
                    textAlign: TextAlign.right,
                    style: const TextStyle(fontSize: 12.5, color: Colores.suave),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _Proceso extends StatelessWidget {
  final List<PasoProceso> pasos;
  final String elegido;

  const _Proceso({required this.pasos, required this.elegido});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final paso in pasos)
          Padding(
            padding: const EdgeInsets.only(bottom: 11),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 22,
                  height: 22,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: Colores.fondo,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colores.bordeFuerte),
                  ),
                  child: Text('${paso.numero}', style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600)),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(paso.titulo, style: const TextStyle(fontSize: 13.6, fontWeight: FontWeight.w600)),
                      Text(paso.detalle, style: const TextStyle(fontSize: 13.3, color: Colores.suave)),
                      if (paso.ranking.isNotEmpty) _Barras(ranking: paso.ranking, elegido: elegido),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
