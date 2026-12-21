import 'package:flutter/foundation.dart';
import 'package:health/health.dart';

/// 걸음 연동 상태.
enum StepsStatus {
  /// 아직 연동 전(권한을 한 번도 요청하지 않음). 걸음은 0보로 보여준다.
  notConnected,

  /// 이 기기에서 쓸 수 없음(웹·Health Connect 없음 등).
  unavailable,

  /// 안드로이드 13 이하에서 Health Connect 앱 설치·업데이트 필요.
  needsInstall,

  /// 연동 완료. 실제 걸음을 읽는다.
  connected,
}

/// 걸음 수를 읽는 곳. 안드로이드는 Health Connect, iOS는 HealthKit.
abstract class StepsService {
  Future<StepsStatus> status();

  /// 권한을 요청하고 결과 상태를 돌려준다.
  Future<StepsStatus> connect();

  /// 오늘 0시부터 지금까지 걸음. 읽을 수 없으면 null.
  Future<int?> todaySteps();

  Future<void> installHealthConnect();
}

class HealthStepsService implements StepsService {
  HealthStepsService() : _health = Health();

  final Health _health;
  bool _configured = false;

  static const _types = [HealthDataType.STEPS];
  static const _access = [HealthDataAccess.READ];

  bool get _supported => !kIsWeb && (defaultTargetPlatform == TargetPlatform.android || defaultTargetPlatform == TargetPlatform.iOS);

  Future<void> _ensureConfigured() async {
    if (_configured) return;
    await _health.configure();
    _configured = true;
  }

  @override
  Future<StepsStatus> status() async {
    if (!_supported) return StepsStatus.unavailable;
    try {
      await _ensureConfigured();
      if (defaultTargetPlatform == TargetPlatform.android) {
        final sdk = await _health.getHealthConnectSdkStatus();
        if (sdk == HealthConnectSdkStatus.sdkUnavailableProviderUpdateRequired) return StepsStatus.needsInstall;
        if (sdk != HealthConnectSdkStatus.sdkAvailable) return StepsStatus.unavailable;
        final ok = await _health.hasPermissions(_types, permissions: _access);
        return ok == true ? StepsStatus.connected : StepsStatus.notConnected;
      }
      // iOS: HealthKit은 읽기 허용 여부를 알려주지 않는다. 요청 이력이 없으면 아직 연동 전.
      final req = await _health.getRequestStatusForAuthorization(_types, permissions: _access);
      return req == HealthAuthorizationRequestStatus.shouldRequest ? StepsStatus.notConnected : StepsStatus.connected;
    } catch (e) {
      debugPrint('걸음 연동 상태 확인 실패: $e');
      return StepsStatus.unavailable;
    }
  }

  @override
  Future<StepsStatus> connect() async {
    final current = await status();
    if (current == StepsStatus.unavailable || current == StepsStatus.needsInstall) return current;
    try {
      final granted = await _health.requestAuthorization(_types, permissions: _access);
      if (!granted) return StepsStatus.notConnected;
      return StepsStatus.connected;
    } catch (e) {
      debugPrint('걸음 권한 요청 실패: $e');
      return StepsStatus.unavailable;
    }
  }

  @override
  Future<int?> todaySteps() async {
    try {
      await _ensureConfigured();
      final now = DateTime.now();
      final midnight = DateTime(now.year, now.month, now.day);
      // 직접 입력한 걸음은 빼서, 손으로 채워 넣는 것을 막는다.
      return await _health.getTotalStepsInInterval(midnight, now, includeManualEntry: false);
    } catch (e) {
      debugPrint('걸음 읽기 실패: $e');
      return null;
    }
  }

  @override
  Future<void> installHealthConnect() => _health.installHealthConnect();
}
