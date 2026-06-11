import 'package:flutter/material.dart';

class ProteccionAppBogatorScreen extends StatelessWidget {
  final int clienteId;

  const ProteccionAppBogatorScreen({
    super.key,
    required this.clienteId,
  });

  void _entrarAlPanel(BuildContext context) {
    Navigator.pushReplacementNamed(
      context,
      '/panel-cliente',
      arguments: clienteId,
    );
  }

  void _verPlanes(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) {
        return _PlanesBottomSheet(
          onCerrar: () {
            Navigator.pop(context);
          },
          onContinuar: () {
            Navigator.pop(context);
            _entrarAlPanel(context);
          },
        );
      },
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
                  maxWidth: esWeb ? 520 : double.infinity,
                ),
                child: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: esWeb ? 36 : 24,
                    vertical: esWeb ? 38 : 30,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: esWeb ? 0.94 : 0.0),
                    borderRadius: BorderRadius.circular(esWeb ? 30 : 0),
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
                    children: [
                      Container(
                        width: 92,
                        height: 92,
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: const Color(0xFFF8F1DF),
                          border: Border.all(
                            color: const Color(0xFFD6B35A),
                            width: 1.2,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFFD6B35A)
                                  .withValues(alpha: 0.18),
                              blurRadius: 22,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        ),
                        child: ClipOval(
                          child: Image.asset(
                            'assets/iconos/logo.png',
                            fit: BoxFit.contain,
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                      const Text(
                        'Tu cuenta está lista',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 30,
                          fontWeight: FontWeight.w900,
                          color: Color(0xFF1F1F1F),
                          height: 1.05,
                        ),
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Antes de entrar, puedes conocer la Protección AppBogator.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 16,
                          height: 1.35,
                          color: Color(0xFF555555),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 28),
                      const _ProtectionCard(
                        icon: Icons.verified_user_rounded,
                        title: 'Protección preventiva',
                        text:
                            'Ten respaldo profesional disponible antes de que un problema se vuelva más grande.',
                      ),
                      const SizedBox(height: 14),
                      const _ProtectionCard(
                        icon: Icons.support_agent_rounded,
                        title: 'Asistencia cuando la necesites',
                        text:
                            'Accede a orientación legal, profesional y de emergencia desde tu panel.',
                      ),
                      const SizedBox(height: 14),
                      const _ProtectionCard(
                        icon: Icons.folder_copy_rounded,
                        title: 'Casos y seguimiento',
                        text:
                            'Conserva tus solicitudes, documentos y avances en un solo lugar.',
                      ),
                      const SizedBox(height: 30),
                      _PrimaryButton(
                        text: 'Ver planes de protección',
                        onPressed: () => _verPlanes(context),
                      ),
                      const SizedBox(height: 14),
                      _SecondaryButton(
                        text: 'Entrar sin protección',
                        onPressed: () => _entrarAlPanel(context),
                      ),
                      const SizedBox(height: 18),
                      const Text(
                        'Puedes activarla después desde tu panel.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 13,
                          height: 1.3,
                          color: Color(0xFF777777),
                          fontWeight: FontWeight.w500,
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

class _ProtectionCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String text;

  const _ProtectionCard({
    required this.icon,
    required this.title,
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: const Color(0xFFE7DEC9),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.035),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: const Color(0xFFF8F1DF),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Icon(
              icon,
              color: const Color(0xFF6B4E16),
              size: 27,
            ),
          ),
          const SizedBox(width: 15),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16.5,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF1F1F1F),
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  text,
                  style: const TextStyle(
                    fontSize: 13.2,
                    height: 1.35,
                    color: Color(0xFF666666),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PlanesBottomSheet extends StatelessWidget {
  final VoidCallback onCerrar;
  final VoidCallback onContinuar;

  const _PlanesBottomSheet({
    required this.onCerrar,
    required this.onContinuar,
  });

  @override
  Widget build(BuildContext context) {
    final alto = MediaQuery.of(context).size.height;

    return Container(
      constraints: BoxConstraints(
        maxHeight: alto * 0.90,
      ),
      padding: EdgeInsets.only(
        left: 22,
        right: 22,
        top: 14,
        bottom: MediaQuery.of(context).padding.bottom + 22,
      ),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(30),
        ),
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 44,
              height: 5,
              decoration: BoxDecoration(
                color: const Color(0xFFD9D1C3),
                borderRadius: BorderRadius.circular(999),
              ),
            ),
            const SizedBox(height: 22),
            const Text(
              'Planes AppBogator',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w900,
                color: Color(0xFF1F1F1F),
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Elige el tipo de protección que mejor se adapte a tus necesidades.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14.5,
                height: 1.35,
                color: Color(0xFF666666),
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 22),

            const _PlanMiniCard(
              title: 'Protección AppBogator Esencial',
              price: '\$99 mes',
              description:
                  'Acceso preventivo y respaldo inicial dentro de la plataforma.',
              benefits: [
                '1 consulta legal y 1 psicológica anual',
                'Descuentos del 5%',
                'Solicitud SOS con prioridad sobre usuarios gratuitos',
              ],
            ),
            const SizedBox(height: 12),

            const _PlanMiniCard(
              title: 'Protección AppBogator Integral',
              price: '\$199 mensual',
              description:
                  'Mayor cobertura y beneficios para atención profesional.',
              benefits: [
                'Todo lo anterior',
                '2 consultas legales y 2 psicológicas anuales',
                'Descuentos del 10%',
                'Protección escalonada, por ejemplo: primer mes apoyo máximo de \$250 pesos',
              ],
            ),
            const SizedBox(height: 12),

            const _PlanMiniCard(
              title: 'Protección AppBogator Plus',
              price: '\$299 mensual',
              description:
                  'Protección ampliada para usuarios que desean mayor respaldo y atención prioritaria.',
              benefits: [
                'Todo lo del plan Integral',
                '3 consultas legales y 3 psicológicas anuales',
                'Descuentos del 15%',
                'Mayor prioridad en solicitudes SOS',
                'Apoyo escalonado superior conforme avance la antigüedad del plan',
              ],
            ),
            const SizedBox(height: 12),

            const _PlanMiniCard(
              title: 'Protección AppBogator Familiar',
              price: '\$399 mensual',
              description:
                  'Protección pensada para brindar respaldo a más de una persona dentro del mismo núcleo familiar.',
              benefits: [
                'Cobertura para titular y familiares registrados',
                'Consultas legales y psicológicas compartidas',
                'Descuentos del 20%',
                'Prioridad alta en solicitudes SOS',
                'Historial y seguimiento de casos desde una sola cuenta',
              ],
            ),

            const SizedBox(height: 22),
            _PrimaryButton(
              text: 'Continuar al panel',
              onPressed: onContinuar,
            ),
            const SizedBox(height: 12),
            TextButton(
              onPressed: onCerrar,
              child: const Text(
                'Ver después',
                style: TextStyle(
                  color: Color(0xFF6B4E16),
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PlanMiniCard extends StatelessWidget {
  final String title;
  final String price;
  final String description;
  final List<String> benefits;

  const _PlanMiniCard({
    required this.title,
    required this.price,
    required this.description,
    required this.benefits,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: const Color(0xFFF8F5EF),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: const Color(0xFFE7DEC9),
          width: 1.1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.shield_rounded,
                color: Color(0xFF6B4E16),
                size: 30,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF1F1F1F),
                  ),
                ),
              ),
              Text(
                price,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFF6B4E16),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            description,
            style: const TextStyle(
              fontSize: 13.2,
              height: 1.35,
              color: Color(0xFF666666),
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 12),
          ...benefits.map(
            (benefit) => Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                children: [
                  const Icon(
                    Icons.check_circle_rounded,
                    color: Color(0xFF6B4E16),
                    size: 17,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      benefit,
                      style: const TextStyle(
                        fontSize: 13,
                        color: Color(0xFF555555),
                        fontWeight: FontWeight.w600,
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
            fontWeight: FontWeight.w900,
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
            fontWeight: FontWeight.w900,
          ),
        ),
      ),
    );
  }
}