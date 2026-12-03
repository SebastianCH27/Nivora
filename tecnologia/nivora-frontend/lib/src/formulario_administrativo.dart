import 'dart:convert';

import 'package:material_ui/material_ui.dart';

import 'controlador_administracion.dart';
import 'api_nivora.dart';
import 'vista_datos_administrativos.dart';

class FormularioAdministrativo extends StatefulWidget {
  const FormularioAdministrativo({
    super.key,
    required this.controlador,
    required this.solicitud,
    required this.titulo,
    required this.cancelar,
    this.iniciales = const {},
    this.revision,
  });
  final ControladorAdministracion controlador;
  final SolicitudAdministrativa solicitud;
  final String titulo;
  final VoidCallback cancelar;
  final Map<String, dynamic> iniciales;
  final String? revision;
  @override
  State<FormularioAdministrativo> createState() =>
      _FormularioAdministrativoState();
}

class _FormularioAdministrativoState extends State<FormularioAdministrativo> {
  final form = GlobalKey<FormState>();
  final Map<String, TextEditingController> campos = {};
  final Map<String, bool> booleanos = {};
  final List<Map<String, TextEditingController>> tramos = [];
  final repetir = TextEditingController();
  bool revisando = false, confirmado = false;
  String? error;
  Map<String, Object?>? propuesta;
  Map<String, dynamic> get esquema {
    final s = widget.solicitud.contrato['request'];
    return s == null
        ? {
            'type': 'object',
            'properties': <String, dynamic>{},
            'required': <String>[],
          }
        : esquemaAdministrativo(s as Map<String, dynamic>);
  }

  Map<String, dynamic> get propiedades =>
      esquema['properties'] as Map<String, dynamic>;
  Map<String, dynamic> base(Map<String, dynamic> s) {
    s = esquemaAdministrativo(s);
    if (s['anyOf'] case final List opciones) {
      return base(
        opciones.cast<Map<String, dynamic>>().firstWhere(
          (e) => e['type'] != 'null',
        ),
      );
    }
    return s;
  }

  bool secreto(String k) => k.startsWith('clave');
  String? get nuevaClave => campos.keys
      .where((k) => {'claveInicial', 'claveTemporal', 'claveNueva'}.contains(k))
      .firstOrNull;
  Map<String, TextEditingController> nuevoTramo() => {
    for (final k in [
      'desdeM3',
      'hastaM3',
      'precioAguaPorM3',
      'precioAlcantarilladoPorM3',
    ])
      k: TextEditingController(text: k == 'desdeM3' ? '0' : ''),
  };
  @override
  void initState() {
    super.initState();
    for (final e in propiedades.entries) {
      if (e.key == 'revisionEsperada') continue;
      final s = base(e.value as Map<String, dynamic>);
      if (s['type'] == 'boolean') {
        booleanos[e.key] = widget.iniciales[e.key] as bool? ?? false;
      } else if (e.key == 'tramos') {
        tramos.add(nuevoTramo());
      } else {
        campos[e.key] = TextEditingController(
          text: secreto(e.key) ? '' : widget.iniciales[e.key]?.toString() ?? '',
        );
      }
    }
  }

  void borrarSecretos() {
    for (final e in campos.entries) {
      if (secreto(e.key)) e.value.clear();
    }
    repetir.clear();
  }

  @override
  void dispose() {
    for (final c in campos.values) {
      c.clear();
      c.dispose();
    }
    for (final t in tramos) {
      for (final c in t.values) {
        c.clear();
        c.dispose();
      }
    }
    repetir.clear();
    repetir.dispose();
    super.dispose();
  }

  Object? convertir(
    String k,
    String t,
    Map<String, dynamic> original,
    bool requerido,
  ) {
    final s = base(original);
    if (!secreto(k)) t = t.trim();
    if (t.isEmpty && !requerido) return null;
    if (s['type'] == 'integer') return int.tryParse(t);
    if (s['type'] == 'number') return num.tryParse(t);
    return t;
  }

  String? validar(
    String k,
    String? texto,
    Map<String, dynamic> s,
    bool requerido,
  ) {
    final t = texto ?? '';
    if (t.isEmpty && !requerido) return null;
    if (requerido && t.isEmpty) return 'Completa este campo.';
    final b = base(s);
    if (b['type'] == 'number') {
      final dec = k == 'cargoFijo'
          ? 2
          : {'desdeM3', 'hastaM3'}.contains(k)
          ? 3
          : 4;
      if (!RegExp('^[0-9]+(?:\\.[0-9]{1,$dec})?\$').hasMatch(t)) {
        return 'Usa punto decimal y hasta $dec decimales.';
      }
    }
    if (b['type'] == 'integer' && !RegExp(r'^[0-9]+$').hasMatch(t)) {
      return 'Ingresa un número entero.';
    }
    if (!validarContratoAdmin(convertir(k, t, s, requerido), s)) {
      return secreto(k)
          ? 'Usa entre ${b['minLength'] ?? 1} y ${b['maxLength'] ?? 128} caracteres, sin controles.'
          : 'Revisa el formato y los límites de este campo.';
    }
    return null;
  }

