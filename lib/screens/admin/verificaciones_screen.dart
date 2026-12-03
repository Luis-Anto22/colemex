import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:pdfx/pdfx.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Verificaciones reales del panel administrador de LegalLink.
/// Necesita las dependencias http, shared_preferences y pdfx en pubspec.yaml.
/// Después de incluirlas se debe ejecutar: flutter pub get.
/// El backend Laravel valida permisos y decisiones; no se aprueba localmente.
/// La pantalla usa el token del administrador almacenado en SharedPreferences.
class VerificacionesScreen extends StatefulWidget {
  const VerificacionesScreen({super.key});

  @override
  State<VerificacionesScreen> createState() => _VerificacionesScreenState();
}

class _VerificacionesScreenState extends State<VerificacionesScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _backgroundController;
  final TextEditingController _searchController = TextEditingController();
  String _filtroEstado = 'Todos';
  List<_Verificacion> _verificaciones = [];
  final Set<int> _procesando = {};
  bool _cargando = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _backgroundController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 18),
    )..repeat();
    _searchController.addListener(_actualizarBusqueda);
    // No bloquear el primer frame de la interfaz.
    WidgetsBinding.instance.addPostFrameCallback((_) => _cargar());
  }

  void _actualizarBusqueda() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _backgroundController.dispose();
    _searchController.removeListener(_actualizarBusqueda);
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _cargar() async {
    if (!mounted) return;
    setState(() {
      _cargando = true;
      _error = null;
    });
    try {
      final resultado = await _VerificacionesApi.listar();
      if (!mounted) return;
      setState(() => _verificaciones = resultado);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = _mensajeError(e));
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  List<_Verificacion> get _filtradas {
    final query = _searchController.text.trim().toLowerCase();
    return _verificaciones.where((v) {
      final coincideBusqueda = <String>[
        v.profesional, v.correo, v.perfil, v.plan, v.auditor,
        v.id.toString(),
      ].any((campo) => campo.toLowerCase().contains(query));
      return coincideBusqueda &&
          (_filtroEstado == 'Todos' || v.estado == _filtroEstado);
    }).toList();
  }

  int _contar(String estado) =>
      _verificaciones.where((v) => v.estado == estado).length;

  int get _pendientes => _contar('Pendiente');
  int get _enRevision => _contar('En revisión');
  int get _verificados => _contar('Verificado');
  int get _rechazados => _contar('Rechazado');

  void _aviso(String mensaje, {bool error = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(mensaje),
        backgroundColor: error ? const Color(0xFF991B1B) : const Color(0xFF155E75),
        duration: Duration(seconds: error ? 6 : 3),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool isWide = MediaQuery.of(context).size.width >= 900;
    final filtradas = _filtradas;

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.black.withValues(alpha: 0.90),
        foregroundColor: Colors.white,
        title: const Text(
          'Verificaciones',
          style: TextStyle(fontWeight: FontWeight.w900),
        ),
        actions: [
          IconButton(
            tooltip: 'Actualizar',
            onPressed: _cargando ? null : _cargar,
            icon: const Icon(Icons.refresh_rounded),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: Stack(
        children: [
          Positioned.fill(
            child: AnimatedBuilder(
              animation: _backgroundController,
              builder: (_, __) {
                return CustomPaint(
                  painter: _MovingParticlesPainter(
                    progress: _backgroundController.value,
                  ),
                );
              },
            ),
          ),
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment.topRight,
                  radius: 1.35,
                  colors: [
                    const Color(0xFF06B6D4).withValues(alpha: 0.25),
                    const Color(0xFF020617).withValues(alpha: 0.92),
                    Colors.black,
                  ],
                ),
              ),
            ),
          ),
          SafeArea(
            child: RefreshIndicator(
              onRefresh: _cargar,
              color: const Color(0xFF06B6D4),
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.fromLTRB(
                  isWide ? 24 : 16,
                  16,
                  isWide ? 24 : 16,
                  28,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _HeaderVerificaciones(
                      pendientes: _pendientes,
                      enRevision: _enRevision,
                      verificados: _verificados,
                    ),
                    const SizedBox(height: 22),
                    const _SectionTitle(
                      title: 'Resumen de verificaciones',
                      subtitle:
                          'Pago confirmado → documentos validados → aprobación del auditor.',
                    ),
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 14,
                      runSpacing: 14,
                      children: [
                        _MetricCard(
                          title: 'Pendientes',
                          value: _pendientes.toString(),
                          subtitle: 'Esperando revisión',
                          icon: Icons.pending_actions_rounded,
                          glowColor: const Color(0xFFFACC15),
                        ),
                        _MetricCard(
                          title: 'En revisión',
                          value: _enRevision.toString(),
                          subtitle: 'Documentación bajo revisión',
                          icon: Icons.manage_search_rounded,
                          glowColor: const Color(0xFF38BDF8),
                        ),
                        _MetricCard(
                          title: 'Verificados',
                          value: _verificados.toString(),
                          subtitle: 'Acceso profesional autorizado',
                          icon: Icons.verified_rounded,
                          glowColor: const Color(0xFF22C55E),
                        ),
                        _MetricCard(
                          title: 'Rechazados',
                          value: _rechazados.toString(),
                          subtitle: 'Requieren corrección',
                          icon: Icons.cancel_rounded,
                          glowColor: const Color(0xFFEF4444),
                        ),
                      ],
                    ),
                    const SizedBox(height: 26),
                    const _SectionTitle(
                      title: 'Solicitudes de verificación',
                      subtitle: 'Profesionales reales registrados en LegalLink.',
                    ),
                    const SizedBox(height: 14),
                    _SearchFilterPanel(
                      controller: _searchController,
                      filtroEstado: _filtroEstado,
                      onFiltroChanged: (value) {
                        setState(() => _filtroEstado = value);
                      },
                    ),
                    const SizedBox(height: 16),
                    if (_cargando && _verificaciones.isEmpty)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 70),
                        child: Center(
                          child: CircularProgressIndicator(color: Color(0xFF06B6D4)),
                        ),
                      )
                    else if (_error != null)
                      _ErrorPanel(mensaje: _error!, onReintentar: _cargar)
                    else if (filtradas.isEmpty)
                      const _EmptyPanel()
                    else
                      GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: filtradas.length,
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: isWide ? 2 : 1,
                          mainAxisSpacing: 14,
                          crossAxisSpacing: 14,
                          childAspectRatio: isWide ? 2.05 : 1.42,
                        ),
                        itemBuilder: (_, index) {
                          final v = filtradas[index];
                          final ocupado = _procesando.contains(v.id);
                          return _VerificacionCard(
                            verificacion: v,
                            onTap: () => _showDetalle(v),
                            onDocumentos: () => _showDocumentos(v),
                            onAprobar: ocupado || v.verificado
                                ? null
                                : () => _aprobar(v),
                            onRechazar: ocupado || v.verificado
                                ? null
                                : () => _rechazar(v),
                          );
                        },
                      ),
                    if (_cargando && _verificaciones.isNotEmpty)
                      const Padding(
                        padding: EdgeInsets.all(12),
                        child: Center(
                          child: LinearProgressIndicator(color: Color(0xFF06B6D4)),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showDetalle(_Verificacion v) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => _PremiumBottomSheet(
        title: v.profesional,
        icon: Icons.fact_check_rounded,
        glowColor: _estadoColor(v.estado),
        child: Column(
          children: [
            _InfoTile(
              icon: Icons.email_rounded,
              title: 'Correo',
              value: v.correo,
              color: const Color(0xFF38BDF8),
            ),
            const SizedBox(height: 10),
            _InfoTile(
              icon: Icons.work_rounded,
              title: 'Perfil',
              value: v.perfil,
              color: const Color(0xFFA855F7),
            ),
            const SizedBox(height: 10),
            _InfoTile(
              icon: Icons.workspace_premium_rounded,
              title: 'Plan',
              value: v.plan,
              color: const Color(0xFFFACC15),
            ),
            const SizedBox(height: 10),
            _InfoTile(
              icon: Icons.verified_user_rounded,
              title: 'Auditor',
              value: v.auditor,
              color: const Color(0xFF22C55E),
            ),
            const SizedBox(height: 10),
            _InfoTile(
              icon: Icons.description_rounded,
              title: 'Documentos registrados',
              value: '${v.documentos} archivo(s)',
              color: const Color(0xFFF97316),
            ),
            const SizedBox(height: 10),
            _InfoTile(
              icon: Icons.payments_outlined,
              title: 'Pago (dato registrado en BD)',
              value: v.pagoConfirmado ? 'Marcado como confirmado' : 'Sin confirmar',
              color: const Color(0xFF38BDF8),
            ),
            const SizedBox(height: 10),
            _InfoTile(
              icon: Icons.info_outline,
              title: 'Estado del proceso',
              value: v.estadoProceso,
              color: const Color(0xFFFACC15),
            ),
            const SizedBox(height: 10),
            _InfoTile(
              icon: Icons.calendar_month_outlined,
              title: 'Fecha de registro',
              value: v.fechaRegistro,
              color: const Color(0xFF38BDF8),
            ),
            if (v.motivoRechazo.isNotEmpty) ...[
              const SizedBox(height: 10),
              _InfoTile(
                icon: Icons.report_problem_outlined,
                title: 'Motivo del rechazo',
                value: v.motivoRechazo,
                color: const Color(0xFFEF4444),
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _showDocumentos(_Verificacion v) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => FractionallySizedBox(
        heightFactor: 0.90,
        child: _DocumentosSheet(
          verificacion: v,
          onCambio: _cargar,
        ),
      ),
    );
  }

  Future<void> _aprobar(_Verificacion v) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF020617),
        title: const Text('Aprobar verificación',
            style: TextStyle(color: Colors.white)),
        content: Text(
          '¿Aprobar a ${v.profesional}?\n\n'
          'Laravel exige pago confirmado y los cuatro tipos de documentos '
          'validados. La decisión habilitará la cuenta profesional.',
          style: const TextStyle(color: Color(0xFFCBD5E1)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Sí, aprobar'),
          ),
        ],
      ),
    );
    if (confirmar != true || !mounted) return;
    setState(() => _procesando.add(v.id));
    try {
      final mensaje = await _VerificacionesApi.aprobar(v.id);
      _aviso(mensaje);
      await _cargar();
    } catch (e) {
      _aviso(_mensajeError(e), error: true);
    } finally {
      if (mounted) setState(() => _procesando.remove(v.id));
    }
  }

  Future<void> _rechazar(_Verificacion v) async {
    final motivo = await showDialog<String>(
      context: context,
      builder: (_) => _DialogoMotivo(
        titulo: 'Rechazar verificación',
        descripcion: 'Indica el motivo para ${v.profesional}.',
        etiqueta: 'Motivo (mínimo 10 caracteres)',
        accion: 'Rechazar',
        minCaracteres: 10,
        colorBoton: const Color(0xFFB91C1C),
      ),
    );
    if (motivo == null || !mounted) return;
    setState(() => _procesando.add(v.id));
    try {
      final mensaje = await _VerificacionesApi.rechazar(v.id, motivo);
      _aviso(mensaje);
      await _cargar();
    } catch (e) {
      _aviso(_mensajeError(e), error: true);
    } finally {
      if (mounted) setState(() => _procesando.remove(v.id));
    }
  }
}

/// Hoja administrativa para consultar y revisar cada archivo.
class _DocumentosSheet extends StatefulWidget {
  final _Verificacion verificacion;
  final VoidCallback onCambio;

  const _DocumentosSheet({
    required this.verificacion,
    required this.onCambio,
  });

  @override
  State<_DocumentosSheet> createState() => _DocumentosSheetState();
}

class _DocumentosSheetState extends State<_DocumentosSheet> {
  List<_Documento> _documentos = [];
  bool _cargando = true;
  String? _error;
  final Set<int> _procesando = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _cargar());
  }

  Future<void> _cargar() async {
    if (!mounted) return;
    setState(() {
      _cargando = true;
      _error = null;
    });
    try {
      final docs = await _VerificacionesApi.documentos(widget.verificacion.id);
      if (mounted) setState(() => _documentos = docs);
    } catch (e) {
      if (mounted) setState(() => _error = _mensajeError(e));
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  void _aviso(String texto, {bool error = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(texto),
      backgroundColor: error ? const Color(0xFF991B1B) : const Color(0xFF155E75),
    ));
  }

  Future<void> _revisar(_Documento d, String nuevoEstado) async {
    final esRechazo = nuevoEstado == 'rechazado';
    final comentarios = await showDialog<String>(
      context: context,
      builder: (_) => _DialogoMotivo(
        titulo: esRechazo ? 'Rechazar documento' : 'Validar documento',
        descripcion: '${d.etiqueta} · ${widget.verificacion.profesional}',
        etiqueta: esRechazo ? 'Motivo obligatorio' : 'Comentario opcional',
        accion: esRechazo ? 'Rechazar' : 'Validar',
        minCaracteres: esRechazo ? 1 : 0,
        colorBoton: esRechazo ? const Color(0xFFB91C1C) : const Color(0xFF0E7490),
      ),
    );
    if (comentarios == null || !mounted) return;
    setState(() => _procesando.add(d.id));
    try {
      final mensaje = await _VerificacionesApi.revisarDocumento(
        widget.verificacion.id, d.id, nuevoEstado, comentarios,
      );
      _aviso(mensaje);
      await _cargar();
      widget.onCambio();
    } catch (e) {
      _aviso(_mensajeError(e), error: true);
    } finally {
      if (mounted) setState(() => _procesando.remove(d.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final masRecientes = <String, int>{};
    for (final d in _documentos) {
      masRecientes.putIfAbsent(d.tipo, () => d.id);
    }

    return Container(
      margin: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFF020617),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 20, 10, 12),
            child: Row(
              children: [
                const Icon(Icons.folder_shared_rounded, color: Color(0xFF38BDF8)),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Documentos · ${widget.verificacion.profesional}',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white, fontSize: 18, fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: _cargando ? null : _cargar,
                  tooltip: 'Actualizar',
                  icon: const Icon(Icons.refresh, color: Colors.white),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  tooltip: 'Cerrar',
                  icon: const Icon(Icons.close, color: Colors.white),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                '${_documentos.length} documento(s) registrados · '
                'revisa la versión más reciente de cada tipo',
                style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 12),
              ),
            ),
          ),
          const Divider(color: Color(0xFF334155), height: 24),
          Expanded(
            child: _cargando && _documentos.isEmpty
                ? const Center(child: CircularProgressIndicator(color: Color(0xFF06B6D4)))
                : _error != null
                    ? _ErrorPanel(mensaje: _error!, onReintentar: _cargar)
                    : _documentos.isEmpty
                        ? const Center(
                            child: Padding(
                              padding: EdgeInsets.all(24),
                              child: Text(
                                'Este profesional todavía no ha enviado documentos.',
                                textAlign: TextAlign.center,
                                style: TextStyle(color: Colors.white70),
                              ),
                            ),
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.fromLTRB(14, 4, 14, 24),
                            itemCount: _documentos.length,
                            separatorBuilder: (_, __) => const SizedBox(height: 10),
                            itemBuilder: (context, index) {
                              final d = _documentos[index];
                              final ultimo = masRecientes[d.tipo] == d.id;
                              final ocupado = _procesando.contains(d.id);
                              return Container(
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.055),
                                  borderRadius: BorderRadius.circular(18),
                                  border: Border.all(color: Colors.white.withValues(alpha: 0.10)),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        const Icon(Icons.description_outlined,
                                            color: Color(0xFF38BDF8)),
                                        const SizedBox(width: 9),
                                        Expanded(
                                          child: Text(d.etiqueta,
                                              style: const TextStyle(
                                                color: Colors.white, fontWeight: FontWeight.w800,
                                              )),
                                        ),
                                        _EstadoBadge(
                                          estado: d.estadoLegible,
                                          color: _estadoColor(d.estadoLegible),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 7),
                                    Text(
                                      '#${d.id} · ${ultimo ? "Versión actual" : "Versión anterior"}'
                                      '${d.fecha.isEmpty ? "" : " · ${d.fecha}"}',
                                      style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 12),
                                    ),
                                    if (d.comentarios.isNotEmpty) ...[
                                      const SizedBox(height: 6),
                                      Text(d.comentarios,
                                          style: const TextStyle(color: Colors.white70)),
                                    ],
                                    const SizedBox(height: 10),
                                    Wrap(
                                      spacing: 8,
                                      runSpacing: 7,
                                      children: [
                                        OutlinedButton.icon(
                                          onPressed: ocupado ? null : () => Navigator.push(
                                            context,
                                            MaterialPageRoute<void>(
                                              builder: (_) => _VistaDocumentoScreen(
                                                profesionalId: widget.verificacion.id,
                                                documento: d,
                                              ),
                                            ),
                                          ),
                                          icon: const Icon(Icons.visibility_outlined, size: 18),
                                          label: const Text('Ver archivo'),
                                        ),
                                        if (ultimo && !widget.verificacion.verificado) ...[
                                          FilledButton.icon(
                                            onPressed: ocupado ? null : () => _revisar(d, 'validado'),
                                            icon: const Icon(Icons.check, size: 17),
                                            label: const Text('Validar'),
                                          ),
                                          OutlinedButton.icon(
                                            onPressed: ocupado ? null : () => _revisar(d, 'rechazado'),
                                            icon: const Icon(Icons.close, size: 17),
                                            label: const Text('Rechazar'),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
          ),
        ],
      ),
    );
  }
}

/// Descarga las identificaciones únicamente con Authorization: Bearer.
/// El archivo no se guarda en almacenamiento público ni se abre con una URL libre.
class _VistaDocumentoScreen extends StatefulWidget {
  final int profesionalId;
  final _Documento documento;

  const _VistaDocumentoScreen({required this.profesionalId, required this.documento});

  @override
  State<_VistaDocumentoScreen> createState() => _VistaDocumentoScreenState();
}

class _VistaDocumentoScreenState extends State<_VistaDocumentoScreen> {
  Uint8List? _bytes;
  PdfControllerPinch? _pdfController;
  String? _error;
  bool _cargando = true;
  bool _esPdf = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _cargar());
  }

  Future<void> _cargar() async {
    try {
      final archivo = await _VerificacionesApi.archivo(
        widget.profesionalId, widget.documento.id,
      );
      if (!mounted) return;
      final pdf = archivo.tipoMime.contains('pdf') ||
          (archivo.bytes.length >= 4 &&
              utf8.decode(archivo.bytes.sublist(0, 4), allowMalformed: true) == '%PDF');
      if (!pdf && !archivo.tipoMime.startsWith('image/')) {
        throw Exception('El servidor no devolvió una imagen o PDF válido.');
      }
      setState(() {
        _bytes = archivo.bytes;
        _esPdf = pdf;
        if (pdf) {
          _pdfController = PdfControllerPinch(
            document: PdfDocument.openData(archivo.bytes),
          );
        }
        _cargando = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = _mensajeError(e);
        _cargando = false;
      });
    }
  }

  @override
  void dispose() {
    _pdfController?.dispose();
    _bytes = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF020617),
      appBar: AppBar(
        backgroundColor: const Color(0xFF020617),
        foregroundColor: Colors.white,
        title: Text(widget.documento.etiqueta),
      ),
      body: _cargando
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF06B6D4)))
          : _error != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Text(_error!, textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.white70)),
                  ),
                )
              : _esPdf
                  ? PdfViewPinch(
                      controller: _pdfController!,
                      onDocumentError: (error) {
                        if (mounted) {
                          setState(() => _error = 'No se pudo mostrar el PDF: $error');
                        }
                      },
                    )
                  : InteractiveViewer(
                      minScale: 0.7,
                      maxScale: 5.0,
                      child: Center(child: Image.memory(_bytes!, fit: BoxFit.contain)),
                    ),
    );
  }
}

