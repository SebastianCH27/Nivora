import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Mantiene Atrás dentro del recorrido antes de permitir salir de la app.
class NavegacionRetroceso extends StatefulWidget {
  const NavegacionRetroceso({super.key, required this.child, this.retroceder});

  final Widget child;
  final bool Function()? retroceder;

  @override
  State<NavegacionRetroceso> createState() => _NavegacionRetrocesoState();
}

class _NavegacionRetrocesoState extends State<NavegacionRetroceso> {
  bool _preguntando = false;

  Future<void> _volver(bool salio, Object? resultado) async {
    if (salio || _preguntando || (widget.retroceder?.call() ?? false)) return;
    _preguntando = true;
    try {
      final salir = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('¿Salir de Nivora?'),
          content: const Text(
            'Si sales de la aplicación, tendrás que ingresar nuevamente al abrirla.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Seguir en Nivora'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Salir'),
            ),
          ],
        ),
      );
      if (salir == true && mounted) await SystemNavigator.pop();
    } finally {
      _preguntando = false;
    }
  }

  @override
  Widget build(BuildContext context) => PopScope<Object?>(
    canPop: false,
    onPopInvokedWithResult: _volver,
    child: widget.child,
  );
}
