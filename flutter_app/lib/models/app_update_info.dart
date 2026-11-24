class AppUpdateInfo {
  const AppUpdateInfo({
    required this.latestVersion,
    required this.latestBuild,
    required this.changelog,
    required this.downloadUrl,
  });

  final String latestVersion;
  final int latestBuild;
  final List<String> changelog;
  final String downloadUrl;

  factory AppUpdateInfo.fromJson(Map<String, dynamic> json) {
    final rawChangelog = json['changelog'];
    final changelog = rawChangelog is List
        ? rawChangelog.map((entry) => entry.toString()).toList(growable: false)
        : const <String>[];

    return AppUpdateInfo(
      latestVersion: json['latest_version']?.toString() ?? '',
      latestBuild: int.tryParse(json['latest_build']?.toString() ?? '') ?? 0,
      changelog: changelog,
      downloadUrl: json['download_url']?.toString() ?? '',
    );
  }

  Uri? get downloadUri {
    final uri = Uri.tryParse(downloadUrl.trim());
    if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) return null;
    return uri;
  }
}