/// Campo de decisión con ciclo de vida propio para evitar controladores
/// de texto usados después de cerrar el diálogo.
class _DialogoMotivo extends StatefulWidget {
  final String titulo;
  final String descripcion;
  final String etiqueta;
  final String accion;
  final int minCaracteres;
  final Color colorBoton;

  const _DialogoMotivo({
    required this.titulo,
    required this.descripcion,
    required this.etiqueta,
    required this.accion,
    required this.minCaracteres,
    required this.colorBoton,
  });

  @override
  State<_DialogoMotivo> createState() => _DialogoMotivoState();
}

class _DialogoMotivoState extends State<_DialogoMotivo> {
  final TextEditingController _controller = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    backgroundColor: const Color(0xFF020617),
    title: Text(widget.titulo, style: const TextStyle(color: Colors.white)),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(widget.descripcion,
            style: const TextStyle(color: Color(0xFFCBD5E1))),
        const SizedBox(height: 14),
        TextField(
          controller: _controller,
          maxLength: 2000,
          maxLines: 4,
          minLines: 2,
          style: const TextStyle(color: Colors.white),
          decoration: InputDecoration(
            labelText: widget.etiqueta,
            labelStyle: const TextStyle(color: Color(0xFFCBD5E1)),
            errorText: _error,
            border: const OutlineInputBorder(),
          ),
        ),
      ],
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancelar'),
      ),
      FilledButton(
        style: FilledButton.styleFrom(backgroundColor: widget.colorBoton),
        onPressed: () {
          final texto = _controller.text.trim();
          if (texto.length < widget.minCaracteres) {
            setState(() => _error = widget.minCaracteres == 1
                ? 'El motivo es obligatorio.'
                : 'Escribe al menos ${widget.minCaracteres} caracteres.');
            return;
          }
          Navigator.pop(context, texto);
        },
        child: Text(widget.accion),
      ),
    ],
  );
}

