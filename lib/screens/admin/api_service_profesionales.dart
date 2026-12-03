import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

/// Servicio del panel administrador de LegalLink.
///
/// El login principal almacena el token Sanctum en SharedPreferences
/// utilizando exactamente la clave 'token'. Las peticiones de este
/// servicio lo envían en Authorization: Bearer <token>.
class ApiServiceProfesionales {
  static const String baseUrl =
      'https://corporativolegaldigital.com/api/admin';

  static Future<Map<String, String>> _headers() async {
    final prefs = await SharedPreferences.getInstance();
    final token = (prefs.getString('token') ?? '').trim();
    final correo = (prefs.getString('correo') ?? '').trim().toLowerCase();
    final perfil = (prefs.getString('perfil') ?? '').trim().toLowerCase();
    final tipoLogin = (prefs.getString('tipo_login') ?? '').trim().toLowerCase();

    if (token.isEmpty) {
      throw Exception(
        'No se encontró una sesión válida. Inicia sesión nuevamente.',
      );
    }

    // Verificación de interfaz; el servidor valida todos los permisos.
    if (correo != 'admin@colemex.com' ||
        (perfil != 'admin' && perfil != 'administrador') ||
        tipoLogin != 'profesional') {
      throw Exception(
        'La sesión actual no corresponde al administrador de LegalLink.',
      );
    }

    final tokenLimpio = token.replaceFirst(
      RegExp(r'^Bearer\s+', caseSensitive: false),
      '',
    );

    return {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      'Authorization': 'Bearer $tokenLimpio',
    };
  }

  static dynamic _decodeResponse(http.Response response) {
    try {
      return json.decode(utf8.decode(response.bodyBytes));
    } catch (_) {
      throw Exception(
        'Respuesta inválida del servidor (HTTP ${response.statusCode}).',
      );
    }
  }

  static String _extraerMensaje(dynamic data, String fallback) {
    if (data is Map) {
      final mensaje = data['mensaje'] ?? data['message'];
      if (mensaje != null && mensaje.toString().trim().isNotEmpty) {
        return mensaje.toString();
      }
    }
    return fallback;
  }

  static void _validarRespuesta(http.Response response) {
    if (response.statusCode >= 200 && response.statusCode < 300) return;

    if (response.statusCode == 401) {
      throw Exception(
        'Error 401: sesión no autorizada. Inicia sesión nuevamente. '
        'Si continúa, revisa Sanctum en Laravel.',
      );
    }
    if (response.statusCode == 403) {
      throw Exception(
        'Error 403: no tienes permisos de administrador.',
      );
    }

    final data = _decodeResponse(response);
    throw Exception(_extraerMensaje(
      data,
      'Error del servidor: ${response.statusCode}',
    ));
  }

  // ============================================================
  // ESTADÍSTICAS ADMIN
  // ============================================================

  /// GET /api/admin/estadisticas
  static Future<Map<String, dynamic>> obtenerEstadisticasAdmin() async {
    final response = await http.get(
      Uri.parse('$baseUrl/estadisticas'),
      headers: await _headers(),
    );
    _validarRespuesta(response);
    final data = _decodeResponse(response);
    if (data is Map && data['success'] == true) {
      return Map<String, dynamic>.from(data['data'] ?? {});
    }
    throw Exception(_extraerMensaje(data, 'Error al obtener estadísticas'));
  }

  // ============================================================
  // PROFESIONALES ADMIN
  // ============================================================

  /// GET /api/admin/profesionales
  static Future<List<dynamic>> obtenerProfesionales({
    String buscar = '',
    String perfil = '',
    String estado = '',
  }) async {
    final uri = Uri.parse('$baseUrl/profesionales').replace(
      queryParameters: {
        if (buscar.trim().isNotEmpty) 'buscar': buscar.trim(),
        if (perfil.trim().isNotEmpty && perfil != 'Todos') 'perfil': perfil,
        if (estado.trim().isNotEmpty && estado != 'Todos') 'estado': estado,
      },
    );
    final response = await http.get(uri, headers: await _headers());
    _validarRespuesta(response);
    final data = _decodeResponse(response);
    if (data is Map && data['success'] == true) {
      return List<dynamic>.from(data['profesionales'] ?? data['data'] ?? []);
    }
    throw Exception(_extraerMensaje(data, 'Error al obtener profesionales'));
  }

  /// GET /api/admin/profesionales/{id}
  static Future<Map<String, dynamic>> obtenerDetalleProfesional(int id) async {
    final response = await http.get(
      Uri.parse('$baseUrl/profesionales/$id'),
      headers: await _headers(),
    );
    _validarRespuesta(response);
    final data = _decodeResponse(response);
    if (data is Map && data['success'] == true) {
      return Map<String, dynamic>.from(data['profesional'] ?? data['data'] ?? {});
    }
    throw Exception(_extraerMensaje(data, 'Error al obtener detalle'));
  }

