import 'package:thirty_more_meters/services/storage/settings_service.dart';

/// Lightweight localization: English is the default, Russian is optional.
/// Read strings via [S.tr] — callers rebuild when
/// `SettingsService().languageCode` changes (MaterialApp is wrapped in a
/// ValueListenableBuilder).
class S {
  S._();

  static String get lang => SettingsService().languageCode.value;

  static String tr(String key, [Map<String, String>? params]) {
    var value = _strings[key]?[lang] ?? _strings[key]?['en'] ?? key;
    params?.forEach((k, v) => value = value.replaceAll('{$k}', v));
    return value;
  }

  static String pluralWalks(int count) {
    if (lang == 'ru') {
      final mod10 = count % 10;
      final mod100 = count % 100;
      if (mod10 == 1 && mod100 != 11) return 'прогулка';
      if (mod10 >= 2 && mod10 <= 4 && (mod100 < 12 || mod100 > 14)) {
        return 'прогулки';
      }
      return 'прогулок';
    }
    return count == 1 ? 'walk' : 'walks';
  }

  static String pluralPoints(int count) {
    if (lang == 'ru') {
      final mod10 = count % 10;
      final mod100 = count % 100;
      if (mod10 == 1 && mod100 != 11) return 'точка';
      if (mod10 >= 2 && mod10 <= 4 && (mod100 < 12 || mod100 > 14)) {
        return 'точки';
      }
      return 'точек';
    }
    return count == 1 ? 'point' : 'points';
  }

  static String formatGoal(int minutes) {
    final h = minutes ~/ 60;
    final m = minutes % 60;
    if (h > 0 && m > 0) return tr('goalHM', {'h': '$h', 'm': '$m'});
    if (h > 0) return tr('goalH', {'h': '$h'});
    return tr('goalM', {'m': '$m'});
  }

  static String formatDistance(double meters) {
    if (meters >= 1000) {
      return '${(meters / 1000).toStringAsFixed(2)} ${tr('unitKm')}';
    }
    return '${meters.toStringAsFixed(0)} ${tr('unitM')}';
  }