class _ErrorPanel extends StatelessWidget {
  final String mensaje;
  final VoidCallback onReintentar;

  const _ErrorPanel({required this.mensaje, required this.onReintentar});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 14),
    child: Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.wifi_off_rounded, color: Color(0xFFEF4444), size: 42),
          const SizedBox(height: 14),
          Text(mensaje, textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white70)),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: onReintentar,
            icon: const Icon(Icons.refresh),
            label: const Text('Reintentar'),
          ),
        ],
      ),
    ),
  );
}

class _HeaderVerificaciones extends StatelessWidget {
  final int pendientes;
  final int enRevision;
  final int verificados;

  const _HeaderVerificaciones({
    required this.pendientes,
    required this.enRevision,
    required this.verificados,
  });

  @override
  Widget build(BuildContext context) {
    final bool isWide = MediaQuery.of(context).size.width >= 720;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(isWide ? 26 : 20),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.065),
        borderRadius: BorderRadius.circular(32),
        border: Border.all(color: Colors.white.withValues(alpha: 0.11)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF06B6D4).withValues(alpha: 0.18),
            blurRadius: 30,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: isWide
          ? Row(
              children: [
                _HeaderIcon(),
                const SizedBox(width: 18),
                const Expanded(child: _HeaderText()),
                const SizedBox(width: 18),
                _HeaderCounters(
                  pendientes: pendientes,
                  enRevision: enRevision,
                  verificados: verificados,
                ),
              ],
            )
          : Column(
              children: [
                _HeaderIcon(),
                const SizedBox(height: 16),
                const _HeaderText(),
                const SizedBox(height: 16),
                _HeaderCounters(
                  pendientes: pendientes,
                  enRevision: enRevision,
                  verificados: verificados,
                ),
              ],
            ),
    );
  }
}

