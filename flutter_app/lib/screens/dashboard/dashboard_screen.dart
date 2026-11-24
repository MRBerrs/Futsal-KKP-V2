import 'package:flutter/material.dart';
import '../../repositories/auth_repository.dart';
import '../../services/session_service.dart';

import '../login/login_screen.dart';
import '../jadwal/jadwal_hari_ini_screen.dart';
import '../admin/member_screen.dart';
import '../admin/lapangan_screen.dart';
import '../admin/booking_screen.dart';
import '../admin/pembayaran_screen.dart';
import '../admin/laporan_screen.dart';
import '../admin/settings_screen.dart';
import '../customer/catalog_screen.dart';
import '../customer/my_bookings_screen.dart';
import '../customer/profile_screen.dart';
import '../notifikasi/notification_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  String _nama = 'Pengguna';
  String _role = '';
  int _selectedIndex = 0;
  final _session = SessionService();
  final _authRepository = AuthRepository();

  @override
  void initState() {
    super.initState();
    _loadUser();
  }

  Future<void> _loadUser() async {
    final user = await _session.currentUser();
    if (!mounted) return;
    setState(() {
      _nama = user?.name ?? 'Pengguna';
      _role = user?.role ?? '';
    });
  }

  Future<void> _logout() async {
    await _authRepository.logout();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (_) => false,
    );
  }

  void _openPage(Widget page) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));
  }

  Widget _pageForIndex(int index, bool isStaff, bool isCustomer) {
    if (isCustomer) {
      return index == 1 ? const CatalogScreen() : const MyBookingsScreen();
    }
    if (isStaff) return const JadwalHariIniScreen();
    if (index == 1) return const BookingScreen();
    if (index == 2) return const JadwalHariIniScreen();
    return const LaporanScreen();
  }

  @override
  Widget build(BuildContext context) {
    final isStaff = _role == 'staff';
    final isCustomer = _role == 'customer';
    final isAdmin = _role == 'admin';
    final navigationItems = isStaff
        ? const [
            NavigationDestination(
                icon: Icon(Icons.home_outlined),
                selectedIcon: Icon(Icons.home),
                label: 'Beranda'),
            NavigationDestination(
                icon: Icon(Icons.calendar_month_outlined),
                selectedIcon: Icon(Icons.calendar_month),
                label: 'Jadwal'),
          ]
        : isCustomer
            ? const [
                NavigationDestination(
                    icon: Icon(Icons.home_outlined),
                    selectedIcon: Icon(Icons.home),
                    label: 'Beranda'),
                NavigationDestination(
                    icon: Icon(Icons.sports_soccer_outlined),
                    selectedIcon: Icon(Icons.sports_soccer),
                    label: 'Lapangan'),
                NavigationDestination(
                    icon: Icon(Icons.history_outlined),
                    selectedIcon: Icon(Icons.history),
                    label: 'Booking Saya'),
              ]
            : const [
                NavigationDestination(
                    icon: Icon(Icons.home_outlined),
                    selectedIcon: Icon(Icons.home),
                    label: 'Beranda'),
                NavigationDestination(
                    icon: Icon(Icons.event_outlined),
                    selectedIcon: Icon(Icons.event),
                    label: 'Booking'),
                NavigationDestination(
                    icon: Icon(Icons.calendar_month_outlined),
                    selectedIcon: Icon(Icons.calendar_month),
                    label: 'Jadwal'),
                NavigationDestination(
                    icon: Icon(Icons.assessment_outlined),
                    selectedIcon: Icon(Icons.assessment),
                    label: 'Laporan'),
              ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('jR Futsal'),
        actions: [
          if (isAdmin)
            IconButton(
              tooltip: 'Pengaturan operasional',
              onPressed: () => _openPage(const SettingsScreen()),
              icon: const Icon(Icons.settings_outlined),
            ),
          IconButton(
            tooltip: 'Notifikasi',
            onPressed: () => _openPage(const NotificationScreen()),
            icon: const Icon(Icons.notifications_none),
          ),
          IconButton(onPressed: _logout, icon: const Icon(Icons.logout)),
        ],
      ),
      body: _selectedIndex == 0
          ? ListView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
              children: [
                Text('Selamat datang,',
                    style: Theme.of(context).textTheme.bodyLarge),
                const SizedBox(height: 2),
                Text(_nama,
                    style: Theme.of(context)
                        .textTheme
                        .headlineMedium
                        ?.copyWith(fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                Text(_role.toUpperCase(),
                    style: Theme.of(context)
                        .textTheme
                        .labelMedium
                        ?.copyWith(letterSpacing: 1.2)),
                const SizedBox(height: 28),
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.primary,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Operasional hari ini',
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleMedium
                                      ?.copyWith(
                                          color: Theme.of(context)
                                              .colorScheme
                                              .onPrimary,
                                          fontWeight: FontWeight.bold)),
                              const SizedBox(height: 6),
                              Text(
                                  'Pantau jadwal dan kelola aktivitas lapangan.',
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodyMedium
                                      ?.copyWith(
                                          color: Theme.of(context)
                                              .colorScheme
                                              .onPrimary
                                              .withValues(alpha: 0.72))),
                            ]),
                      ),
                      Icon(
                        Icons.sports_soccer,
                        color: Theme.of(context).colorScheme.onPrimary,
                        size: 42,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                Text('Akses cepat',
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(fontWeight: FontWeight.bold)),
                const SizedBox(height: 12),
                if (isAdmin) ...[
                  _ActionTile(
                      icon: Icons.groups_outlined,
                      title: 'Data Member',
                      subtitle: 'Kelola data penyewa',
                      onTap: () => _openPage(const MemberScreen())),
                  _ActionTile(
                      icon: Icons.sports_soccer_outlined,
                      title: 'Data Lapangan',
                      subtitle: 'Atur tarif dan status lapangan',
                      onTap: () => _openPage(const LapanganScreen())),
                  _ActionTile(
                      icon: Icons.payments_outlined,
                      title: 'Pembayaran',
                      subtitle: 'Catat transaksi masuk',
                      onTap: () => _openPage(const PembayaranScreen())),
                ],
                if (isAdmin || isStaff)
                  _ActionTile(
                      icon: Icons.calendar_today_outlined,
                      title: 'Jadwal Hari Ini',
                      subtitle: 'Lihat slot tersedia dan terpesan',
                      onTap: () => _openPage(const JadwalHariIniScreen())),
                if (isCustomer) ...[
                  _ActionTile(
                      icon: Icons.sports_soccer_outlined,
                      title: 'Cari Lapangan',
                      subtitle: 'Lihat lapangan, fasilitas, dan harga',
                      onTap: () => _openPage(const CatalogScreen())),
                  _ActionTile(
                      icon: Icons.history,
                      title: 'Booking Saya',
                      subtitle: 'Lihat status dan riwayat booking',
                      onTap: () => _openPage(const MyBookingsScreen())),
                  _ActionTile(
                      icon: Icons.person_outline,
                      title: 'Profil Saya',
                      subtitle: 'Ubah data akun dan kontak',
                      onTap: () => _openPage(const ProfileScreen())),
                ],
              ],
            )
          : _pageForIndex(_selectedIndex, isStaff, isCustomer),
      bottomNavigationBar: NavigationBar(
        destinations: navigationItems,
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) =>
            setState(() => _selectedIndex = index),
      ),
    );
  }
}

class _ActionTile extends StatelessWidget {
  const _ActionTile(
      {required this.icon,
      required this.title,
      required this.subtitle,
      required this.onTap});

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        tileColor: Theme.of(context).colorScheme.surfaceContainerHighest,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        leading: Icon(icon, color: Theme.of(context).colorScheme.primary),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.chevron_right),
      ),
    );
  }
}
