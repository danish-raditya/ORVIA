class Activity {
  final String id;
  final String name;
  final String description;
  final DateTime eventDate;
  final DateTime createdAt;
  final DateTime? updatedAt;

  const Activity({
    required this.id,
    required this.name,
    this.description = '',
    required this.eventDate,
    required this.createdAt,
    this.updatedAt,
  });

  Activity copyWith({
    String? id,
    String? name,
    String? description,
    DateTime? eventDate,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Activity(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      eventDate: eventDate ?? this.eventDate,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'description': description,
        'eventDate': eventDate.toIso8601String(),
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt?.toIso8601String(),
      };

  factory Activity.fromJson(Map<String, dynamic> json) => Activity(
        id: json['id'] as String,
        name: json['name'] as String,
        description: (json['description'] as String?) ?? '',
        eventDate: DateTime.parse(json['eventDate'] as String),
        createdAt: DateTime.parse(json['createdAt'] as String),
        updatedAt: json['updatedAt'] != null
            ? DateTime.parse(json['updatedAt'] as String)
            : null,
      );
}