class _HeaderIcon extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 70,
      height: 70,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color(0xFF06B6D4),
            Color(0xFF2563EB),
            Color(0xFF1E40AF),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(25),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF06B6D4).withValues(alpha: 0.35),
            blurRadius: 28,
          ),
        ],
      ),
      child: const Icon(
        Icons.fact_check_rounded,
        color: Colors.white,
        size: 38,
      ),
    );
  }
}

class _HeaderText extends StatelessWidget {
  const _HeaderText();

  @override
  Widget build(BuildContext context) {
    final bool isWide = MediaQuery.of(context).size.width >= 720;

    return Column(
      crossAxisAlignment:
          isWide ? CrossAxisAlignment.start : CrossAxisAlignment.center,
      children: [
        const Text(
          'Verificación profesional',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Colors.white,
            fontSize: 28,
            fontWeight: FontWeight.w900,
            letterSpacing: -0.3,
          ),
        ),
        const SizedBox(height: 7),
        Text(
          'Aquí el auditor revisará documentos y dará acceso al panel profesional.',
          textAlign: isWide ? TextAlign.left : TextAlign.center,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.62),
            fontSize: 13.5,
            height: 1.35,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class _HeaderCounters extends StatelessWidget {
  final int pendientes;
  final int enRevision;
  final int verificados;

  const _HeaderCounters({
    required this.pendientes,
    required this.enRevision,
    required this.verificados,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      alignment: WrapAlignment.center,
      children: [
        _SmallCounter(
          label: 'Pendientes',
          value: pendientes.toString(),
          icon: Icons.pending_rounded,
          color: const Color(0xFFFACC15),
        ),
        _SmallCounter(
          label: 'Revisión',
          value: enRevision.toString(),
          icon: Icons.manage_search_rounded,
          color: const Color(0xFF38BDF8),
        ),
        _SmallCounter(
          label: 'Verificados',
          value: verificados.toString(),
          icon: Icons.verified_rounded,
          color: const Color(0xFF22C55E),
        ),
      ],
    );
  }
}

class _SmallCounter extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const _SmallCounter({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 122,
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.075),
        borderRadius: BorderRadius.circular(19),
        border: Border.all(color: Colors.white.withValues(alpha: 0.11)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                Text(
                  label,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.58),
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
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

class _SectionTitle extends StatelessWidget {
  final String title;
  final String subtitle;

  const _SectionTitle({
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 5,
          height: 36,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [
                Color(0xFF06B6D4),
                Color(0xFF2563EB),
              ],
            ),
            borderRadius: BorderRadius.circular(99),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF06B6D4).withValues(alpha: 0.4),
                blurRadius: 12,
              ),
            ],
          ),
        ),
        const SizedBox(width: 11),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: TextStyle(
                  fontSize: 13,
                  color: Colors.white.withValues(alpha: 0.58),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _MetricCard extends StatelessWidget {
  final String title;
  final String value;
  final String subtitle;
  final IconData icon;
  final Color glowColor;

  const _MetricCard({
    required this.title,
    required this.value,
    required this.subtitle,
    required this.icon,
    required this.glowColor,
  });

  @override
  Widget build(BuildContext context) {
    final bool isSmall = MediaQuery.of(context).size.width < 500;

    return Container(
      width: isSmall ? (MediaQuery.of(context).size.width - 46) / 2 : 250,
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.065),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: Colors.white.withValues(alpha: 0.11)),
        boxShadow: [
          BoxShadow(
            color: glowColor.withValues(alpha: 0.12),
            blurRadius: 26,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _GlowIcon(icon: icon, glowColor: glowColor),
          const SizedBox(height: 13),
          Text(
            value,
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w900,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            title,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: Color(0xFFE2E8F0),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12,
              color: Colors.white.withValues(alpha: 0.52),
            ),
          ),
        ],
      ),
    );
  }
}

