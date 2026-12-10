import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/elements/design_kit.dart';
import '../../core/elements/glass_kit.dart';
import '../../core/elements/icons.dart';
import '../../core/elements/reveal.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/theme_controller.dart';
import '../../core/utils/date_utils.dart';
import '../../data/repositories/daymark_store.dart';
import '../../services/app_lock_service.dart';
import '../../services/app_preferences.dart';
import '../../services/backup_service.dart';
import '../../services/notification_service.dart';
import '../security/lock_screen.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  Future<void> _setNotifications(
    BuildContext context,
    WidgetRef ref,
    bool value,
  ) async {
    if (value && !NotificationService.isSupported) {
      DzToast.show(
        context,
        'Reminders work on Android and iOS phones, not on this device.',
        error: true,
      );
      return;
    }

    var enabled = value;

    if (value) {
      enabled = await NotificationService.instance.requestPermission();

      if (!enabled && context.mounted) {
        DzToast.show(
          context,
          'Allow notifications for Daymark in your phone settings to turn this on.',
          error: true,
        );
      }
    }

    await appPreferences.setNotificationsEnabled(enabled);
    await ref.read(daymarkStoreProvider.notifier).resyncAllReminders();
  }

  Future<void> _backup(BuildContext context, WidgetRef ref) async {
    final data = ref.read(daymarkStoreProvider);

    if (data.challenges.isEmpty) {
      DzToast.show(context, 'There is nothing to back up yet.', icon: DzI.photo);
      return;
    }

    DzToast.show(context, 'Preparing your backup...', icon: DzI.photo);

    try {
      await BackupService.backupAndShare(data);
    } catch (_) {
      if (context.mounted) {
        DzToast.show(context, 'Could not create the backup.', error: true);
      }
    }
  }

  Future<void> _restore(BuildContext context, WidgetRef ref) async {
    final ok = await DzConfirm.show(
      context,
      title: 'Restore a backup?',
      message:
          'This replaces everything in Daymark on this phone with the challenges and photos from the backup file.',
      confirmLabel: 'Choose file',
      destructive: true,
    );

    if (!ok || !context.mounted) return;

    try {
      final restored = await BackupService.pickAndRestore();
      if (restored == null) return;

      await ref.read(daymarkStoreProvider.notifier).replaceAll(restored);

      if (context.mounted) {
        DzToast.show(context, 'Backup restored.', icon: DzI.check);
      }
    } on FormatException catch (e) {
      if (context.mounted) DzToast.show(context, e.message, error: true);
    } catch (_) {
      if (context.mounted) {
        DzToast.show(context, 'Could not restore that file.', error: true);
      }
    }
  }

  Future<void> _pickTime(BuildContext context) async {
    final minutes = appPreferences.defaultReminderMinutes;

    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60),
    );

    if (picked != null) {
      await appPreferences.setDefaultReminderMinutes(
        picked.hour * 60 + picked.minute,
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = GlassPalette.of(context);

    return DzScrollPage(
      builder: (context, layout) {
        final appearance = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const DzLabel('Appearance'),
            ListenableBuilder(
              listenable: appThemeController,
              builder: (context, _) => Row(
                children: [
                  for (final variant in AppThemeVariant.values) ...[
                    if (variant != AppThemeVariant.values.first)
                      const SizedBox(width: 12),
                    Expanded(
                      child: _ThemeCard(
                        variant: variant,
                        selected: appThemeController.variant == variant,
                        onTap: () => appThemeController.setVariant(variant),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        );

        final reminders = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const DzLabel('Reminders'),
            ListenableBuilder(
              listenable: appPreferences,
              builder: (context, _) => _Group(
                children: [
                  _Row(
                    icon: DzI.bell,
                    title: 'Daily reminders',
                    subtitle: 'A nudge to take your photo',
                    trailing: DzSwitch(
                      value: appPreferences.notificationsEnabled,
                      onChanged: (v) => _setNotifications(context, ref, v),
                    ),
                  ),
                  _Row(
                    icon: DzI.clock,
                    title: 'Default reminder time',
                    subtitle: 'Used for new challenges',
                    onTap: () => _pickTime(context),
                    trailing: Text(
                      timeLabel(appPreferences.defaultReminderMinutes),
                      style: glassFont(
                        size: 13.5,
                        weight: FontWeight.w800,
                        color: p.textPrimary,
                      ),
                    ),
                  ),
                  _Row(
                    icon: DzI.moon,
                    title: 'Evening nudge',
                    subtitle: 'A second reminder if the photo is still missing',
                    trailing: DzSwitch(
                      value: appPreferences.eveningNudge,
                      onChanged: (v) async {
                        await appPreferences.setEveningNudge(v);
                        await ref
                            .read(daymarkStoreProvider.notifier)
                            .resyncAllReminders();
                      },
                    ),
                  ),
                ],
              ),
            ),
          ],
        );

        final security = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: const [
            DzLabel('Security'),
            _SecurityGroup(),
          ],
        );

        final dataGroup = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const DzLabel('Your data'),
            _Group(
              children: [
                _Row(
                  icon: DzI.share,
                  title: 'Back up',
                  subtitle: 'Save all challenges and photos in one file',
                  onTap: () => _backup(context, ref),
                  trailing: DzIcon(DzI.chevron, size: 20, color: p.textSecondary),
                ),
                _Row(
                  icon: DzI.photo,
                  title: 'Restore',
                  subtitle: 'Bring everything back from a backup file',
                  onTap: () => _restore(context, ref),
                  trailing: DzIcon(DzI.chevron, size: 20, color: p.textSecondary),
                ),
              ],
            ),
          ],
        );

        final about = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const DzLabel('About'),
            _Group(
              children: const [
                _Row(
                  icon: DzI.photo,
                  title: 'Your photos stay private',
                  subtitle: 'Saved on this device only',
                ),
                _Row(
                  icon: DzI.flame,
                  title: 'Daymark',
                  subtitle: 'Version 1.0.0',
                ),
              ],
            ),
          ],
        );

        final title = Reveal(
          child: Text(
            'Settings',
            style: glassFont(
              size: 30,
              weight: FontWeight.w900,
              color: p.textPrimary,
              letterSpacing: -1,
            ),
          ),
        );

        final sections = [appearance, reminders, security, dataGroup, about];

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            title,
            const SizedBox(height: 22),
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 620),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var i = 0; i < sections.length; i++) ...[
                      Reveal(index: i + 1, child: sections[i]),
                      const SizedBox(height: 26),
                    ],
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _Group extends StatelessWidget {
  const _Group({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final p = GlassPalette.of(context);

    return DzCard(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
      child: Column(
        children: [
          for (var i = 0; i < children.length; i++) ...[
            children[i],
            if (i != children.length - 1)
              Divider(
                height: 1,
                thickness: 1,
                indent: 64,
                endIndent: 10,
                color: p.hairline,
              ),
          ],
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({
    required this.icon,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
  });

  final DzI icon;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final p = GlassPalette.of(context);

    final row = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: p.textPrimary.withValues(alpha: p.isDark ? 0.1 : 0.06),
              borderRadius: BorderRadius.circular(15),
            ),
            alignment: Alignment.center,
            child: DzIcon(icon, size: 22, color: p.textPrimary),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: glassFont(
                    size: 15.5,
                    weight: FontWeight.w800,
                    color: p.textPrimary,
                    letterSpacing: -0.2,
                  ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle!,
                    style: glassFont(
                      size: 12.5,
                      weight: FontWeight.w500,
                      color: p.textSecondary,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (trailing != null) ...[const SizedBox(width: 10), trailing!],
        ],
      ),
    );

    if (onTap == null) return row;

    return TapScale(
      onTap: onTap,
      hoverScale: 1.0,
      pressScale: 0.98,
      hoverFill: p.chipFill,
      borderRadius: BorderRadius.circular(20),
      child: row,
    );
  }
}

class _ThemeCard extends StatelessWidget {
  const _ThemeCard({
    required this.variant,
    required this.selected,
    required this.onTap,
  });

  final AppThemeVariant variant;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = GlassPalette.of(context);
    final isDark = variant == AppThemeVariant.dark;

    final bg = isDark
        ? const [Color(0xFF2A2B33), Color(0xFF14151A)]
        : const [Color(0xFFF7F6FC), Color(0xFFE6E5F0)];
    final bar = isDark ? Colors.white : const Color(0xFF1A1A1F);
    final faint = isDark ? const Color(0x33FFFFFF) : const Color(0x331A1A1F);

    Widget stripe(double factor, Color color, double height) =>
        FractionallySizedBox(
          widthFactor: factor,
          alignment: Alignment.centerLeft,
          child: Container(
            height: height,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(height),
            ),
          ),
        );

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        if (!selected) onTap();
      },
      child: AnimatedContainer(
        duration: Dz.base,
        curve: Dz.curve,
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: p.chipFill,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: selected ? p.textPrimary : p.chipBorder,
            width: selected ? 2 : 1,
          ),
        ),
        child: Column(
          children: [
            Container(
              height: 84,
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: bg,
                ),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(width: 30, child: stripe(1, bar, 6)),
                  const SizedBox(height: 9),
                  stripe(0.9, faint, 5),
                  const SizedBox(height: 5),
                  stripe(0.55, faint, 5),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                DzIcon(
                  isDark ? DzI.moon : DzI.sun,
                  size: 17,
                  color: selected ? p.textPrimary : p.textSecondary,
                ),
                const SizedBox(width: 7),
                Text(
                  variant.label,
                  style: glassFont(
                    size: 13.5,
                    weight: selected ? FontWeight.w800 : FontWeight.w600,
                    color: selected ? p.textPrimary : p.textSecondary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
          ],
        ),
      ),
    );
  }
}