  /// POST /api/admin/profesionales
  static Future<String> crearProfesional(
    Map<String, dynamic> profesional,
  ) async {
    final response = await http.post(
      Uri.parse('$baseUrl/profesionales'),
      headers: await _headers(),
      body: json.encode(profesional),
    );
    _validarRespuesta(response);
    final data = _decodeResponse(response);
    if (data is Map && data['success'] == true) {
      return data['mensaje']?.toString() ?? 'Profesional creado correctamente';
    }
    throw Exception(_extraerMensaje(data, 'Error al crear profesional'));
  }

  /// PUT /api/admin/profesionales/{id}
  static Future<String> editarProfesional(
    int id,
    Map<String, dynamic> profesional,
  ) async {
    final response = await http.put(
      Uri.parse('$baseUrl/profesionales/$id'),
      headers: await _headers(),
      body: json.encode(profesional),
    );
    _validarRespuesta(response);
    final data = _decodeResponse(response);
    if (data is Map && data['success'] == true) {
      return data['mensaje']?.toString() ?? 'Profesional actualizado correctamente';
    }
    throw Exception(_extraerMensaje(data, 'Error al editar profesional'));
  }

  /// DELETE /api/admin/profesionales/{id}
  /// Laravel aplica eliminación lógica al profesional, sin borrar casos ni citas.
  static Future<String> eliminarProfesional(int id) async {
    final response = await http.delete(
      Uri.parse('$baseUrl/profesionales/$id'),
      headers: await _headers(),
    );
    _validarRespuesta(response);
    final data = _decodeResponse(response);
    if (data is Map && data['success'] == true) {
      return data['mensaje']?.toString() ?? 'Profesional eliminado correctamente';
    }
    throw Exception(_extraerMensaje(data, 'Error al eliminar profesional'));
  }

  /// GET /api/admin/especialidades
  static Future<List<dynamic>> obtenerEspecialidades() async {
    final response = await http.get(
      Uri.parse('$baseUrl/especialidades'),
      headers: await _headers(),
    );
    _validarRespuesta(response);
    final data = _decodeResponse(response);
    if (data is Map && data['success'] == true) {
      return List<dynamic>.from(data['especialidades'] ?? data['data'] ?? []);
    }
    throw Exception(_extraerMensaje(data, 'Error al obtener especialidades'));
  }

  // ============================================================
  // NOTIFICACIONES ADMIN PUSH
  // ============================================================

  /// GET /api/admin/notificaciones
  static Future<List<dynamic>> obtenerNotificacionesAdmin({
    String buscar = '',
    String destinatario = '',
  }) async {
    final uri = Uri.parse('$baseUrl/notificaciones').replace(
      queryParameters: {
        if (buscar.trim().isNotEmpty) 'buscar': buscar.trim(),
        if (destinatario.trim().isNotEmpty && destinatario != 'Todos')
          'destinatario': destinatario,
      },
    );
    final response = await http.get(uri, headers: await _headers());
    _validarRespuesta(response);
    final data = _decodeResponse(response);
    if (data is Map && data['success'] == true) {
      return List<dynamic>.from(data['data'] ?? []);
    }
    throw Exception(_extraerMensaje(data, 'Error al obtener notificaciones'));
  }

  /// POST /api/admin/notificaciones/enviar
  static Future<Map<String, dynamic>> enviarNotificacionAdmin({
    required String titulo,
    required String mensaje,
    required String destinatario,
    String? perfil,
  }) async {
    final body = {
      'titulo': titulo,
      'mensaje': mensaje,
      'destinatario': destinatario,
      if (perfil != null && perfil.trim().isNotEmpty && perfil != 'Todos')
        'perfil': perfil.trim(),
    };

    final response = await http.post(
      Uri.parse('$baseUrl/notificaciones/enviar'),
      headers: await _headers(),
      body: json.encode(body),
    );

    // Incluso para el 422 especial deben ser válidas la sesión y autorización.
    if (response.statusCode == 401 || response.statusCode == 403) {
      _validarRespuesta(response);
    }

    final data = _decodeResponse(response);

    // El servidor puede responder 422 cuando no hay tokens FCM,
    // aunque haya guardado el historial.
    if (response.statusCode == 200 || response.statusCode == 422) {
      return Map<String, dynamic>.from(data);
    }

    throw Exception(_extraerMensaje(
      data,
      'Error al enviar notificación: ${response.statusCode}',
    ));
  }
}
