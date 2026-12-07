import 'package:material_ui/material_ui.dart';

const azulNivora = Color(0xFF123D59);
const turquesaNivora = Color(0xFF087F8C);
const fondoNivora = Color(0xFFF3F7F8);
const _verdeClaro = Color(0xFF92E6DA);
const degradadoNivora = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [azulNivora, Color(0xFF14677A), turquesaNivora],
);

class MarcoAcceso extends StatelessWidget {
  const MarcoAcceso({
    super.key,
    required this.administracion,
    required this.formulario,
    required this.accionSecundaria,
  });

  final bool administracion;
  final Widget formulario;
  final Widget? accionSecundaria;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: SingleChildScrollView(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 470),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Padding(
                  padding: EdgeInsets.fromLTRB(20, 12, 20, 12),
                  child: MarcaNivora(),
                ),
                _CabeceraAcceso(administracion: administracion),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 20),
                  child: Card(
                    margin: EdgeInsets.zero,
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: formulario,
                    ),
                  ),
                ),
                if (accionSecundaria != null)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                    child: Center(child: accionSecundaria),
                  ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class MarcaNivora extends StatelessWidget {
  const MarcaNivora({super.key});

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          gradient: degradadoNivora,
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Icon(Icons.water_drop_outlined, color: Colors.white),
      ),
      const SizedBox(width: 10),
      Flexible(
        child: Text(
          'Nivora',
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.titleLarge
              ?.copyWith(color: azulNivora, fontWeight: FontWeight.w700),
        ),
      ),
    ],
  );
}

class _CabeceraAcceso extends StatelessWidget {
  const _CabeceraAcceso({required this.administracion});

  final bool administracion;

