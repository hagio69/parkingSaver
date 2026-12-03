import 'dart:async';

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:sensors_plus/sensors_plus.dart';

import '../services/location_service.dart';
import '../theme.dart';
import '../utils/format.dart';

/// 홈 화면의 '현재 위치' 카드: GPS 좌표 · 고도 · 기압
/// - 화면이 열리면 바로 측정
/// - 새로고침 버튼으로 GPS 다시 측정
/// - 앱이 백그라운드로 가면 기압 센서를 멈추고, 돌아오면 다시 측정
class CurrentLocationCard extends StatefulWidget {
  const CurrentLocationCard({super.key});

  @override
  State<CurrentLocationCard> createState() => _CurrentLocationCardState();
}

class _CurrentLocationCardState extends State<CurrentLocationCard>
    with WidgetsBindingObserver {
  Position? _position;
  String? _gpsMessage;
  bool _gpsLoading = false;

  final List<double> _pressureBuf = []; // 최근 20개 평균
  bool _baroUnavailable = false;
  StreamSubscription<BarometerEvent>? _baroSub;
  Timer? _baroTimer;

  double? get _pressure => _pressureBuf.isEmpty
      ? null
      : _pressureBuf.reduce((a, b) => a + b) / _pressureBuf.length;

  double? get _altitude {
    final a = _position?.altitude;
    return (a == null || a == 0) ? null : a; // 0 = 고도 정보 없음
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _startBarometer();
    _loadGps();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _stopBarometer();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _startBarometer();
      _loadGps();
    } else if (state == AppLifecycleState.paused) {
      _stopBarometer();
    }
  }

  void _startBarometer() {
    if (_baroSub != null || _baroUnavailable) return;
    try {
      _baroSub = barometerEventStream().listen(
        (e) {
          if (!mounted) return;
          setState(() {
            _pressureBuf.add(e.pressure);
            if (_pressureBuf.length > 20) _pressureBuf.removeAt(0);
          });
        },
        onError: (Object _) {
          if (mounted) setState(() => _baroUnavailable = true);
          _baroSub = null;
        },
        cancelOnError: true,
      );
    } catch (_) {
      _baroUnavailable = true;
      return;
    }
    // 4초 동안 값이 없으면 기압 센서가 없는 기기로 판단
    _baroTimer?.cancel();
    _baroTimer = Timer(const Duration(seconds: 4), () {
      if (mounted && _pressureBuf.isEmpty) {
        setState(() => _baroUnavailable = true);
      }
    });
  }

  void _stopBarometer() {
    _baroSub?.cancel();
    _baroSub = null;
    _baroTimer?.cancel();
  }

  Future<void> _loadGps() async {
    if (_gpsLoading) return;
    setState(() {
      _gpsLoading = true;
      _gpsMessage = null;
    });
    final r = await LocationService.getCurrent();
    if (!mounted) return;
    setState(() {
      _position = r.position ?? _position;
      _gpsMessage = r.message;
      _gpsLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final muted = AppColors.textMuted(context);
    final pos = _position;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 8, 8, 12),
      decoration: BoxDecoration(
        color: AppColors.card(context),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Text('현재 위치',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
              const Spacer(),
              IconButton(
                tooltip: '다시 측정',
                visualDensity: VisualDensity.compact,
                onPressed: _gpsLoading ? null : _loadGps,
                icon: _gpsLoading
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.refresh_rounded, size: 20),
              ),
            ],
          ),
          _row(
            context,
            Icons.my_location_rounded,
            '좌표',
            pos != null
                ? formatCoord(pos.latitude, pos.longitude)
                : (_gpsLoading ? '측정 중…' : (_gpsMessage ?? '-')),
            sub: pos != null
                ? '정확도 ±${pos.accuracy.toStringAsFixed(0)}m'
                    '${_gpsMessage != null ? ' · $_gpsMessage' : ''}'
                : null,
          ),
          Row(
            children: [
              Expanded(
                child: _row(
                  context,
                  Icons.terrain_outlined,
                  '고도',
                  _altitude != null
                      ? '${_altitude!.toStringAsFixed(1)} m'
                      : (_gpsLoading ? '측정 중…' : '정보 없음'),
                ),
              ),
              Expanded(
                child: _row(
                  context,
                  Icons.speed_rounded,
                  '기압',
                  _pressure != null
                      ? '${_pressure!.toStringAsFixed(1)} hPa'
                      : (_baroUnavailable ? '센서 없음' : '측정 중…'),
                ),
              ),
            ],
          ),
          if (pos == null && !_gpsLoading && _gpsMessage != null)
            Padding(
              padding: const EdgeInsets.only(top: 2, right: 8),
              child: Text('GPS 신호가 약하면 새로고침을 눌러 다시 측정하세요',
                  style: TextStyle(fontSize: 11.5, color: muted)),
            ),
        ],
      ),
    );
  }

  Widget _row(BuildContext context, IconData icon, String label, String value,
      {String? sub}) {
    final muted = AppColors.textMuted(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: AppColors.selected),
          const SizedBox(width: 8),
          SizedBox(
              width: 30,
              child: Text(label, style: TextStyle(fontSize: 12.5, color: muted))),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(value,
                    style: const TextStyle(
                        fontSize: 13.5, fontWeight: FontWeight.w600)),
                if (sub != null)
                  Text(sub, style: TextStyle(fontSize: 11, color: muted)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
