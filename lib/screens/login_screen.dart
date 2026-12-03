import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'registro_usuario_screen.dart';
import 'registro_socio_screen.dart';

// PUSH NOTIFICATIONS
import 'package:advocatus/services/push/push_notifications_service.dart';

// BIOMETRÍA / CUENTAS GUARDADAS
import 'package:advocatus/services/auth/saved_accounts_service.dart';

// SELECTOR DE PERFILES CON HUELLA
import 'package:advocatus/services/auth/profile_selector_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with SingleTickerProviderStateMixin {
  final correoController = TextEditingController();
  final claveController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  late final AnimationController _introController;
  late final Animation<double> _logoOpacity;
  late final Animation<Offset> _logoSlide;
  late final Animation<double> _formOpacity;
  late final Animation<Offset> _formSlide;

  bool cargando = false;
  bool ocultarPassword = true;
  bool hayCuentasGuardadas = false;
  // Opt-in: no guardar cuentas para huella sin permiso del usuario.
  bool activarBiometria = false;

  String mensajeError = '';
  String tipoLogin = 'cliente'; // cliente | profesional

  static const String baseUrl = 'https://corporativolegaldigital.com/api';

  static const Color _black = Color(0xFF1F1F1F);
  static const Color _gold = Color(0xFFB88924);
  static const Color _goldDark = Color(0xFF7A5415);
  static const Color _cream = Color(0xFFFFFCF6);
  static const Color _softCream = Color(0xFFF8F1E3);
  static const Color _textGray = Color(0xFF626262);

  @override
  void initState() {
    super.initState();

    _introController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 850),
    );

    _logoOpacity = CurvedAnimation(
      parent: _introController,
      curve: const Interval(0.0, 0.55, curve: Curves.easeOut),
    );

    _logoSlide = Tween<Offset>(
      begin: const Offset(0, -0.06),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _introController,
        curve: const Interval(0.0, 0.65, curve: Curves.easeOutCubic),
      ),
    );

    _formOpacity = CurvedAnimation(
      parent: _introController,
      curve: const Interval(0.30, 1.0, curve: Curves.easeOut),
    );

    _formSlide = Tween<Offset>(
      begin: const Offset(0, 0.08),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _introController,
        curve: const Interval(0.30, 1.0, curve: Curves.easeOutCubic),
      ),
    );

    _cargarEstadoHuella();
    _introController.forward();
  }

  Future<void> _cargarEstadoHuella() async {
    try {
      final hayCuentas = await SavedAccountsService.hayCuentasGuardadas();
      if (!mounted) return;
      setState(() => hayCuentasGuardadas = hayCuentas);
    } catch (_) {
      if (!mounted) return;
      setState(() => hayCuentasGuardadas = false);
    }
  }

  Future<void> _iniciarConHuella() async {
    if (cargando) return;
    try {
      final hayCuentas = await SavedAccountsService.hayCuentasGuardadas();
      if (!mounted) return;
      if (!hayCuentas) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Inicia sesión y activa la opción de guardar cuenta para usar huella.'),
          ),
        );
        return;
      }
      await Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const ProfileSelectorScreen()),
      );
      if (mounted) await _cargarEstadoHuella();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No se pudo abrir el acceso biométrico. Intenta con tu contraseña.')),
      );
    }
  }

  String normalizarPerfil(String? perfil) {
    if (perfil == null) return '';

    return perfil
        .toLowerCase()
        .trim()
        .replaceAll('á', 'a')
        .replaceAll('é', 'e')
        .replaceAll('í', 'i')
        .replaceAll('ó', 'o')
        .replaceAll('ú', 'u')
        .replaceAll('ü', 'u')
        .replaceAll('ñ', 'n')
        .replaceAll(' ', '_');
  }

  String _textoNoVacio(dynamic value) {
    final text = value?.toString().trim() ?? '';
    return text;
  }

  String _buscarTokenEnMapa(Map<String, dynamic> map) {
    final posiblesCampos = [
      'token',
      'access_token',
      'accessToken',
      'api_token',
      'apiToken',
      'plainTextToken',
      'plain_text_token',
      'bearer_token',
      'bearerToken',
      'auth_token',
      'authToken',
    ];

    for (final campo in posiblesCampos) {
      final value = _textoNoVacio(map[campo]);
      if (value.isNotEmpty) return value;
    }

    final posiblesObjetos = [
      'data',
      'auth',
      'authorisation',
      'authorization',
      'cliente',
      'usuario',
      'user',
    ];

    for (final objeto in posiblesObjetos) {
      final value = map[objeto];

      if (value is Map) {
        final token = _buscarTokenEnMapa(
          Map<String, dynamic>.from(value),
        );

        if (token.isNotEmpty) return token;
      }
    }

    return '';
  }

  String _extraerToken({
    required Map<String, dynamic> decoded,
    required Map<String, dynamic> usuario,
  }) {
    final tokenDesdeRespuesta = _buscarTokenEnMapa(decoded);
    if (tokenDesdeRespuesta.isNotEmpty) {
      return tokenDesdeRespuesta;
    }

    final tokenDesdeUsuario = _buscarTokenEnMapa(usuario);
    if (tokenDesdeUsuario.isNotEmpty) {
      return tokenDesdeUsuario;
    }

    return '';
  }

  String _mensajeLoginFallido(
    int status,
    Map<String, dynamic>? data, {
    required bool esProfesional,
  }) {
    final respuesta = (data?['mensaje'] ?? data?['message'] ?? '')
        .toString()
        .trim();
    final texto = respuesta.toLowerCase();

    // Nunca mostrar excepciones ni errores internos enviados por un HTTP 500.
    if (status >= 500) {
      return 'El servidor no pudo procesar el inicio de sesión. Intenta más tarde.';
    }
    if (status == 429) {
      return 'Demasiados intentos de acceso. Espera unos minutos y vuelve a intentarlo.';
    }
    if (status == 422) {
      final errores = data?['errors'];
      if (errores is Map) {
        final mensajes = <String>[];
        for (final valor in errores.values) {
          if (valor is List && valor.isNotEmpty) {
            mensajes.add(valor.first.toString());
          } else if (valor is String && valor.isNotEmpty) {
            mensajes.add(valor);
          }
        }
        if (mensajes.isNotEmpty) return mensajes.join('\n');
      }
      return respuesta.isNotEmpty ? respuesta : 'Revisa el correo y la contraseña.';
    }
    if (status == 403 && esProfesional) {
      if (texto.contains('no verificado') || texto.contains('pendient')) {
        return 'Tu cuenta profesional todavía no está aprobada. '
            'Consulta su estado con el administrador; puede estar pendiente o rechazada.';
      }
      if (texto.contains('rechazad')) {
        return 'Tu solicitud de verificación fue rechazada. '
            'Consulta el motivo con el administrador.';
      }
      if (texto.contains('no disponible')) {
        return 'Tu perfil profesional no está disponible para iniciar sesión. '
            'Contacta al administrador.';
      }
      return respuesta.isNotEmpty
          ? respuesta
          : 'Tu cuenta profesional aún no tiene acceso autorizado.';
    }
    if (status == 401 || status == 404) {
      // Mensaje uniforme: no confirmar si un correo está registrado.
      return 'Correo o contraseña incorrectos. Revisa tus datos e inténtalo de nuevo.';
    }
    if (status == 403) {
      return respuesta.isNotEmpty ? respuesta : 'Tu cuenta no tiene acceso autorizado.';
    }
    if (status == 408) {
      return 'El servidor tardó demasiado en responder. Intenta de nuevo.';
    }
    return respuesta.isNotEmpty
        ? respuesta
        : 'No pudimos iniciar sesión (HTTP $status). Intenta nuevamente.';
  }

  String? _rutaPanelParaPerfil(String perfil) {
    switch (perfil) {
      case 'admin':
      case 'administrador':
        return '/panel-admin-home';
      case 'contador':
      case 'contadores':
        return '/panel-contador';
      case 'abogado':
      case 'abogados':
        return '/panel-abogado';
      case 'psicologo':
      case 'psicologos':
        return '/panel-psicologos';
      case 'investigador':
      case 'investigadores':
        return '/panel-investigador';
      case 'valuador':
      case 'valuadores':
        return '/panel-valuador';
      case 'agente_inmobiliario':
      case 'agentes_inmobiliarios':
        return '/panel-inmuebles';
      case 'auditor':
      case 'auditores':
        return '/panel-auditor';
      case 'perito_en_criminalistica':
      case 'perito_criminalistica':
      case 'peritos_en_criminalistica':
      case 'peritos':
        return '/panel-perito';
      case 'ajustador':
      case 'ajustadores':
        return '/panel-ajustador';
      case 'agente_crediticio':
      case 'agentes_crediticios':
        return '/panel-agente';
      case 'asistencia_vial':
        return '/panel-asistencia-vial';
      default:
        return null;
    }
  }

  Future<void> iniciarSesion() async {
    if (cargando) return;
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      cargando = true;
      mensajeError = '';
    });

    final tipoSolicitud = tipoLogin;
    final esProfesional = tipoSolicitud == 'profesional';
    final correo = correoController.text.trim().toLowerCase();
    // Una contraseña puede contener espacios válidos. Nunca aplicar trim().
    final contrasena = claveController.text;
    final endpoint = esProfesional
        ? '$baseUrl/login/profesional'
        : '$baseUrl/login/cliente';

    try {
      // Si alguien intenta ingresar con otra cuenta, no reutilizar la sesion
      // ni el token del usuario que habia iniciado sesion anteriormente.
      final prefsSesionAnterior = await SharedPreferences.getInstance();
      await prefsSesionAnterior.setBool('sesion_activa', false);
      await prefsSesionAnterior.remove('token');

      final response = await http.post(
        Uri.parse(endpoint),
        headers: const {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode({'correo': correo, 'contrasena': contrasena}),
      ).timeout(const Duration(seconds: 20));

      if (!mounted) return;

      Map<String, dynamic>? data;
      try {
        final objeto = jsonDecode(response.body);
        if (objeto is Map) data = Map<String, dynamic>.from(objeto);
      } catch (_) {
        data = null;
      }

      if (response.statusCode < 200 ||
          response.statusCode >= 300 ||
          data?['success'] != true) {
        setState(() {
          mensajeError = _mensajeLoginFallido(
            response.statusCode,
            data,
            esProfesional: esProfesional,
          );
        });
        return;
      }

      // Evitar ambigüedad entre el ternario y el operador null-aware de Dart.
      final usuarioRaw = data == null
          ? null
          : data[esProfesional ? 'usuario' : 'cliente'];
      if (usuarioRaw is! Map) {
        setState(() => mensajeError =
            'El servidor inició la sesión pero no envió los datos de la cuenta.');
        return;
      }
      final usuario = Map<String, dynamic>.from(usuarioRaw);
      final id = int.tryParse(usuario['id']?.toString() ?? '') ?? 0;
      final nombre = (usuario['nombre'] ?? '').toString().trim();
      final correoBd = (usuario['correo'] ?? correo).toString().trim();
      final perfil = esProfesional
          ? normalizarPerfil(usuario['perfil']?.toString())
          : 'cliente';

      if (id <= 0 || perfil.isEmpty || nombre.isEmpty) {
        setState(() => mensajeError =
            'El servidor devolvió información incompleta. No se guardó ninguna sesión.');
        return;
      }
      if (esProfesional && _rutaPanelParaPerfil(perfil) == null) {
        setState(() => mensajeError =
            'Tu perfil profesional ($perfil) no tiene un panel configurado. Contacta al administrador.');
        return;
      }

<<<<<<< HEAD
      final usuario = tipoLogin == 'cliente'
        ? decoded['cliente']
        : decoded['usuario'];
=======
      final token = _extraerToken(decoded: data!, usuario: usuario)
          .replaceFirst(RegExp(r'^Bearer\s+', caseSensitive: false), '')
          .trim();
>>>>>>> 4cf5bdeb (Actualizacion 03-12-26)

      // El login profesional con Sanctum sí debe entregar token.
      // El backend de clientes puede utilizar una sesión sin Sanctum.
      if (esProfesional && token.isEmpty) {
        setState(() => mensajeError =
            'El servidor autenticó tu cuenta pero no entregó una credencial de sesión.');
        return;
      }

<<<<<<< HEAD
      

=======
      // Compatibilidad: el resto de la app sigue leyendo estos campos.
      // Migrar `token` a almacenamiento seguro requiere actualizar también
      // SavedAccountsService y todos los ApiService que consumen SharedPreferences.
>>>>>>> 4cf5bdeb (Actualizacion 03-12-26)
      final prefs = await SharedPreferences.getInstance();
      if (token.isEmpty) {
        await prefs.remove('token'); // Evita reutilizar un token anterior.
      } else {
        await prefs.setString('token', token);
      }
      await prefs.setInt('id', id);
      await prefs.setString('perfil', perfil);
      await prefs.setString('nombre', nombre);
      await prefs.setString('correo', correoBd);
      await prefs.setString('tipo_login', tipoSolicitud);
      await prefs.setBool('sesion_activa', true);

      // La biometría exige consentimiento; sin token no se puede guardar.
      if (activarBiometria && token.isNotEmpty) {
        try {
          await SavedAccountsService.guardarCuenta(
            id: id,
            nombre: nombre,
            correo: correoBd,
            perfil: perfil,
            tipoLogin: tipoSolicitud,
            token: token,
            biometriaActiva: true,
          );
        } catch (_) {
          // Una falla al guardar la huella no invalida el login correcto.
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text(
                'Sesión iniciada, pero no se pudo guardar la cuenta para huella.',
              )),
            );
          }
        }
      }

      if (token.isNotEmpty) {
        try {
          await _cargarEstadoHuella();
        } catch (_) {}
      }

      // FCM no debe impedir que el usuario ingrese.
      try {
        await PushNotificationsService.guardarTokenActual();
      } catch (_) {}

      if (!mounted) return;
      _redirigirSegunPerfil(perfil, id);
    } on TimeoutException {
      if (mounted) {
        setState(() {
          mensajeError = 'La conexión tardó más de 20 segundos. '
              'Revisa tu red e intenta nuevamente.';
        });
      }
    } on http.ClientException {
      if (mounted) {
        setState(() {
          mensajeError = 'No pudimos conectar con el servidor. '
              'Verifica tu conexión a Internet.';
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          mensajeError = 'No fue posible completar el inicio de sesión. '
              'Intenta nuevamente.';
        });
      }
    } finally {
      if (mounted) {
        setState(() => cargando = false);
      }
    }
  }

