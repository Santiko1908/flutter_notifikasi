// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import 'package:flutter_firebase_auth/main.dart';
import 'package:flutter_firebase_auth/models/app_notification.dart';
import 'package:flutter_firebase_auth/models/user_profile.dart';
import 'package:flutter_firebase_auth/services/local_notification_store.dart';

void main() {
  testWidgets('App renders authentication title', (WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(home: LoginScreen()));
    expect(find.text('Selamat Datang!'), findsOneWidget);
    expect(find.text('LOGIN'), findsOneWidget);
  });

  group('UserProfile.fromJson', () {
    test('membaca semua field', () {
      final user = UserProfile.fromJson({
        'id': 6,
        'email': 'ani@gmail.com',
        'name': 'Ani',
        'nim': '2401001',
        'prodi': 'Teknik Informatika',
        'angkatan': 2024,
        'phone': '081234567890',
        'photo_url': null,
        'role': 'mahasiswa',
        'last_login_at': '2026-11-30T18:41:32',
      });

      expect(user.id, 6);
      expect(user.nim, '2401001');
      expect(user.angkatan, 2024);
      expect(user.lastLoginAt, DateTime(2026, 11, 30, 18, 41, 32));
      expect(user.isComplete, isTrue);
    });

    test('profil belum lengkap jika NIM kosong', () {
      final user = UserProfile.fromJson({
        'id': 1,
        'email': 'baru@gmail.com',
        'role': 'mahasiswa',
      });

      expect(user.isComplete, isFalse);
      expect(user.displayName, 'baru@gmail.com');
    });
  });

  test('AppNotification.fromJson & toDetailMap', () {
    final notification = AppNotification.fromJson({
      'id': 3,
      'title': 'Hai',
      'body': 'Isi',
      'image_url': null,
      'data': {'kategori': 'pengumuman'},
      'target_type': 'user',
      'created_at': '2026-11-30T18:41:33',
      'is_read': false,
      'read_at': null,
    });

    expect(notification.isRead, isFalse);
    expect(notification.data['kategori'], 'pengumuman');
    expect(notification.toDetailMap()['notification_id'], '3');
  });

  test('NotificationPage membaca format response API', () {
    final page = NotificationPage.fromJson({
      'success': true,
      'data': [
        {
          'id': 3,
          'title': 'Hai',
          'body': 'Isi',
          'image_url': null,
          'data': {'kategori': 'pengumuman'},
          'target_type': 'user',
          'created_at': '2026-11-30T18:41:33',
          'is_read': false,
          'read_at': null,
        },
      ],
      'unread_count': 1,
    });

    expect(page.items, hasLength(1));
    expect(page.items.single.title, 'Hai');
    expect(page.unreadCount, 1);
  });

  test(
    'notifikasi FCM lokal tersimpan, deduplikasi, dan bisa dibaca',
    () async {
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      final notification = AppNotification(
        id: -1,
        localId: 'message-1',
        title: 'Pengumuman',
        body: 'Jadwal kelas diperbarui',
        data: const {'kategori': 'kelas'},
        targetType: 'device',
        createdAt: DateTime(2026, 12, 9),
        isRead: false,
      );

      await LocalNotificationStore.saveNotification(notification);
      await LocalNotificationStore.saveNotification(notification);

      expect(await LocalNotificationStore.getAll(), hasLength(1));
      await LocalNotificationStore.markAsRead('message-1');
      expect((await LocalNotificationStore.getAll()).single.isRead, isTrue);
    },
  );
}