/// App lock: a PIN, with fingerprint or face as an extra.
class _SecurityGroup extends StatefulWidget {
  const _SecurityGroup();

  @override
  State<_SecurityGroup> createState() => _SecurityGroupState();
}

class _SecurityGroupState extends State<_SecurityGroup> {
  bool _biometricsAvailable = false;

  @override
  void initState() {
    super.initState();
    appLock.biometricsAvailable().then((v) {
      if (mounted) setState(() => _biometricsAvailable = v);
    });
  }

  Future<bool> _askPin(LockMode mode, {String? title}) async {
    final ok = await Navigator.of(context).push<bool>(
      dzRoute<bool>(LockScreen(mode: mode, title: title)),
    );
    return ok == true;
  }

  Future<void> _toggleLock(bool value) async {
    if (value) {
      final ok = await _askPin(LockMode.create);
      if (ok && mounted) DzToast.show(context, 'App lock is on.', icon: DzI.lock);
    } else {
      final ok = await _askPin(LockMode.verify, title: 'Enter your PIN to turn off');
      if (ok) await appLock.disable();
    }
  }

  Future<void> _changePin() async {
    final ok = await _askPin(LockMode.verify, title: 'Enter your current PIN');
    if (!ok || !mounted) return;
    await _askPin(LockMode.create);
  }

