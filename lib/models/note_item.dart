/// LW11: one shopping note that is saved on the device as JSON.
class NoteItem {
  final String id;
  final String title;
  final String dateText;
  final bool isCompleted;

  const NoteItem({
    required this.id,
    required this.title,
    required this.dateText,
    this.isCompleted = false,
  });

  NoteItem copyWith({bool? isCompleted}) => NoteItem(
        id: id,
        title: title,
        dateText: dateText,
        isCompleted: isCompleted ?? this.isCompleted,
      );

  /// Object -> Map (jsonEncode turns the Map into text).
  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'dateText': dateText,
        'isCompleted': isCompleted,
      };

  /// Map -> object, with safe defaults if a field is missing.
  factory NoteItem.fromJson(Map<String, dynamic> json) => NoteItem(
        id: json['id']?.toString() ?? '',
        title: json['title'] as String? ?? '',
        dateText: json['dateText'] as String? ?? '',
        isCompleted: json['isCompleted'] as bool? ?? false,
      );
}