  @override
  Widget build(BuildContext context) => ClipPath(
    clipper: const _ContornoAcceso(),
    child: DecoratedBox(
      decoration: const BoxDecoration(gradient: degradadoNivora),
      child: Stack(
        children: [
          const Positioned.fill(child: IgnorePointer(child: AguaDecorativa())),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 22, 24, 50),
            child: FractionallySizedBox(
              widthFactor: .68,
              alignment: Alignment.centerLeft,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    administracion
                        ? 'ADMINISTRACIÓN'
                        : 'CONSULTA DE SUMINISTRO',
                    style: const TextStyle(
                      color: _verdeClaro,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.0,
                    ),
                  ),
                  const SizedBox(height: 11),
                  Text(
                    administracion
                        ? 'Administra\nNivora.'
                        : 'Tu consumo,\nmás claro.',
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      height: 1.14,
                    ),
                  ),
                  const SizedBox(height: 16),
                  const SizedBox(
                    width: 33,
                    height: 3,
                    child: ColoredBox(color: _verdeClaro),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class _ContornoAcceso extends CustomClipper<Path> {
  const _ContornoAcceso();

  @override
  Path getClip(Size size) {
    final w = size.width;
    final h = size.height;
    return Path()
      ..lineTo(w, 0)
      ..lineTo(w, h * .70)
      ..cubicTo(w, h * .81, w * .92, h * .90, w * .79, h * .90)
      ..lineTo(w * .23, h * .90)
      ..cubicTo(w * .10, h * .90, 0, h * .944, 0, h)
      ..close();
  }

  @override
  bool shouldReclip(covariant _ContornoAcceso oldClipper) => false;
}

class AguaDecorativa extends StatelessWidget {
  const AguaDecorativa({super.key});

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: MediaQuery.disableAnimationsOf(context)
        ? const CustomPaint(painter: _AguaPainter(1))
        : TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: const Duration(milliseconds: 1250),
            curve: Curves.easeOutCubic,
            builder: (context, valor, child) =>
                CustomPaint(painter: _AguaPainter(valor)),
          ),
  );
}

Path _gota(Offset centro, double escala) {
  final x = centro.dx;
  final y = centro.dy;
  return Path()
    ..moveTo(x, y - escala * .68)
    ..cubicTo(
      x - escala * .12,
      y - escala * .36,
      x - escala * .48,
      y - escala * .10,
      x - escala * .48,
      y + escala * .17,
    )
    ..cubicTo(
      x - escala * .48,
      y + escala * .76,
      x + escala * .48,
      y + escala * .76,
      x + escala * .48,
      y + escala * .17,
    )
    ..cubicTo(
      x + escala * .48,
      y - escala * .10,
      x + escala * .12,
      y - escala * .36,
      x,
      y - escala * .68,
    )
    ..close();
}

class _AguaPainter extends CustomPainter {
  const _AguaPainter(this.progreso);
  final double progreso;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final ondas = Path()
      ..moveTo(0, h * .86)
      ..quadraticBezierTo(w * .36, h * (.64 + .1 * progreso), w * .64, h * .87)
      ..quadraticBezierTo(w * .84, h * .99, w, h * .76)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(ondas, Paint()..color = const Color(0x24BAFFF5));

    final centro = Offset(w * .80, h * (.48 - .035 * (1 - progreso)));
    final escala = (h * .46).clamp(0.0, w * .28).toDouble();
    if (escala == 0) return;
    final gota = _gota(centro, escala);
    final borde = gota.getBounds();
    canvas.drawPath(
      gota,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xB0E8FFFF), Color(0x1868DEDC), Color(0xC529AEB4)],
        ).createShader(borde),
    );
    canvas.save();
    canvas.clipPath(gota);
    final nivel = centro.dy + escala * (.31 - .22 * progreso);
    final agua = Path()
      ..moveTo(borde.left, nivel)
      ..quadraticBezierTo(centro.dx, nivel - escala * .31, borde.right, nivel)
      ..lineTo(borde.right, borde.bottom)
      ..lineTo(borde.left, borde.bottom)
      ..close();
    canvas.drawPath(agua, Paint()..color = const Color(0x636DF2E2));
    canvas.restore();
    canvas.drawPath(
      gota,
      Paint()
        ..color = const Color(0xA2D6FFF7)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );
    for (var i = 0; i < 2; i++) {
      canvas.drawOval(
        Rect.fromCenter(
          center: centro.translate(0, escala * .72),
          width: escala * (1.04 + i * .27),
          height: escala * (.13 + i * .07),
        ),
        Paint()
          ..color = const Color(0x56B7FFF1)
          ..style = PaintingStyle.stroke,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _AguaPainter oldDelegate) =>
      oldDelegate.progreso != progreso;
}

class BienvenidaNivora extends StatefulWidget {
  const BienvenidaNivora({super.key, required this.alTerminar});

  final VoidCallback alTerminar;

  @override
  State<BienvenidaNivora> createState() => _BienvenidaNivoraState();
}

