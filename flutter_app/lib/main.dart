import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import 'core/theme/app_theme.dart';
import 'models/app_update_info.dart';
import 'services/api_client.dart';
import 'services/app_release_notes.dart';
import 'services/update_prompt_policy.dart';
import 'screens/dashboard/dashboard_screen.dart';
import 'screens/login/login_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    systemNavigationBarColor: AppTheme.bgDark,
    systemNavigationBarIconBrightness: Brightness.light,
    systemNavigationBarDividerColor: AppTheme.bgDark,
    systemNavigationBarContrastEnforced: false,
  ));
  ApiClient.onUnauthorized = () {
    final navigator = appNavigatorKey.currentState;
    if (navigator == null) return;
    navigator.pushAndRemoveUntil<void>(
      MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
      (_) => false,
    );
  };
  ApiClient.onServerUnavailable = () {
    final context = appNavigatorKey.currentContext;
    if (context == null || !context.mounted) return;
    ScaffoldMessenger.maybeOf(context)
      ?..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text(
            'Server sedang tidak dapat dihubungi. Periksa internet atau hubungi Admin jR Futsal.',
          ),
        ),
      );
  };
  final preferences = await SharedPreferences.getInstance();
  final hasSession = preferences.getString('token') != null;
  runApp(FutsalApp(hasSession: hasSession));
}

final GlobalKey<NavigatorState> appNavigatorKey = GlobalKey<NavigatorState>();

class FutsalApp extends StatefulWidget {
  const FutsalApp({super.key, required this.hasSession});

  final bool hasSession;

  @override
  State<FutsalApp> createState() => _FutsalAppState();
}

class _FutsalAppState extends State<FutsalApp> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _showReleaseNotesAndCheckUpdates();
    });
  }

  Future<void> _showReleaseNotesAndCheckUpdates() async {
    try {
      final packageInfo = await PackageInfo.fromPlatform();
      if (!mounted) return;

      final preferences = await SharedPreferences.getInstance();
      final currentBuild = packageInfo.buildNumber;
      final seenBuild = preferences.getString('changelog_seen_build');
      if (seenBuild != currentBuild && currentReleaseNotes.isNotEmpty) {
        final context = appNavigatorKey.currentContext;
        if (context != null && context.mounted) {
          await showDialog<void>(
            context: context,
            builder: (dialogContext) => AlertDialog(
              title: Text('Yang baru di jR Futsal ${packageInfo.version}'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: currentReleaseNotes
                      .map((note) => Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Text('\u2022  $note'),
                          ))
                      .toList(),
                ),
              ),
              actions: [
                FilledButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  child: const Text('Mengerti'),
                ),
              ],
            ),
          );
        }
        await preferences.setString('changelog_seen_build', currentBuild);
      }

      if (!mounted) return;
      final response = await ApiClient().request('app_update.php');
      final rawData = response['data'];
      if (rawData is! Map) return;

      final update = AppUpdateInfo.fromJson(
        Map<String, dynamic>.from(rawData),
      );
      final installedBuild = int.tryParse(currentBuild) ?? 0;
      final promptedBuild = preferences.getInt('update_prompted_build') ?? 0;
      final promptedDownloadUrl =
          preferences.getString('update_prompted_download_url') ?? '';
      if (!UpdatePromptPolicy.shouldShow(
        installedBuild: installedBuild,
        latestBuild: update.latestBuild,
        lastPromptedBuild: promptedBuild,
        latestDownloadUrl: update.downloadUrl,
        lastPromptedDownloadUrl: promptedDownloadUrl,
      )) {
        return;
      }

      if (!mounted) return;
      final context = appNavigatorKey.currentContext;
      if (context == null || !context.mounted) return;
      final deferred = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text('Pembaruan tersedia: ${update.latestVersion}'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Build ${update.latestBuild} sudah tersedia.'),
                if (update.changelog.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  const Text('Perubahan:'),
                  const SizedBox(height: 8),
                  ...update.changelog.map(
                    (note) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text('\u2022  $note'),
                    ),
                  ),
                ],
                if (update.downloadUri == null) ...[
                  const SizedBox(height: 12),
                  const Text(
                    'Tautan unduhan belum tersedia. Hubungi admin untuk mendapatkan pembaruan.',
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Nanti'),
            ),
            if (update.downloadUri case final Uri downloadUri)
              FilledButton(
                onPressed: () async {
                  Navigator.of(dialogContext).pop(false);
                  final opened = await launchUrl(
                    downloadUri,
                    mode: LaunchMode.externalApplication,
                  );
                  if (!opened) {
                    final appContext = appNavigatorKey.currentContext;
                    if (appContext != null && appContext.mounted) {
                      ScaffoldMessenger.maybeOf(appContext)?.showSnackBar(
                        const SnackBar(
                          content: Text('Tautan pembaruan tidak dapat dibuka.'),
                        ),
                      );
                    }
                  }
                },
                child: const Text('Unduh'),
              ),
          ],
        ),
      );
      if (deferred == true) {
        await preferences.setInt('update_prompted_build', update.latestBuild);
        await preferences.setString(
          'update_prompted_download_url',
          update.downloadUrl.trim(),
        );
      }
    } catch (_) {
      // Informasi versi bersifat tambahan; kegagalan jaringan tidak memblokir login.
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: appNavigatorKey,
      title: 'jR Futsal',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      builder: (context, child) => ColoredBox(
        color: AppTheme.bgDark,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1120),
            child: child ?? const SizedBox.shrink(),
          ),
        ),
      ),
      home: widget.hasSession ? const DashboardScreen() : const LoginScreen(),
    );
  }
}
