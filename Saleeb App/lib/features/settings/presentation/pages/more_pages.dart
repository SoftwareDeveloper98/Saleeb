import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:saleeb_app/core/widgets/directional_icon.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:saleeb_app/app/app_routes.dart';
import 'package:saleeb_app/app/injection_container.dart';
import 'package:saleeb_app/core/config/app_flavor.dart';
import 'package:saleeb_app/core/config/app_config.dart';
import 'package:saleeb_app/core/feedback/touch_feedback.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/theme/saleeb_palette.dart';
import 'package:saleeb_app/core/error/failures.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/layout/responsive.dart';
import 'package:saleeb_app/core/routing/deep_links.dart';
import 'package:saleeb_app/core/routing/nav.dart';
import 'package:saleeb_app/core/storage/local_storage.dart';
import 'package:saleeb_app/core/push/push_service.dart';
import 'package:saleeb_app/core/theme/app_text_theme.dart';
import 'package:saleeb_app/core/theme/appearance_cubit.dart';
import 'package:saleeb_app/core/widgets/saleeb_buttons.dart';
import 'package:saleeb_app/core/dialogs/app_dialogs.dart';
import 'package:saleeb_app/core/widgets/menu_hub.dart';
import 'package:saleeb_app/core/widgets/saleeb_card.dart';
import 'package:saleeb_app/core/theme/app_design.dart';
import 'package:saleeb_app/core/theme/app_look.dart';
import 'package:saleeb_app/core/widgets/saleeb_segmented.dart';
import 'package:saleeb_app/core/widgets/saleeb_header.dart';
import 'package:saleeb_app/core/widgets/saleeb_text_field.dart';
import 'package:saleeb_app/core/widgets/user_avatar.dart';
import 'package:saleeb_app/core/widgets/osrety_brand.dart';
import 'package:saleeb_app/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:saleeb_app/features/chat/domain/chat_domain.dart';
import 'package:saleeb_app/features/family_content/presentation/content_widgets.dart' show ContentAsync;
import 'package:saleeb_app/features/legal/domain/entities/legal_document.dart';
import 'package:saleeb_app/features/legal/presentation/legal_page.dart';
import 'package:saleeb_app/features/social/domain/social_domain.dart';
import 'package:saleeb_app/features/seasons/presentation/season_cubit.dart';
import 'package:saleeb_app/features/settings/domain/about_info.dart';
import 'package:saleeb_app/features/settings/domain/account_deletion_repository.dart';
import 'package:saleeb_app/features/community/presentation/widgets/post_widgets.dart';

/// Entry point to every feature that has no tab of its own.
///
/// Laid out like a Facebook menu: profile, shortcut rail, then grouped rows.
/// The same destinations are available to every signed-in role; staff and
/// student extras are appended only when that role can open them.
class MorePage extends StatelessWidget {
  const MorePage({super.key});

  HubItem _go(BuildContext context, IconData icon, String key, String route) =>
      HubItem(icon: icon, label: context.t(key), onTap: () => context.pushGuarded(route));

  Future<void> _logout(BuildContext context) async {
    final ok = await AppDialogs.confirm(
      context,
      message: context.t('more.logoutHint'),
      confirmLabel: context.t('auth.logout'),
      destructive: true,
    );
    if (ok && context.mounted) context.read<AuthBloc>().add(const AuthLogoutRequested());
  }

