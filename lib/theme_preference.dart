import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
final themePreference = ValueNotifier<ThemeMode>(ThemeMode.system);
Future<void> loadTheme() async { final p=await SharedPreferences.getInstance(); final i=p.getInt('theme_mode')??0; themePreference.value=ThemeMode.values[i.clamp(0,2).toInt()]; }
Future<void> saveTheme(ThemeMode mode) async { themePreference.value=mode; final p=await SharedPreferences.getInstance(); await p.setInt('theme_mode',mode.index); }
