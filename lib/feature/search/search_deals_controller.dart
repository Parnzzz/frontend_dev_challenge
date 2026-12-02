import 'package:get/get.dart';

import '../../model/deal_model.dart';
import '../../repository/deal_repo.dart';
import '../../util/log_service.dart';

class SearchDealsController extends GetxController {
  final DealRepo dealRepo;

  SearchDealsController({required this.dealRepo});

  final results = <DealModel>[].obs;
  final isLoading = false.obs;
  final hasSearched = false.obs;

  late Worker _searchWorker;
  final searchText = ''.obs;
  int _searchRequestId = 0;

  @override
  void onInit() {
    super.onInit();

    _searchWorker = debounce(
      searchText,
          (query) {
        onQueryChanged(query);
      },
      time: const Duration(milliseconds: 300),
    );
  }

  void onQueryChanged(String query) {
    _search(query);
  }

  Future<void> _search(String query) async {
    final requestId = ++_searchRequestId;

    if (query.trim().isEmpty) {
      results.clear();
      hasSearched.value = false;
      isLoading.value = false;
      return;
    }
    isLoading.value = true;
    hasSearched.value = true;
    try {
      final found = await dealRepo.search(query);

      if (requestId != _searchRequestId) return;
      results.assignAll(found);
    } catch (e) {
      if (requestId != _searchRequestId) return;
      LogService.error('search failed', e);
    } finally {

      isLoading.value = false;

    }
  }

  @override
  void onClose() {
    _searchWorker.dispose();
    super.onClose();
  }
}
