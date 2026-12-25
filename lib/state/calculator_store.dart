import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/calculation.dart';

/// Sort options for the History screen (Task 7 extension).
enum HistorySortOrder {
  newestFirst('Newest first'),
  oldestFirst('Oldest first'),
  resultHighToLow('Result: High → Low'),
  resultLowToHigh('Result: Low → High');

  const HistorySortOrder(this.label);
  final String label;
}

/// Action returned from DetailScreen via Navigator.pop (Task 5 & 6).
enum DetailActionType { delete, reuse }

class DetailScreenResult {
  const DetailScreenResult.reuse(this.calculation)
      : action = DetailActionType.reuse,
        deletedId = null;

  const DetailScreenResult.delete(this.deletedId)
      : action = DetailActionType.delete,
        calculation = null;

  final DetailActionType action;
  final Calculation? calculation;
  final String? deletedId;
}

/// Summary statistics computed from calculation history (Task 7 extension).
class HistoryStatistics {
  const HistoryStatistics({
    required this.totalCount,
    required this.averageResult,
    required this.minResult,
    required this.maxResult,
    required this.mostUsedOperation,
  });

  final int totalCount;
  final double? averageResult;
  final double? minResult;
  final double? maxResult;
  final MathOperation? mostUsedOperation;
}

/// Single source of truth for calculation history and app preferences (Task 6).
/// Persists history and dark mode preference across restarts via SharedPreferences (Task 7).
class CalculatorStore extends ChangeNotifier {
  CalculatorStore({this.enablePersistence = true});

  static const String _historyStorageKey = 'smart_calculator_history_v1';
  static const String _darkModeStorageKey = 'smart_calculator_dark_mode_v1';

  final bool enablePersistence;
  final List<Calculation> _history = [];
  ThemeMode _themeMode = ThemeMode.light;

  List<Calculation> get history => List.unmodifiable(_history);
  ThemeMode get themeMode => _themeMode;
  bool get isDarkMode => _themeMode == ThemeMode.dark;

  /// Loads persisted history and theme preference on startup.
  Future<void> load() async {
    if (!enablePersistence) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedDarkMode = prefs.getBool(_darkModeStorageKey);
      if (savedDarkMode != null) {
        _themeMode = savedDarkMode ? ThemeMode.dark : ThemeMode.light;
      }

      final rawJson = prefs.getString(_historyStorageKey);
      if (rawJson != null && rawJson.isNotEmpty) {
        final decoded = jsonDecode(rawJson) as List<dynamic>;
        _history
          ..clear()
          ..addAll(
            decoded
                .whereType<Map<String, dynamic>>()
                .map(Calculation.fromJson),
          );
      }
      notifyListeners();
    } catch (_) {
      // Gracefully fall back to in-memory session history if storage fails.
    }
  }

  /// Appends a new valid calculation at the top of the shared history.
  void addCalculation(Calculation calculation) {
    _history.insert(0, calculation);
    notifyListeners();
    _persistHistory();
  }

  /// Deletes a single calculation by its unique [id] and synchronizes all screens.
  bool deleteCalculation(String id) {
    final index = _history.indexWhere((item) => item.id == id);
    if (index == -1) return false;
    _history.removeAt(index);
    notifyListeners();
    _persistHistory();
    return true;
  }

  /// Clears all calculations from shared history.
  void clearHistory() {
    if (_history.isEmpty) return;
    _history.clear();
    notifyListeners();
    _persistHistory();
  }

  /// Finds an actual calculation record by [id].
  Calculation? findById(String id) {
    for (final item in _history) {
      if (item.id == id) return item;
    }
    return null;
  }

  /// Toggles between Light and Dark themes (Task 7 extension).
  void toggleThemeMode() {
    _themeMode =
        _themeMode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
    notifyListeners();
    _persistTheme();
  }

  /// Filters and sorts history items for the History screen (Task 7 extension).
  List<Calculation> queryHistory({
    String searchQuery = '',
    MathOperation? filterOperation,
    HistorySortOrder sortOrder = HistorySortOrder.newestFirst,
  }) {
    final normalizedQuery = searchQuery.trim().toLowerCase();
    final filtered = _history.where((item) {
      if (filterOperation != null && item.operation != filterOperation) {
        return false;
      }
      if (normalizedQuery.isEmpty) return true;
      return item.fullEquation.toLowerCase().contains(normalizedQuery) ||
          item.operation.label.toLowerCase().contains(normalizedQuery) ||
          item.operation.symbol.toLowerCase().contains(normalizedQuery);
    }).toList();

    switch (sortOrder) {
      case HistorySortOrder.newestFirst:
        filtered.sort((a, b) => b.timestamp.compareTo(a.timestamp));
      case HistorySortOrder.oldestFirst:
        filtered.sort((a, b) => a.timestamp.compareTo(b.timestamp));
      case HistorySortOrder.resultHighToLow:
        filtered.sort((a, b) => b.result.compareTo(a.result));
      case HistorySortOrder.resultLowToHigh:
        filtered.sort((a, b) => a.result.compareTo(b.result));
    }
    return filtered;
  }

  /// Computes aggregate statistics across history (Task 7 extension).
  HistoryStatistics computeStatistics([List<Calculation>? items]) {
    final source = items ?? _history;
    if (source.isEmpty) {
      return const HistoryStatistics(
        totalCount: 0,
        averageResult: null,
        minResult: null,
        maxResult: null,
        mostUsedOperation: null,
      );
    }

    var sum = 0.0;
    var minVal = source.first.result;
    var maxVal = source.first.result;
    final counts = <MathOperation, int>{};

    for (final item in source) {
      sum += item.result;
      if (item.result < minVal) minVal = item.result;
      if (item.result > maxVal) maxVal = item.result;
      counts[item.operation] = (counts[item.operation] ?? 0) + 1;
    }

    MathOperation? topOp;
    var topCount = -1;
    for (final entry in counts.entries) {
      if (entry.value > topCount) {
        topCount = entry.value;
        topOp = entry.key;
      }
    }

    return HistoryStatistics(
      totalCount: source.length,
      averageResult: sum / source.length,
      minResult: minVal,
      maxResult: maxVal,
      mostUsedOperation: topOp,
    );
  }

  Future<void> _persistHistory() async {
    if (!enablePersistence) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final encoded = jsonEncode(_history.map((e) => e.toJson()).toList());
      await prefs.setString(_historyStorageKey, encoded);
    } catch (_) {
      // Ignore persistence errors so UI remains responsive.
    }
  }

  Future<void> _persistTheme() async {
    if (!enablePersistence) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_darkModeStorageKey, isDarkMode);
    } catch (_) {
      // Ignore persistence errors.
    }
  }
}