class _SearchFilterPanel extends StatelessWidget {
  final TextEditingController controller;
  final String filtroEstado;
  final ValueChanged<String> onFiltroChanged;

  const _SearchFilterPanel({
    required this.controller,
    required this.filtroEstado,
    required this.onFiltroChanged,
  });

  @override
  Widget build(BuildContext context) {
    final bool isWide = MediaQuery.of(context).size.width >= 720;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: Colors.white.withValues(alpha: 0.10)),
      ),
      child: isWide
          ? Row(
              children: [
                Expanded(child: _buildSearch()),
                const SizedBox(width: 12),
                SizedBox(width: 235, child: _buildDropdown()),
              ],
            )
          : Column(
              children: [
                _buildSearch(),
                const SizedBox(height: 12),
                _buildDropdown(),
              ],
            ),
    );
  }

  Widget _buildSearch() {
    return TextField(
      controller: controller,
      style: const TextStyle(
        color: Colors.white,
        fontWeight: FontWeight.w800,
      ),
      cursorColor: const Color(0xFF06B6D4),
      decoration: InputDecoration(
        hintText: 'Buscar profesional, perfil, plan o auditor...',
        hintStyle: TextStyle(
          color: Colors.white.withValues(alpha: 0.42),
          fontSize: 13,
        ),
        prefixIcon: const Icon(
          Icons.search_rounded,
          color: Color(0xFF06B6D4),
        ),
        filled: true,
        fillColor: Colors.black.withValues(alpha: 0.26),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(19),
          borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.10)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(19),
          borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.10)),
        ),
        focusedBorder: const OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(19)),
          borderSide: BorderSide(
            color: Color(0xFF06B6D4),
            width: 1.4,
          ),
        ),
      ),
    );
  }

  Widget _buildDropdown() {
    return DropdownButtonFormField<String>(
      key: ValueKey(filtroEstado),
      initialValue: filtroEstado,
      dropdownColor: const Color(0xFF020617),
      style: const TextStyle(
        color: Colors.white,
        fontWeight: FontWeight.w800,
      ),
      iconEnabledColor: const Color(0xFF06B6D4),
      decoration: InputDecoration(
        prefixIcon: const Icon(
          Icons.tune_rounded,
          color: Color(0xFF06B6D4),
        ),
        filled: true,
        fillColor: Colors.black.withValues(alpha: 0.26),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(19),
          borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.10)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(19),
          borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.10)),
        ),
      ),
      items: const [
        DropdownMenuItem(value: 'Todos', child: Text('Todos')),
        DropdownMenuItem(value: 'Pendiente', child: Text('Pendiente')),
        DropdownMenuItem(value: 'En revisión', child: Text('En revisión')),
        DropdownMenuItem(value: 'Verificado', child: Text('Verificado')),
        DropdownMenuItem(value: 'Rechazado', child: Text('Rechazado')),
      ],
      onChanged: (value) {
        if (value != null) onFiltroChanged(value);
      },
    );
  }
}