  Future<void> _toggleBiometric(bool value) async {
    if (!value) {
      await appLock.setBiometric(false);
      return;
    }

    final ok = await appLock.authenticateBiometric('Turn on fingerprint or face unlock');

    if (ok) {
      await appLock.setBiometric(true);
    } else if (mounted) {
      DzToast.show(context, 'Could not confirm your fingerprint or face.', error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = GlassPalette.of(context);

    return ListenableBuilder(
      listenable: appLock,
      builder: (context, _) => _Group(
        children: [
          _Row(
            icon: DzI.lock,
            title: 'App lock',
            subtitle: 'Ask for a PIN when you open Daymark',
            trailing: DzSwitch(value: appLock.enabled, onChanged: _toggleLock),
          ),
          if (appLock.enabled)
            _Row(
              icon: DzI.edit,
              title: 'Change PIN',
              onTap: _changePin,
              trailing: DzIcon(DzI.chevron, size: 20, color: p.textSecondary),
            ),
          if (appLock.enabled && _biometricsAvailable)
            _Row(
              icon: DzI.sparkle,
              title: 'Fingerprint or face',
              subtitle: 'Unlock without typing the PIN',
              trailing: DzSwitch(value: appLock.biometric, onChanged: _toggleBiometric),
            ),
        ],
      ),
    );
  }
}
