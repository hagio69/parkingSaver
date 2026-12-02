import 'dart:async';

import 'package:geolocator/geolocator.dart';

class LocationResult {
  final Position? position;
  final String? message; // 오류 또는 안내 문구

  const LocationResult({this.position, this.message});
}

class LocationService {
  /// 현재 위치 1회 측정. 지하 주차장처럼 GPS가 약하면 마지막 위치로 대체한다.
  static Future<LocationResult> getCurrent() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        return const LocationResult(message: '위치 서비스(GPS)가 꺼져 있어요');
      }
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.denied) {
        return const LocationResult(message: '위치 권한이 거부되었어요');
      }
      if (perm == LocationPermission.deniedForever) {
        return const LocationResult(message: '설정에서 위치 권한을 허용해 주세요');
      }

      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 15),
        ),
      );
      return LocationResult(position: pos);
    } on TimeoutException {
      return _lastKnown();
    } catch (_) {
      return _lastKnown();
    }
  }

  static Future<LocationResult> _lastKnown() async {
    try {
      final last = await Geolocator.getLastKnownPosition();
      if (last != null) {
        return LocationResult(
            position: last, message: 'GPS 신호가 약해 마지막 위치를 사용했어요');
      }
    } catch (_) {}
    return const LocationResult(message: 'GPS 신호를 찾지 못했어요');
  }

  static double distance(double lat1, double lng1, double lat2, double lng2) =>
      Geolocator.distanceBetween(lat1, lng1, lat2, lng2);
}
