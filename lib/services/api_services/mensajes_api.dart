import 'api_client.dart';

class MensajesApi {
  final ApiClient _api = ApiClient();

  /// Lista conversaciones tipo WhatsApp.
  ///
  /// Cliente:
  /// getConversaciones(clienteId: 1)
  ///
  /// Profesional:
  /// getConversaciones(profesionalId: 2)
  Future<List<Map<String, dynamic>>> getConversaciones({
    int? clienteId,
    int? profesionalId,
    int limit = 50,
  }) async {
    final params = <String, dynamic>{
      'limit': limit,
    };

    if (clienteId != null && clienteId > 0) {
      params['cliente_id'] = clienteId;
    }

    if (profesionalId != null && profesionalId > 0) {
      params['profesional_id'] = profesionalId;
    }

    final res = await _api.get(
      '/mensajes/conversaciones',
      params: params,
    );

    if (res['success'] == true && res['data'] is List) {
      return List<Map<String, dynamic>>.from(
        (res['data'] as List).map(
          (item) => Map<String, dynamic>.from(item as Map),
        ),
      );
    }

    return [];
  }

  /// Lista mensajes de una conversación.
  Future<Map<String, dynamic>> getMensajes({
    required int conversacionId,
    required String usuarioTipo, // cliente | profesional
    required int usuarioId,
    int limit = 100,
  }) async {
    final res = await _api.get(
      '/mensajes/conversaciones/$conversacionId/mensajes',
      params: {
        'usuario_tipo': usuarioTipo,
        'usuario_id': usuarioId,
        'limit': limit,
      },
    );

    if (res['success'] == true && res['data'] is Map) {
      return Map<String, dynamic>.from(res['data']);
    }

    return {
      'conversacion': null,
      'contacto': null,
      'caso': null,
      'mensajes': <Map<String, dynamic>>[],
    };
  }

  /// Información tipo perfil del chat.
  Future<Map<String, dynamic>> getInfoConversacion({
    required int conversacionId,
    required String usuarioTipo, // cliente | profesional
    required int usuarioId,
  }) async {
    final res = await _api.get(
      '/mensajes/conversaciones/$conversacionId/info',
      params: {
        'usuario_tipo': usuarioTipo,
        'usuario_id': usuarioId,
      },
    );

    if (res['success'] == true && res['data'] is Map) {
      return Map<String, dynamic>.from(res['data']);
    }

    return {};
  }

  /// Envía mensaje de texto.
  Future<Map<String, dynamic>> enviarMensaje({
    required int conversacionId,
    required String emisorTipo, // cliente | profesional
    required int emisorId,
    required String mensaje,
  }) async {
    final res = await _api.post(
      '/mensajes/conversaciones/$conversacionId/mensaje',
      {
        'emisor_tipo': emisorTipo,
        'emisor_id': emisorId,
        'mensaje': mensaje,
      },
    );

    return Map<String, dynamic>.from(res);
  }

  /// Activa o silencia notificaciones del chat.
  Future<Map<String, dynamic>> cambiarNotificaciones({
    required int conversacionId,
    required String usuarioTipo, // cliente | profesional
    required int usuarioId,
    required bool activas,
  }) async {
    final res = await _api.post(
      '/mensajes/conversaciones/$conversacionId/notificaciones',
      {
        'usuario_tipo': usuarioTipo,
        'usuario_id': usuarioId,
        'activas': activas,
      },
    );

    return Map<String, dynamic>.from(res);
  }

  /// Bloquea la conversación.
  Future<Map<String, dynamic>> bloquearConversacion({
    required int conversacionId,
    required String usuarioTipo, // cliente | profesional
    required int usuarioId,
  }) async {
    final res = await _api.post(
      '/mensajes/conversaciones/$conversacionId/bloquear',
      {
        'usuario_tipo': usuarioTipo,
        'usuario_id': usuarioId,
      },
    );

    return Map<String, dynamic>.from(res);
  }

  /// Vacía el chat solo para el usuario actual.
  Future<Map<String, dynamic>> vaciarConversacion({
    required int conversacionId,
    required String usuarioTipo, // cliente | profesional
    required int usuarioId,
  }) async {
    final res = await _api.post(
      '/mensajes/conversaciones/$conversacionId/vaciar',
      {
        'usuario_tipo': usuarioTipo,
        'usuario_id': usuarioId,
      },
    );

    return Map<String, dynamic>.from(res);
  }
}