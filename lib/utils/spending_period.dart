import 'package:flutter/material.dart';

/// Preset time windows used by the reports dashboard and the transaction list.
enum SpendingPeriod { week, month, threeMonths, year, all, custom }

extension SpendingPeriodX on SpendingPeriod {
  String get label {
    switch (this) {
      case SpendingPeriod.week:
        return 'This week';
      case SpendingPeriod.month:
        return 'This month';
      case SpendingPeriod.threeMonths:
        return '3 months';
      case SpendingPeriod.year:
        return 'This year';
      case SpendingPeriod.all:
        return 'All time';
      case SpendingPeriod.custom:
        return 'Custom';
    }
  }

  String get shortLabel {
    switch (this) {
      case SpendingPeriod.week:
        return 'Week';
      case SpendingPeriod.month:
        return 'Month';
      case SpendingPeriod.threeMonths:
        return '3M';
      case SpendingPeriod.year:
        return 'Year';
      case SpendingPeriod.all:
        return 'All';
      case SpendingPeriod.custom:
        return 'Custom';
    }
  }

  /// The [start, end] window for this preset, anchored to [now].
  /// Returns null bounds for [all] (no limit).
  DateTimeRange? range([DateTime? now]) {
    final today = now ?? DateTime.now();
    final endOfDay = DateTime(today.year, today.month, today.day, 23, 59, 59);
    switch (this) {
      case SpendingPeriod.week:
        final start = DateTime(today.year, today.month, today.day)
            .subtract(Duration(days: today.weekday - 1));
        return DateTimeRange(start: start, end: endOfDay);
      case SpendingPeriod.month:
        return DateTimeRange(
            start: DateTime(today.year, today.month, 1), end: endOfDay);
      case SpendingPeriod.threeMonths:
        return DateTimeRange(
            start: DateTime(today.year, today.month - 2, 1), end: endOfDay);
      case SpendingPeriod.year:
        return DateTimeRange(
            start: DateTime(today.year, 1, 1), end: endOfDay);
      case SpendingPeriod.all:
      case SpendingPeriod.custom:
        return null;
    }
  }
}
