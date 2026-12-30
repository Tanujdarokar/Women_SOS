import 'package:battery_plus/battery_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

class SMSService {
  /// Generates a real-time GPS location payload with battery & timestamp,
  /// and launches the system SMS app pre-filled for offline emergency contacts.
  static Future<bool> sendSOSAlert(List<Map<String, dynamic>> contacts) async {
    if (contacts.isEmpty) return false;

    // 1. Fetch Real GPS Location
    String locationText = "Location Unavailable";
    String googleMapsUrl = "";
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (serviceEnabled) {
        LocationPermission permission = await Geolocator.checkPermission();
        if (permission == LocationPermission.denied) {
          permission = await Geolocator.requestPermission();
        }
        if (permission == LocationPermission.whileInUse ||
            permission == LocationPermission.always) {
          Position? position;
          try {
            position = await Geolocator.getCurrentPosition(
              locationSettings: const LocationSettings(
                accuracy: LocationAccuracy.high,
                timeLimit: Duration(seconds: 4),
              ),
            );
          } catch (_) {
            position = await Geolocator.getLastKnownPosition();
          }

          position ??= await Geolocator.getLastKnownPosition();

          if (position != null) {
            googleMapsUrl = "https://maps.google.com/?q=${position.latitude},${position.longitude}";
            locationText = "${position.latitude.toStringAsFixed(5)}, ${position.longitude.toStringAsFixed(5)}";
          }
        }
      }
    } catch (e) {
      debugPrint("Error fetching location for offline SMS: $e");
    }

    // 2. Fetch Battery Status
    int batteryLevel = 0;
    try {
      batteryLevel = await Battery().batteryLevel;
    } catch (_) {}

    // 3. Format Offline Emergency SMS Body
    final String timeStr = DateFormat('hh:mm a, dd MMM yyyy').format(DateTime.now());
    final StringBuffer message = StringBuffer();
    message.writeln("🚨 EMERGENCY SOS ALERT! I need urgent help!");
    if (googleMapsUrl.isNotEmpty) {
      message.writeln("📍 My Live Location: $googleMapsUrl");
    }
    if (locationText != "Location Unavailable") {
      message.writeln("🌐 GPS: $locationText");
    }
    if (batteryLevel > 0) {
      message.writeln("🔋 Battery: $batteryLevel%");
    }
    message.writeln("⏰ Time: $timeStr");
    message.writeln("Sent via Women SOS App (Offline Emergency SMS)");

    final String messageBody = message.toString();

    // 4. Extract Emergency Phone Numbers
    final List<String> numbers = contacts
        .map((c) => (c['number'] ?? "").toString().trim())
        .where((n) => n.isNotEmpty)
        .toList();

    if (numbers.isEmpty) return false;

    // 5. Dispatch via System SMS App (Offline Cellular Network)
    final String joinedNumbers = numbers.join(",");
    final Uri smsUri = Uri(
      scheme: 'sms',
      path: joinedNumbers,
      queryParameters: <String, String>{
        'body': messageBody,
      },
    );

    try {
      if (await canLaunchUrl(smsUri)) {
        await launchUrl(smsUri, mode: LaunchMode.externalApplication);
        return true;
      } else {
        // Fallback for individual device SMS launchers
        for (String number in numbers) {
          final Uri singleSmsUri = Uri(
            scheme: 'sms',
            path: number,
            queryParameters: <String, String>{
              'body': messageBody,
            },
          );
          if (await canLaunchUrl(singleSmsUri)) {
            await launchUrl(singleSmsUri, mode: LaunchMode.externalApplication);
          }
        }
        return true;
      }
    } catch (e) {
      debugPrint("Error launching offline SMS: $e");
      return false;
    }
  }

  static Future<void> sendEvidenceAlert(String type, List<Map<String, dynamic>> contacts) async {
    debugPrint("Sending $type evidence alert to ${contacts.length} contacts...");
  }
}
