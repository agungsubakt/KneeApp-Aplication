class PressureHistory {
  final int? id;
  final double pressure;
  final String category;
  final DateTime timestamp;

  PressureHistory({
    this.id,
    required this.pressure,
    required this.category,
    required this.timestamp,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'pressure': pressure,
      'category': category,
      'timestamp': timestamp.toIso8601String(),
    };
  }

  factory PressureHistory.fromMap(Map<String, dynamic> map) {
    return PressureHistory(
      id: map['id'],
      pressure: map['pressure'],
      category: map['category'],
      timestamp: DateTime.parse(map['timestamp']),
    );
  }
}

class PressureDataPoint {
  final double time;
  final double pressure;

  PressureDataPoint(this.time, this.pressure);
}