  @override
  Widget build(BuildContext context) {
    final me = context.me;
    final community = [
      _go(context, Icons.forum_outlined, 'feed.title', AppRoutes.feed),
      _go(context, Icons.chat_bubble_outline, 'chat.title', AppRoutes.chat),
      _go(context, Icons.smart_display_outlined, 'reels.title', AppRoutes.reelsFeed),
      _go(context, Icons.bookmarks_outlined, 'comm.saved', AppRoutes.saved),
    ];
    final spiritual = [
      _go(context, Icons.menu_book_outlined, 'bible.title', AppRoutes.bibleHome),
      _go(context, Icons.access_time, 'agpeya.title', AppRoutes.agpeya),
    ];
    final activity = [
      _go(context, Icons.event_outlined, 'events.title', AppRoutes.events),
      _go(context, Icons.workspace_premium_outlined, 'achievements.title', AppRoutes.achievements),
      _go(context, Icons.flag_outlined, 'challenges.title', AppRoutes.challenges),
      _go(context, Icons.casino_outlined, 'spin.title', AppRoutes.spin),
      _go(context, Icons.qr_code_2_rounded, 'qr.myQr', AppRoutes.userQr),
      if (me.isStudent) _go(context, Icons.local_offer_outlined, 'shop.offers', AppRoutes.offers),
      if (me.isStudent) _go(context, Icons.redeem, 'shop.redemptions', AppRoutes.redemptions),
    ];
    final service = [if (me.isStaff) _go(context, Icons.admin_panel_settings_outlined, 'staff.tools', AppRoutes.staffTools)];
    final account = [
      _go(context, Icons.badge_outlined, 'prof.myInfo', AppRoutes.myInfo),
      _go(context, Icons.settings_outlined, 'settings.title', AppRoutes.settings),
    ];
    return SaleebPage(
      title: context.t('common.more'),
      onBack: context.backOrHome,
      child: MenuHub(
        showProfile: true,
        onLogout: () => _logout(context),
        sections: [
          HubSection(shortcuts: true, items: [...community.take(3), spiritual.first, if (service.isNotEmpty) service.first]),
          HubSection(title: context.t('more.community'), items: community),
          HubSection(title: context.t('more.spiritual'), items: spiritual),
          HubSection(title: context.t('more.activity'), items: activity),
          if (service.isNotEmpty) HubSection(title: context.t('staff.tools'), items: service),
          HubSection(title: context.t('more.account'), items: account),
        ],
      ),
    );
  }
}

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  final _storage = sl<LocalStorage>();
  static const _prefKeys = ['attendance', 'community', 'chat', 'events', 'rewards'];

  bool _pref(String k) => (_storage.readJson('notif_pref_$k') as bool?) ?? true;

  Future<void> _deleteAccount() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => const _DeleteAccountDialog(),
    );
    if (confirmed == true && mounted) {
      context.read<AuthBloc>().add(const AuthLogoutRequested());
    }
  }

  @override
  Widget build(BuildContext context) {
    final ar = context.isArabic;
    final me = context.me;
    return SaleebPage(
      title: context.t('settings.title'),
      onBack: context.backOrHome,
      child: ReadableWidth(
        maxWidth: 760,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
          children: [
            _SettingsSection(
              title: context.t('more.account'),
              children: [
                _SettingsGroup(
                  children: [
                    _SettingsLinkRow(
                      icon: Icons.badge_outlined,
                      label: context.t('prof.myInfo'),
                      onTap: () => context.push(AppRoutes.myInfo),
                    ),
                    const _SettingsDivider(),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 6, 16, 16),
                      child: PrimaryButton(
                        label: context.t('settings.logout'),
                        icon: Icons.logout,
                        onPressed: () => context.read<AuthBloc>().add(
                          const AuthLogoutRequested(),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            _SettingsSection(
              title: context.t('settings.sectionAppearance'),
              children: [
                _SettingsGroup(
                  children: [
                    _SettingsPanel(
                      label: context.t('settings.language'),
                      child: SaleebSegmented<String>(
                        selected: ar ? 'ar' : 'en',
                        segments: const [
                          SaleebSegment(value: 'ar', label: 'العربية'),
                          SaleebSegment(value: 'en', label: 'English'),
                        ],
                        onChanged: (v) => context.read<LocaleCubit>().setLocale(
                          v == 'ar' ? AppLocales.ar : AppLocales.en,
                        ),
                      ),
                    ),
                    const _SettingsDivider(),
                    BlocBuilder<AppearanceCubit, ThemeMode>(
                      builder: (context, mode) => _SettingsPanel(
                        label: context.t('settings.appearance'),
                        child: SaleebSegmented<ThemeMode>(
                          selected: mode,
                          segments: [
                            SaleebSegment(
                              value: ThemeMode.system,
                              label: context.t('settings.appearanceSystem'),
                              icon: Icons.brightness_auto_outlined,
                            ),
                            SaleebSegment(
                              value: ThemeMode.light,
                              label: context.t('settings.appearanceLight'),
                              icon: Icons.light_mode_outlined,
                            ),
                            SaleebSegment(
                              value: ThemeMode.dark,
                              label: context.t('settings.appearanceDark'),
                              icon: Icons.dark_mode_outlined,
                            ),
                          ],
                          onChanged: (v) =>
                              context.read<AppearanceCubit>().setMode(v),
                        ),
                      ),
                    ),
                    const _SettingsDivider(),
                    _SettingsLinkRow(
                      icon: Icons.palette_outlined,
                      label: context.t('settings.seasons'),
                      onTap: () => context.push(AppRoutes.seasonGallery),
                    ),
                    const _SettingsDivider(),
                    BlocBuilder<SeasonCubit, SeasonState>(
                      buildWhen: (a, b) => a.userEffects != b.userEffects,
                      builder: (context, s) => _SettingsSwitch(
                        title: context.t('season.reduceEffects'),
                        subtitle: context.t('season.reduceEffectsHint'),
                        value: s.userEffects,
                        onChanged: (v) =>
                            context.read<SeasonCubit>().setUserEffects(v),
                      ),
                    ),
                    const _SettingsDivider(),
                    _SettingsSwitch(
                      title: context.t('settings.touchSounds'),
                      subtitle: context.t('settings.touchSoundsHint'),
                      value: _storage.touchSoundsEnabled,
                      onChanged: (enabled) async {
                        TouchFeedback.selection();
                        await _storage.setTouchSoundsEnabled(enabled);
                        TouchFeedback.setSoundsEnabled(enabled);
                        if (mounted) setState(() {});
                      },
                    ),
                    const _SettingsDivider(),
                    _SettingsSwitch(
                      title: context.t('settings.seasonChime'),
                      subtitle: context.t('settings.seasonChimeHint'),
                      value: _storage.seasonChimeEnabled,
                      onChanged: (enabled) async {
                        TouchFeedback.selection();
                        await _storage.setSeasonChimeEnabled(enabled);
                        TouchFeedback.setChimeEnabled(enabled);
                        if (mounted) setState(() {});
                      },
                    ),
                  ],
                ),
              ],
            ),
            _SettingsSection(
              title: context.t('settings.notifications'),
              children: [
                _SettingsGroup(
                  children: [
                    for (var i = 0; i < _prefKeys.length; i++) ...[
                      if (i > 0) const _SettingsDivider(),
                      _SettingsSwitch(
                        title: context.t('settings.notif.${_prefKeys[i]}'),
                        value: _pref(_prefKeys[i]),
                        onChanged: (v) async {
                          await _storage.writeJson(
                            'notif_pref_${_prefKeys[i]}',
                            v,
                          );
                          if (mounted) setState(() {});
                        },
                      ),
                    ],
                    const _SettingsDivider(),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(8, 4, 8, 8),
                      child: Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: TextButton.icon(
                          onPressed: () async {
                            final enabled = await sl<PushService>()
                                .requestPermission();
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  context.t(
                                    enabled
                                        ? 'settings.pushOn'
                                        : 'settings.pushUnavailable',
                                  ),
                                ),
                              ),
                            );
                          },
                          icon: const Icon(Icons.notifications_active_outlined),
                          label: Text(context.t('settings.enablePush')),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            _SettingsSection(
              title: context.t('settings.sectionSupport'),
              children: [
                if (!me.isStudent)
                  _SettingsGroup(
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              context.t('settings.permissions'),
                              style: AppText.h3,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              context.t('settings.permissionsBody'),
                              style: AppText.body,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                if (!me.isStudent) const SizedBox(height: 12),
                _SettingsGroup(
                  children: [
                    if (!me.isStudent) ...[
                      _SettingsLinkRow(
                        icon: Icons.tour_outlined,
                        label: context.t('tour.replayTitle'),
                        onTap: () => context.push(AppRoutes.tours),
                      ),
                      const _SettingsDivider(),
                    ],
                    if (kDebugMode && AppConfig.enableLogging) ...[
                      _SettingsLinkRow(
                        icon: Icons.bug_report_outlined,
                        label: context.t('settings.diagnostics'),
                        onTap: () => context.push(AppRoutes.diagnostics),
                      ),
                      const _SettingsDivider(),
                    ],
                    _SettingsLinkRow(
                      icon: Icons.info_outline,
                      label: context.t('settings.about'),
                      onTap: () => context.push(AppRoutes.about),
                    ),
                    const _SettingsDivider(),
                    const _SettingsLegalRows(),
                  ],
                ),
              ],
            ),
            _SettingsSection(
              title: context.t('settings.sectionDanger'),
              children: [
                _SettingsGroup(
                  children: [
                    _SettingsLinkRow(
                      icon: Icons.delete_forever_outlined,
                      label: context.t('settings.deleteAccount'),
                      subtitle: context.t('settings.deleteAccountNote'),
                      danger: true,
                      onTap: _deleteAccount,
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// A labelled group of settings rows with a small accent mark.
class _SettingsSection extends StatelessWidget {
  const _SettingsSection({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(8, 6, 8, 8),
            child: Row(
              children: [
                Container(
                  width: 4,
                  height: 16,
                  decoration: BoxDecoration(
                    color: palette.accent,
                    borderRadius: BorderRadius.circular(AppRadii.pill),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    style: AppText.caption.copyWith(
                      color: palette.primary,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.3,
                    ),
                  ),
                ),
              ],
            ),
          ),
          ...children,
        ],
      ),
    );
  }
}

/// A rounded card that holds a single settings section's rows.
class _SettingsGroup extends StatelessWidget {
  const _SettingsGroup({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => SaleebCard(
    padding: EdgeInsets.zero,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    ),
  );
}

class _SettingsDivider extends StatelessWidget {
  const _SettingsDivider();

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Divider(
      height: 1,
      thickness: 1,
      indent: 16,
      endIndent: 16,
      color: palette.primary.withValues(alpha: palette.isDark ? 0.18 : 0.08),
    );
  }
}

/// A titled inline control inside a settings group (language, appearance).
class _SettingsPanel extends StatelessWidget {
  const _SettingsPanel({required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppText.h3),
        const SizedBox(height: 10),
        child,
      ],
    ),
  );
}

/// A tappable settings row with an icon tile and a chevron.
class _SettingsLinkRow extends StatelessWidget {
  const _SettingsLinkRow({
    required this.icon,
    required this.label,
    this.subtitle,
    this.onTap,
    this.danger = false,
  });

  final IconData icon;
  final String label;
  final String? subtitle;
  final VoidCallback? onTap;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(SaleebLook.of(context).cardRadius),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              _SettingIcon(icon, color: danger ? AppColors.danger : null),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: AppText.body.copyWith(
                        fontWeight: FontWeight.w700,
                        color: danger ? AppColors.danger : palette.textDark,
                      ),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        subtitle!,
                        style: AppText.caption.copyWith(
                          color: danger ? AppColors.danger : palette.textMuted,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              DirectionalIcon(
                Icons.chevron_right,
                color: danger ? AppColors.danger : palette.textMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A settings switch row with optional supporting text.
class _SettingsSwitch extends StatelessWidget {
  const _SettingsSwitch({
    required this.title,
    this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final String title;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => SwitchListTile(
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
    enableFeedback: false,
    title: Text(
      title,
      style: AppText.body.copyWith(fontWeight: FontWeight.w700),
    ),
    subtitle: subtitle == null
        ? null
        : Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(subtitle!, style: AppText.caption),
          ),
    value: value,
    onChanged: onChanged,
  );
}

/// Legal links shown as a titled list inside the support group.
class _SettingsLegalRows extends StatelessWidget {
  const _SettingsLegalRows();

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final links = [
      ('settings.privacyPolicy', LegalDocument.privacyKey),
      ('settings.termsOfUse', LegalDocument.termsKey),
      ('settings.communityStandards', LegalDocument.communityStandardsKey),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
          child: Row(
            children: [
              const _SettingIcon(Icons.gavel_outlined),
              const SizedBox(width: 12),
              Expanded(
                child: Text(context.t('settings.legal'), style: AppText.h3),
              ),
            ],
          ),
        ),
        for (final link in links)
          Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(
                SaleebLook.of(context).cardRadius,
              ),
              onTap: () => openLegalPage(context, link.$2),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(context.t(link.$1), style: AppText.body),
                    ),
                    DirectionalIcon(Icons.chevron_right, color: palette.textMuted),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// A small rounded icon tile that gives each settings row a clear visual mark.
class _SettingIcon extends StatelessWidget {
  const _SettingIcon(this.icon, {this.color});

  final IconData icon;
  final Color? color;

  @override
  Widget build(BuildContext context) => Container(
    width: 36,
    height: 36,
    decoration: BoxDecoration(
      color: color,
      gradient: color == null
          ? LinearGradient(
              begin: AlignmentDirectional.topStart,
              end: AlignmentDirectional.bottomEnd,
              colors: [context.palette.primaryLight, context.palette.primary],
            )
          : null,
      borderRadius: BorderRadius.circular(11),
    ),
    child: Icon(
      icon,
      color: color == null ? AppColors.onWineGradient : AppColors.white,
      size: 19,
    ),
  );
}

class _DeleteAccountDialog extends StatefulWidget {
  const _DeleteAccountDialog();

  @override
  State<_DeleteAccountDialog> createState() => _DeleteAccountDialogState();
}

class _DeleteAccountDialogState extends State<_DeleteAccountDialog> {
  final _password = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    if (_password.text.isEmpty) {
      setState(() => _error = context.t('settings.deleteAccountRequired'));
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final result = await sl<AccountDeletionRepository>().deleteAccount(
      password: _password.text,
      confirm: true,
    );
    if (!mounted) return;
    if (result.isOk) {
      Navigator.of(context).pop(true);
      return;
    }
    final failure = result.failureOrNull;
    setState(() {
      _busy = false;
      _error = failure is UnauthorizedFailure || failure is ValidationFailure
          ? context.t('settings.deleteAccountWrongPassword')
          : context.t('settings.deleteAccountFailed');
    });
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(context.t('settings.deleteAccountTitle')),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(context.t('settings.deleteAccountWarning'), style: AppText.body),
            const SizedBox(height: 12),
            SaleebTextField(
              label: context.t('settings.deleteAccountPassword'),
              icon: Icons.lock_outline_rounded,
              controller: _password,
              obscure: true,
              enabled: !_busy,
              onSubmitted: (_) => _submit(),
            ),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(_error!, style: AppText.caption.copyWith(color: AppColors.danger)),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.of(context).pop(false),
          child: Text(context.t('common.cancel')),
        ),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
          onPressed: _busy ? null : _submit,
          child: _busy
              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
              : Text(context.t('settings.deleteAccountConfirm')),
        ),
      ],
    );
  }
}

class AboutPage extends StatefulWidget {
  const AboutPage({super.key});

  @override
  State<AboutPage> createState() => _AboutPageState();
}

class _AboutPageState extends State<AboutPage> {
  List<AboutEntry>? _rows;

  @override
  void initState() {
    super.initState();
    sl<AboutInfoRepository>().entries().then((r) {
      if (mounted) setState(() => _rows = r);
    });
  }

  String _title(AboutEntry e) {
    final typed = e.title(context.isArabic);
    return typed.isNotEmpty ? typed : (e.titleKey.isEmpty ? '' : context.t(e.titleKey));
  }

  String _value(AboutEntry e) {
    final typed = e.value(context.isArabic);
    if (typed.isNotEmpty) return typed;
    return switch (e.live) {
      AboutLive.flavor => AppFlavor.current.id,
      AboutLive.webBase => DeepLinks.webBase,
      AboutLive.none => e.valueKey.isEmpty ? '' : context.t(e.valueKey),
    };
  }

  @override
  Widget build(BuildContext context) {
    final rows = _rows ?? const <AboutEntry>[];
    return SaleebPage(
      title: context.t('settings.about'),
      onBack: () => context.canPop() ? context.pop() : context.go(AppRoutes.settings),
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Padding(
            padding: EdgeInsets.only(bottom: 20),
            child: OsretyBrand(scale: 0.85, showIcon: true, showDescription: true),
          ),
          for (final r in rows)
            SaleebCard(
              margin: const EdgeInsets.only(bottom: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(_title(r), style: AppText.h3),
                  const SizedBox(height: 4),
                  SelectableText(_value(r), style: AppText.body),
                ],
              ),
            ),
          TextButton(
            onPressed: () => showLicensePage(context: context, applicationName: context.t('app.name')),
            child: Text(context.t('about.licenses')),
          ),
        ],
      ),
    );
  }
}

class PublicProfilePage extends StatelessWidget {
  const PublicProfilePage({required this.id, super.key});

  final String id;

  @override
  Widget build(BuildContext context) {
    final me = context.me;
    return SaleebPage(
      title: context.t('profile.title'),
      onBack: context.backOrHome,
      child: ContentAsync<SocialProfile>(
        key: ValueKey('public-profile-$id'),
        load: () => sl<SocialRepository>().profile(me, id),
        builder: (context, profile, _) {
          final p = profile.person;
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Center(child: UserAvatar(name: p.displayName, imagePath: p.avatar, radius: 48)),
              const SizedBox(height: 10),
              Center(child: Text(p.displayName, style: AppText.h1)),
              Center(child: RoleChip(person: p)),
              const SizedBox(height: 16),
              if (p.id != me.id && profile.canChat)
                PrimaryButton(
                  icon: Icons.chat_bubble_outline,
                  label: context.t('chat.message'),
                  onPressed: () async {
                    final r = await sl<ChatRepository>().startPrivate(me, p.id);
                    if (!context.mounted) return;
                    final cid = r.valueOrNull;
                    if (cid != null) {
                      context.push(AppRoutes.chatRoom(cid));
                    } else {
                      showFailure(context, r.failureOrNull!);
                    }
                  },
                ),
            ],
          );
        },
      ),
    );
  }
}