<<<<<<< HEAD
  void _redirigirSegunPerfil(String perfil, int id, String correoBd) {
    switch (perfil) {
      case 'admin':
      case 'administrador':
        Navigator.pushReplacementNamed(context, '/panel-admin-home');
        break;

      case 'contador':
      case 'contadores':
        if (correoBd.trim().toLowerCase() == 'admin@colemex.com') {
          Navigator.pushReplacementNamed(context, '/panel-admin-home');
        } else {
          Navigator.pushReplacementNamed(
            context,
            '/panel-contador',
            arguments: id,
          );
        }
        break;

      case 'cliente':
      case 'clientes':
        Navigator.pushReplacementNamed(
          context,
          '/panel-cliente',
          arguments: id,
        );
        break;

      case 'abogado':
      case 'abogados':
        Navigator.pushReplacementNamed(
          context,
          '/panel-abogado',
          arguments: id,
        );
        break;

      case 'psicologo':
      case 'psicologos':
        Navigator.pushReplacementNamed(
          context,
          '/panel-psicologos',
          arguments: id,
        );
        break;

      case 'investigador':
      case 'investigadores':
        Navigator.pushReplacementNamed(
          context,
          '/panel-investigador',
          arguments: id,
        );
        break;

      case 'valuador':
      case 'valuadores':
        Navigator.pushReplacementNamed(
          context,
          '/panel-valuador',
          arguments: id,
        );
        break;

      case 'agente_inmobiliario':
      case 'agentes_inmobiliarios':
        Navigator.pushReplacementNamed(
          context,
          '/panel-inmuebles',
          arguments: id,
        );
        break;

      case 'auditor':
      case 'auditores':
        Navigator.pushReplacementNamed(
          context,
          '/panel-auditor',
          arguments: id,
        );
        break;

      case 'perito_en_criminalistica':
      case 'perito_criminalistica':
      case 'peritos_en_criminalistica':
      case 'peritos':
        Navigator.pushReplacementNamed(
          context,
          '/panel-perito',
          arguments: id,
        );
        break;

      case 'ajustador':
      case 'ajustadores':
        Navigator.pushReplacementNamed(
          context,
          '/panel-ajustador',
          arguments: id,
        );
        break;

      case 'agente_crediticio':
      case 'agentes_crediticios':
        Navigator.pushReplacementNamed(
          context,
          '/panel-agente',
          arguments: id,
        );
        break;

      case 'asistencia_vial':
        Navigator.pushReplacementNamed(
          context,
          '/panel-asistencia-vial',
          arguments: id,
        );
        break;

      default:
        setState(() {
          mensajeError = 'Perfil no reconocido: $perfil';
        });
=======
  Future<void> _redirigirClienteConProteccion(int id) async {
    final prefs = await SharedPreferences.getInstance();

    final key = 'proteccion_appbogator_mostrada_cliente_$id';
    final yaMostrada = prefs.getBool(key) ?? false;

    if (!mounted) return;

    if (yaMostrada) {
      Navigator.pushReplacementNamed(
        context,
        '/panel-cliente',
        arguments: id,
      );
      return;
    }

    await prefs.setBool(key, true);

    if (!mounted) return;

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => ProteccionAppBogatorScreen(
          clienteId: id,
        ),
      ),
    );
  }

  void _redirigirSegunPerfil(String perfil, int id) {
    if (!mounted) return;
    if (perfil == 'cliente' || perfil == 'clientes') {
      _redirigirClienteConProteccion(id);
      return;
    }
    final ruta = _rutaPanelParaPerfil(perfil);
    if (ruta == null) {
      setState(() => mensajeError = 'No existe un panel para el perfil $perfil.');
      return;
    }
    if (ruta == '/panel-admin-home') {
      Navigator.pushReplacementNamed(context, ruta);
    } else {
      Navigator.pushReplacementNamed(context, ruta, arguments: id);
>>>>>>> 4cf5bdeb (Actualizacion 03-12-26)
    }
  }

  @override
  void dispose() {
    _introController.dispose();
    correoController.dispose();
    claveController.dispose();
    super.dispose();
  }

  InputDecoration _inputDecoration(String label, {IconData? icon}) {
    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(
        color: Color(0xFF8B8B8B),
        fontWeight: FontWeight.w500,
      ),
      prefixIcon: icon == null
          ? null
          : Icon(
              icon,
              color: _gold,
            ),
      enabledBorder: OutlineInputBorder(
        borderSide: const BorderSide(
          color: Color(0xFFE1D8C8),
          width: 1.1,
        ),
        borderRadius: BorderRadius.circular(18),
      ),
      focusedBorder: OutlineInputBorder(
        borderSide: const BorderSide(
          color: _gold,
          width: 1.35,
        ),
        borderRadius: BorderRadius.circular(18),
      ),
      errorBorder: OutlineInputBorder(
        borderSide: const BorderSide(
          color: Colors.redAccent,
        ),
        borderRadius: BorderRadius.circular(18),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderSide: const BorderSide(
          color: Colors.redAccent,
        ),
        borderRadius: BorderRadius.circular(18),
      ),
      filled: true,
      fillColor: Colors.white.withValues(alpha: 0.78),
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 17,
      ),
    );
  }

  Widget _brandHeader(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final shortest = size.shortestSide;
    final isSmall = size.height < 720 || size.width < 370;

    final logoSize = isSmall
        ? 92.0
        : shortest < 420
            ? 115.0
            : 132.0;

    final titleSize = isSmall
        ? 30.0
        : shortest < 420
            ? 36.0
            : 40.0;

    return SlideTransition(
      position: _logoSlide,
      child: FadeTransition(
        opacity: _logoOpacity,
        child: Column(
          children: [
            Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: _gold.withValues(alpha: 0.16),
                    blurRadius: 40,
                    spreadRadius: 6,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: Image.asset(
                'assets/iconos/logo.png',
                height: logoSize,
                fit: BoxFit.contain,
              ),
            ),
            SizedBox(height: isSmall ? 10 : 14),
            RichText(
              textAlign: TextAlign.center,
              text: TextSpan(
                style: TextStyle(
                  fontSize: titleSize,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.2,
                  color: _black,
                ),
                children: const [
                  TextSpan(text: 'LEGAL'),
                  TextSpan(
                    text: 'CHROME',
                    style: TextStyle(color: _gold),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 70,
                  height: 1,
                  color: _gold.withValues(alpha: 0.48),
                ),
                const SizedBox(width: 12),
                Transform.rotate(
                  angle: math.pi / 4,
                  child: Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      border: Border.all(
                        color: _gold,
                        width: 1.3,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Container(
                  width: 70,
                  height: 1,
                  color: _gold.withValues(alpha: 0.48),
                ),
              ],
            ),
            const SizedBox(height: 14),
            const Text(
              'Asistencia profesional\ndonde y cuando lo necesitas.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: _textGray,
                fontSize: 16,
                height: 1.25,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _loginCard(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final isSmall = size.height < 720 || size.width < 370;

    return SlideTransition(
      position: _formSlide,
      child: FadeTransition(
        opacity: _formOpacity,
        child: Container(
          width: double.infinity,
          constraints: const BoxConstraints(maxWidth: 440),
          child: Form(
            key: _formKey,
            child: Column(
              children: [
                _profileSegmentedControl(),
                SizedBox(height: isSmall ? 16 : 20),
                TextFormField(
                  controller: correoController,
                  keyboardType: TextInputType.emailAddress,
                  style: const TextStyle(
                    color: _black,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                  decoration: _inputDecoration(
                    'Correo electrónico',
                    icon: Icons.email_outlined,
                  ),
                  validator: (value) {
                    final text = value?.trim() ?? '';

                    if (text.isEmpty) {
                      return 'Ingresa tu correo';
                    }

                    if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$').hasMatch(text)) {
                      return 'Correo inválido';
                    }

                    return null;
                  },
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: claveController,
                  obscureText: ocultarPassword,
                  style: const TextStyle(
                    color: _black,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                  decoration: _inputDecoration(
                    'Contraseña',
                    icon: Icons.lock_outline_rounded,
                  ).copyWith(
                    suffixIcon: IconButton(
                      icon: Icon(
                        ocultarPassword
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                        color: _gold,
                      ),
                      onPressed: () {
                        setState(() {
                          ocultarPassword = !ocultarPassword;
                        });
                      },
                    ),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Ingresa tu contraseña';
                    }

                    return null;
                  },
                ),
                const SizedBox(height: 14),
                _OpcionesLogin(
                  activarBiometria: activarBiometria,
                  habilitado: !cargando,
                  onBiometriaChanged: (valor) {
                    setState(() => activarBiometria = valor);
                  },
                  onForgotPassword: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text(
                        'La recuperación automática de contraseña aún no está disponible.',
                      )),
                    );
                  },
                ),
                const SizedBox(height: 18),
                if (mensajeError.isNotEmpty)
                  Container(
                    width: double.infinity,
                    margin: const EdgeInsets.only(bottom: 14),
                    padding: const EdgeInsets.all(13),
                    decoration: BoxDecoration(
                      color: Colors.redAccent.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: Colors.redAccent.withValues(alpha: 0.30),
                      ),
                    ),
                    child: Text(
                      mensajeError,
                      style: const TextStyle(
                        color: Colors.redAccent,
                        fontWeight: FontWeight.w800,
                        height: 1.25,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                _AnimatedActionButton(
                  text: 'Iniciar sesión',
                  icon: Icons.arrow_forward_rounded,
                  loading: cargando,
                  filled: true,
                  onPressed: cargando ? null : iniciarSesion,
                ),
                if (hayCuentasGuardadas) ...[
                  const SizedBox(height: 22),
                  _DividerWithText(),
                  const SizedBox(height: 18),
                  _AnimatedActionButton(
                    text: 'Iniciar con huella',
                    icon: Icons.fingerprint_rounded,
                    loading: false,
                    filled: false,
                    onPressed: cargando ? null : _iniciarConHuella,
                  ),
                ],
                const SizedBox(height: 22),
                Wrap(
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    const Text(
                      '¿No tienes cuenta? ',
                      style: TextStyle(
                        color: Color(0xFF8A8A8A),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    _SoftTap(
                      onTap: cargando
                          ? null
                          : () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => tipoLogin == 'cliente'
                                      ? const RegistroUsuarioScreen()
                                      : const RegistroSocioScreen(),
                                ),
                              );
                            },
                      child: Text(
                        tipoLogin == 'cliente'
                            ? 'Crear cuenta'
                            : 'Registro profesional',
                        style: const TextStyle(
                          color: _goldDark,
                          fontWeight: FontWeight.w900,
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
    );
  }

  Widget _profileSegmentedControl() {
    return Container(
      height: 62,
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.84),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: const Color(0xFFE1D8C8),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.045),
            blurRadius: 18,
            offset: const Offset(0, 10),
          ),
        ],
      ),
<<<<<<< HEAD
      child: Form(
        key: _formKey,
        child: Column(
          children: [
            Text(
              'INICIAR SESIÓN',
              style: TextStyle(
                fontSize: isSmall ? 21 : 24,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.2,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Elige tu tipo de acceso',
              style: TextStyle(
                color: Colors.white.withOpacity(.68),
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(.08),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: Colors.white.withOpacity(.12),
                ),
              ),
              child: Row(
                children: [
                  _tipoLoginButton(
                    label: 'CLIENTE',
                    icon: Icons.person_outline_rounded,
                    selected: tipoLogin == 'cliente',
                    onTap: cargando
                        ? null
                        : () {
                            setState(() {
                              tipoLogin = 'cliente';
                              mensajeError = '';
                            });
                          },
                  ),
                  const SizedBox(width: 6),
                  _tipoLoginButton(
                    label: 'PROFESIONAL',
                    icon: Icons.badge_outlined,
                    selected: tipoLogin == 'profesional',
                    onTap: cargando
                        ? null
                        : () {
                            setState(() {
                              tipoLogin = 'profesional';
                              mensajeError = '';
                            });
                          },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            TextFormField(
              controller: correoController,
              keyboardType: TextInputType.emailAddress,
              style: const TextStyle(color: Colors.white),
              decoration: _inputDecoration(
                'Correo electrónico',
                icon: Icons.email_outlined,
              ),
              validator: (value) {
                final text = value?.trim() ?? '';

                if (text.isEmpty) {
                  return 'Ingresa tu correo';
                }

                if (!RegExp(r'^[^@]+@[^@]+\.[^@]+').hasMatch(text)) {
                  return 'Correo inválido';
                }

                return null;
              },
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: claveController,
              obscureText: ocultarPassword,
              style: const TextStyle(color: Colors.white),
              decoration: _inputDecoration(
                'Contraseña',
                icon: Icons.lock_outline_rounded,
              ).copyWith(
                suffixIcon: IconButton(
                  icon: Icon(
                    ocultarPassword
                        ? Icons.visibility
                        : Icons.visibility_off,
                    color: Colors.white70,
                  ),
                  onPressed: () {
=======
      child: Row(
        children: [
          _tipoLoginButton(
            label: 'Cliente',
            icon: Icons.person_outline_rounded,
            selected: tipoLogin == 'cliente',
            onTap: cargando
                ? null
                : () {
>>>>>>> 4cf5bdeb (Actualizacion 03-12-26)
                    setState(() {
                      tipoLogin = 'cliente';
                      mensajeError = '';
                    });
                  },
<<<<<<< HEAD
                ),
              ),
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Ingresa tu contraseña';
                }

                if (value.length < 6) {
                  return 'Mínimo 6 caracteres';
                }

                return null;
              },
            ),
            const SizedBox(height: 16),
            if (mensajeError.isNotEmpty)
              Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.redAccent.withOpacity(.12),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: Colors.redAccent.withOpacity(.35),
                  ),
                ),
                child: Text(
                  mensajeError,
                  style: const TextStyle(
                    color: Colors.redAccent,
                    fontWeight: FontWeight.w700,
                    height: 1.25,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFD4AF37),
                  foregroundColor: Colors.black,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(15),
                  ),
                ),
                onPressed: cargando ? null : iniciarSesion,
                child: cargando
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          color: Colors.black,
                          strokeWidth: 2.4,
                        ),
                      )
                    : const Text(
                        'Iniciar sesión',
                        style: TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 15.5,
                        ),
                      ),
              ),
            ),
            if (hayCuentasGuardadas) ...[
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: OutlinedButton.icon(
                  onPressed: cargando ? null : _iniciarConHuella,
                  icon: const Icon(Icons.fingerprint_rounded),
                  label: const Text('Iniciar con huella'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: BorderSide(
                      color: const Color(0xFFD4AF37).withOpacity(.75),
                      width: 1.2,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15),
                    ),
                    textStyle: const TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 15,
                    ),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 14),
           TextButton(
              onPressed: cargando
                  ? null
                  : () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => tipoLogin == 'cliente'
                              ? const RegistroUsuarioScreen()
                              : const RegistroSocioScreen(),
                        ),
                      );
                    },
              child: Text(
                tipoLogin == 'cliente'
                    ? '¿No tienes cuenta? Regístrate'
                    : '¿Eres profesional? Regístrate',
                style: const TextStyle(
                  color: Color(0xFF9EC5FF),
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
=======
          ),
          _tipoLoginButton(
            label: 'Profesional',
            icon: Icons.business_center_outlined,
            selected: tipoLogin == 'profesional',
            onTap: cargando
                ? null
                : () {
                    setState(() {
                      tipoLogin = 'profesional';
                      mensajeError = '';
                    });
                  },
          ),
        ],
>>>>>>> 4cf5bdeb (Actualizacion 03-12-26)
      ),
    );
  }

  Widget _tipoLoginButton({
    required String label,
    required IconData icon,
    required bool selected,
    required VoidCallback? onTap,
  }) {
    return Expanded(
      child: _SoftTap(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 230),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 8),
          decoration: BoxDecoration(
            color: selected ? _black : Colors.transparent,
            borderRadius: BorderRadius.circular(999),
            boxShadow: selected
                ? [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.18),
                      blurRadius: 16,
                      offset: const Offset(0, 8),
                    ),
                    BoxShadow(
                      color: _gold.withValues(alpha: 0.18),
                      blurRadius: 18,
                      offset: const Offset(0, 0),
                    ),
                  ]
                : [],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 21,
                color: selected ? _gold : const Color(0xFF6E6E6E),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: selected ? Colors.white : _black,
                    fontWeight: FontWeight.w900,
                    fontSize: 15,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _premiumBackground({required Widget child}) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            _cream,
            Colors.white,
            _softCream,
          ],
        ),
      ),
      child: CustomPaint(
        painter: _GoldLinesPainter(),
        child: child,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    final horizontalPadding = size.width < 370 ? 22.0 : 28.0;
    final verticalPadding = size.height < 720 ? 18.0 : 28.0;

    return Scaffold(
      body: _premiumBackground(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: EdgeInsets.symmetric(
                horizontal: horizontalPadding,
                vertical: verticalPadding,
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _brandHeader(context),
                    SizedBox(height: size.height < 720 ? 24 : 34),
                    _loginCard(context),
                    const SizedBox(height: 18),
                    Text(
                      '© AppBogator',
                      style: TextStyle(
                        color: _textGray.withValues(alpha: 0.55),
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AnimatedActionButton extends StatefulWidget {
  final String text;
  final IconData icon;
  final bool loading;
  final bool filled;
  final VoidCallback? onPressed;

  const _AnimatedActionButton({
    required this.text,
    required this.icon,
    required this.loading,
    required this.filled,
    required this.onPressed,
  });

  @override
  State<_AnimatedActionButton> createState() => _AnimatedActionButtonState();
}

class _AnimatedActionButtonState extends State<_AnimatedActionButton> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (widget.onPressed == null) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    const black = Color(0xFF1F1F1F);
    const gold = Color(0xFFB88924);

    final isFilled = widget.filled;

    return Listener(
      onPointerDown: (_) => _setPressed(true),
      onPointerUp: (_) => _setPressed(false),
      onPointerCancel: (_) => _setPressed(false),
      child: AnimatedScale(
        scale: _pressed ? 0.975 : 1.0,
        duration: const Duration(milliseconds: 115),
        curve: Curves.easeOut,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOutCubic,
          width: double.infinity,
          height: 58,
          decoration: BoxDecoration(
            color: isFilled ? black : Colors.white.withValues(alpha: 0.72),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: isFilled ? gold.withValues(alpha: 0.42) : gold.withValues(alpha: 0.70),
              width: 1.1,
            ),
            boxShadow: isFilled
                ? [
                    BoxShadow(
                      color: black.withValues(alpha: 0.18),
                      blurRadius: 18,
                      offset: const Offset(0, 10),
                    ),
                    BoxShadow(
                      color: gold.withValues(alpha: 0.18),
                      blurRadius: 16,
                      offset: const Offset(0, 0),
                    ),
                  ]
                : [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.035),
                      blurRadius: 14,
                      offset: const Offset(0, 8),
                    ),
                  ],
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: widget.loading ? null : widget.onPressed,
              borderRadius: BorderRadius.circular(18),
              splashColor: gold.withValues(alpha: 0.10),
              highlightColor: gold.withValues(alpha: 0.05),
              child: Center(
                child: widget.loading
                    ? SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          color: isFilled ? gold : black,
                          strokeWidth: 2.3,
                        ),
                      )
                    : Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            widget.icon,
                            color: isFilled ? gold : gold,
                            size: widget.icon == Icons.fingerprint_rounded
                                ? 29
                                : 24,
                          ),
                          const SizedBox(width: 12),
                          Text(
                            widget.text,
                            style: TextStyle(
                              color: isFilled ? gold : black,
                              fontSize: 16,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ],
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _OpcionesLogin extends StatelessWidget {
  final bool activarBiometria;
  final bool habilitado;
  final ValueChanged<bool> onBiometriaChanged;
  final VoidCallback onForgotPassword;

  const _OpcionesLogin({
    required this.activarBiometria,
    required this.habilitado,
    required this.onBiometriaChanged,
    required this.onForgotPassword,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Checkbox(
              value: activarBiometria,
              onChanged: habilitado
                  ? (value) => onBiometriaChanged(value ?? false)
                  : null,
              activeColor: const Color(0xFF1F1F1F),
              checkColor: const Color(0xFFB88924),
              visualDensity: VisualDensity.compact,
            ),
            const Expanded(
              child: Text(
                'Guardar esta cuenta para iniciar con huella',
                style: TextStyle(
                  color: Color(0xFF1F1F1F),
                  fontWeight: FontWeight.w700,
                  fontSize: 12.5,
                ),
              ),
            ),
          ],
        ),
        Align(
          alignment: Alignment.centerRight,
          child: _SoftTap(
            onTap: habilitado ? onForgotPassword : null,
            child: const Padding(
              padding: EdgeInsets.symmetric(vertical: 7),
              child: Text(
                '¿Olvidaste tu contraseña?',
                style: TextStyle(
                  color: Color(0xFF9A6A19),
                  fontWeight: FontWeight.w800,
                  fontSize: 12.8,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _DividerWithText extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Container(
            height: 1,
            color: const Color(0xFFD8CCB9).withValues(alpha: 0.65),
          ),
        ),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 14),
          child: Text(
            'o',
            style: TextStyle(
              color: Color(0xFF8A8A8A),
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        Expanded(
          child: Container(
            height: 1,
            color: const Color(0xFFD8CCB9).withValues(alpha: 0.65),
          ),
        ),
      ],
    );
  }
}

class _SoftTap extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;

  const _SoftTap({
    required this.child,
    required this.onTap,
  });

  @override
  State<_SoftTap> createState() => _SoftTapState();
}

class _SoftTapState extends State<_SoftTap> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (widget.onTap == null) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: (_) => _setPressed(true),
      onPointerUp: (_) => _setPressed(false),
      onPointerCancel: (_) => _setPressed(false),
      child: AnimatedScale(
        scale: _pressed ? 0.975 : 1,
        duration: const Duration(milliseconds: 110),
        curve: Curves.easeOut,
        child: GestureDetector(
          behavior: HitTestBehavior.translucent,
          onTap: widget.onTap,
          child: widget.child,
        ),
      ),
    );
  }
}

class _GoldLinesPainter extends CustomPainter {
  const _GoldLinesPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final gold = const Color(0xFFB88924);

    final topPaint = Paint()
      ..color = gold.withValues(alpha: 0.18)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    final topPaintSoft = Paint()
      ..color = gold.withValues(alpha: 0.08)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    final path1 = Path()
      ..moveTo(-40, size.height * 0.05)
      ..quadraticBezierTo(
        size.width * 0.22,
        -40,
        size.width * 0.72,
        -10,
      );

    final path2 = Path()
      ..moveTo(-30, size.height * 0.10)
      ..quadraticBezierTo(
        size.width * 0.28,
        30,
        size.width * 0.86,
        -35,
      );

    final path3 = Path()
      ..moveTo(size.width * 0.10, size.height + 30)
      ..quadraticBezierTo(
        size.width * 0.48,
        size.height - 80,
        size.width + 55,
        size.height - 38,
      );

    final path4 = Path()
      ..moveTo(size.width * 0.00, size.height + 8)
      ..quadraticBezierTo(
        size.width * 0.40,
        size.height - 42,
        size.width + 30,
        size.height - 118,
      );

    canvas.drawPath(path1, topPaint);
    canvas.drawPath(path2, topPaintSoft);
    canvas.drawPath(path3, topPaint);
    canvas.drawPath(path4, topPaintSoft);

    final glowPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          gold.withValues(alpha: 0.11),
          gold.withValues(alpha: 0.04),
          Colors.transparent,
        ],
        stops: const [0.0, 0.38, 1.0],
      ).createShader(
        Rect.fromCircle(
          center: Offset(size.width * 0.50, size.height * 0.18),
          radius: size.width * 0.55,
        ),
      );

    canvas.drawCircle(
      Offset(size.width * 0.50, size.height * 0.18),
      size.width * 0.55,
      glowPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
