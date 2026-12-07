import 'package:material_ui/material_ui.dart';

import 'api_nivora.dart';
import 'controlador_administracion.dart';
import 'pantalla_administracion.dart';
import 'navegacion_retroceso.dart';
import 'recepcion_android.dart';

import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, TargetPlatform;

import 'dispositivo_notificaciones.dart';
import 'diseno_nivora.dart';
import 'grafico_mensual.dart';
import 'controlador_consulta.dart';
import 'formatos_consulta.dart';
import 'pantalla_costos.dart';
import 'pantalla_proyeccion.dart';
import 'pantalla_comparacion.dart';
import 'pantalla_recibos.dart';
import 'pantalla_estadisticas.dart';
import 'pantalla_notificaciones.dart';

const _azul = azulNivora;
const _turquesa = turquesaNivora;
const _fondo = fondoNivora;

class NivoraApp extends StatefulWidget {
  const NivoraApp({
    super.key,
    required this.api,
    this.dispositivo,
    this.recepcionAndroid,
    this.mostrarBienvenida = false,
  });
  final DispositivoNotificaciones? dispositivo;
  final RecepcionAndroid? recepcionAndroid;
  final ServicioNivora api;
  final bool mostrarBienvenida;

  @override
  State<NivoraApp> createState() => _NivoraAppState();
}

