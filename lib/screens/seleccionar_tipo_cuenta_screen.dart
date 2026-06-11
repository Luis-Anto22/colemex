import 'package:flutter/material.dart';
import 'package:advocatus/screens/login_screen.dart';
import 'package:advocatus/screens/registro_usuario_screen.dart';
import 'package:advocatus/screens/registro_socio_screen.dart';

class SeleccionarTipoCuentaScreen extends StatelessWidget {
  const SeleccionarTipoCuentaScreen({super.key});

  void _registroCliente(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const RegistroUsuarioScreen(),
      ),
    );
  }

  void _registroProfesional(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const RegistroSocioScreen(),
      ),
    );
  }

  void _irLogin(BuildContext context) {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => const LoginScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ancho = MediaQuery.of(context).size.width;
    final alto = MediaQuery.of(context).size.height;
    final esWeb = ancho >= 700;

    return Scaffold(
      body: SafeArea(
        child: Container(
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
                child: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: esWeb ? 34 : 24,
                    vertical: esWeb ? 34 : 26,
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
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _BackButton(
                        onPressed: () => Navigator.pop(context),
                      ),
                      SizedBox(height: esWeb ? 28 : 34),
                      Center(
                        child: Image.asset(
                          'assets/iconos/logo.png',
                          height: esWeb ? 88 : 82,
                        ),
                      ),
                      const SizedBox(height: 22),
                      const Center(
                        child: Text(
                          'Crear cuenta',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 30,
                            fontWeight: FontWeight.w900,
                            color: Color(0xFF1F1F1F),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      const Center(
                        child: Text(
                          '¿Qué cuenta quieres crear?',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 17,
                            height: 1.35,
                            color: Color(0xFF555555),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Center(
                        child: Text(
                          'Elige el tipo de perfil para continuar con tu registro.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 14,
                            height: 1.35,
                            color: Color(0xFF777777),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      SizedBox(height: esWeb ? 34 : 38),
                      _AccountTypeCard(
                        icon: Icons.person_rounded,
                        title: 'Usuario',
                        subtitle:
                            'Crea una cuenta para solicitar servicios, revisar tus casos y acceder a asistencia.',
                        onTap: () => _registroCliente(context),
                      ),
                      const SizedBox(height: 16),
                      _AccountTypeCard(
                        icon: Icons.business_center_rounded,
                        title: 'Profesional',
                        subtitle:
                            'Crea una cuenta para ofrecer tus servicios y recibir solicitudes dentro de la plataforma.',
                        onTap: () => _registroProfesional(context),
                      ),
                      const SizedBox(height: 28),
                      Center(
                        child: TextButton(
                          onPressed: () => _irLogin(context),
                          child: const Text(
                            '¿Ya tienes cuenta? Iniciar sesión',
                            style: TextStyle(
                              color: Color(0xFF6B4E16),
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                    ],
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

class _BackButton extends StatelessWidget {
  final VoidCallback onPressed;

  const _BackButton({
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onPressed,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 9,
        ),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.75),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: const Color(0xFFE7DEC9),
          ),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.arrow_back_ios_new_rounded,
              size: 16,
              color: Color(0xFF1F1F1F),
            ),
            SizedBox(width: 8),
            Text(
              'Regresar',
              style: TextStyle(
                color: Color(0xFF1F1F1F),
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AccountTypeCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _AccountTypeCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white.withValues(alpha: 0.92),
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: const Color(0xFFE7DEC9),
              width: 1.2,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  color: const Color(0xFFF8F1DF),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Icon(
                  icon,
                  color: const Color(0xFF6B4E16),
                  size: 28,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFF1F1F1F),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 13.5,
                        height: 1.35,
                        color: Color(0xFF666666),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              const Icon(
                Icons.arrow_forward_ios_rounded,
                size: 17,
                color: Color(0xFF6B4E16),
              ),
            ],
          ),
        ),
      ),
    );
  }
}