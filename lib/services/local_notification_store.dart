import 'dart:convert';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/app_notification.dart';

class LocalNotificationStore {
  LocalNotificationStore._();

  static const String _storageKey = 'local_fcm_notifications';
  static final SharedPreferencesAsync _preferences = SharedPreferencesAsync();

  static Future<List<AppNotification>> getAll() async {
    final stored = await _preferences.getStringList(_storageKey) ?? const [];
    final notifications = stored
        .map(
          (item) => AppNotification.fromLocalJson(
            jsonDecode(item) as Map<String, dynamic>,
          ),
        )
        .toList();
    notifications.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return notifications;
  }

  static Future<void> saveMessage(RemoteMessage message) async {
    final data = Map<String, dynamic>.from(message.data);
    final title = message.notification?.title ?? data['title']?.toString();
    final body = message.notification?.body ?? data['body']?.toString();
    if ((title == null || title.isEmpty) &&
        (body == null || body.isEmpty) &&
        data.isEmpty) {
      return;
    }

    final createdAt = message.sentTime ?? DateTime.now();
    final localId =
        message.messageId ??
        '${createdAt.microsecondsSinceEpoch}-${title ?? ''}-${body ?? ''}';
    await saveNotification(
      AppNotification(
        id: -1,
        localId: localId,
        title: title?.isNotEmpty == true ? title! : 'Notifikasi',
        body: body?.isNotEmpty == true ? body! : '',
        imageUrl:
            message.notification?.android?.imageUrl ??
            message.notification?.apple?.imageUrl,
        data: data,
        targetType: 'device',
        createdAt: createdAt,
        isRead: false,
      ),
    );
  }

  static Future<void> saveNotification(AppNotification notification) async {
    final notifications = await getAll();
    if (notifications.any((item) => item.localId == notification.localId)) {
      return;
    }
    notifications.insert(0, notification);
    await _write(notifications);
  }

  static Future<void> markAsRead(String localId) async {
    final notifications = await getAll();
    final updated = notifications
        .map(
          (item) =>
              item.localId == localId ? item.copyWith(isRead: true) : item,
        )
        .toList();
    await _write(updated);
  }

  static Future<void> _write(List<AppNotification> notifications) async {
    await _preferences.setStringList(
      _storageKey,
      notifications.map((item) => jsonEncode(item.toLocalJson())).toList(),
    );
  }
}
