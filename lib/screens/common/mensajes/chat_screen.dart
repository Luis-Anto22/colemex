import 'package:flutter/material.dart';

import '../../../services/api_services/mensajes_api.dart';
import '../../../theme/legal_chrome_theme_controller.dart';
import 'chat_info_screen.dart';

class ChatScreen extends StatefulWidget {
  final int conversacionId;
  final String usuarioTipo; // cliente | profesional
  final int usuarioId;

  const ChatScreen({
    super.key,
    required this.conversacionId,
    required this.usuarioTipo,
    required this.usuarioId,
  });

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  static const Color _red = Color(0xFFEF4444);
  static const Color _green = Color(0xFF54C26B);

  final MensajesApi _api = MensajesApi();
  final TextEditingController _mensajeCtrl = TextEditingController();
  final ScrollController _scrollCtrl = ScrollController();

  bool _cargando = true;
  bool _enviando = false;
  String _error = '';

  Map<String, dynamic> _conversacion = {};
  Map<String, dynamic> _contacto = {};
  Map<String, dynamic> _caso = {};
  List<Map<String, dynamic>> _mensajes = [];

  @override
  void initState() {
    super.initState();
    LegalChromeThemeController.init();
    _cargarMensajes();
  }

  @override
  void dispose() {
    _mensajeCtrl.dispose();
    _scrollCtrl.dispose();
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

  Future<void> _cargarMensajes({bool mostrarCarga = true}) async {
    if (!mounted) return;

    if (mostrarCarga) {
      setState(() {
        _cargando = true;
        _error = '';
      });
    }

    try {
      final data = await _api.getMensajes(
        conversacionId: widget.conversacionId,
        usuarioTipo: widget.usuarioTipo,
        usuarioId: widget.usuarioId,
        limit: 150,
      );

      if (!mounted) return;

      setState(() {
        _conversacion = _map(data['conversacion']);
        _contacto = _map(data['contacto']);
        _caso = _map(data['caso']);
        _mensajes = _listaMap(data['mensajes']);
        _cargando = false;
        _error = '';
      });

      _scrollAlFinal();
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _cargando = false;
        _error = 'No se pudieron cargar los mensajes.';
      });
    }
  }

  Future<void> _enviarMensaje() async {
    final texto = _mensajeCtrl.text.trim();

    if (texto.isEmpty || _enviando || _chatBloqueado) return;

    setState(() {
      _enviando = true;
    });

    try {
      final res = await _api.enviarMensaje(
        conversacionId: widget.conversacionId,
        emisorTipo: widget.usuarioTipo,
        emisorId: widget.usuarioId,
        mensaje: texto,
      );

      if (!mounted) return;

      if (res['success'] == true) {
        _mensajeCtrl.clear();
        await _cargarMensajes(mostrarCarga: false);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              res['message']?.toString() ?? 'No se pudo enviar.',
            ),
            backgroundColor: _red,
          ),
        );
      }
    } catch (_) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No se pudo enviar el mensaje.'),
          backgroundColor: _red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _enviando = false;
        });
      }
    }
  }

  Map<String, dynamic> _map(dynamic value) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map) return Map<String, dynamic>.from(value);
    return {};
  }

  List<Map<String, dynamic>> _listaMap(dynamic value) {
    if (value is! List) return [];

    return value
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
  }

  String _texto(dynamic value, [String fallback = '']) {
    if (value == null) return fallback;

    final text = value.toString().trim();

    return text.isEmpty ? fallback : text;
  }

  bool get _chatBloqueado {
    return _conversacion['bloqueado'] == true ||
        _texto(_conversacion['estado']).toLowerCase() == 'bloqueada';
  }

  String get _nombreContacto {
    final nombre = _texto(_contacto['nombre']);

    if (nombre.isNotEmpty) return nombre;

    return widget.usuarioTipo == 'cliente' ? 'Profesional' : 'Cliente';
  }

  String get _subtitulo {
    final servicio = _texto(_caso['servicio']);
    final estado = _texto(_caso['estado']);

    if (servicio.isNotEmpty && estado.isNotEmpty) {
      return '$servicio · $estado';
    }

    if (servicio.isNotEmpty) return servicio;
    if (estado.isNotEmpty) return estado;

    return 'Caso #${_caso['id'] ?? widget.conversacionId}';
  }

  String _hora(String raw) {
    if (raw.trim().isEmpty) return '';

    try {
      final date = DateTime.parse(raw.replaceFirst(' ', 'T')).toLocal();
      final h = date.hour.toString().padLeft(2, '0');
      final m = date.minute.toString().padLeft(2, '0');

      return '$h:$m';
    } catch (_) {
      if (raw.length >= 16) return raw.substring(11, 16);
      return raw;
    }
  }

  String _fechaSeparador(String raw) {
    if (raw.trim().isEmpty) return '';

    try {
      final date = DateTime.parse(raw.replaceFirst(' ', 'T')).toLocal();
      final now = DateTime.now();

      final mismoDia =
          date.year == now.year &&
          date.month == now.month &&
          date.day == now.day;

      if (mismoDia) return 'Hoy';

      final ayer = now.subtract(const Duration(days: 1));

      final fueAyer =
          date.year == ayer.year &&
          date.month == ayer.month &&
          date.day == ayer.day;

      if (fueAyer) return 'Ayer';

      final d = date.day.toString().padLeft(2, '0');
      final mo = date.month.toString().padLeft(2, '0');
      final y = date.year.toString();

      return '$d/$mo/$y';
    } catch (_) {
      if (raw.length >= 10) return raw.substring(0, 10);
      return raw;
    }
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

  void _scrollAlFinal() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollCtrl.hasClients) return;

      _scrollCtrl.animateTo(
        _scrollCtrl.position.maxScrollExtent,
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOut,
      );
    });
  }

  Future<void> _abrirInfoChat() async {
    final cambio = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => ChatInfoScreen(
          conversacionId: widget.conversacionId,
          usuarioTipo: widget.usuarioTipo,
          usuarioId: widget.usuarioId,
        ),
      ),
    );

    if (!mounted) return;

    if (cambio == true) {
      Navigator.pop(context);
      return;
    }

    _cargarMensajes(mostrarCarga: false);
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
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 8, 12, 4),
      padding: const EdgeInsets.fromLTRB(6, 7, 8, 7),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: _lineColor),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(
              alpha: _modoOscuro ? 0.18 : 0.06,
            ),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.pop(context),
            tooltip: 'Volver',
            icon: Icon(
              Icons.arrow_back_rounded,
              color: _primaryText,
              size: 26,
            ),
          ),
          InkWell(
            onTap: _abrirInfoChat,
            borderRadius: BorderRadius.circular(999),
            child: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: _goldVisual.withValues(alpha: 0.12),
                border: Border.all(
                  color: _goldVisual.withValues(alpha: 0.38),
                ),
              ),
              child: Center(
                child: Text(
                  _iniciales(_nombreContacto),
                  style: TextStyle(
                    color: _goldVisual,
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: InkWell(
              onTap: _abrirInfoChat,
              borderRadius: BorderRadius.circular(12),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _nombreContacto,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: _primaryText,
                        fontSize: 16.5,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        Container(
                          width: 7,
                          height: 7,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: _chatBloqueado ? _red : _green,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            _chatBloqueado ? 'Chat bloqueado' : _subtitulo,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: _chatBloqueado
                                  ? _red
                                  : _secondaryText,
                              fontSize: 11.8,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
          IconButton(
            onPressed: () => _cargarMensajes(),
            tooltip: 'Actualizar',
            icon: Icon(
              Icons.refresh_rounded,
              color: _goldVisual,
              size: 24,
            ),
          ),
        ],
      ),
    );
  }

  Widget _caseStrip() {
    if (_caso.isEmpty) return const SizedBox.shrink();

    final titulo = _texto(
      _caso['titulo'],
      'Caso #${_caso['id'] ?? widget.conversacionId}',
    );

    return Container(
      margin: const EdgeInsets.fromLTRB(14, 7, 14, 3),
      padding: const EdgeInsets.fromLTRB(13, 10, 13, 10),
      decoration: BoxDecoration(
        color: _surfaceSoft,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _lineColor),
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: _goldVisual.withValues(alpha: 0.11),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              Icons.folder_open_rounded,
              color: _goldVisual,
              size: 18,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  titulo,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: _primaryText,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  _subtitulo,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: _secondaryText,
                    fontSize: 10.8,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _emptyState() {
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
                width: 74,
                height: 74,
                decoration: BoxDecoration(
                  color: _goldVisual.withValues(alpha: 0.11),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.chat_bubble_outline_rounded,
                  color: _goldVisual,
                  size: 34,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Sin mensajes',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: _primaryText,
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Envía el primer mensaje para iniciar la conversación.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: _secondaryText,
                  fontSize: 14,
                  height: 1.35,
                  fontWeight: FontWeight.w600,
                ),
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
                width: 70,
                height: 70,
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
                'No pudimos cargar el chat',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: _primaryText,
                  fontSize: 21,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                _error,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: _secondaryText,
                  fontSize: 14,
                  height: 1.35,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 18),
              ElevatedButton.icon(
                onPressed: () => _cargarMensajes(),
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

  Widget _dateChip(String fecha) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: 13,
            vertical: 7,
          ),
          decoration: BoxDecoration(
            color: _surfaceSoft,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: _lineColor),
          ),
          child: Text(
            fecha,
            style: TextStyle(
              color: _secondaryText,
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ),
    );
  }

  Widget _messageBubble(Map<String, dynamic> mensaje) {
    final esMio =
        _texto(mensaje['emisor_tipo']) == widget.usuarioTipo &&
        '${mensaje['emisor_id']}' == '${widget.usuarioId}';

    final texto = _texto(mensaje['mensaje']);
    final hora = _hora(_texto(mensaje['created_at']));

    final Color bubbleColor = esMio
        ? _goldVisual
        : (_modoOscuro ? const Color(0xFF132237) : Colors.white);

    final Color bubbleText = esMio
        ? const Color(0xFF172033)
        : _primaryText;

    final Color metaText = esMio
        ? const Color(0xFF172033).withValues(alpha: 0.58)
        : _secondaryText;

    return Align(
      alignment: esMio ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.78,
        ),
        margin: EdgeInsets.only(
          left: esMio ? 54 : 4,
          right: esMio ? 4 : 54,
          top: 4,
          bottom: 4,
        ),
        padding: const EdgeInsets.fromLTRB(14, 11, 11, 8),
        decoration: BoxDecoration(
          color: bubbleColor,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(19),
            topRight: const Radius.circular(19),
            bottomLeft: Radius.circular(esMio ? 19 : 5),
            bottomRight: Radius.circular(esMio ? 5 : 19),
          ),
          border: Border.all(
            color: esMio
                ? _goldVisual.withValues(alpha: 0.36)
                : _lineColor,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(
                alpha: _modoOscuro ? 0.14 : 0.05,
              ),
              blurRadius: 10,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment:
              esMio ? CrossAxisAlignment.end : CrossAxisAlignment.start,
          children: [
            Text(
              texto,
              style: TextStyle(
                color: bubbleText,
                fontSize: 14.7,
                height: 1.3,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 5),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  hora,
                  style: TextStyle(
                    color: metaText,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                if (esMio) ...[
                  const SizedBox(width: 4),
                  Icon(
                    Icons.done_all_rounded,
                    size: 15,
                    color: metaText,
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _messagesList() {
    if (_mensajes.isEmpty) return _emptyState();

    String ultimaFecha = '';

    return ListView.builder(
      controller: _scrollCtrl,
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 16),
      itemCount: _mensajes.length,
      itemBuilder: (_, index) {
        final mensaje = _mensajes[index];
        final fecha = _fechaSeparador(
          _texto(mensaje['created_at']),
        );

        final mostrarFecha =
            fecha.isNotEmpty && fecha != ultimaFecha;

        if (mostrarFecha) {
          ultimaFecha = fecha;
        }

        return Column(
          children: [
            if (mostrarFecha) _dateChip(fecha),
            _messageBubble(mensaje),
          ],
        );
      },
    );
  }

  Widget _inputBar() {
    if (_chatBloqueado) {
      return Container(
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 14),
        decoration: BoxDecoration(
          color: _surface,
          border: Border(
            top: BorderSide(color: _lineColor),
          ),
        ),
        child: SafeArea(
          top: false,
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: _red.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: _red.withValues(alpha: 0.24),
              ),
            ),
            child: const Row(
              children: [
                Icon(
                  Icons.lock_rounded,
                  color: _red,
                  size: 22,
                ),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Esta conversación está bloqueada.',
                    style: TextStyle(
                      color: _red,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 9, 12, 12),
      decoration: BoxDecoration(
        color: _surface,
        border: Border(
          top: BorderSide(color: _lineColor),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(
              alpha: _modoOscuro ? 0.14 : 0.04,
            ),
            blurRadius: 14,
            offset: const Offset(0, -5),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: _surfaceSoft,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: _lineColor),
              ),
              child: Icon(
                Icons.add_rounded,
                color: _secondaryText,
                size: 25,
              ),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: Container(
                constraints: const BoxConstraints(maxHeight: 120),
                decoration: BoxDecoration(
                  color: _surfaceSoft,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: _lineColor),
                ),
                child: TextField(
                  controller: _mensajeCtrl,
                  minLines: 1,
                  maxLines: 5,
                  textInputAction: TextInputAction.newline,
                  style: TextStyle(
                    color: _primaryText,
                    fontWeight: FontWeight.w600,
                  ),
                  decoration: InputDecoration(
                    hintText: 'Escribe un mensaje...',
                    hintStyle: TextStyle(
                      color: _secondaryText.withValues(alpha: 0.75),
                      fontWeight: FontWeight.w600,
                    ),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 9),
            InkWell(
              onTap: _enviando ? null : _enviarMensaje,
              borderRadius: BorderRadius.circular(16),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: _enviando
                      ? _surfaceSoft
                      : _goldVisual,
                  borderRadius: BorderRadius.circular(16),
                  border: _enviando
                      ? Border.all(color: _lineColor)
                      : null,
                  boxShadow: [
                    if (!_enviando)
                      BoxShadow(
                        color: _goldVisual.withValues(alpha: 0.20),
                        blurRadius: 14,
                        offset: const Offset(0, 7),
                      ),
                  ],
                ),
                child: _enviando
                    ? Padding(
                        padding: const EdgeInsets.all(12),
                        child: CircularProgressIndicator(
                          strokeWidth: 2.2,
                          color: _secondaryText,
                        ),
                      )
                    : const Icon(
                        Icons.send_rounded,
                        color: Color(0xFF172033),
                        size: 22,
                      ),
              ),
            ),
          ],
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

    if (_error.isNotEmpty) return _errorState();

    return Column(
      children: [
        _caseStrip(),
        Expanded(
          child: RefreshIndicator(
            color: _goldVisual,
            backgroundColor: _surface,
            onRefresh: () =>
                _cargarMensajes(mostrarCarga: false),
            child: _messagesList(),
          ),
        ),
        _inputBar(),
      ],
    );
  }

  Widget _invalidUser() {
    return Scaffold(
      backgroundColor: _pageBackground,
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            'Tipo de usuario inválido',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: _primaryText,
              fontSize: 17,
              fontWeight: FontWeight.w800,
            ),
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
                child: Column(
                  children: [
                    _header(),
                    Expanded(
                      child: _body(),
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
