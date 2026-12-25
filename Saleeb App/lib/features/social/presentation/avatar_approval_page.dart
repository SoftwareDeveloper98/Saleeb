import 'package:flutter/material.dart';
import 'package:saleeb_app/app/injection_container.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/async/async_state.dart' show failureView;
import 'package:saleeb_app/core/error/failures.dart';
import 'package:saleeb_app/core/media/media_viewer.dart';
import 'package:saleeb_app/core/routing/nav.dart';
import 'package:saleeb_app/core/theme/app_text_theme.dart';
import 'package:saleeb_app/core/widgets/saleeb_buttons.dart';
import 'package:saleeb_app/core/widgets/saleeb_header.dart';
import 'package:saleeb_app/features/community/presentation/widgets/post_widgets.dart' show showFailure;
import 'package:saleeb_app/core/widgets/user_avatar.dart';
import 'package:saleeb_app/features/social/domain/social_domain.dart';
import 'package:saleeb_app/core/widgets/saleeb_refresh.dart';

class AvatarApprovalPage extends StatefulWidget {
  const AvatarApprovalPage({super.key});

  @override
  State<AvatarApprovalPage> createState() => _AvatarApprovalPageState();
}

class _AvatarApprovalPageState extends State<AvatarApprovalPage> {
  List<AvatarReviewItem>? _items;
  Failure? _failure;
  final Set<String> _busy = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final result = await sl<SocialRepository>().pendingAvatars(context.me);
    if (!mounted) return;
    setState(() {
      _items = result.valueOrNull;
      _failure = result.failureOrNull;
    });
  }

  Future<void> _review(AvatarReviewItem item, bool approve) async {
    if (!_busy.add(item.studentId)) return;
    setState(() {});
    final result = await sl<SocialRepository>().reviewAvatar(context.me, item.studentId, approve: approve);
    if (!mounted) return;
    _busy.remove(item.studentId);
    if (result.failureOrNull != null) {
      setState(() {});
      showFailure(context, result.failureOrNull!);
      return;
    }
    setState(() => _items?.removeWhere((e) => e.studentId == item.studentId));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: AppColors.cream,
          body: Column(children: [
          SaleebHeader(title: context.t('social.avatarApprovalTitle'), onBack: () => Navigator.maybePop(context)),
          Expanded(
            child: _failure != null
                ? failureView(context, _failure, _load)
                : _items == null
                    ? const Center(child: CircularProgressIndicator())
                    : _items!.isEmpty
                        ? Center(child: Text(context.t('social.noAvatarRequests'), style: AppText.bodyMuted))
                        : SaleebRefresh(
                            onRefresh: _load,
                            child: ListView.separated(
                              padding: const EdgeInsets.all(16),
                              itemCount: _items!.length,
                              separatorBuilder: (_, _) => const SizedBox(height: 12),
                              itemBuilder: (context, index) {
                                final item = _items![index];
                                final busy = _busy.contains(item.studentId);
                                return Card(
                                  color: AppColors.ivory,
                                  child: Padding(
                                    padding: const EdgeInsets.all(14),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.stretch,
                                      children: [
                                        Text(item.studentName, style: AppText.h3),
                                        const SizedBox(height: 12),
                                        Row(
                                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                                          children: [
                                            _Picture(label: context.t('social.currentAvatar'), path: item.currentAvatar, name: item.studentName),
                                            _Picture(label: context.t('social.proposedAvatar'), path: item.pendingAvatar, name: item.studentName),
                                          ],
                                        ),
                                        const SizedBox(height: 14),
                                        Row(children: [
                                          Expanded(child: SecondaryButton(label: context.t('social.rejectAvatar'), onPressed: busy ? null : () => _review(item, false))),
                                          const SizedBox(width: 10),
                                          Expanded(child: PrimaryButton(label: context.t('social.approveAvatar'), loading: busy, onPressed: busy ? null : () => _review(item, true))),
                                        ]),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
          ),
        ]),
      );
}

class _Picture extends StatelessWidget {
  const _Picture({required this.label, required this.path, required this.name});
  final String label;
  final String? path;
  final String name;

  @override
  Widget build(BuildContext context) => Column(children: [
        Text(label, style: AppText.caption),
        const SizedBox(height: 6),
        GestureDetector(
          onTap: path == null || path!.isEmpty ? null : () => openMediaViewer(context, [path!]),
          child: UserAvatar(name: name, imagePath: path, radius: 42),
        ),
      ]);
}
