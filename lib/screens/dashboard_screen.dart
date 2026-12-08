import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';

import '../api/api_service.dart';
import '../fcm_token_card.dart';
import '../models/user_profile.dart';
import '../notification_service.dart';
import '../services/local_notification_store.dart';
import 'inbox_screen.dart';
import 'profile_screen.dart';

class DashboardScreen extends StatefulWidget {
  final User user;

  const DashboardScreen({super.key, required this.user});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen>
    with WidgetsBindingObserver {
  static const Color _surfaceColor = Color(0xFFFFF8FF);

  UserProfile? _profile;
  int? _unreadCount;
  String? _profileError;
  String? _inboxError;
  bool _loadingProfile = true;
  StreamSubscription<RemoteMessage>? _messageSubscription;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _messageSubscription = NotificationService.onForegroundMessage.listen((_) {
      _loadUnreadCount();
    });
    _loadDashboardData();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _loadDashboardData();
    }
  }

  Future<void> _loadDashboardData() async {
    setState(() {
      _loadingProfile = true;
      _profileError = null;
    });

    try {
      final profile = await ApiService.login();
      if (mounted) setState(() => _profile = profile);

      try {
        final token = await FirebaseMessaging.instance.getToken();
        if (token != null) await ApiService.registerDevice(token);
      } catch (e) {
        debugPrint('[API] Gagal mendaftarkan perangkat: $e');
      }
    } catch (e) {
      debugPrint('[API] Gagal memuat profil dashboard: $e');
      if (mounted) setState(() => _profileError = e.toString());
    } finally {
      if (mounted) setState(() => _loadingProfile = false);
    }

    await _loadUnreadCount();
  }

  Future<void> _loadUnreadCount() async {
    var localUnreadCount = 0;
    try {
      final localItems = await LocalNotificationStore.getAll();
      localUnreadCount = localItems.where((item) => !item.isRead).length;
    } catch (e) {
      debugPrint('[Inbox] Gagal membaca notifikasi lokal: $e');
    }

    try {
      final page = await ApiService.getNotifications(unreadOnly: true);
      if (!mounted) return;
      setState(() {
        _unreadCount = page.unreadCount + localUnreadCount;
        _inboxError = null;
      });
    } catch (e) {
      debugPrint('[API] Gagal memuat jumlah notifikasi: $e');
      if (!mounted) return;
      setState(() {
        _unreadCount = localUnreadCount == 0 ? null : localUnreadCount;
        _inboxError = localUnreadCount == 0 ? e.toString() : null;
      });
    }
  }

  Future<void> _openInbox() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const InboxScreen()),
    );
    await _loadUnreadCount();
  }

  Future<void> _editProfile() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const ProfileScreen()),
    );
    await _loadDashboardData();
  }

  Future<void> _logout() async {
    try {
      final token = await FirebaseMessaging.instance.getToken();
      if (token != null) await ApiService.unregisterDevice(token);
    } catch (e) {
      debugPrint('[API] Gagal menghapus perangkat dari backend: $e');
    }
    await FirebaseAuth.instance.signOut();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _messageSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final profile = _profile;
    final email = profile?.email ?? widget.user.email ?? '-';
    final displayName =
        profile?.displayName ??
        widget.user.displayName ??
        (widget.user.email?.split('@').first ?? 'Pengguna');

    return Scaffold(
      backgroundColor: _surfaceColor,
      appBar: AppBar(
        backgroundColor: _surfaceColor,
        title: const Text('Dashboard'),
        actions: [
          IconButton(
            onPressed: _openInbox,
            tooltip: 'Kotak Masuk',
            icon: Badge(
              isLabelVisible: (_unreadCount ?? 0) > 0,
              label: Text('${_unreadCount ?? 0}'),
              child: const Icon(Icons.notifications_none),
            ),
          ),
          IconButton(
            onPressed: _logout,
            tooltip: 'Logout',
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadDashboardData,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
          children: [
            const SizedBox(height: 8),
            Center(
              child: CircleAvatar(
                radius: 38,
                backgroundColor: Colors.white,
                backgroundImage: const AssetImage('assets/images/profile.jpeg'),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              displayName,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: Color(0xFF24212A),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              email,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12, color: Color(0xFF514D58)),
            ),
            const SizedBox(height: 18),
            if (_loadingProfile)
              const LinearProgressIndicator(minHeight: 2)
            else if (_profileError != null)
              _DashboardError(
                message: _profileError!,
                onRetry: _loadDashboardData,
              ),
            _ProfileInfoCard(profile: profile, onEdit: _editProfile),
            const SizedBox(height: 8),
            Card(
              elevation: 2,
              shadowColor: Colors.black12,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              child: ListTile(
                leading: const Icon(Icons.inbox_outlined, size: 22),
                title: const Text(
                  'Kotak Masuk',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
                ),
                subtitle: Text(
                  _inboxError != null
                      ? 'Tidak dapat memuat status'
                      : _unreadCount == null
                      ? 'Memuat status notifikasi...'
                      : _unreadCount == 0
                      ? 'Semua sudah dibaca'
                      : '$_unreadCount notifikasi belum dibaca',
                  style: const TextStyle(fontSize: 12),
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: _openInbox,
              ),
            ),
            const SizedBox(height: 8),
            Theme(
              data: Theme.of(context).copyWith(
                dividerColor: Colors.transparent,
                splashColor: Colors.transparent,
              ),
              child: const ExpansionTile(
                tilePadding: EdgeInsets.symmetric(horizontal: 10),
                childrenPadding: EdgeInsets.zero,
                title: Text(
                  'Info teknis: FCM Token',
                  style: TextStyle(fontSize: 14),
                ),
                children: [FcmTokenCard()],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfileInfoCard extends StatelessWidget {
  final UserProfile? profile;
  final VoidCallback onEdit;

  const _ProfileInfoCard({required this.profile, required this.onEdit});

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 2,
      shadowColor: Colors.black12,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 8, 14, 6),
        child: Column(
          children: [
            _InfoRow(label: 'NIM', value: profile?.nim),
            _InfoRow(label: 'Program Studi', value: profile?.prodi),
            _InfoRow(label: 'Angkatan', value: profile?.angkatan?.toString()),
            _InfoRow(label: 'No. HP', value: profile?.phone),
            _InfoRow(label: 'Role', value: profile?.role),
            InkWell(
              onTap: onEdit,
              borderRadius: BorderRadius.circular(10),
              child: const Padding(
                padding: EdgeInsets.symmetric(vertical: 10),
                child: Row(
                  children: [
                    Expanded(child: Text('Ubah profil')),
                    Icon(Icons.edit, size: 18),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String? value;

  const _InfoRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(fontSize: 12, color: Color(0xFF85818C)),
            ),
          ),
          const SizedBox(width: 16),
          Flexible(
            child: Text(
              value?.isNotEmpty == true ? value! : '-',
              textAlign: TextAlign.right,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }
}

class _DashboardError extends StatelessWidget {
  final String message;
  final Future<void> Function() onRetry;

  const _DashboardError({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: Colors.red.shade50,
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Data profil belum dapat dimuat: $message',
                style: TextStyle(color: Colors.red.shade800, fontSize: 12),
              ),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: onRetry,
                  child: const Text('Coba lagi'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
