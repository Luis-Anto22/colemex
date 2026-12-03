import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:image_picker/image_picker.dart';

/// Registro de PROFESIONALES para LegalLink / AppBogator.
///
/// API existente: POST /api/registro/profesional
/// Formato: multipart/form-data con foto opcional para la API,
/// pero requerida en esta interfaz para completar el perfil.
///
/// El alta NO equivale a verificacion. Solo el administrador puede
/// aprobar una cuenta y habilitar el acceso al panel profesional.
class RegistroSocioScreen extends StatefulWidget {
  const RegistroSocioScreen({super.key});

  @override
  State<RegistroSocioScreen> createState() => _RegistroSocioScreenState();
}

class _RegistroSocioScreenState extends State<RegistroSocioScreen> {
  static const _apiRegistro =
      'https://corporativolegaldigital.com/api/registro/profesional';
  static const _dorado = Color(0xFFD4AF37);
  static const _fondo = Color(0xFF07111F);
  static const _limiteFotoBytes = 4 * 1024 * 1024; // Laravel: max:4096 KB

  final _formKey = GlobalKey<FormState>();
  final _picker = ImagePicker();

  final nombreController = TextEditingController();
  final correoController = TextEditingController();
  final telefonoController = TextEditingController();
  final ciudadController = TextEditingController();
  final contrasenaController = TextEditingController();
  final confirmarController = TextEditingController();

  static const List<String> _perfiles = [
    'Abogados',
    'Ajustadores',
    'Peritos en criminalística',
    'Valuadores',
    'Investigadores',
    'Psicólogos',
    'Agentes inmobiliarios',
    'Contadores',
    'Agentes crediticios',
  ];

  static const List<String> _especialidades = [
    'Civil',
    'Penal',
    'Familiar',
    'Laboral',
    'Mercantil',
    'Administrativo',
  ];

  String? _perfilSeleccionado;
  String? _especialidad;
  Uint8List? _fotoBytes;
  String? _fotoNombre;
  MediaType? _fotoTipo;

  bool _cargando = false;
  bool _seleccionandoFoto = false;
  bool _ocultarPassword = true;
  bool _ocultarConfirmacion = true;
  bool _mensajeEsExito = false;
  String? _mensaje;
  Map<String, String> _erroresServidor = {};

  @override
  void dispose() {
    nombreController.dispose();
    correoController.dispose();
    telefonoController.dispose();
    ciudadController.dispose();
    contrasenaController.dispose();
    confirmarController.dispose();
    super.dispose();
  }

  bool get _ocupado => _cargando || _seleccionandoFoto;

  void _mostrarMensaje(String texto, {bool exito = false}) {
    if (!mounted) return;
    setState(() {
      _mensaje = texto;
      _mensajeEsExito = exito;
    });
  }

  void _limpiarError(String campo, String _) {
    if (!mounted) return;
    setState(() {
      _erroresServidor.remove(campo);
      if (campo == 'contrasena') {
        _erroresServidor.remove('confirmar');
      }
      _mensaje = null;
      _mensajeEsExito = false;
    });
  }

  String? _validarCampo(
    String campo,
    String? valor,
    String? Function(String?) regla,
  ) => regla(valor) ?? _erroresServidor[campo];

  String? _validarNombre(String? value) {
    final texto = (value ?? '').trim();
    if (texto.isEmpty) return 'Escribe tu nombre completo.';
    if (texto.length < 3) return 'El nombre debe tener al menos 3 caracteres.';
    if (texto.length > 150) return 'Máximo 150 caracteres.';
    if (!RegExp(r"^[A-Za-zÀ-ÿÑñ][A-Za-zÀ-ÿÑñ .'-]*$").hasMatch(texto)) {
      return 'Usa letras y espacios; no incluyas números.';
    }
    return null;
  }

