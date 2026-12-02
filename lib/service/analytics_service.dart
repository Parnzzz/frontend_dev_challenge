import 'dart:async';

import 'package:get/get.dart';

import '../util/log_service.dart';
import 'fake_api_service.dart';

class AnalyticsEvent {
  final String name;
  final Map<String, dynamic> properties;
  final DateTime at;

  AnalyticsEvent(this.name, this.properties) : at = DateTime.now();

  Map<String, dynamic> toJson() => {
        'name': name,
        'properties': properties,
        'at': at.toIso8601String(),
      };
}

/// In-memory analytics sink. Events are visible on the debug screen
/// (overflow menu on Home -> "Analytics debug") and in the console.
///
/// The "Impression tracking" feature task builds on top of this service.
class AnalyticsService extends GetxService {
  final FakeApiService api;

  AnalyticsService({required this.api});

  final events = <AnalyticsEvent>[].obs;

  final Set<int> _impressedDealIds = {};

  final Map<int, Timer> _visibilityTimers = {};

  final List<Map<String, dynamic>> _pendingEvents = [];
  Timer? _flushTimer;

  bool _isSending = false;
  bool _flushRequested = false;

  final Map<int, Map<String, dynamic>> _visibilityMetadata = {};

  void logEvent(String name, [Map<String, dynamic> properties = const {}]) {
    final event = AnalyticsEvent(name, properties);
    events.add(event);
    LogService.log('analytics: $name $properties');
  }

  void updateVisibility({
    required int dealId,
    required double visibleFraction,
    required String source,
    required int position,
  }) {
    if (_impressedDealIds.contains(dealId)) return;

    if (visibleFraction >= 0.5) {

      if (_visibilityTimers.containsKey(dealId)) return;

      _visibilityMetadata[dealId] = {
        'source': source,
        'position': position,
      };

      _visibilityTimers[dealId] = Timer(
        const Duration(seconds: 1),
            () {
          _visibilityTimers.remove(dealId);

          if (_impressedDealIds.contains(dealId)) return;

          final metadata = _visibilityMetadata.remove(dealId);
          if (metadata == null) return;

          _impressedDealIds.add(dealId);

          final event = AnalyticsEvent('deal_impression', {
            'deal_id': dealId,
            'source': metadata['source'],
            'position': metadata['position'],
          });

          events.add(event);
          LogService.log(
            'analytics: deal_impression ${event.properties}',
          );

          _enqueueEvent(event.toJson());
        },
      );
    } else {
      _visibilityTimers.remove(dealId)?.cancel();
      _visibilityMetadata.remove(dealId);
    }
  }

  void _enqueueEvent(Map<String, dynamic> event) {
    final isFirstEvent = _pendingEvents.isEmpty;

    _pendingEvents.add(event);

    if (isFirstEvent) {
      _startFlushTimer();
    }

    if (_pendingEvents.length >= 10) {
      unawaited(_flushEvents());
    }
  }

  void _startFlushTimer() {
    _flushTimer?.cancel();

    _flushTimer = Timer(
      const Duration(seconds: 15),
          () {
        _flushTimer = null;
        unawaited(_flushEvents());
      },
    );
  }

  Future<void> _flushEvents() async {
    if (_isSending) {
      _flushRequested = true;
      return;
    }

    if (_pendingEvents.isEmpty) return;

    _flushTimer?.cancel();
    _flushTimer = null;

    _isSending = true;
    _flushRequested = false;

    final batch = List<Map<String, dynamic>>.from(_pendingEvents);
    _pendingEvents.clear();

    try {
      await api.sendAnalyticsBatch(batch);
    } catch (e) {
      _pendingEvents.insertAll(0, batch);
      LogService.error('analytics batch failed', e);
    } finally {
      _isSending = false;

      if (_pendingEvents.isNotEmpty) {
        if (_pendingEvents.length >= 10 || _flushRequested) {
          unawaited(_flushEvents());
        } else if (_flushTimer == null) {
          _startFlushTimer();
        }
      }
    }
  }

  @override
  void onClose() {
    for (final timer in _visibilityTimers.values) {
      timer.cancel();
    }

    _visibilityTimers.clear();
    _visibilityMetadata.clear();
    _flushTimer?.cancel();

    super.onClose();
  }
}
