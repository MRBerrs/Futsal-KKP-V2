import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';

class AppBuildInfoLabel extends StatefulWidget {
  const AppBuildInfoLabel({super.key});

  @override
  State<AppBuildInfoLabel> createState() => _AppBuildInfoLabelState();
}

class _AppBuildInfoLabelState extends State<AppBuildInfoLabel> {
  late final Future<PackageInfo> _packageInfo = PackageInfo.fromPlatform();

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<PackageInfo>(
      future: _packageInfo,
      builder: (context, snapshot) {
        final version = snapshot.data;
        if (version == null) return const SizedBox(height: 16);

        return Text(
          '\u00A9 ${DateTime.now().year} jR Futsal  \u2022  v${version.version}+${version.buildNumber}',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
        );
      },
    );
  }
}
