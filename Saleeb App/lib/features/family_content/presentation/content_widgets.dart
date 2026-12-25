import 'package:flutter/material.dart';
import 'package:saleeb_app/core/widgets/skeleton.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/error/failures.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/result/result.dart';
import 'package:saleeb_app/core/theme/app_text_theme.dart';
import 'package:saleeb_app/core/widgets/app_image.dart';
import 'package:saleeb_app/core/widgets/saleeb_buttons.dart';
import 'package:saleeb_app/features/dashboard/presentation/widgets/dash_widgets.dart';
import 'package:saleeb_app/features/family_content/domain/content_core.dart';

/// Loads once and re-loads on demand; shows the same states everywhere.
class ContentAsync<T> extends StatefulWidget {
  const ContentAsync({required this.load, required this.builder, super.key});

  final Future<Result<T>> Function() load;
  final Widget Function(BuildContext context, T data, Future<void> Function() reload) builder;

  @override
  State<ContentAsync<T>> createState() => _ContentAsyncState<T>();
}

class _ContentAsyncState<T> extends State<ContentAsync<T>> {
  T? _data;
  Failure? _err;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  Future<void> _reload() async {
    final r = await widget.load();
    if (!mounted) return;
    setState(() {
      _loading = false;
      _data = r.valueOrNull;
      _err = r.failureOrNull;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const SkeletonScreen();
    final d = _data;
    if (d == null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(context.t(_err is UnauthorizedFailure ? 'state.unauthorizedMsg' : 'state.errorMsg'), style: AppText.h3),
            const SizedBox(height: 10),
            if (_err is! UnauthorizedFailure) PrimaryButton(label: context.t('common.retry'), onPressed: _reload),
          ],
        ),
      );
    }
    return widget.builder(context, d, _reload);
  }
}

class FamilyLogo extends StatelessWidget {
  const FamilyLogo(this.path, {this.size = 44, super.key});

  final String? path;
  final double size;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(size / 4),
    child: path == null ? Container(width: size, height: size, color: AppColors.lavender, child: Icon(Icons.family_restroom, color: AppColors.wine, size: size * 0.55)) : AppImage(path!, width: size, height: size),
  );
}

Color statusColor(ContentStatus s) => switch (s) {
  ContentStatus.published => AppColors.success,
  ContentStatus.scheduled => AppColors.slate,
  ContentStatus.approved => AppColors.teal,
  ContentStatus.rejected => AppColors.danger,
  ContentStatus.archived => AppColors.neutral,
  ContentStatus.submitted || ContentStatus.underReview => AppColors.gold,
  ContentStatus.draft => AppColors.neutral,
};

class StatusPill extends StatelessWidget {
  const StatusPill(this.status, {super.key});

  final ContentStatus status;

  @override
  Widget build(BuildContext context) => Pill(context.t('content.status.${status.name}'), color: statusColor(status));
}

/// `2026-12-12 18:00` in Africa/Cairo, whatever the device zone is.
String cairo(DateTime? t) => t == null ? '—' : CairoTime.format(t);
