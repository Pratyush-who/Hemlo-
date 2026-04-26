import 'dart:convert';

class StatusModel {
  const StatusModel({
    required this.id,
    required this.title,
    required this.message,
    required this.duration,
    required this.isActive,
  });

  final String id;
  final String title;
  final String message;
  final Duration duration;
  final bool isActive;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'message': message,
      'durationMs': duration.inMilliseconds,
      'isActive': isActive,
    };
  }

  String toJson() => jsonEncode(toMap());

  factory StatusModel.fromMap(Map<String, dynamic> map) {
    return StatusModel(
      id: map['id'] as String,
      title: map['title'] as String,
      message: map['message'] as String,
      duration: Duration(milliseconds: map['durationMs'] as int),
      isActive: map['isActive'] as bool,
    );
  }

  factory StatusModel.fromJson(String source) {
    return StatusModel.fromMap(jsonDecode(source) as Map<String, dynamic>);
  }

  StatusModel copyWith({
    String? id,
    String? title,
    String? message,
    Duration? duration,
    bool? isActive,
  }) {
    return StatusModel(
      id: id ?? this.id,
      title: title ?? this.title,
      message: message ?? this.message,
      duration: duration ?? this.duration,
      isActive: isActive ?? this.isActive,
    );
  }
}
