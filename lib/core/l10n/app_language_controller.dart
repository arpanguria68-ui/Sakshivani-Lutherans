import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/local/local_storage_service.dart';
import 'app_strings.dart';

class AppLanguageController extends StateNotifier<AppLanguage> {
  AppLanguageController(this._storage) : super(AppLanguage.hi);

  final LocalStorageService _storage;

  Future<void> load() async {
    final String? saved = await _storage.getAppLanguage();
    state = saved == 'en' ? AppLanguage.en : AppLanguage.hi;
  }

  Future<void> setLanguage(AppLanguage language) async {
    if (state == language) return;
    state = language;
    await _storage.setAppLanguage(language.name);
  }

  Future<void> toggle() {
    return setLanguage(state == AppLanguage.hi ? AppLanguage.en : AppLanguage.hi);
  }
}
