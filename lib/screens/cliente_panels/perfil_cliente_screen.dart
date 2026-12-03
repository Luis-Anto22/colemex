import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../services/api_services/api_client.dart';
import '../../theme/legal_chrome_theme_controller.dart';

class PerfilClienteScreen extends StatefulWidget {
  const PerfilClienteScreen({super.key});

  @override
  State<PerfilClienteScreen> createState() => _PerfilClienteScreenState();
}

class _PerfilClienteScreenState extends State<PerfilClienteScreen> {
  static const Color _gold = Color(0xFFD6A84F);
  static const Color _green = Color(0xFF54C26B);

  final ApiClient _api = ApiClient();

  final _nombreCtrl = TextEditingController();
  final _correoCtrl = TextEditingController();
  final _telefonoCtrl = TextEditingController();
  final _ciudadCtrl = TextEditingController();

  bool _cargando = true;
  bool _guardando = false;
  int? _clienteId;

  @override
  void initState() {
    super.initState();
    LegalChromeThemeController.init();
    _cargarPerfil();
  }

  @override
  void dispose() {
    _nombreCtrl.dispose();
    _correoCtrl.dispose();
    _telefonoCtrl.dispose();
    _ciudadCtrl.dispose();
    super.dispose();
  }

  Future<void> _cargarPerfil() async {
    final prefs = await SharedPreferences.getInstance();
    final id = prefs.getInt('id') ?? 0;

    if (id <= 0) {
      if (!mounted) return;
      setState(() => _cargando = false);
      return;
    }

    _clienteId = id;

    try {
      final res = await _api.get('/clientes/$id');

      if (!mounted) return;

      if (res['success'] == true) {
        final cliente = Map<String, dynamic>.from(res['cliente'] ?? {});

        _nombreCtrl.text = (cliente['nombre'] ?? '').toString();
        _correoCtrl.text = (cliente['correo'] ?? '').toString();
        _telefonoCtrl.text = (cliente['telefono'] ?? '').toString();
        _ciudadCtrl.text = (cliente['ciudad'] ?? '').toString();
      }
    } catch (_) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No se pudo cargar tu perfil.'),
          backgroundColor: Color(0xFFB91C1C),
        ),
      );
    }

    if (!mounted) return;
    setState(() => _cargando = false);
  }

  Future<void> _guardar() async {
    if (_clienteId == null) return;

    final nombre = _nombreCtrl.text.trim();
    final telefono = _telefonoCtrl.text.trim();
    final ciudad = _ciudadCtrl.text.trim();

    if (nombre.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('El nombre es obligatorio.'),
          backgroundColor: Color(0xFFB91C1C),
        ),
      );
      return;
    }

    setState(() => _guardando = true);

    try {
      final res = await _api.put('/clientes/$_clienteId', {
        'nombre': nombre,
        'telefono': telefono,
        'ciudad': ciudad,
      });

      if (!mounted) return;

      final success = res['success'] == true;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            success
                ? 'Perfil actualizado correctamente'
                : (res['message'] ?? res['mensaje'] ?? 'Error al actualizar'),
          ),
          backgroundColor:
              success ? const Color(0xFF166534) : const Color(0xFFB91C1C),
        ),
      );
    } catch (_) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No se pudo actualizar tu perfil.'),
          backgroundColor: Color(0xFFB91C1C),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _guardando = false);
      }
    }
  }

  bool get _modoOscuro =>
      LegalChromeThemeController.modoOscuro.value;

  Color get _pageBackground =>
      _modoOscuro ? const Color(0xFF07111F) : const Color(0xFFF6F8FC);

  Color get _surface =>
      _modoOscuro ? const Color(0xFF0F1B2B) : Colors.white;

  Color get _surfaceSoft =>
      _modoOscuro ? const Color(0xFF132237) : const Color(0xFFEEF2F7);

  Color get _primaryText =>
      _modoOscuro ? Colors.white : const Color(0xFF15243A);

  Color get _secondaryText =>
      _modoOscuro ? const Color(0xFFAAB5C4) : const Color(0xFF68768A);

  Color get _lineColor => _modoOscuro
      ? Colors.white.withValues(alpha: 0.075)
      : const Color(0xFFDDE3EB);

  Color get _goldVisual =>
      _modoOscuro ? const Color(0xFFD8B15C) : const Color(0xFFC39538);

  String _primerNombre() {
    final nombre = _nombreCtrl.text.trim();
    if (nombre.isEmpty) return 'Cliente';
    return nombre.split(' ').first;
  }

  Widget _buildLoading() {
    return Scaffold(
      backgroundColor: _pageBackground,
      body: Stack(
        children: [
          _buildGlow(),
          Center(
            child: CircularProgressIndicator(color: _goldVisual),
          ),
        ],
      ),
    );
  }

  Widget _buildGlow() {
    return Positioned(
      top: -100,
      left: -100,
      right: -100,
      height: 300,
      child: Container(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: Alignment.topCenter,
            radius: 0.9,
            colors: _modoOscuro
                ? [
                    const Color(0xFF233653).withValues(alpha: 0.9),
                    const Color(0xFF0B1420).withValues(alpha: 0.74),
                    _pageBackground.withValues(alpha: 0),
                  ]
                : [
                    const Color(0xFFDCE7F4).withValues(alpha: 0.92),
                    const Color(0xFFEAF0F7).withValues(alpha: 0.72),
                    _pageBackground.withValues(alpha: 0),
                  ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      children: [
        InkWell(
          onTap: () => Navigator.pop(context),
          borderRadius: BorderRadius.circular(999),
          child: Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: _surface,
              shape: BoxShape.circle,
              border: Border.all(
                color: _lineColor,
              ),
            ),
            child: Icon(
              Icons.arrow_back_rounded,
              color: _primaryText,
            ),
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Text(
            'Mi perfil',
            style: TextStyle(
              color: _primaryText,
              fontSize: 28,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildProfileCard() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(
          color: _lineColor,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: _modoOscuro ? 0.28 : 0.08),
            blurRadius: 22,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            right: -40,
            top: -30,
            child: Container(
              width: 150,
              height: 150,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: _gold.withValues(alpha: 0.07),
              ),
            ),
          ),
          Row(
            children: [
              Container(
                width: 74,
                height: 74,
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _surfaceSoft,
                  border: Border.all(
                    color: _gold.withValues(alpha: 0.8),
                    width: 1.3,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: _gold.withValues(alpha: 0.14),
                      blurRadius: 18,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: ClipOval(
                  child: Image.asset(
                    'assets/iconos/logo.png',
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) {
                      return Container(
                        color: _surfaceSoft,
                        child: Icon(
                          Icons.person_rounded,
                          color: _primaryText,
                          size: 38,
                        ),
                      );
                    },
                  ),
                ),
              ),
              const SizedBox(width: 15),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _nombreCtrl.text.trim().isEmpty
                          ? 'Cliente AppBogator'
                          : _nombreCtrl.text.trim(),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: _primaryText,
                        fontSize: 19,
                        fontWeight: FontWeight.w900,
                        height: 1.1,
                      ),
                    ),
                    const SizedBox(height: 7),
                    Text(
                      _correoCtrl.text.trim().isEmpty
                          ? 'Correo no registrado'
                          : _correoCtrl.text.trim(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: _secondaryText,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 7,
                      runSpacing: 7,
                      children: [
                        _buildChip(
                          icon: Icons.verified_user_rounded,
                          text: 'Cliente',
                          color: _gold,
                        ),
                        _buildChip(
                          icon: Icons.check_circle_rounded,
                          text: 'Activo',
                          color: _green,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildChip({
    required IconData icon,
    required String text,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.13),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.24)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 14),
          const SizedBox(width: 5),
          Text(
            text,
            style: TextStyle(
              color: color,
              fontSize: 11.5,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 2, bottom: 10),
      child: Text(
        title,
        style: TextStyle(
          color: _primaryText,
          fontSize: 18,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }

  Widget _buildInputCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: _lineColor,
        ),
      ),
      child: Column(
        children: [
          _PremiumTextField(
            controller: _nombreCtrl,
            label: 'Nombre completo',
            hint: 'Escribe tu nombre',
            icon: Icons.person_outline_rounded,
            enabled: !_guardando,
            onChanged: (_) => setState(() {}),
            primaryText: _primaryText,
            secondaryText: _secondaryText,
            surfaceSoft: _surfaceSoft,
            borderColor: _lineColor,
            gold: _goldVisual,
          ),
          const SizedBox(height: 13),
          _PremiumTextField(
            controller: _correoCtrl,
            label: 'Correo electrónico',
            hint: 'Correo registrado',
            icon: Icons.email_outlined,
            enabled: false,
            primaryText: _primaryText,
            secondaryText: _secondaryText,
            surfaceSoft: _surfaceSoft,
            borderColor: _lineColor,
            gold: _goldVisual,
          ),
          const SizedBox(height: 13),
          _PremiumTextField(
            controller: _telefonoCtrl,
            label: 'Teléfono',
            hint: 'Ej. 55 1234 5678',
            icon: Icons.phone_outlined,
            keyboardType: TextInputType.phone,
            enabled: !_guardando,
            primaryText: _primaryText,
            secondaryText: _secondaryText,
            surfaceSoft: _surfaceSoft,
            borderColor: _lineColor,
            gold: _goldVisual,
          ),
          const SizedBox(height: 13),
          _PremiumTextField(
            controller: _ciudadCtrl,
            label: 'Ciudad',
            hint: 'Ej. Chalco, Estado de México',
            icon: Icons.location_on_outlined,
            enabled: !_guardando,
            primaryText: _primaryText,
            secondaryText: _secondaryText,
            surfaceSoft: _surfaceSoft,
            borderColor: _lineColor,
            gold: _goldVisual,
          ),
        ],
      ),
    );
  }

  Widget _buildInfoCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _surfaceSoft,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: _lineColor,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 39,
            height: 39,
            decoration: BoxDecoration(
              color: _gold.withValues(alpha: 0.13),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              Icons.lock_outline_rounded,
              color: _goldVisual,
              size: 21,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Tu correo está protegido y no se puede editar desde esta pantalla. Para cambiarlo, solicita soporte.',
              style: TextStyle(
                color: _secondaryText,
                height: 1.35,
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSaveButton() {
    return SizedBox(
      height: 56,
      width: double.infinity,
      child: ElevatedButton(
        onPressed: _guardando ? null : _guardar,
        style: ElevatedButton.styleFrom(
          backgroundColor: _goldVisual,
          disabledBackgroundColor: _surfaceSoft,
          foregroundColor: const Color(0xFF111827),
          disabledForegroundColor: _secondaryText,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
        ),
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 180),
          child: _guardando
              ? const Row(
                  key: ValueKey('loading'),
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SizedBox(
                      width: 19,
                      height: 19,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.2,
                        color: Color(0xFF111827),
                      ),
                    ),
                    SizedBox(width: 10),
                    Text(
                      'Guardando...',
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 15,
                      ),
                    ),
                  ],
                )
              : const Row(
                  key: ValueKey('save'),
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.save_rounded),
                    SizedBox(width: 9),
                    Text(
                      'Guardar cambios',
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 15,
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: LegalChromeThemeController.modoOscuro,
      builder: (context, _, __) {
        if (_cargando) {
          return _buildLoading();
        }

        return Scaffold(
      backgroundColor: _pageBackground,
      body: Stack(
        children: [
          _buildGlow(),
          SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(18, 14, 18, 26),
              children: [
                _buildHeader(),
                const SizedBox(height: 20),
                _buildProfileCard(),
                const SizedBox(height: 22),
                _buildSectionTitle('Información personal'),
                _buildInputCard(),
                const SizedBox(height: 14),
                _buildInfoCard(),
                const SizedBox(height: 22),
                _buildSaveButton(),
                const SizedBox(height: 8),
                Center(
                  child: Text(
                    'Hola, ${_primerNombre()}',
                    style: TextStyle(
                      color: _secondaryText.withValues(alpha: 0.78),
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
        );
      },
    );
  }
}

class _PremiumTextField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final String hint;
  final IconData icon;
  final bool enabled;
  final TextInputType? keyboardType;
  final ValueChanged<String>? onChanged;
  final Color primaryText;
  final Color secondaryText;
  final Color surfaceSoft;
  final Color borderColor;
  final Color gold;

  const _PremiumTextField({
    required this.controller,
    required this.label,
    required this.hint,
    required this.icon,
    required this.primaryText,
    required this.secondaryText,
    required this.surfaceSoft,
    required this.borderColor,
    required this.gold,
    this.enabled = true,
    this.keyboardType,
    this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final disabledText = secondaryText.withValues(alpha: 0.68);
    final disabledBorder = borderColor.withValues(alpha: 0.72);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            color: secondaryText,
            fontSize: 12.5,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 7),
        TextField(
          controller: controller,
          enabled: enabled,
          keyboardType: keyboardType,
          onChanged: onChanged,
          style: TextStyle(
            color: enabled ? primaryText : disabledText,
            fontWeight: FontWeight.w800,
          ),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: TextStyle(
              color: secondaryText.withValues(alpha: 0.68),
              fontWeight: FontWeight.w600,
            ),
            prefixIcon: Icon(
              icon,
              color: enabled ? gold : disabledText,
              size: 22,
            ),
            filled: true,
            fillColor: enabled
                ? surfaceSoft
                : surfaceSoft.withValues(alpha: 0.72),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 15,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide(color: borderColor),
            ),
            disabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide(color: disabledBorder),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide(color: gold, width: 1.2),
            ),
          ),
        ),
      ],
    );
  }
}
