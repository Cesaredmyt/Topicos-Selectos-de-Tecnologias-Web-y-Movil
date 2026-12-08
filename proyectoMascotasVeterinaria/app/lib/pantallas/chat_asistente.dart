import 'package:flutter/material.dart';

import '../modelos/mensaje.dart';
import '../servicios/api_mascotas.dart';
import '../tema.dart';

const _sugerencias = [
  '¿A qué hora abren los sábados?',
  '¿Cómo cambio mi cita?',
  '¿Cada cuánto se vacuna un cachorro?',
  '¿Tienen arena para gato?',
  '¿Cómo va mi solicitud?',
  'Mi perro no quiere comer, ¿es grave?',
];

class ChatAsistente extends StatefulWidget {
  final VoidCallback alIrAAtencion;

  const ChatAsistente({super.key, required this.alIrAAtencion});

  @override
  State<ChatAsistente> createState() => _ChatAsistenteState();
}

class _ChatAsistenteState extends State<ChatAsistente> {
  final _control = TextEditingController();
  final List<Mensaje> _mensajes = [];
  bool _enviando = false;

  @override
  void dispose() {
    _control.dispose();
    super.dispose();
  }

  Future<void> _enviar([String? sugerido]) async {
    final texto = (sugerido ?? _control.text).trim();
    if (texto.isEmpty || _enviando) return;

    setState(() {
      _mensajes.add(Mensaje(delComprador: true, texto: texto));
      _enviando = true;
      _control.clear();
    });

    Mensaje respuesta;
    try {
      final salida = await preguntarAsistente(texto);
      respuesta = Mensaje(
        delComprador: false,
        texto: salida.respuesta,
        origenes: salida.origenes,
        llevaAAtencion: salida.intencion == 'pregunta_urgencia',
      );
    } on ErrorApi catch (error) {
      respuesta = Mensaje(delComprador: false, texto: 'No pude hablar con el servidor: ${error.mensaje}');
    }
    if (!mounted) return;
    setState(() {
      _mensajes.add(respuesta);
      _enviando = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colores.fondo,
        border: Border.all(color: Colores.borde),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: 420,
            child: _mensajes.isEmpty
                ? const Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.chat_bubble_outline, size: 30, color: Colores.bordeFuerte),
                        SizedBox(height: 10),
                        Text('Pregúntame por un folio, un producto o la clínica', textAlign: TextAlign.center, style: TextStyle(fontSize: 14.4, fontWeight: FontWeight.w600)),
                        SizedBox(height: 4),
                        Text('No decido niveles de atención: eso lo hace el recomendador.',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 13.6, color: Colores.suave)),
                      ],
                    ),
                  )
                // reverse: el mensaje más nuevo queda abajo, sin tener que mover el scroll.
                : ListView.builder(
                    reverse: true,
                    itemCount: _mensajes.length,
                    itemBuilder: (context, indice) => _Burbuja(
                      mensaje: _mensajes[_mensajes.length - 1 - indice],
                      alIrAAtencion: widget.alIrAAtencion,
                    ),
                  ),
          ),
          if (_enviando) ...[
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: const LinearProgressIndicator(minHeight: 3, color: Colores.acento, backgroundColor: Colores.borde),
            ),
          ],
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final sugerencia in _sugerencias)
                ActionChip(
                  label: Text(sugerencia),
                  onPressed: _enviando ? null : () => _enviar(sugerencia),
                  backgroundColor: Colores.acentoSuave,
                  side: BorderSide.none,
                  shape: const StadiumBorder(),
                  labelStyle: const TextStyle(fontSize: 12.8, fontWeight: FontWeight.w500),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _control,
                  onSubmitted: (_) => _enviar(),
                  style: const TextStyle(fontSize: 14.7),
                  decoration: decoracionCampo(pista: 'Escribe tu pregunta', radio: 999),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filled(
                onPressed: _enviando ? null : _enviar,
                icon: const Icon(Icons.send, size: 18),
                style: IconButton.styleFrom(backgroundColor: Colores.acento, padding: const EdgeInsets.all(13)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// Una pastilla que dice de dónde salió la respuesta.
class _Etiqueta extends StatelessWidget {
  final Origen origen;

  const _Etiqueta(this.origen);

  @override
  Widget build(BuildContext context) {
    final icono = switch (origen.tipo) {
      'documento' => Icons.menu_book_outlined,
      'recomendar' => Icons.health_and_safety_outlined,
      _ => Icons.storage_outlined,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: Colores.fondo,
        border: Border.all(color: Colores.anillo),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icono, size: 14, color: Colores.acento),
          const SizedBox(width: 5),
          Flexible(child: Text(origen.texto, style: const TextStyle(fontSize: 11.8, color: Colores.acentoOscuro))),
        ],
      ),
    );
  }
}

class _Burbuja extends StatelessWidget {
  final Mensaje mensaje;
  final VoidCallback alIrAAtencion;

  const _Burbuja({required this.mensaje, required this.alIrAAtencion});

  @override
  Widget build(BuildContext context) {
    final propio = mensaje.delComprador;
    final burbuja = Container(
      constraints: const BoxConstraints(maxWidth: 460),
      margin: const EdgeInsets.symmetric(vertical: 4),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: propio ? Colores.acento : Colores.seccion,
        border: Border.all(color: propio ? Colores.acento : Colores.acentoSuave),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          SelectableText(
            mensaje.texto,
            style: TextStyle(fontSize: 14, color: propio ? Colors.white : Colores.texto),
          ),
          if (mensaje.origenes.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [for (final origen in mensaje.origenes) _Etiqueta(origen)],
              ),
            ),
          if (mensaje.llevaAAtencion)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: FilledButton.icon(
                onPressed: alIrAAtencion,
                icon: const Icon(Icons.medical_services_outlined, size: 17),
                label: const Text('Calcular el nivel en Atención'),
              ),
            ),
        ],
      ),
    );
    return Row(
      mainAxisAlignment: propio ? MainAxisAlignment.end : MainAxisAlignment.start,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Flexible(child: burbuja),
      ],
    );
  }
}
