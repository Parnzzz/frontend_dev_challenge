import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

import '../../model/deal_model.dart';
import '../../repository/deal_repo.dart';
import '../../util/log_service.dart';

class HomeController extends GetxController {
  final DealRepo dealRepo;

  HomeController({required this.dealRepo});

  final deals = <DealModel>[].obs;
  final flashDeals = <DealModel>[].obs;
  final isLoading = true.obs;
  final todayOnly = false.obs;



  final scrollOffset = 0.0.obs;

  final showAppBarShadow = false.obs;
  final showScrollToTop = false.obs;

  final scrollController = ScrollController();
  final refreshController = RefreshController();

  int _page = 1;
  int _totalPages = 1;
  bool _isFetchingMore = false;

  int _generation = 0;
  bool _isRefreshing = false;

  bool get hasMore => _page < _totalPages;


  List<DealModel> get visibleDeals => todayOnly.value ? deals.where((d) => d.pickupWindow.isToday).toList() : deals.toList();

  @override
  void onInit() {
    super.onInit();
    scrollController.addListener(_onScroll);
    _initialLoad();
  }

  void _onScroll() {
    // scrollOffset.value = scrollController.offset;
    final offset = scrollController.offset;

    final shouldShowShadow = offset > 4;
    final shouldShowButton = offset > 800;

    if (showAppBarShadow.value != shouldShowShadow) {
      showAppBarShadow.value = shouldShowShadow;
    }

    if (showScrollToTop.value != shouldShowButton) {
      showScrollToTop.value = shouldShowButton;
    }
  }

  Future<void> _initialLoad() async {
    isLoading.value = true;
    try {
      await Future.wait([refreshDeals(), _loadFlashDeals()]);
    } catch (e) {
      LogService.error('initial load failed', e);
    }
    isLoading.value = false;
  }

  Future<void> _loadFlashDeals() async {
    flashDeals.assignAll(await dealRepo.fetchFlashDeals());
  }

  Future<void> refreshDeals() async {
    final generation = ++_generation;

    _isRefreshing = true;

    _page = 1;
    try {

      final res = await dealRepo.fetchDeals(page: 1);
      if (generation != _generation) return;
      _totalPages = res.totalPages;
      deals.assignAll(res.items);

      refreshController.refreshCompleted();

    } catch (e) {

      if (generation != _generation) return;

      LogService.error('refresh failed', e);

      refreshController.refreshFailed();
    } finally {
      if (generation == _generation) {
        _isRefreshing = false;
      }
    }
  }

  Future<void> loadMore() async {
    if (_isFetchingMore || !_isRefreshing) return;

    if (!hasMore) {
      refreshController.loadNoData();
      return;
    }

    _isFetchingMore = true;
    final generation = _generation;
    _page++;
    try {

      final res = await dealRepo.fetchDeals(page: _page);

      if (generation != _generation) return;

      _totalPages = res.totalPages;
      deals.addAll(res.items);


    } catch (e) {
      LogService.error('loadMore failed', e);
      _page--;
    } finally {
      _isFetchingMore = false;
      refreshController.loadComplete();
    }

  }

  void scrollToTop() {
    scrollController.animateTo(0, duration: const Duration(milliseconds: 400), curve: Curves.easeOut);
  }

  @override
  void onClose() {
    scrollController.dispose();
    refreshController.dispose();
    super.onClose();
  }
}
