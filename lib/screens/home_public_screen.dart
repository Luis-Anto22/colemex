import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:advocatus/screens/login_screen.dart';
import 'package:advocatus/screens/seleccionar_tipo_cuenta_screen.dart';

class HomePublicScreen extends StatefulWidget {
  const HomePublicScreen({super.key});

  @override
  State<HomePublicScreen> createState() => _HomePublicScreenState();
}

class _HomePublicScreenState extends State<HomePublicScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  late final Animation<double> _logoOpacity;
  late final Animation<double> _logoScale;
  late final Animation<double> _contentOpacity;
  late final Animation<Offset> _contentSlide;
  late final Animation<double> _introOpacity;

  bool primeraVez = true;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    );

    _introOpacity = Tween<double>(begin: 1.0, end: 0.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.58, 0.88, curve: Curves.easeOut),
      ),
    );

    _logoOpacity = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.48, 0.78, curve: Curves.easeOut),
    );

    _logoScale = Tween<double>(begin: 0.90, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.48, 0.82, curve: Curves.easeOutBack),
      ),
    );

    _contentOpacity = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.74, 1.0, curve: Curves.easeOut),
    );

    _contentSlide = Tween<Offset>(
      begin: const Offset(0, 0.14),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.74, 1.0, curve: Curves.easeOutCubic),
      ),
    );

    _verificarPrimeraVez();
  }

  Future<void> _verificarPrimeraVez() async {
    final prefs = await SharedPreferences.getInstance();
    final yaMostrado = prefs.getBool('homePublicMostrado') ?? false;

    if (!mounted) return;

    setState(() {
      primeraVez = !yaMostrado;
    });

    await prefs.setBool('homePublicMostrado', true);

    _controller.forward();
  }

  void _irLogin() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const LoginScreen(),
      ),
    );
  }

  void _crearCuenta() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const SeleccionarTipoCuentaScreen(),
      ),
    );
  }

  void _soyProfesional() {
    _irLogin();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ancho = MediaQuery.of(context).size.width;
    final alto = MediaQuery.of(context).size.height;
    final esWeb = ancho >= 700;

    return Scaffold(
      body: SafeArea(
        child: Stack(
          children: [
            Container(
              width: double.infinity,
              constraints: BoxConstraints(
                minHeight: alto,
              ),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0xFFF8F5EF),
                    Color(0xFFFFFFFF),
                  ],
                ),
              ),
              child: Center(
                child: SingleChildScrollView(
                  padding: EdgeInsets.symmetric(
                    horizontal: esWeb ? 32 : 24,
                    vertical: 24,
                  ),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: esWeb ? 460 : double.infinity,
                    ),
                    child: _HomeCard(
                      esWeb: esWeb,
                      primeraVez: primeraVez,
                      logoOpacity: _logoOpacity,
                      logoScale: _logoScale,
                      contentOpacity: _contentOpacity,
                      contentSlide: _contentSlide,
                      onLogin: _irLogin,
                      onCrearCuenta: _crearCuenta,
                      onSoyProfesional: _soyProfesional,
                    ),
                  ),
                ),
              ),
            ),
            IgnorePointer(
              child: FadeTransition(
                opacity: _introOpacity,
                child: _IntroIris(
                  controller: _controller,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _IntroIris extends StatelessWidget {
  final AnimationController controller;

  const _IntroIris({
    required this.controller,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        return CustomPaint(
          size: Size.infinite,
          painter: _IrisPainter(
            progress: controller.value,
          ),
        );
      },
    );
  }
}

class _IrisPainter extends CustomPainter {
  final double progress;

  _IrisPainter({
    required this.progress,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final maxRadius = math.sqrt(
      size.width * size.width + size.height * size.height,
    );

    final openProgress = Curves.easeInOutCubic.transform(
      (progress / 0.74).clamp(0.0, 1.0),
    );

    final fadeProgress = Curves.easeOut.transform(
      ((progress - 0.58) / 0.34).clamp(0.0, 1.0),
    );

    final overlayAlpha = (1.0 - fadeProgress).clamp(0.0, 1.0);
    final revealRadius = maxRadius * openProgress;

    final backgroundPaint = Paint()
      ..color = const Color(0xFF1F1F1F).withValues(
        alpha: 0.96 * overlayAlpha,
      );

    canvas.drawRect(
      Offset.zero & size,
      backgroundPaint,
    );

    final centerGlowPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          const Color(0xFFF8F5EF).withValues(alpha: 0.90 * overlayAlpha),
          const Color(0xFFD6B35A).withValues(alpha: 0.26 * overlayAlpha),
          Colors.transparent,
        ],
        stops: const [0.0, 0.42, 1.0],
      ).createShader(
        Rect.fromCircle(
          center: center,
          radius: 90 + revealRadius * 0.34,
        ),
      );

    canvas.drawCircle(
      center,
      90 + revealRadius * 0.34,
      centerGlowPaint,
    );

    final expandingGlowPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          const Color(0xFFD6B35A).withValues(alpha: 0.22 * overlayAlpha),
          const Color(0xFFF8F5EF).withValues(alpha: 0.10 * overlayAlpha),
          Colors.transparent,
        ],
        stops: const [0.0, 0.55, 1.0],
      ).createShader(
        Rect.fromCircle(
          center: center,
          radius: 120 + revealRadius * 0.62,
        ),
      );

    canvas.drawCircle(
      center,
      120 + revealRadius * 0.62,
      expandingGlowPaint,
    );

    final ringAlpha =
        (0.52 * (1.0 - openProgress)).clamp(0.0, 0.52) * overlayAlpha;

    final ringPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..color = Colors.white.withValues(alpha: ringAlpha);

    canvas.drawCircle(
      center,
      38 + revealRadius * 0.42,
      ringPaint,
    );

    final goldRingPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 14
      ..strokeCap = StrokeCap.round
      ..color = const Color(0xFFD6B35A).withValues(
        alpha: (0.28 * (1.0 - openProgress)).clamp(0.0, 0.28) * overlayAlpha,
      );

    canvas.drawCircle(
      center,
      48 + revealRadius * 0.50,
      goldRingPaint,
    );

    final softPetalAlpha =
        (1.0 - openProgress).clamp(0.0, 1.0) * overlayAlpha;

    if (softPetalAlpha > 0.01) {
      canvas.save();
      canvas.translate(center.dx, center.dy);

      final rotation = progress * math.pi * 0.32;
      canvas.rotate(rotation);

      final petalPaint = Paint()
        ..style = PaintingStyle.fill
        ..color = const Color(0xFFF8F5EF).withValues(
          alpha: 0.16 * softPetalAlpha,
        );

      final goldPetalPaint = Paint()
        ..style = PaintingStyle.fill
        ..color = const Color(0xFFD6B35A).withValues(
          alpha: 0.12 * softPetalAlpha,
        );

      const petals = 8;

      for (int i = 0; i < petals; i++) {
        canvas.save();
        canvas.rotate((math.pi * 2 / petals) * i);

        final length = 80 + revealRadius * 0.20;
        final width = 24 + (1.0 - openProgress) * 14;

        final petal = Path()
          ..moveTo(0, 0)
          ..cubicTo(
            length * 0.25,
            -width,
            length * 0.72,
            -width * 0.75,
            length,
            0,
          )
          ..cubicTo(
            length * 0.72,
            width * 0.75,
            length * 0.25,
            width,
            0,
            0,
          )
          ..close();

        canvas.drawPath(petal, petalPaint);

        final goldPetal = Path()
          ..moveTo(0, 0)
          ..cubicTo(
            length * 0.18,
            -width * 0.34,
            length * 0.50,
            -width * 0.20,
            length * 0.72,
            0,
          )
          ..cubicTo(
            length * 0.50,
            width * 0.20,
            length * 0.18,
            width * 0.34,
            0,
            0,
          )
          ..close();

        canvas.drawPath(goldPetal, goldPetalPaint);

        canvas.restore();
      }

      canvas.restore();
    }

    final centerPaint = Paint()
      ..color = const Color(0xFFD6B35A).withValues(
        alpha: (0.88 * (1.0 - openProgress)).clamp(0.0, 0.88) * overlayAlpha,
      );

    canvas.drawCircle(
      center,
      14 + openProgress * 14,
      centerPaint,
    );

    final whiteCenterPaint = Paint()
      ..color = Colors.white.withValues(
        alpha: (0.62 * (1.0 - openProgress)).clamp(0.0, 0.62) * overlayAlpha,
      );

    canvas.drawCircle(
      center,
      6 + openProgress * 9,
      whiteCenterPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _IrisPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}

class _HomeCard extends StatelessWidget {
  final bool esWeb;
  final bool primeraVez;
  final Animation<double> logoOpacity;
  final Animation<double> logoScale;
  final Animation<double> contentOpacity;
  final Animation<Offset> contentSlide;
  final VoidCallback onLogin;
  final VoidCallback onCrearCuenta;
  final VoidCallback onSoyProfesional;

  const _HomeCard({
    required this.esWeb,
    required this.primeraVez,
    required this.logoOpacity,
    required this.logoScale,
    required this.contentOpacity,
    required this.contentSlide,
    required this.onLogin,
    required this.onCrearCuenta,
    required this.onSoyProfesional,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: esWeb ? 34 : 24,
        vertical: esWeb ? 38 : 30,
      ),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: esWeb ? 0.92 : 0.0),
        borderRadius: BorderRadius.circular(esWeb ? 28 : 0),
        boxShadow: esWeb
            ? [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.08),
                  blurRadius: 30,
                  offset: const Offset(0, 16),
                ),
              ]
            : [],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          FadeTransition(
            opacity: logoOpacity,
            child: ScaleTransition(
              scale: logoScale,
              child: Column(
                children: [
                  Image.asset(
                    'assets/iconos/logo.png',
                    height: esWeb ? 110 : 105,
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'AppBogator',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 34,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF1F1F1F),
                      letterSpacing: 0.3,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          SlideTransition(
            position: contentSlide,
            child: FadeTransition(
              opacity: contentOpacity,
              child: Column(
                children: [
                  Text(
                    primeraVez
                        ? 'Tu respaldo profesional cuando más lo necesitas.'
                        : 'Bienvenido de nuevo.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 16,
                      height: 1.35,
                      color: Color(0xFF555555),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  SizedBox(height: esWeb ? 34 : 42),
                  _PrimaryButton(
                    text: 'Iniciar sesión',
                    onPressed: onLogin,
                  ),
                  const SizedBox(height: 14),
                  _SecondaryButton(
                    text: 'Crear cuenta',
                    onPressed: onCrearCuenta,
                  ),
                  const SizedBox(height: 22),
                  TextButton(
                    onPressed: onSoyProfesional,
                    child: const Text(
                      '¿Eres profesional? Ingresa aquí',
                      style: TextStyle(
                        color: Color(0xFF6B4E16),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PrimaryButton extends StatelessWidget {
  final String text;
  final VoidCallback onPressed;

  const _PrimaryButton({
    required this.text,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 54,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF1F1F1F),
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        child: Text(
          text,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }
}

class _SecondaryButton extends StatelessWidget {
  final String text;
  final VoidCallback onPressed;

  const _SecondaryButton({
    required this.text,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 54,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          foregroundColor: const Color(0xFF1F1F1F),
          side: const BorderSide(
            color: Color(0xFF1F1F1F),
            width: 1.2,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        child: Text(
          text,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }
}