import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

/// Registro de CLIENTES para LegalLink / COLEMEX.
///
/// Se conecta al endpoint existente: POST /api/registro/cliente.
/// No registra profesionales ni administra cuentas.
class RegistroUsuarioScreen extends StatefulWidget {
  const RegistroUsuarioScreen({super.key});

  @override
  State<RegistroUsuarioScreen> createState() => _RegistroUsuarioScreenState();
}

class _RegistroUsuarioScreenState extends State<RegistroUsuarioScreen> {
  static const String _baseUrl = 'https://corporativolegaldigital.com/api';
  static const Color _dorado = Color(0xFFD4AF37);
  static const Color _fondo = Color(0xFF07111F);

  final _formKey = GlobalKey<FormState>();
  final nombreController = TextEditingController();
  final correoController = TextEditingController();
  final telefonoController = TextEditingController();
  final ciudadController = TextEditingController();
  final contrasenaController = TextEditingController();
  final confirmarController = TextEditingController();

  bool cargando = false;
  bool ocultarPassword = true;
  bool ocultarConfirmar = true;
  bool _mensajeExito = false;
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

  String? _validarNombre(String? valor) {
    final texto = (valor ?? '').trim();
    if (texto.isEmpty) return 'Escribe tu nombre completo.';
    if (texto.length < 3) return 'El nombre debe tener al menos 3 caracteres.';
    if (texto.length > 150) return 'El nombre no debe superar 150 caracteres.';
    if (!RegExp(r"^[A-Za-zÀ-ÿÑñ][A-Za-zÀ-ÿÑñ .'-]*$")
        .hasMatch(texto)) {
      return 'Usa letras, espacios, puntos o guiones; no números.';
    }
    return null;
  }

