import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LegalChromeThemeController {
  LegalChromeThemeController._();

  static const String _key = 'legalLinkModoOscuro';

  static final ValueNotifier<bool> modoOscuro = ValueNotifier<bool>(false);

  static bool _inicializado = false;

  static Future<void> init() async {
    if (_inicializado) return;

    final prefs = await SharedPreferences.getInstance();
    modoOscuro.value = prefs.getBool(_key) ?? false;

    _inicializado = true;
  }

  static Future<void> cambiar(bool valor) async {
    if (modoOscuro.value == valor) return;

    modoOscuro.value = valor;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_key, valor);
  }

  static Future<void> alternar() async {
    await cambiar(!modoOscuro.value);
  }
}