class _NivoraAppState extends State<NivoraApp>
    with WidgetsBindingObserver, SingleTickerProviderStateMixin {
  late final ControladorConsulta controlador;
  ControladorAdministracion? administracion;
  bool modoAdministracion = false;
  bool _cambiandoAcceso = false;
  bool _haciaAdmin = false;
  late bool _bienvenida;
  late final AnimationController _ola;

  void _cambiarAcceso(BuildContext context, bool haciaAdmin) {
    if (_cambiandoAcceso || modoAdministracion == haciaAdmin) return;
    FocusScope.of(context).unfocus();
    if (MediaQuery.disableAnimationsOf(context)) {
      setState(() => modoAdministracion = haciaAdmin);
      return;
    }
    setState(() {
      _haciaAdmin = haciaAdmin;
      _cambiandoAcceso = true;
    });
    _ola.forward(from: 0);
  }

  @override
  void initState() {
    super.initState();
    _bienvenida = widget.mostrarBienvenida;
    _ola =
        AnimationController(
            vsync: this,
            duration: const Duration(milliseconds: 480),
          )
          ..addListener(() {
            if (_cambiandoAcceso &&
                _ola.value >= .5 &&
                modoAdministracion != _haciaAdmin) {
              setState(() => modoAdministracion = _haciaAdmin);
            }
          })
          ..addStatusListener((estado) {
            if (estado == AnimationStatus.completed) {
              setState(() => _cambiandoAcceso = false);
            }
          });
    controlador = ControladorConsulta(
      widget.api,
      recepcionAndroid:
          widget.recepcionAndroid ??
          (defaultTargetPlatform == TargetPlatform.android
              ? const RecepcionAndroidNativa()
              : null),
      dispositivo:
          widget.dispositivo ?? const DispositivoNotificacionesNativo(),
    );
    if (widget.api is ServicioAdministracion) {
      administracion = ControladorAdministracion(
        widget.api as ServicioAdministracion,
      );
    }
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      if (modoAdministracion) {
        administracion?.actualizarSesion();
      } else {
        controlador.revisarPermisoAlVolver();
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ola.dispose();
    administracion?.dispose();
    controlador.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Nivora',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      fontFamily: 'Roboto',
      colorScheme: ColorScheme.fromSeed(seedColor: _turquesa),
      scaffoldBackgroundColor: _fondo,
      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      inputDecorationTheme: const InputDecorationTheme(
        border: OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(14)),
        ),
        filled: true,
        fillColor: Colors.white,
        contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 18),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: _turquesa,
          foregroundColor: Colors.white,
          minimumSize: const Size(0, 52),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
    ),
    home: _bienvenida
        ? BienvenidaNivora(
            alTerminar: () => setState(() => _bienvenida = false),
          )
        : ListenableBuilder(
            listenable: Listenable.merge([controlador, ?administracion]),
            builder: (context, _) => Stack(
              fit: StackFit.expand,
              children: [
                AbsorbPointer(
                  absorbing: _cambiandoAcceso,
                  child: _pantalla(context),
                ),
                if (_cambiandoAcceso)
                  Positioned.fill(
                    child: IgnorePointer(
                      child: AnimatedBuilder(
                        animation: _ola,
                        builder: (context, _) => CustomPaint(
                          painter: OlaAccesoPainter(
                            progreso: _ola.value,
                            haciaAdmin: _haciaAdmin,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
  );

  Widget _pantalla(BuildContext context) {
    final admin = administracion;
    if (modoAdministracion && admin != null) {
      return admin.sesion == null
          ? AccesoAdministrativo(
              controlador: admin,
              volver: () => _cambiarAcceso(context, false),
            )
          : PanelAdministracion(controlador: admin);
    }
    return controlador.sesion == null
        ? Acceso(
            controlador: controlador,
            abrirAdministracion: admin == null
                ? null
                : () => _cambiarAcceso(context, true),
          )
        : ResumenConsumo(controlador: controlador);
  }
}

class Acceso extends StatefulWidget {
  const Acceso({
    super.key,
    required this.controlador,
    this.abrirAdministracion,
  });
  final ControladorConsulta controlador;
  final VoidCallback? abrirAdministracion;
  @override
  State<Acceso> createState() => _AccesoState();
}

class _AccesoState extends State<Acceso> {
  final formulario = GlobalKey<FormState>();
  final suministro = TextEditingController();
  final dni = TextEditingController();
  bool ocultarDni = true;

  @override
  void dispose() {
    suministro.dispose();
    dni.clear();
    dni.dispose();
    super.dispose();
  }

  void ingresar() {
    if (widget.controlador.ingresando ||
        widget.controlador.segundosEspera > 0) {
      return;
    }
    if (formulario.currentState!.validate()) {
      FocusScope.of(context).unfocus();
      widget.controlador.ingresar(suministro.text.trim(), dni.text.trim());
    }
  }

  @override
  Widget build(BuildContext context) {
    final control = widget.controlador;
    final bloqueado = control.ingresando || control.segundosEspera > 0;
    return MarcoAcceso(
      administracion: false,
      accionSecundaria: widget.abrirAdministracion == null
          ? null
          : TextButton(
              onPressed: bloqueado ? null : widget.abrirAdministracion,
              child: const Text('Soy administrador'),
            ),
      formulario: Form(
        key: formulario,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Consulta tu suministro',
              style: Theme.of(context).textTheme.titleLarge
                  ?.copyWith(color: _azul, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: suministro,
              enabled: !control.ingresando,
              keyboardType: TextInputType.number,
              textInputAction: TextInputAction.next,
              autocorrect: false,
              enableSuggestions: false,
              decoration: const InputDecoration(
                labelText: 'Código de suministro',
                helperText: 'Lo encuentras en tu recibo de agua.',
                prefixIcon: Icon(Icons.water_outlined),
              ),
              validator: (valor) =>
                  RegExp(r'^[0-9]{1,20}$').hasMatch((valor ?? '').trim())
                  ? null
                  : 'Ingresa entre 1 y 20 dígitos.',
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: dni,
              enabled: !control.ingresando,
              keyboardType: TextInputType.number,
              textInputAction: TextInputAction.done,
              autocorrect: false,
              enableSuggestions: false,
              obscureText: ocultarDni,
              onFieldSubmitted: (_) => ingresar(),
              decoration: InputDecoration(
                labelText: 'DNI de quien consulta',
                helperText: 'Debe contener 8 dígitos.',
                prefixIcon: const Icon(Icons.badge_outlined),
                suffixIcon: IconButton(
                  tooltip: ocultarDni ? 'Mostrar DNI' : 'Ocultar DNI',
                  onPressed: () => setState(() => ocultarDni = !ocultarDni),
                  icon: Icon(
                    ocultarDni
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                  ),
                ),
              ),
              validator: (valor) =>
                  RegExp(r'^[0-9]{8}$').hasMatch((valor ?? '').trim())
                  ? null
                  : 'Ingresa un DNI de exactamente 8 dígitos.',
            ),
            const SizedBox(height: 24),
            if (control.aviso != null) ...[
              Aviso(texto: control.aviso!),
              const SizedBox(height: 20),
            ],
            FilledButton(
              onPressed: bloqueado ? null : ingresar,
              child: control.ingresando
                  ? const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        ),
                        SizedBox(width: 12),
                        Text('Validando datos…'),
                      ],
                    )
                  : Text(
                      control.segundosEspera > 0
                          ? 'Intenta en ${control.segundosEspera} s'
                          : 'Consultar mi suministro',
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class Aviso extends StatelessWidget {
  const Aviso({super.key, required this.texto});
  final String texto;
  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF0F6F8),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(texto, style: const TextStyle(color: _azul, height: 1.5)),
    ),
  );
}

enum _VistaConsulta {
  actual,
  analisis,
  historial,
  costos,
  proyeccion,
  comparacion,
  recibos,
  estadisticas,
  notificaciones;

  bool get detalleAnalisis => switch (this) {
    historial || costos || proyeccion || comparacion || estadisticas => true,
    _ => false,
  };

  int get pestana => switch (this) {
    actual => 0,
    recibos => 2,
    notificaciones => 3,
    _ => 1,
  };
}

const _opcionesAnalisis = [
  (
    _VistaConsulta.historial,
    'Historial mensual',
    Icons.calendar_month_outlined,
  ),
  (_VistaConsulta.costos, 'Costos estimados', Icons.payments_outlined),
  (_VistaConsulta.proyeccion, 'Proyección mensual', Icons.trending_up),
  (_VistaConsulta.comparacion, 'Comparación', Icons.compare_arrows),
  (_VistaConsulta.estadisticas, 'Estadísticas', Icons.bar_chart),
];

class ResumenConsumo extends StatefulWidget {
  const ResumenConsumo({super.key, required this.controlador});
  final ControladorConsulta controlador;

  @override
  State<ResumenConsumo> createState() => _ResumenConsumoState();
}

class _ResumenConsumoState extends State<ResumenConsumo> {
  _VistaConsulta vista = _VistaConsulta.actual;
  ControladorConsulta get controlador => widget.controlador;

  void abrir(_VistaConsulta destino) {
    if (controlador.saliendo || vista == destino) return;
    FocusScope.of(context).unfocus();
    setState(() => vista = destino);
    switch (destino) {
      case _VistaConsulta.actual:
        break;
      case _VistaConsulta.historial:
        if (controlador.historial == null &&
            controlador.errorHistorial == null) {
          controlador.cargarHistorial();
        }
      case _VistaConsulta.costos:
        if (controlador.costos == null && controlador.errorCostos == null) {
          controlador.cargarCostos();
        }
      case _VistaConsulta.proyeccion:
        if (controlador.proyeccion == null &&
            controlador.errorProyeccion == null) {
          controlador.cargarProyeccion();
        }
      case _VistaConsulta.comparacion:
        if (controlador.actualComparacion == null &&
            controlador.comparacion == null &&
            controlador.errorComparacion == null) {
          controlador.cargarComparacion();
        }
      case _VistaConsulta.analisis:
      case _VistaConsulta.estadisticas:
        if (controlador.estadisticas == null &&
            controlador.errorEstadisticas == null) {
          controlador.cargarEstadisticas();
        }
      case _VistaConsulta.recibos:
        if (controlador.recibos == null && controlador.errorRecibos == null) {
          controlador.cargarRecibos();
        }
      case _VistaConsulta.notificaciones:
        if (controlador.notificaciones == null &&
            controlador.errorNotificaciones == null) {
          controlador.cargarNotificaciones();
        }
        if (!controlador.configuracionAbierta) {
          controlador.configurarNotificaciones();
        }
    }
  }

  bool retroceder() {
    if (controlador.saliendo) return true;
    if (vista == _VistaConsulta.actual) return false;
    abrir(
      vista.detalleAnalisis ? _VistaConsulta.analisis : _VistaConsulta.actual,
    );
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final pantalla = Scaffold(
      appBar: AppBar(
        title: const MarcaNivora(),
        backgroundColor: _fondo,
        actions: [
          IconButton(
            tooltip: 'Cerrar sesión',
            onPressed: controlador.saliendo ? null : controlador.salir,
            icon: const Icon(Icons.logout),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          key: ValueKey(vista),
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 850),
              child: SizedBox(
                width: double.infinity,
                child: EntradaPanel(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (controlador.saliendo) const LinearProgressIndicator(),
                      if (vista.detalleAnalisis)
                        Align(
                          alignment: Alignment.centerLeft,
                          child: TextButton.icon(
                            onPressed: controlador.saliendo
                                ? null
                                : () => abrir(_VistaConsulta.analisis),
                            icon: const Icon(Icons.arrow_back),
                            label: const Text('Volver a Análisis'),
                          ),
                        ),
                      contenido(),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
      bottomNavigationBar: NavigationBar(
        height: 68,
        backgroundColor: Colors.white,
        indicatorColor: const Color(0xFFD2EEEB),
        selectedIndex: vista.pestana,
        onDestinationSelected: (indice) => abrir(
          const [
            _VistaConsulta.actual,
            _VistaConsulta.analisis,
            _VistaConsulta.recibos,
            _VistaConsulta.notificaciones,
          ][indice],
        ),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.water_drop_outlined),
            label: 'Consumo',
          ),
          NavigationDestination(icon: Icon(Icons.bar_chart), label: 'Análisis'),
          NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined),
            label: 'Recibos',
          ),
          NavigationDestination(
            icon: Icon(Icons.notifications_none),
            label: 'Avisos',
          ),
        ],
      ),
    );
    return NavegacionRetroceso(retroceder: retroceder, child: pantalla);
  }

  Widget contenido() => switch (vista) {
    _VistaConsulta.actual => _ConsumoDelMes(controlador: controlador),
    _VistaConsulta.analisis => _AnalisisConsulta(
      controlador: controlador,
      abrir: abrir,
    ),
    _VistaConsulta.historial => _HistorialMensual(controlador: controlador),
    _VistaConsulta.costos => PantallaCostos(controlador: controlador),
    _VistaConsulta.proyeccion => PantallaProyeccion(controlador: controlador),
    _VistaConsulta.comparacion => PantallaComparacion(controlador: controlador),
    _VistaConsulta.recibos => PantallaRecibos(controlador: controlador),
    _VistaConsulta.estadisticas => PantallaEstadisticas(
      controlador: controlador,
    ),
    _VistaConsulta.notificaciones => PantallaNotificaciones(
      controlador: controlador,
    ),
  };
}

class _ConsumoDelMes extends StatelessWidget {
  const _ConsumoDelMes({required this.controlador});
  final ControladorConsulta controlador;

  @override
  Widget build(BuildContext context) {
    final sesion = controlador.sesion!;
    final consumo = controlador.consumo;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Hola, ${sesion.nombre}',
          style: Theme.of(context).textTheme.headlineSmall
              ?.copyWith(color: _azul, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 6),
        Text(
          'Suministro ${sesion.suministro}',
          style: const TextStyle(color: _turquesa),
        ),
        const SizedBox(height: 16),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          children: [
            const Text(
              'Tu consumo actual',
              style: TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.w700,
                color: _azul,
              ),
            ),
            TextButton.icon(
              onPressed: controlador.consultando || controlador.saliendo
                  ? null
                  : controlador.actualizar,
              icon: const Icon(Icons.refresh),
              label: const Text('Actualizar'),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (controlador.consultando) ...[
          const LinearProgressIndicator(),
          const SizedBox(height: 12),
          const Text('Consultando tus lecturas…'),
          const SizedBox(height: 12),
        ],
        if (controlador.errorConsumo != null) ...[
          Aviso(texto: controlador.errorConsumo!),
          const SizedBox(height: 12),
          if (consumo != null)
            const Padding(
              padding: EdgeInsets.only(bottom: 12),
              child: Text('Se muestran los últimos datos consultados.'),
            ),
        ],
        if (consumo != null) _TarjetaConsumo(consumo: consumo),
      ],
    );
  }
}

class _AnalisisConsulta extends StatelessWidget {
  const _AnalisisConsulta({required this.controlador, required this.abrir});
  final ControladorConsulta controlador;
  final ValueChanged<_VistaConsulta> abrir;

  @override
  Widget build(BuildContext context) {
    final serie = controlador.estadisticas?.serie;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Análisis de consumo',
          style: Theme.of(context).textTheme.headlineSmall
              ?.copyWith(color: _azul, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 14),
        CuadriculaPanel(
          children: [
            for (final (destino, titulo, icono) in _opcionesAnalisis)
              OpcionPanel(
                icono: icono,
                titulo: titulo,
                onTap: controlador.saliendo ? null : () => abrir(destino),
              ),
          ],
        ),
        if (serie != null && serie.isNotEmpty) ...[
          const SizedBox(height: 14),
          GraficoMensual(
            periodos: serie.reversed.take(3).toList().reversed.toList(),
          ),
        ],
      ],
    );
  }
}

class _HistorialMensual extends StatelessWidget {
  const _HistorialMensual({required this.controlador});
  final ControladorConsulta controlador;

  @override
  Widget build(BuildContext context) {
    final datos = controlador.historial;
    final ocupado = controlador.consultandoHistorial || controlador.saliendo;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Tus meses anteriores',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w700,
            color: _azul,
          ),
        ),
        const SizedBox(height: 10),
        const Text(
          'Consulta meses ya terminados. Cada mes indica si sus lecturas '
          'cubren todo el periodo o solo una parte.',
          style: TextStyle(height: 1.5, color: Color(0xFF536976)),
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 16,
          runSpacing: 12,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            DropdownButton<int>(
              value: controlador.mesesHistorial,
              items: [
                for (final meses in [3, 6, 12])
                  DropdownMenuItem(value: meses, child: Text('$meses meses')),
              ],
              onChanged: ocupado
                  ? null
                  : (meses) {
                      if (meses != null) {
                        controlador.cargarHistorial(meses: meses);
                      }
                    },
            ),
            OutlinedButton.icon(
              onPressed: ocupado ? null : () => controlador.cargarHistorial(),
              icon: const Icon(Icons.refresh),
              label: const Text('Actualizar historial'),
            ),
            if (controlador.hastaHistorial != null)
              TextButton(
                onPressed: ocupado
                    ? null
                    : () => controlador.cargarHistorial(ultimos: true),
                child: const Text('Últimos meses'),
              ),
          ],
        ),
        const SizedBox(height: 12),
        Text(
          controlador.hastaHistorial == null
              ? 'Últimos ${controlador.mesesHistorial} meses terminados'
              : 'Hasta ${nombreMes(controlador.hastaHistorial!)}',
        ),
        if (ocupado) ...[
          const SizedBox(height: 16),
          const LinearProgressIndicator(),
          const SizedBox(height: 12),
          Text(
            controlador.saliendo
                ? 'Cerrando sesión…'
                : 'Consultando tu historial…',
          ),
        ],
        if (controlador.errorHistorial != null) ...[
          const SizedBox(height: 16),
          Aviso(texto: controlador.errorHistorial!),
          if (datos != null)
            const Padding(
              padding: EdgeInsets.only(top: 12),
              child: Text(
                'Se muestran los últimos datos consultados para este rango.',
              ),
            ),
          TextButton.icon(
            onPressed: ocupado ? null : () => controlador.cargarHistorial(),
            icon: const Icon(Icons.refresh),
            label: const Text('Reintentar historial'),
          ),
        ],
        if (datos != null) ...[
          const SizedBox(height: 16),
          Text(
            '${nombreMes(datos.periodos.last.periodo)} — ${nombreMes(datos.periodos.first.periodo)}',
            style: const TextStyle(fontWeight: FontWeight.w700, color: _azul),
          ),
          const SizedBox(height: 8),
          Text(
            'Consultado: ${fechaLima(datos.consultadoEn)}',
            style: const TextStyle(color: Color(0xFF536976)),
          ),
          const SizedBox(height: 16),
          for (final mes in datos.periodos) ...[
            _TarjetaMes(key: ValueKey(mes.periodo), mes: mes),
            const SizedBox(height: 12),
          ],
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              OutlinedButton.icon(
                onPressed:
                    ocupado ||
                        moverMes(
                              datos.periodos.last.periodo,
                              -controlador.mesesHistorial,
                            ).compareTo('1000-01') <
                            0
                    ? null
                    : () {
                        controlador.cargarHistorial(
                          hasta: moverMes(datos.periodos.last.periodo, -1),
                        );
                      },
                icon: const Icon(Icons.chevron_left),
                label: const Text('Meses anteriores'),
              ),
              if (controlador.hastaHistorial != null)
                OutlinedButton.icon(
                  onPressed: ocupado
                      ? null
                      : () {
                          final siguiente = moverMes(
                            datos.periodos.first.periodo,
                            controlador.mesesHistorial,
                          );
                          final lima = datos.consultadoEn.subtract(
                            const Duration(hours: 5),
                          );
                          final actual =
                              '${lima.year.toString().padLeft(4, '0')}-'
                              '${lima.month.toString().padLeft(2, '0')}';
                          if (siguiente.compareTo(moverMes(actual, -1)) >= 0) {
                            controlador.cargarHistorial(ultimos: true);
                          } else {
                            controlador.cargarHistorial(hasta: siguiente);
                          }
                        },
                  icon: const Icon(Icons.chevron_right),
                  label: const Text('Más recientes'),
                ),
            ],
          ),
        ],
      ],
    );
  }
}

