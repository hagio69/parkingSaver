import 'package:flutter/foundation.dart';
import 'package:home_widget/home_widget.dart';

import '../models/car.dart';
import '../utils/format.dart';

/// 홈 화면 위젯(Android 2x1 / iOS)에 표시할 데이터를 전달한다.
/// 위젯에는 "가장 최근에 주차 정보를 저장한 차량"이 표시된다.
class WidgetService {
  static const appGroupId = 'group.com.hagio.parkingSaver'; // iOS App Group
  static const androidName = 'ParkingWidgetProvider';
  static const iOSName = 'ParkingWidget';

  static const keyNumber = 'widget_number'; // 1줄 왼쪽: 차량 번호 (길면 잘림)
  static const keyTime = 'widget_time'; // 1줄 오른쪽: 저장 일시 (항상 전부 표시)
  static const keyLocation = 'widget_location'; // 2줄: 층 · 구역
  static const keyCarId = 'car_id';

  static Future<void> init() async {
    try {
      await HomeWidget.setAppGroupId(appGroupId);
    } catch (e) {
      debugPrint('HomeWidget init 실패: $e');
    }
  }

  static Future<void> update(List<Car> cars) async {
    try {
      Car? target;
      for (final c in cars) {
        if (c.parking == null) continue;
        if (target == null || c.parking!.savedAt.isAfter(target.parking!.savedAt)) {
          target = c;
        }
      }
      target ??= cars.isNotEmpty ? cars.first : null;

      String number;
      String time;
      String location;
      String carId;
      if (target == null) {
        number = 'parkingSaver';
        time = '';
        location = '차량을 추가하세요';
        carId = '';
      } else if (target.parking == null) {
        number = target.number;
        time = '';
        location = '탭하여 주차 저장';
        carId = target.id;
      } else {
        final p = target.parking!;
        number = target.number;
        time = formatShort(p.savedAt);
        location = p.floorAndZone;
        carId = target.id;
      }

      await HomeWidget.saveWidgetData<String>(keyNumber, number);
      await HomeWidget.saveWidgetData<String>(keyTime, time);
      await HomeWidget.saveWidgetData<String>(keyLocation, location);
      await HomeWidget.saveWidgetData<String>(keyCarId, carId);
      await HomeWidget.updateWidget(androidName: androidName, iOSName: iOSName);
    } catch (e) {
      debugPrint('위젯 업데이트 실패: $e');
    }
  }
}
