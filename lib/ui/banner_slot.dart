import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../config.dart';
import '../theme/tokens.dart';
import 'common.dart';

/// 하단 탭바 바로 위의 AdMob 배너. 가장 작은 표준 배너(320×50)를 가운데에 둔다
/// (화면 폭에 맞춘 적응형 배너는 높이가 커서 화면을 많이 가렸다).
/// 광고 단위가 없거나(출시 빌드에 ID 를 아직 안 넣음) 불러오지 못하면 자리 자체를 만들지 않는다.
class BannerSlot extends StatefulWidget {
  const BannerSlot({super.key});

  /// 스토어 스크린샷을 찍을 때 끈다(테스트 광고가 찍히지 않게).
  static bool enabled = true;

  @override
  State<BannerSlot> createState() => _BannerSlotState();
}

class _BannerSlotState extends State<BannerSlot> {
  static Future<InitializationStatus>? _init;
  BannerAd? _ad;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    final unit = AdConfig.bannerUnitId;
    if (unit == null || !BannerSlot.enabled) return;
    try {
      await (_init ??= MobileAds.instance.initialize());
      if (!mounted) return;
      _ad = BannerAd(
        adUnitId: unit,
        size: AdSize.banner,
        request: const AdRequest(),
        listener: BannerAdListener(
          onAdLoaded: (_) {
            if (mounted) setState(() => _loaded = true);
          },
          onAdFailedToLoad: (ad, e) {
            debugPrint('banner failed to load: ${e.message}');
            ad.dispose();
            if (mounted) setState(() => _ad = null);
          },
        ),
      )..load();
    } catch (e) {
      debugPrint('banner init failed: $e');
    }
  }

  @override
  void dispose() {
    _ad?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ad = _ad;
    if (ad == null || !_loaded) return const SizedBox.shrink();
    return ColoredBox(
      color: AppColors.paper,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Hairline(),
          Center(
            child: SizedBox(width: ad.size.width.toDouble(), height: ad.size.height.toDouble(), child: AdWidget(ad: ad)),
          ),
        ],
      ),
    );
  }
}
