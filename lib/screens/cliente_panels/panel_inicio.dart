import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'casos_archivados_screen.dart';
import '../../services/api_services/cliente_profesionales_api.dart';
import '../../services/api_services/api_client.dart';
import '../../theme/legal_chrome_theme_controller.dart';

class PanelInicio extends StatefulWidget {
  final String nombreUsuario;
  final String? servicioSeleccionado;
  final List<String> serviciosDisponibles;
  final String especialidadBusqueda;
  final VoidCallback onAbrirServicios;
  final ValueChanged<String> onSeleccionarServicio;
  final ValueChanged<String> onBuscarEspecialidad;

  const PanelInicio({
    super.key,
    required this.nombreUsuario,
    required this.servicioSeleccionado,
    required this.serviciosDisponibles,
    required this.especialidadBusqueda,
    required this.onAbrirServicios,
    required this.onSeleccionarServicio,
    required this.onBuscarEspecialidad,
  });

  @override
  State<PanelInicio> createState() => _PanelInicioState();
}

class _PanelInicioState extends State<PanelInicio> {
  static const Color _gold = Color(0xFFD6A84F);
  static const Color _red = Color(0xFFB8322D);

  final ClienteProfesionalesApi _api = ClienteProfesionalesApi();
  final ApiClient _apiClient = ApiClient();

  final Set<int> _casosSeleccionados = {};
  bool _modoSeleccionCasos = false;

  late final TextEditingController _busquedaController;

  bool _cargandoEspecialidades = false;
  List<String> _especialidades = [];
  List<Map<String, String>> _sugerenciasBusqueda = [];

  bool _cargandoCasos = true;
  String _errorCasos = '';
  List<Map<String, dynamic>> _casos = [];

  bool _cargandoHistorial = true;
  String _errorHistorial = '';
  List<Map<String, dynamic>> _historialCasos = [];

  int _totalActivos = 0;


  @override
  void initState() {
    super.initState();
    _busquedaController =
        TextEditingController(text: widget.especialidadBusqueda);
    _busquedaController.addListener(_onBusquedaChanged);
    _cargarEspecialidades();
    _cargarMisCasos();
<<<<<<< HEAD
=======
    _cargarHistorialCliente();
    LegalChromeThemeController.init();
>>>>>>> 4cf5bdeb (Actualizacion 03-12-26)
  }

  @override
  void didUpdateWidget(covariant PanelInicio oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (widget.especialidadBusqueda != oldWidget.especialidadBusqueda &&
        _busquedaController.text != widget.especialidadBusqueda) {
      _busquedaController.text = widget.especialidadBusqueda;
    }
  }

  @override
  void dispose() {
    _busquedaController.removeListener(_onBusquedaChanged);
    _busquedaController.dispose();
    super.dispose();
  }

  Future<int> _obtenerClienteId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt('id') ?? 0;
  }
<<<<<<< HEAD
=======

  Future<void> _cargarTodoInicio() async {
    await Future.wait([
      _cargarMisCasos(),
      _cargarHistorialCliente(),
    ]);
  }
