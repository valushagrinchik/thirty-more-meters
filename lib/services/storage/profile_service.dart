import 'package:flutter/foundation.dart';
import 'package:thirty_more_meters/services/storage/save_service.dart';

/// Pet profile (name + birth date), persisted in the DB `settings` table.
class ProfileService {
  static const String _petNameKey = 'pet_name';
  static const String _birthDateKey = 'pet_birth_date';

  static final ProfileService _instance = ProfileService._internal();
  factory ProfileService() => _instance;

  final petName = ValueNotifier<String>('');
  final birthDate = ValueNotifier<DateTime?>(null);

  ProfileService._internal() {
    _load();
  }

  Future<void> _load() async {
    petName.value = await SaveService.getSetting(_petNameKey) ?? '';
    final iso = await SaveService.getSetting(_birthDateKey);
    birthDate.value = iso == null ? null : DateTime.tryParse(iso);
  }

  Future<void> setPetName(String name) async {
    petName.value = name;
    await SaveService.setSetting(_petNameKey, name);
  }

  Future<void> setBirthDate(DateTime? date) async {
    birthDate.value = date;
    if (date != null) {
      await SaveService.setSetting(_birthDateKey, date.toIso8601String());
    }
  }
}
