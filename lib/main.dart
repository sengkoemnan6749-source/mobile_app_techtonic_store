import 'dart:async';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'app.dart';
import 'state/app_state.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  final hasSeenSplash = prefs.getBool(StoreState.kHasSeenSplashKey) ?? false;
  if (!hasSeenSplash) {
    await prefs.setBool(StoreState.kHasSeenSplashKey, true);
  }
  final storeState = StoreState();
  await storeState.initLocal(prefs: prefs);
  if (hasSeenSplash) {
    unawaited(storeState.init());
  }
  runApp(TechTonicApp(storeState: storeState, showSplash: !hasSeenSplash));
}
