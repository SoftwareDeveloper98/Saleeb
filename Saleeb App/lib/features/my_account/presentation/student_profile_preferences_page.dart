import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:saleeb_app/app/injection_container.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/dialogs/app_dialogs.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/routing/nav.dart';
import 'package:saleeb_app/core/theme/app_text_theme.dart';
import 'package:saleeb_app/core/widgets/app_snack.dart';
import 'package:saleeb_app/core/widgets/saleeb_buttons.dart';
import 'package:saleeb_app/core/widgets/saleeb_header.dart';
import 'package:saleeb_app/core/widgets/state_views.dart';
import 'package:saleeb_app/core/l10n/translations_ar.dart' show arStrings;
import 'package:saleeb_app/core/l10n/translations_en.dart' show enStrings;
import 'package:saleeb_app/features/my_account/domain/my_account_core.dart';
import 'package:saleeb_app/features/my_account/domain/my_account_repository.dart';
import 'package:saleeb_app/features/profile/domain/talent_catalog.dart' show studentHobbyEmojis;
import 'package:saleeb_app/features/social/domain/social_domain.dart';

/// Students can immediately choose their bio statements and hobbies.
/// Account details such as name, contact information and group remain staff-managed.

const _bioPhrases = <String, String>{
  'learning': 'social.bioPhrase.learning',
  'helping': 'social.bioPhrase.helping',
  'reading': 'social.bioPhrase.reading',
  'art': 'social.bioPhrase.art',
  'music': 'social.bioPhrase.music',
  'sports': 'social.bioPhrase.sports',
  'creating': 'social.bioPhrase.creating',
  'friends': 'social.bioPhrase.friends',
  'difference': 'social.bioPhrase.difference',
  'nature': 'social.bioPhrase.nature',
  'animals': 'social.bioPhrase.animals',
  'puzzles': 'social.bioPhrase.puzzles',
  'science': 'social.bioPhrase.science',
  'building': 'social.bioPhrase.building',
  'stories': 'social.bioPhrase.stories',
  'photography': 'social.bioPhrase.photography',
  'dancing': 'social.bioPhrase.dancing',
  'football': 'social.bioPhrase.football',
  'swimming': 'social.bioPhrase.swimming',
  'cooking': 'social.bioPhrase.cooking',
  'crafts': 'social.bioPhrase.crafts',
  'languages': 'social.bioPhrase.languages',
  'plants': 'social.bioPhrase.plants',
  'home': 'social.bioPhrase.home',
  'teamwork': 'social.bioPhrase.teamwork',
  'kind': 'social.bioPhrase.kind',
  'best': 'social.bioPhrase.best',
  'meeting': 'social.bioPhrase.meeting',
  'smiles': 'social.bioPhrase.smiles',
  'family': 'social.bioPhrase.family',
  'history': 'social.bioPhrase.history',
  'brainGames': 'social.bioPhrase.brainGames',
  'basketball': 'social.bioPhrase.basketball',
  'running': 'social.bioPhrase.running',
  'exploring': 'social.bioPhrase.exploring',
  'technology': 'social.bioPhrase.technology',
  'design': 'social.bioPhrase.design',
  'singingTogether': 'social.bioPhrase.singingTogether',
  'instruments': 'social.bioPhrase.instruments',
  'performance': 'social.bioPhrase.performance',
  'sharing': 'social.bioPhrase.sharing',
  'community': 'social.bioPhrase.community',
  'care': 'social.bioPhrase.care',
  'reflection': 'social.bioPhrase.reflection',
  'goals': 'social.bioPhrase.goals',
  'resilience': 'social.bioPhrase.resilience',
  'celebration': 'social.bioPhrase.celebration',
  'bible': 'social.bioPhrase.bible',
  'curious': 'social.bioPhrase.curious',
  'everyday': 'social.bioPhrase.everyday',
};

class StudentProfilePreferencesPage extends StatefulWidget {
  const StudentProfilePreferencesPage({super.key});

  @override
  State<StudentProfilePreferencesPage> createState() => _StudentProfilePreferencesPageState();
}

