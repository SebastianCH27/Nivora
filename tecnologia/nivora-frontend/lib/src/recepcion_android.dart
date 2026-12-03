import 'dart:async';

import 'package:flutter/services.dart';

import 'api_nivora.dart';

abstract interface class RecepcionAndroid {
  Future<String> prepararToken();
  Future<bool> habilitadaLocal(String suministro);
  Future<void> guardarLocal(String suministro, bool habilitada);
}

class RecepcionAndroidNativa implements RecepcionAndroid {
  const RecepcionAndroidNativa();
  static const canal = MethodChannel('pe.nivora/notificaciones');
  Future<T?> _invocar<T>(String metodo, [Map<String, Object>? datos]) async {
    try {
      return await canal
          .invokeMethod<T>(metodo, datos)
          .timeout(const Duration(seconds: 30));
    } on PlatformException catch (e) {
      throw FalloApi(
        e.code == 'FIREBASE_SIN_CONFIGURAR'
            ? 'Falta configurar el proyecto Firebase de Nivora en Android. La bandeja sigue disponible.'
            : 'No pudimos preparar la recepción Android. Comprueba la conexión y vuelve a intentarlo.',
      );
    } on MissingPluginException {
      throw const FalloApi(
        'La recepción Android requiere volver a compilar e instalar Nivora.',
      );
    } on TimeoutException {
      throw const FalloApi(
        'La preparación de la recepción Android tardó demasiado. Vuelve a intentarlo.',
      );
    }
  }

  @override
  Future<String> prepararToken() async {
    final token = await _invocar<String>('prepararRecepcionAndroid');
    if (token == null ||
        !RegExp(r'^[A-Za-z0-9_:.\-]{20,4096}$').hasMatch(token)) {
      throw const FalloApi(
        'El dispositivo no devolvió un receptor válido. Vuelve a intentarlo.',
      );
    }
    return token;
  }

  void _validar(String suministro) {
    if (!RegExp(r'^[0-9]{1,20}$').hasMatch(suministro)) {
      throw const FalloApi(
        'No se pudo identificar el suministro de esta recepción.',
      );
    }
  }

  @override
  Future<bool> habilitadaLocal(String suministro) async {
    _validar(suministro);
    return await _invocar<bool>('consultarRecepcionAndroidLocal', {
          'suministro': suministro,
        }) ??
        false;
  }

  @override
  Future<void> guardarLocal(String suministro, bool habilitada) async {
    _validar(suministro);
    await _invocar<void>('activarRecepcionAndroid', {
      'suministro': suministro,
      'habilitada': habilitada,
    });
  }
}
