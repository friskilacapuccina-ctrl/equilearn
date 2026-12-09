import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum LearningSupport {
  readAloud,
  automaticGreeting,
  largeText,
  highContrast,
  stepByStep,
  largeTargets,
}

class LearningPreferencesController extends ChangeNotifier {
  LearningPreferencesController({
    Future<SharedPreferences> Function()? preferencesLoader,
  }) : _preferencesLoader = preferencesLoader ?? SharedPreferences.getInstance {
    _restoreFuture = _restore();
  }

  final Future<SharedPreferences> Function() _preferencesLoader;
  late final Future<void> _restoreFuture;
  final Map<LearningSupport, bool> _values = {
    for (final support in LearningSupport.values)
      support: support != LearningSupport.largeText,
  };
  final Set<LearningSupport> _changedWhileRestoring = {};
  String? _voiceName;

  bool get readAloud => _values[LearningSupport.readAloud]!;
  bool get automaticGreeting => _values[LearningSupport.automaticGreeting]!;
  bool get largeText => _values[LearningSupport.largeText]!;
  bool get highContrast => _values[LearningSupport.highContrast]!;
  bool get stepByStep => _values[LearningSupport.stepByStep]!;
  bool get largeTargets => _values[LearningSupport.largeTargets]!;
  String? get voiceName => _voiceName;
  Future<void> get ready => _restoreFuture;

  Future<void> setVoiceName(String? name) async {
    _voiceName = name;
    notifyListeners();
    try {
      final preferences = await _preferencesLoader();
      if (name == null) {
        await preferences.remove('equilearn.voice.name.v1');
      } else {
        await preferences.setString('equilearn.voice.name.v1', name);
      }
    } catch (_) {}
  }

  Future<void> _restore() async {
    try {
      final preferences = await _preferencesLoader();
      _voiceName = preferences.getString('equilearn.voice.name.v1');
      for (final support in LearningSupport.values) {
        if (!_changedWhileRestoring.contains(support)) {
          _values[support] =
              preferences.getBool(_key(support)) ??
              (support != LearningSupport.largeText);
        }
      }
      notifyListeners();
    } catch (_) {
      // Learning stays usable if local preferences are unavailable.
    }
  }

  Future<void> setEnabled(LearningSupport support, bool enabled) async {
    _changedWhileRestoring.add(support);
    _values[support] = enabled;
    notifyListeners();
    try {
      final preferences = await _preferencesLoader();
      await preferences.setBool(_key(support), enabled);
    } catch (_) {
      // Apply the preference for this session even if saving fails.
    }
  }

  // Versioned keys ensure a prior build's opt-in defaults do not leave blind
  // learners without audio on their first run after this accessibility update.
  String _key(LearningSupport support) =>
      'equilearn.support.v2.${support.name}';
}