class _TarjetaMes extends StatelessWidget {
  const _TarjetaMes({super.key, required this.mes});
  final ConsumoMensual mes;

  @override
  Widget build(BuildContext context) {
    final etiqueta = switch (mes.estado) {
      'COMPLETO' => 'Mes completo',
      'PARCIAL' => 'Consumo parcial',
      'INCOMPATIBLE' => 'Lecturas en revisión',
      _ => 'Sin datos suficientes',
    };
    final explicacion = switch (mes.estado) {
      'COMPLETO' => 'Las lecturas cubren todo el mes.',
      'PARCIAL' =>
        'El valor corresponde al tramo con lecturas disponibles. '
            'Puede faltar parte del consumo del mes.',
      'INCOMPATIBLE' =>
        'Las lecturas presentan incompatibilidades. '
            'No se puede calcular un consumo confiable para este mes.',
      _ =>
        'No hay lecturas suficientes para calcular este mes. '
            'Esto no significa que el consumo haya sido cero.',
    };
    return Card(
      color: Colors.white,
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        title: Text(
          nombreMes(mes.periodo),
          style: const TextStyle(fontWeight: FontWeight.w700, color: _azul),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 8, bottom: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                mes.metrosCubicos == null
                    ? 'Sin valor disponible'
                    : '${mes.metrosCubicos!.replaceAll('.', ',')} m³',
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: _azul,
                ),
              ),
              if (mes.litros != null) Text('${mes.litros} litros'),
              const SizedBox(height: 8),
              Text(etiqueta, style: const TextStyle(color: _turquesa)),
            ],
          ),
        ),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
        expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(explicacion, style: const TextStyle(height: 1.5)),
          if (mes.desde != null && mes.hasta != null) ...[
            const SizedBox(height: 10),
            Text(
              'Tramo medido: ${fechaLima(mes.desde!)} a ${fechaLima(mes.hasta!)}',
              style: const TextStyle(height: 1.5),
            ),
          ],
        ],
      ),
    );
  }
}