>>>>>>> 4cf5bdeb (Actualizacion 03-12-26)

  Future<void> _cargarMisCasos() async {
    if (!mounted) return;

    setState(() {
      _cargandoCasos = true;
      _errorCasos = '';
    });

    try {
      final clienteId = await _obtenerClienteId();

      if (clienteId <= 0) {
        if (!mounted) return;

        setState(() {
          _cargandoCasos = false;
          _errorCasos = 'No se pudo identificar al cliente.';
          _casos = [];
          _totalActivos = 0;
        });
        return;
      }

      final casos = await _api.getMisCasos(
        clienteId: clienteId,
        limit: 50,
      );

      if (!mounted) return;

      setState(() {
        _casos = casos;
        _totalActivos = casos.length;
        _cargandoCasos = false;
        _casosSeleccionados.clear();
        _modoSeleccionCasos = false;
      });

      await _cargarConteoCasos();
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _cargandoCasos = false;
        _errorCasos = 'No se pudo cargar el historial de casos.';
      });
    }
  }

  Future<void> _cargarHistorialCliente() async {
    if (!mounted) return;

    setState(() {
      _cargandoHistorial = true;
      _errorHistorial = '';
    });

    try {
      final clienteId = await _obtenerClienteId();

      if (clienteId <= 0) {
        if (!mounted) return;

        setState(() {
          _cargandoHistorial = false;
          _errorHistorial = 'No se pudo identificar al cliente.';
          _historialCasos = [];
        });
        return;
      }

      final historial = await _api.getHistorialCasosCliente(
        clienteId: clienteId,
        limit: 10,
      );

      if (!mounted) return;

      setState(() {
        _historialCasos = historial;
        _cargandoHistorial = false;
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _cargandoHistorial = false;
        _errorHistorial = 'No se pudo cargar el historial.';
      });
    }
  }

  Future<void> _cargarConteoCasos() async {
    try {
      final clienteId = await _obtenerClienteId();

      if (clienteId <= 0) return;

      final conteo = await _api.getConteoCasos(clienteId: clienteId);

      if (!mounted) return;

      setState(() {
        _totalActivos = conteo['activos'] ?? _totalActivos;
      });
    } catch (_) {
      // No rompemos la pantalla si falla solo el conteo.
    }
  }

  Future<void> _cargarEspecialidades() async {
    if (mounted) {
      setState(() {
        _cargandoEspecialidades = true;
      });
    }

    try {
      final items = await _api.getEspecialidades(limit: 150);

      if (!mounted) return;

      setState(() {
        _especialidades = items.toSet().toList()..sort();
        _cargandoEspecialidades = false;
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _cargandoEspecialidades = false;
      });
    }
  }

  void _onBusquedaChanged() {
    final q = _busquedaController.text.trim().toLowerCase();

    if (q.isEmpty) {
      if (mounted && _sugerenciasBusqueda.isNotEmpty) {
        setState(() {
          _sugerenciasBusqueda = [];
        });
      }
      return;
    }

    final sugerencias = <Map<String, String>>[];
    final seen = <String>{};

    void addSugerencia({
      required String tipo,
      required String valor,
      required String icono,
    }) {
      final key = '${tipo.toLowerCase()}::${valor.toLowerCase()}';

      if (!seen.add(key)) return;

      sugerencias.add({
        'tipo': tipo,
        'valor': valor,
        'icono': icono,
      });
    }

    final serviciosMatch = widget.serviciosDisponibles
        .where((s) => s.toLowerCase().contains(q))
        .take(5);

    for (final servicio in serviciosMatch) {
      addSugerencia(
        tipo: 'servicio',
        valor: servicio,
        icono: 'miscellaneous_services_rounded',
      );
    }

    final especialidadesMatch =
        _especialidades.where((e) => e.toLowerCase().contains(q)).take(7);

    for (final especialidad in especialidadesMatch) {
      addSugerencia(
        tipo: 'especialidad',
        valor: especialidad,
        icono: 'balance_rounded',
      );
    }

    if (!mounted) return;

    setState(() {
      _sugerenciasBusqueda = sugerencias.take(8).toList();
    });
  }

  String? _servicioExacto(String q) {
    final objetivo = q.trim().toLowerCase();

    if (objetivo.isEmpty) return null;

    for (final servicio in widget.serviciosDisponibles) {
      if (servicio.trim().toLowerCase() == objetivo) {
        return servicio;
      }
    }

    return null;
  }

  void _buscar() {
    final valor = _busquedaController.text.trim();

    if (valor.isEmpty) {
      widget.onBuscarEspecialidad('');
      return;
    }

    final servicio = _servicioExacto(valor);

    if (servicio != null) {
      widget.onSeleccionarServicio(servicio);
      widget.onBuscarEspecialidad('');
      widget.onAbrirServicios();
      return;
    }

    widget.onBuscarEspecialidad(valor);
    widget.onAbrirServicios();
  }

  void _seleccionarSugerencia(Map<String, String> sugerencia) {
    final valor = sugerencia['valor']?.trim() ?? '';
    final tipo = sugerencia['tipo']?.toLowerCase().trim() ?? '';

    if (valor.isEmpty) return;

    _busquedaController.text = valor;
    _busquedaController.selection = TextSelection.fromPosition(
      TextPosition(offset: _busquedaController.text.length),
    );

    setState(() {
      _sugerenciasBusqueda = [];
    });

    if (tipo == 'servicio') {
      widget.onSeleccionarServicio(valor);
      widget.onBuscarEspecialidad('');
      widget.onAbrirServicios();
      return;
    }

    widget.onBuscarEspecialidad(valor);
    widget.onAbrirServicios();
  }

  IconData _iconoSugerencia(String icono) {
    switch (icono) {
      case 'balance_rounded':
        return Icons.balance_rounded;
      default:
        return Icons.miscellaneous_services_rounded;
    }
  }

  String _normalizarServicio(String servicio) {
    return servicio
        .toLowerCase()
        .trim()
        .replaceAll('á', 'a')
        .replaceAll('é', 'e')
        .replaceAll('í', 'i')
        .replaceAll('ó', 'o')
        .replaceAll('ú', 'u')
        .replaceAll('ñ', 'n');
  }

  IconData _iconoServicio(String servicio) {
    switch (_normalizarServicio(servicio)) {
      case 'abogados':
      case 'abogado':
        return Icons.balance_rounded;
      case 'ajustadores':
      case 'ajustador':
        return Icons.directions_car_filled_rounded;
      case 'peritos en criminalistica':
      case 'perito en criminalistica':
        return Icons.manage_search_rounded;
      case 'valuadores':
      case 'valuador':
        return Icons.real_estate_agent_rounded;
      case 'investigadores':
      case 'investigador':
        return Icons.travel_explore_rounded;
      case 'psicologos':
      case 'psicologo':
        return Icons.psychology_alt_rounded;
      case 'agentes inmobiliarios':
      case 'agente inmobiliario':
        return Icons.home_work_rounded;
      case 'contadores':
      case 'contador':
        return Icons.calculate_rounded;
      case 'agentes crediticios':
      case 'agente crediticio':
        return Icons.account_balance_wallet_rounded;
      case 'asistencia vial':
      case 'asistencia_vial':
        return Icons.car_repair_rounded;
      default:
        return Icons.miscellaneous_services_rounded;
    }
  }


  Color _colorEstado(String estado) {
    switch (estado.toLowerCase()) {
      case 'pendiente':
        return const Color(0xFFE59A36);
      case 'en proceso':
        return const Color(0xFFD6A84F);
      case 'finalizado':
      case 'finalizada':
      case 'completado':
      case 'completada':
        return const Color(0xFF54C26B);
      case 'cancelado':
      case 'cancelada':
        return _red;
      default:
        return const Color(0xFF97A3B6);
    }
  }

  String _fechaCorta(String fechaRaw) {
    if (fechaRaw.isEmpty) return '';

    final value = fechaRaw.replaceFirst('T', ' ');

    if (value.length >= 16) return value.substring(0, 16);
    if (value.length >= 10) return value.substring(0, 10);

    return value;
  }

  String _tituloCaso(Map<String, dynamic> caso) {
    final titulo = caso['titulo']?.toString().trim() ?? '';
    if (titulo.isNotEmpty) return titulo;

    final servicio = caso['servicio']?.toString().trim() ?? '';
    if (servicio.isNotEmpty) return 'Solicitud de $servicio';

    return 'Caso #${caso['id'] ?? ''}';
  }

  String _profesionalCaso(Map<String, dynamic> caso) {
    final profesional = caso['profesional_nombre']?.toString().trim() ??
        caso['nombre_profesional']?.toString().trim() ??
        caso['profesional']?['nombre']?.toString().trim() ??
        '';

    return profesional.isEmpty ? 'Profesional no asignado' : profesional;
  }

  String _descripcionCaso(Map<String, dynamic> caso) {
    final descripcion = caso['descripcion']?.toString().trim() ?? '';
    return descripcion.isEmpty ? 'Sin descripción registrada.' : descripcion;
  }

  String _estadoTexto(Map<String, dynamic> caso) {
    final estado = caso['estado']?.toString().trim() ?? '';
    return estado.isEmpty ? 'sin estado' : estado;
  }

  Future<void> _archivarCaso(int index) async {
    if (index < 0 || index >= _casos.length) return;

    final caso = _casos[index];
    final casoId = int.tryParse('${caso['id']}');
    final clienteId = await _obtenerClienteId();

    if (casoId == null || clienteId <= 0) return;

    final res = await _apiClient.archivarCasoCliente(
      casoId: casoId,
      clienteId: clienteId,
    );

    if (!mounted) return;

    if (res['success'] == true) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Caso archivado')),
      );

      await _cargarTodoInicio();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(res['message'] ?? 'No se pudo archivar')),
      );
    }
  }

  Future<void> _eliminarCaso(int index) async {
    if (index < 0 || index >= _casos.length) return;

    final caso = _casos[index];
    final casoId = int.tryParse('${caso['id']}');
    final clienteId = await _obtenerClienteId();

    if (casoId == null || clienteId <= 0) return;

    final res = await _apiClient.eliminarCasoCliente(
      casoId: casoId,
      clienteId: clienteId,
    );

    if (!mounted) return;

    if (res['success'] == true) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Caso eliminado')),
      );

      await _cargarTodoInicio();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(res['message'] ?? 'No se pudo eliminar')),
      );
    }
  }

  Future<void> _archivarSeleccionados() async {
    final clienteId = await _obtenerClienteId();

    if (clienteId <= 0 || _casosSeleccionados.isEmpty) return;

    final indices = _casosSeleccionados.toList()
      ..sort((a, b) => b.compareTo(a));

    for (final index in indices) {
      if (index < 0 || index >= _casos.length) continue;

      final casoId = int.tryParse('${_casos[index]['id']}');

      if (casoId == null) continue;

      await _apiClient.archivarCasoCliente(
        casoId: casoId,
        clienteId: clienteId,
      );
    }

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Casos archivados')),
    );

    await _cargarTodoInicio();
  }

  Future<void> _eliminarSeleccionados() async {
    final clienteId = await _obtenerClienteId();

    if (clienteId <= 0 || _casosSeleccionados.isEmpty) return;

    final indices = _casosSeleccionados.toList()
      ..sort((a, b) => b.compareTo(a));

    for (final index in indices) {
      if (index < 0 || index >= _casos.length) continue;

      final casoId = int.tryParse('${_casos[index]['id']}');

      if (casoId == null) continue;

      await _apiClient.eliminarCasoCliente(
        casoId: casoId,
        clienteId: clienteId,
      );
    }

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Casos eliminados')),
    );

    await _cargarTodoInicio();
  }

  void _toggleSeleccionCaso(int index) {
    setState(() {
      if (_casosSeleccionados.contains(index)) {
        _casosSeleccionados.remove(index);
      } else {
        _casosSeleccionados.add(index);
      }

      if (_casosSeleccionados.isEmpty) {
        _modoSeleccionCasos = false;
      }
    });
  }

  String _saludo() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Buenos días,';
    if (hour < 19) return 'Buenas tardes,';
    return 'Buenas noches,';
  }

  String _primerNombre() {
    final nombre = widget.nombreUsuario.trim();
    if (nombre.isEmpty) return 'Cliente';
    return nombre.split(' ').first;
  }

  void _irAServicio(String servicio) {
    widget.onSeleccionarServicio(servicio);
    widget.onBuscarEspecialidad('');
    widget.onAbrirServicios();
  }

  void _mostrarDetalleHistorial(Map<String, dynamic> caso) {
    final estado = _estadoTexto(caso);
    final servicio = caso['servicio']?.toString().trim() ?? 'Servicio';
    final fechaRaw = caso['fecha_finalizacion']?.toString() ??
        caso['fecha_creacion']?.toString() ??
        caso['created_at']?.toString() ??
        caso['fecha']?.toString() ??
        '';
    final fecha = _fechaCorta(fechaRaw);
    final color = _colorEstado(estado);

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) {
        return SafeArea(
          child: Container(
            margin: const EdgeInsets.all(14),
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 22),
            decoration: BoxDecoration(
              color: _surface,
              borderRadius: BorderRadius.circular(28),
              border: Border.all(color: _lineColor),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(
                    alpha: LegalChromeThemeController.modoOscuro.value ? 0.45 : 0.16,
                  ),
                  blurRadius: 28,
                  offset: const Offset(0, -8),
                ),
              ],
            ),
