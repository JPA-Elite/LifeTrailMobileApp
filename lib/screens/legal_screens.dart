import 'package:flutter/material.dart';

const String _legalUpdated = 'December 28, 2026';

/// Shared page frame for the standalone legal pages: back arrow in the app
/// bar, readable width cap, and padding that works on phones and tablets.
class LegalPageScaffold extends StatelessWidget {
  final String title;
  final Widget child;

  const LegalPageScaffold({super.key, required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
              children: [child],
            ),
          ),
        ),
      ),
    );
  }
}

class TermsOfServiceScreen extends StatelessWidget {
  const TermsOfServiceScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return LegalPageScaffold(
      title: 'Terms of Service',
      child: TermsOfServiceContent(scheme: scheme),
    );
  }
}

class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return LegalPageScaffold(
      title: 'Privacy Policy',
      child: PrivacyPolicyContent(scheme: scheme),
    );
  }
}

/// Terms content shared by the Settings tab and the standalone page.
class TermsOfServiceContent extends StatelessWidget {
  final ColorScheme scheme;

  const TermsOfServiceContent({super.key, required this.scheme});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 4),
        const Text(
          'Terms of Service',
          key: ValueKey('settings_terms_title'),
          style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 4),
        Text(
          'Last updated: $_legalUpdated',
          style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
        ),
        const SizedBox(height: 16),
        _PlainSection(
          scheme,
          '1. Acceptance',
          'By installing or playing Life Trail you agree to these terms. If you '
              'do not agree, please stop using the app and remove it from your '
              'device.',
        ),
        _PlainSection(
          scheme,
          '2. The game',
          'Life Trail is a single-player, offline life-simulation game provided '
              'for personal entertainment. It is not a substitute for medical, '
              'financial, legal, or other professional advice. Events, people, '
              'businesses, and places in the game are fictional.',
        ),
        _PlainSection(
          scheme,
          '3. Your save data',
          'Progress is saved automatically on this device. There is no account, '
              'cloud sync, or online backup run by the game. Using Reset all '
              'progress in Settings, clearing the app\'s storage, or '
              'uninstalling the app removes that data permanently. You are '
              'responsible for keeping your device safe.',
        ),
        _PlainSection(
          scheme,
          '4. Privacy',
          'Life Trail does not collect personal information. It has no account '
              'system, advertising, analytics, tracking SDKs, or social features, '
              'and it does not send your save data anywhere. The app works '
              'entirely offline; any network access your device performs for '
              'installing or updating the app is handled by your app store, not '
              'by Life Trail. See the Privacy Policy for details about what is '
              'stored on your device.',
        ),
        _PlainSection(
          scheme,
          '5. Purchases',
          'This build is free to play. It contains no in-app purchases, '
              'loot boxes, subscriptions, or advertisements.',
        ),
        _PlainSection(
          scheme,
          '6. Fair use',
          'You may play Life Trail for personal enjoyment. Please do not sell, '
              'redistribute, or claim the game or its original content as your '
              'own. Do not use the app in a way that breaks the law or harms '
              'others.',
        ),
        _PlainSection(
          scheme,
          '7. Availability and changes',
          'The game is provided "as is" and may change, be updated, or be '
              'discontinued at any time. These terms may be revised; the date at '
              'the top of this page shows the latest revision.',
        ),
        _PlainSection(
          scheme,
          '8. Limitation of liability',
          'To the fullest extent allowed by law, the developer is not liable for '
              'any loss of save data, device storage, or other damages arising '
              'from your use of the app. Nothing here limits rights that cannot '
              'be limited by law.',
        ),
        _PlainSection(
          scheme,
          '9. Contact',
          'Life Trail has no online account or support portal. If you need help, '
              'use the documentation or store listing provided with the app.',
        ),
        const SizedBox(height: 6),
        Text(
          'Thank you for taking a quiet walk on the Life Trail.',
          style: TextStyle(
            fontSize: 13,
            fontStyle: FontStyle.italic,
            color: scheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

/// Privacy Policy written from the actual app behaviour: everything is stored
/// locally in SharedPreferences, and the app has no account, analytics, ads,
/// or network code.
class PrivacyPolicyContent extends StatelessWidget {
  final ColorScheme scheme;

  const PrivacyPolicyContent({super.key, required this.scheme});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 4),
        const Text(
          'Privacy Policy',
          key: ValueKey('privacy_policy_title'),
          style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 4),
        Text(
          'Last updated: $_legalUpdated',
          style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
        ),
        const SizedBox(height: 14),
        _SummaryCard(scheme),
        const SizedBox(height: 10),
        _PolicySection(
          scheme,
          1,
          'Introduction',
          [
            'Life Trail is a single-player, offline life-simulation game. This '
                'Privacy Policy explains what information the game stores, where '
                'it is kept, and the choices you have.',
            'In short: the game keeps your progress and your sound setting on '
                'your own device. It does not create an account, does not ask '
                'for personal details, and does not send your information to '
                'the developer or to anyone else.',
          ],
        ),
        _PolicySection(
          scheme,
          2,
          'Information We Collect',
          [
            'The developer does not collect any personal information through '
                'Life Trail. There is no sign-up, login, contact form, chat, '
                'multiplayer service, or advertising system in the app.',
            'The game does not ask for your name, email address, phone number, '
                'contacts, photos, precise location, payment details, or any '
                'other personal data.',
          ],
        ),
                _PolicySection(
          scheme,
          3,
          'Information Stored Locally on Your Device',
          [
            'Life Trail stores data only in the app\'s private local storage on '
                'your device. This includes:',
            '• Game progress: your character\'s name-free profile, health, '
                'energy, happiness, intelligence, strength, charm, education, '
                'money, outfit choices, attendance record, and current location '
                'label.',
            '• Save state: in-game day and time, relationships with game '
                'characters, quests and objectives, unlocked flags, inventory '
                'items, weather, chapter, world coordinates, view direction, '
                'current scene (town or building interior), and first-person or '
                'top-view mode.',
            '• In-game financial values: your game wallet balance, bank balance, '
                'and fictional ATM PIN are game data stored inside the local '
                'save. They are not real financial accounts, are not connected '
                'to any bank or payment service, and should not be reused as a '
                'real PIN.',
            '• Preferences: whether sound and music are turned on or off.',
            'This local data is not uploaded, synced, or shared by the game.',
          ],
        ),
        _PolicySection(
          scheme,
          4,
          'Game Progress and Save Data',
          [
            'Life Trail saves your progress automatically into a single local '
                'save record. The game does not use manual save slots.',
            'Saving happens after gameplay changes (such as money, stats, '
                'inventory, time, quests, or outfit), while you move or turn in '
                'the world, when you enter or leave a building, when you sleep, '
                'when you press Exit in the main game, and when the app is '
                'paused, hidden, or closed by the operating system.',
            'Each automatic save replaces the previous save record, so no '
                'duplicate save files pile up. The game writes to a temporary '
                'copy first and then to the main save record so an interrupted '
                'write is less likely to leave broken data.',
            'Older versions stored progress in separate slots. If such a save '
                'is found on your device, the game copies the newest readable '
                'one into the single automatic save and removes the old records.',
            'Selecting Continue on the intro screen loads the newest valid '
                'automatic save and restores your position, progress, and view '
                'mode.',
          ],
        ),
        _PolicySection(
          scheme,
          5,
          'Personal Information and Account Information',
          [
            'Not applicable. Life Trail has no account system and no online '
                'profile. The game never receives your personal information.',
            'If a future version adds an account or online feature, this policy '
                'will be updated before that feature is released.',
          ],
        ),
        _PolicySection(
          scheme,
          6,
          'Device Information and Technical Data',
          [
            'Life Trail does not collect device identifiers, advertising IDs, '
                'IP addresses, hardware details, installed-app lists, or crash '
                'reports.',
            'The game has no analytics or crash-reporting service and no '
                'network code that sends technical data to the developer.',
          ],
        ),
        _PolicySection(
          scheme,
          7,
          'How We Use Information',
          [
            'Local data is used only to run the game: to show your stats, '
                'money, inventory, time, relationships, and quests; to place you '
                'at your saved location; and to remember your sound setting.',
            'It is not used for advertising, profiling, tracking, marketing, '
                'research, or any purpose other than gameplay on your device.',
          ],
        ),
        _PolicySection(
          scheme,
          8,
          'Data Storage and Security',
          [
            'Save data and preferences are kept in the app\'s private storage '
                'area on your device, in the format provided by the device\'s '
                'operating system. Other apps cannot normally read this area.',
            'The game does not encrypt the local save file beyond the '
                'protection your device and operating system provide. Anyone '
                'with access to an unlocked device or a device backup that '
                'includes app data may be able to read it.',
            'Your device\'s own backup settings may copy app data if you have '
                'enabled device or cloud backups. Those backups are controlled '
                'by your device and platform provider, not by Life Trail.',
          ],
        ),
        _PolicySection(
          scheme,
          9,
          'Third-Party Services and Integrations',
          [
            'Life Trail includes no advertising networks, analytics tools, '
                'tracking SDKs, social logins, crash reporters, or cloud '
                'services.',
            'The app is built with open-source frameworks (Flutter, Flame, '
                'Riverpod, shared_preferences, and intl). These run locally on '
                'your device and do not send your game data anywhere.',
            'App stores handle downloading, installing, and updating the app '
                'under their own privacy policies; the developer does not '
                'receive your personal information from those stores beyond '
                'what the store itself provides to developers.',
          ],
        ),
        _PolicySection(
          scheme,
          10,
          'Data Sharing and Disclosure',
          [
            'The developer does not sell, rent, trade, or share your game data. '
                'Because the game does not transmit your information, there is '
                'no personal data for the developer to disclose.',
            'If required by law, only data actually in the developer\'s '
                'possession could be requested; the developer does not hold '
                'your local save or personal information.',
          ],
        ),
        _PolicySection(
          scheme,
          11,
          'Data Retention',
          [
            'Your automatic save remains on your device until you delete it. It '
                'is replaced as you play and removed when you use Reset all '
                'progress in Settings, clear the app\'s data in your device '
                'settings, or uninstall the app.',
            'The sound preference is kept until you change it, clear the app\'s '
                'data, or uninstall the app.',
            'The developer keeps no copy of your game data.',
          ],
        ),
        _PolicySection(
          scheme,
          12,
          'User Rights and Data Deletion',
          [
            'You can delete all local game data at any time: open Settings from '
                'the intro screen and choose Reset all progress, or clear the '
                'app\'s storage or uninstall the app in your device settings.',
            'After deletion, the game starts a new life the next time you press '
                'Continue with no save present.',
            'Depending on where you live, you may have legal rights to access, '
                'correct, delete, or object to processing of personal data. '
                'Because Life Trail does not collect personal data, there is no '
                'personal data held by the developer to access or delete. You '
                'can still contact the developer using the details below.',
          ],
        ),
        _PolicySection(
          scheme,
          13,
          'Children\'s Privacy',
          [
            'Life Trail is a general-audience life-simulation game. It does not '
                'knowingly collect personal information from anyone, including '
                'children, because it does not collect personal information at '
                'all.',
            'All game progress stays on the device. If a parent or guardian '
                'wants to remove game data from a child\'s device, they can use '
                'Reset all progress in Settings, clear app data, or uninstall '
                'the app.',
            '[If local law requires a specific minimum age or parental consent '
                'wording, replace this placeholder — to be provided.]',
          ],
        ),
        _PolicySection(
          scheme,
          14,
          'Changes to This Privacy Policy',
          [
            'This policy may be updated when the game changes, for example if a '
                'new feature affects what is stored on your device. The "Last '
                'updated" date at the top shows the newest version.',
            'If a future version adds data collection, online services, or '
                'third-party tools, this policy will be revised to describe them '
                'before or when that change takes effect.',
          ],
        ),
        _PolicySection(
          scheme,
          15,
          'Contact Information',
          [
            'Life Trail has no online account or support portal. For privacy '
                'questions or requests about this policy, use the contact '
                'details below.',
            'Developer / legal entity: [Developer or legal entity name — to be '
                'provided]',
            'Contact email: [Contact email address — to be provided]',
            'Jurisdiction: [Governing jurisdiction — to be provided]',
          ],
        ),
        const SizedBox(height: 6),
        Text(
          'Life Trail is designed to be played offline, with your progress '
          'kept safely on your own device.',
          style: TextStyle(
            fontSize: 13,
            fontStyle: FontStyle.italic,
            color: scheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final ColorScheme scheme;

  const _SummaryCard(this.scheme);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF2E7D5B), Color(0xFF1B3A2D)],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.14),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.verified_user_rounded,
                  color: Color(0xFFFFD966),
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  'Your progress stays on your device',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: const [
              _PolicyChip(Icons.cloud_off_rounded, 'Works offline'),
              _PolicyChip(Icons.phone_android_rounded, 'Saved on this device'),
              _PolicyChip(Icons.person_off_rounded, 'No account needed'),
            ],
          ),
        ],
      ),
    );
  }
}

class _PolicyChip extends StatelessWidget {
  final IconData icon;
  final String label;

  const _PolicyChip(this.icon, this.label);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white24),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: Colors.white, size: 13),
          const SizedBox(width: 5),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _PolicySection extends StatelessWidget {
  final ColorScheme scheme;
  final int number;
  final String title;
  final List<String> paragraphs;

  const _PolicySection(
    this.scheme,
    this.number,
    this.title,
    this.paragraphs,
  );

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: scheme.outlineVariant.withValues(alpha: 0.6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 24,
                height: 24,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: scheme.primary,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  '$number',
                  style: TextStyle(
                    color: scheme.onPrimary,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  '$number. $title',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          for (final p in paragraphs)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                p,
                style: TextStyle(
                  fontSize: 13,
                  height: 1.45,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _PlainSection extends StatelessWidget {
  final ColorScheme scheme;
  final String title;
  final String body;

  const _PlainSection(this.scheme, this.title, this.body);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text(
            body,
            style: TextStyle(
              fontSize: 13,
              height: 1.45,
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
