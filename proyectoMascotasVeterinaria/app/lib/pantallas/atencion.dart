import 'package:flutter/material.dart';

import '../modelos/caso.dart';
import '../modelos/recomendacion.dart';
import '../servicios/api_mascotas.dart';
import '../tema.dart';
import '../widgets/avisos.dart';
import '../widgets/campo_numero.dart';
import '../widgets/interruptor_tarjeta.dart';
import '../widgets/opciones_pastilla.dart';
import '../widgets/panel_resultado.dart';
import '../widgets/rejilla.dart';
import '../widgets/selector_especie.dart';
import '../widgets/tarjeta.dart';
import '../widgets/tarjeta_modelo.dart';

const _modelos = {
  'arbol': ('Árbol de decisión', 'Un conjunto de preguntas. Rápido y fácil de explicar.'),
  'bosque': ('Random Forest', 'Muchos árboles que votan. El de mejor exactitud.'),
  'red': ('Red neuronal', 'Aprende patrones por capas. Detecta más casos urgentes.'),
};
const _especies = {'perro': 'Perro', 'gato': 'Gato', 'otro': 'Otro'};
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
const _medicaciones = {
  'sin_medicacion': 'Sin medicación',
  'con_medicacion': 'Con medicación',
  'ya_se_trato': 'Ya se trató y no la necesita',
};

const _iconosSintomas = {
  'picazon': Icons.pest_control,
  'tos': Icons.air,
  'cojera': Icons.directions_walk,
  'diarrea': Icons.water_drop,
  'vomito': Icons.sick,
  'no_come': Icons.no_food,
  'herida': Icons.healing,
  'letargo': Icons.bedtime,
  'dificultad_respirar': Icons.monitor_heart,
};

typedef _Ejemplo = ({
  String especie,
  String edad,
  String sintoma,
  String horas,
  String medicacion,
  bool comeYToma,
  bool sangrado,
  bool vacunas,
});

// El primero es el caso donde las reglas de seguridad corrigen al modelo (el caso de ejemplo).
const _ejemploReglas = (
  especie: 'perro', edad: '36', sintoma: 'picazon', horas: '30', medicacion: 'sin_medicacion',
  comeYToma: false, sangrado: false, vacunas: true,
);
const _ejemploLeve = (
  especie: 'perro', edad: '36', sintoma: 'picazon', horas: '5', medicacion: 'sin_medicacion',
  comeYToma: true, sangrado: false, vacunas: true,
);
const _ejemploUrgente = (
  especie: 'gato', edad: '8', sintoma: 'letargo', horas: '10', medicacion: 'sin_medicacion',
  comeYToma: true, sangrado: true, vacunas: false,
);

class Atencion extends StatefulWidget {
  // Qué modelos tiene instalados el servicio recomendar (lo revisa la pantalla principal).
  final Map<String, bool> modeloListo;

  const Atencion({super.key, required this.modeloListo});

  @override
  State<Atencion> createState() => AtencionState();
}

class AtencionState extends State<Atencion> {
  // La pantalla principal tiene fijo abajo el botón «Ver recomendación» y llama aquí.
  void consultar() {
    if (!_consultando) _consultar();
  }

  final _clave = GlobalKey<FormState>();
  final _edad = TextEditingController();
  final _horas = TextEditingController();
  final _folio = TextEditingController();
  final _panel = GlobalKey();

  String _modelo = 'bosque';
  String? _especie;
  String? _sintoma;
  String? _medicacion;
  bool _comeYToma = true;
  bool _sangrado = false;
  bool _vacunas = true;
  bool _intentado = false;
  bool _consultando = false;
  bool _registrando = false;
  bool _buscandoFolio = false;
  Recomendacion? _resultado;
  Caso? _casoConsultado;

  @override
  void dispose() {
    _edad.dispose();
    _horas.dispose();
    _folio.dispose();
    super.dispose();
  }

  bool _listo(String modelo) => widget.modeloListo[modelo] ?? true;

