import 'package:flutter/material.dart';

import '../modelos/solicitud.dart';
import '../servicios/api_mascotas.dart';
import '../tema.dart';
import '../widgets/dibujos.dart';
import '../widgets/tarjeta.dart';

const _sintomas = {
  'picazon': 'Picazón',
  'tos': 'Tos',
  'cojera': 'Cojera',
  'diarrea': 'Diarrea',
  'vomito': 'Vómito',
  'no_come': 'No quiere comer',
  'herida': 'Herida',
  'letargo': 'Decaimiento',
  'dificultad_respirar': 'Dificultad para respirar',
};
const _especies = {'perro': 'Perro', 'gato': 'Gato', 'otro': 'Otro'};

String _fecha(DateTime f) {
  String dos(int n) => n.toString().padLeft(2, '0');
  return '${dos(f.day)}/${dos(f.month)}/${f.year} ${dos(f.hour)}:${dos(f.minute)}';
}

// Lista de las solicitudes registradas, con un filtro por folio.
class Folios extends StatefulWidget {
  const Folios({super.key});

  @override
  State<Folios> createState() => _FoliosState();
}

class _FoliosState extends State<Folios> {
  final _filtro = TextEditingController();
  late Future<List<Solicitud>> _solicitudes = listarSolicitudes();

  @override
  void dispose() {
    _filtro.dispose();
    super.dispose();
  }

  void _recargar() {
    setState(() {
      _solicitudes = listarSolicitudes();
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
                controller: _filtro,
                onChanged: (_) => setState(() {}),
                decoration: decoracionCampo(
                  pista: 'Filtrar por folio',
                  prefijo: const Icon(Icons.search, size: 20, color: Colores.acento),
                  radio: 16,
                ),
              ),
            ),
            const SizedBox(width: 8),
            IconButton.filled(tooltip: 'Actualizar', onPressed: _recargar, icon: const Icon(Icons.refresh)),
          ],
        ),
        const SizedBox(height: 16),
        FutureBuilder<List<Solicitud>>(
          future: _solicitudes,
          builder: (context, estado) {
            if (estado.connectionState != ConnectionState.done) {
              return const Center(child: Padding(padding: EdgeInsets.all(40), child: CircularProgressIndicator()));
            }
            if (estado.hasError) {
              return Tarjeta(child: Text('No se pudieron cargar los folios: ${estado.error}'));
            }
            final texto = _filtro.text.trim().toUpperCase();
            final lista = estado.data!.where((s) => s.folio.contains(texto)).toList();
            if (lista.isEmpty) {
              return Tarjeta(
                child: Text(
                  estado.data!.isEmpty ? 'Todavía no hay solicitudes registradas.' : 'Ningún folio coincide.',
                ),
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${lista.length} ${lista.length == 1 ? 'solicitud' : 'solicitudes'} (máximo las 50 más recientes)',
                  style: const TextStyle(fontSize: 12.5, color: Colores.suave),
                ),
                const SizedBox(height: 8),
                for (final solicitud in lista) _FilaFolio(solicitud),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _FilaFolio extends StatelessWidget {
  final Solicitud s;

  const _FilaFolio(this.s);

  @override
  Widget build(BuildContext context) {
    final estilo = estiloDeNivel(s.nivel);
    return Card(
      color: Colores.fondo,
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: const BorderSide(color: Colores.borde)),
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        shape: const Border(),
        leading: CaraMascota(especie: s.especie, tamano: 34),
        title: Wrap(
          spacing: 10,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            SelectableText(s.folio, style: const TextStyle(fontWeight: FontWeight.w800, letterSpacing: 0.8)),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 2),
              decoration: BoxDecoration(
                color: estilo.fondo,
                border: Border.all(color: estilo.borde),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(estilo.etiqueta, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: estilo.texto)),
            ),
            if (s.planB)
              const Text('Plan B: sin evaluar', style: TextStyle(fontSize: 12, color: Colores.aviso)),
          ],
        ),
        subtitle: Text(
          '${_especies[s.especie] ?? s.especie} · ${_sintomas[s.sintoma] ?? s.sintoma} · ${_fecha(s.creadoEn)}',
          style: const TextStyle(fontSize: 12.5, color: Colores.suave),
        ),
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
        children: [
          Text('Edad: ${s.edadMeses} meses · Con el síntoma: ${s.horasSintoma} h'),
          Text(s.corregida ? 'Las reglas subieron el nivel.' : 'Las reglas no cambiaron el nivel.'),
          Text('Motivo: ${s.motivo}'),
        ],
      ),
    );
  }
}