  String? _validarCorreo(String? valor) {
    final texto = (valor ?? '').trim();
    if (texto.isEmpty) return 'Escribe tu correo electrónico.';
    if (texto.length > 150) return 'El correo no debe superar 150 caracteres.';
    if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$').hasMatch(texto)) {
      return 'Ejemplo de correo válido: nombre@correo.com';
    }
    return null;
  }

  String? _validarTelefono(String? valor) {
    final texto = (valor ?? '').trim();
    if (texto.isEmpty) return 'Escribe tu número de teléfono.';
    if (!RegExp(r'^\d{10}$').hasMatch(texto)) {
      return 'Introduce exactamente 10 dígitos, sin +52 ni espacios.';
    }
    return null;
  }

  String? _validarCiudad(String? valor) {
    final texto = (valor ?? '').trim();
    if (texto.isEmpty) return 'Escribe tu ciudad.';
    if (texto.length < 2) return 'Escribe el nombre completo de tu ciudad.';
    if (texto.length > 100) return 'La ciudad no debe superar 100 caracteres.';
    return null;
  }

  bool _contrasenaTieneLetra(String valor) =>
      RegExp(r'[a-zA-ZáéíóúÁÉÍÓÚñÑ]').hasMatch(valor);
  bool _contrasenaTieneNumero(String valor) => RegExp(r'\d').hasMatch(valor);

  String? _validarContrasena(String? valor) {
    final texto = valor ?? '';
    if (texto.isEmpty) return 'Crea una contraseña.';
    if (texto.length < 8) return 'Usa al menos 8 caracteres.';
    if (texto.length > 72) return 'La contraseña no debe superar 72 caracteres.';
    if (!_contrasenaTieneLetra(texto) || !_contrasenaTieneNumero(texto)) {
      return 'Incluye al menos una letra y un número.';
    }
    return null;
  }

  String? _validarConfirmar(String? valor) {
    if ((valor ?? '').isEmpty) return 'Confirma tu contraseña.';
    if (valor != contrasenaController.text) {
      return 'Las contraseñas no coinciden.';
    }
    return null;
  }

  void _alEditar(String campo, String _) {
    if (!mounted) return;
    setState(() {
      _erroresServidor.remove(campo);
      if (campo == 'contrasena') _erroresServidor.remove('confirmar');
      _mensaje = null;
      _mensajeExito = false;
    });
  }

  String? _validarConServidor(
    String campo,
    String? valor,
    String? Function(String?) validarLocal,
  ) {
    return validarLocal(valor) ?? _erroresServidor[campo];
  }

  Map<String, dynamic>? _decodificarRespuesta(String respuesta) {
    if (respuesta.trim().isEmpty) return null;
    try {
      final json = jsonDecode(respuesta);
      if (json is Map<String, dynamic>) return json;
      if (json is Map) return Map<String, dynamic>.from(json);
    } on FormatException {
      // Una respuesta HTML o con JSON inválido no debe considerarse registro exitoso.
    }
    return null;
  }

  String? _textoMensaje(dynamic valor) {
    if (valor is! String) return null;
    final limpio = valor.trim();
    if (limpio.isEmpty || limpio.length > 250) return null;
    // Nunca mostramos trazas de errores o contenido HTML devuelto por el servidor.
    if (limpio.contains('<') || limpio.contains('SQLSTATE') ||
        limpio.contains('Exception') || limpio.contains('Stack trace')) {
      return null;
    }
    return limpio;
  }

  Map<String, String> _extraerErrores(Map<String, dynamic> datos) {
    final resultado = <String, String>{};
    final errores = datos['errors'] ?? datos['errores'];
    if (errores is! Map) return resultado;

    for (final entrada in errores.entries) {
      final campo = entrada.key.toString();
      if (!const {
        'nombre',
        'correo',
        'telefono',
        'ciudad',
        'contrasena',
        'confirmar',
      }.contains(campo)) {
        continue;
      }
      final valor = entrada.value;
      final texto = valor is List && valor.isNotEmpty
          ? _textoMensaje(valor.first)
          : _textoMensaje(valor);
      if (texto == null) continue;

      final normalizado = texto.toLowerCase();
      if (campo == 'correo' &&
          (normalizado.contains('taken') ||
              normalizado.contains('unique') ||
              normalizado.contains('registrad') ||
              normalizado.contains('existe') ||
              normalizado.contains('duplicat'))) {
        resultado[campo] =
            'Este correo ya está registrado. Inicia sesión o recupera tu contraseña.';
      } else {
        resultado[campo] = texto;
      }
    }
    return resultado;
  }

  String _describirError(int codigo, Map<String, dynamic>? datos) {
    if (codigo == 409) {
      return 'Esta cuenta ya existe. Prueba iniciar sesión o usa otro correo.';
    }
    if (codigo == 422) {
      if (_erroresServidor.containsKey('correo') &&
          _erroresServidor['correo']!.contains('ya está registrado')) {
        return 'No pudimos registrarte: el correo ya pertenece a otra cuenta.';
      }
      final resumen = _textoMensaje(datos?['mensaje']) ??
          _textoMensaje(datos?['message']) ??
          _textoMensaje(datos?['error']);
      final resumenMin = (resumen ?? '').toLowerCase();
      if (resumenMin.contains('correo') &&
          (resumenMin.contains('taken') ||
              resumenMin.contains('registrad') ||
              resumenMin.contains('existe') ||
              resumenMin.contains('duplicat'))) {
        return 'Este correo ya está registrado. Inicia sesión o utiliza otro.';
      }
      if (_erroresServidor.isEmpty && resumen != null &&
          !resumenMin.contains('given data was invalid') &&
          !resumenMin.contains('validation failed')) {
        return resumen;
      }
      return 'Hay datos que el servidor no acepta. Revisa los campos señalados.';
    }
    if (codigo == 429) {
      return 'Hiciste demasiados intentos. Espera un momento y vuelve a intentarlo.';
    }
    if (codigo == 400) {
      return _textoMensaje(datos?['mensaje']) ??
          _textoMensaje(datos?['message']) ??
          _textoMensaje(datos?['error']) ??
          'La solicitud contiene información inválida.';
    }
    if (codigo == 401 || codigo == 403) {
      return 'El servidor no permite este registro. Contacta a soporte.';
    }
    if (codigo == 404) {
      return 'No encontramos el servicio de registro. Comprueba la ruta de Laravel.';
    }
    if (codigo == 500 || codigo == 502 || codigo == 503 || codigo == 504) {
      return 'El servidor tiene un problema temporal. Intenta de nuevo más tarde.';
    }
    return _textoMensaje(datos?['mensaje']) ??
        _textoMensaje(datos?['message']) ??
        _textoMensaje(datos?['error']) ??
        'No se pudo crear la cuenta (HTTP $codigo). Intenta nuevamente.';
  }

  void _mostrarError(String texto) {
    if (!mounted) return;
    setState(() {
      _mensaje = texto;
      _mensajeExito = false;
    });
  }

  Future<void> registrarUsuario() async {
    if (cargando) return;
    FocusManager.instance.primaryFocus?.unfocus();

    // Una edición posterior invalida errores previos del servidor.
    if (!(_formKey.currentState?.validate() ?? false)) {
      _mostrarError('Revisa los campos marcados antes de continuar.');
      return;
    }

    setState(() {
      cargando = true;
      _mensaje = null;
      _mensajeExito = false;
      _erroresServidor = {};
    });

    try {
      final respuesta = await http
          .post(
            Uri.parse('$_baseUrl/registro/cliente'),
            headers: const {
              'Content-Type': 'application/json; charset=UTF-8',
              'Accept': 'application/json',
            },
            body: jsonEncode({
              'nombre': nombreController.text.trim(),
              'correo': correoController.text.trim().toLowerCase(),
              'telefono': telefonoController.text.trim(),
              'ciudad': ciudadController.text.trim(),
              // Las contraseñas NO se recortan ni se guardan en preferencias.
              'contrasena': contrasenaController.text,
            }),
          )
          .timeout(const Duration(seconds: 20));

      if (!mounted) return;
      final datos = _decodificarRespuesta(respuesta.body);
      final codigo = respuesta.statusCode;

      if (codigo >= 200 && codigo < 300 && datos != null &&
          datos['success'] != false) {
        final texto = _textoMensaje(datos['mensaje']) ??
            _textoMensaje(datos['message']) ??
            'Tu cuenta de cliente se registró correctamente. Ya puedes iniciar sesión.';

        setState(() {
          _mensajeExito = true;
          _mensaje = texto;
        });

        // No conservar la contraseña en el formulario tras registrarse.
        contrasenaController.clear();
        confirmarController.clear();
        TextInput.finishAutofillContext(shouldSave: true);

        await showDialog<void>(
          context: context,
          barrierDismissible: false,
          builder: (dialogContext) => AlertDialog(
            backgroundColor: _fondo,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(22),
              side: BorderSide(color: _dorado.withValues(alpha: .4)),
            ),
            title: const Row(
              children: [
                Icon(Icons.check_circle_rounded, color: Colors.greenAccent),
                SizedBox(width: 10),
                Expanded(
                  child: Text('Registro exitoso',
                      style: TextStyle(color: Colors.white)),
                ),
              ],
            ),
            content: Text(texto, style: const TextStyle(color: Colors.white70)),
            actions: [
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: _dorado,
                  foregroundColor: Colors.black,
                ),
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: const Text('Ir a iniciar sesión'),
              ),
            ],
          ),
        );
        if (mounted) Navigator.of(context).pop(true);
        return;
      }

      if (codigo >= 200 && codigo < 300 && datos == null) {
        _mostrarError(
          'El servidor respondió, pero no envió un resultado válido. '
          'Comprueba el registro antes de volver a intentarlo.',
        );
        return;
      }

      final errores = datos == null ? <String, String>{} : _extraerErrores(datos);
      setState(() {
        _erroresServidor = errores;
      });
      // Mostrar errores del backend debajo del campo correspondiente.
      _formKey.currentState?.validate();

      if (codigo >= 200 && codigo < 300) {
        _mostrarError(
          _textoMensaje(datos?['mensaje']) ??
              _textoMensaje(datos?['message']) ??
              'El servidor no confirmó el registro. No se creó una sesión.',
        );
      } else {
        _mostrarError(_describirError(codigo, datos));
      }
    } on TimeoutException {
      _mostrarError(
        'La conexión tardó demasiado. Comprueba tu internet y verifica '
        'si la cuenta fue creada antes de intentar otra vez.',
      );
    } on http.ClientException {
      _mostrarError(
        'No pudimos conectar con el servidor. Comprueba tu conexión '
        'y vuelve a intentarlo.',
      );
    } catch (_) {
      // Nunca mostrar errores internos, credenciales, respuestas crudas ni trazas.
      _mostrarError(
        'Ocurrió un problema al registrar tu cuenta. '
        'Intenta nuevamente; si persiste, contacta a soporte.',
      );
    } finally {
      if (mounted) setState(() => cargando = false);
    }
  }

  InputDecoration _decoracion(
    String etiqueta, {
    required IconData icono,
    String? ayuda,
    Widget? sufijo,
  }) {
    return InputDecoration(
      labelText: etiqueta,
      hintText: ayuda,
      labelStyle: const TextStyle(color: Colors.white70),
      hintStyle: const TextStyle(color: Colors.white38),
      prefixIcon: Icon(icono, color: _dorado),
      suffixIcon: sufijo,
      errorMaxLines: 3,
      filled: true,
      fillColor: Colors.white.withValues(alpha: .075),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
      enabledBorder: OutlineInputBorder(
        borderSide: BorderSide(color: Colors.white.withValues(alpha: .32)),
        borderRadius: BorderRadius.circular(14),
      ),
      focusedBorder: OutlineInputBorder(
        borderSide: const BorderSide(color: _dorado, width: 1.6),
        borderRadius: BorderRadius.circular(14),
      ),
      errorBorder: OutlineInputBorder(
        borderSide: const BorderSide(color: Colors.redAccent),
        borderRadius: BorderRadius.circular(14),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderSide: const BorderSide(color: Colors.redAccent, width: 1.5),
        borderRadius: BorderRadius.circular(14),
      ),
    );
  }

  Widget _campo({
    required String campo,
    required TextEditingController controller,
    required String etiqueta,
    required IconData icono,
    required String? Function(String?) validator,
    String? ayuda,
    TextInputType teclado = TextInputType.text,
    TextCapitalization mayusculas = TextCapitalization.none,
    List<TextInputFormatter>? formateadores,
    List<String>? autocompletar,
    bool esContrasena = false,
    bool oculto = true,
    VoidCallback? cambiarVisibilidad,
    int? longitudMaxima,
    TextInputAction accion = TextInputAction.next,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 15),
      child: TextFormField(
        controller: controller,
        enabled: !cargando,
        keyboardType: teclado,
        textCapitalization: mayusculas,
        textInputAction: accion,
        inputFormatters: formateadores,
        maxLength: longitudMaxima,
        buildCounter: (context, {required int currentLength, required bool isFocused, required int? maxLength}) => null,
        autofillHints: autocompletar,
        autocorrect: !esContrasena && campo != 'correo',
        enableSuggestions: !esContrasena,
        obscureText: esContrasena && oculto,
        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
        onChanged: (valor) => _alEditar(campo, valor),
        validator: (valor) => _validarConServidor(campo, valor, validator),
        onFieldSubmitted: (_) {
          if (accion == TextInputAction.done) {
            registrarUsuario();
          } else {
            FocusScope.of(context).nextFocus();
          }
        },
        decoration: _decoracion(
          etiqueta,
          icono: icono,
          ayuda: ayuda,
          sufijo: esContrasena
              ? IconButton(
                  tooltip: oculto ? 'Mostrar contraseña' : 'Ocultar contraseña',
                  onPressed: cambiarVisibilidad,
                  icon: Icon(
                    oculto ? Icons.visibility_off_rounded : Icons.visibility_rounded,
                    color: Colors.white70,
                  ),
                )
              : null,
        ),
      ),
    );
  }

  Widget _reglaContrasena(String texto, bool seCumple) {
    return Row(
      children: [
        Icon(
          seCumple ? Icons.check_circle_rounded : Icons.radio_button_unchecked,
          color: seCumple ? Colors.greenAccent : Colors.white54,
          size: 16,
        ),
        const SizedBox(width: 7),
        Expanded(
          child: Text(
            texto,
            style: TextStyle(
              fontSize: 12,
              color: seCumple ? Colors.greenAccent : Colors.white60,
            ),
          ),
        ),
      ],
    );
  }

  Widget _mensajeResultado() {
    final texto = _mensaje;
    if (texto == null || texto.isEmpty) return const SizedBox.shrink();
    final color = _mensajeExito ? Colors.greenAccent : Colors.redAccent;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .10),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: color.withValues(alpha: .42)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            _mensajeExito ? Icons.check_circle_rounded : Icons.error_outline,
            color: color,
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              texto,
              style: TextStyle(
                color: color,
                fontSize: 13.3,
                fontWeight: FontWeight.w700,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _logoHeader() {
    return Column(
      children: [
        Container(
          width: 112,
          height: 112,
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.black.withValues(alpha: .18),
            border: Border.all(color: _dorado.withValues(alpha: .42), width: 1.2),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: .35),
                blurRadius: 24,
                offset: const Offset(0, 12),
              ),
              BoxShadow(color: _dorado.withValues(alpha: .18), blurRadius: 26),
            ],
          ),
          child: ClipOval(
            child: Image.asset('assets/iconos/logo.png', fit: BoxFit.contain),
          ),
        ),
        const SizedBox(height: 14),
        const Text(
          'Crear cuenta',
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
          'Regístrate como cliente',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Colors.white.withValues(alpha: .68),
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final ancho = MediaQuery.sizeOf(context).width;
    final margen = ancho < 370 ? 18.0 : 26.0;
    final contra = contrasenaController.text;

    return Scaffold(
      backgroundColor: _fondo,
      appBar: AppBar(
        title: const Text(
          'Registro de cliente',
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
                Colors.black.withValues(alpha: .76),
                _fondo.withValues(alpha: .84),
                Colors.black.withValues(alpha: .80),
              ],
            ),
          ),
          child: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: EdgeInsets.symmetric(horizontal: margen, vertical: 24),
                child: Column(
                  children: [
                    _logoHeader(),
                    const SizedBox(height: 24),
                    Container(
                      width: double.infinity,
                      constraints: const BoxConstraints(maxWidth: 430),
                      padding: const EdgeInsets.all(22),
                      decoration: BoxDecoration(
                        color: _fondo.withValues(alpha: .83),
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
                      child: AutofillGroup(
                        child: Form(
                          key: _formKey,
                          autovalidateMode: AutovalidateMode.onUserInteraction,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _mensajeResultado(),
                              _campo(
                                campo: 'nombre',
                                controller: nombreController,
                                etiqueta: 'Nombre completo',
                                icono: Icons.person_outline_rounded,
                                validator: _validarNombre,
                                teclado: TextInputType.name,
                                mayusculas: TextCapitalization.words,
                                autocompletar: const [AutofillHints.name],
                                longitudMaxima: 150,
                              ),
                              _campo(
                                campo: 'correo',
                                controller: correoController,
                                etiqueta: 'Correo electrónico',
                                icono: Icons.email_outlined,
                                validator: _validarCorreo,
                                teclado: TextInputType.emailAddress,
                                autocompletar: const [AutofillHints.email],
                                longitudMaxima: 150,
                              ),
                              _campo(
                                campo: 'telefono',
                                controller: telefonoController,
                                etiqueta: 'Teléfono (10 dígitos)',
                                icono: Icons.phone_outlined,
                                validator: _validarTelefono,
                                teclado: TextInputType.phone,
                                formateadores: [FilteringTextInputFormatter.digitsOnly],
                                autocompletar: const [AutofillHints.telephoneNumberNational],
                                longitudMaxima: 10,
                              ),
                              _campo(
                                campo: 'ciudad',
                                controller: ciudadController,
                                etiqueta: 'Ciudad',
                                icono: Icons.location_city_outlined,
                                validator: _validarCiudad,
                                mayusculas: TextCapitalization.words,
                                autocompletar: const [AutofillHints.addressCity],
                                longitudMaxima: 100,
                              ),
                              _campo(
                                campo: 'contrasena',
                                controller: contrasenaController,
                                etiqueta: 'Contraseña',
                                icono: Icons.lock_outline_rounded,
                                validator: _validarContrasena,
                                esContrasena: true,
                                oculto: ocultarPassword,
                                cambiarVisibilidad: () => setState(() {
                                  ocultarPassword = !ocultarPassword;
                                }),
                                autocompletar: const [AutofillHints.newPassword],
                                longitudMaxima: 72,
                              ),
                              Container(
                                margin: const EdgeInsets.only(bottom: 16),
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: Colors.black.withValues(alpha: .22),
                                  borderRadius: BorderRadius.circular(13),
                                  border: Border.all(
                                    color: Colors.white.withValues(alpha: .11),
                                  ),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Para que tu contraseña sea aceptada:',
                                      style: TextStyle(
                                        color: Colors.white.withValues(alpha: .80),
                                        fontWeight: FontWeight.w700,
                                        fontSize: 12.5,
                                      ),
                                    ),
                                    const SizedBox(height: 9),
                                    _reglaContrasena(
                                      'Mínimo 8 caracteres (máximo 72)',
                                      contra.length >= 8 && contra.length <= 72,
                                    ),
                                    const SizedBox(height: 5),
                                    _reglaContrasena(
                                      'Al menos una letra',
                                      _contrasenaTieneLetra(contra),
                                    ),
                                    const SizedBox(height: 5),
                                    _reglaContrasena(
                                      'Al menos un número',
                                      _contrasenaTieneNumero(contra),
                                    ),
                                  ],
                                ),
                              ),
                              _campo(
                                campo: 'confirmar',
                                controller: confirmarController,
                                etiqueta: 'Confirmar contraseña',
                                icono: Icons.lock_reset_rounded,
                                validator: _validarConfirmar,
                                esContrasena: true,
                                oculto: ocultarConfirmar,
                                cambiarVisibilidad: () => setState(() {
                                  ocultarConfirmar = !ocultarConfirmar;
                                }),
                                autocompletar: const [AutofillHints.newPassword],
                                accion: TextInputAction.done,
                              ),
                              const SizedBox(height: 6),
                              SizedBox(
                                height: 52,
                                child: ElevatedButton(
                                  onPressed: cargando ? null : registrarUsuario,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: _dorado,
                                    foregroundColor: Colors.black,
                                    disabledBackgroundColor: _dorado.withValues(alpha: .45),
                                    elevation: 0,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(15),
                                    ),
                                  ),
                                  child: cargando
                                      ? const Row(
                                          mainAxisAlignment: MainAxisAlignment.center,
                                          children: [
                                            SizedBox(
                                              width: 20,
                                              height: 20,
                                              child: CircularProgressIndicator(
                                                color: Colors.black,
                                                strokeWidth: 2.3,
                                              ),
                                            ),
                                            SizedBox(width: 11),
                                            Text('REGISTRANDO...'),
                                          ],
                                        )
                                      : const Text(
                                          'CREAR CUENTA',
                                          style: TextStyle(
                                            fontSize: 15.5,
                                            fontWeight: FontWeight.w900,
                                          ),
                                        ),
                                ),
                              ),
                              const SizedBox(height: 14),
                              TextButton(
                                onPressed: cargando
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
                              const SizedBox(height: 4),
                              Text(
                                'Tu registro se confirma cuando el servidor responde correctamente. '
                                'Si algún dato no es aceptado, aquí te diremos por qué.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: .54),
                                  fontSize: 11.5,
                                  height: 1.4,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 15),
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
    );
  }
}