<<<<<<< HEAD
          ),
          Stack(
            clipBehavior: Clip.none,
            children: [
              IconButton(
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Notificaciones en ajustes')),
                  );
                },
                icon: const Icon(
                  Icons.notifications_none_rounded,
                  color: Colors.white,
                  size: 29,
                ),
              ),
              Positioned(
                right: 8,
                top: 5,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: _red,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: const Text(
                    '3',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 10,
=======
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 52,
                      height: 5,
                      decoration: BoxDecoration(
                        color: _secondaryText.withValues(alpha: 0.35),
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Container(
                        width: 58,
                        height: 58,
                        decoration: BoxDecoration(
                          color: _gold.withValues(alpha: 0.13),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: _gold.withValues(alpha: 0.25),
                          ),
                        ),
                        child: Icon(
                          _iconoServicio(servicio),
                          color: _gold,
                          size: 31,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Text(
                          _tituloCaso(caso),
                          style: TextStyle(
                            color: _primaryText,
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                            height: 1.08,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.13),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: color.withValues(alpha: 0.25)),
                    ),
                    child: Text(
                      estado,
                      style: TextStyle(
                        color: color,
                        fontWeight: FontWeight.w900,
                        fontSize: 13,
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  _detalleHistorialLinea(
                    Icons.miscellaneous_services_rounded,
                    'Servicio',
                    servicio.isEmpty ? 'Servicio no especificado' : servicio,
                  ),
                  _detalleHistorialLinea(
                    Icons.calendar_month_rounded,
                    'Fecha',
                    fecha.isEmpty ? 'Fecha no disponible' : fecha,
                  ),
                  _detalleHistorialLinea(
                    Icons.folder_open_rounded,
                    'Expediente',
                    '#${caso['id'] ?? ''}',
                  ),
                  _detalleHistorialLinea(
                    Icons.person_outline_rounded,
                    'Profesional',
                    _profesionalCaso(caso),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'Descripción',
                    style: TextStyle(
                      color: _primaryText,
                      fontWeight: FontWeight.w900,
                      fontSize: 17,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _descripcionCaso(caso),
                    style: TextStyle(
                      color: _secondaryText,
                      height: 1.35,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _detalleHistorialLinea(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 13),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: _goldVisual, size: 22),
          const SizedBox(width: 11),
          Expanded(
            child: RichText(
              text: TextSpan(
                style: TextStyle(
                  color: _secondaryText,
                  fontSize: 14.5,
                  fontWeight: FontWeight.w600,
                ),
                children: [
                  TextSpan(
                    text: '$label: ',
                    style: TextStyle(
                      color: _primaryText,
>>>>>>> 4cf5bdeb (Actualizacion 03-12-26)
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  TextSpan(text: value),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _cambiarTema() async {
    await LegalChromeThemeController.alternar();
  }

  Color get _pageBackground =>
      LegalChromeThemeController.modoOscuro.value ? const Color(0xFF07111F) : const Color(0xFFF6F8FC);

  Color get _surface =>
      LegalChromeThemeController.modoOscuro.value ? const Color(0xFF0F1B2B) : Colors.white;

  Color get _surfaceSoft =>
      LegalChromeThemeController.modoOscuro.value ? const Color(0xFF132237) : const Color(0xFFEEF2F7);

  Color get _primaryText =>
      LegalChromeThemeController.modoOscuro.value ? Colors.white : const Color(0xFF15243A);

  Color get _secondaryText =>
      LegalChromeThemeController.modoOscuro.value ? const Color(0xFFAAB5C4) : const Color(0xFF68768A);

  Color get _lineColor => LegalChromeThemeController.modoOscuro.value
      ? Colors.white.withValues(alpha: 0.075)
      : const Color(0xFFDDE3EB);


  Color get _goldVisual =>
      LegalChromeThemeController.modoOscuro.value ? const Color(0xFFD8B15C) : const Color(0xFFC39538);

  Widget _buildTopHeader(bool compact) {
    return Padding(
      padding: EdgeInsets.fromLTRB(2, compact ? 8 : 12, 2, 0),
      child: Row(
        children: [
          Container(
            width: compact ? 42 : 46,
            height: compact ? 42 : 46,
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: _surface,
              shape: BoxShape.circle,
              border: Border.all(color: _lineColor),
            ),
            child: ClipOval(
              child: Image.asset(
                'assets/iconos/logo.png',
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Icon(
                  Icons.person_outline_rounded,
                  color: _primaryText,
                  size: 24,
                ),
              ),
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Legal Chrome',
                  style: TextStyle(
                    color: _primaryText,
                    fontSize: compact ? 18 : 20,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.35,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${_saludo()} ${_primerNombre()}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: _secondaryText,
                    fontSize: compact ? 12 : 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          _HeaderIconButton(
            icon: LegalChromeThemeController.modoOscuro.value
                ? Icons.light_mode_outlined
                : Icons.dark_mode_outlined,
            tooltip: LegalChromeThemeController.modoOscuro.value ? 'Modo claro' : 'Modo oscuro',
            foreground: _primaryText,
            background: _surface,
            border: _lineColor,
            onTap: _cambiarTema,
          ),
          const SizedBox(width: 8),
          Container(
            width: compact ? 40 : 44,
            height: compact ? 40 : 44,
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: _surface,
              shape: BoxShape.circle,
              border: Border.all(color: _goldVisual.withValues(alpha: 0.55)),
            ),
            child: ClipOval(
              child: Image.asset(
                'assets/iconos/logo.png',
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Icon(
                  Icons.person_rounded,
                  color: _secondaryText,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeroCard(bool compact) {
    final heroHeight = compact ? 300.0 : 318.0;

    return Container(
      height: heroHeight,
      margin: const EdgeInsets.only(top: 18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF163451), Color(0xFF0A1B2D)],
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: LegalChromeThemeController.modoOscuro.value ? 0.24 : 0.12),
            blurRadius: 28,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Positioned.fill(
            child: Opacity(
              opacity: LegalChromeThemeController.modoOscuro.value ? 0.22 : 0.16,
              child: Image.asset(
                'assets/iconos/mazo-libro.png',
                fit: BoxFit.cover,
                alignment: Alignment.centerRight,
                errorBuilder: (_, __, ___) => const SizedBox.shrink(),
              ),
            ),
          ),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    const Color(0xFF102A46).withValues(alpha: 0.96),
                    const Color(0xFF102A46).withValues(alpha: 0.72),
                    const Color(0xFF0A1B2D).withValues(alpha: 0.42),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(
              compact ? 18 : 24,
              compact ? 20 : 24,
              compact ? 18 : 24,
              20,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Encuentra la ayuda\nque necesitas.',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: compact ? 25 : 30,
                              fontWeight: FontWeight.w900,
                              height: 1.08,
                              letterSpacing: -0.65,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            'Profesionales verificados para\nacompañarte cuando lo necesites.',
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.72),
                              fontSize: compact ? 12.5 : 14,
                              height: 1.3,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    _buildSosButton(compact),
                  ],
                ),
                const Spacer(),
                _buildBuscadorHero(compact),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSosButton(bool compact) {
    final size = compact ? 86.0 : 96.0;

    return Semantics(
      button: true,
      label: 'SOS, asistencia de emergencia',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => _irAServicio('Asistencia vial'),
          borderRadius: BorderRadius.circular(22),
          child: Ink(
            width: size,
            height: size,
            decoration: BoxDecoration(
              color: _red,
              borderRadius: BorderRadius.circular(22),
              boxShadow: [
                BoxShadow(
                  color: _red.withValues(alpha: 0.28),
                  blurRadius: 20,
                  offset: const Offset(0, 9),
                ),
              ],
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.emergency_rounded,
                  color: Colors.white,
                  size: 28,
                ),
                const SizedBox(height: 5),
                const Text(
                  'SOS',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 21,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 2,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Asistencia',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.82),
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBuscadorHero(bool compact) {
    final fieldColor = Colors.white.withValues(alpha: 0.10);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          height: compact ? 52 : 56,
          decoration: BoxDecoration(
            color: fieldColor,
            borderRadius: BorderRadius.circular(17),
            border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
          ),
          child: TextField(
            controller: _busquedaController,
            textInputAction: TextInputAction.search,
            onSubmitted: (_) => _buscar(),
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w600,
            ),
            decoration: InputDecoration(
              hintText: '¿Qué servicio estás buscando?',
              hintStyle: TextStyle(
                color: Colors.white.withValues(alpha: 0.58),
                fontWeight: FontWeight.w500,
              ),
              prefixIcon: const Icon(
                Icons.search_rounded,
                color: Colors.white,
                size: 23,
              ),
              suffixIcon: IconButton(
                tooltip: 'Buscar',
                onPressed: _buscar,
                icon: const Icon(
                  Icons.arrow_forward_rounded,
                  color: Colors.white,
                ),
              ),
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(vertical: 16),
            ),
          ),
        ),
        if (_cargandoEspecialidades)
          Padding(
            padding: const EdgeInsets.only(top: 7),
            child: Row(
              children: [
                const SizedBox(
                  width: 12,
                  height: 12,
                  child: CircularProgressIndicator(
                    strokeWidth: 1.8,
                    color: _gold,
                  ),
                ),
                const SizedBox(width: 7),
                Text(
                  'Cargando especialidades...',
                  style: TextStyle(
                    fontSize: 11.5,
                    color: Colors.white.withValues(alpha: 0.68),
                  ),
                ),
              ],
            ),
          ),
        if (_sugerenciasBusqueda.isNotEmpty &&
            _busquedaController.text.trim().isNotEmpty)
          Container(
            margin: const EdgeInsets.only(top: 7),
            decoration: BoxDecoration(
              color: const Color(0xFF10243A),
              borderRadius: BorderRadius.circular(15),
              border: Border.all(color: Colors.white.withValues(alpha: 0.10)),
            ),
            child: Column(
              children: _sugerenciasBusqueda.map((sugerencia) {
                final tipo = sugerencia['tipo']?.toLowerCase().trim() ?? '';
                final valor = sugerencia['valor'] ?? '';
                final icono = sugerencia['icono'] ?? '';

                return ListTile(
                  dense: true,
                  leading: Icon(
                    _iconoSugerencia(icono),
                    color: _gold,
                    size: 19,
                  ),
                  title: Text(
                    valor,
                    style: const TextStyle(
                      fontSize: 13,
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  subtitle: Text(
                    tipo == 'servicio' ? 'Servicio' : 'Especialidad',
                    style: TextStyle(
                      fontSize: 10.5,
                      color: Colors.white.withValues(alpha: 0.52),
                    ),
                  ),
                  onTap: () => _seleccionarSugerencia(sugerencia),
                );
              }).toList(),
            ),
          ),
      ],
    );
  }

  Widget _buildServiciosPrincipales(bool compact) {
    final servicios = [
      'Abogados',
      'Ajustadores',
      'Peritos en criminalistica',
      'Psicologos',
      'Agentes inmobiliarios',
      'Asistencia vial',
      'Contadores',
      'Agentes crediticios',
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionHeader(
          title: 'Servicios',
          action: 'Ver todos',
          onTap: widget.onAbrirServicios,
          textColor: _primaryText,
          actionColor: _goldVisual,
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: compact ? 104 : 112,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            itemCount: servicios.length,
            separatorBuilder: (_, __) => const SizedBox(width: 10),
            itemBuilder: (context, index) {
              final servicio = servicios[index];
              return _ServicioCard(
                title: _nombreCortoServicio(servicio),
                icon: _iconoServicio(servicio),
                foreground: _primaryText,
                iconColor: _goldVisual,
                background: _surface,
                border: _lineColor,
                onTap: () => _irAServicio(servicio),
              );
            },
          ),
        ),
      ],
    );
  }

  String _nombreCortoServicio(String servicio) {
    switch (_normalizarServicio(servicio)) {
      case 'peritos en criminalistica':
        return 'Peritos';
      case 'agentes inmobiliarios':
        return 'Inmobiliario';
      case 'agentes crediticios':
        return 'Crédito';
      case 'asistencia vial':
        return 'Asistencia vial';
      default:
        return servicio;
    }
  }

  Widget _buildServiciosEnCurso(bool compact) {
    final casosVisibles = _casos.take(2).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionHeader(
          title: 'Mis casos',
          action: 'Ver todos',
          onTap: _cargarMisCasos,
          textColor: _primaryText,
          actionColor: _goldVisual,
        ),
        const SizedBox(height: 12),
        Container(
          decoration: BoxDecoration(
            color: _surface,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: _lineColor),
          ),
          child: _cargandoCasos
              ? Padding(
                  padding: const EdgeInsets.all(26),
                  child: Center(
                    child: CircularProgressIndicator(
                      color: _goldVisual,
                      strokeWidth: 2.4,
                    ),
                  ),
                )
              : _errorCasos.isNotEmpty
                  ? Padding(
                      padding: const EdgeInsets.all(18),
                      child: Text(
                        _errorCasos,
                        style: TextStyle(
                          color: LegalChromeThemeController.modoOscuro.value
                              ? const Color(0xFFFFA4A4)
                              : const Color(0xFFB3261E),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    )
                  : casosVisibles.isEmpty
                      ? Padding(
                          padding: const EdgeInsets.all(20),
                          child: Row(
                            children: [
                              Container(
                                width: 44,
                                height: 44,
                                decoration: BoxDecoration(
                                  color: _surfaceSoft,
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  Icons.folder_open_outlined,
                                  color: _secondaryText,
                                  size: 22,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  'Aún no tienes servicios en curso.',
                                  style: TextStyle(
                                    color: _secondaryText,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        )
                      : Column(
                          children: [
                            for (int i = 0; i < casosVisibles.length; i++)
                              _buildCasoPremium(
                                casosVisibles[i],
                                i,
                                compact,
                                showProgress: i == 0,
                                isLast: i == casosVisibles.length - 1,
                              ),
                          ],
                        ),
        ),
      ],
    );
  }

  Widget _buildCasoPremium(
    Map<String, dynamic> caso,
    int index,
    bool compact, {
    required bool showProgress,
    required bool isLast,
  }) {
    final estado = caso['estado']?.toString() ?? 'pendiente';
    final colorEstado = _colorEstado(estado);
    final tituloRaw = caso['titulo']?.toString().trim() ?? '';
    final titulo = tituloRaw.isEmpty ? 'Caso #${caso['id'] ?? ''}' : tituloRaw;
    final servicio = caso['servicio']?.toString().trim() ?? '';
    final profesional = caso['profesional_nombre']?.toString().trim() ?? '';
    final fechaRaw =
        caso['fecha']?.toString() ?? caso['fecha_creacion']?.toString() ?? '';
    final fecha = _fechaCorta(fechaRaw.trim());
    final seleccionado = _casosSeleccionados.contains(index);

    return Dismissible(
      key: ValueKey(caso['id'] ?? index),
      background: Container(
        alignment: Alignment.centerLeft,
        padding: const EdgeInsets.only(left: 24),
        color: const Color(0xFF2E6F95),
        child: const Icon(Icons.archive_outlined, color: Colors.white),
      ),
      secondaryBackground: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 24),
        color: _red,
        child: const Icon(Icons.delete_outline_rounded, color: Colors.white),
      ),
      confirmDismiss: (direction) async {
        final realIndex = _casos.indexOf(caso);
        if (direction == DismissDirection.startToEnd) {
          await _archivarCaso(realIndex);
        } else if (direction == DismissDirection.endToStart) {
          await _eliminarCaso(realIndex);
        }
        return false;
      },
      child: InkWell(
        onTap: () {
          if (_modoSeleccionCasos) {
            _toggleSeleccionCaso(_casos.indexOf(caso));
          }
        },
        onLongPress: () {
          final realIndex = _casos.indexOf(caso);
          setState(() {
            _modoSeleccionCasos = true;
            _casosSeleccionados.add(realIndex);
          });
        },
        borderRadius: BorderRadius.circular(22),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: EdgeInsets.fromLTRB(16, 15, 14, isLast ? 15 : 13),
          decoration: BoxDecoration(
            color: seleccionado
                ? (LegalChromeThemeController.modoOscuro.value
                    ? Colors.white.withValues(alpha: 0.06)
                    : const Color(0xFFEAF1F9))
                : Colors.transparent,
            border: isLast
                ? null
                : Border(bottom: BorderSide(color: _lineColor)),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  if (_modoSeleccionCasos)
                    Checkbox(
                      value: seleccionado,
                      onChanged: (_) =>
                          _toggleSeleccionCaso(_casos.indexOf(caso)),
                      activeColor: _goldVisual,
                    ),
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: colorEstado.withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: colorEstado.withValues(alpha: 0.20),
                      ),
                    ),
                    child: Icon(
                      _iconoServicio(servicio),
                      color: colorEstado,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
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
                            fontSize: compact ? 13.5 : 14.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          profesional.isNotEmpty
                              ? profesional
                              : servicio.isNotEmpty
                                  ? servicio
                                  : 'Consulta inicial',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: _secondaryText,
                            fontSize: compact ? 11.5 : 12.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        estado,
                        style: TextStyle(
                          color: colorEstado,
                          fontSize: compact ? 10.5 : 11.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        fecha.isNotEmpty
                            ? fecha
                            : '#${caso['id'] ?? ''}',
                        style: TextStyle(
                          color: _secondaryText,
                          fontSize: compact ? 9.5 : 10.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(width: 3),
                  Icon(
                    Icons.chevron_right_rounded,
                    color: _secondaryText,
                    size: 21,
                  ),
                ],
              ),
              if (showProgress) ...[
                const SizedBox(height: 16),
                _buildProgressLine(colorEstado),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildProgressLine(Color activeColor) {
    return Row(
      children: [
        _StepDot(
          label: 'Solicitado',
          active: true,
          color: activeColor,
          activeTextColor: _primaryText,
          inactiveTextColor: _secondaryText,
          inactiveDotColor: _surfaceSoft,
        ),
        Expanded(
          child: _StepLine(
            active: true,
            color: activeColor,
            inactiveColor: _lineColor,
          ),
        ),
        _StepDot(
          label: 'Aceptado',
          active: true,
          color: activeColor,
          activeTextColor: _primaryText,
          inactiveTextColor: _secondaryText,
          inactiveDotColor: _surfaceSoft,
        ),
        Expanded(
          child: _StepLine(
            active: true,
            color: activeColor,
            inactiveColor: _lineColor,
          ),
        ),
        _StepDot(
          label: 'En camino',
          active: true,
          color: activeColor,
          activeTextColor: _primaryText,
          inactiveTextColor: _secondaryText,
          inactiveDotColor: _surfaceSoft,
        ),
        Expanded(
          child: _StepLine(
            active: false,
            color: activeColor,
            inactiveColor: _lineColor,
          ),
        ),
        _StepDot(
          label: 'Finalizado',
          active: false,
          color: activeColor,
          activeTextColor: _primaryText,
          inactiveTextColor: _secondaryText,
          inactiveDotColor: _surfaceSoft,
        ),
      ],
    );
  }

  Widget _buildAccesosRapidos(bool compact) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionHeader(
          title: 'Gestión de casos',
          action: '',
          onTap: () {},
          textColor: _primaryText,
          actionColor: _goldVisual,
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _CompactAction(
                icon: Icons.archive_outlined,
                label: 'Archivados',
                color: _primaryText,
                iconColor: _goldVisual,
                background: _surface,
                border: _lineColor,
                onTap: () async {
                  await Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const CasosArchivadosScreen(),
                    ),
                  );

                  if (!mounted) return;
                  await _cargarTodoInicio();
                },
              ),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: _CompactAction(
                icon: Icons.history_outlined,
                label: 'Historial',
                color: _primaryText,
                iconColor: _goldVisual,
                background: _surface,
                border: _lineColor,
                onTap: _cargarHistorialCliente,
              ),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: _CompactAction(
                icon: _modoSeleccionCasos
                    ? Icons.close_rounded
                    : Icons.checklist_rounded,
                label: _modoSeleccionCasos ? 'Cancelar' : 'Seleccionar',
                color: _primaryText,
                iconColor: _goldVisual,
                background: _surface,
                border: _lineColor,
                onTap: () {
                  if (_casos.isEmpty) return;
                  setState(() {
                    _modoSeleccionCasos = !_modoSeleccionCasos;
                    _casosSeleccionados.clear();
                  });
                },
              ),
            ),
          ],
        ),
        if (_modoSeleccionCasos && _casosSeleccionados.isNotEmpty) ...[
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _archivarSeleccionados,
                  icon: const Icon(Icons.archive_outlined, size: 18),
                  label: const Text('Archivar'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _goldVisual,
                    foregroundColor: const Color(0xFF172033),
                    elevation: 0,
                    minimumSize: const Size(double.infinity, 46),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _eliminarSeleccionados,
                  icon: const Icon(Icons.delete_outline_rounded, size: 18),
                  label: const Text('Eliminar'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _red,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    minimumSize: const Size(double.infinity, 46),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _buildHistorialPrincipal(bool compact) {
    final historialVisible = _historialCasos.take(3).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionHeader(
          title: 'Actividad reciente',
          action: 'Actualizar',
          onTap: _cargarHistorialCliente,
          textColor: _primaryText,
          actionColor: _goldVisual,
        ),
        const SizedBox(height: 10),
        Container(
          decoration: BoxDecoration(
            color: _surface,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: _lineColor),
          ),
          child: Column(
            children: [
              if (_cargandoHistorial)
                Padding(
                  padding: const EdgeInsets.all(24),
                  child: Center(
                    child: CircularProgressIndicator(
                      color: _goldVisual,
                      strokeWidth: 2.2,
                    ),
                  ),
                )
              else if (_errorHistorial.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.all(18),
                  child: Text(
                    _errorHistorial,
                    style: TextStyle(
                      color: LegalChromeThemeController.modoOscuro.value
                          ? const Color(0xFFFFA4A4)
                          : const Color(0xFFB3261E),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                )
              else if (historialVisible.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Row(
                    children: [
                      Icon(
                        Icons.history_outlined,
                        color: _secondaryText,
                        size: 27,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Aún no tienes servicios finalizados o cancelados.',
                          style: TextStyle(
                            color: _secondaryText,
                            fontWeight: FontWeight.w600,
                            height: 1.3,
                          ),
                        ),
                      ),
                    ],
                  ),
                )
              else
                Column(
                  children: [
                    for (int i = 0; i < historialVisible.length; i++)
                      _buildHistorialMiniCard(
                        historialVisible[i],
                        compact,
                        isLast: i == historialVisible.length - 1,
                      ),
                  ],
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildHistorialMiniCard(
    Map<String, dynamic> caso,
    bool compact, {
    required bool isLast,
  }) {
    final estado = _estadoTexto(caso);
    final servicio = caso['servicio']?.toString().trim() ?? '';
    final fechaRaw = caso['fecha_finalizacion']?.toString() ??
        caso['fecha_creacion']?.toString() ??
        caso['created_at']?.toString() ??
        caso['fecha']?.toString() ??
        '';
    final fecha = _fechaCorta(fechaRaw);
    final colorEstado = _colorEstado(estado);

    return InkWell(
      onTap: () => _mostrarDetalleHistorial(caso),
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
        decoration: BoxDecoration(
          border: isLast
              ? null
              : Border(bottom: BorderSide(color: _lineColor)),
        ),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: colorEstado.withValues(alpha: 0.11),
                shape: BoxShape.circle,
              ),
              child: Icon(
                _iconoServicio(servicio),
                color: colorEstado,
                size: 21,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _tituloCaso(caso),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: _primaryText,
                      fontSize: compact ? 13.5 : 14.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    servicio.isNotEmpty
                        ? servicio
                        : _profesionalCaso(caso),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: _secondaryText,
                      fontSize: compact ? 11 : 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  estado,
                  style: TextStyle(
                    color: colorEstado,
                    fontSize: compact ? 10.5 : 11,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  fecha.isNotEmpty ? fecha : '#${caso['id'] ?? ''}',
                  style: TextStyle(
                    color: _secondaryText,
                    fontSize: compact ? 9.5 : 10,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(width: 3),
            Icon(
              Icons.chevron_right_rounded,
              color: _secondaryText,
              size: 20,
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final compact = MediaQuery.of(context).size.width < 380;

    return ValueListenableBuilder<bool>(
      valueListenable: LegalChromeThemeController.modoOscuro,
      builder: (context, _, __) {
        return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      color: _pageBackground,
      child: SafeArea(
        child: RefreshIndicator(
          color: _goldVisual,
          backgroundColor: _surface,
          onRefresh: _cargarTodoInicio,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(
              parent: BouncingScrollPhysics(),
            ),
            padding: EdgeInsets.fromLTRB(
              compact ? 16 : 20,
              0,
              compact ? 16 : 20,
              28,
            ),
            children: [
              _buildTopHeader(compact),
              _buildHeroCard(compact),
              const SizedBox(height: 25),
              _buildServiciosPrincipales(compact),
              const SizedBox(height: 25),
              _buildServiciosEnCurso(compact),
              const SizedBox(height: 22),
              _buildAccesosRapidos(compact),
              const SizedBox(height: 22),
              _buildHistorialPrincipal(compact),
            ],
          ),
        ),
      ),
        );
      },
    );
  }
}

class _HeaderIconButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final Color foreground;
  final Color background;
  final Color border;
  final VoidCallback onTap;

  const _HeaderIconButton({
    required this.icon,
    required this.tooltip,
    required this.foreground,
    required this.background,
    required this.border,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Ink(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: background,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: border),
            ),
            child: Icon(icon, color: foreground, size: 21),
          ),
        ),
      ),
    );
  }
}

class _ServicioCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color foreground;
  final Color iconColor;
  final Color background;
  final Color border;
  final VoidCallback onTap;

  const _ServicioCard({
    required this.title,
    required this.icon,
    required this.foreground,
    required this.iconColor,
    required this.background,
    required this.border,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Ink(
          width: 92,
          decoration: BoxDecoration(
            color: background,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: border),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: iconColor.withValues(alpha: 0.11),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: iconColor, size: 22),
              ),
              const SizedBox(height: 8),
              Text(
                title,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: foreground,
                  fontSize: 11.5,
                  height: 1.08,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CompactAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final Color iconColor;
  final Color background;
  final Color border;
  final VoidCallback onTap;

  const _CompactAction({
    required this.icon,
    required this.label,
    required this.color,
    required this.iconColor,
    required this.background,
    required this.border,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(15),
        child: Ink(
          height: 58,
          decoration: BoxDecoration(
            color: background,
            borderRadius: BorderRadius.circular(15),
            border: Border.all(color: border),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: iconColor, size: 19),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: color,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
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

class _SectionHeader extends StatelessWidget {
  final String title;
  final String action;
  final VoidCallback onTap;
  final Color textColor;
  final Color actionColor;

  const _SectionHeader({
    required this.title,
    required this.action,
    required this.onTap,
    required this.textColor,
    required this.actionColor,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: TextStyle(
              color: textColor,
              fontSize: 18,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.25,
            ),
          ),
        ),
        if (action.isNotEmpty)
          InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(10),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 5),
              child: Text(
                action,
                style: TextStyle(
                  color: actionColor,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _StepDot extends StatelessWidget {
  final String label;
  final bool active;
  final Color color;
  final Color activeTextColor;
  final Color inactiveTextColor;
  final Color inactiveDotColor;

  const _StepDot({
    required this.label,
    required this.active,
    required this.color,
    required this.activeTextColor,
    required this.inactiveTextColor,
    required this.inactiveDotColor,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 54,
      child: Column(
        children: [
          Container(
            width: 18,
            height: 18,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: active ? color : inactiveDotColor,
              border: active
                  ? null
                  : Border.all(
                      color: inactiveTextColor.withValues(alpha: 0.22),
                    ),
            ),
            child: Icon(
              active ? Icons.check_rounded : Icons.circle,
              color: active
                  ? Colors.white
                  : inactiveTextColor.withValues(alpha: 0.42),
              size: active ? 12 : 5,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: active ? activeTextColor : inactiveTextColor,
              fontSize: 9.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _StepLine extends StatelessWidget {
  final bool active;
  final Color color;
  final Color inactiveColor;

  const _StepLine({
    required this.active,
    required this.color,
    required this.inactiveColor,
  });

  @override
  Widget build(BuildContext context) {
    return Transform.translate(
      offset: const Offset(0, -12),
      child: Container(
        height: 2,
        decoration: BoxDecoration(
          color: active ? color : inactiveColor,
          borderRadius: BorderRadius.circular(999),
        ),
      ),
    );
  }
}

