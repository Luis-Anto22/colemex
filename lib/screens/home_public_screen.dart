import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:advocatus/screens/login_screen.dart';
import 'registro_usuario_screen.dart';
import 'registro_socio_screen.dart';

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
    if (!mounted) return;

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

  void _verBeneficios() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const Scaffold(
        body: PageViewBeneficios(),
      )),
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
                  height: esWeb ? 560 : 620,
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
                            top: (esWeb ? 560 : 620) * _logoTop.value,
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
                                    TextButton(
                                      onPressed: _verBeneficios,
                                      child: const Text('Conocer los beneficios'),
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

Future<void> abrirPagina(String url) async {
  final uri = Uri.parse(url);
  if (await canLaunchUrl(uri)) {
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  } else {
    debugPrint('❌ No se pudo abrir $url');
  }
}

class BasePage extends StatelessWidget {
  final String title;
  final String content;
  final Widget? extra;

  const BasePage({
    super.key,
    required this.title,
    required this.content,
    this.extra,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        image: DecorationImage(
          image: AssetImage('assets/iconos/mazo-libro.png'),
          fit: BoxFit.cover,
          opacity: 0.15,
        ),
      ),
      child: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Center(
            child: Image.asset(
              'assets/iconos/logo.png',
              height: 100,
            ),
          ),
          const SizedBox(height: 20),
          Text(
            title,
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          Text(
            content,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 16,
              color: Colors.black87,
            ),
          ),
          if (extra != null) ...[
            const SizedBox(height: 24),
            extra!,
          ],
        ],
      ),
    );
  }
}

class BeneficiosClientePage extends StatelessWidget {
  const BeneficiosClientePage({super.key});

  @override
  Widget build(BuildContext context) {
    return const BasePage(
      title: 'Beneficios como Cliente',
      content: '✔ Acceso rápido a seguros personalizados\n'
          '✔ Atención legal inmediata\n'
          '✔ Plataforma digital segura',
    );
  }
}

class BeneficiosAbogadoPage extends StatelessWidget {
  const BeneficiosAbogadoPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const BasePage(
      title: 'Beneficios como Abogado',
      content: '✔ Mayor visibilidad con clientes\n'
          '✔ Herramientas digitales para gestión de casos\n'
          '✔ Red profesional de colegas',
    );
  }
}

class FinalIntroPage extends StatelessWidget {
  const FinalIntroPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BasePage(
      title: 'Bienvenido a COLEMEX',
      content: 'Tu plataforma legal digital segura y confiable.',
      extra: ElevatedButton(
        onPressed: () async {
          final prefs = await SharedPreferences.getInstance();
          await prefs.setBool('beneficiosMostrados', true);

          if (!context.mounted) return;

          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (_) => const LoginScreen(),
            ),
          );
        },
        child: const Text('Continuar'),
      ),
    );
  }
}

class PageViewBeneficios extends StatelessWidget {
  const PageViewBeneficios({super.key});
  @override
  Widget build(BuildContext context) => const PageViewWrapper();
}

class PageViewWrapper extends StatelessWidget {
  const PageViewWrapper({super.key});
  @override
  Widget build(BuildContext context) => PageView(children: const [
    BeneficiosClientePage(), BeneficiosAbogadoPage(), FinalIntroPage(),
  ]);
}

class SeleccionarTipoCuentaScreen extends StatelessWidget {
  const SeleccionarTipoCuentaScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Crear cuenta')),
    body: Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
      _PrimaryButton(text: 'Cliente', onPressed: () => Navigator.push(context,
        MaterialPageRoute(builder: (_) => const RegistroUsuarioScreen()))),
      const SizedBox(height: 14),
      _SecondaryButton(text: 'Profesional', onPressed: () => Navigator.push(context,
        MaterialPageRoute(builder: (_) => const RegistroSocioScreen()))),
    ])),
  );
}

class _PrimaryButton extends StatelessWidget {
  final String text;
  final VoidCallback onPressed;
  const _PrimaryButton({required this.text, required this.onPressed});
  @override
  Widget build(BuildContext context) => SizedBox(width: double.infinity,
    child: ElevatedButton(style: ElevatedButton.styleFrom(
      backgroundColor: const Color(0xFF1F1F1F), foregroundColor: const Color(0xFFB88924),
      padding: const EdgeInsets.symmetric(vertical: 16),
    ), onPressed: onPressed, child: Text(text)),
  );
}

class _SecondaryButton extends StatelessWidget {
  final String text;
  final VoidCallback onPressed;
  const _SecondaryButton({required this.text, required this.onPressed});
  @override
  Widget build(BuildContext context) => SizedBox(width: double.infinity,
    child: OutlinedButton(style: OutlinedButton.styleFrom(
      foregroundColor: const Color(0xFF6B4E16),
      padding: const EdgeInsets.symmetric(vertical: 16),
    ), onPressed: onPressed, child: Text(text)),
  );
}