class _VerificacionCard extends StatelessWidget {
  final _Verificacion verificacion;
  final VoidCallback onTap;
  final VoidCallback onDocumentos;
  final VoidCallback? onAprobar;
  final VoidCallback? onRechazar;

  const _VerificacionCard({
    required this.verificacion,
    required this.onTap,
    required this.onDocumentos,
    required this.onAprobar,
    required this.onRechazar,
  });

  @override
  Widget build(BuildContext context) {
    final color = _estadoColor(verificacion.estado);

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(28),
      child: InkWell(
        borderRadius: BorderRadius.circular(28),
        onTap: onTap,
        child: Ink(
          padding: const EdgeInsets.all(17),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.065),
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: Colors.white.withValues(alpha: 0.11)),
            boxShadow: [
              BoxShadow(
                color: color.withValues(alpha: 0.11),
                blurRadius: 24,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  _Avatar(nombre: verificacion.profesional, color: color),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _NameBlock(
                      nombre: verificacion.profesional,
                      correo: verificacion.correo,
                    ),
                  ),
                  _EstadoBadge(estado: verificacion.estado, color: color),
                ],
              ),
              const SizedBox(height: 13),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _ChipInfo(
                    icon: Icons.work_rounded,
                    label: verificacion.perfil,
                    color: const Color(0xFFA855F7),
                  ),
                  _ChipInfo(
                    icon: Icons.workspace_premium_rounded,
                    label: verificacion.plan,
                    color: const Color(0xFFFACC15),
                  ),
                  _ChipInfo(
                    icon: Icons.description_rounded,
                    label: '${verificacion.documentos} docs',
                    color: const Color(0xFF38BDF8),
                  ),
                ],
              ),
              const Spacer(),
              Divider(color: Colors.white.withValues(alpha: 0.10), height: 22),
              Row(
                children: [
                  Expanded(
                    child: _MiniInfo(
                      icon: Icons.verified_user_rounded,
                      text: verificacion.auditor,
                    ),
                  ),
                  _ActionButton(
                    icon: Icons.description_rounded,
                    color: const Color(0xFF38BDF8),
                    onTap: onDocumentos,
                  ),
                  const SizedBox(width: 8),
                  _ActionButton(
                    icon: Icons.check_rounded,
                    color: const Color(0xFF22C55E),
                    onTap: onAprobar,
                  ),
                  const SizedBox(width: 8),
                  _ActionButton(
                    icon: Icons.close_rounded,
                    color: const Color(0xFFEF4444),
                    onTap: onRechazar,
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

class _EstadoBadge extends StatelessWidget {
  final String estado;
  final Color color;

  const _EstadoBadge({
    required this.estado,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Text(
        estado,
        style: TextStyle(
          color: color,
          fontSize: 11.5,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }
}

class _Avatar extends StatelessWidget {
  final String nombre;
  final Color color;

  const _Avatar({
    required this.nombre,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final inicial = nombre.trim().isEmpty ? '?' : nombre.trim()[0].toUpperCase();

    return Container(
      width: 56,
      height: 56,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: color.withValues(alpha: 0.65), width: 1.5),
        boxShadow: [
          BoxShadow(color: color.withValues(alpha: 0.30), blurRadius: 18),
        ],
      ),
      child: CircleAvatar(
        backgroundColor: color.withValues(alpha: 0.15),
        child: Text(
          inicial,
          style: TextStyle(
            color: color,
            fontSize: 22,
            fontWeight: FontWeight.w900,
          ),
        ),
      ),
    );
  }
}

class _NameBlock extends StatelessWidget {
  final String nombre;
  final String correo;

  const _NameBlock({
    required this.nombre,
    required this.correo,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          nombre,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 16.5,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          correo,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.56),
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _ChipInfo extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;

  const _ChipInfo({
    required this.icon,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(maxWidth: 210),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 15),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: color,
                fontSize: 11.5,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniInfo extends StatelessWidget {
  final IconData icon;
  final String text;

  const _MiniInfo({
    required this.icon,
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: Colors.white.withValues(alpha: 0.50), size: 17),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.62),
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}

class _ActionButton extends StatelessWidget {
  final IconData icon;
  final Color color;
  final VoidCallback? onTap;

  const _ActionButton({
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: color.withValues(alpha: onTap == null ? 0.035 : 0.11),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withValues(alpha: onTap == null ? 0.10 : 0.25)),
        ),
        child: Icon(icon, color: onTap == null ? color.withValues(alpha: 0.3) : color, size: 20),
      ),
    );
  }
}

class _PremiumBottomSheet extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color glowColor;
  final Widget child;

  const _PremiumBottomSheet({
    required this.title,
    required this.icon,
    required this.glowColor,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.all(14),
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: const Color(0xFF020617),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
        boxShadow: [
          BoxShadow(
            color: glowColor.withValues(alpha: 0.18),
            blurRadius: 30,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.88),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 48,
              height: 5,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(99),
              ),
            ),
            const SizedBox(height: 20),
            _GlowIcon(icon: icon, glowColor: glowColor),
            const SizedBox(height: 14),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 23,
                fontWeight: FontWeight.w900,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 14),
            Flexible(fit: FlexFit.loose, child: SingleChildScrollView(child: child)),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: glowColor,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                  ),
                ),
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.check_rounded),
                label: const Text(
                  'Entendido',
                  style: TextStyle(fontWeight: FontWeight.w900),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String value;
  final Color color;

  const _InfoTile({
    required this.icon,
    required this.title,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: color.withValues(alpha: 0.20)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.50),
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  value,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13.8,
                    fontWeight: FontWeight.w900,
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

class _EmptyPanel extends StatelessWidget {
  const _EmptyPanel();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 250,
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: Colors.white.withValues(alpha: 0.11)),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.manage_search_rounded,
            color: Color(0xFF06B6D4),
            size: 52,
          ),
          const SizedBox(height: 12),
          const Text(
            'No hay verificaciones para mostrar',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Intenta cambiar el filtro o la búsqueda.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.58),
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _GlowIcon extends StatelessWidget {
  final IconData icon;
  final Color glowColor;

  const _GlowIcon({
    required this.icon,
    required this.glowColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 52,
      height: 52,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: glowColor.withValues(alpha: 0.12),
        border: Border.all(color: glowColor.withValues(alpha: 0.35)),
        boxShadow: [
          BoxShadow(color: glowColor.withValues(alpha: 0.22), blurRadius: 22),
        ],
      ),
      child: Icon(icon, color: glowColor, size: 27),
    );
  }
}

Color _estadoColor(String estado) {
  final e = estado.toLowerCase();

  if (e.contains('pendiente')) return const Color(0xFFFACC15);
  if (e.contains('revisión')) return const Color(0xFF38BDF8);
  if (e.contains('verificado') || e.contains('validado')) return const Color(0xFF22C55E);
  if (e.contains('rechazado')) return const Color(0xFFEF4444);

  return const Color(0xFF94A3B8);
}

class _MovingParticlesPainter extends CustomPainter {
  final double progress;
  final List<_Particle> particles;

  _MovingParticlesPainter({required this.progress})
      : particles = List.generate(80, (index) {
          final random = Random(index * 841);
          return _Particle(
            x: random.nextDouble(),
            y: random.nextDouble(),
            radius: 0.8 + random.nextDouble() * 2.1,
            speed: 0.015 + random.nextDouble() * 0.045,
            opacity: 0.22 + random.nextDouble() * 0.58,
          );
        });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint();

    for (final particle in particles) {
      final animatedY = (particle.y + progress * particle.speed) % 1.0;
      final wave = sin((progress * 2 * pi) + particle.y * 10) * 14;

      final position = Offset(
        particle.x * size.width + wave,
        animatedY * size.height,
      );

      paint.color = Colors.white.withValues(alpha: particle.opacity);
      canvas.drawCircle(position, particle.radius, paint);
    }

    final linePaint = Paint()
      ..strokeWidth = 0.4
      ..color = Colors.white.withValues(alpha: 0.055);

    for (int i = 0; i < particles.length; i++) {
      for (int j = i + 1; j < particles.length; j++) {
        final p1 = particles[i];
        final p2 = particles[j];

        final o1 = Offset(
          p1.x * size.width,
          ((p1.y + progress * p1.speed) % 1.0) * size.height,
        );

        final o2 = Offset(
          p2.x * size.width,
          ((p2.y + progress * p2.speed) % 1.0) * size.height,
        );

        if ((o1 - o2).distance < 100) {
          canvas.drawLine(o1, o2, linePaint);
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _MovingParticlesPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}

class _Particle {
  final double x;
  final double y;
  final double radius;
  final double speed;
  final double opacity;

  const _Particle({
    required this.x,
    required this.y,
    required this.radius,
    required this.speed,
    required this.opacity,
  });
}


/// Datos reales de GET /api/admin/verificaciones.
class _Verificacion {
  final int id;
  final String profesional;
  final String correo;
  final String perfil;
  final String plan;
  final String estado;
  final String estadoProceso;
  final String auditor;
  final int documentos;
  final bool verificado;
  final bool pagoConfirmado;
  final String motivoRechazo;
  final String fechaRegistro;

  const _Verificacion({
    required this.id,
    required this.profesional,
    required this.correo,
    required this.perfil,
    required this.plan,
    required this.estado,
    required this.estadoProceso,
    required this.auditor,
    required this.documentos,
    required this.verificado,
    required this.pagoConfirmado,
    required this.motivoRechazo,
    required this.fechaRegistro,
  });

  factory _Verificacion.fromJson(Map<String, dynamic> j) {
    final idPlan = _entero(j['plan_id']);
    final idAuditor = _entero(j['auditor_id']);
    const estados = {
      'pendiente': 'Pendiente',
      'en_revision': 'En revisión',
      'verificado': 'Verificado',
      'rechazado': 'Rechazado',
    };
    final esVerificado = j['verificado'] == true || j['verificado'] == 1;
    return _Verificacion(
      id: _entero(j['id']) ?? 0,
      profesional: (j['profesional'] ?? 'Sin nombre').toString(),
      correo: (j['correo'] ?? '').toString(),
      perfil: (j['perfil'] ?? 'Sin perfil').toString(),
      plan: idPlan == null ? 'Sin plan asociado' : 'Plan #$idPlan',
      estado: estados[j['estado']?.toString()] ?? 'Pendiente',
      estadoProceso: (j['estado_proceso'] ?? 'No indicado').toString(),
      auditor: idAuditor == null ? 'Sin asignar' : 'Auditor #$idAuditor',
      documentos: _entero(j['documentos']) ?? 0,
      verificado: esVerificado,
      pagoConfirmado: j['pago_confirmado'] == true || j['pago_confirmado'] == 1,
      motivoRechazo: (j['motivo_rechazo'] ?? '').toString(),
      fechaRegistro: _fechaLegible(j['fecha_registro']),
    );
  }
}

class _Documento {
  final int id;
  final String tipo;
  final String estado;
  final String comentarios;
  final String fecha;

  const _Documento({
    required this.id, required this.tipo, required this.estado,
    required this.comentarios, required this.fecha,
  });

  factory _Documento.fromJson(Map<String, dynamic> json) => _Documento(
    id: _entero(json['id']) ?? 0,
    tipo: (json['tipo'] ?? '').toString(),
    estado: (json['estado'] ?? 'pendiente').toString(),
    comentarios: (json['comentarios'] ?? '').toString(),
    fecha: _fechaLegible(json['creado_en']),
  );

  String get etiqueta {
    switch (tipo) {
      case 'foto_rostro': return 'Fotografía del rostro';
      case 'ine_pasaporte': return 'INE o pasaporte';
      case 'comprobante_domicilio': return 'Comprobante de domicilio';
      case 'cedula_certificado': return 'Cédula o certificado';
      default: return tipo;
    }
  }

  String get estadoLegible {
    switch (estado) {
      case 'validado': return 'Validado';
      case 'rechazado': return 'Rechazado';
      default: return 'Pendiente';
    }
  }
}

class _ArchivoPrivado {
  final Uint8List bytes;
  final String tipoMime;
  const _ArchivoPrivado(this.bytes, this.tipoMime);
}

class _VerificacionesApi {
  static const String base =
      'https://corporativolegaldigital.com/api/admin/verificaciones';
  static const Duration tiempoMaximo = Duration(seconds: 30);

  static Future<Map<String, String>> _headers() async {
    final prefs = await SharedPreferences.getInstance();
    final token = (prefs.getString('token') ?? '').trim().replaceFirst(
      RegExp(r'^Bearer\s+', caseSensitive: false), '',
    );
    if (token.isEmpty) {
      throw Exception('No hay sesión de administrador. Inicia sesión nuevamente.');
    }
    return {
      'Accept': 'application/json',
      'Authorization': 'Bearer $token',
    };
  }

  static Map<String, dynamic> _decodificar(http.Response response) {
    try {
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      if (decoded is Map) return Map<String, dynamic>.from(decoded);
    } catch (_) { /* Manejo de error HTTP más abajo. */ }
    throw Exception('Respuesta no válida de Laravel (HTTP ${response.statusCode}).');
  }

  static String _mensaje(Map<String, dynamic> json, String fallback) {
    final texto = (json['mensaje'] ?? json['message'] ?? '').toString().trim();
    final pendientes = json['documentos_pendientes'];
    if (pendientes is List && pendientes.isNotEmpty) {
      final tipos = pendientes.map((e) => e.toString().replaceAll('_', ' ')).join(', ');
      return '${texto.isEmpty ? fallback : texto} Pendientes: $tipos.';
    }
    return texto.isEmpty ? fallback : texto;
  }

  static Future<Map<String, dynamic>> _solicitar(
      String metodo, String ruta, [Map<String, dynamic>? cuerpo]) async {
    final headers = await _headers();
    http.Response respuesta;
    final url = Uri.parse('$base$ruta');
    try {
      if (metodo == 'GET') {
        respuesta = await http.get(url, headers: headers).timeout(tiempoMaximo);
      } else if (metodo == 'POST') {
        respuesta = await http.post(url,
          headers: {...headers, 'Content-Type': 'application/json'},
          body: jsonEncode(cuerpo ?? {}),
        ).timeout(tiempoMaximo);
      } else {
        respuesta = await http.patch(url,
          headers: {...headers, 'Content-Type': 'application/json'},
          body: jsonEncode(cuerpo ?? {}),
        ).timeout(tiempoMaximo);
      }
    } catch (e) {
      throw Exception('No fue posible comunicarse con el servidor: $e');
    }
    if (respuesta.statusCode == 401) {
      throw Exception('Sesión caducada o no autorizada. Inicia sesión nuevamente.');
    }
    if (respuesta.statusCode == 403) {
      throw Exception('Tu cuenta no tiene permisos de administrador.');
    }
    final json = _decodificar(respuesta);
    if (respuesta.statusCode < 200 || respuesta.statusCode >= 300 || json['success'] != true) {
      throw Exception(_mensaje(json, 'Error HTTP ${respuesta.statusCode}.'));
    }
    return json;
  }

  static Future<List<_Verificacion>> listar() async {
    final json = await _solicitar('GET', '');
    final data = json['data'];
    if (data is! List) throw Exception('El servidor no devolvió la lista de verificaciones.');
    return data.map((e) => _Verificacion.fromJson(Map<String, dynamic>.from(e as Map))).toList();
  }

  static Future<List<_Documento>> documentos(int profesionalId) async {
    final json = await _solicitar('GET', '/$profesionalId/documentos');
    final data = json['data'];
    if (data is! List) throw Exception('El servidor no devolvió los documentos.');
    return data.map((e) => _Documento.fromJson(Map<String, dynamic>.from(e as Map))).toList();
  }

  static Future<String> revisarDocumento(
      int profesionalId, int documentoId, String estado, String comentarios) async {
    final json = await _solicitar('PATCH',
      '/$profesionalId/documentos/$documentoId/revisar',
      {'estado': estado, 'comentarios': comentarios},
    );
    return _mensaje(json, 'Documento revisado correctamente.');
  }

  static Future<String> aprobar(int id) async {
    final json = await _solicitar('POST', '/$id/aprobar');
    return _mensaje(json, 'Profesional aprobado correctamente.');
  }

  static Future<String> rechazar(int id, String motivo) async {
    final json = await _solicitar('POST', '/$id/rechazar', {'motivo': motivo});
    return _mensaje(json, 'Solicitud rechazada.');
  }

  static Future<_ArchivoPrivado> archivo(int profesionalId, int documentoId) async {
    final headers = await _headers();
    http.Response response;
    try {
      response = await http.get(
        Uri.parse('$base/$profesionalId/documentos/$documentoId/archivo'),
        headers: headers,
      ).timeout(tiempoMaximo);
    } catch (e) {
      throw Exception('No se pudo abrir el archivo: $e');
    }
    if (response.statusCode == 401 || response.statusCode == 403) {
      throw Exception('No hay autorización para abrir el documento.');
    }
    if (response.statusCode != 200) {
      final contenido = _decodificar(response);
      throw Exception(_mensaje(contenido, 'No se pudo abrir el documento.'));
    }
    return _ArchivoPrivado(
      response.bodyBytes,
      response.headers['content-type']?.toLowerCase() ?? '',
    );
  }
}

int? _entero(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '');
}

String _fechaLegible(dynamic entrada) {
  if (entrada == null || entrada.toString().trim().isEmpty) return 'No registrada';
  final valor = entrada.toString();
  final fecha = DateTime.tryParse(valor);
  if (fecha == null) return valor;
  String n(int v) => v.toString().padLeft(2, '0');
  return '${n(fecha.day)}/${n(fecha.month)}/${fecha.year} ${n(fecha.hour)}:${n(fecha.minute)}';
}

String _mensajeError(Object error) => error.toString().replaceFirst(RegExp(r'^Exception: '), '');
