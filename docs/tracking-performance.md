# Производительность во время трекинга

## Что выполняется на каждую GPS-точку

- `BuildingService.adjustPoint` — перебор `_buildings`, `bounds.contains`, ray-casting для кандидата, поиск ближайшей границы.
- `RoadSnapService.snapPoint` — перебор `_roads`, `RoadBounds.isNear`, поиск ближайшей точки на сегментах.
- `setState` → пересборка `FlutterMap` → отрисовка `PolygonLayer`, `PolylineLayer`, `MarkerLayer`.
- `DraftService.save` каждые 30 с — сериализация всего пути.
- `OsmCacheService.save*` после загрузки — `jsonEncode` большого списка + запись в `SharedPreferences`.

## Почему приложение может закрываться

- Отрисовка **всех** зданий на каждом кадре (самая тяжёлая часть).
- `Distance().distance` (haversine) на каждый кандидат при snapping/adjust.
- OS может убивать приложение при высокой нагрузке/памяти, особенно в фоне с foreground service.

## Оптимизации

- `PolygonLayer` — `polygonCulling: true`, рисуются только здания в видимой области.
- `snapPoint`/`adjustPoint` — быстрая equirectangular-аппроксимация вместо точного `Distance().distance` для кандидатов.
- `RoadBounds.isNear` — далёкие дороги отсекаются за O(1) до перебора точек.
- `BuildingBounds.contains` — далёкие здания отсекаются за O(1) до ray-casting.
- Предзагрузка 1000 м + `_buildingCoverage`/`_roadCoverage` — во время прогулки сетевые запросы не делаются.
- Кеш `OsmCacheService` — при рестарте/повторном визите данные берутся из `SharedPreferences`, а не из сети.
