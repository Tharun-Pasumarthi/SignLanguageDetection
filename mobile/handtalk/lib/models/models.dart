class Gesture {
  final String className;
  final double confidence;
  final DateTime timestamp;

  Gesture({
    required this.className,
    required this.confidence,
    required this.timestamp,
  });

  Map<String, dynamic> toJson() => {
        'className': className,
        'confidence': confidence,
        'timestamp': timestamp.toIso8601String(),
      };

  factory Gesture.fromJson(Map<String, dynamic> json) => Gesture(
        className: json['className'],
        confidence: json['confidence'],
        timestamp: DateTime.parse(json['timestamp']),
      );
}

class Contact {
  final String id;
  final String name;
  final String? phone;
  final String? email;
  final String? notes;
  final DateTime? lastContacted;
  final DateTime createdAt;

  Contact({
    required this.id,
    required this.name,
    this.phone,
    this.email,
    this.notes,
    this.lastContacted,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'phone': phone,
        'email': email,
        'notes': notes,
        'lastContacted': lastContacted?.toIso8601String(),
        'createdAt': createdAt.toIso8601String(),
      };

  factory Contact.fromJson(Map<String, dynamic> json) => Contact(
        id: json['id'],
        name: json['name'],
        phone: json['phone'],
        email: json['email'],
        notes: json['notes'],
        lastContacted: json['lastContacted'] != null
            ? DateTime.parse(json['lastContacted'])
            : null,
        createdAt: DateTime.parse(json['createdAt']),
      );
}

class QuickPhrase {
  final String id;
  final String text;
  final int usageCount;
  final DateTime createdAt;

  QuickPhrase({
    required this.id,
    required this.text,
    this.usageCount = 0,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'text': text,
        'usageCount': usageCount,
        'createdAt': createdAt.toIso8601String(),
      };

  factory QuickPhrase.fromJson(Map<String, dynamic> json) => QuickPhrase(
        id: json['id'],
        text: json['text'],
        usageCount: json['usageCount'] ?? 0,
        createdAt: DateTime.parse(json['createdAt']),
      );

  QuickPhrase copyWith({int? usageCount}) => QuickPhrase(
        id: id,
        text: text,
        usageCount: usageCount ?? this.usageCount,
        createdAt: createdAt,
      );
}

class HistoryEntry {
  final String id;
  final String text;
  final int gestureCount;
  final DateTime timestamp;

  HistoryEntry({
    required this.id,
    required this.text,
    this.gestureCount = 0,
    required this.timestamp,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'text': text,
        'gestureCount': gestureCount,
        'timestamp': timestamp.toIso8601String(),
      };

  factory HistoryEntry.fromJson(Map<String, dynamic> json) => HistoryEntry(
        id: json['id'],
        text: json['text'],
        gestureCount: json['gestureCount'] ?? 0,
        timestamp: DateTime.parse(json['timestamp']),
      );
}

class UsageStats {
  final int totalGestures;
  final int totalWords;
  final int totalSessions;
  final double totalPracticeTimeMinutes;
  final Map<String, int> gestureFrequency;
  final Map<String, int> letterFrequency;
  final DateTime lastUpdated;

  UsageStats({
    this.totalGestures = 0,
    this.totalWords = 0,
    this.totalSessions = 0,
    this.totalPracticeTimeMinutes = 0,
    this.gestureFrequency = const {},
    this.letterFrequency = const {},
    required this.lastUpdated,
  });

  Map<String, dynamic> toJson() => {
        'totalGestures': totalGestures,
        'totalWords': totalWords,
        'totalSessions': totalSessions,
        'totalPracticeTimeMinutes': totalPracticeTimeMinutes,
        'gestureFrequency': gestureFrequency,
        'letterFrequency': letterFrequency,
        'lastUpdated': lastUpdated.toIso8601String(),
      };

  factory UsageStats.fromJson(Map<String, dynamic> json) => UsageStats(
        totalGestures: json['totalGestures'] ?? 0,
        totalWords: json['totalWords'] ?? 0,
        totalSessions: json['totalSessions'] ?? 0,
        totalPracticeTimeMinutes:
            (json['totalPracticeTimeMinutes'] ?? 0).toDouble(),
        gestureFrequency: Map<String, int>.from(json['gestureFrequency'] ?? {}),
        letterFrequency: Map<String, int>.from(json['letterFrequency'] ?? {}),
        lastUpdated: DateTime.parse(json['lastUpdated']),
      );

  UsageStats copyWith({
    int? totalGestures,
    int? totalWords,
    int? totalSessions,
    double? totalPracticeTimeMinutes,
    Map<String, int>? gestureFrequency,
    Map<String, int>? letterFrequency,
  }) =>
      UsageStats(
        totalGestures: totalGestures ?? this.totalGestures,
        totalWords: totalWords ?? this.totalWords,
        totalSessions: totalSessions ?? this.totalSessions,
        totalPracticeTimeMinutes:
            totalPracticeTimeMinutes ?? this.totalPracticeTimeMinutes,
        gestureFrequency: gestureFrequency ?? this.gestureFrequency,
        letterFrequency: letterFrequency ?? this.letterFrequency,
        lastUpdated: DateTime.now(),
      );
}

enum TypingMode {
  letter,
  number,
}
