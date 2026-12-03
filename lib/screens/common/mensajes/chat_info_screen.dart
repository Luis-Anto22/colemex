import 'package:flutter/material.dart';

import '../../../services/api_services/mensajes_api.dart';
import '../../../theme/legal_chrome_theme_controller.dart';

class ChatInfoScreen extends StatefulWidget {
  final int conversacionId;
  final String usuarioTipo; // cliente | profesional
  final int usuarioId;

  const ChatInfoScreen({
    super.key,
    required this.conversacionId,
    required this.usuarioTipo,
    required this.usuarioId,
  });

  @override
  State<ChatInfoScreen> createState() => _ChatInfoScreenState();
}

class _ChatInfoScreenState extends State<ChatInfoScreen> {
  static const Color _red = Color(0xFFEF4444);
  static const Color _green = Color(0xFF54C26B);

  final MensajesApi _api = MensajesApi();

  bool _cargando = true;
  bool _procesando = false;
  String _error = '';

  Map<String, dynamic> _conversacion = {};
  Map<String, dynamic> _contacto = {};
  Map<String, dynamic> _caso = {};
  Map<String, dynamic> _estadisticas = {};

  @override
  void initState() {
    super.initState();
    LegalChromeThemeController.init();
    _cargarInfo();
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

  Future<void> _cargarInfo() async {
    if (!mounted) return;

    setState(() {
      _cargando = true;
      _error = '';
    });

    try {
      final data = await _api.getInfoConversacion(
        conversacionId: widget.conversacionId,
        usuarioTipo: widget.usuarioTipo,
        usuarioId: widget.usuarioId,
      );

      if (!mounted) return;

      setState(() {
        _conversacion = _map(data['conversacion']);
        _contacto = _map(data['contacto']);
        _caso = _map(data['caso']);
        _estadisticas = _map(data['estadisticas']);
        _cargando = false;
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _cargando = false;
        _error = 'No se pudo cargar la información del chat.';
      });
    }
  }

  Map<String, dynamic> _map(dynamic value) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map) return Map<String, dynamic>.from(value);
    return {};
  }

  String _texto(dynamic value, [String fallback = '']) {
    if (value == null) return fallback;

    final text = value.toString().trim();

    return text.isEmpty ? fallback : text;
  }

  int _entero(dynamic value) {
    if (value is int) return value;
    return int.tryParse('${value ?? 0}') ?? 0;
  }

  bool get _notificacionesActivas {
    return _conversacion['notificaciones_activas'] != false;
  }

  bool get _bloqueado {
    return _conversacion['bloqueado'] == true ||
        _texto(_conversacion['estado']).toLowerCase() == 'bloqueada';
  }

  String get _nombreContacto {
    final nombre = _texto(_contacto['nombre']);

    if (nombre.isNotEmpty) return nombre;

    return widget.usuarioTipo == 'cliente' ? 'Profesional' : 'Cliente';
  }

  String get _tipoContacto {
    return widget.usuarioTipo == 'cliente' ? 'Profesional' : 'Cliente';
  }

  String _iniciales(String nombre) {
    final partes = nombre
        .trim()
        .split(' ')
        .where((p) => p.trim().isNotEmpty)
        .toList();

    if (partes.isEmpty) return '?';

    if (partes.length == 1) {
      return partes.first.substring(0, 1).toUpperCase();
    }

    return '${partes[0].substring(0, 1)}${partes[1].substring(0, 1)}'
        .toUpperCase();
  }

  Future<void> _cambiarNotificaciones() async {
    if (_procesando) return;

    setState(() => _procesando = true);

    try {
      final res = await _api.cambiarNotificaciones(
        conversacionId: widget.conversacionId,
        usuarioTipo: widget.usuarioTipo,
        usuarioId: widget.usuarioId,
        activas: !_notificacionesActivas,
      );

      if (!mounted) return;

      if (res['success'] == true) {
        await _cargarInfo();
      } else {
        _snack(
          res['message']?.toString() ?? 'No se pudo actualizar.',
        );
      }
    } catch (_) {
      if (!mounted) return;
      _snack('No se pudo actualizar notificaciones.');
    } finally {
      if (mounted) {
        setState(() => _procesando = false);
      }
    }
  }

  Future<void> _bloquearChat() async {
    final confirmar = await _confirmar(
      titulo: 'Bloquear chat',
      mensaje:
          'Si bloqueas esta conversación, ya no se podrán enviar mensajes en este chat.',
      accion: 'Bloquear',
      peligro: true,
    );

    if (confirmar != true || _procesando) return;

    setState(() => _procesando = true);

    try {
      final res = await _api.bloquearConversacion(
        conversacionId: widget.conversacionId,
        usuarioTipo: widget.usuarioTipo,
        usuarioId: widget.usuarioId,
      );

      if (!mounted) return;

      if (res['success'] == true) {
        await _cargarInfo();
      } else {
        _snack(
          res['message']?.toString() ?? 'No se pudo bloquear.',
        );
      }
    } catch (_) {
      if (!mounted) return;
      _snack('No se pudo bloquear la conversación.');
    } finally {
      if (mounted) {
        setState(() => _procesando = false);
      }
    }
  }

  Future<void> _vaciarChat() async {
    final confirmar = await _confirmar(
      titulo: 'Vaciar chat',
      mensaje:
          'Se ocultarán los mensajes solo para ti. La otra persona conservará su chat.',
      accion: 'Vaciar',
      peligro: true,
    );

    if (confirmar != true || _procesando) return;

    setState(() => _procesando = true);

    try {
      final res = await _api.vaciarConversacion(
        conversacionId: widget.conversacionId,
        usuarioTipo: widget.usuarioTipo,
        usuarioId: widget.usuarioId,
      );

      if (!mounted) return;

      if (res['success'] == true) {
        Navigator.pop(context, true);
      } else {
        _snack(
          res['message']?.toString() ?? 'No se pudo vaciar.',
        );
      }
    } catch (_) {
      if (!mounted) return;
      _snack('No se pudo vaciar el chat.');
    } finally {
      if (mounted) {
        setState(() => _procesando = false);
      }
    }
  }

  Future<bool?> _confirmar({
    required String titulo,
    required String mensaje,
    required String accion,
    bool peligro = false,
  }) {
    return showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(horizontal: 22),
          child: Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: _surface,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: _lineColor),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(
                    alpha: _modoOscuro ? 0.36 : 0.12,
                  ),
                  blurRadius: 30,
                  offset: const Offset(0, 12),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: (peligro ? _red : _goldVisual)
                            .withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(
                        peligro
                            ? Icons.warning_amber_rounded
                            : Icons.info_outline_rounded,
                        color: peligro ? _red : _goldVisual,
                      ),
                    ),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Text(
                        titulo,
                        style: TextStyle(
                          color: _primaryText,
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  mensaje,
                  style: TextStyle(
                    color: _secondaryText,
                    fontWeight: FontWeight.w600,
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: TextButton(
                        onPressed: () =>
                            Navigator.pop(dialogContext, false),
                        style: TextButton.styleFrom(
                          foregroundColor: _secondaryText,
                          minimumSize: const Size(double.infinity, 48),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(15),
                          ),
                        ),
                        child: const Text(
                          'Cancelar',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () =>
                            Navigator.pop(dialogContext, true),
                        style: ElevatedButton.styleFrom(
                          backgroundColor:
                              peligro ? _red : _goldVisual,
                          foregroundColor: peligro
                              ? Colors.white
                              : const Color(0xFF172033),
                          minimumSize: const Size(double.infinity, 48),
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(15),
                          ),
                        ),
                        child: Text(
                          accion,
                          style: const TextStyle(
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _snack(String mensaje) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(mensaje),
        backgroundColor: _red,
      ),
    );
  }

  Widget _glow() {
    return Positioned(
      top: -100,
      left: -100,
      right: -100,
      height: 280,
      child: Container(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: Alignment.topCenter,
            radius: 0.9,
            colors: _modoOscuro
                ? [
                    const Color(0xFF233653).withValues(alpha: 0.88),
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

  Widget _header() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 0),
      child: Row(
        children: [
          _TopButton(
            icon: Icons.arrow_back_rounded,
            onTap: () => Navigator.pop(context),
            surface: _surface,
            lineColor: _lineColor,
            iconColor: _primaryText,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              'Información del chat',
              style: TextStyle(
                color: _primaryText,
                fontSize: 24,
                fontWeight: FontWeight.w900,
                letterSpacing: -0.35,
              ),
            ),
          ),
          _TopButton(
            icon: Icons.refresh_rounded,
            onTap: _cargarInfo,
            surface: _surface,
            lineColor: _lineColor,
            iconColor: _goldVisual,
          ),
        ],
      ),
    );
  }

  Widget _perfilCard() {
    final foto = _texto(_contacto['foto']);
    final telefono = _texto(_contacto['telefono'], 'Sin teléfono');
    final correo = _texto(_contacto['correo'], 'Sin correo');
    final ciudad = _texto(_contacto['ciudad']);

    return Container(
      margin: const EdgeInsets.fromLTRB(18, 18, 18, 0),
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: _lineColor),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(
              alpha: _modoOscuro ? 0.18 : 0.06,
            ),
            blurRadius: 22,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            right: -50,
            top: -55,
            child: Container(
              width: 150,
              height: 150,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: _goldVisual.withValues(alpha: 0.06),
              ),
            ),
          ),
          Column(
            children: [
              Container(
                width: 96,
                height: 96,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _goldVisual.withValues(alpha: 0.12),
                  border: Border.all(
                    color: _goldVisual.withValues(alpha: 0.38),
                    width: 1.3,
                  ),
                ),
                child: foto.isNotEmpty
                    ? ClipOval(
                        child: Image.network(
                          foto,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) =>
                              _avatarTexto(),
                        ),
                      )
                    : _avatarTexto(),
              ),
              const SizedBox(height: 16),
              Text(
                _nombreContacto,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: _primaryText,
                  fontSize: 23,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 11,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: _goldVisual.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  _tipoContacto,
                  style: TextStyle(
                    color: _goldVisual,
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              const SizedBox(height: 18),
              _miniDato(Icons.phone_rounded, telefono),
              const SizedBox(height: 9),
              _miniDato(Icons.mail_rounded, correo),
              if (ciudad.isNotEmpty) ...[
                const SizedBox(height: 9),
                _miniDato(
                  Icons.location_on_rounded,
                  ciudad,
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _avatarTexto() {
    return Center(
      child: Text(
        _iniciales(_nombreContacto),
        style: TextStyle(
          color: _goldVisual,
          fontSize: 30,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }

  Widget _miniDato(
    IconData icon,
    String texto,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 10,
      ),
      decoration: BoxDecoration(
        color: _surfaceSoft,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: _lineColor),
      ),
      child: Row(
        children: [
          Icon(
            icon,
            color: _goldVisual,
            size: 17,
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              texto,
              textAlign: TextAlign.left,
              style: TextStyle(
                color: _secondaryText,
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _casoCard() {
    return _section(
      title: 'Caso relacionado',
      icon: Icons.folder_open_rounded,
      children: [
        _infoTile(
          icon: Icons.work_rounded,
          title: 'Servicio',
          value: _texto(
            _caso['servicio'],
            'Sin servicio',
          ),
        ),
        _infoTile(
          icon: Icons.title_rounded,
          title: 'Título',
          value: _texto(
            _caso['titulo'],
            'Sin título',
          ),
        ),
        _infoTile(
          icon: Icons.assignment_rounded,
          title: 'Estado del caso',
          value: _texto(
            _caso['estado'],
            'Sin estado',
          ),
          valueColor: _green,
        ),
        _infoTile(
          icon: Icons.tag_rounded,
          title: 'Caso',
          value:
              '#${_caso['id'] ?? _conversacion['caso_id'] ?? ''}',
          last: true,
        ),
      ],
    );
  }

  Widget _estadoCard() {
    return _section(
      title: 'Estado del chat',
      icon: Icons.shield_outlined,
      children: [
        _infoTile(
          icon: _bloqueado
              ? Icons.lock_rounded
              : Icons.lock_open_rounded,
          title: 'Conversación',
          value: _bloqueado ? 'Bloqueada' : 'Activa',
          valueColor: _bloqueado ? _red : _green,
        ),
        _infoTile(
          icon: _notificacionesActivas
              ? Icons.notifications_active_rounded
              : Icons.notifications_off_rounded,
          title: 'Notificaciones',
          value: _notificacionesActivas
              ? 'Activadas'
              : 'Silenciadas',
          valueColor:
              _notificacionesActivas ? _green : _secondaryText,
        ),
        _infoTile(
          icon: Icons.chat_bubble_rounded,
          title: 'Mensajes visibles',
          value:
              '${_entero(_estadisticas['total_mensajes'])}',
          last: true,
        ),
      ],
    );
  }

  Widget _accionesCard() {
    return _section(
      title: 'Acciones',
      icon: Icons.tune_rounded,
      children: [
        _actionTile(
          icon: _notificacionesActivas
              ? Icons.notifications_off_rounded
              : Icons.notifications_active_rounded,
          title: _notificacionesActivas
              ? 'Silenciar notificaciones'
              : 'Activar notificaciones',
          subtitle: _notificacionesActivas
              ? 'No recibirás avisos de nuevos mensajes.'
              : 'Volverás a recibir avisos de nuevos mensajes.',
          color: _goldVisual,
          onTap: _cambiarNotificaciones,
        ),
        _actionTile(
          icon: Icons.delete_sweep_rounded,
          title: 'Vaciar chat',
          subtitle: 'Oculta los mensajes solo para ti.',
          color: _red,
          onTap: _vaciarChat,
        ),
        if (!_bloqueado)
          _actionTile(
            icon: Icons.block_rounded,
            title: 'Bloquear conversación',
            subtitle:
                'Impide que ambas partes sigan enviando mensajes.',
            color: _red,
            onTap: _bloquearChat,
            last: true,
          ),
      ],
    );
  }

  Widget _section({
    required String title,
    required IconData icon,
    required List<Widget> children,
  }) {
    return Container(
      margin: const EdgeInsets.fromLTRB(18, 16, 18, 0),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: _lineColor),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(
              alpha: _modoOscuro ? 0.10 : 0.035,
            ),
            blurRadius: 14,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: _goldVisual.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  icon,
                  color: _goldVisual,
                  size: 18,
                ),
              ),
              const SizedBox(width: 10),
              Text(
                title,
                style: TextStyle(
                  color: _primaryText,
                  fontSize: 15,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ...children,
        ],
      ),
    );
  }

  Widget _infoTile({
    required IconData icon,
    required String title,
    required String value,
    Color? valueColor,
    bool last = false,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        border: last
            ? null
            : Border(
                bottom: BorderSide(
                  color: _lineColor,
                ),
              ),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: _surfaceSoft,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              icon,
              color: _goldVisual,
              size: 18,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              title,
              style: TextStyle(
                color: _secondaryText,
                fontSize: 13.3,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: TextStyle(
                color: valueColor ?? _primaryText,
                fontSize: 13.3,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _actionTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
    bool last = false,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: _procesando ? null : onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            border: last
                ? null
                : Border(
                    bottom: BorderSide(
                      color: _lineColor,
                    ),
                  ),
          ),
          child: Row(
            children: [
              Container(
                width: 43,
                height: 43,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.11),
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Icon(
                  icon,
                  color: color,
                  size: 22,
                ),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        color: color,
                        fontSize: 14.3,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      style: TextStyle(
                        color: _secondaryText,
                        fontSize: 12.2,
                        fontWeight: FontWeight.w600,
                        height: 1.28,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              if (_procesando)
                SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: _goldVisual,
                  ),
                )
              else
                Icon(
                  Icons.chevron_right_rounded,
                  color: _secondaryText.withValues(alpha: 0.72),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _errorState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Container(
          padding: const EdgeInsets.fromLTRB(24, 28, 24, 28),
          decoration: BoxDecoration(
            color: _surface,
            borderRadius: BorderRadius.circular(26),
            border: Border.all(color: _lineColor),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: _red.withValues(alpha: 0.11),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.error_outline_rounded,
                  color: _red,
                  size: 34,
                ),
              ),
              const SizedBox(height: 15),
              Text(
                'No se pudo cargar',
                style: TextStyle(
                  color: _primaryText,
                  fontSize: 23,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                _error,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: _secondaryText,
                  fontWeight: FontWeight.w600,
                  height: 1.35,
                ),
              ),
              const SizedBox(height: 18),
              ElevatedButton.icon(
                onPressed: _cargarInfo,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text(
                  'Reintentar',
                  style: TextStyle(fontWeight: FontWeight.w900),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _goldVisual,
                  foregroundColor: const Color(0xFF172033),
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(15),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _body() {
    if (_cargando) {
      return Center(
        child: CircularProgressIndicator(
          color: _goldVisual,
        ),
      );
    }

    if (_error.isNotEmpty) {
      return _errorState();
    }

    return RefreshIndicator(
      color: _goldVisual,
      backgroundColor: _surface,
      onRefresh: _cargarInfo,
      child: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.only(bottom: 28),
        children: [
          _header(),
          _perfilCard(),
          _casoCard(),
          _estadoCard(),
          _accionesCard(),
        ],
      ),
    );
  }

  Widget _invalidUser() {
    return Scaffold(
      backgroundColor: _pageBackground,
      body: Center(
        child: Text(
          'Tipo de usuario inválido',
          style: TextStyle(
            color: _primaryText,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable:
          LegalChromeThemeController.modoOscuro,
      builder: (context, _, __) {
        if (widget.usuarioTipo != 'cliente' &&
            widget.usuarioTipo != 'profesional') {
          return _invalidUser();
        }

        return Scaffold(
          backgroundColor: _pageBackground,
          body: Stack(
            children: [
              _glow(),
              SafeArea(
                child: _body(),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _TopButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final Color surface;
  final Color lineColor;
  final Color iconColor;

  const _TopButton({
    required this.icon,
    required this.onTap,
    required this.surface,
    required this.lineColor,
    required this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: surface,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          width: 50,
          height: 50,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: lineColor),
          ),
          child: Icon(
            icon,
            color: iconColor,
            size: 26,
          ),
        ),
      ),
    );
  }
}
