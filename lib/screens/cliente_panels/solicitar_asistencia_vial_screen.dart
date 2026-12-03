import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../services/api_services/api_client.dart';
import '../../services/api_services/asistencia_vial_api.dart';
import '../../theme/legal_chrome_theme_controller.dart';

class SolicitarAsistenciaVialScreen extends StatefulWidget {
  const SolicitarAsistenciaVialScreen({super.key});

  @override
  State<SolicitarAsistenciaVialScreen> createState() =>
      _SolicitarAsistenciaVialScreenState();
}

class _SolicitarAsistenciaVialScreenState
    extends State<SolicitarAsistenciaVialScreen> {
  static const Color _red = Color(0xFFB8322D);
  static const Color _orange = Color(0xFFF59E0B);
  static const Color _green = Color(0xFF54C26B);

  final AsistenciaVialApi api = AsistenciaVialApi(ApiClient());

  final marcaCtrl = TextEditingController();
  final modeloCtrl = TextEditingController();
  final anioCtrl = TextEditingController();
  final colorCtrl = TextEditingController();
  final placasCtrl = TextEditingController();
  final descripcionCtrl = TextEditingController();
  final direccionCtrl = TextEditingController();

  bool cargando = true;
  bool enviando = false;
  String mensaje = '';

  int clienteId = 0;
  int? tipoAuxilioId;

  List<dynamic> tipos = [];

  @override
  void initState() {
    super.initState();
    LegalChromeThemeController.init();
    _cargar();
  }

  @override
  void dispose() {
    marcaCtrl.dispose();
    modeloCtrl.dispose();
    anioCtrl.dispose();
    colorCtrl.dispose();
    placasCtrl.dispose();
    descripcionCtrl.dispose();
    direccionCtrl.dispose();
    super.dispose();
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

  Future<void> _cargar() async {
    final prefs = await SharedPreferences.getInstance();
    clienteId = prefs.getInt('id') ?? 0;

    if (clienteId <= 0) {
      if (!mounted) return;

      setState(() {
        cargando = false;
        mensaje = 'ID de cliente no válido';
      });
      return;
    }

    try {
      final data = await api.getTiposAuxilio();

      if (!mounted) return;

      setState(() {
        tipos = data;
        cargando = false;
        mensaje = '';
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        cargando = false;
        mensaje = 'No se pudieron cargar los tipos de auxilio.';
      });

      debugPrint('Error cargando tipos de auxilio: $e');
    }
  }

  String _txt(dynamic value, [String fallback = '']) {
    if (value == null) return fallback;

    final text = value.toString().trim();

    return text.isEmpty ? fallback : text;
  }

  int _toInt(dynamic value) {
    if (value is int) return value;

    return int.tryParse(value.toString()) ?? 0;
  }

  Future<void> _solicitar() async {
    if (tipoAuxilioId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Selecciona un tipo de auxilio'),
          backgroundColor: Color(0xFFB45309),
        ),
      );
      return;
    }

    setState(() {
      enviando = true;
    });

    try {
      await api.crearSolicitud(
        clienteId: clienteId,
        tipoAuxilioId: tipoAuxilioId!,
        vehiculoMarca: marcaCtrl.text.trim(),
        vehiculoModelo: modeloCtrl.text.trim(),
        vehiculoAnio: anioCtrl.text.trim(),
        vehiculoColor: colorCtrl.text.trim(),
        placas: placasCtrl.text.trim(),
        descripcion: descripcionCtrl.text.trim(),
        direccion: direccionCtrl.text.trim(),
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Solicitud enviada correctamente'),
          backgroundColor: Color(0xFF166534),
        ),
      );

      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;

      setState(() {
        enviando = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No se pudo enviar la solicitud. Intenta nuevamente.'),
          backgroundColor: Color(0xFFB91C1C),
        ),
      );

      debugPrint('Error enviando asistencia vial: $e');
    }
  }

  InputDecoration _dec(
    String label,
    IconData icon, {
    String? hint,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      labelStyle: TextStyle(
        color: _secondaryText,
        fontWeight: FontWeight.w700,
      ),
      hintStyle: TextStyle(
        color: _secondaryText.withValues(alpha: 0.68),
        fontWeight: FontWeight.w600,
      ),
      prefixIcon: Icon(
        icon,
        color: _goldVisual,
      ),
      filled: true,
      fillColor: _surfaceSoft,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 14,
        vertical: 16,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(
          color: _lineColor,
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(
          color: _goldVisual,
          width: 1.2,
        ),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(
          color: _red,
        ),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(
          color: _red,
          width: 1.2,
        ),
      ),
    );
  }

  Widget _buildGlow() {
    return Positioned(
      top: -95,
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
                    const Color(0xFF1D3858).withValues(alpha: 0.88),
                    const Color(0xFF0B1420).withValues(alpha: 0.72),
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

  Widget _buildHeader(bool compact) {
    return Container(
      padding: EdgeInsets.all(compact ? 17 : 20),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: _lineColor),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(
              alpha: _modoOscuro ? 0.22 : 0.07,
            ),
            blurRadius: 22,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            right: -44,
            top: -46,
            child: Container(
              width: 150,
              height: 150,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: _goldVisual.withValues(alpha: 0.07),
              ),
            ),
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              InkWell(
                onTap: () => Navigator.pop(context),
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: _surfaceSoft,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: _lineColor),
                  ),
                  child: Icon(
                    Icons.arrow_back_rounded,
                    color: _primaryText,
                  ),
                ),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Asistencia vial',
                      style: TextStyle(
                        color: _primaryText,
                        fontSize: compact ? 24 : 27,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.4,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Solicita apoyo para tu vehículo de forma rápida y segura.',
                      style: TextStyle(
                        color: _secondaryText,
                        fontSize: compact ? 12.5 : 13.5,
                        height: 1.3,
                        fontWeight: FontWeight.w600,
                      ),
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

  Widget _buildHeroCard(bool compact) {
    return Container(
      height: compact ? 176 : 190,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF163451),
            Color(0xFF0A1B2D),
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(
              alpha: _modoOscuro ? 0.25 : 0.12,
            ),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Positioned(
            right: -18,
            top: -16,
            bottom: -16,
            width: 180,
            child: Opacity(
              opacity: 0.16,
              child: Image.asset(
                'assets/iconos/mazo-libro.png',
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => const SizedBox.shrink(),
              ),
            ),
          ),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                  colors: [
                    const Color(0xFF0E2946).withValues(alpha: 0.98),
                    const Color(0xFF0E2946).withValues(alpha: 0.82),
                    const Color(0xFF0A1B2D).withValues(alpha: 0.32),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(22),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: _orange.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: _orange.withValues(alpha: 0.28),
                          ),
                        ),
                        child: const Text(
                          'ASISTENCIA RÁPIDA',
                          style: TextStyle(
                            color: Color(0xFFFFC15C),
                            fontSize: 10.5,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Cuéntanos qué pasó.',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: compact ? 23 : 27,
                          fontWeight: FontWeight.w900,
                          height: 1.05,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Completa los datos y enviaremos tu solicitud al servicio disponible.',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.72),
                          fontSize: compact ? 12 : 13.5,
                          height: 1.3,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Container(
                  width: compact ? 76 : 86,
                  height: compact ? 76 : 86,
                  decoration: BoxDecoration(
                    color: _orange.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color: _orange.withValues(alpha: 0.30),
                    ),
                  ),
                  child: const Icon(
                    Icons.car_repair_rounded,
                    color: Colors.white,
                    size: 42,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(
    String title,
    String subtitle,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            color: _primaryText,
            fontSize: 18,
            fontWeight: FontWeight.w900,
            letterSpacing: -0.2,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          subtitle,
          style: TextStyle(
            color: _secondaryText,
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            height: 1.3,
          ),
        ),
      ],
    );
  }

  Widget _buildFormCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: _lineColor),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(
              alpha: _modoOscuro ? 0.12 : 0.04,
            ),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          DropdownButtonFormField<int>(
            initialValue: tipoAuxilioId,
            dropdownColor: _surface,
            iconEnabledColor: _secondaryText,
            style: TextStyle(
              color: _primaryText,
              fontWeight: FontWeight.w700,
            ),
            decoration: _dec(
              'Tipo de auxilio',
              Icons.build_rounded,
              hint: 'Selecciona una opción',
            ),
            items: tipos.map<DropdownMenuItem<int>>((item) {
              final map = Map<String, dynamic>.from(item as Map);
              final id = _toInt(map['id']);
              final nombre = _txt(map['nombre'], 'Auxilio');

              return DropdownMenuItem<int>(
                value: id,
                child: Text(
                  nombre,
                  style: TextStyle(
                    color: _primaryText,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              );
            }).toList(),
            onChanged: enviando
                ? null
                : (value) {
                    setState(() {
                      tipoAuxilioId = value;
                    });
                  },
          ),
          const SizedBox(height: 14),
          TextField(
            controller: marcaCtrl,
            enabled: !enviando,
            style: TextStyle(color: _primaryText),
            decoration: _dec('Marca', Icons.directions_car_rounded),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: modeloCtrl,
            enabled: !enviando,
            style: TextStyle(color: _primaryText),
            decoration: _dec('Modelo', Icons.car_rental_rounded),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: anioCtrl,
                  enabled: !enviando,
                  keyboardType: TextInputType.number,
                  style: TextStyle(color: _primaryText),
                  decoration: _dec(
                    'Año',
                    Icons.calendar_month_rounded,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: colorCtrl,
                  enabled: !enviando,
                  style: TextStyle(color: _primaryText),
                  decoration: _dec(
                    'Color',
                    Icons.palette_outlined,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: placasCtrl,
            enabled: !enviando,
            textCapitalization: TextCapitalization.characters,
            style: TextStyle(color: _primaryText),
            decoration: _dec(
              'Placas',
              Icons.pin_rounded,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLocationCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: _lineColor),
      ),
      child: Column(
        children: [
          TextField(
            controller: direccionCtrl,
            enabled: !enviando,
            maxLines: 2,
            style: TextStyle(color: _primaryText),
            decoration: _dec(
              'Ubicación o referencia',
              Icons.location_on_rounded,
              hint: 'Ej. Av. principal, frente a...',
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: descripcionCtrl,
            enabled: !enviando,
            minLines: 3,
            maxLines: 4,
            style: TextStyle(color: _primaryText),
            decoration: _dec(
              'Descripción del problema',
              Icons.notes_rounded,
              hint: 'Describe brevemente qué le ocurrió al vehículo',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSafetyNote() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _modoOscuro
            ? const Color(0xFF122333)
            : const Color(0xFFF0F5FA),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _lineColor),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: _green.withValues(alpha: 0.13),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.verified_user_rounded,
              color: _green,
              size: 21,
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Text(
              'Revisa que la información sea correcta. Estos datos ayudan a ubicarte y asignar el auxilio adecuado.',
              style: TextStyle(
                color: _secondaryText,
                fontWeight: FontWeight.w600,
                height: 1.35,
                fontSize: 12.8,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSubmitButton() {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: ElevatedButton.icon(
        onPressed: enviando ? null : _solicitar,
        style: ElevatedButton.styleFrom(
          backgroundColor: _goldVisual,
          foregroundColor: const Color(0xFF172033),
          disabledBackgroundColor: _surfaceSoft,
          disabledForegroundColor: _secondaryText,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
        ),
        icon: enviando
            ? const SizedBox(
                width: 19,
                height: 19,
                child: CircularProgressIndicator(
                  strokeWidth: 2.2,
                  color: Color(0xFF172033),
                ),
              )
            : const Icon(
                Icons.send_rounded,
                size: 20,
              ),
        label: Text(
          enviando ? 'Enviando solicitud...' : 'Solicitar asistencia',
          style: const TextStyle(
            fontWeight: FontWeight.w900,
            fontSize: 15,
          ),
        ),
      ),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: _surface,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: _lineColor),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 58,
                height: 58,
                decoration: BoxDecoration(
                  color: _red.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.error_outline_rounded,
                  color: _red,
                  size: 29,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                mensaje,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: _primaryText,
                  fontWeight: FontWeight.w800,
                  height: 1.3,
                ),
              ),
              const SizedBox(height: 14),
              OutlinedButton.icon(
                onPressed: _cargar,
                style: OutlinedButton.styleFrom(
                  foregroundColor: _goldVisual,
                  side: BorderSide(color: _goldVisual),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                icon: const Icon(Icons.refresh_rounded),
                label: const Text(
                  'Reintentar',
                  style: TextStyle(fontWeight: FontWeight.w800),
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
        final compact = MediaQuery.of(context).size.width < 380;

        return Scaffold(
          backgroundColor: _pageBackground,
          body: Stack(
            children: [
              _buildGlow(),
              SafeArea(
                child: cargando
                    ? Center(
                        child: CircularProgressIndicator(
                          color: _goldVisual,
                        ),
                      )
                    : mensaje.isNotEmpty
                        ? _buildErrorState()
                        : ListView(
                            physics: const BouncingScrollPhysics(),
                            padding: const EdgeInsets.fromLTRB(
                              18,
                              14,
                              18,
                              28,
                            ),
                            children: [
                              _buildHeader(compact),
                              const SizedBox(height: 16),
                              _buildHeroCard(compact),
                              const SizedBox(height: 24),
                              _buildSectionTitle(
                                'Datos del vehículo',
                                'Indica el tipo de auxilio y la información principal.',
                              ),
                              const SizedBox(height: 11),
                              _buildFormCard(),
                              const SizedBox(height: 22),
                              _buildSectionTitle(
                                'Ubicación y problema',
                                'Agrega una referencia y cuéntanos qué ocurrió.',
                              ),
                              const SizedBox(height: 11),
                              _buildLocationCard(),
                              const SizedBox(height: 14),
                              _buildSafetyNote(),
                              const SizedBox(height: 22),
                              _buildSubmitButton(),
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
