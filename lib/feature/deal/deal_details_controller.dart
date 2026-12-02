import 'dart:async';

import 'package:get/get.dart';

import '../../model/deal_model.dart';
import '../../repository/deal_repo.dart';
import '../../service/analytics_service.dart';
import '../../service/cart_service.dart';
import '../../util/log_service.dart';

class DealDetailsController extends GetxController {
  final DealRepo dealRepo;
  final CartService cartService;
  final AnalyticsService analytics;

  DealDetailsController({
    required this.dealRepo,
    required this.cartService,
    required this.analytics,
  });

  //late final DealModel deal;

  final Rxn<DealModel> _deal = Rxn<DealModel>();
  DealModel? get deal => _deal.value;

  final _quantityLeft = RxnInt();

  int? get quantityLeft => _quantityLeft.value;

  late Worker _cartWorker;

  final isLoading = true.obs;
  final loadError = RxnString();

  final isExpired = false.obs;

  @override
  void onInit() {
    super.onInit();
    // deal = Get.arguments as DealModel;
    // _quantityLeft.value = deal.quantityLeft;
    /* analytics.logEvent('deal_details_view', {
      'deal_id': deal.id,
      'source': Get.parameters['source'] ?? 'unknown',
    });*/
    // Whenever the cart changes, re-check this deal's remaining stock so the
    // details screen never shows stale availability.
    // ever(cartService.itemCount, (_) => _recheckAvailability());

    _cartWorker = ever(cartService.itemCount, (_) {
      if (!isLoading.value && loadError.value == null) {
        _recheckAvailability();
      }
    });
    unawaited(_initializeDeal());
  }

  Future<void> _initializeDeal() async {
    try {
      final arguments = Get.arguments;

      if (arguments is DealModel) {
        _deal.value = arguments;
      } else {
        final id = int.tryParse(Get.parameters['id'] ?? '');

        if (id == null) {
          throw FormatException('Invalid or missing deal ID');
        }

        _deal.value = await dealRepo.fetchById(id);

      }

      _quantityLeft.value = _deal.value!.quantityLeft;

      analytics.logEvent('deal_details_view', {
        'deal_id': _deal.value!.id,
        'source': Get.parameters['source'] ?? 'unknown',
      });
    } catch (e) {
      loadError.value = e.toString();
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> _recheckAvailability() async {
    LogService.log('re-checking availability for deal ${_deal.value!.id}');
    final fresh = await dealRepo.fetchById(_deal.value!.id);
    _quantityLeft.value = fresh.quantityLeft;
  }

  void addToCart() {
    if (isExpired.value) return;
    cartService.add(_deal.value!);
    Get.snackbar(
      'Added to bag',
      '${_deal.value!.name} — pick up ${_deal.value!.pickupWindow.label}',
      snackPosition: SnackPosition.BOTTOM,
      duration: const Duration(seconds: 2),
    );
  }

  void onExpired(){
    isExpired.value = true;
  }

  @override
  void onClose() {
    _cartWorker.dispose();
    super.onClose();
  }
}