class _StudentProfilePreferencesPageState extends State<StudentProfilePreferencesPage> {
  final _account = sl<MyAccountRepository>();
  final _social = sl<SocialRepository>();
  final Set<String> _selectedBio = {};
  final Set<String> _selected = {};
  MyAccountView? _view;
  bool _failed = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final result = await _account.myAccount(context.me);
    if (!mounted) return;
    setState(() {
      _view = result.valueOrNull;
      _failed = result.isErr;
      if (_view != null) {
        final existingBio = _view!.bio.split('\n').toSet();
        _selectedBio
          ..clear()
          ..addAll(_bioPhrases.entries.where((entry) {
            final key = entry.value;
            return [enStrings[key], arStrings[key]].any((phrase) => phrase != null && existingBio.contains(phrase));
          }).map((entry) => entry.key));
        _selected
          ..clear()
          ..addAll(_view!.talents);
      }
    });
  }

  List<Talent> _catalog(MyAccountView view) {
    final options = <String, Talent>{
      for (final talent in defaultTalents) talent.id: talent,
      for (final talent in view.layout.talents)
        if (talent.active) talent.id: talent,
    };
    for (final id in _selected) {
      options.putIfAbsent(id, () => Talent(id: id, nameAr: id, nameEn: id, emoji: studentHobbyEmojis[id] ?? ''));
    }
    return options.values.toList(growable: false);
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() => _saving = true);
    final viewer = context.me;
    final result = await _social.updateStudentProfile(
      viewer,
      phraseIds: [for (final id in _bioPhrases.keys) if (_selectedBio.contains(id)) id],
      talents: _selected.toList(),
      isArabic: context.isArabic,
    );
    if (!mounted) return;
    final failure = result.failureOrNull;
    if (failure != null) {
      setState(() => _saving = false);
      showAppSnack(context, AppDialogs.failureMessage(context, failure), error: true);
      return;
    }
    showAppSnack(context, context.t('acct.saved'));
    context.pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final view = _view;
    return SaleebPage(
      title: context.t('acct.bioHobbiesTitle'),
      onBack: () => context.pop(),
      child: _failed
          ? ErrorState(onRetry: _load)
          : view == null
              ? const Center(child: CircularProgressIndicator())
              : Align(
                  alignment: Alignment.topCenter,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 680),
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                      children: [
                        Text(context.t('acct.bioHobbiesHint'), style: AppText.bodyMuted),
                        const SizedBox(height: 14),
                        Text(context.t('social.bioBuilderTitle'), style: AppText.h3),
                        const SizedBox(height: 4),
                        Text(context.t('social.bioBuilderHint'), style: AppText.bodyMuted),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final entry in _bioPhrases.entries)
                              FilterChip(
                                label: Text(context.t(entry.value)),
                                selected: _selectedBio.contains(entry.key),
                                onSelected: (selected) => setState(() {
                                  if (selected && _selectedBio.length < 3) {
                                    _selectedBio.add(entry.key);
                                  } else if (!selected) {
                                    _selectedBio.remove(entry.key);
                                  }
                                }),
                              ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(color: AppColors.white, borderRadius: BorderRadius.circular(14)),
                          child: Text(
                            _selectedBio.isEmpty
                                ? context.t('social.bioBuilderPreviewEmpty')
                                : [for (final id in _bioPhrases.keys) if (_selectedBio.contains(id)) context.t(_bioPhrases[id]!)].join('\n'),
                            style: _selectedBio.isEmpty ? AppText.bodyMuted : AppText.body,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(context.t('acct.s.talents'), style: AppText.h3),
                        const SizedBox(height: 4),
                        Text(context.t('acct.hobbiesHint'), style: AppText.bodyMuted),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final talent in _catalog(view))
                              FilterChip(
                                label: Text(talent.label(context.isArabic), style: AppText.chip.copyWith(
                                  color: _selected.contains(talent.id) ? AppColors.white : AppColors.textDark,
                                )),
                                selected: _selected.contains(talent.id),
                                selectedColor: AppColors.wine,
                                checkmarkColor: AppColors.white,
                                backgroundColor: AppColors.goldSoft,
                                onSelected: (selected) => setState(() {
                                  if (selected && _selected.length < 50) {
                                    _selected.add(talent.id);
                                  } else if (!selected) {
                                    _selected.remove(talent.id);
                                  }
                                }),
                              ),
                          ],
                        ),
                        const SizedBox(height: 24),
                        PrimaryButton(
                          label: context.t('common.save'),
                          icon: Icons.check_rounded,
                          loading: _saving,
                          onPressed: _saving ? null : _save,
                        ),
                      ],
                    ),
                  ),
                ),
    );
  }
}
