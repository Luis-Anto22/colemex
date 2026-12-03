import 'package:flutter/material.dart';

import '../../../services/api_services/mensajes_api.dart';
import '../../../theme/legal_chrome_theme_controller.dart';
import 'chat_screen.dart';

class MensajesScreen extends StatefulWidget {
  final String usuarioTipo; // cliente | profesional
  final int usuarioId;

  final ValueChanged<Map<String, dynamic>>? onAbrirConversacion;

  const MensajesScreen({
    super.key,
    required this.usuarioTipo,
    required this.usuarioId,
    this.onAbrirConversacion,
  });

  @override
  State<MensajesScreen> createState() => _MensajesScreenState();
}

class _MensajesScreenState extends State<MensajesScreen> {
  static const Color _green = Color(0xFF54C26B);
  static const Color _red = Color(0xFFEF4444);

  final MensajesApi _api = MensajesApi();

  bool _cargando = true;
  String _error = '';
  String _filtro = '';

  List<Map<String, dynamic>> _conversaciones = [];

  @override
  void initState() {
    super.initState();
    LegalChromeThemeController.init();
    _cargarConversaciones();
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

  Future<void> _cargarConversaciones() async {
    if (!mounted) return;

    setState(() {
      _cargando = true;
      _error = '';
    });

    try {
      final conversaciones = await _api.getConversaciones(
        clienteId: widget.usuarioTipo == 'cliente' ? widget.usuarioId : null,
        profesionalId:
            widget.usuarioTipo == 'profesional' ? widget.usuarioId : null,
        limit: 80,
      );

      if (!mounted) return;

      setState(() {
        _conversaciones = conversaciones;
        _cargando = false;
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _cargando = false;
        _error = 'No se pudieron cargar tus mensajes.';
      });
    }
  }

  List<Map<String, dynamic>> get _conversacionesFiltradas {
    final q = _filtro.trim().toLowerCase();

    if (q.isEmpty) return _conversaciones;

    return _conversaciones.where((c) {
      final contacto = _map(c['contacto']);
      final caso = _map(c['caso']);

      final nombre = _texto(contacto['nombre']).toLowerCase();
      final servicio = _texto(caso['servicio']).toLowerCase();
      final titulo = _texto(caso['titulo']).toLowerCase();
      final expediente =
          '${c['caso_id'] ?? c['id'] ?? ''}'.toLowerCase();

      return nombre.contains(q) ||
          servicio.contains(q) ||
          titulo.contains(q) ||
          expediente.contains(q);
    }).toList();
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

  String _nombreContacto(Map<String, dynamic> conversacion) {
    final contacto = _map(conversacion['contacto']);
    final nombre = _texto(contacto['nombre']);

    if (nombre.isNotEmpty) return nombre;

    return widget.usuarioTipo == 'cliente' ? 'Profesional' : 'Cliente';
  }

  String _subtituloContacto(Map<String, dynamic> conversacion) {
    final caso = _map(conversacion['caso']);
    final contacto = _map(conversacion['contacto']);

    final servicio = _texto(caso['servicio']);
    final perfil = _texto(contacto['perfil']);
    final titulo = _texto(caso['titulo']);

    if (servicio.isNotEmpty && titulo.isNotEmpty) {
      return '$servicio · $titulo';
    }

    if (servicio.isNotEmpty) return servicio;
    if (perfil.isNotEmpty) return perfil;
    if (titulo.isNotEmpty) return titulo;

    return 'Caso #${conversacion['caso_id'] ?? ''}';
  }

  String _ultimoMensaje(Map<String, dynamic> conversacion) {
    final ultimo = _map(conversacion['ultimo_mensaje']);

    if (ultimo.isEmpty) {
      return 'Aún no hay mensajes. Inicia la conversación.';
    }

    final tipo = _texto(ultimo['tipo'], 'texto');

    if (tipo == 'imagen') return 'Imagen';

    if (tipo == 'archivo') {
      final nombre = _texto(ultimo['archivo_nombre']);

      return nombre.isNotEmpty ? nombre : 'Archivo';
    }

    final mensaje = _texto(ultimo['mensaje']);

    return mensaje.isEmpty ? 'Mensaje' : mensaje;
  }

  String _horaUltimoMensaje(Map<String, dynamic> conversacion) {
    final ultimo = _map(conversacion['ultimo_mensaje']);

    final raw = _texto(
      ultimo['created_at'] ?? conversacion['ultimo_mensaje_at'],
    );

    if (raw.isEmpty) return '';

    try {
      final date =
          DateTime.parse(raw.replaceFirst(' ', 'T')).toLocal();
      final now = DateTime.now();

      final mismoDia =
          date.year == now.year &&
          date.month == now.month &&
          date.day == now.day;

      if (mismoDia) {
        final h = date.hour.toString().padLeft(2, '0');
        final m = date.minute.toString().padLeft(2, '0');

        return '$h:$m';
      }

      final ayer = now.subtract(const Duration(days: 1));

      final fueAyer =
          date.year == ayer.year &&
          date.month == ayer.month &&
          date.day == ayer.day;

      if (fueAyer) return 'Ayer';

      final d = date.day.toString().padLeft(2, '0');
      final mo = date.month.toString().padLeft(2, '0');

      return '$d/$mo';
    } catch (_) {
      if (raw.length >= 16) return raw.substring(0, 16);
      return raw;
    }
  }

  IconData _iconoServicio(String servicio) {
    final s = servicio
        .toLowerCase()
        .replaceAll('á', 'a')
        .replaceAll('é', 'e')
        .replaceAll('í', 'i')
        .replaceAll('ó', 'o')
        .replaceAll('ú', 'u')
        .replaceAll('ñ', 'n');

    if (s.contains('abogado')) return Icons.balance_rounded;
    if (s.contains('ajustador')) {
      return Icons.directions_car_filled_rounded;
    }
    if (s.contains('perito')) return Icons.manage_search_rounded;
    if (s.contains('valuador')) return Icons.real_estate_agent_rounded;
    if (s.contains('investigador')) return Icons.travel_explore_rounded;
    if (s.contains('psicologo')) return Icons.psychology_alt_rounded;
    if (s.contains('inmobiliario')) return Icons.home_work_rounded;
    if (s.contains('contador')) return Icons.calculate_rounded;
    if (s.contains('crediticio')) {
      return Icons.account_balance_wallet_rounded;
    }
    if (s.contains('vial')) return Icons.car_repair_rounded;

    return Icons.chat_bubble_outline_rounded;
  }

  Color _colorEstado(String estado) {
    switch (estado.toLowerCase()) {
      case 'activa':
        return _green;
      case 'bloqueada':
        return _red;
      case 'cerrada':
        return _secondaryText;
      default:
        return _goldVisual;
    }
  }

  Future<void> _abrirConversacion(
    Map<String, dynamic> conversacion,
  ) async {
    if (widget.onAbrirConversacion != null) {
      widget.onAbrirConversacion!(conversacion);
      return;
    }

    final conversacionId = _entero(conversacion['id']);

    if (conversacionId <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No se pudo abrir esta conversación.'),
        ),
      );
      return;
    }

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ChatScreen(
          conversacionId: conversacionId,
          usuarioTipo: widget.usuarioTipo,
          usuarioId: widget.usuarioId,
        ),
      ),
    );

    if (!mounted) return;

    _cargarConversaciones();
  }

  Widget _glow() {
    return Positioned(
      top: -90,
      left: -90,
      right: -90,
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
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 0),
      child: Row(
        children: [
          _HeaderButton(
            icon: Icons.arrow_back_rounded,
            onTap: () => Navigator.pop(context),
            surface: _surface,
            lineColor: _lineColor,
            iconColor: _primaryText,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              'Mensajes',
              style: TextStyle(
                color: _primaryText,
                fontSize: 31,
                fontWeight: FontWeight.w900,
                height: 1,
                letterSpacing: -0.5,
              ),
            ),
          ),
          _HeaderButton(
            icon: Icons.refresh_rounded,
            onTap: _cargarConversaciones,
            surface: _surface,
            lineColor: _lineColor,
            iconColor: _goldVisual,
          ),
        ],
      ),
    );
  }

  Widget _summaryCard() {
    final total = _conversaciones.length;

    final noLeidos = _conversaciones.fold<int>(
      0,
      (sum, item) => sum + _entero(item['no_leidos']),
    );

    return Container(
      margin: const EdgeInsets.fromLTRB(18, 22, 18, 0),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: _lineColor),
        gradient: _modoOscuro
            ? const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFF172437),
                  Color(0xFF0D1623),
                ],
              )
            : const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFFFFFFFF),
                  Color(0xFFF1F5F9),
                ],
              ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(
              alpha: _modoOscuro ? 0.24 : 0.07,
            ),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 62,
            height: 62,
            decoration: BoxDecoration(
              color: _goldVisual.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(22),
              boxShadow: [
                BoxShadow(
                  color: _goldVisual.withValues(alpha: 0.12),
                  blurRadius: 18,
                ),
              ],
            ),
            child: Icon(
              Icons.forum_rounded,
              color: _goldVisual,
              size: 33,
            ),
          ),
          const SizedBox(width: 15),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Conversaciones activas',
                  style: TextStyle(
                    color: _primaryText,
                    fontSize: 18.5,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  widget.usuarioTipo == 'cliente'
                      ? 'Profesionales con casos en curso'
                      : 'Clientes con casos en curso',
                  style: TextStyle(
                    color: _secondaryText,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '$total',
                style: TextStyle(
                  color: _goldVisual,
                  fontSize: 30,
                  fontWeight: FontWeight.w900,
                  height: 1,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                noLeidos > 0 ? '$noLeidos sin leer' : 'Al día',
                style: TextStyle(
                  color: noLeidos > 0 ? _green : _secondaryText,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buscador() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 0),
      child: Container(
        height: 58,
        decoration: BoxDecoration(
          color: _surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: _lineColor),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(
                alpha: _modoOscuro ? 0.08 : 0.03,
              ),
              blurRadius: 12,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: TextField(
          onChanged: (v) {
            setState(() {
              _filtro = v;
            });
          },
          style: TextStyle(
            color: _primaryText,
            fontWeight: FontWeight.w700,
          ),
          decoration: InputDecoration(
            hintText: widget.usuarioTipo == 'cliente'
                ? 'Buscar profesional o caso...'
                : 'Buscar cliente o caso...',
            hintStyle: TextStyle(
              color: _secondaryText.withValues(alpha: 0.78),
              fontWeight: FontWeight.w600,
            ),
            prefixIcon: Icon(
              Icons.search_rounded,
              color: _goldVisual,
              size: 27,
            ),
            border: InputBorder.none,
            contentPadding: const EdgeInsets.symmetric(
              vertical: 17,
            ),
          ),
        ),
      ),
    );
  }

  Widget _conversationCard(
    Map<String, dynamic> conversacion,
  ) {
    final contacto = _map(conversacion['contacto']);
    final caso = _map(conversacion['caso']);

    final nombre = _nombreContacto(conversacion);
    final subtitulo = _subtituloContacto(conversacion);
    final ultimoMensaje = _ultimoMensaje(conversacion);
    final hora = _horaUltimoMensaje(conversacion);
    final noLeidos = _entero(conversacion['no_leidos']);
    final estado = _texto(conversacion['estado'], 'activa');

    final bloqueado =
        conversacion['bloqueado'] == true ||
        estado.toLowerCase() == 'bloqueada';

    final notificacionesActivas =
        conversacion['notificaciones_activas'] != false;

    final servicio = _texto(caso['servicio']);
    final colorEstado = _colorEstado(estado);
    final foto = _texto(contacto['foto']);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(24),
        child: InkWell(
          onTap: () => _abrirConversacion(conversacion),
          borderRadius: BorderRadius.circular(24),
          child: Container(
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(
              color: _surface,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: _lineColor),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(
                    alpha: _modoOscuro ? 0.16 : 0.05,
                  ),
                  blurRadius: 17,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Row(
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      width: 58,
                      height: 58,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: _goldVisual.withValues(alpha: 0.11),
                        border: Border.all(
                          color: colorEstado.withValues(alpha: 0.45),
                          width: 1.2,
                        ),
                      ),
                      child: foto.isNotEmpty
                          ? ClipOval(
                              child: Image.network(
                                foto,
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) {
                                  return _AvatarInitials(
                                    nombre: nombre,
                                    gold: _goldVisual,
                                  );
                                },
                              ),
                            )
                          : _AvatarInitials(
                              nombre: nombre,
                              gold: _goldVisual,
                            ),
                    ),
                    Positioned(
                      right: -2,
                      bottom: -2,
                      child: Container(
                        width: 23,
                        height: 23,
                        decoration: BoxDecoration(
                          color: _surfaceSoft,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: _surface,
                            width: 2,
                          ),
                        ),
                        child: Icon(
                          bloqueado
                              ? Icons.block_rounded
                              : _iconoServicio(servicio),
                          color:
                              bloqueado ? _red : _goldVisual,
                          size: 14,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(width: 13),
                Expanded(
                  child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              nombre,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: _primaryText,
                                fontSize: 16.5,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                          if (hora.isNotEmpty)
                            Text(
                              hora,
                              style: TextStyle(
                                color: noLeidos > 0
                                    ? _green
                                    : _secondaryText,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        subtitulo,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: _goldVisual,
                          fontSize: 12.2,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 7),
                      Row(
                        children: [
                          if (bloqueado) ...[
                            const Icon(
                              Icons.lock_rounded,
                              color: _red,
                              size: 15,
                            ),
                            const SizedBox(width: 5),
                          ] else if (!notificacionesActivas) ...[
                            Icon(
                              Icons.notifications_off_rounded,
                              color: _secondaryText,
                              size: 15,
                            ),
                            const SizedBox(width: 5),
                          ],
                          Expanded(
                            child: Text(
                              bloqueado
                                  ? 'Chat bloqueado'
                                  : ultimoMensaje,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: bloqueado
                                    ? _red
                                    : _secondaryText,
                                fontSize: 13,
                                fontWeight: noLeidos > 0
                                    ? FontWeight.w900
                                    : FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 9),
                if (noLeidos > 0)
                  Container(
                    constraints: const BoxConstraints(
                      minWidth: 25,
                      minHeight: 25,
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                    ),
                    decoration: const BoxDecoration(
                      color: _green,
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      noLeidos > 99 ? '99+' : '$noLeidos',
                      style: const TextStyle(
                        color: Color(0xFF06110A),
                        fontSize: 11,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  )
                else
                  Icon(
                    Icons.chevron_right_rounded,
                    color: _secondaryText.withValues(alpha: 0.72),
                    size: 26,
                  ),
              ],
            ),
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
      return ListView(
        children: [
          _header(),
          SizedBox(
            height:
                MediaQuery.of(context).size.height * 0.62,
            child: _MessageState(
              icon: Icons.error_outline_rounded,
              title: 'No se pudo cargar',
              message: _error,
              actionText: 'Reintentar',
              onTap: _cargarConversaciones,
              surface: _surface,
              lineColor: _lineColor,
              primaryText: _primaryText,
              secondaryText: _secondaryText,
              gold: _goldVisual,
            ),
          ),
        ],
      );
    }

    if (_conversaciones.isEmpty) {
      return ListView(
        children: [
          _header(),
          SizedBox(
            height:
                MediaQuery.of(context).size.height * 0.68,
            child: _MessageState(
              icon: Icons.forum_outlined,
              title: 'Sin conversaciones',
              message: widget.usuarioTipo == 'cliente'
                  ? 'Cuando un profesional acepte tu caso, aparecerá aquí para iniciar el chat.'
                  : 'Cuando aceptes un caso, aparecerá aquí para hablar con tu cliente.',
              actionText: 'Actualizar',
              onTap: _cargarConversaciones,
              surface: _surface,
              lineColor: _lineColor,
              primaryText: _primaryText,
              secondaryText: _secondaryText,
              gold: _goldVisual,
            ),
          ),
        ],
      );
    }

    final visibles = _conversacionesFiltradas;

    return RefreshIndicator(
      color: _goldVisual,
      backgroundColor: _surface,
      onRefresh: _cargarConversaciones,
      child: ListView.separated(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.only(bottom: 26),
        itemCount: visibles.length + 3,
        separatorBuilder: (_, index) {
          if (index < 3) {
            return const SizedBox.shrink();
          }

          return const SizedBox(height: 12);
        },
        itemBuilder: (_, index) {
          if (index == 0) return _header();
          if (index == 1) return _summaryCard();
          if (index == 2) return _buscador();

          final conversacion = visibles[index - 3];

          return _conversationCard(conversacion);
        },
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

class _AvatarInitials extends StatelessWidget {
  final String nombre;
  final Color gold;

  const _AvatarInitials({
    required this.nombre,
    required this.gold,
  });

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

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Text(
        _iniciales(nombre),
        style: TextStyle(
          color: gold,
          fontSize: 19,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }
}

class _HeaderButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final Color surface;
  final Color lineColor;
  final Color iconColor;

  const _HeaderButton({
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
          width: 52,
          height: 52,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: lineColor),
          ),
          child: Icon(
            icon,
            color: iconColor,
            size: 27,
          ),
        ),
      ),
    );
  }
}

class _MessageState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final String actionText;
  final VoidCallback onTap;

  final Color surface;
  final Color lineColor;
  final Color primaryText;
  final Color secondaryText;
  final Color gold;

  const _MessageState({
    required this.icon,
    required this.title,
    required this.message,
    required this.actionText,
    required this.onTap,
    required this.surface,
    required this.lineColor,
    required this.primaryText,
    required this.secondaryText,
    required this.gold,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Container(
          padding: const EdgeInsets.fromLTRB(
            24,
            28,
            24,
            28,
          ),
          decoration: BoxDecoration(
            color: surface,
            borderRadius: BorderRadius.circular(26),
            border: Border.all(color: lineColor),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 74,
                height: 74,
                decoration: BoxDecoration(
                  color: gold.withValues(alpha: 0.11),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  icon,
                  color: gold,
                  size: 35,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                title,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: primaryText,
                  fontSize: 23,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 9),
              Text(
                message,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: secondaryText,
                  fontSize: 14.5,
                  height: 1.35,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 20),
              ElevatedButton.icon(
                onPressed: onTap,
                icon: const Icon(Icons.refresh_rounded),
                label: Text(actionText),
                style: ElevatedButton.styleFrom(
                  backgroundColor: gold,
                  foregroundColor:
                      const Color(0xFF172033),
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 13,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius:
                        BorderRadius.circular(16),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
