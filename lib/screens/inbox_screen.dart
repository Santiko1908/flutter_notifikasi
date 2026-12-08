import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';

import '../api/api_service.dart';
import '../models/app_notification.dart';
import '../notification_detail_screen.dart';
import '../notification_service.dart';
import '../services/local_notification_store.dart';

class InboxScreen extends StatefulWidget {
  const InboxScreen({super.key});

  @override
  State<InboxScreen> createState() => _InboxScreenState();
}

class _InboxScreenState extends State<InboxScreen> with WidgetsBindingObserver {
  bool _loading = true;
  bool _unreadOnly = false;
  NotificationPage? _page;
  String? _error;
  StreamSubscription<RemoteMessage>? _messageSubscription;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _messageSubscription = NotificationService.onForegroundMessage.listen((_) {
      _load();
    });
    _load();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _load();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _messageSubscription?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    List<AppNotification> localItems = [];
    Object? localError;
    try {
      localItems = await LocalNotificationStore.getAll();
    } catch (e) {
      localError = e;
      debugPrint('[Inbox] Gagal membaca notifikasi lokal: $e');
    }

    NotificationPage? apiPage;
    Object? apiError;
    try {
      apiPage = await ApiService.getNotifications(unreadOnly: _unreadOnly);
    } catch (e) {
      apiError = e;
    }

    if (!mounted) return;

    final apiItems = apiPage?.items ?? const <AppNotification>[];
    final apiIds = apiItems.map((item) => item.id.toString()).toSet();
    final mergedItems = [
      ...apiItems,
      ...localItems.where(
        (item) => !apiIds.contains(item.data['notification_id']?.toString()),
      ),
    ]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    final visibleItems = _unreadOnly
        ? mergedItems.where((item) => !item.isRead).toList()
        : mergedItems;

    final localUnreadCount = localItems
        .where(
          (item) =>
              !item.isRead &&
              !apiIds.contains(item.data['notification_id']?.toString()),
        )
        .length;
    final errors = [
      if (apiError != null) apiError.toString(),
      if (localError != null) localError.toString(),
    ];

    setState(() {
      _page = NotificationPage(
        items: visibleItems,
        unreadCount: (apiPage?.unreadCount ?? 0) + localUnreadCount,
      );
      _loading = false;
      _error = visibleItems.isEmpty && errors.isNotEmpty
          ? errors.join('\n')
          : null;
    });
  }

  Future<void> _open(AppNotification notification) async {
    try {
      if (notification.isLocal) {
        await LocalNotificationStore.markAsRead(notification.localId!);
      } else if (!notification.isRead) {
        await ApiService.markNotificationRead(notification.id);
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Gagal memperbarui status: $e')));
    }

    if (!mounted) return;
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) =>
            NotificationDetailScreen(data: notification.toDetailMap()),
      ),
    );
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Kotak Masuk')),
      body: Column(
        children: [
          SwitchListTile(
            title: const Text('Tampilkan belum dibaca saja'),
            value: _unreadOnly,
            onChanged: (value) {
              setState(() => _unreadOnly = value);
              _load();
            },
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Gagal memuat kotak masuk:\n$_error',
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 12),
                          FilledButton(
                            onPressed: _load,
                            child: const Text('Coba lagi'),
                          ),
                        ],
                      ),
                    ),
                  )
                : RefreshIndicator(
                    onRefresh: _load,
                    child: (_page?.items.isEmpty ?? true)
                        ? ListView(
                            children: const [
                              SizedBox(height: 160),
                              Center(child: Text('Belum ada notifikasi')),
                            ],
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.all(12),
                            itemCount: _page!.items.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 8),
                            itemBuilder: (context, index) {
                              final notification = _page!.items[index];
                              return Card(
                                child: ListTile(
                                  leading: Icon(
                                    notification.isRead
                                        ? Icons.notifications_none
                                        : Icons.notifications_active,
                                    color: notification.isRead
                                        ? Colors.grey
                                        : Colors.blue,
                                  ),
                                  title: Text(
                                    notification.title,
                                    style: TextStyle(
                                      fontWeight: notification.isRead
                                          ? FontWeight.normal
                                          : FontWeight.bold,
                                    ),
                                  ),
                                  subtitle: Text(
                                    notification.body,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  trailing: Text(
                                    '${notification.createdAt.day}/${notification.createdAt.month}',
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                  onTap: () => _open(notification),
                                ),
                              );
                            },
                          ),
                  ),
          ),
        ],
      ),
    );
  }
}
