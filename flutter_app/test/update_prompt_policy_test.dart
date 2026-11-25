import 'package:flutter_test/flutter_test.dart';
import 'package:futsal_app/services/update_prompt_policy.dart';

void main() {
  group('UpdatePromptPolicy.shouldShow', () {
    test('does not prompt when the installed build is current or newer', () {
      expect(
        UpdatePromptPolicy.shouldShow(
          installedBuild: 4,
          latestBuild: 4,
          lastPromptedBuild: 0,
          latestDownloadUrl: '',
          lastPromptedDownloadUrl: '',
        ),
        isFalse,
      );
      expect(
        UpdatePromptPolicy.shouldShow(
          installedBuild: 5,
          latestBuild: 4,
          lastPromptedBuild: 0,
          latestDownloadUrl: '',
          lastPromptedDownloadUrl: '',
        ),
        isFalse,
      );
    });

    test('prompts for a build newer than the installed build', () {
      expect(
        UpdatePromptPolicy.shouldShow(
          installedBuild: 3,
          latestBuild: 4,
          lastPromptedBuild: 0,
          latestDownloadUrl: '',
          lastPromptedDownloadUrl: '',
        ),
        isTrue,
      );
    });

    test('does not repeat a deferred prompt for the same release and link', () {
      expect(
        UpdatePromptPolicy.shouldShow(
          installedBuild: 3,
          latestBuild: 4,
          lastPromptedBuild: 4,
          latestDownloadUrl: 'https://example.com/app.apk',
          lastPromptedDownloadUrl: 'https://example.com/app.apk',
        ),
        isFalse,
      );
    });

    test('re-prompts when a download link is added after the user deferred',
        () {
      expect(
        UpdatePromptPolicy.shouldShow(
          installedBuild: 3,
          latestBuild: 4,
          lastPromptedBuild: 4,
          latestDownloadUrl: 'https://example.com/app.apk',
          lastPromptedDownloadUrl: '',
        ),
        isTrue,
      );
    });

    test('re-prompts when the release download link changes', () {
      expect(
        UpdatePromptPolicy.shouldShow(
          installedBuild: 3,
          latestBuild: 4,
          lastPromptedBuild: 4,
          latestDownloadUrl: 'https://example.com/new-app.apk',
          lastPromptedDownloadUrl: 'https://example.com/old-app.apk',
        ),
        isTrue,
      );
    });
  });
}
