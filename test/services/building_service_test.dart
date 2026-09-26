import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:thirty_more_meters/services/map/building_service.dart';

void main() {
  group('BuildingService', () {
    final squarePoints = [
      LatLng(0, 0),
      LatLng(2, 0),
      LatLng(2, 2),
      LatLng(0, 2),
      LatLng(0, 0),
    ];
    final square = BuildingPolygon(
      points: squarePoints,
      centroid: LatLng(1, 1),
      bounds: BuildingBounds.fromPoints(squarePoints),
    );

    group('isPointInsideAnyBuilding', () {
      test('returns true when point is inside polygon', () {
        expect(
          BuildingService.isPointInsideAnyBuilding(LatLng(1, 1), [square]),
          isTrue,
        );
      });

      test('returns false when point is outside polygon', () {
        expect(
          BuildingService.isPointInsideAnyBuilding(LatLng(3, 3), [square]),
          isFalse,
        );
      });

      test('returns false when buildings list is empty', () {
        expect(
          BuildingService.isPointInsideAnyBuilding(LatLng(1, 1), []),
          isFalse,
        );
      });
    });

    group('adjustPoint', () {
      test('returns same point when outside all buildings', () {
        final point = LatLng(3, 3);
        final adjusted = BuildingService.adjustPoint(point, [square]);
        expect(adjusted, equals(point));
      });

      test('moves point outside when inside a building', () {
        final point = LatLng(1, 1);
        final adjusted = BuildingService.adjustPoint(point, [square]);

        expect(adjusted, isNot(equals(point)));
        expect(
          BuildingService.isPointInsideAnyBuilding(adjusted, [square]),
          isFalse,
        );
      });

      test('returns same point when buildings list is empty', () {
        final point = LatLng(1, 1);
        final adjusted = BuildingService.adjustPoint(point, []);
        expect(adjusted, equals(point));
      });

      test('keeps point unchanged when list contains only empty polygon', () {
        const emptyPoints = [LatLng(0, 0), LatLng(0, 0)];
        final emptyPolygon = BuildingPolygon(
          points: emptyPoints,
          centroid: LatLng(0, 0),
          bounds: BuildingBounds.fromPoints(emptyPoints),
        );
        final point = LatLng(1, 1);
        final adjusted = BuildingService.adjustPoint(point, [emptyPolygon]);
        expect(adjusted, equals(point));
      });
    });

    group('edge cases for isPointInsideAnyBuilding', () {
      final trianglePoints = [
        LatLng(0, 0),
        LatLng(4, 0),
        LatLng(2, 4),
        LatLng(0, 0),
      ];
      final triangle = BuildingPolygon(
        points: trianglePoints,
        centroid: LatLng(2, 1.33),
        bounds: BuildingBounds.fromPoints(trianglePoints),
      );

      test('detects point inside triangle', () {
        expect(
          BuildingService.isPointInsideAnyBuilding(LatLng(2, 1), [triangle]),
          isTrue,
        );
      });

      test('detects point outside triangle', () {
        expect(
          BuildingService.isPointInsideAnyBuilding(LatLng(5, 5), [triangle]),
          isFalse,
        );
      });
    });
  });
}
