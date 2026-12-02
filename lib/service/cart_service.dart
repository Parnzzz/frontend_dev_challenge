import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../model/cart_item_model.dart';
import '../model/deal_model.dart';
import '../util/log_service.dart';

/// App-wide cart. Lives for the whole session.
///
/// NOTE: the starter cart is purely local — it does not reserve stock on the
/// backend. See the "Reservations" feature task in PROBLEM.md.
class CartService extends GetxService with WidgetsBindingObserver {
  final items = <CartItemModel>[].obs;
  final itemCount = 0.obs;
  Timer? _expiryTimer;

  @override
  void onInit() {
    super.onInit();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _removeExpiredDeals();
    }
  }

  bool _isExpired(DealModel deal) {
    final endsAt = deal.flashSaleEndsAt;

    return endsAt != null && !endsAt.isAfter(DateTime.now());
  }

  void add(DealModel deal) {
    if (_isExpired(deal)) {
      Get.snackbar(
        'Deal expired',
        'This deal is no longer available.',
        snackPosition: SnackPosition.BOTTOM,
      );
      return;
    }

    final existing = items.firstWhereOrNull((i) => i.deal.id == deal.id);
    if (existing != null) {
      if (existing.quantity >= deal.quantityLeft) {
        LogService.log('cart: cannot add more of deal ${deal.id}');
        return;
      }
      existing.quantity++;
      items.refresh();
    } else {
      items.add(CartItemModel(deal: deal));
    }
    _recount();
    _scheduleExpiryCheck();
  }

  void decrement(int dealId) {
    final existing = items.firstWhereOrNull((i) => i.deal.id == dealId);
    if (existing == null) return;
    existing.quantity--;
    if (existing.quantity <= 0) {
      items.removeWhere((i) => i.deal.id == dealId);
    } else {
      items.refresh();
    }
    _recount();
    _scheduleExpiryCheck();
  }

  void remove(int dealId) {
    items.removeWhere((i) => i.deal.id == dealId);
    _recount();
    _scheduleExpiryCheck();
  }

  void clear() {
    items.clear();
    _recount();
    _scheduleExpiryCheck();
  }

  num get total => items.fold(0, (sum, i) => sum + i.lineTotal);

  void _recount() {
    itemCount.value = items.fold(0, (sum, i) => sum + i.quantity);
  }

  void _scheduleExpiryCheck() {
    _expiryTimer?.cancel();

    final now = DateTime.now();

    final expiryDates = items.map((item) => item.deal.flashSaleEndsAt).whereType<DateTime>().where((date) => date.isAfter(now)).toList();

    if (expiryDates.isEmpty) return;

    expiryDates.sort();

    final nextExpiry = expiryDates.first;
    final delay = nextExpiry.difference(now);

    _expiryTimer = Timer(delay, _removeExpiredDeals);
  }

  void _removeExpiredDeals() {
    final expiredItems = items.where((item) => _isExpired(item.deal)).toList();

    if (expiredItems.isNotEmpty) {
      final expiredIds = expiredItems.map((item) => item.deal.id).toSet();

      items.removeWhere(
            (item) => expiredIds.contains(item.deal.id),
      );

      _recount();

      Get.snackbar(
        'Deal expired',
        '${expiredItems.length} expired deal(s) removed from your bag.',
        snackPosition: SnackPosition.BOTTOM,
        duration: const Duration(seconds: 3),
      );
    }

    _scheduleExpiryCheck();
  }

  @override
  void onClose() {
    _expiryTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.onClose();
  }
}