  static const Map<String, Map<String, String>> _strings = {
    // Navigation
    'navHome': {'en': 'Home', 'ru': 'Главная'},
    'navMap': {'en': 'Map', 'ru': 'Карта'},
    'navJourneys': {'en': 'Journeys', 'ru': 'Прогулки'},
    'navSettings': {'en': 'Settings', 'ru': 'Настройки'},

    // Common
    'save': {'en': 'Save', 'ru': 'Сохранить'},
    'cancel': {'en': 'Cancel', 'ru': 'Отмена'},
    'delete': {'en': 'Delete', 'ru': 'Удалить'},
    'edit': {'en': 'Edit', 'ru': 'Изменить'},
    'continueBtn': {'en': 'Continue', 'ru': 'Продолжить'},
    'discard': {'en': 'Discard', 'ru': 'Сбросить'},
    'clear': {'en': 'Clear', 'ru': 'Очистить'},
    'skip': {'en': 'Skip', 'ru': 'Пропустить'},
    'back': {'en': 'Back', 'ru': 'Назад'},
    'backToHome': {'en': 'Back to home', 'ru': 'На главную'},
    'hours': {'en': 'Hours', 'ru': 'Часы'},
    'minutes': {'en': 'Minutes', 'ru': 'Минуты'},

    // Units
    'unitKm': {'en': 'km', 'ru': 'км'},
    'unitM': {'en': 'm', 'ru': 'м'},
    'unitMinAbbr': {'en': 'min', 'ru': 'мин'},
    'goalHM': {'en': '{h} h {m} min', 'ru': '{h} ч {m} мин'},
    'goalH': {'en': '{h} h', 'ru': '{h} ч'},
    'goalM': {'en': '{m} min', 'ru': '{m} мин'},

    // Settings
    'settingsTitle': {'en': 'Settings', 'ru': 'Настройки'},
    'snapToRoads': {'en': 'Snap to roads', 'ru': 'Прилипать к дорогам'},
    'snapToRoadsSub': {
      'en': 'Keep path on pedestrian ways',
      'ru': 'Тянуть маршрут к пешеходным дорожкам',
    },
    'dailyGoal': {'en': 'Daily goal', 'ru': 'Цель на день'},
    'dailyGoalDialog': {
      'en': 'Daily goal, hours per day',
      'ru': 'Цель: часов в день',
    },
    'language': {'en': 'Language', 'ru': 'Язык'},
    'logs': {'en': 'Logs', 'ru': 'Логи'},
    'signOut': {'en': 'Sign out', 'ru': 'Выйти'},

    // Home
    'today': {'en': 'Today', 'ru': 'Сегодня'},
    'exploring': {'en': 'Exploring', 'ru': 'Исследования'},
    'routesFor': {'en': 'Routes for {date}', 'ru': 'Маршруты за {date}'},
    'vsAverage': {'en': 'vs avg', 'ru': 'от ср.'},
    'newRoute': {'en': 'new', 'ru': 'новый путь'},
    'toggleMap': {'en': 'Toggle base map', 'ru': 'Подложка карты'},
    'walking': {'en': 'Walking', 'ru': 'Прогулки'},
    'goal': {'en': 'Goal', 'ru': 'Цель'},
    'routesMap': {'en': 'Routes map', 'ru': 'Карта маршрутов'},
    'startWalk': {'en': 'Start a walk', 'ru': 'Начать прогулку'},
    'personalInfo': {'en': 'Personal info', 'ru': 'Питомец'},
    'petName': {'en': 'Name', 'ru': 'Кличка'},
    'birthDate': {'en': 'Birth date', 'ru': 'Дата рождения'},
    'age': {'en': 'Age', 'ru': 'Возраст'},
    'notSet': {'en': 'Not set', 'ru': 'Не указано'},
    'yearsAbbr': {'en': 'years', 'ru': 'г.'},
    'monthsAbbr': {'en': 'months', 'ru': 'мес.'},

    // Journeys map page
    'noJourneys': {
      'en': 'No saved journeys yet',
      'ru': 'Пока нет сохранённых прогулок',
    },
    'filterDay': {'en': 'Day', 'ru': 'День'},
    'filterWeek': {'en': 'Week', 'ru': 'Неделя'},
    'filterMonth': {'en': 'Month', 'ru': 'Месяц'},
    'filterAnyTime': {'en': 'Any time', 'ru': 'Любое время'},
    'filterMorning': {'en': 'Morning', 'ru': 'Утро'},
    'filterEvening': {'en': 'Evening', 'ru': 'Вечер'},
    'filters': {'en': 'Filters', 'ru': 'Фильтры'},
    'period': {'en': 'Period', 'ru': 'Период'},
    'timeOfDay': {'en': 'Time of day', 'ru': 'Время суток'},
    'focusRoutes': {'en': 'Focus routes', 'ru': 'Показать маршруты'},

    // All journeys page
    'allJourneys': {'en': 'All journeys', 'ru': 'Все прогулки'},
    'unknownDate': {'en': 'Unknown date', 'ru': 'Неизвестная дата'},

    // Journey detail
    'journey': {'en': 'Journey', 'ru': 'Прогулка'},
    'morningJourney': {'en': 'Morning journey', 'ru': 'Утренняя прогулка'},
    'daylightJourney': {'en': 'Daylight journey', 'ru': 'Дневная прогулка'},
    'eveningJourney': {'en': 'Evening journey', 'ru': 'Вечерняя прогулка'},
    'nightJourney': {'en': 'Night journey', 'ru': 'Ночная прогулка'},
    'distance': {'en': 'Distance', 'ru': 'Дистанция'},
    'speed': {'en': 'Speed', 'ru': 'Скорость'},
    'pts': {'en': 'pts', 'ru': 'точек'},

    // Tracking page
    'homePoint': {'en': 'Home point', 'ru': 'Домашняя точка'},
    'homePointExists': {
      'en': 'Home point is already set. What would you like to do?',
      'ru': 'Домашняя точка уже задана. Что вы хотите сделать?',
    },
    'updateToCurrent': {'en': 'Update to current', 'ru': 'Обновить на текущую'},
    'homePointCleared': {
      'en': 'Home point cleared',
      'ru': 'Домашняя точка удалена',
    },
    'couldNotGetLocation': {
      'en': 'Could not get current location',
      'ru': 'Не удалось получить текущее местоположение',
    },
    'homePointSet': {
      'en': 'Home point set',
      'ru': 'Домашняя точка установлена',
    },
    'journeySaved': {'en': 'Journey saved', 'ru': 'Прогулка сохранена'},
    'unsavedJourney': {'en': 'Unsaved Journey', 'ru': 'Незавершённая прогулка'},
    'unfinishedJourney': {
      'en': 'You have an unfinished journey of {min} min. Continue?',
      'ru': 'У вас есть незавершённая прогулка на {min} мин. Продолжить?',
    },
    'start': {'en': 'Start', 'ru': 'Старт'},
    'pause': {'en': 'Pause', 'ru': 'Пауза'},
    'stop': {'en': 'Stop', 'ru': 'Стоп'},
    'reset': {'en': 'Reset', 'ru': 'Сбросить'},
    'editSave': {'en': 'Edit/Save', 'ru': 'Правка/Сохр.'},
    'simulateRoute': {'en': 'Simulate route', 'ru': 'Симуляция маршрута'},
    'setHomePoint': {'en': 'Set home point', 'ru': 'Задать домашнюю точку'},
    'loadingBuildings': {
      'en': 'Loading buildings...',
      'ru': 'Загрузка зданий...',
    },
    'syntheticBuilding': {
      'en': 'No real buildings found, using a synthetic test building',
      'ru': 'Реальные здания не найдены, используется тестовое здание',
    },

    // Edit journey
    'marker': {'en': 'Marker', 'ru': 'Метка'},
    'editJourney': {'en': 'Edit Journey', 'ru': 'Изменить прогулку'},
    'saveJourney': {'en': 'Save Journey', 'ru': 'Сохранить прогулку'},
    'simplify': {'en': 'Simplify', 'ru': 'Упростить'},
    'addPointHint': {
      'en': 'Long press the blue line to add a point',
      'ru': 'Долгое нажатие на линию добавляет точку',
    },

    // Auth
    'welcome': {'en': 'Welcome', 'ru': 'Добро пожаловать'},
    'signingIn': {'en': 'Signing in...', 'ru': 'Вход...'},
    'signInWithGoogle': {
      'en': 'Sign in with Google',
      'ru': 'Войти через Google',
    },

    // Log viewer
    'logsCopied': {
      'en': 'Logs copied to clipboard',
      'ru': 'Логи скопированы в буфер обмена',
    },
    'logsCleared': {'en': 'Logs cleared', 'ru': 'Логи очищены'},
    'noLogs': {'en': 'No logs', 'ru': 'Нет логов'},

    // Marker dialog
    'addMarker': {'en': 'Add Marker', 'ru': 'Добавить метку'},
    'markerPrompt': {
      'en':
          'You\'ve been stationary for 30+ seconds. Would you like to add a marker here?',
      'ru': 'Вы не двигались более 30 секунд. Добавить метку здесь?',
    },
    'markerLabel': {'en': 'Marker label', 'ru': 'Название метки'},
    'markerHint': {
      'en': 'e.g., Rest stop, Interesting place',
      'ru': 'например, Место отдыха, Интересное место',
    },

    // Permission
    'locationRequired': {
      'en': 'Location permission required',
      'ru': 'Требуется доступ к геолокации',
    },
    'grantPermissionMsg': {
      'en': 'Please grant location permission to use tracking',
      'ru': 'Разрешите доступ к геолокации для трекинга',
    },
    'grantPermission': {'en': 'Grant Permission', 'ru': 'Разрешить'},

    // Bottom panel / achievements
    'welcomeUser': {'en': 'Welcome, {name}!', 'ru': 'Привет, {name}!'},
    'achievements': {'en': 'Achievements', 'ru': 'Достижения'},
    'noAchievements': {
      'en': 'No achievements yet',
      'ru': 'Пока нет достижений',
    },
  };
}
