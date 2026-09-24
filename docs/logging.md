# Логирование

## Где логи

- `LogService` пишет в `getApplicationDocumentsDirectory()/app_log.txt` на Android/iOS.
- На web используется `SharedPreferences` (`app_log_web_v1`).
- Параллельно всё выводится через `debugPrint`, поэтому `adb logcat -s flutter` работает при подключении.

## Как смотреть без компа

1. Запусти приложение на телефоне (`flutter run` или установленный APK).
2. Прогуляйся/протестируй.
3. Открой приложение и нажми иконку **лога** (справа сверху, под кнопкой центрирования).
4. На экране **Logs** можно прочитать, скопировать в буфер или очистить.

## Что логируется

- `BuildingService.fetchBuildings` / `RoadSnapService.fetchNearbyWays` — запросы к Overpass и результат.
- `OsmCacheService` — `save`/`load`, hit/miss, размер и радиус кеша.
- `JourneyTrackingPage` — `startTracking`/`stopTracking`/`simulateTracking`, `preload`, `coverage hit`, `cache hit`, `network fetch`.
- `BuildingService.adjustPoint` — когда точка оказалась внутри здания.

## Если приложение падает

- Лог в файле сохраняется между запусками.
- После падения открой приложение снова и посмотри **Logs** — там будут последние действия до краша.
- Лог-файл ограничен ~500 КБ, старые строки обрезаются.
