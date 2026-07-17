import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class LanguageNotifier extends StateNotifier<Locale> {
  LanguageNotifier() : super(const Locale('en'));

  String get languageCode => state.languageCode;
  String get currentCode => state.languageCode;

  void setLanguage(String code) {
    state = Locale(code);
  }
}

final languageProvider = StateNotifierProvider<LanguageNotifier, Locale>((ref) => LanguageNotifier());