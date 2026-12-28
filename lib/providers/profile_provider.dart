import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ProfileProvider extends ChangeNotifier {
  static const fields = [
    'name',
    'age',
    'gender',
    'height',
    'weight',
    'blood',
    'conditions',
    'allergies',
    'medications',
    'ecName',
    'ecPhone',
    'ecRelation',
  ];

  SharedPreferences? _prefs;
  Future<void>? _loadFuture;

  bool _initialized = false;
  bool _disposed = false;

  final Map<String, String> data = {
    for (final field in fields) field: '',
  };

  bool darkMode = false;
  bool notifications = true;
  int stepGoal = 8000;

  bool get isInitialized => _initialized;

  String get name {
    final value = data['name']?.trim() ?? '';
    return value.isEmpty ? 'there' : value;
  }

  Future<void> load() {
    if (_initialized || _disposed) {
      return Future.value();
    }

    return _loadFuture ??= _loadPreferences();
  }

  Future<void> _loadPreferences() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      if (_disposed) return;

      _prefs = prefs;

      for (final field in fields) {
        data[field] = prefs.getString(field) ?? '';
      }

      darkMode = prefs.getBool('darkMode') ?? false;
      notifications = prefs.getBool('notifications') ?? true;
      stepGoal = prefs.getInt('stepGoal') ?? 8000;

      _initialized = true;

      _safeNotify();
    } finally {
      _loadFuture = null;
    }
  }

  Future<SharedPreferences> _getPreferences() async {
    await load();

    if (_disposed || _prefs == null) {
      throw StateError('ProfileProvider is unavailable.');
    }

    return _prefs!;
  }

  Future<void> setField(String key, String value) async {
    final prefs = await _getPreferences();
    final updatedValue = value.trim();

    if (data[key] == updatedValue) return;

    data[key] = updatedValue;

    _safeNotify();

    await prefs.setString(key, updatedValue);
  }

  Future<void> setDark(bool value) async {
    final prefs = await _getPreferences();

    if (darkMode == value) return;

    darkMode = value;

    _safeNotify();

    await prefs.setBool('darkMode', value);
  }

  Future<void> setNotifications(bool value) async {
    final prefs = await _getPreferences();

    if (notifications == value) return;

    notifications = value;

    _safeNotify();

    await prefs.setBool('notifications', value);
  }

  Future<void> setStepGoal(int value) async {
    final prefs = await _getPreferences();

    if (stepGoal == value) return;

    stepGoal = value;

    _safeNotify();

    await prefs.setInt('stepGoal', value);
  }

  Future<void> clearAll() async {
    final prefs = await _getPreferences();

    await Future.wait([
      for (final field in fields) prefs.remove(field),
      prefs.remove('darkMode'),
      prefs.remove('notifications'),
      prefs.remove('stepGoal'),
    ]);

    if (_disposed) return;

    for (final field in fields) {
      data[field] = '';
    }

    darkMode = false;
    notifications = true;
    stepGoal = 8000;

    _safeNotify();
  }

  void _safeNotify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}