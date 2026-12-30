import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:women_sos/providers/language_provider.dart';
import 'package:women_sos/screens/map_view.dart';
import 'package:women_sos/screens/contact_screen.dart';
import 'package:women_sos/services/api_service.dart';
import 'package:women_sos/services/sms_services.dart';
import 'package:women_sos/services/history_service.dart';
import 'package:women_sos/models/history_model.dart';
import 'package:women_sos/services/safety_features_service.dart';

class MainDashboard extends ConsumerStatefulWidget {
  const MainDashboard({super.key});

  @override
  ConsumerState<MainDashboard> createState() => _MainDashboardState();
}

class _MainDashboardState extends ConsumerState<MainDashboard> {
  bool _isTimerActive = false;

  @override
  void initState() {
    super.initState();
    _initSafetyFeatures();
  }

  void _initSafetyFeatures() {
    SafetyFeaturesService.initShake(() {
      if (mounted) _showSOSAlert(context);
    });

    SafetyFeaturesService.initVoiceActivation(() {
      if (mounted) _showSOSAlert(context);
    });

    SafetyFeaturesService.initBatteryListener(() {
      _showCriticalBatteryAlert();
    });
  }

  @override
  void dispose() {
    SafetyFeaturesService.stopShake();
    SafetyFeaturesService.stopVoice();
    SafetyFeaturesService.stopBatteryListener();
    super.dispose();
  }

  void _showCriticalBatteryAlert() async {
    final contacts = await ApiService.getContacts();
    if (contacts.isNotEmpty) {
      debugPrint("Critical Battery! Notifying contacts...");
      
      HistoryService.addHistoryItem(
        title: "Critical Battery Alert",
        description: "Battery dropped below 5%. Contacts notified of your status.",
        type: HistoryType.batteryAlert,
      );
    }
  }

