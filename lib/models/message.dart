class Message {
  final int id;
  final String text;
  final String sender; // 'user' | 'admin'
  final DateTime timestamp;
  final String type; // 'text'

  Message({
    required this.id,
    required this.text,
    required this.sender,
    required this.timestamp,
    required this.type,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'text': text,
      'sender': sender,
      'timestamp': timestamp.toIso8601String(),
      'type': type,
    };
  }

  factory Message.fromDb(Map<String, dynamic> json) {
    return Message(
      id: json['id'],
      text: json['text'],
      sender: json['sender'],
      timestamp: DateTime.parse(json['timestamp']),
      type: json['type'],
    );
  }
}