  String? _validarCorreo(String? value) {
    final texto = (value ?? '').trim();
    if (texto.isEmpty) return 'Escribe tu correo electrónico.';
    if (texto.length > 150) return 'Máximo 150 caracteres.';
    if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$').hasMatch(texto)) {
      return 'Introduce un correo válido, ejemplo: nombre@correo.com.';
    }
    return null;
  }

  String? _validarTelefono(String? value) {
    final texto = (value ?? '').trim();
    if (texto.isEmpty) return 'Escribe tu número de teléfono.';
    if (!RegExp(r'^\d{10}$').hasMatch(texto)) {
      return 'Introduce 10 dígitos, sin espacios ni +52.';
    }
    return null;
  }

  String? _validarCiudad(String? value) {
    final texto = (value ?? '').trim();
    if (texto.isEmpty) return 'Indica tu ciudad.';
    if (texto.length < 2) return 'Escribe el nombre completo de tu ciudad.';
    if (texto.length > 100) return 'Máximo 100 caracteres.';
    return null;
  }

  bool _tieneLetra(String texto) => RegExp(r'[A-Za-zÀ-ÿÑñ]').hasMatch(texto);
  bool _tieneNumero(String texto) => RegExp(r'\d').hasMatch(texto);

  String? _validarPassword(String? value) {
    final pass = value ?? '';
    if (pass.isEmpty) return 'Crea una contraseña.';
    if (pass.length < 8) return 'Usa al menos 8 caracteres.';
    if (utf8.encode(pass).length > 72) {
      return 'Tu contraseña es demasiado larga (máximo 72 bytes).';
    }
    if (!_tieneLetra(pass) || !_tieneNumero(pass)) {
      return 'Incluye al menos una letra y un número.';
    }
    return null;
  }

  String? _validarConfirmacion(String? value) {
    if ((value ?? '').isEmpty) return 'Confirma tu contraseña.';
    if (value != contrasenaController.text) {
      return 'Las contraseñas no coinciden.';
    }
    return null;
  }

  String? _validarPerfil(String? value) {
    if (value == null || !_perfiles.contains(value)) {
      return 'Selecciona el servicio profesional que ofreces.';
    }
    return _erroresServidor['perfil'];
  }

  String? _validarEspecialidad(String? value) {
    if (_perfilSeleccionado == 'Abogados' &&
        (value == null || !_especialidades.contains(value))) {
      return 'Selecciona tu especialidad jurídica.';
    }
    return _erroresServidor['especialidad'];
  }

  /// Identifica el formato por la firma del archivo, no solo por el nombre.
  /// Solo se permiten JPEG, PNG y WebP, tal como valida Laravel.
  ({String extension, MediaType tipo})? _tipoImagen(Uint8List bytes) {
    if (bytes.length >= 3 &&
        bytes[0] == 0xFF &&
        bytes[1] == 0xD8 &&
        bytes[2] == 0xFF) {
      return (extension: 'jpg', tipo: MediaType('image', 'jpeg'));
    }
    if (bytes.length >= 8 &&
        bytes[0] == 0x89 &&
        bytes[1] == 0x50 &&
        bytes[2] == 0x4E &&
        bytes[3] == 0x47 &&
        bytes[4] == 0x0D &&
        bytes[5] == 0x0A &&
        bytes[6] == 0x1A &&
        bytes[7] == 0x0A) {
      return (extension: 'png', tipo: MediaType('image', 'png'));
    }
    if (bytes.length >= 12 &&
        bytes[0] == 0x52 &&
        bytes[1] == 0x49 &&
        bytes[2] == 0x46 &&
        bytes[3] == 0x46 &&
        bytes[8] == 0x57 &&
        bytes[9] == 0x45 &&
        bytes[10] == 0x42 &&
        bytes[11] == 0x50) {
      return (extension: 'webp', tipo: MediaType('image', 'webp'));
    }
    return null;
  }

  Future<void> _elegirFoto(ImageSource source) async {
    if (_ocupado) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _seleccionandoFoto = true;
      _mensaje = null;
      _erroresServidor.remove('foto');
    });

    try {
      // image_picker maneja el diálogo de permisos del sistema operativo.
      // No pedimos permisos extra a través de permission_handler.
      final imagen = await _picker.pickImage(
        source: source,
        maxWidth: 1280,
        maxHeight: 1280,
        imageQuality: 78,
      );
      if (imagen == null) return;
      final bytes = await imagen.readAsBytes();
      if (!mounted) return;

      if (bytes.isEmpty) {
        _mostrarMensaje('No pudimos leer la imagen. Selecciona otra.');
        return;
      }
      if (bytes.length > _limiteFotoBytes) {
        _mostrarMensaje(
          'La fotografía supera los 4 MB permitidos. Elige una más ligera.',
        );
        return;
      }
      final formato = _tipoImagen(bytes);
      if (formato == null) {
        _mostrarMensaje(
          'Formato no permitido. Usa una fotografía JPG, PNG o WebP. '
          'Si está en HEIC, conviértela a JPG.',
        );
        return;
      }
      setState(() {
        _fotoBytes = bytes;
        _fotoNombre = 'rostro_profesional.${formato.extension}';
        _fotoTipo = formato.tipo;
        _mensaje = 'Foto lista: ${(_fotoBytes!.length / 1024).round()} KB.';
        _mensajeEsExito = true;
      });
    } on PlatformException {
      if (!mounted) return;
      _mostrarMensaje(
        'No fue posible abrir la cámara o galería. Revisa sus permisos '
        'en los ajustes del teléfono e inténtalo nuevamente.',
      );
    } catch (_) {
      if (!mounted) return;
      _mostrarMensaje('No pudimos seleccionar la foto. Inténtalo de nuevo.');
    } finally {
      if (mounted) setState(() => _seleccionandoFoto = false);
    }
  }

  Map<String, dynamic>? _leerJson(String body) {
    if (body.trim().isEmpty) return null;
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map<String, dynamic>) return decoded;
      if (decoded is Map) return Map<String, dynamic>.from(decoded);
    } catch (_) {
      // El servidor puede devolver HTML o una respuesta no JSON.
    }
    return null;
  }

  String? _textoSeguro(dynamic value) {
    if (value is! String) return null;
    final texto = value.trim();
    if (texto.isEmpty || texto.length > 250) return null;
    final min = texto.toLowerCase();
    if (min.contains('sqlstate') ||
        min.contains('exception') ||
        min.contains('stack trace') ||
        min.contains('vendor/') ||
        min.contains('/var/www/') ||
        min.contains('<html') ||
        min.contains('<!doctype') ||
        min.contains('syntax error')) {
      return null;
    }
    return texto;
  }

  String _nombreCampo(String campo) => switch (campo) {
        'nombre' => 'nombre completo',
        'correo' => 'correo electrónico',
        'telefono' => 'teléfono',
        'ciudad' => 'ciudad',
        'perfil' => 'perfil profesional',
        'especialidad' => 'especialidad',
        'contrasena' => 'contraseña',
        'foto' => 'fotografía',
        _ => 'dato',
      };

  String _normalizarError(String campo, String raw) {
    final lower = raw.toLowerCase();
    if (campo == 'correo' &&
        (lower.contains('unique') ||
            lower.contains('taken') ||
            lower.contains('registrad') ||
            lower.contains('existe') ||
            lower.contains('duplicat'))) {
      return 'Este correo ya está registrado. Inicia sesión o usa otro correo.';
    }
    if (lower.contains('required') || lower.contains('obligator')) {
      return 'El campo ${_nombreCampo(campo)} es obligatorio.';
    }
    if (lower.contains('valid email') ||
        (campo == 'correo' && lower.contains('valid'))) {
      return 'El correo no tiene un formato válido.';
    }
    if (campo == 'foto' &&
        (lower.contains('mimes') ||
            lower.contains('image') ||
            lower.contains('format'))) {
      return 'La foto debe ser JPG, PNG o WebP.';
    }
    if (campo == 'foto' &&
        (lower.contains('4096') || lower.contains('max'))) {
      return 'La fotografía no puede superar 4 MB.';
    }
    if (campo == 'contrasena' && lower.contains('min')) {
      return 'La contraseña no cumple la longitud mínima del servidor.';
    }
    return raw;
  }

  Map<String, String> _erroresDeLaravel(Map<String, dynamic>? data) {
    final resultado = <String, String>{};
    final errors = data?['errors'] ?? data?['errores'];
    if (errors is! Map) return resultado;
    for (final entry in errors.entries) {
      final campo = entry.key.toString();
      if (!const {
        'nombre',
        'correo',
        'telefono',
        'ciudad',
        'perfil',
        'especialidad',
        'contrasena',
        'foto',
      }.contains(campo)) {
        continue;
      }
      final valor = entry.value;
      final mensaje = valor is List && valor.isNotEmpty
          ? _textoSeguro(valor.first)
          : _textoSeguro(valor);
      if (mensaje != null) {
        resultado[campo] = _normalizarError(campo, mensaje);
      }
    }
    return resultado;
  }

  String _razonHttp(int code, Map<String, dynamic>? data) {
    final serverText = _textoSeguro(data?['mensaje']) ??
        _textoSeguro(data?['message']);
    switch (code) {
      case 400:
        return serverText ?? 'La solicitud contiene información no válida.';
      case 401:
      case 403:
        return 'El servidor no autorizó el registro. Verifica los datos '
            'o comunícate con soporte.';
      case 404:
        return 'No se encontró la ruta de registro. Revisa la API en Laravel.';
      case 409:
        return 'Ya existe una cuenta con esos datos. Intenta iniciar sesión.';
      case 413:
        return 'La imagen es demasiado grande para el servidor. '
            'Elige una de menos de 4 MB.';
      case 422:
        if (_erroresServidor.isNotEmpty) {
          if (_erroresServidor.length == 1) {
            return _erroresServidor.values.first;
          }
          return 'El servidor encontró errores en '
              '${_erroresServidor.length} campos. Revísalos abajo.';
        }
        return serverText ?? 'Algunos datos no cumplen los requisitos.';
      case 429:
        return 'Demasiados intentos de registro. Espera unos minutos '
            'antes de volver a intentarlo.';
      case 500:
      case 502:
      case 503:
      case 504:
        return 'El servidor tiene un problema temporal. No pudimos '
            'confirmar el registro. Inténtalo más tarde.';
      default:
        if (code >= 500) {
          return 'No se pudo confirmar el registro por un problema del servidor.';
        }
        return serverText ?? 'No se pudo completar el registro (HTTP $code).';
    }
  }

  Future<void> _registrar() async {
    if (_ocupado) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _erroresServidor = {};
      _mensaje = null;
      _mensajeEsExito = false;
    });

    if (!(_formKey.currentState?.validate() ?? false)) {
      _mostrarMensaje('Revisa los campos marcados para continuar.');
      return;
    }
    if (_fotoBytes == null || _fotoTipo == null || _fotoNombre == null) {
      _mostrarMensaje('Agrega una fotografía de rostro antes de registrarte.');
      return;
    }

    setState(() => _cargando = true);
    final client = http.Client();
    try {
      final request = http.MultipartRequest('POST', Uri.parse(_apiRegistro));
      request.headers['Accept'] = 'application/json';
      request.fields.addAll({
        'nombre': nombreController.text.trim(),
        'correo': correoController.text.trim().toLowerCase(),
        'telefono': telefonoController.text.trim(),
        'ciudad': ciudadController.text.trim(),
        'perfil': _perfilSeleccionado!,
        'especialidad': _perfilSeleccionado == 'Abogados'
            ? (_especialidad ?? '')
            : '',
        // IMPORTANTE: no hacer trim() a las contraseñas.
        'contrasena': contrasenaController.text,
      });
      request.files.add(
        http.MultipartFile.fromBytes(
          'foto',
          _fotoBytes!,
          filename: _fotoNombre!,
          contentType: _fotoTipo,
        ),
      );

      final streamed = await client
          .send(request)
          .timeout(const Duration(seconds: 35));
      final respuesta = await http.Response.fromStream(streamed)
          .timeout(const Duration(seconds: 20));
      if (!mounted) return;

      final data = _leerJson(respuesta.body);
      final codigo = respuesta.statusCode;
      final profesionalRegistrado = data?['profesional'];
      final serverSuccess = data?['success'] == true ||
          data?['ok'] == true ||
          (profesionalRegistrado is Map &&
              profesionalRegistrado['id'] != null);
      final serverFailure = data?['success'] == false || data?['ok'] == false;

      if ((codigo == 200 || codigo == 201) &&
          data != null && serverSuccess && !serverFailure) {
        setState(() {
          _mensajeEsExito = true;
          _mensaje = 'Cuenta creada. Tu perfil quedó pendiente de '
              'verificación por el administrador.';
        });
        await _dialogoRegistroExitoso();
        return;
      }

      if (codigo == 200 || codigo == 201) {
        _mostrarMensaje(
          'El servidor respondió, pero no confirmó que la cuenta '
          'se haya creado. Revisa antes de intentarlo de nuevo.',
        );
        return;
      }

      _erroresServidor = _erroresDeLaravel(data);
      _mostrarMensaje(_razonHttp(codigo, data));
      if (_erroresServidor.isNotEmpty) {
        _formKey.currentState?.validate();
      }
    } on TimeoutException {
      if (!mounted) return;
      _mostrarMensaje(
        'La conexión tardó demasiado y no pudimos confirmar el registro. '
        'Antes de repetirlo, consulta si tu cuenta quedó registrada.',
      );
    } on http.ClientException {
      if (!mounted) return;
      _mostrarMensaje(
        'No se pudo comunicar con el servidor. Revisa tu conexión '
        'a Internet e inténtalo nuevamente.',
      );
    } catch (_) {
      if (!mounted) return;
      _mostrarMensaje(
        'Ocurrió un problema al enviar el registro. '
        'Verifica tu conexión e inténtalo de nuevo.',
      );
    } finally {
      client.close();
      if (mounted) setState(() => _cargando = false);
    }
  }

  Future<void> _dialogoRegistroExitoso() async {
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: const Color(0xFF101D2F),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
        ),
        title: const Row(
          children: [
            Icon(Icons.check_circle_rounded, color: Color(0xFF22C55E)),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                'Registro recibido',
                style: TextStyle(color: Colors.white),
              ),
            ),
          ],
        ),
        content: const Text(
          'Tu cuenta profesional se creó correctamente.\n\n'
          'Por seguridad, todavía está pendiente de aprobación por un '
          'administrador. No podrás entrar al panel profesional hasta '
          'que te verifiquen.\n\n'
          'Más adelante podrás completar el proceso de pagos y documentos '
          'cuando se habilite en la aplicación.',
          style: TextStyle(color: Colors.white70, height: 1.45),
        ),
        actions: [
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: _dorado,
              foregroundColor: Colors.black,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Entendido'),
          ),
        ],
      ),
    );
    if (!mounted) return;
    // Volvemos a la pantalla anterior sin asumir una ruta /login.
    Navigator.of(context).pop(true);
  }

  InputDecoration _decoracion(
    String label, {
    required IconData icon,
    Widget? suffix,
    String? helper,
  }) {
    OutlineInputBorder borde(Color color, [double ancho = 1]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: BorderSide(color: color, width: ancho),
        );
    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(color: Colors.white70),
      helperText: helper,
      helperStyle: const TextStyle(color: Colors.white54),
      prefixIcon: Icon(icon, color: Colors.white70),
      suffixIcon: suffix,
      filled: true,
      fillColor: Colors.white.withValues(alpha: .075),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
      enabledBorder: borde(Colors.white.withValues(alpha: .40)),
      focusedBorder: borde(_dorado, 1.6),
      errorBorder: borde(Colors.redAccent),
      focusedErrorBorder: borde(Colors.redAccent, 1.6),
      errorStyle: const TextStyle(
        color: Color(0xFFFF8C8C),
        fontWeight: FontWeight.w600,
      ),
      counterStyle: const TextStyle(color: Colors.white54),
    );
  }

  Widget _campo(
    TextEditingController controller,
    String titulo, {
    required String campo,
    required IconData icon,
    TextInputType keyboard = TextInputType.text,
    String? Function(String?)? valida,
    TextInputAction inputAction = TextInputAction.next,
    List<TextInputFormatter>? formatters,
    int? maxLength,
    Iterable<String>? autofill,
    bool password = false,
    bool confirmar = false,
  }) {
    final oculto = confirmar ? _ocultarConfirmacion : _ocultarPassword;
    return Padding(
      padding: const EdgeInsets.only(bottom: 15),
      child: TextFormField(
        controller: controller,
        enabled: !_cargando,
        keyboardType: keyboard,
        textInputAction: inputAction,
        inputFormatters: formatters,
        maxLength: maxLength,
        autofillHints: autofill,
        autocorrect: false,
        enableSuggestions: !password,
        obscureText: password && oculto,
        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
        onChanged: (value) => _limpiarError(campo, value),
        validator: valida == null
            ? null
            : (value) => _validarCampo(campo, value, valida),
        decoration: _decoracion(
          titulo,
          icon: icon,
          suffix: password
              ? IconButton(
                  tooltip: oculto ? 'Mostrar contraseña' : 'Ocultar contraseña',
                  onPressed: () => setState(() {
                    if (confirmar) {
                      _ocultarConfirmacion = !_ocultarConfirmacion;
                    } else {
                      _ocultarPassword = !_ocultarPassword;
                    }
                  }),
                  icon: Icon(
                    oculto
                        ? Icons.visibility_off_rounded
                        : Icons.visibility_rounded,
                    color: Colors.white70,
                  ),
                )
              : null,
        ),
      ),
    );
  }

  Widget _selectorPerfil() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 15),
      child: DropdownButtonFormField<String>(
        initialValue: _perfilSeleccionado,
        isExpanded: true,
        dropdownColor: const Color(0xFF111D2D),
        iconEnabledColor: _dorado,
        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
        decoration: _decoracion('Perfil profesional', icon: Icons.badge_outlined),
        items: _perfiles
            .map((p) => DropdownMenuItem(value: p, child: Text(p)))
            .toList(),
        onChanged: _cargando
            ? null
            : (value) => setState(() {
                  _perfilSeleccionado = value;
                  _especialidad = null;
                  _erroresServidor.remove('perfil');
                  _erroresServidor.remove('especialidad');
                  _mensaje = null;
                }),
        validator: _validarPerfil,
      ),
    );
  }

  Widget _selectorEspecialidad() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 15),
      child: DropdownButtonFormField<String>(
        key: ValueKey('especialidad_${_perfilSeleccionado ?? ''}'),
        initialValue: _especialidad,
        isExpanded: true,
        dropdownColor: const Color(0xFF111D2D),
        iconEnabledColor: _dorado,
        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
        decoration: _decoracion('Especialidad jurídica', icon: Icons.gavel_rounded),
        items: _especialidades
            .map((e) => DropdownMenuItem(value: e, child: Text(e)))
            .toList(),
        onChanged: _cargando
            ? null
            : (value) => setState(() {
                  _especialidad = value;
                  _erroresServidor.remove('especialidad');
                  _mensaje = null;
                }),
        validator: _validarEspecialidad,
      ),
    );
  }

  Widget _fotoWidget() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      margin: const EdgeInsets.only(bottom: 17),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: .065),
        borderRadius: BorderRadius.circular(19),
        border: Border.all(color: Colors.white.withValues(alpha: .13)),
      ),
      child: Column(
        children: [
          Stack(
            alignment: Alignment.topRight,
            children: [
              Container(
                width: 118,
                height: 118,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.black.withValues(alpha: .22),
                  border: Border.all(
                    color: _dorado.withValues(alpha: .60),
                    width: 1.3,
                  ),
                ),
                child: _fotoBytes == null
                    ? const Icon(
                        Icons.person_add_alt_1_rounded,
                        color: _dorado,
                        size: 46,
                      )
                    : ClipOval(
                        child: Image.memory(
                          _fotoBytes!,
                          fit: BoxFit.cover,
                          width: 118,
                          height: 118,
                        ),
                      ),
              ),
              if (_fotoBytes != null)
                IconButton.filledTonal(
                  tooltip: 'Quitar fotografía',
                  onPressed: _ocupado
                      ? null
                      : () => setState(() {
                            _fotoBytes = null;
                            _fotoNombre = null;
                            _fotoTipo = null;
                            _mensaje = null;
                          }),
                  icon: const Icon(Icons.close_rounded, size: 18),
                ),
            ],
          ),
          const SizedBox(height: 12),
          const Text(
            'Foto de rostro',
            style: TextStyle(
              color: Colors.white,
              fontSize: 15,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            'Obligatoria en este registro. JPG, PNG o WebP; máximo 4 MB.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12.5,
              color: Colors.white.withValues(alpha: .65),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _ocupado ? null : () => _elegirFoto(ImageSource.camera),
                  icon: const Icon(Icons.camera_alt_outlined),
                  label: const Text('Cámara'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: BorderSide(color: _dorado.withValues(alpha: .70)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _ocupado ? null : () => _elegirFoto(ImageSource.gallery),
                  icon: const Icon(Icons.photo_library_outlined),
                  label: const Text('Galería'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: BorderSide(color: _dorado.withValues(alpha: .70)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              ),
            ],
          ),
          if (_seleccionandoFoto) ...[
            const SizedBox(height: 12),
            const LinearProgressIndicator(color: _dorado),
          ],
          if (_erroresServidor['foto'] != null) ...[
            const SizedBox(height: 7),
            Text(
              _erroresServidor['foto']!,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Color(0xFFFF8C8C)),
            ),
          ],
        ],
      ),
    );
  }

  Widget _mensajeWidget() {
    if (_mensaje == null || _mensaje!.isEmpty) return const SizedBox.shrink();
    final color = _mensajeEsExito ? const Color(0xFF22C55E) : Colors.redAccent;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .11),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: .4)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            _mensajeEsExito
                ? Icons.check_circle_outline_rounded
                : Icons.info_outline_rounded,
            color: color,
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              _mensaje!,
              style: TextStyle(color: color, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }

  Widget _cabecera() {
    return Column(
      children: [
        Container(
          width: 112,
          height: 112,
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.black.withValues(alpha: .18),
            border: Border.all(color: _dorado.withValues(alpha: .42)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: .35),
                blurRadius: 24,
                offset: const Offset(0, 12),
              ),
              BoxShadow(
                color: _dorado.withValues(alpha: .18),
                blurRadius: 26,
              ),
            ],
          ),
          child: ClipOval(
            child: Image.asset('assets/iconos/logo.png', fit: BoxFit.contain),
          ),
        ),
        const SizedBox(height: 14),
        const Text(
          'Registro profesional',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Colors.white,
            fontSize: 29,
            fontWeight: FontWeight.w900,
            letterSpacing: .5,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Únete como socio de AppBogator',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Colors.white.withValues(alpha: .68),
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          'Después del registro, un administrador revisará tu cuenta.',
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.white.withValues(alpha: .7)),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final horizontalPadding = width < 370 ? 18.0 : 26.0;

    return Scaffold(
      backgroundColor: _fondo,
      appBar: AppBar(
        title: const Text(
          'Registro de socio',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
        backgroundColor: Colors.black.withValues(alpha: .45),
        elevation: 0,
      ),
      body: Container(
        decoration: const BoxDecoration(
          image: DecorationImage(
            image: AssetImage('assets/iconos/mazo-libro.png'),
            fit: BoxFit.cover,
          ),
        ),
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Colors.black.withValues(alpha: .77),
                _fondo.withValues(alpha: .86),
                Colors.black.withValues(alpha: .82),
              ],
            ),
          ),
          child: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: EdgeInsets.symmetric(
                  horizontal: horizontalPadding,
                  vertical: 24,
                ),
                child: Form(
                  key: _formKey,
                  child: Column(
                    children: [
                      _cabecera(),
                      const SizedBox(height: 24),
                      Container(
                        width: double.infinity,
                        constraints: const BoxConstraints(maxWidth: 430),
                        padding: const EdgeInsets.all(22),
                        decoration: BoxDecoration(
                          color: _fondo.withValues(alpha: .80),
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: .14),
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: .38),
                              blurRadius: 28,
                              offset: const Offset(0, 16),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _selectorPerfil(),
                            if (_perfilSeleccionado == 'Abogados')
                              _selectorEspecialidad(),
                            _fotoWidget(),
                            _campo(
                              nombreController,
                              'Nombre completo',
                              campo: 'nombre',
                              icon: Icons.person_outline_rounded,
                              valida: _validarNombre,
                              autofill: const [AutofillHints.name],
                            ),
                            _campo(
                              correoController,
                              'Correo electrónico',
                              campo: 'correo',
                              icon: Icons.email_outlined,
                              keyboard: TextInputType.emailAddress,
                              valida: _validarCorreo,
                              autofill: const [AutofillHints.email],
                            ),
                            _campo(
                              telefonoController,
                              'Teléfono',
                              campo: 'telefono',
                              icon: Icons.phone_outlined,
                              keyboard: TextInputType.phone,
                              formatters: [FilteringTextInputFormatter.digitsOnly],
                              maxLength: 10,
                              valida: _validarTelefono,
                              autofill: const [AutofillHints.telephoneNumberNational],
                            ),
                            _campo(
                              ciudadController,
                              'Ciudad',
                              campo: 'ciudad',
                              icon: Icons.location_city_outlined,
                              valida: _validarCiudad,
                              autofill: const [AutofillHints.addressCity],
                            ),
                            _campo(
                              contrasenaController,
                              'Contraseña',
                              campo: 'contrasena',
                              icon: Icons.lock_outline_rounded,
                              password: true,
                              valida: _validarPassword,
                              autofill: const [AutofillHints.newPassword],
                            ),
                            _campo(
                              confirmarController,
                              'Confirmar contraseña',
                              campo: 'confirmar',
                              icon: Icons.lock_reset_rounded,
                              password: true,
                              confirmar: true,
                              valida: _validarConfirmacion,
                              autofill: const [AutofillHints.newPassword],
                              inputAction: TextInputAction.done,
                            ),
                            Text(
                              'Usa al menos 8 caracteres, con letras y números.',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.white.withValues(alpha: .64),
                              ),
                            ),
                            const SizedBox(height: 16),
                            _mensajeWidget(),
                            SizedBox(
                              width: double.infinity,
                              height: 52,
                              child: ElevatedButton(
                                onPressed: _ocupado ? null : _registrar,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: _dorado,
                                  foregroundColor: Colors.black,
                                  disabledBackgroundColor:
                                      _dorado.withValues(alpha: .45),
                                  elevation: 0,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(15),
                                  ),
                                ),
                                child: _cargando
                                    ? const SizedBox(
                                        width: 22,
                                        height: 22,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2.4,
                                          color: Colors.black,
                                        ),
                                      )
                                    : const Text(
                                        'REGISTRARME',
                                        style: TextStyle(
                                          fontSize: 15.5,
                                          fontWeight: FontWeight.w900,
                                        ),
                                      ),
                              ),
                            ),
                            const SizedBox(height: 14),
                            TextButton(
                              onPressed: _ocupado
                                  ? null
                                  : () => Navigator.of(context).pop(),
                              child: const Text(
                                '¿Ya tienes cuenta? Inicia sesión',
                                style: TextStyle(
                                  color: Color(0xFF9EC5FF),
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        '© AppBogator',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: .52),
                          fontSize: 11.5,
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
