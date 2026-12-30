import 'dart:async';
import 'package:battery_plus/battery_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:shake/shake.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:flutter_ringtone_player/flutter_ringtone_player.dart';
import 'package:women_sos/services/history_service.dart';
import 'package:women_sos/models/history_model.dart';

class SafetyFeaturesService {
  static final Battery _battery = Battery();
  static final stt.SpeechToText _speech = stt.SpeechToText();
  static ShakeDetector? _shakeDetector;
  static StreamSubscription<BatteryState>? _batterySub;
  static Timer? _safetyTimer;
  static bool _isListening = false;
  static bool _batteryAlertSent = false;
  static bool get isListening => _isListening;

  // 1. Shake-to-Alert
  static void initShake(VoidCallback onShake) {
    _shakeDetector?.stopListening();
    _shakeDetector = ShakeDetector.autoStart(
      onPhoneShake: (_) => onShake(),
      shakeThresholdGravity: 2.7,
    );
  }

  static void stopShake() {
    _shakeDetector?.stopListening();
    _shakeDetector = null;
  }

  // 2. Fake Call Simulation
  static Future<void> simulateFakeCall() async {
    FlutterRingtonePlayer().playRingtone();

    await HistoryService.addHistoryItem(
      title: "Fake Call Initiated",
      description:
          "A fake incoming call was triggered to help you exit a situation.",
      type: HistoryType.fakeCall,
    );

    Future.delayed(const Duration(seconds: 10), () {
      FlutterRingtonePlayer().stop();
    });
  }

  // 3. Safety Timer (Walk with Me)
  static void startSafetyTimer(int minutes, VoidCallback onExpired) {
    _safetyTimer?.cancel();
    _safetyTimer = Timer(Duration(minutes: minutes), onExpired);
  }

  static void cancelSafetyTimer() {
    _safetyTimer?.cancel();
    _safetyTimer = null;
  }

  // 5. Voice Activation (Speech to Text)
  static Future<void> initVoiceActivation(Function onTrigger) async {
    if (_isListening) return;
    try {
      bool available = await _speech.initialize(
        onStatus: (status) {
          debugPrint('Speech status: $status');
          if (status == 'done' || status == 'notListening') {
            _isListening = false;
          }
        },
        onError: (error) {
          debugPrint('Speech error: $error');
          _isListening = false;
        },
      );

      if (available) {
        _isListening = true;
        await _speech.listen(
          onResult: (result) {
            String words = result.recognizedWords.toLowerCase();
            if (words.contains("help") || words.contains("sos")) {
              onTrigger();
            }
          },
        );
      }
    } catch (e) {
      debugPrint('Voice activation init error: $e');
      _isListening = false;
    }
  }

  static void stopVoice() {
    if (_isListening) {
      _speech.stop();
      _isListening = false;
    }
  }

  // 6. Battery Status Sync
  static void initBatteryListener(Function onCritical) {
    _batterySub?.cancel();
    _batterySub = _battery.onBatteryStateChanged.listen((BatteryState state) async {
      try {
        int level = await _battery.batteryLevel;
        if (level <= 5 && !_batteryAlertSent) {
          _batteryAlertSent = true;
          onCritical();
        } else if (level > 10) {
          _batteryAlertSent = false;
        }
      } catch (e) {
        debugPrint('Battery listener error: $e');
      }
    });
  }

  static void stopBatteryListener() {
    _batterySub?.cancel();
    _batterySub = null;
  }

  // 7. Siren Alarm
  static Future<void> playSiren() async {
    FlutterRingtonePlayer().playAlarm();
    await HistoryService.addHistoryItem(
      title: "Siren Alarm Triggered",
      description: "Emergency siren alarm was sounded.",
      type: HistoryType.sosAlert,
    );
    Future.delayed(const Duration(seconds: 15), () {
      FlutterRingtonePlayer().stop();
    });
  }
}
