import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum ModuleStatus { notStarted, inProgress, completed }

enum AssessmentKind { pretest, posttest }

class AssessmentResult {
  const AssessmentResult({
    required this.score,
    required this.total,
    required this.completedAt,
    required this.correctByModule,
    required this.totalByModule,
  });

  final int score;
  final int total;
  final DateTime completedAt;
  final Map<String, int> correctByModule;
  final Map<String, int> totalByModule;
}

class ModuleProgress {
  const ModuleProgress({required this.status, this.bestScore});

  final ModuleStatus status;
  final int? bestScore;
}

class LearningProgressController extends ChangeNotifier {
  LearningProgressController({
    Future<SharedPreferences> Function()? preferencesLoader,
  }) : _preferencesLoader = preferencesLoader ?? SharedPreferences.getInstance {
    _ready = _restore();
  }

  static const _storageKey = 'equilearn.learning_progress.v1';
  final Future<SharedPreferences> Function() _preferencesLoader;
  final Map<String, ModuleProgress> _modules = {};
  final Map<AssessmentKind, AssessmentResult> _assessmentResults = {};
  final Set<String> _readDemoSummaries = {};
  String? _lastOpenedModuleId;
  late final Future<void> _ready;
  Future<void> _saveQueue = Future<void>.value();

  String? get lastOpenedModuleId => _lastOpenedModuleId;

  AssessmentResult? assessmentResult(AssessmentKind kind) =>
      _assessmentResults[kind];

  bool hasReadDemoSummary(String videoId) =>
      _readDemoSummaries.contains(videoId);

  ModuleProgress forModule(String moduleId) =>
      _modules[moduleId] ??
      const ModuleProgress(status: ModuleStatus.notStarted);

  int get completedCount => _modules.values
      .where((progress) => progress.status == ModuleStatus.completed)
      .length;

  void startModule(String moduleId) {
    final existing = forModule(moduleId);
    final changed =
        _lastOpenedModuleId != moduleId ||
        existing.status == ModuleStatus.notStarted;
    if (!changed) return;
    _lastOpenedModuleId = moduleId;
    if (existing.status == ModuleStatus.notStarted) {
      _modules[moduleId] = const ModuleProgress(
        status: ModuleStatus.inProgress,
      );
    }
    notifyListeners();
    _scheduleSave();
  }

  void recordResult(String moduleId, int score) {
    final previous = forModule(moduleId);
    final bestScore = previous.bestScore == null || score > previous.bestScore!
        ? score
        : previous.bestScore!;
    _modules[moduleId] = ModuleProgress(
      status: ModuleStatus.completed,
      bestScore: bestScore,
    );
    _lastOpenedModuleId = moduleId;
    notifyListeners();
    _scheduleSave();
  }

  void recordAssessment({
    required AssessmentKind kind,
    required int score,
    required int total,
    required Map<String, int> correctByModule,
    required Map<String, int> totalByModule,
  }) {
    _assessmentResults[kind] = AssessmentResult(
      score: score,
      total: total,
      completedAt: DateTime.now(),
      correctByModule: Map.unmodifiable(correctByModule),
      totalByModule: Map.unmodifiable(totalByModule),
    );
    notifyListeners();
    _scheduleSave();
  }

  void markDemoSummaryRead(String videoId) {
    if (!_readDemoSummaries.add(videoId)) return;
    notifyListeners();
    _scheduleSave();
  }

  Future<void> _restore() async {
    try {
      final preferences = await _preferencesLoader();
      final raw = preferences.getString(_storageKey);
      if (raw == null) return;
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return;

      final lastOpened = decoded['lastOpenedModuleId'];
      if (lastOpened is String && lastOpened.isNotEmpty) {
        _lastOpenedModuleId = lastOpened;
      }

      final savedModules = decoded['modules'];
      if (savedModules is Map<String, dynamic>) {
        for (final entry in savedModules.entries) {
          final value = entry.value;
          if (value is! Map<String, dynamic>) continue;
          ModuleStatus? status;
          for (final candidate in ModuleStatus.values) {
            if (candidate.name == value['status']) {
              status = candidate;
              break;
            }
          }
          final parsedStatus = status;
          if (parsedStatus == null) continue;
          final score = value['bestScore'];
          _modules.putIfAbsent(
            entry.key,
            () => ModuleProgress(
              status: parsedStatus,
              bestScore: score is int ? score : null,
            ),
          );
        }
      }

      final savedAssessments = decoded['assessments'];
      if (savedAssessments is Map<String, dynamic>) {
        for (final kind in AssessmentKind.values) {
          final value = savedAssessments[kind.name];
          if (value is! Map<String, dynamic>) continue;
          final completedAt = DateTime.tryParse('${value['completedAt']}');
          if (completedAt == null) continue;
          final correct = _readIntMap(value['correctByModule']);
          final totals = _readIntMap(value['totalByModule']);
          _assessmentResults.putIfAbsent(
            kind,
            () => AssessmentResult(
              score: value['score'] is int ? value['score'] as int : 0,
              total: value['total'] is int ? value['total'] as int : 0,
              completedAt: completedAt,
              correctByModule: Map.unmodifiable(correct),
              totalByModule: Map.unmodifiable(totals),
            ),
          );
        }
      }

      final summaries = decoded['readDemoSummaries'];
      if (summaries is List) {
        _readDemoSummaries.addAll(summaries.whereType<String>());
      }
      notifyListeners();
    } catch (_) {
      // Corrupt or unavailable local data should not prevent learning.
    }
  }

  Map<String, int> _readIntMap(Object? value) {
    if (value is! Map<String, dynamic>) return {};
    return {
      for (final entry in value.entries)
        if (entry.value is int) entry.key: entry.value as int,
    };
  }

  void _scheduleSave() {
    _saveQueue = _saveQueue
        .then((_) async {
          await _ready;
          final preferences = await _preferencesLoader();
          final payload = {
            'lastOpenedModuleId': _lastOpenedModuleId,
            'modules': {
              for (final entry in _modules.entries)
                entry.key: {
                  'status': entry.value.status.name,
                  'bestScore': entry.value.bestScore,
                },
            },
            'assessments': {
              for (final entry in _assessmentResults.entries)
                entry.key.name: {
                  'score': entry.value.score,
                  'total': entry.value.total,
                  'completedAt': entry.value.completedAt.toIso8601String(),
                  'correctByModule': entry.value.correctByModule,
                  'totalByModule': entry.value.totalByModule,
                },
            },
            'readDemoSummaries': _readDemoSummaries.toList(),
          };
          await preferences.setString(_storageKey, jsonEncode(payload));
        })
        .catchError((Object _) {
          // A storage failure must not interrupt the current learning session.
        });
  }
}