class _TarjetaConsumo extends StatelessWidget {
  const _TarjetaConsumo({required this.consumo});
  final ConsumoActual consumo;

  @override
  Widget build(BuildContext context) {
    final etiqueta = switch (consumo.estado) {
      'COMPLETO' => 'Cobertura completa hasta la última lectura',
      'PARCIAL' => 'Lecturas parciales',
      'INCOMPATIBLE' => 'Lecturas pendientes de revisión',
      _ => 'Aún no hay suficientes lecturas',
    };
    final estadoActualizacion = switch (consumo.actualizacion) {
      'CORTE_CONFIRMADO' => null,
      'CON_INCIDENCIAS' => 'La actualización presenta incidencias.',
      'SIN_LECTURAS' => 'Todavía no se recibieron lecturas del suministro.',
      _ => 'Hay lecturas pendientes de confirmación por la fuente.',
    };
    final inicio = consumo.desde;
    final fin = consumo.hasta;
    final ultima = consumo.ultimaLectura;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: degradadoNivora,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Stack(
            children: [
              const Positioned.fill(
                child: IgnorePointer(child: AguaDecorativa()),
              ),
              Padding(
                padding: const EdgeInsets.all(22),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      nombreMes(consumo.periodo),
                      style: const TextStyle(
                        color: Color(0xFFC4EFEC),
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      consumo.metrosCubicos == null
                          ? 'Sin valor disponible'
                          : '${consumo.metrosCubicos!.replaceAll('.', ',')} m³',
                      style: const TextStyle(
                        fontSize: 34,
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (consumo.litros != null)
                      Text(
                        '${consumo.litros} litros',
                        style: const TextStyle(
                          fontSize: 16,
                          color: Color(0xFFE1F5F4),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Lecturas del mes',
                  style: TextStyle(
                    color: _azul,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  etiqueta,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    color: _azul,
                  ),
                ),
                if (consumo.estado == 'PARCIAL')
                  const Text(
                    'Este valor corresponde únicamente al tramo con lecturas disponibles.',
                  ),
                if (inicio != null && fin != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    'Tramo medido: ${fechaLima(inicio)} a ${fechaLima(fin)}',
                  ),
                ],
                const SizedBox(height: 8),
                Text(
                  ultima == null
                      ? 'Última lectura: no disponible'
                      : 'Última lectura: ${fechaLima(ultima)}',
                ),
                if (estadoActualizacion != null) ...[
                  const SizedBox(height: 8),
                  Text(estadoActualizacion),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}