class _BienvenidaNivoraState extends State<BienvenidaNivora>
    with SingleTickerProviderStateMixin {
  late final AnimationController _animacion;
  bool _iniciada = false;

  @override
  void initState() {
    super.initState();
    _animacion =
        AnimationController(
          vsync: this,
          duration: const Duration(milliseconds: 2200),
        )..addStatusListener((estado) {
          if (estado == AnimationStatus.completed) widget.alTerminar();
        });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_iniciada) return;
    _iniciada = true;
    if (MediaQuery.disableAnimationsOf(context)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) widget.alTerminar();
      });
    } else {
      _animacion.forward();
    }
  }

  @override
  void dispose() {
    _animacion.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFFF2FAF9),
    body: Semantics(
      label: 'Abriendo Nivora',
      child: AnimatedBuilder(
        animation: _animacion,
        builder: (context, _) {
          final valor = _animacion.value;
          final mostrarMarca = ((valor - .40) / .18).clamp(0.0, 1.0).toDouble();
          return Stack(
            fit: StackFit.expand,
            children: [
              CustomPaint(painter: _InicioPainter(valor)),
              if (mostrarMarca > 0)
                SafeArea(
                  child: Center(
                    child: Opacity(
                      opacity: mostrarMarca,
                      child: const Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.water_drop_outlined,
                            size: 50,
                            color: Colors.white,
                          ),
                          SizedBox(height: 8),
                          Text(
                            'Nivora',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 39,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -1.2,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    ),
  );
}

class _InicioPainter extends CustomPainter {
  const _InicioPainter(this.progreso);
  final double progreso;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final centro = rect.center;
    final alcance = ((progreso - .03) / .46).clamp(0.0, 1.0).toDouble();
    final escala = 4 + size.longestSide * 3 * alcance * alcance * alcance;
    final tinte = Paint()..shader = degradadoNivora.createShader(rect);
    if (progreso >= .49) {
      canvas.drawRect(rect, tinte);
    } else {
      canvas.drawPath(_gota(centro, escala), tinte);
    }
    if (progreso < .49) return;
    for (var i = 0; i < 2; i++) {
      final fase = ((progreso - .49 - i * .07) / .46)
          .clamp(0.0, 1.0)
          .toDouble();
      final radio = size.shortestSide * (.12 + .35 * fase);
      canvas.drawCircle(
        centro,
        radio,
        Paint()
          ..style = PaintingStyle.stroke
          ..color = _verdeClaro.withValues(alpha: .34 * (1 - fase)),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _InicioPainter oldDelegate) =>
      oldDelegate.progreso != progreso;
}

class OlaAccesoPainter extends CustomPainter {
  const OlaAccesoPainter({required this.progreso, required this.haciaAdmin});

  final double progreso;
  final bool haciaAdmin;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final desplazamiento = switch (progreso) {
      < .45 => 1.36 * (1 - Curves.easeInOut.transform(progreso / .45)),
      > .55 => -1.36 * Curves.easeInOut.transform((progreso - .55) / .45),
      _ => 0.0,
    };
    canvas.save();
    if (!haciaAdmin) {
      canvas.translate(w, 0);
      canvas.scale(-1, 1);
    }
    canvas.translate(w * desplazamiento, 0);
    final ola = Path()
      ..moveTo(-w * .20, 0)
      ..lineTo(w * 1.07, 0)
      ..quadraticBezierTo(w * 1.32, h * .42, w * 1.11, h)
      ..lineTo(-w * .05, h)
      ..quadraticBezierTo(-w * .31, h * .58, -w * .20, 0)
      ..close();
    canvas.drawPath(
      ola,
      Paint()..shader = degradadoNivora.createShader(Offset.zero & size),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant OlaAccesoPainter oldDelegate) =>
      oldDelegate.progreso != progreso || oldDelegate.haciaAdmin != haciaAdmin;
}

class EntradaPanel extends StatelessWidget {
  const EntradaPanel({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: .62, end: 1),
      duration: const Duration(milliseconds: 240),
      curve: Curves.easeOut,
      child: child,
      builder: (context, valor, child) => Opacity(
        opacity: valor,
        child: Transform.translate(
          offset: Offset(0, (1 - valor) * 18),
          child: child,
        ),
      ),
    );
  }
}

class CuadriculaPanel extends StatelessWidget {
  const CuadriculaPanel({super.key, required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final lado = MediaQuery.textScalerOf(context).scale(16) > 23
          ? constraints.maxWidth
          : (constraints.maxWidth - 12) / 2;
      return Wrap(
        spacing: 12,
        runSpacing: 12,
        children: [
          for (final child in children) SizedBox(width: lado, child: child),
        ],
      );
    },
  );
}

class OpcionPanel extends StatelessWidget {
  const OpcionPanel({
    super.key,
    required this.icono,
    required this.titulo,
    required this.onTap,
  });

  final IconData icono;
  final String titulo;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Card(
    margin: EdgeInsets.zero,
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                color: const Color(0xFFE4F5F2),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Icon(icono, size: 22, color: turquesaNivora),
              ),
            ),
            const SizedBox(height: 9),
            Text(
              titulo,
              style: const TextStyle(
                color: azulNivora,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
