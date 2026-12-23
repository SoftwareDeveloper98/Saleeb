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
import 'package:saleeb_app/core/error/failures.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/routing/deep_links.dart';
import 'package:saleeb_app/core/routing/nav.dart';
import 'package:saleeb_app/core/storage/local_storage.dart';
import 'package:saleeb_app/core/push/push_service.dart';
import 'package:saleeb_app/core/theme/app_text_theme.dart';
import 'package:saleeb_app/core/widgets/animations.dart';
import 'package:saleeb_app/core/widgets/saleeb_buttons.dart';
import 'package:saleeb_app/core/widgets/saleeb_card.dart';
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
class MorePage extends StatelessWidget {
  const MorePage({super.key});

  @override
  Widget build(BuildContext context) {
    final me = context.me;
    final items = <(IconData, String, String)>[
      (Icons.forum_outlined, 'feed.title', AppRoutes.feed),
      (Icons.chat_bubble_outline, 'chat.title', AppRoutes.chat),
      (Icons.smart_display_outlined, 'reels.title', AppRoutes.reelsFeed),
      (Icons.bookmarks_outlined, 'comm.saved', AppRoutes.saved),
      (Icons.menu_book_outlined, 'bible.title', AppRoutes.bibleHome),
      (Icons.access_time, 'agpeya.title', AppRoutes.agpeya),
      (Icons.event_outlined, 'events.title', AppRoutes.events),
      (Icons.workspace_premium_outlined, 'achievements.title', AppRoutes.achievements),
      (Icons.flag_outlined, 'challenges.title', AppRoutes.challenges),
      (Icons.casino_outlined, 'spin.title', AppRoutes.spin),
      (Icons.qr_code_2_rounded, 'qr.myQr', AppRoutes.userQr),
      if (me.isStudent) (Icons.local_offer_outlined, 'shop.offers', AppRoutes.offers),
      if (me.isStudent) (Icons.redeem, 'shop.redemptions', AppRoutes.redemptions),
      if (me.isStaff) (Icons.admin_panel_settings_outlined, 'staff.tools', AppRoutes.staffTools),
      (Icons.settings_outlined, 'settings.title', AppRoutes.settings),
    ];
    return SaleebPage(
      title: context.t('common.more'),
      onBack: context.backOrHome,
      child: GridView.builder(
        padding: const EdgeInsets.all(16),
        gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
          maxCrossAxisExtent: 170,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          // Fixed tile height (not an aspect ratio) so narrow screens and
          // two-line Arabic labels never squeeze the content.
          mainAxisExtent: 132,
        ),
        itemCount: items.length,
        itemBuilder: (_, i) {
          final e = items[i];
          return FadeSlideIn(
            index: i,
            child: SaleebCard(
              onTap: () => context.pushGuarded(e.$3),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(e.$1, size: 34, color: AppColors.wine),
                  const SizedBox(height: 8),
                  Flexible(
                    child: Text(
                      context.t(e.$2),
                      style: AppText.h3,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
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
    return SaleebPage(
      title: context.t('settings.title'),
      onBack: context.backOrHome,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SaleebCard(
            margin: const EdgeInsets.only(bottom: 12),
            onTap: () => context.push(AppRoutes.myInfo),
            child: Row(
              children: [
                Icon(Icons.badge_outlined, color: AppColors.wine),
                const SizedBox(width: 12),
                Expanded(child: Text(context.t('prof.myInfo'), style: AppText.h3)),
                const DirectionalIcon(Icons.chevron_right),
              ],
            ),
          ),
          SaleebCard(
            margin: const EdgeInsets.only(bottom: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(context.t('settings.language'), style: AppText.h3),
                const SizedBox(height: 8),
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'ar', label: Text('العربية')),
                    ButtonSegment(value: 'en', label: Text('English')),
                  ],
                  selected: {ar ? 'ar' : 'en'},
                  onSelectionChanged: (v) =>
                      context.read<LocaleCubit>().setLocale(v.first == 'ar' ? AppLocales.ar : AppLocales.en),
                ),
              ],
            ),
          ),
          SaleebCard(
            margin: const EdgeInsets.only(bottom: 12),
            child: SwitchListTile(
              contentPadding: EdgeInsets.zero,
              enableFeedback: false,
              title: Text(context.t('settings.touchSounds'), style: AppText.h3),
              subtitle: Text(context.t('settings.touchSoundsHint')),
              value: _storage.touchSoundsEnabled,
              onChanged: (enabled) async {
                TouchFeedback.selection();
                await _storage.setTouchSoundsEnabled(enabled);
                TouchFeedback.setSoundsEnabled(enabled);
                if (mounted) setState(() {});
              },
            ),
          ),
          SaleebCard(
            margin: const EdgeInsets.only(bottom: 12),
            child: BlocBuilder<SeasonCubit, SeasonState>(
              buildWhen: (a, b) => a.userEffects != b.userEffects,
              builder: (context, s) => SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(context.t('season.reduceEffects'), style: AppText.h3),
                subtitle: Text(context.t('season.reduceEffectsHint')),
                value: s.userEffects,
                onChanged: (v) => context.read<SeasonCubit>().setUserEffects(v),
              ),
            ),
          ),
          SaleebCard(
            margin: const EdgeInsets.only(bottom: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(context.t('settings.notifications'), style: AppText.h3),
                for (final k in _prefKeys)
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(context.t('settings.notif.$k')),
                    value: _pref(k),
                    onChanged: (v) async {
                      await _storage.writeJson('notif_pref_$k', v);
                      if (mounted) setState(() {});
                    },
                  ),
                const SizedBox(height: 4),
                TextButton.icon(
                  onPressed: () async {
                    final enabled = await sl<PushService>().requestPermission();
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(context.t(
                        enabled ? 'settings.pushOn' : 'settings.pushUnavailable',
                      ))),
                    );
                  },
                  icon: const Icon(Icons.notifications_active_outlined),
                  label: Text(context.t('settings.enablePush')),
                ),
              ],
            ),
          ),
          if (!context.me.isStudent)
          SaleebCard(
            margin: const EdgeInsets.only(bottom: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(context.t('settings.permissions'), style: AppText.h3),
                const SizedBox(height: 6),
                Text(context.t('settings.permissionsBody'), style: AppText.body),
              ],
            ),
          ),
          if (!context.me.isStudent)
          SaleebCard(
            margin: const EdgeInsets.only(bottom: 12),
            onTap: () => context.push(AppRoutes.tours),
            child: Row(
              children: [
                Icon(Icons.tour_outlined, color: AppColors.wine),
                const SizedBox(width: 12),
                Expanded(child: Text(context.t('tour.replayTitle'), style: AppText.h3)),
                const DirectionalIcon(Icons.chevron_right),
              ],
            ),
          ),
          if (kDebugMode && AppConfig.enableLogging)
            SaleebCard(
              margin: const EdgeInsets.only(bottom: 12),
              onTap: () => context.push(AppRoutes.diagnostics),
              child: Row(
                children: [
                  Icon(Icons.bug_report_outlined, color: AppColors.wine),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      context.t('settings.diagnostics'),
                      style: AppText.h3,
                    ),
                  ),
                  const DirectionalIcon(Icons.chevron_right),
                ],
              ),
            ),
          SaleebCard(
            margin: const EdgeInsets.only(bottom: 12),
            onTap: () => context.push(AppRoutes.about),
            child: Row(
              children: [
                Icon(Icons.info_outline, color: AppColors.wine),
                const SizedBox(width: 12),
                Expanded(child: Text(context.t('settings.about'), style: AppText.h3)),
                const DirectionalIcon(Icons.chevron_right),
              ],
            ),
          ),
          SaleebCard(
            margin: const EdgeInsets.only(bottom: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.gavel_outlined, color: AppColors.wine),
                    const SizedBox(width: 12),
                    Expanded(child: Text(context.t('settings.legal'), style: AppText.h3)),
                  ],
                ),
                const SizedBox(height: 4),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  title: Text(context.t('settings.privacyPolicy')),
                  trailing: const DirectionalIcon(Icons.chevron_right),
                  onTap: () => openLegalPage(context, LegalDocument.privacyKey),
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  title: Text(context.t('settings.termsOfUse')),
                  trailing: const DirectionalIcon(Icons.chevron_right),
                  onTap: () => openLegalPage(context, LegalDocument.termsKey),
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  title: Text(context.t('settings.communityStandards')),
                  trailing: const DirectionalIcon(Icons.chevron_right),
                  onTap: () => openLegalPage(context, LegalDocument.communityStandardsKey),
                ),
              ],
            ),
          ),
          PrimaryButton(
            label: context.t('settings.logout'),
            icon: Icons.logout,
            onPressed: () => context.read<AuthBloc>().add(const AuthLogoutRequested()),
          ),
          const SizedBox(height: 12),
          SaleebCard(
            margin: const EdgeInsets.only(bottom: 12),
            onTap: _deleteAccount,
            child: Row(
              children: [
                const Icon(Icons.delete_forever_outlined, color: AppColors.danger),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        context.t('settings.deleteAccount'),
                        style: AppText.h3.copyWith(color: AppColors.danger),
                      ),
                      const SizedBox(height: 2),
                      Text(context.t('settings.deleteAccountNote'), style: AppText.caption),
                    ],
                  ),
                ),
                const DirectionalIcon(Icons.chevron_right),
              ],
            ),
          ),
        ],
      ),
    );
  }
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
