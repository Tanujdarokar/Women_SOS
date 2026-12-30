import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:women_sos/models/history_model.dart';
import 'package:women_sos/providers/language_provider.dart';
import 'package:women_sos/services/history_service.dart';

class ActivityHistoryScreen extends ConsumerStatefulWidget {
  const ActivityHistoryScreen({super.key});

  @override
  ConsumerState<ActivityHistoryScreen> createState() => _ActivityHistoryScreenState();
}

class _ActivityHistoryScreenState extends ConsumerState<ActivityHistoryScreen> {
  List<HistoryItem> _history = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    final history = await HistoryService.getHistory();
    if (!mounted) return;
    setState(() {
      _history = history;
      _isLoading = false;
    });
  }

  IconData _getIconForType(HistoryType type) {
    switch (type) {
      case HistoryType.sosAlert:
        return Icons.warning_rounded;
      case HistoryType.photoCapture:
        return Icons.camera_alt_rounded;
      case HistoryType.videoCapture:
        return Icons.videocam_rounded;
      case HistoryType.photoSave:
        return Icons.photo_library_rounded;
      case HistoryType.videoSave:
        return Icons.video_library_rounded;
      case HistoryType.locationShare:
        return Icons.share_location_rounded;
      case HistoryType.fakeCall:
        return Icons.call_rounded;
      case HistoryType.safetyTimer:
        return Icons.timer_rounded;
      case HistoryType.batteryAlert:
        return Icons.battery_alert_rounded;
    }
  }

  Color _getColorForType(HistoryType type) {
    switch (type) {
      case HistoryType.sosAlert:
        return Colors.redAccent;
      case HistoryType.photoCapture:
      case HistoryType.photoSave:
        return Colors.blueAccent;
      case HistoryType.videoCapture:
      case HistoryType.videoSave:
        return Colors.purpleAccent;
      case HistoryType.locationShare:
        return Colors.teal;
      case HistoryType.fakeCall:
        return Colors.orangeAccent;
      case HistoryType.safetyTimer:
        return Colors.amber.shade800;
      case HistoryType.batteryAlert:
        return Colors.deepOrangeAccent;
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentLang = ref.watch(languageProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(AppTranslations.tr('activity_history', currentLang)),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_sweep_rounded),
            onPressed: () async {
              await HistoryService.clearHistory();
              _loadHistory();
            },
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _history.isEmpty
              ? _buildEmptyState()
              : ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  itemCount: _history.length,
                  itemBuilder: (context, index) {
                    final item = _history[index];
                    return _buildHistoryCard(item, theme);
                  },
                ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.history_rounded, size: 80, color: Colors.grey[400]),
          const SizedBox(height: 16),
          Text(
            "No activity history found",
            style: TextStyle(color: Colors.grey[600], fontSize: 16),
          ),
        ],
      ),
    );
  }

  Widget _buildHistoryCard(HistoryItem item, ThemeData theme) {
    final color = _getColorForType(item.type);
    final icon = _getIconForType(item.type);
    final timeStr = DateFormat('MMM d, yyyy • hh:mm a').format(item.timestamp);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: color),
        ),
        title: Text(
          item.title,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: theme.colorScheme.onSurface,
          ),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Text(
              item.description,
              style: TextStyle(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              timeStr,
              style: TextStyle(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                fontSize: 11,
              ),
            ),
          ],
        ),
        trailing: IconButton(
          icon: Icon(Icons.close_rounded, color: Colors.grey[400], size: 20),
          onPressed: () async {
            await HistoryService.deleteHistoryItem(item.id);
            _loadHistory();
          },
        ),
      ),
    );
  }
}
