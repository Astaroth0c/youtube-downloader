library;

import 'package:flutter/foundation.dart';

import '../data/storage/app_settings_store.dart';
import '../domain/models.dart';

class SettingsController extends ChangeNotifier {
  final AppSettingsStore _store;
  AppSettings _value;

  SettingsController(this._store, this._value);

  AppSettings get value => _value;

  Future<void> update(AppSettings settings) async {
    _value = settings;
    notifyListeners();
    await _store.save(settings);
  }
}
