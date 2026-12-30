enum HistoryType {
  sosAlert,
  photoCapture,
  videoCapture,
  photoSave,
  videoSave,
  locationShare,
  fakeCall,
  safetyTimer,
  batteryAlert
}

class HistoryItem {
  final String id;
  final String title;
  final String description;
  final DateTime timestamp;
  final HistoryType type;

  HistoryItem({
    required this.id,
    required this.title,
    required this.description,
    required this.timestamp,
    required this.type,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'timestamp': timestamp.toIso8601String(),
      'type': type.index,
    };
  }

  factory HistoryItem.fromMap(Map<String, dynamic> map) {
    return HistoryItem(
      id: map['id'],
      title: map['title'],
      description: map['description'],
      timestamp: DateTime.parse(map['timestamp']),
      type: HistoryType.values[map['type']],
    );
  }
}
