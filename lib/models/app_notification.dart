class AppNotification {
  final int id;
  final String title;
  final String body;
  final String? imageUrl;
  final Map<String, dynamic> data;
  final String targetType;
  final DateTime createdAt;
  final bool isRead;
  final String? localId;

  const AppNotification({
    required this.id,
    required this.title,
    required this.body,
    this.imageUrl,
    required this.data,
    required this.targetType,
    required this.createdAt,
    required this.isRead,
    this.localId,
  });

  bool get isLocal => localId != null;

  factory AppNotification.fromJson(Map<String, dynamic> json) {
    return AppNotification(
      id: json['id'] is int
          ? json['id'] as int
          : int.parse(json['id'].toString()),
      title: json['title'] as String,
      body: json['body'] as String,
      imageUrl: json['image_url'] as String?,
      data: Map<String, dynamic>.from(json['data'] as Map? ?? {}),
      targetType: json['target_type'] as String? ?? 'user',
      createdAt: DateTime.parse(json['created_at'] as String),
      isRead: json['is_read'] == true,
    );
  }

  Map<String, dynamic> toDetailMap() => {
    'title': title,
    'body': body,
    ...data,
    'notification_id': localId ?? id.toString(),
  };

  factory AppNotification.fromLocalJson(Map<String, dynamic> json) {
    return AppNotification(
      id: -1,
      localId: json['local_id'] as String,
      title: json['title'] as String,
      body: json['body'] as String,
      imageUrl: json['image_url'] as String?,
      data: Map<String, dynamic>.from(json['data'] as Map? ?? {}),
      targetType: 'device',
      createdAt: DateTime.parse(json['created_at'] as String),
      isRead: json['is_read'] == true,
    );
  }

  Map<String, dynamic> toLocalJson() => {
    'local_id': localId,
    'title': title,
    'body': body,
    'image_url': imageUrl,
    'data': data,
    'created_at': createdAt.toIso8601String(),
    'is_read': isRead,
  };

  AppNotification copyWith({bool? isRead}) => AppNotification(
    id: id,
    title: title,
    body: body,
    imageUrl: imageUrl,
    data: data,
    targetType: targetType,
    createdAt: createdAt,
    isRead: isRead ?? this.isRead,
    localId: localId,
  );
}

class NotificationPage {
  final List<AppNotification> items;
  final int unreadCount;

  const NotificationPage({required this.items, required this.unreadCount});

  factory NotificationPage.fromJson(Map<String, dynamic> json) {
    final responseData = json['data'];
    final List<dynamic> rawItems;
    final dynamic rawUnreadCount;

    if (responseData is List) {
      rawItems = responseData;
      rawUnreadCount = json['unread_count'];
    } else if (responseData is Map<String, dynamic> &&
        responseData['items'] is List) {
      rawItems = responseData['items'] as List<dynamic>;
      rawUnreadCount = json['unread_count'] ?? responseData['unread_count'];
    } else {
      throw const FormatException(
        'Format daftar notifikasi dari server tidak valid',
      );
    }

    if (rawUnreadCount is! num) {
      throw const FormatException(
        'Jumlah notifikasi belum dibaca dari server tidak valid',
      );
    }

    return NotificationPage(
      items: rawItems
          .map(
            (item) => AppNotification.fromJson(
              Map<String, dynamic>.from(item as Map),
            ),
          )
          .toList(),
      unreadCount: rawUnreadCount.toInt(),
    );
  }
}
