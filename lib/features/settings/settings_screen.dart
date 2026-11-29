import 'dart:async';

import 'package:flutter/material.dart';
import 'package:in_app_review/in_app_review.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/services/analytics_service.dart';
import '../../core/services/app_icon_service.dart';
import '../../core/services/app_strings.dart';
import '../../core/services/iap_service.dart';
import '../../core/services/language_service.dart';
import '../../core/services/notification_service.dart';
import '../../core/services/play_games_service.dart';
import '../../core/services/storage_service.dart';
import '../../core/services/theme_service.dart';
import '../../core/theme/az_theme.dart';
import '../store/play_hub_screen.dart';
import 'language_screen.dart';
import 'legal_screens.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen>
    with WidgetsBindingObserver {
  String _version = '';
  bool _donating = false;
  bool _buyingPremium = false;
  DateTime? _premiumUntil;
  bool? _notificationsEnabled;
  int? _iconChanging;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadVersion();
    _loadPremiumStatus();
    _loadNotificationPermission();
    _iapNotes = IAPService.instance.notes.listen((_) {
      if (!mounted) return;
      _loadPremiumStatus();
    });
  }

  late final StreamSubscription<String> _iapNotes;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _loadNotificationPermission();
  }

  Future<void> _loadNotificationPermission() async {
    final allowed = await NotificationService.instance.hasPermission();
    if (!mounted) return;
    setState(() => _notificationsEnabled = allowed);
  }

  Future<void> _manageNotifications() async {
    if (_notificationsEnabled == true) {
      await NotificationService.instance.openSystemSettings();
      return;
    }
    final allowed = await NotificationService.instance.requestPermission();
    if (!mounted) return;
    setState(() => _notificationsEnabled = allowed);
    if (!allowed) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(t('settings_notifications_denied')),
          action: SnackBarAction(
            label: t('settings_title'),
            onPressed: NotificationService.instance.openSystemSettings,
          ),
        ),
      );
    }
  }

  Future<void> _loadVersion() async {
    try {
      final info = await PackageInfo.fromPlatform();
      if (!mounted) return;
      setState(() => _version = '${info.version} (${info.buildNumber})');
    } catch (_) {
      // Sürüm bilgisi alınamazsa sessizce geç, kritik değil.
    }
  }

  Future<void> _loadPremiumStatus() async {
    final until = await StorageService.instance.getPremiumUntil();
    if (!mounted) return;
    setState(() => _premiumUntil = until);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _iapNotes.cancel();
    super.dispose();
  }

  Future<void> _donate() async {
    setState(() => _donating = true);
    final started = await IAPService.instance.buyDonationSmall();
    if (!mounted) return;
    setState(() => _donating = false);
    if (!started) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Bağış ürünü şu an kullanılamıyor.')));
    }
  }

  bool get _premiumActive =>
      _premiumUntil != null && _premiumUntil!.isAfter(DateTime.now());

  Future<void> _buyPremium() async {
    setState(() => _buyingPremium = true);
    final started = await IAPService.instance.buyPremium6Months();
    if (!mounted) return;
    setState(() => _buyingPremium = false);
    if (!started) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Premium ürünü şu an kullanılamıyor.')));
    }
  }

  Future<void> _share() async {
    await Share.share(
      'AZ Oyun\'u indir, arkadaşlarınla 31 farklı oyun oyna! 🎮',
      subject: 'AZ Oyun',
    );
    AnalyticsService.instance.logShare('app_invite');
  }

  Future<void> _rate() async {
    final inAppReview = InAppReview.instance;
    if (await inAppReview.isAvailable()) {
      await inAppReview.requestReview();
    } else {
      await inAppReview.openStoreListing();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(t('settings_title'))),
      body: ListenableBuilder(
        listenable: Listenable.merge([
          ThemeService.instance,
          LanguageService.instance,
          PlayGamesService.instance,
          AppIconService.instance,
        ]),
        builder: (context, _) => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _sectionLabel(context, t('settings_appearance')),
            _themeCard(context),
            if (AppIconService.isSupportedPlatform) ...[
              const SizedBox(height: 10),
              _appIconCard(context),
              const SizedBox(height: 20),
            ],
            _tile(
              context,
              icon: Icons.language_rounded,
              title: t('settings_language'),
              subtitle: t('language_${LanguageService.instance.language.name}'),
              onTap: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const LanguageScreen())),
            ),
            const SizedBox(height: 20),
            _sectionLabel(context, t('settings_account')),
            _tile(
              context,
              icon: Icons.notifications_active_rounded,
              title: t('settings_notifications'),
              subtitle: _notificationsEnabled == null
                  ? t('settings_notifications_subtitle')
                  : _notificationsEnabled!
                      ? t('settings_notifications_enabled')
                      : t('settings_notifications_disabled'),
              trailing: _notificationsEnabled == true
                  ? const Icon(Icons.notifications_active_rounded)
                  : const Icon(Icons.notifications_off_rounded),
              onTap: _manageNotifications,
            ),
            _tile(
              context,
              icon: Icons.videogame_asset_rounded,
              title: t('settings_play_games'),
              subtitle: PlayGamesService.instance.isSignedIn
                  ? t('settings_play_games_connected')
                  : t('settings_play_games_connect'),
              trailing: PlayGamesService.instance.isSignedIn
                  ? const Icon(Icons.check_circle_rounded, color: AZColors.success)
                  : null,
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const PlayHubScreen()),
              ),
            ),
            const SizedBox(height: 20),
            _sectionLabel(context, t('settings_support')),
            _tile(
              context,
              icon: Icons.storefront_rounded,
              title: 'Play mağazası',
              subtitle: 'Coin, reklamsız süre, masa örtüsü',
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const PlayHubScreen()),
              ),
            ),
            _tile(
              context,
              icon: Icons.workspace_premium_rounded,
              title: t('settings_premium'),
              subtitle: _premiumActive
                  ? '${t('settings_premium_active')} · ${_premiumUntil!.difference(DateTime.now()).inDays} gün kaldı'
                  : t('settings_premium_subtitle_buy'),
              trailing: _buyingPremium
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2))
                  : (_premiumActive
                      ? const Icon(Icons.check_circle_rounded,
                          color: AZColors.success)
                      : null),
              onTap: (_buyingPremium || _premiumActive) ? null : _buyPremium,
            ),
            _tile(
              context,
              icon: Icons.coffee_rounded,
              title: t('settings_donate'),
              subtitle: t('settings_donate_subtitle'),
              trailing: _donating
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2))
                  : null,
              onTap: _donating ? null : _donate,
            ),
            _tile(
              context,
              icon: Icons.share_rounded,
              title: t('settings_share'),
              subtitle: t('settings_share_subtitle'),
              onTap: _share,
            ),
            _tile(
              context,
              icon: Icons.star_rounded,
              title: t('settings_rate'),
              subtitle: t('settings_rate_subtitle'),
              onTap: _rate,
            ),
            const SizedBox(height: 20),
            _sectionLabel(context, t('settings_legal')),
            _tile(
              context,
              icon: Icons.privacy_tip_rounded,
              title: t('settings_privacy'),
              onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => const PrivacyPolicyScreen())),
            ),
            _tile(
              context,
              icon: Icons.description_rounded,
              title: t('settings_terms'),
              onTap: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const TermsScreen())),
            ),
            const SizedBox(height: 24),
            if (_version.isNotEmpty)
              Center(
                child: Text('${t('settings_version')} $_version',
                    style: TextStyle(
                        color: Theme.of(context).hintColor, fontSize: 12)),
              ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  Widget _sectionLabel(BuildContext context, String label) => Padding(
        padding: const EdgeInsets.only(bottom: 8, top: 4, left: 4),
        child: Text(label,
            style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                letterSpacing: 1,
                color: Theme.of(context).colorScheme.primary)),
      );

  Widget _themeCard(BuildContext context) {
    final options = [
      (
        AppThemePreference.light,
        t('settings_theme_light'),
        Icons.light_mode_rounded
      ),
      (
        AppThemePreference.dark,
        t('settings_theme_dark'),
        Icons.dark_mode_rounded
      ),
      (
        AppThemePreference.dynamic,
        t('settings_theme_dynamic'),
        Icons.wallpaper_rounded
      ),
    ];
    final isCustom =
        ThemeService.instance.preference == AppThemePreference.custom;
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Column(children: [
          Row(
            children: [
              for (final (pref, label, icon) in options)
                Expanded(child: _themeOptionTile(context, pref, label, icon)),
              Expanded(
                child: InkWell(
                  onTap: () => _pickCustomColor(context),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Column(children: [
                      isCustom
                          ? CircleAvatar(
                              radius: 12,
                              backgroundColor:
                                  ThemeService.instance.customColor)
                          : Icon(Icons.palette_rounded,
                              color: Theme.of(context).hintColor),
                      const SizedBox(height: 6),
                      Text(t('settings_theme_custom'),
                          style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: isCustom
                                  ? FontWeight.bold
                                  : FontWeight.normal,
                              color: isCustom
                                  ? Theme.of(context).colorScheme.primary
                                  : Theme.of(context).hintColor)),
                    ]),
                  ),
                ),
              ),
            ],
          ),
        ]),
      ),
    );
  }

  Widget _themeOptionTile(BuildContext context, AppThemePreference pref,
      String label, IconData icon) {
    final selected = ThemeService.instance.preference == pref;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: InkWell(
        autofocus: selected,
        onTap: () => ThemeService.instance.setPreference(pref),
        borderRadius: BorderRadius.circular(12),
        focusColor: Theme.of(context).colorScheme.primary.withAlpha(32),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Column(
            children: [
              Icon(icon,
                  color: selected
                      ? Theme.of(context).colorScheme.primary
                      : Theme.of(context).hintColor),
              const SizedBox(height: 6),
              Text(label,
                  style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: selected ? FontWeight.bold : FontWeight.normal,
                      color: selected
                          ? Theme.of(context).colorScheme.primary
                          : Theme.of(context).hintColor)),
              if (selected) ...[
                const SizedBox(height: 3),
                Icon(Icons.check_circle_rounded,
                    size: 14, color: Theme.of(context).colorScheme.primary),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _appIconCard(BuildContext context) {
    final service = AppIconService.instance;
    final labels = <int, String>{
      3: t('settings_app_icon_3'),
      8: t('settings_app_icon_8'),
      13: t('settings_app_icon_13'),
    };
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(t('settings_app_icon'),
                style: const TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            Text(t('settings_app_icon_body'),
                style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                    fontSize: 12)),
            const SizedBox(height: 14),
            GridView.count(
              crossAxisCount: 2,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 1.32,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              children: [
                for (final id in AppIconService.iconIds)
                  _appIconOption(context, id, labels[id]!,
                      service.selectedIconId == id),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _appIconOption(
      BuildContext context, int iconId, String label, bool selected) {
    final colors = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      selected: selected,
      label: '$label, ${selected ? t('settings_app_icon_selected') : ''}',
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: selected || _iconChanging != null
            ? null
            : () => _selectAppIcon(iconId),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            color: selected ? colors.primaryContainer : colors.surfaceContainerLow,
            border: Border.all(
                color: selected ? colors.primary : colors.outlineVariant,
                width: selected ? 2 : 1),
          ),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Image.asset('assets/branding/az-icon-$iconId.png',
                    width: 44, height: 44, fit: BoxFit.cover),
              ),
              const SizedBox(width: 7),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 12, fontWeight: FontWeight.w700)),
                    if (iconId == AppIconService.defaultIconId)
                      Text(t('settings_app_icon_default'),
                          style: TextStyle(fontSize: 10, color: colors.primary)),
                  ],
                ),
              ),
              if (_iconChanging == iconId)
                const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2))
              else if (selected)
                Icon(Icons.check_circle_rounded, color: colors.primary, size: 20),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _selectAppIcon(int iconId) async {
    setState(() => _iconChanging = iconId);
    final applied = await AppIconService.instance.select(iconId);
    if (!mounted) return;
    setState(() => _iconChanging = null);
    if (!applied) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(t('settings_app_icon_failed'))),
      );
    }
  }

  Future<void> _pickCustomColor(BuildContext context) async {
    final chosen = await showDialog<Color>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(t('settings_theme_custom_pick')),
        content: Wrap(
          spacing: 14,
          runSpacing: 14,
          children: [
            for (final c in AZTheme.customColorSwatches)
              Builder(builder: (context) {
                final selected = ThemeService.instance.preference ==
                        AppThemePreference.custom &&
                    ThemeService.instance.customColor.value == c.value;
                final colorLabel =
                    '#${c.value.toRadixString(16).padLeft(8, '0').toUpperCase()}';
                return Semantics(
                  button: true,
                  selected: selected,
                  label: 'Özel tema rengi $colorLabel',
                  child: InkWell(
                    onTap: () => Navigator.pop(context, c),
                    customBorder: const CircleBorder(),
                    focusColor: Theme.of(context).colorScheme.primary.withAlpha(40),
                    child: SizedBox(
                      width: 52,
                      height: 52,
                      child: CircleAvatar(
                        radius: 22,
                        backgroundColor: c,
                        child: selected
                            ? const Icon(Icons.check_rounded, color: Colors.white)
                            : null,
                      ),
                    ),
                  ),
                );
              }),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(t('common_cancel'))),
        ],
      ),
    );
    if (chosen != null) await ThemeService.instance.setCustomColor(chosen);
  }

  Widget _tile(
    BuildContext context, {
    required IconData icon,
    required String title,
    String? subtitle,
    Widget? trailing,
    VoidCallback? onTap,
  }) =>
      Card(
        margin: const EdgeInsets.only(bottom: 8),
        child: ListTile(
          minVerticalPadding: 12,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          leading: Icon(icon, color: Theme.of(context).colorScheme.primary),
          title:
              Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
          subtitle: subtitle != null ? Text(subtitle) : null,
          trailing: trailing ??
              (onTap != null ? const Icon(Icons.chevron_right_rounded) : null),
          onTap: onTap,
        ),
      );
}