  // El resultado queda arriba (o hasta abajo en el celular): se lleva la pantalla hasta él.
  void _mostrarResultado() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final contexto = _panel.currentContext;
      if (contexto != null && contexto.mounted) {
        Scrollable.ensureVisible(contexto, duration: const Duration(milliseconds: 450), curve: Curves.easeInOut, alignment: 0.02);
      }
    });
  }

  // ---------- Formulario ----------

  void _llenar(_Ejemplo ejemplo) {
    setState(() {
      _especie = ejemplo.especie;
      _edad.text = ejemplo.edad;
      _sintoma = ejemplo.sintoma;
      _horas.text = ejemplo.horas;
      _medicacion = ejemplo.medicacion;
      _comeYToma = ejemplo.comeYToma;
      _sangrado = ejemplo.sangrado;
      _vacunas = ejemplo.vacunas;
    });
    _clave.currentState?.validate();
  }

  void _limpiar() {
    _edad.clear();
    _horas.clear();
    _clave.currentState?.reset();
    setState(() {
      _especie = _sintoma = _medicacion = null;
      _comeYToma = true;
      _sangrado = false;
      _vacunas = true;
      _intentado = false;
      _resultado = null;
      _casoConsultado = null;
    });
  }

  Caso _armarCaso() => Caso(
        especie: _especie!,
        edadMeses: int.parse(_edad.text.trim()),
        sintoma: _sintoma!,
        horasSintoma: int.parse(_horas.text.trim()),
        comeYToma: _comeYToma,
        sangradoConvulsion: _sangrado,
        vacunasAlDia: _vacunas,
        medicacion: _medicacion!,
      );

  // ---------- Acciones ----------

  Future<void> _consultar() async {
    setState(() => _intentado = true);
    final camposBien = _clave.currentState!.validate();
    if (!camposBien || _especie == null || _sintoma == null || _medicacion == null) {
      mostrarAviso(context, 'Faltan datos por corregir', ok: false);
      return;
    }

    final caso = _armarCaso();
    setState(() => _consultando = true);
    mostrarCarga(context, 'Consultando…', 'Preguntando al modelo');
    try {
      final recomendacion = await recomendar(caso, _modelo);
      if (!mounted) return;
      Navigator.pop(context); // cierra la ventana de carga
      setState(() {
        _resultado = recomendacion;
        _casoConsultado = caso;
      });
      _mostrarResultado();
    } on ErrorApi catch (error) {
      if (!mounted) return;
      Navigator.pop(context);
      await mostrarModal(context, Icons.error_outline, Colores.error, 'No se pudo consultar', error.mensaje);
    } finally {
      if (mounted) setState(() => _consultando = false);
    }
  }

  Future<void> _registrar() async {
    final caso = _casoConsultado;
    if (caso == null) return;
    setState(() => _registrando = true);
    try {
      final registrada = await crearPedido(caso, _modelo);
      if (!mounted) return;
      setState(() => _resultado = registrada);
      if (registrada.planB) {
        await mostrarModal(
          context,
          Icons.warning_amber_rounded,
          Colores.aviso,
          'Solicitud registrada con plan B',
          'El servicio Recomendar no respondió, así que se asignó el nivel ${registrada.nivel} por precaución. '
              'Folio ${registrada.folio}.',
        );
      } else {
        mostrarAviso(context, 'Solicitud ${registrada.folio} registrada');
      }
    } on ErrorApi catch (error) {
      if (!mounted) return;
      await mostrarModal(context, Icons.error_outline, Colores.error, 'No se registró la solicitud', error.mensaje);
    } finally {
      if (mounted) setState(() => _registrando = false);
    }
  }

  Future<void> _buscarFolio() async {
    final texto = _folio.text.trim();
    if (texto.isEmpty) {
      mostrarAviso(context, 'Escribe un folio, por ejemplo MAS-4F2A', ok: false);
      return;
    }
    setState(() => _buscandoFolio = true);
    try {
      final encontrada = await consultarFolio(texto);
      if (!mounted) return;
      setState(() {
        _resultado = encontrada;
        _casoConsultado = null;
      });
      _mostrarResultado();
    } on ErrorApi catch (error) {
      if (!mounted) return;
      await mostrarModal(context, Icons.search_off, Colores.error, 'No se encontró', error.mensaje);
    } finally {
      if (mounted) setState(() => _buscandoFolio = false);
    }
  }

  // ---------- Pantalla ----------

  Widget _formulario() {
    final edad = ListenableBuilder(
      listenable: _edad,
      builder: (context, _) {
        final meses = int.tryParse(_edad.text.trim());
        final ayuda = meses == null || meses < 0 || meses > 300
            ? 'De 0 a 300 meses (25 años).'
            : meses < 12
                ? '$meses ${meses == 1 ? 'mes' : 'meses'}.'
                : '${meses ~/ 12} ${meses ~/ 12 == 1 ? 'año' : 'años'}${meses % 12 > 0 ? ' y ${meses % 12} meses' : ''}.';
        return CampoNumero(
          control: _edad,
          etiqueta: 'Edad',
          nombre: 'La edad',
          ejemplo: '36',
          unidad: 'meses',
          ayuda: ayuda,
          minimo: 0,
          maximo: 300,
          entero: true,
        );
      },
    );

    final horas = ListenableBuilder(
      listenable: _horas,
      builder: (context, _) {
        final numero = int.tryParse(_horas.text.trim());
        final ayuda = numero == null || numero < 0 || numero > 720
            ? 'De 0 a 720 horas (30 días).'
            : numero < 24
                ? '$numero ${numero == 1 ? 'hora' : 'horas'}.'
                : 'Casi ${(numero / 24).toStringAsFixed(numero % 24 == 0 ? 0 : 1)} días.';
        return CampoNumero(
          control: _horas,
          etiqueta: 'Horas con el síntoma',
          nombre: 'El tiempo',
          ejemplo: '12',
          unidad: 'h',
          ayuda: ayuda,
          minimo: 0,
          maximo: 720,
          entero: true,
        );
      },
    );

    return Form(
      key: _clave,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _ejemplos(),
          Tarjeta(
            numero: 1,
            titulo: 'La mascota',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SelectorEspecie(
                  opciones: _especies, valor: _especie, mostrarError: _intentado,
                  alCambiar: (valor) => setState(() => _especie = valor),
                ),
                const SizedBox(height: 20),
                Rejilla(
                  anchoMinimo: 230,
                  hijos: [
                    edad,
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Vacunas', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                        const SizedBox(height: 8),
                        InterruptorTarjeta(
                          titulo: 'Vacunas al día',
                          descripcion: 'Tiene las que le tocan.',
                          valor: _vacunas,
                          alCambiar: (valor) => setState(() => _vacunas = valor),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                OpcionesPastilla(
                  etiqueta: 'Medicación', opciones: _medicaciones, valor: _medicacion, mostrarError: _intentado,
                  alCambiar: (valor) => setState(() => _medicacion = valor),
                ),
              ],
            ),
          ),
          Tarjeta(
            numero: 2,
            titulo: 'El síntoma',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                OpcionesPastilla(
                  etiqueta: 'Síntoma principal', opciones: _sintomas, iconos: _iconosSintomas, enRejilla: true,
                  valor: _sintoma, mostrarError: _intentado,
                  alCambiar: (valor) => setState(() => _sintoma = valor),
                ),
                const SizedBox(height: 20),
                Rejilla(anchoMinimo: 230, hijos: [horas]),
                const SizedBox(height: 20),
                const Text('¿Cómo está ahora?', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                Rejilla(
                  anchoMinimo: 230,
                  espacio: 12,
                  hijos: [
                    InterruptorTarjeta(
                      titulo: 'Come y toma agua',
                      descripcion: 'Apaga esto si no quiere ni comer ni beber.',
                      valor: _comeYToma,
                      alCambiar: (valor) => setState(() => _comeYToma = valor),
                    ),
                    InterruptorTarjeta(
                      titulo: 'Sangrado o convulsión',
                      descripcion: 'Enciende esto si hay cualquiera de los dos.',
                      valor: _sangrado,
                      alCambiar: (valor) => setState(() => _sangrado = valor),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Tarjeta(
            numero: 3,
            titulo: 'Modelo',
            child: Rejilla(
              anchoMinimo: 150,
              espacio: 10,
              hijos: [
                for (final modelo in _modelos.entries)
                  TarjetaModelo(
                    nombre: modelo.value.$1,
                    descripcion: modelo.value.$2,
                    elegido: _modelo == modelo.key,
                    habilitado: _listo(modelo.key),
                    alTocar: () => setState(() => _modelo = modelo.key),
                  ),
              ],
            ),
          ),
          Center(
            child: TextButton.icon(
              onPressed: _limpiar,
              icon: const Icon(Icons.restart_alt, size: 18),
              label: const Text('Limpiar formulario'),
              style: TextButton.styleFrom(foregroundColor: Colores.acentoOscuro),
            ),
          ),
          const SizedBox(height: 12),
        ],
      ),
    );
  }

  // Atajos para llenar el formulario y consultar de una vez.
  Widget _ejemplos() {
    Widget boton(String texto, _Ejemplo ejemplo) => _BotonEjemplo(
          texto: texto,
          alTocar: () {
            _llenar(ejemplo);
            _consultar();
          },
        );

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          boton('Ejemplo: caso leve', _ejemploLeve),
          boton('Ejemplo: las reglas corrigen', _ejemploReglas),
          boton('Ejemplo: sangrado', _ejemploUrgente),
        ],
      ),
    );
  }

  Widget _consultaDeFolio() {
    // Con fondo de color y arriba de todo lo demás, para que se encuentre a la primera.
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 18),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colores.acentoSuave,
        border: Border.all(color: Colores.acentoClaro, width: 1.5),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.confirmation_number, color: Colores.acento, size: 26),
              SizedBox(width: 10),
              Expanded(
                child: Text('¿Ya tienes un folio?',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: Colores.acentoOscuro)),
              ),
            ],
          ),
          const SizedBox(height: 4),
          const Text('Escríbelo para ver tu solicitud. Es el código que empieza con MAS-.',
              style: TextStyle(fontSize: 13, color: Colores.suave)),
          const SizedBox(height: 12),
          TextField(
            controller: _folio,
            textCapitalization: TextCapitalization.characters,
            onSubmitted: (_) => _buscarFolio(),
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, letterSpacing: 1),
            decoration: decoracionCampo(pista: 'Ejemplo: MAS-4F2A'),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: _buscandoFolio ? null : _buscarFolio,
              icon: _buscandoFolio
                  ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.search, size: 20),
              label: const Text('Ver mi solicitud'),
              style: FilledButton.styleFrom(
                backgroundColor: Colores.acentoOscuro,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final dosColumnas = MediaQuery.sizeOf(context).width >= 980;
    final resultado = Tarjeta(
      key: _panel,
      child: PanelResultado(
        resultado: _resultado,
        registrando: _registrando,
        alRegistrar: _registrar,
        alLimpiar: _limpiar,
      ),
    );

    if (dosColumnas) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(flex: 115, child: _formulario()),
          const SizedBox(width: 24),
          Expanded(flex: 85, child: Column(children: [_consultaDeFolio(), resultado])),
        ],
      );
    }
    // En pantallas angostas la consulta va primero; si no, quedaría hasta el final.
    return Column(children: [_consultaDeFolio(), _formulario(), resultado]);
  }
}

class _BotonEjemplo extends StatelessWidget {
  final String texto;
  final VoidCallback alTocar;

  const _BotonEjemplo({required this.texto, required this.alTocar});

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      onPressed: alTocar,
      style: OutlinedButton.styleFrom(
        backgroundColor: Colores.fondo,
        foregroundColor: Colores.texto,
        side: const BorderSide(color: Colores.bordeFuerte),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
      ),
      child: Text(texto),
    );
  }
}
