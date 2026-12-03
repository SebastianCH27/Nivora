import 'package:material_ui/material_ui.dart';

import 'api_nivora.dart';
import 'controlador_administracion.dart';
import 'formulario_administrativo.dart';
import 'navegacion_retroceso.dart';
import 'vista_datos_administrativos.dart';

class AccesoAdministrativo extends StatefulWidget {
  const AccesoAdministrativo({
    super.key,
    required this.controlador,
    required this.volver,
  });
  final ControladorAdministracion controlador;
  final VoidCallback volver;
  @override
  State<AccesoAdministrativo> createState() => _AccesoAdministrativoState();
}

class _AccesoAdministrativoState extends State<AccesoAdministrativo> {
  final usuario = TextEditingController(), clave = TextEditingController();
  final form = GlobalKey<FormState>();
  bool visible = false;
  @override
  void dispose() {
    usuario.dispose();
    clave.clear();
    clave.dispose();
    super.dispose();
  }

  Future<void> ingresar() async {
    if (widget.controlador.bloqueado || !form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final valor = clave.text;
    clave.clear();
    await widget.controlador.ingresar(usuario.text.trim(), valor);
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controlador;
    final pantalla = Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(28),
                  child: Form(
                    key: form,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Icon(
                          Icons.water_drop_outlined,
                          size: 40,
                          color: Color(0xFF087F8C),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Administración de Nivora',
                          style: Theme.of(context).textTheme.headlineSmall,
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'Ingresa con tu cuenta administrativa. Las opciones disponibles dependen de tus permisos.',
                        ),
                        const SizedBox(height: 24),
                        TextFormField(
                          controller: usuario,
                          enabled: !c.bloqueado,
                          autocorrect: false,
                          enableSuggestions: false,
                          textInputAction: TextInputAction.next,
                          decoration: const InputDecoration(
                            labelText: 'Usuario administrativo',
                          ),
                          validator: (v) =>
                              usuarioAdministrativoValido((v ?? '').trim())
                              ? null
                              : 'Usa de 3 a 50 caracteres y comienza con una letra.',
                        ),
                        const SizedBox(height: 18),
                        TextFormField(
                          controller: clave,
                          enabled: !c.bloqueado,
                          obscureText: !visible,
                          autocorrect: false,
                          enableSuggestions: false,
                          enableIMEPersonalizedLearning: false,
                          autofillHints: const [],
                          onFieldSubmitted: (_) => ingresar(),
                          decoration: InputDecoration(
                            labelText: 'Clave administrativa',
                            suffixIcon: IconButton(
                              tooltip: visible
                                  ? 'Ocultar clave'
                                  : 'Mostrar clave',
                              onPressed: c.bloqueado
                                  ? null
                                  : () => setState(() => visible = !visible),
                              icon: Icon(
                                visible
                                    ? Icons.visibility_off_outlined
                                    : Icons.visibility_outlined,
                              ),
                            ),
                          ),
                          validator: (v) =>
                              (v ?? '').isNotEmpty &&
                                  (v ?? '').runes.length <= 128
                              ? null
                              : 'Ingresa tu clave administrativa.',
                        ),
                        const SizedBox(height: 16),
                        if (c.aviso != null)
                          Text(
                            c.aviso!,
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.error,
                            ),
                          ),
                        if (c.mensaje != null) Text(c.mensaje!),
                        const SizedBox(height: 16),
                        FilledButton(
                          onPressed: c.bloqueado ? null : ingresar,
                          child: Text(
                            c.ocupado
                                ? 'Validando acceso…'
                                : c.segundosEspera > 0
                                ? 'Espera ${c.segundosEspera} s'
                                : 'Ingresar a administración',
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextButton(
                          onPressed: c.bloqueado ? null : widget.volver,
                          child: const Text('Volver a consulta de suministro'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    return NavegacionRetroceso(
      retroceder: () {
        if (!c.bloqueado) widget.volver();
        return true;
      },
      child: pantalla,
    );
  }
}

class _Modulo {
  const _Modulo(this.id, this.titulo, this.icono, this.permiso, this.operacion);
  final String id, titulo, permiso, operacion;
  final IconData icono;
}

const _modulos = [
  _Modulo('inicio', 'Inicio', Icons.dashboard_outlined, '', ''),
  _Modulo(
    'cuentas',
    'Administradores',
    Icons.manage_accounts_outlined,
    'GESTIONAR_ADMINISTRADORES',
    'listarAdministradores',
  ),
  _Modulo(
    'suministros',
    'Suministros y accesos',
    Icons.water_outlined,
    'CONSULTAR_ACCESOS',
    'listarSuministrosRegistrados',
  ),
  _Modulo(
    'supervision',
    'Supervisión',
    Icons.monitor_heart_outlined,
    'SUPERVISAR_INTEGRACION',
    'supervisarLecturas',
  ),
  _Modulo(
    'tarifas',
    'Tarifas',
    Icons.payments_outlined,
    'GESTIONAR_TARIFAS',
    'consultarTarifasSuministro',
  ),
  _Modulo(
    'calendario',
    'Calendario mensual',
    Icons.calendar_month_outlined,
    'GESTIONAR_PERIODOS',
    'consultarCalendarioMensual',
  ),
  _Modulo(
    'alertas',
    'Alertas de consumo',
    Icons.notifications_outlined,
    'GESTIONAR_ALERTAS',
    'consultarControlAlertas',
  ),
  _Modulo('clave', 'Mi clave', Icons.lock_outline, '', ''),
];

class PanelAdministracion extends StatefulWidget {
  const PanelAdministracion({super.key, required this.controlador});
  final ControladorAdministracion controlador;
  @override
  State<PanelAdministracion> createState() => _PanelAdministracionState();
}

class _PanelAdministracionState extends State<PanelAdministracion> {
  String modulo = 'inicio', recurso = 'lecturas';
  final codigo = TextEditingController(), revision = TextEditingController();
  String? errorLocal;
  SolicitudAdministrativa? formulario;
  String tituloFormulario = '';
  Map<String, dynamic> iniciales = {};
  String? revisionFormulario;
  ControladorAdministracion get c => widget.controlador;
  List<_Modulo> get disponibles => _modulos
      .where(
        (m) => c.sesion!.cambioClaveRequerido
            ? m.id == 'clave'
            : m.permiso.isEmpty || c.sesion!.permite(m.permiso),
      )
      .toList();
  @override
  void dispose() {
    codigo.dispose();
    revision.dispose();
    super.dispose();
  }

  bool retroceder() {
    // Un cambio ya enviado conserva su formulario hasta recibir el resultado.
    if (c.ocupado || c.saliendo) return true;
    if (c.sesion!.cambioClaveRequerido) return false;
    if (formulario != null || modulo != 'inicio') {
      FocusScope.of(context).unfocus();
      setState(() {
        if (formulario == null || modulo == 'clave') modulo = 'inicio';
        formulario = null;
        tituloFormulario = '';
        iniciales = {};
        revisionFormulario = null;
        errorLocal = null;
      });
      return true;
    }
    return false;
  }

  bool pertenece(SolicitudAdministrativa? q) =>
      q != null &&
      switch (modulo) {
        'cuentas' => {
          'listarAdministradores',
          'consultarAdministrador',
          'consultarAuditoriaAdministrador',
        }.contains(q.operacion),
        'suministros' => {
          'listarSuministrosRegistrados',
          'consultarAccesosSuministro',
        }.contains(q.operacion),
        'supervision' => {
          'supervisarLecturas',
          'supervisarRecibos',
          'consultarIncidenciasIntegracion',
        }.contains(q.operacion),
        'tarifas' => {
          'consultarTarifasSuministro',
          'consultarRevisionTarifaria',
        }.contains(q.operacion),
        'calendario' => q.operacion == 'consultarCalendarioMensual',
        'alertas' => q.operacion == 'consultarControlAlertas',
        _ => false,
      };
  void consultar(
    String operacion, {
    String? usuario,
    String? suministro,
    String? siguiente,
  }) {
    if (c.bloqueado) return;
    try {
      final q = SolicitudAdministrativa(
        operacion,
        codigo: suministro ?? codigo.text.trim(),
        usuario: usuario ?? '',
        revision: revision.text.trim(),
        cursor: siguiente ?? '',
        recurso: recurso,
      );
      setState(() {
        formulario = null;
        errorLocal = null;
      });
      c.consultar(q);
    } on FormatException {
      setState(
        () => errorLocal =
            'Revisa el código, el usuario o la revisión antes de consultar.',
      );
    }
  }

  void seleccionar(String id) {
    if (c.bloqueado) return;
    setState(() {
      modulo = id;
      formulario = null;
      errorLocal = null;
    });
    final m = _modulos.firstWhere((m) => m.id == id);
    if (id == 'clave') {
      abrir('cambiarClavePropia', 'Cambiar mi clave');
    } else if (m.operacion.isNotEmpty &&
        (id != 'tarifas' && id != 'supervision' ||
            codigoAdministrativoValido(codigo.text.trim()))) {
      consultar(m.operacion);
    }
  }

  void abrir(
    String operacion,
    String titulo, {
    String? usuario,
    String? suministro,
    String? version,
    Map<String, dynamic> valores = const {},
  }) {
    if (c.bloqueado) return;
    try {
      setState(() {
        formulario = SolicitudAdministrativa(
          operacion,
          usuario: usuario ?? '',
          codigo: suministro ?? codigo.text.trim(),
          recurso: recurso,
        );
        tituloFormulario = titulo;
        iniciales = valores;
        revisionFormulario = version;
        errorLocal = null;
      });
    } on FormatException {
      setState(
        () => errorLocal =
            'Consulta primero la cuenta o el suministro que deseas modificar.',
      );
    }
  }

  Widget boton(String texto, VoidCallback accion, {bool disponible = true}) =>
      OutlinedButton(
        onPressed: c.bloqueado || !disponible ? null : accion,
        child: Text(texto),
      );
  Widget entradaCodigo() => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: TextField(
      controller: codigo,
      enabled: !c.bloqueado,
      keyboardType: TextInputType.number,
      decoration: const InputDecoration(
        labelText: 'Código de suministro',
        helperText: 'Entre 1 y 20 dígitos.',
      ),
    ),
  );
  Widget opciones() {
    final d = pertenece(c.consulta) ? c.documento?.datos : null;
    final q = c.consulta;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if ({'supervision', 'tarifas', 'suministros'}.contains(modulo))
          entradaCodigo(),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            if (modulo == 'cuentas') ...[
              boton('Listar cuentas', () => consultar('listarAdministradores')),
              boton(
                'Crear cuenta',
                () =>
                    abrir('crearAdministrador', 'Crear cuenta administrativa'),
              ),
              if (q?.operacion == 'consultarAdministrador' && d != null) ...[
                boton(
                  'Ver auditoría',
                  () => consultar(
                    'consultarAuditoriaAdministrador',
                    usuario: d['usuario'] as String,
                  ),
                ),
                boton(
                  'Cambiar estado',
                  () => abrir(
                    'cambiarEstadoAdministrador',
                    'Cambiar estado de la cuenta',
                    usuario: d['usuario'] as String,
                    valores: d,
                  ),
                ),
                boton(
                  'Cambiar permiso de gestión',
                  () => abrir(
                    'cambiarPermisoAdministrador',
                    'Cambiar permiso de gestión',
                    usuario: d['usuario'] as String,
                    valores: d,
                  ),
                ),
                if (d['usuario'] != c.sesion!.usuario)
                  boton(
                    'Restablecer clave',
                    () => abrir(
                      'restablecerClaveAdministrador',
                      'Restablecer clave de la cuenta',
                      usuario: d['usuario'] as String,
                    ),
                  ),
              ],
              if (q?.operacion == 'consultarAuditoriaAdministrador')
                boton(
                  'Volver a la cuenta',
                  () =>
                      consultar('consultarAdministrador', usuario: q!.usuario),
                ),
            ],
            if (modulo == 'suministros') ...[
              boton(
                'Listar suministros',
                () => consultar('listarSuministrosRegistrados'),
              ),
              boton(
                'Consultar accesos',
                () => consultar('consultarAccesosSuministro'),
              ),
            ],
            if (modulo == 'supervision') ...[
              for (final r in ['lecturas', 'recibos', 'incidencias'])
                boton('Consultar $r', () {
                  if (r != 'incidencias') {
                    recurso = r;
                  }
                  consultar(
                    r == 'lecturas'
                        ? 'supervisarLecturas'
                        : r == 'recibos'
                        ? 'supervisarRecibos'
                        : 'consultarIncidenciasIntegracion',
                  );
                }),
              if (d != null &&
                  q != null &&
                  q.operacion != 'consultarIncidenciasIntegracion' &&
                  c.sesion!.permite('REINTENTAR_INTEGRACION'))
                boton('Programar reintento', () {
                  recurso = q.operacion == 'supervisarLecturas'
                      ? 'lecturas'
                      : 'recibos';
                  abrir(
                    'programarReintentoIntegracion',
                    'Programar reintento de $recurso',
                    suministro: q.codigo,
                  );
                }),
            ],
            if (modulo == 'tarifas') ...[
              boton(
                'Consultar tarifas',
                () => consultar('consultarTarifasSuministro'),
              ),
              boton(
                'Publicar asignación',
                () => abrir(
                  'publicarTarifaSuministro',
                  'Publicar asignación tarifaria',
                  suministro: q!.codigo,
                  version: d!['revisionAdministrativa'] as String,
                ),
                disponible:
                    d != null && q?.operacion == 'consultarTarifasSuministro',
              ),
            ],
            if ({'calendario', 'alertas'}.contains(modulo)) ...[
              boton(
                'Actualizar consulta',
                () => consultar(
                  modulo == 'calendario'
                      ? 'consultarCalendarioMensual'
                      : 'consultarControlAlertas',
                ),
              ),
              boton(
                modulo == 'calendario'
                    ? 'Publicar regla mensual'
                    : 'Cambiar evaluación de alertas',
                () => modulo == 'calendario'
                    ? abrir(
                        'publicarReglaMensual',
                        'Publicar regla mensual',
                        version: d!['revision'] as String,
                      )
                    : abrir(
                        'configurarControlAlertas',
                        'Cambiar evaluación de alertas',
                        valores: d!,
                      ),
                disponible: d != null,
              ),
            ],
          ],
        ),
        if (modulo == 'tarifas') ...[
          const SizedBox(height: 18),
          TextField(
            controller: revision,
            enabled: !c.bloqueado,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Revisión histórica a consultar',
            ),
          ),
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerLeft,
            child: boton(
              'Consultar revisión',
              () => consultar('consultarRevisionTarifaria'),
            ),
          ),
        ],
      ],
    );
  }

  Widget inicio() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(
        'Hola, ${c.sesion!.nombre}',
        style: Theme.of(context).textTheme.headlineSmall,
      ),
      const SizedBox(height: 8),
      const Text(
        'Consulta el estado del servicio y administra las opciones habilitadas para tu cuenta.',
      ),
      const SizedBox(height: 20),
      for (final m in disponibles.where((m) => m.id != 'inicio'))
        Card(
          child: ListTile(
            leading: Icon(m.icono, color: const Color(0xFF087F8C)),
            title: Text(m.titulo),
            trailing: const Icon(Icons.chevron_right),
            onTap: c.bloqueado ? null : () => seleccionar(m.id),
          ),
        ),
      const SizedBox(height: 12),
      boton('Actualizar sesión y permisos', c.actualizarSesion),
    ],
  );
  Widget contenido() {
    final s = c.sesion!;
    if (s.cambioClaveRequerido &&
        formulario?.operacion != 'cambiarClavePropia') {
      return FormularioAdministrativo(
        key: const ValueKey('clave-obligatoria'),
        controlador: c,
        solicitud: SolicitudAdministrativa('cambiarClavePropia'),
        titulo: 'Cambia tu clave para continuar',
        cancelar: () => c.salir(),
      );
    }
    final q = c.consulta;
    final doc = pertenece(q) ? c.documento : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (s.cambioClaveRequerido)
          const Padding(
            padding: EdgeInsets.only(bottom: 16),
            child: Text(
              'Tu cuenta requiere una clave nueva. Al guardarla se cerrará esta sesión; ingresa nuevamente con la clave nueva.',
            ),
          ),
        if (modulo == 'inicio' && formulario == null)
          inicio()
        else ...[
          Text(
            _modulos.firstWhere((m) => m.id == modulo).titulo,
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 18),
          if (modulo != 'clave') opciones(),
          const SizedBox(height: 16),
          if (formulario != null)
            FormularioAdministrativo(
              key: ValueKey(
                '${formulario!.operacion}/${formulario!.codigo}/${formulario!.usuario}/$revisionFormulario',
              ),
              controlador: c,
              solicitud: formulario!,
              titulo: tituloFormulario,
              iniciales: iniciales,
              revision: revisionFormulario,
              cancelar: () => setState(() => formulario = null),
            ),
          if (doc != null) ...[
            if (q!.codigo.isNotEmpty)
              Text(
                'Consulta del suministro ${q.codigo}',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            if (q.usuario.isNotEmpty)
              Text(
                'Cuenta consultada: ${q.usuario}',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            DatosAdministrativos(
              datos: doc.datos,
              abrirCuenta: c.bloqueado
                  ? null
                  : (u) => consultar('consultarAdministrador', usuario: u),
              abrirSuministro: c.bloqueado
                  ? null
                  : (v) {
                      codigo.text = v;
                      consultar('consultarAccesosSuministro', suministro: v);
                    },
            ),
            if (doc.hayMas && doc.siguiente != null)
              Padding(
                padding: const EdgeInsets.only(top: 16),
                child: boton(
                  'Siguiente página',
                  () => consultar(
                    q.operacion,
                    usuario: q.usuario,
                    suministro: q.codigo,
                    siguiente: doc.siguiente,
                  ),
                ),
              ),
          ],
          if (doc == null && formulario == null && !c.ocupado)
            const Text('Selecciona una consulta para ver los datos.'),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final lista = disponibles;
    if (!lista.any((m) => m.id == modulo)) {
      modulo = lista.first.id;
      formulario = null;
    }
    final cuerpo = SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('${c.sesion!.nombre} · ${c.sesion!.usuario}'),
          const SizedBox(height: 16),
          if (c.ocupado) const LinearProgressIndicator(),
          if (c.aviso != null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Semantics(
                liveRegion: true,
                child: Text(
                  c.aviso!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
            ),
          if (c.mensaje != null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Semantics(liveRegion: true, child: Text(c.mensaje!)),
            ),
          if (errorLocal != null)
            Text(
              errorLocal!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          if (c.segundosEspera > 0)
            Text('Podrás intentarlo en ${c.segundosEspera} s.'),
          contenido(),
        ],
      ),
    );
    final pantalla = Scaffold(
      appBar: AppBar(
        title: const Text(
          'Nivora · Administración',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          IconButton(
            tooltip: 'Cerrar sesión administrativa',
            onPressed: c.saliendo ? null : c.salir,
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, limites) {
            if (limites.maxWidth >= 850) {
              return Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    width: 230,
                    child: SingleChildScrollView(
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          children: [
                            for (final m in lista)
                              ListTile(
                                selected: modulo == m.id,
                                leading: Icon(m.icono),
                                title: Text(m.titulo),
                                onTap: c.bloqueado
                                    ? null
                                    : () => seleccionar(m.id),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const VerticalDivider(width: 1),
                  Expanded(child: cuerpo),
                ],
              );
            }
            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: DropdownButtonFormField<String>(
                    key: ValueKey('modulo-$modulo'),
                    initialValue: modulo,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Sección administrativa',
                    ),
                    items: [
                      for (final m in lista)
                        DropdownMenuItem(value: m.id, child: Text(m.titulo)),
                    ],
                    onChanged: c.bloqueado
                        ? null
                        : (v) {
                            if (v != null) seleccionar(v);
                          },
                  ),
                ),
                Expanded(child: cuerpo),
              ],
            );
          },
        ),
      ),
    );
    return NavegacionRetroceso(retroceder: retroceder, child: pantalla);
  }
}