  String? ayuda(String k, Map<String, dynamic> s, bool requerido) {
    if (secreto(k)) {
      return k == 'claveActual'
          ? 'Clave de la persona que realiza este cambio.'
          : 'Entre 15 y 128 caracteres. Conserva exactamente los espacios.';
    }
    if (s['format'] == 'date') {
      return 'AAAA-MM-DD${requerido ? '' : ' · opcional'}';
    }
    if (k == 'desde') return 'AAAA-MM · elige un mes futuro';
    if (k == 'diaInicio') {
      return 'Del 1 al 31; se ajusta al último día de meses cortos.';
    }
    if (s['type'] == 'number') {
      return 'Sin separadores de miles${requerido ? '' : ' · opcional'}';
    }
    if (!requerido) return 'Opcional';
    return null;
  }

  Widget campo(
    String k,
    TextEditingController c,
    Map<String, dynamic> original,
    bool requerido,
  ) {
    final s = base(original);
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        key: ValueKey('campo-$k-${c.hashCode}'),
        controller: c,
        enabled: !widget.controlador.bloqueado,
        obscureText: secreto(k),
        autocorrect: false,
        enableSuggestions: false,
        enableIMEPersonalizedLearning: !secreto(k),
        autofillHints: const [],
        keyboardType: s['type'] == 'number'
            ? const TextInputType.numberWithOptions(decimal: true)
            : s['type'] == 'integer'
            ? TextInputType.number
            : TextInputType.text,
        decoration: InputDecoration(
          labelText: etiquetaAdmin(k),
          helperText: ayuda(k, s, requerido),
          helperMaxLines: 3,
          errorMaxLines: 3,
        ),
        validator: (v) => validar(k, v, original, requerido),
      ),
    );
  }

  void revisar() {
    if (widget.controlador.bloqueado || !form.currentState!.validate()) return;
    final r = <String, Object?>{};
    final requeridos = (esquema['required'] as List? ?? []);
    for (final e in campos.entries) {
      r[e.key] = convertir(
        e.key,
        e.value.text,
        propiedades[e.key] as Map<String, dynamic>,
        requeridos.contains(e.key),
      );
    }
    r.addAll(booleanos);
    if (propiedades.containsKey('revisionEsperada')) {
      r['revisionEsperada'] = widget.revision;
    }
    if (propiedades.containsKey('tramos')) {
      final props =
          esquemaAdministrativo(
                base(propiedades['tramos'] as Map<String, dynamic>)['items']
                    as Map<String, dynamic>,
              )['properties']
              as Map<String, dynamic>;
      r['tramos'] = [
        for (final t in tramos)
          {
            for (final e in t.entries)
              e.key: convertir(
                e.key,
                e.value.text,
                props[e.key] as Map<String, dynamic>,
                {'desdeM3', 'precioAguaPorM3'}.contains(e.key),
              ),
          },
      ];
    }
    if (utf8.encode(jsonEncode(r)).length > 4096) {
      setState(
        () => error = 'El formulario es demasiado extenso. Reduce tramos o longitud de los textos.',
      );
      return;
    }
    if (!validarContratoAdmin(r, esquema)) {
      setState(() => error = 'Revisa todos los datos antes de confirmar.');
      return;
    }
    setState(() {
      propuesta = r;
      revisando = true;
      confirmado = false;
      error = null;
    });
  }

  Future<void> guardar() async {
    if (!confirmado || widget.controlador.bloqueado) return;
    final exito = await widget.controlador.modificar(
      widget.solicitud,
      widget.solicitud.contrato.containsKey('request') ? propuesta : null,
    );
    if (!mounted) return;
    borrarSecretos();
    if (exito) {
      widget.cancelar();
    } else {
      setState(() {
        revisando = false;
        confirmado = false;
        propuesta = null;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controlador;
    final cuerpo = propuesta == null
        ? <String, dynamic>{}
        : <String, dynamic>{
            for (final e in propuesta!.entries)
              if (!secreto(e.key) && e.key != 'revisionEsperada')
                e.key: e.value,
          };
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(widget.titulo, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 12),
            if (widget.solicitud.codigo.isNotEmpty)
              Text('Suministro: ${widget.solicitud.codigo}'),
            if (widget.solicitud.usuario.isNotEmpty)
              Text('Cuenta: ${widget.solicitud.usuario}'),
            if (widget.revision != null)
              Text('Revisión consultada: ${widget.revision}'),
            const SizedBox(height: 16),
            if ({
              'cambiarEstadoAdministrador',
              'cambiarPermisoAdministrador',
            }.contains(widget.solicitud.operacion))
              const Padding(
                padding: EdgeInsets.only(bottom: 16),
                child: Text(
                  'Debe permanecer al menos un gestor activo con su clave vigente. Cambiar tu propia cuenta puede cerrar tu sesión.',
                ),
              ),
            if (!revisando)
              Form(
                key: form,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final e in campos.entries)
                      campo(
                        e.key,
                        e.value,
                        propiedades[e.key] as Map<String, dynamic>,
                        (esquema['required'] as List? ?? []).contains(e.key),
                      ),
                    if (nuevaClave != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: TextFormField(
                          controller: repetir,
                          enabled: !c.bloqueado,
                          obscureText: true,
                          autocorrect: false,
                          enableSuggestions: false,
                          enableIMEPersonalizedLearning: false,
                          autofillHints: const [],
                          decoration: const InputDecoration(
                            labelText: 'Repite la clave nueva',
                          ),
                          validator: (v) => v == campos[nuevaClave]!.text
                              ? null
                              : 'Las claves deben coincidir.',
                        ),
                      ),
                    for (final k in booleanos.keys)
                      CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(etiquetaAdmin(k)),
                        value: booleanos[k],
                        onChanged: c.bloqueado
                            ? null
                            : (v) => setState(() => booleanos[k] = v ?? false),
                      ),
                    if (propiedades.containsKey('tramos')) ...[
                      const Text(
                        'Tramos de consumo',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const Text(
                        'Empiezan en cero, deben ser continuos y el último queda sin tope. Los cargos corresponden a soles.',
                      ),
                      for (var i = 0; i < tramos.length; i++)
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Text('Tramo ${i + 1}'),
                                const SizedBox(height: 12),
                                for (final e in tramos[i].entries)
                                  campo(
                                    e.key,
                                    e.value,
                                    ((esquemaAdministrativo(
                                              base(
                                                    propiedades['tramos']
                                                        as Map<String, dynamic>,
                                                  )['items']
                                                  as Map<String, dynamic>,
                                            ))['properties']
                                            as Map<String, dynamic>)[e.key]
                                        as Map<String, dynamic>,
                                    {
                                      'desdeM3',
                                      'precioAguaPorM3',
                                    }.contains(e.key),
                                  ),
                                if (tramos.length > 1)
                                  TextButton(
                                    onPressed: c.bloqueado
                                        ? null
                                        : () {
                                            final t = tramos.removeAt(i);
                                            for (final v in t.values) {
                                              v.dispose();
                                            }
                                            setState(() {});
                                          },
                                    child: const Text('Quitar tramo'),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      TextButton(
                        onPressed: c.bloqueado
                            ? null
                            : () => setState(() => tramos.add(nuevoTramo())),
                        child: const Text('Agregar tramo'),
                      ),
                    ],
                    if (error != null)
                      Text(
                        error!,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    FilledButton(
                      onPressed: c.bloqueado ? null : revisar,
                      child: const Text('Revisar cambio'),
                    ),
                  ],
                ),
              )
            else ...[
              const Text('Revisa los datos antes de confirmar.'),
              if (cuerpo.isNotEmpty) DatosAdministrativos(datos: cuerpo),
              if (nuevaClave != null)
                const Text(
                  'La clave nueva se enviará sin mostrarla en este resumen.',
                ),
              if (widget.solicitud.operacion == 'programarReintentoIntegracion')
                const Text(
                  'Se programará un intento de sincronización. Su ejecución se comprueba después en Supervisión.',
                ),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  'Confirmo: ${widget.titulo.toLowerCase()}${widget.solicitud.codigo.isEmpty ? '' : ' para el suministro ${widget.solicitud.codigo}'}${widget.solicitud.usuario.isEmpty ? '' : ' de ${widget.solicitud.usuario}'}.',
                ),
                value: confirmado,
                onChanged: c.bloqueado
                    ? null
                    : (v) => setState(() => confirmado = v ?? false),
              ),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  FilledButton(
                    onPressed: c.bloqueado || !confirmado ? null : guardar,
                    child: const Text('Confirmar cambio'),
                  ),
                  TextButton(
                    onPressed: c.bloqueado
                        ? null
                        : () => setState(() => revisando = false),
                    child: const Text('Editar datos'),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: c.bloqueado ? null : widget.cancelar,
                child: const Text('Cancelar'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
