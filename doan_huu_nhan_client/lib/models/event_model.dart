class EventModel {
  final String id;
  final String title;
  final String description;
  final DateTime startTime;
  final DateTime endTime;
  final String categoryColor;
  final String createdBy;
  final bool isVisible;
  final String type;
  final bool isCompleted;

  EventModel({
    required this.id,
    required this.title,
    required this.description,
    required this.startTime,
    required this.endTime,
    required this.categoryColor,
    required this.createdBy,
    this.isVisible = true,
    this.type = 'event',
    this.isCompleted = false,
  });

  factory EventModel.fromJson(Map<String, dynamic> json) {
    // Handle category color - can be from categoryId object or direct
    String color = '0xFF4285F4'; // default color
    if (json['categoryId'] != null) {
      if (json['categoryId'] is Map) {
        color = json['categoryId']['color'] ?? '0xFF4285F4';
      }
    }

    // Handle createdBy - can be string or object
    String createdById = '';
    if (json['createdBy'] != null) {
      if (json['createdBy'] is String) {
        createdById = json['createdBy'];
      } else if (json['createdBy'] is Map) {
        createdById = json['createdBy']['_id'] ?? '';
      }
    }

    return EventModel(
      id: json['_id'] ?? '',
      title: json['title'] ?? '',
      description: json['description'] ?? '',
      startTime: DateTime.parse(json['startTime']),
      endTime: DateTime.parse(json['endTime']),
      categoryColor: color,
      createdBy: createdById,
      isVisible: json['isVisible'] ?? true,
      type: json['type'] ?? 'event',
      isCompleted: json['isCompleted'] ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      '_id': id,
      'title': title,
      'description': description,
      'startTime': startTime.toIso8601String(),
      'endTime': endTime.toIso8601String(),
      'categoryColor': categoryColor,
      'createdBy': createdBy,
      'isVisible': isVisible,
      'type': type,
      'isCompleted': isCompleted,
    };
  }
}
