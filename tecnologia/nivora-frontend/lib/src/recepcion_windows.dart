import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'api_nivora.dart';

abstract interface class RecepcionWindows {
  Future<String> prepararCanal();
  Future<bool> habilitadaLocal(String suministro);
  Future<void> guardarLocal(String suministro, bool habilitada);
}

typedef InvocadorWindows = Future<Map<String, dynamic>> Function(
  List<String> argumentos,
);

class RecepcionWindowsNativa implements RecepcionWindows {
  const RecepcionWindowsNativa({this.invocador});
  final InvocadorWindows? invocador;

  Future<Map<String, dynamic>> _invocar(List<String> argumentos) async {
    try {
      final respuesta = await (invocador ?? _ejecutar)(argumentos);
      if (respuesta['ok'] != true) {
        throw const FalloApi(
          'No pudimos preparar la recepción Windows. Comprueba el permiso y los componentes de Windows App Runtime.',
        );
      }
      return respuesta;
    } on FalloApi {
      rethrow;
    } catch (_) {
      throw const FalloApi(
        'No pudimos preparar la recepción Windows. Vuelve a compilar Nivora y comprueba los componentes Windows App Runtime 1.8.',
      );
    }
  }

  static Future<Map<String, dynamic>> _ejecutar(List<String> argumentos) async {
    if (!Platform.isWindows) {
      throw const FalloApi(
        'La recepción Windows requiere ejecutar la aplicación en Windows.',
      );
    }
    final carpeta = File(Platform.resolvedExecutable).parent.path;
    final exe = File(
      '$carpeta${Platform.pathSeparator}nivora_wns_receptor.exe',
    );
    if (!exe.existsSync()) {
      throw const FalloApi(
        'Falta el receptor Windows. Vuelve a compilar e instalar Nivora.',
      );
    }
    final proceso = await Process.start(
      exe.path,
      argumentos,
      runInShell: false,
      workingDirectory: carpeta,
    );
    Future<String> leer(Stream<List<int>> flujo) async {
      final bytes = <int>[];
      await for (final bloque in flujo) {
        if (bytes.length + bloque.length > 65536) throw const FormatException();
        bytes.addAll(bloque);
      }
      return utf8.decode(bytes);
    }

    try {
      final resultados = await Future.wait<Object>([
        leer(proceso.stdout),
        leer(proceso.stderr),
        proceso.exitCode,
      ]).timeout(const Duration(seconds: 110));
      if (resultados[2] != 0) throw const FormatException();
      final respuesta = jsonDecode(resultados[0] as String);
      if (respuesta is! Map<String, dynamic>) throw const FormatException();
      return respuesta;
    } catch (_) {
      proceso.kill();
      rethrow;
    }
  }

  void _validar(String suministro) {
    if (!RegExp(r'^[0-9]{1,20}$').hasMatch(suministro)) {
      throw const FalloApi(
        'No se pudo identificar el suministro de esta recepción.',
      );
    }
  }

  @override
  Future<String> prepararCanal() async {
    final datos = await _invocar(const ['--canal']);
    final canal = datos['canal'];
    if (canal is! String || !canalWindowsValido(canal)) {
      throw const FalloApi('Windows no devolvió un receptor válido.');
    }
    return canal;
  }

  @override
  Future<bool> habilitadaLocal(String suministro) async {
    _validar(suministro);
    final datos = await _invocar(['--estado-local', suministro]);
    if (datos['habilitada'] is! bool) {
      throw const FalloApi(
        'No se pudo comprobar la recepción de este suministro.',
      );
    }
    return datos['habilitada'] as bool;
  }

  @override
  Future<void> guardarLocal(String suministro, bool habilitada) async {
    _validar(suministro);
    await _invocar([habilitada ? '--activar' : '--desactivar', suministro]);
  }
}
