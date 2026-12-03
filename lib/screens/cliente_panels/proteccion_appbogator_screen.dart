import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ProteccionAppBogatorScreen extends StatelessWidget {
  final int clienteId;

  const ProteccionAppBogatorScreen({
    super.key,
    required this.clienteId,
  });

  Future<void> _marcarComoVista() async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setBool(
      'proteccion_appbogator_mostrada_cliente_$clienteId',
      true,
    );
  }

  Future<void> _entrarAlPanel(BuildContext context) async {
    await _marcarComoVista();

    if (!context.mounted) return;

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
          onCerrar: () async {
            await _marcarComoVista();

            if (!context.mounted) return;

            Navigator.pop(context);
          },
          onContinuar: () async {
            await _marcarComoVista();

            if (!context.mounted) return;

            Navigator.pop(context);

            await _entrarAlPanel(context);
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
                    color: Colors.white.withValues(
                      alpha: esWeb ? 0.94 : 0.0,
                    ),
                    borderRadius: BorderRadius.circular(
                      esWeb ? 30 : 0,
                    ),
                    boxShadow: esWeb
                        ? [
                            BoxShadow(
                              color: Colors.black.withValues(
                                alpha: 0.08,
                              ),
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
                        'Antes de entrar, conoce las opciones de protección jurídica disponibles para ti.',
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
                        'Puedes conocerlos nuevamente desde tu panel.',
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

// ============================================================
// TARJETA DE PRESENTACIÓN
// ============================================================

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

// ============================================================
// VISTAS INTERNAS DEL MODAL
// ============================================================

enum _VistaProteccion {
  selector,
  proteccionesJuridicas,
  penalYAmparo,
}

// ============================================================
// MODAL PRINCIPAL DE PLANES
// ============================================================

class _PlanesBottomSheet extends StatefulWidget {
  final Future<void> Function() onCerrar;
  final Future<void> Function() onContinuar;

  const _PlanesBottomSheet({
    required this.onCerrar,
    required this.onContinuar,
  });

  @override
  State<_PlanesBottomSheet> createState() => _PlanesBottomSheetState();
}

class _PlanesBottomSheetState extends State<_PlanesBottomSheet> {
  _VistaProteccion _vistaActual = _VistaProteccion.selector;

  void _abrirProteccionesJuridicas() {
    setState(() {
      _vistaActual = _VistaProteccion.proteccionesJuridicas;
    });
  }

  void _abrirPenalYAmparo() {
    setState(() {
      _vistaActual = _VistaProteccion.penalYAmparo;
    });
  }

  void _regresarAlSelector() {
    setState(() {
      _vistaActual = _VistaProteccion.selector;
    });
  }

  @override
  Widget build(BuildContext context) {
    final alto = MediaQuery.of(context).size.height;
    final ancho = MediaQuery.of(context).size.width;
    final esWeb = ancho >= 700;

    return Container(
      constraints: BoxConstraints(
        maxHeight: alto * 0.92,
      ),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(30),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 14),
          Container(
            width: 44,
            height: 5,
            decoration: BoxDecoration(
              color: const Color(0xFFD9D1C3),
              borderRadius: BorderRadius.circular(999),
            ),
          ),
          Flexible(
            child: SingleChildScrollView(
              padding: EdgeInsets.only(
                left: esWeb ? 32 : 22,
                right: esWeb ? 32 : 22,
                top: 22,
                bottom: MediaQuery.of(context).padding.bottom + 22,
              ),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: esWeb ? 620 : double.infinity,
                ),
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 260),
                  switchInCurve: Curves.easeOut,
                  switchOutCurve: Curves.easeIn,
                  child: _buildVistaActual(),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVistaActual() {
    switch (_vistaActual) {
      case _VistaProteccion.proteccionesJuridicas:
        return _buildProteccionesJuridicas();

      case _VistaProteccion.penalYAmparo:
        return _buildPenalYAmparo();

      case _VistaProteccion.selector:
        return _buildSelector();
    }
  }

  // ==========================================================
  // SELECTOR PRINCIPAL
  // ==========================================================

  Widget _buildSelector() {
    return Column(
      key: const ValueKey('selector'),
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(
          Icons.shield_outlined,
          size: 44,
          color: Color(0xFF6B4E16),
        ),
        const SizedBox(height: 14),
        const Text(
          'Protecciones',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.w900,
            color: Color(0xFF1F1F1F),
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'Selecciona el tipo de protección que deseas conocer.',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 14.5,
            height: 1.4,
            color: Color(0xFF666666),
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 26),

        // PROTECCIONES JURÍDICAS
        _TipoProteccionCard(
          icon: Icons.balance_rounded,
          title: 'PROTECCIONES JURÍDICAS',
          description:
              'Orientación, acompañamiento y representación en materias civil, familiar, mercantil y administrativa.',
          buttonText: 'Ver planes',
          onPressed: _abrirProteccionesJuridicas,
        ),

        const SizedBox(height: 16),

        // PENAL Y AMPARO
        _TipoProteccionCard(
          icon: Icons.gavel_rounded,
          title:
              'PLANES DE PROTECCIÓN JURÍDICA PENAL Y AMPARO',
          description:
              'Orientación penal, acompañamiento, defensa estratégica, emergencias legales y servicios de amparo.',
          buttonText: 'Ver planes',
          onPressed: _abrirPenalYAmparo,
        ),

        const SizedBox(height: 28),

        _PrimaryButton(
          text: 'Continuar al panel',
          onPressed: widget.onContinuar,
        ),

        const SizedBox(height: 10),

        TextButton(
          onPressed: widget.onCerrar,
          child: const Text(
            'Ver después',
            style: TextStyle(
              color: Color(0xFF6B4E16),
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ],
    );
  }

  // ==========================================================
  // PROTECCIONES JURÍDICAS
  // ==========================================================

  Widget _buildProteccionesJuridicas() {
    return Column(
      key: const ValueKey('protecciones-juridicas'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _BackButton(
          text: 'Protecciones',
          onPressed: _regresarAlSelector,
        ),

        const SizedBox(height: 18),

        const Center(
          child: Icon(
            Icons.balance_rounded,
            size: 42,
            color: Color(0xFF6B4E16),
          ),
        ),

        const SizedBox(height: 12),

        const Center(
          child: Text(
            'PROTECCIONES JURÍDICAS',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w900,
              color: Color(0xFF1F1F1F),
            ),
          ),
        ),

        const SizedBox(height: 8),

        const Center(
          child: Text(
            'Conoce las opciones de protección disponibles y los beneficios incluidos en cada nivel.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              height: 1.4,
              color: Color(0xFF666666),
              fontWeight: FontWeight.w500,
            ),
          ),
        ),

        const SizedBox(height: 24),

        // BÁSICA
        const _PlanMiniCard(
          icon: Icons.shield_outlined,
          title: 'PROTECCIÓN BÁSICA',
          subtitle: 'Orientación jurídica preventiva',
          price: '\$299 a \$499 mensuales',
          description:
              'Dirigida a personas que buscan orientación jurídica preventiva y consultas ocasionales.',
          benefits: [
            'Asesoría jurídica telefónica y por medios electrónicos.',
            'Orientación legal ilimitada en materias civil, familiar, mercantil y administrativa.',
            'Revisión de documentos simples.',
            'Elaboración de escritos sencillos: cartas, requerimientos y solicitudes.',
            'Descuentos preferenciales en servicios legales especializados.',
            'Acceso a biblioteca jurídica digital.',
            'Atención en horario laboral.',
          ],
          mainBenefit:
              'Prevención de conflictos legales mediante orientación profesional inmediata.',
        ),

        const SizedBox(height: 16),

        // INTEGRAL
        const _PlanMiniCard(
          icon: Icons.verified_user_outlined,
          title: 'PROTECCIÓN INTEGRAL',
          subtitle: 'Acompañamiento jurídico constante',
          price: '\$999 a \$1,999 mensuales',
          description:
              'Dirigida a personas, profesionistas y pequeños empresarios que requieren acompañamiento jurídico constante.',
          benefits: [
            'Todo lo incluido en la Protección Básica.',
            'Representación en conciliaciones y mediaciones.',
            'Elaboración de contratos civiles y mercantiles.',
            'Revisión jurídica de contratos y convenios.',
            'Atención prioritaria.',
            'Asistencia en trámites administrativos.',
            'Acompañamiento en comparecencias ante autoridades.',
            'Gestión de cobranza extrajudicial.',
            'Una intervención legal formal por mes: escritos, requerimientos o gestiones.',
          ],
          mainBenefit:
              'Acompañamiento jurídico permanente para prevenir y resolver conflictos antes de llegar a juicio.',
        ),

        const SizedBox(height: 16),

        // PREMIUM
        const _PlanMiniCard(
          icon: Icons.workspace_premium_outlined,
          title: 'PROTECCIÓN PREMIUM',
          subtitle: 'Protección y representación estratégica',
          price: '\$2,999 a \$5,999 mensuales',
          description:
              'Dirigida a clientes que buscan protección jurídica integral y representación estratégica.',
          benefits: [
            'Todo lo incluido en la Protección Integral.',
            'Representación jurídica en procedimientos judiciales seleccionados.',
            'Defensa y seguimiento de asuntos civiles, familiares y mercantiles.',
            'Atención 24/7 para emergencias legales.',
            'Abogado personal asignado.',
            'Elaboración ilimitada de contratos y convenios.',
            'Auditoría legal preventiva anual.',
            'Gestión de recuperación de adeudos.',
            'Estrategia legal personalizada.',
            'Descuentos especiales en juicios de alta complejidad.',
            'Reportes periódicos del estado de sus asuntos.',
          ],
          mainBenefit:
              'Cobertura jurídica completa con acompañamiento estratégico, representación y defensa profesional.',
        ),

        const SizedBox(height: 24),

        _BackFullButton(
          onPressed: _regresarAlSelector,
        ),

        const SizedBox(height: 12),

        _PrimaryButton(
          text: 'Continuar al panel',
          onPressed: widget.onContinuar,
        ),
      ],
    );
  }

  // ==========================================================
  // PROTECCIÓN PENAL Y AMPARO
  // ==========================================================

  Widget _buildPenalYAmparo() {
    return Column(
      key: const ValueKey('penal-amparo'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _BackButton(
          text: 'Protecciones',
          onPressed: _regresarAlSelector,
        ),

        const SizedBox(height: 18),

        const Center(
          child: Icon(
            Icons.gavel_rounded,
            size: 42,
            color: Color(0xFF6B4E16),
          ),
        ),

        const SizedBox(height: 12),

        const Center(
          child: Text(
            'PLANES DE PROTECCIÓN JURÍDICA\nPENAL Y AMPARO',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 23,
              fontWeight: FontWeight.w900,
              color: Color(0xFF1F1F1F),
              height: 1.15,
            ),
          ),
        ),

        const SizedBox(height: 8),

        const Center(
          child: Text(
            'Orientación, acompañamiento y defensa ante situaciones de carácter penal.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              height: 1.4,
              color: Color(0xFF666666),
              fontWeight: FontWeight.w500,
            ),
          ),
        ),

        const SizedBox(height: 24),

        // PENAL BÁSICA
        const _PlanMiniCard(
          icon: Icons.shield_outlined,
          title: 'PROTECCIÓN PENAL BÁSICA',
          subtitle: 'Orientación y prevención jurídica',
          price: '\$499 a \$799 mensuales',
          description:
              'Dirigida a personas que desean contar con asesoría jurídica preventiva y tener acceso inmediato a un abogado ante cualquier situación de carácter penal.',
          benefits: [
            'Asesoría jurídica telefónica y digital en materia penal.',
            'Orientación inmediata en caso de citatorio, denuncia o requerimiento de autoridad.',
            'Información sobre derechos de la persona investigada, imputada, víctima u ofendida.',
            'Orientación sobre cómo actuar ante una detención.',
            'Asesoría preventiva antes de acudir ante el Ministerio Público.',
            'Revisión y orientación sobre denuncias y querellas.',
            'Elaboración de escritos jurídicos sencillos.',
            'Seguimiento informativo de carpetas de investigación.',
            'Descuentos preferenciales para contratación de defensa penal especializada.',
          ],
          mainBenefit:
              'Contar con orientación jurídica inmediata antes de tomar decisiones que puedan afectar su libertad o situación jurídica.',
        ),

        const SizedBox(height: 16),

        // PENAL INTEGRAL
        const _PlanMiniCard(
          icon: Icons.verified_user_outlined,
          title: 'PROTECCIÓN PENAL INTEGRAL',
          subtitle: 'Acompañamiento y defensa preventiva',
          price: '\$1,500 a \$2,500 mensuales',
          description:
              'Dirigida a personas que requieren acompañamiento jurídico constante y asistencia profesional ante procedimientos penales.',
          benefits: [
            'Todo lo incluido en la Protección Penal Básica.',
            'Abogado asignado para atención prioritaria.',
            'Acompañamiento ante el Ministerio Público.',
            'Asistencia durante entrevistas y comparecencias.',
            'Representación jurídica en diligencias previamente establecidas.',
            'Elaboración y presentación de denuncias y querellas.',
            'Seguimiento profesional de carpetas de investigación.',
            'Solicitud y análisis de actos de investigación.',
            'Orientación para acuerdos reparatorios y mecanismos alternativos de solución de controversias.',
            'Acompañamiento jurídico como víctima u ofendido.',
            'Preparación de estrategia jurídica preventiva.',
            'Revisión del expediente o carpeta de investigación.',
            'Elaboración de promociones y escritos de trámite.',
            'Atención prioritaria para emergencias legales.',
          ],
          mainBenefit:
              'No enfrentarse solo a una investigación o conflicto penal, contando con acompañamiento profesional desde el inicio del problema.',
        ),

        const SizedBox(height: 16),

        // PENAL PREMIUM
        const _PlanMiniCard(
          icon: Icons.workspace_premium_outlined,
          title: 'PROTECCIÓN PENAL PREMIUM',
          subtitle: 'Defensa estratégica y protección integral',
          price: '\$3,500 a \$7,500 mensuales',
          description:
              'Dirigida a clientes que requieren una protección jurídica de alto nivel, atención inmediata y estrategia de defensa personalizada.',
          benefits: [
            'Todo lo incluido en la Protección Penal Integral.',
            'Atención jurídica prioritaria 24/7 para emergencias.',
            'Abogado penalista asignado.',
            'Estrategia integral de defensa.',
            'Acompañamiento inmediato ante detención o puesta a disposición.',
            'Representación jurídica en audiencias previamente incluidas en el plan.',
            'Defensa y seguimiento durante las etapas iniciales del procedimiento penal.',
            'Análisis estratégico de la carpeta de investigación.',
            'Preparación de teoría del caso.',
            'Elaboración de estrategia de defensa o asesoría jurídica para víctimas.',
            'Gestión y seguimiento de mecanismos alternativos de solución.',
            'Solicitud de medidas de protección cuando legalmente proceda.',
            'Atención y acompañamiento de familiares en situaciones de emergencia jurídica.',
            'Revisión de posibles violaciones a derechos humanos.',
            'Análisis de procedencia de juicio de amparo.',
            'Descuento preferencial en la promoción y tramitación de juicios de amparo.',
          ],
          mainBenefit:
              'Protección jurídica estratégica y atención inmediata en situaciones donde pueden estar en riesgo la libertad, el patrimonio o los derechos fundamentales.',
        ),

        const SizedBox(height: 28),

        const _SectionTitle(
          icon: Icons.account_balance_outlined,
          title: 'PROTECCIÓN DE AMPARO',
          description:
              'Servicios especializados que pueden complementar los planes de protección.',
        ),

        const SizedBox(height: 16),

        // AMPARO PREVENTIVO
        const _PlanMiniCard(
          icon: Icons.account_balance_outlined,
          title: 'AMPARO PREVENTIVO',
          subtitle: 'Protección preventiva de derechos fundamentales',
          price: '\$500 a \$1,000 mensuales',
          description:
              'Complemento especializado para la evaluación preventiva de posibles actos de autoridad.',
          benefits: [
            'Consulta especializada sobre derechos fundamentales.',
            'Análisis preliminar de posibles actos de autoridad.',
            'Estudio de procedencia del juicio de amparo.',
            'Revisión de riesgos jurídicos.',
            'Orientación sobre suspensión del acto reclamado.',
          ],
        ),

        const SizedBox(height: 16),

        // AMPARO INTEGRAL
        const _PlanMiniCard(
          icon: Icons.description_outlined,
          title: 'AMPARO INTEGRAL',
          subtitle: 'Estrategia y tramitación constitucional',
          price:
              '\$2,500 a \$5,000 por asunto o mediante membresía especializada',
          description:
              'Servicio especializado para la preparación y seguimiento de un juicio de amparo.',
          benefits: [
            'Estudio de viabilidad del juicio de amparo.',
            'Análisis del acto reclamado.',
            'Elaboración de estrategia constitucional.',
            'Preparación y presentación de demanda de amparo.',
            'Solicitud de suspensión provisional y definitiva cuando proceda.',
            'Seguimiento procesal.',
            'Elaboración de promociones necesarias durante el procedimiento.',
          ],
        ),

        const SizedBox(height: 28),

        const _SectionTitle(
          icon: Icons.emergency_rounded,
          title: 'SERVICIO DE EMERGENCIA PENAL',
          description:
              'Atención inicial ante una detención o requerimiento de autoridad.',
          isEmergency: true,
        ),

        const SizedBox(height: 16),

        const _PlanMiniCard(
          icon: Icons.sos_rounded,
          title: 'BOTÓN DE EMERGENCIA LEGAL',
          subtitle: 'Solicitud de atención jurídica inmediata',
          price: 'Servicio adicional',
          description:
              'Permite solicitar atención profesional ante una situación de detención o requerimiento de autoridad.',
          benefits: [
            'Contacto inmediato con abogado penalista.',
            'Orientación telefónica inmediata.',
            'Comunicación con familiares autorizados.',
            'Evaluación inicial de la situación jurídica.',
            'Coordinación para asistencia profesional.',
            'Seguimiento inicial del caso.',
          ],
          isEmergency: true,
        ),

        const SizedBox(height: 24),

        _BackFullButton(
          onPressed: _regresarAlSelector,
        ),

        const SizedBox(height: 12),

        _PrimaryButton(
          text: 'Continuar al panel',
          onPressed: widget.onContinuar,
        ),
      ],
    );
  }
}

// ============================================================
// TARJETA SELECTORA DE TIPO DE PROTECCIÓN
// ============================================================

class _TipoProteccionCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String description;
  final String buttonText;
  final VoidCallback onPressed;

  const _TipoProteccionCard({
    required this.icon,
    required this.title,
    required this.description,
    required this.buttonText,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(24),
        child: Ink(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: const Color(0xFFF8F5EF),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: const Color(0xFFE4D6B8),
              width: 1.2,
            ),
          ),
          child: Column(
            children: [
              Container(
                width: 62,
                height: 62,
                decoration: BoxDecoration(
                  color: const Color(0xFFF3E8CD),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Icon(
                  icon,
                  size: 32,
                  color: const Color(0xFF6B4E16),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 17,
                  height: 1.25,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFF1F1F1F),
                ),
              ),
              const SizedBox(height: 9),
              Text(
                description,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 13.5,
                  height: 1.4,
                  color: Color(0xFF666666),
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    buttonText,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFF6B4E16),
                    ),
                  ),
                  const SizedBox(width: 5),
                  const Icon(
                    Icons.arrow_forward_rounded,
                    size: 18,
                    color: Color(0xFF6B4E16),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================
// TARJETA DE PLAN
// ============================================================

class _PlanMiniCard extends StatefulWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final String price;
  final String description;
  final List<String> benefits;
  final String? mainBenefit;
  final bool isEmergency;

  const _PlanMiniCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.price,
    required this.description,
    required this.benefits,
    this.mainBenefit,
    this.isEmergency = false,
  });

  @override
  State<_PlanMiniCard> createState() => _PlanMiniCardState();
}

class _PlanMiniCardState extends State<_PlanMiniCard> {
  bool _expandido = false;

  @override
  Widget build(BuildContext context) {
    final colorPrincipal = widget.isEmergency
        ? const Color(0xFF9E2A2B)
        : const Color(0xFF6B4E16);

    final colorFondo = widget.isEmergency
        ? const Color(0xFFFFF5F4)
        : const Color(0xFFF8F5EF);

    final colorBorde = widget.isEmergency
        ? const Color(0xFFE8C4C1)
        : const Color(0xFFE7DEC9);

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: colorFondo,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: colorBorde,
          width: 1.1,
        ),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        color: colorPrincipal.withValues(alpha: 0.10),
                        borderRadius: BorderRadius.circular(15),
                      ),
                      child: Icon(
                        widget.icon,
                        color: colorPrincipal,
                        size: 25,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.title,
                            style: const TextStyle(
                              fontSize: 16.5,
                              fontWeight: FontWeight.w900,
                              color: Color(0xFF1F1F1F),
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            widget.subtitle,
                            style: TextStyle(
                              fontSize: 12.5,
                              height: 1.3,
                              color: colorPrincipal,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 14),

                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.85),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    widget.price,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w900,
                      color: colorPrincipal,
                    ),
                  ),
                ),

                const SizedBox(height: 13),

                Text(
                  widget.description,
                  style: const TextStyle(
                    fontSize: 13.3,
                    height: 1.4,
                    color: Color(0xFF5F5F5F),
                    fontWeight: FontWeight.w500,
                  ),
                ),

                AnimatedCrossFade(
                  firstChild: const SizedBox.shrink(),
                  secondChild: Padding(
                    padding: const EdgeInsets.only(top: 17),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Incluye:',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w900,
                            color: Color(0xFF1F1F1F),
                          ),
                        ),

                        const SizedBox(height: 11),

                        ...widget.benefits.map(
                          (benefit) => Padding(
                            padding: const EdgeInsets.only(
                              bottom: 9,
                            ),
                            child: Row(
                              crossAxisAlignment:
                                  CrossAxisAlignment.start,
                              children: [
                                Padding(
                                  padding:
                                      const EdgeInsets.only(top: 1),
                                  child: Icon(
                                    Icons.check_circle_rounded,
                                    color: colorPrincipal,
                                    size: 17,
                                  ),
                                ),
                                const SizedBox(width: 9),
                                Expanded(
                                  child: Text(
                                    benefit,
                                    style: const TextStyle(
                                      fontSize: 12.9,
                                      height: 1.38,
                                      color: Color(0xFF555555),
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),

                        if (widget.mainBenefit != null) ...[
                          const SizedBox(height: 8),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: Colors.white
                                  .withValues(alpha: 0.82),
                              borderRadius:
                                  BorderRadius.circular(15),
                            ),
                            child: Column(
                              crossAxisAlignment:
                                  CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Beneficio principal',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w900,
                                    color: colorPrincipal,
                                  ),
                                ),
                                const SizedBox(height: 5),
                                Text(
                                  widget.mainBenefit!,
                                  style: const TextStyle(
                                    fontSize: 12.8,
                                    height: 1.4,
                                    color: Color(0xFF555555),
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  crossFadeState: _expandido
                      ? CrossFadeState.showSecond
                      : CrossFadeState.showFirst,
                  duration: const Duration(milliseconds: 220),
                  sizeCurve: Curves.easeInOut,
                ),
              ],
            ),
          ),

          InkWell(
            onTap: () {
              setState(() {
                _expandido = !_expandido;
              });
            },
            borderRadius: const BorderRadius.vertical(
              bottom: Radius.circular(22),
            ),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(
                vertical: 13,
              ),
              decoration: BoxDecoration(
                border: Border(
                  top: BorderSide(
                    color: colorBorde,
                    width: 1,
                  ),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    _expandido
                        ? 'Ocultar beneficios'
                        : 'Ver beneficios',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w900,
                      color: colorPrincipal,
                    ),
                  ),
                  const SizedBox(width: 5),
                  AnimatedRotation(
                    turns: _expandido ? 0.5 : 0,
                    duration: const Duration(milliseconds: 220),
                    child: Icon(
                      Icons.keyboard_arrow_down_rounded,
                      size: 21,
                      color: colorPrincipal,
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

// ============================================================
// TÍTULO DE SECCIÓN
// ============================================================

class _SectionTitle extends StatelessWidget {
  final IconData icon;
  final String title;
  final String description;
  final bool isEmergency;

  const _SectionTitle({
    required this.icon,
    required this.title,
    required this.description,
    this.isEmergency = false,
  });

  @override
  Widget build(BuildContext context) {
    final color = isEmergency
        ? const Color(0xFF9E2A2B)
        : const Color(0xFF6B4E16);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(19),
        border: Border.all(
          color: color.withValues(alpha: 0.18),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            icon,
            size: 27,
            color: color,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                    color: color,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  description,
                  style: const TextStyle(
                    fontSize: 12.8,
                    height: 1.4,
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

// ============================================================
// BOTÓN REGRESAR PEQUEÑO
// ============================================================

class _BackButton extends StatelessWidget {
  final String text;
  final VoidCallback onPressed;

  const _BackButton({
    required this.text,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onPressed,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: 4,
          vertical: 7,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.arrow_back_ios_new_rounded,
              size: 17,
              color: Color(0xFF6B4E16),
            ),
            const SizedBox(width: 7),
            Text(
              text,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w900,
                color: Color(0xFF6B4E16),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// BOTÓN REGRESAR GRANDE
// ============================================================

class _BackFullButton extends StatelessWidget {
  final VoidCallback onPressed;

  const _BackFullButton({
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: OutlinedButton.icon(
        onPressed: onPressed,
        icon: const Icon(
          Icons.arrow_back_rounded,
          size: 20,
        ),
        label: const Text(
          'Ver el otro tipo de protección',
          style: TextStyle(
            fontSize: 14.5,
            fontWeight: FontWeight.w900,
          ),
        ),
        style: OutlinedButton.styleFrom(
          foregroundColor: const Color(0xFF6B4E16),
          side: const BorderSide(
            color: Color(0xFFD8C9A8),
            width: 1.2,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
    );
  }
}

// ============================================================
// BOTÓN PRINCIPAL
// ============================================================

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

// ============================================================
// BOTÓN SECUNDARIO
// ============================================================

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