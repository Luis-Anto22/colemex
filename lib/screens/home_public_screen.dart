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

  late final Animation<double> _logoScale;
  late final Animation<double> _logoTop;
  late final Animation<double> _contentOpacity;
  late final Animation<Offset> _contentSlide;

  bool _verificando = true;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    );

    _logoScale = Tween<double>(begin: 1.85, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.70, curve: Curves.easeOutCubic),
      ),
    );

    _logoTop = Tween<double>(begin: 0.34, end: 0.12).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.75, curve: Curves.easeOutCubic),
      ),
    );

    _contentOpacity = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.55, 1.0, curve: Curves.easeOut),
    );

    _contentSlide = Tween<Offset>(
      begin: const Offset(0, 0.12),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.55, 1.0, curve: Curves.easeOutCubic),
      ),
    );

    _verificarPrimeraVez();
  }

  Future<void> _verificarPrimeraVez() async {
    final prefs = await SharedPreferences.getInstance();
    final yaMostrado = prefs.getBool('home_public_intro_mostrado') ?? false;

    if (!mounted) return;

    if (yaMostrado) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => const LoginScreen(),
        ),
      );
      return;
    }

    await prefs.setBool('home_public_intro_mostrado', true);

    setState(() {
      _verificando = false;
    });

    _controller.forward();
  }

  void _irLogin() {
    Navigator.pushReplacement(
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
    if (_verificando) {
      return const Scaffold(
        body: SizedBox.expand(),
      );
    }

    final size = MediaQuery.of(context).size;
    final esWeb = size.width >= 700;

    return Scaffold(
      body: SafeArea(
        child: Container(
          width: double.infinity,
          height: double.infinity,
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
                child: Container(
                  height: esWeb ? 500 : 560,
                  padding: EdgeInsets.symmetric(
                    horizontal: esWeb ? 34 : 24,
                    vertical: esWeb ? 34 : 28,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: esWeb ? 0.94 : 0.0),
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
                  child: AnimatedBuilder(
                    animation: _controller,
                    builder: (context, _) {
                      return Stack(
                        alignment: Alignment.center,
                        children: [
                          Positioned(
                            top: (esWeb ? 500 : 560) * _logoTop.value,
                            child: Transform.scale(
                              scale: _logoScale.value,
                              child: Image.asset(
                                'assets/iconos/logo.png',
                                height: esWeb ? 112 : 105,
                              ),
                            ),
                          ),
                          Positioned(
                            top: esWeb ? 176 : 190,
                            left: 0,
                            right: 0,
                            child: SlideTransition(
                              position: _contentSlide,
                              child: FadeTransition(
                                opacity: _contentOpacity,
                                child: Column(
                                  children: [
                                    const Text(
                                      'Legal Chrome',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontSize: 34,
                                        fontWeight: FontWeight.w800,
                                        color: Color(0xFF1F1F1F),
                                        letterSpacing: 0.3,
                                      ),
                                    ),
                                    const SizedBox(height: 14),
                                    const Text(
                                      'Tu respaldo profesional cuando más lo necesitas.',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontSize: 16,
                                        height: 1.35,
                                        color: Color(0xFF555555),
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                    SizedBox(height: esWeb ? 34 : 42),
                                    _PrimaryButton(
                                      text: 'Iniciar sesión',
                                      onPressed: _irLogin,
                                    ),
                                    const SizedBox(height: 14),
                                    _SecondaryButton(
                                      text: 'Crear cuenta',
                                      onPressed: _crearCuenta,
                                    ),
                                    const SizedBox(height: 22),
                                    TextButton(
                                      onPressed: _soyProfesional,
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
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
        ),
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