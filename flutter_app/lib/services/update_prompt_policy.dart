class UpdatePromptPolicy {
  const UpdatePromptPolicy._();

  static bool shouldShow({
    required int installedBuild,
    required int latestBuild,
    required int lastPromptedBuild,
    required String latestDownloadUrl,
    required String lastPromptedDownloadUrl,
  }) {
    if (latestBuild <= installedBuild) return false;
    if (latestBuild > lastPromptedBuild) return true;

    final currentUrl = latestDownloadUrl.trim();
    return latestBuild == lastPromptedBuild &&
        currentUrl.isNotEmpty &&
        currentUrl != lastPromptedDownloadUrl.trim();
  }
}
