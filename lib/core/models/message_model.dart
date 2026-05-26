class MessageModel {
  final String id;
  final String sessionId;
  final String userId;
  final String role;
  final String content;
  final String? audioUrl;
  final DateTime createdAt;

  /// True while the model is still streaming its response
  final bool isStreaming;

  const MessageModel({
    required this.id,
    required this.sessionId,
    required this.userId,
    required this.role,
    required this.content,
    this.audioUrl,
    required this.createdAt,
    this.isStreaming = false,
  });

  factory MessageModel.fromJson(Map<String, dynamic> json) {
    return MessageModel(
      id: json['id'] as String,
      sessionId: json['session_id'] as String,
      userId: json['user_id'] as String,
      role: json['role'] as String,
      content: json['content'] as String? ?? '',
      audioUrl: json['audio_url'] as String?,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'session_id': sessionId,
      'user_id': userId,
      'role': role,
      'content': content,
      'audio_url': audioUrl,
      'created_at': createdAt.toIso8601String(),
    };
  }

  MessageModel copyWith({
    String? id,
    String? sessionId,
    String? userId,
    String? role,
    String? content,
    String? audioUrl,
    DateTime? createdAt,
    bool? isStreaming,
  }) {
    return MessageModel(
      id: id ?? this.id,
      sessionId: sessionId ?? this.sessionId,
      userId: userId ?? this.userId,
      role: role ?? this.role,
      content: content ?? this.content,
      audioUrl: audioUrl ?? this.audioUrl,
      createdAt: createdAt ?? this.createdAt,
      isStreaming: isStreaming ?? this.isStreaming,
    );
  }
}