  Future<void> _makePhoneCall(String phoneNumber) async {
    final Uri launchUri = Uri(
      scheme: 'tel',
      path: phoneNumber,
    );
    if (await canLaunchUrl(launchUri)) {
      await launchUrl(launchUri);
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Unable to open dialer for $phoneNumber")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentLang = ref.watch(languageProvider);

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader(context, currentLang),
          const SizedBox(height: 30),
          _buildSOSSection(context, currentLang),
          const SizedBox(height: 40),
          _buildSectionTitle(context, AppTranslations.tr('emergency_contacts', currentLang)),
          const SizedBox(height: 15),
          _buildEmergencyGrid(context, currentLang),
          const SizedBox(height: 30),
          _buildSectionTitle(context, AppTranslations.tr('safety_tools', currentLang)),
          const SizedBox(height: 15),
          _buildSafetyToolsGrid(context, currentLang),
          const SizedBox(height: 30),
          _buildSectionTitle(context, AppTranslations.tr('quick_services', currentLang)),
          const SizedBox(height: 15),
          _buildServicesRow(context, currentLang),
        ],
      ),
    );
  }

  Widget _buildToolCard(String title, IconData icon, Color color, VoidCallback onTap) {
    final theme = Theme.of(context);
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: theme.cardColor,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: color.withValues(alpha: 0.25), width: 1.5),
            boxShadow: [
              BoxShadow(
                color: color.withValues(alpha: 0.08),
                blurRadius: 15,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: color, size: 28),
              ),
              const SizedBox(height: 12),
              Text(
                title,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, AppLanguage currentLang) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppTranslations.tr('app_title', currentLang),
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                    color: theme.colorScheme.primary,
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  AppTranslations.tr('welcome_title', currentLang),
                  style: TextStyle(
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                    fontSize: 14,
                  ),
                ),
              ],
            ),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: theme.colorScheme.primary.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.shield_rounded, color: theme.colorScheme.primary, size: 26),
            )
          ],
        ),
      ],
    );
  }

  Widget _buildSOSSection(BuildContext context, AppLanguage currentLang) {
    final theme = Theme.of(context);

    return Center(
      child: Column(
        children: [
          Text(
            AppTranslations.tr('trigger_sos', currentLang),
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: theme.colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            "Hold for 3 seconds to broadcast emergency alert",
            style: TextStyle(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 28),
          GestureDetector(
            onLongPress: () => _showSOSAlert(context),
            child: Container(
              width: 220,
              height: 220,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: theme.colorScheme.primary.withValues(alpha: 0.08),
                boxShadow: [
                  BoxShadow(
                    color: theme.colorScheme.primary.withValues(alpha: 0.18),
                    blurRadius: 50,
                    spreadRadius: 10,
                  ),
                ],
              ),
              child: Center(
                child: Container(
                  width: 180,
                  height: 180,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        theme.colorScheme.secondary,
                        theme.colorScheme.primary,
                      ],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: theme.colorScheme.primary.withValues(alpha: 0.4),
                        blurRadius: 25,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: const [
                      Icon(Icons.touch_app_rounded, size: 52, color: Colors.white),
                      SizedBox(height: 8),
                      Text(
                        "SOS",
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 38,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 2,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(BuildContext context, String title) {
    final theme = Theme.of(context);
    return Text(
      title,
      style: TextStyle(
        fontSize: 18, 
        fontWeight: FontWeight.bold,
        color: theme.colorScheme.onSurface,
        letterSpacing: 0.3,
      ),
    );
  }

  Widget _buildEmergencyGrid(BuildContext context, AppLanguage currentLang) {
    return Row(
      children: [
        _buildContactCard(
          AppTranslations.tr('police', currentLang),
          "100",
          Colors.blueAccent,
          Icons.local_police_rounded,
          () => _makePhoneCall("100"),
        ),
        const SizedBox(width: 15),
        _buildContactCard(
          AppTranslations.tr('ambulance', currentLang),
          "102",
          Colors.teal,
          Icons.medical_services_rounded,
          () => _makePhoneCall("102"),
        ),
      ],
    );
  }

  Widget _buildContactCard(String title, String number, Color color, IconData icon, VoidCallback onTap) {
    final theme = Theme.of(context);
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: theme.cardColor,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: color.withValues(alpha: 0.2)),
            boxShadow: [
              BoxShadow(
                color: color.withValues(alpha: 0.08),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            children: [
              Icon(icon, color: color, size: 32),
              const SizedBox(height: 8),
              Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
              const SizedBox(height: 2),
              Text(number, style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 13)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSafetyToolsGrid(BuildContext context, AppLanguage currentLang) {
    return Column(
      children: [
        Row(
          children: [
            _buildToolCard(
              AppTranslations.tr('fake_call', currentLang),
              Icons.phone_callback_rounded,
              Colors.indigoAccent,
              () => SafetyFeaturesService.simulateFakeCall(),
            ),
            const SizedBox(width: 15),
            _buildToolCard(
              _isTimerActive
                  ? AppTranslations.tr('cancel_timer', currentLang)
                  : AppTranslations.tr('safety_timer', currentLang),
              _isTimerActive ? Icons.timer_off_rounded : Icons.timer_rounded,
              _isTimerActive ? Colors.redAccent : Colors.amber.shade800,
              () => _toggleSafetyTimer(),
            ),
          ],
        ),
        const SizedBox(height: 15),
        Row(
          children: [
            _buildToolCard(
              AppTranslations.tr('offline_sms_sos', currentLang),
              Icons.sms_rounded,
              Colors.deepOrangeAccent,
              () => _triggerOfflineSMS(context),
            ),
            const SizedBox(width: 15),
            _buildToolCard(
              AppTranslations.tr('siren_alarm', currentLang),
              Icons.notifications_active_rounded,
              Colors.pinkAccent,
              () => SafetyFeaturesService.playSiren(),
            ),
          ],
        ),
      ],
    );
  }

  void _triggerOfflineSMS(BuildContext context) async {
    final contacts = await ApiService.getContacts();
    if (contacts.isEmpty) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("No trusted contacts found! Please add some first."),
            backgroundColor: Colors.orange,
          ),
        );
      }
      return;
    }

    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Preparing Offline Emergency Location SMS..."),
          duration: Duration(seconds: 2),
        ),
      );
    }

    final success = await SMSService.sendSOSAlert(contacts);

    if (success) {
      await HistoryService.addHistoryItem(
        title: "Offline SMS Alert Shared",
        description: "Emergency SMS with live GPS location sent to ${contacts.length} contacts.",
        type: HistoryType.sosAlert,
      );
    }
  }

  void _toggleSafetyTimer() {
    if (_isTimerActive) {
      SafetyFeaturesService.cancelSafetyTimer();
      setState(() => _isTimerActive = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Safety Timer Cancelled")),
        );
      }
    } else {
      SafetyFeaturesService.startSafetyTimer(1, () {
        if (mounted) _showSOSAlert(context);
        if (mounted) setState(() => _isTimerActive = false);
      });
      setState(() => _isTimerActive = true);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Safety Timer set for 1 minute")),
        );
      }

      HistoryService.addHistoryItem(
        title: "Safety Timer Started",
        description: "A 1-minute safety timer was activated.",
        type: HistoryType.safetyTimer,
      );
    }
  }

  Widget _buildServicesRow(BuildContext context, AppLanguage currentLang) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        _buildServiceItem(
          Icons.local_fire_department_rounded,
          AppTranslations.tr('fire', currentLang),
          Colors.orangeAccent,
          () => _makePhoneCall("101"),
        ),
        _buildServiceItem(
          Icons.family_restroom_rounded,
          AppTranslations.tr('guardian', currentLang),
          Colors.purpleAccent,
          () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const ContactsScreen()),
            );
          },
        ),
        _buildServiceItem(
          Icons.location_on_rounded,
          AppTranslations.tr('tracking', currentLang),
          Colors.pinkAccent,
          () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const MapView()),
            );
          },
        ),
        _buildServiceItem(
          Icons.more_horiz_rounded,
          AppTranslations.tr('more', currentLang),
          Colors.grey,
          () {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text("More services coming soon!")),
            );
          },
        ),
      ],
    );
  }

  Widget _buildServiceItem(IconData icon, String label, Color color, VoidCallback onTap) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(15),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(icon, color: color, size: 26),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: theme.colorScheme.onSurface,
            ),
          ),
        ],
      ),
    );
  }

  void _showSOSAlert(BuildContext context) async {
    final contacts = await ApiService.getContacts();
    
    if (contacts.isEmpty) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("No trusted contacts found! Please add some first."),
            backgroundColor: Colors.orange,
          ),
        );
      }
      return;
    }

    bool isCancelled = false;

    if (!context.mounted) return;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return _SOSCountdownDialog(
          onCancel: () {
            isCancelled = true;
            if (Navigator.canPop(dialogContext)) {
              Navigator.pop(dialogContext);
            }
          },
          onComplete: () {
            if (!isCancelled && Navigator.canPop(dialogContext)) {
              Navigator.pop(dialogContext);
            }
          },
        );
      },
    );

    if (isCancelled) {
      await HistoryService.addHistoryItem(
        title: "SOS Alert Cancelled",
        description: "Emergency SOS was cancelled by you.",
        type: HistoryType.sosAlert,
      );
      return;
    }

    await SMSService.sendSOSAlert(contacts);

    await HistoryService.addHistoryItem(
      title: "SOS Alert Sent",
      description: "Emergency alert sent to ${contacts.length} trusted contacts.",
      type: HistoryType.sosAlert,
    );

    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: const [
              Icon(Icons.check_circle, color: Colors.white),
              SizedBox(width: 10),
              Text("Help message sent to trusted contacts!"),
            ],
          ),
          backgroundColor: Colors.redAccent,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
    }
  }
}

class _SOSCountdownDialog extends StatefulWidget {
  final VoidCallback onCancel;
  final VoidCallback onComplete;

  const _SOSCountdownDialog({
    required this.onCancel,
    required this.onComplete,
  });

  @override
  State<_SOSCountdownDialog> createState() => _SOSCountdownDialogState();
}

class _SOSCountdownDialogState extends State<_SOSCountdownDialog> {
  int _secondsLeft = 3;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_secondsLeft <= 1) {
        timer.cancel();
        widget.onComplete();
      } else {
        setState(() => _secondsLeft--);
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 10),
          const Text(
            "Sending SOS in...",
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 20),
          Text(
            "$_secondsLeft",
            style: TextStyle(
              fontSize: 64,
              fontWeight: FontWeight.w900,
              color: Theme.of(context).colorScheme.primary,
            ),
          ),
          const SizedBox(height: 30),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () {
                _timer?.cancel();
                widget.onCancel();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.grey[200],
                foregroundColor: Colors.black,
                elevation: 0,
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text(
                "CANCEL",
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
