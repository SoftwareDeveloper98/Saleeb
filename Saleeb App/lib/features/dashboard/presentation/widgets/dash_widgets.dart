import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:saleeb_app/core/widgets/directional_icon.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/theme/app_text_theme.dart';

/// Breakpoints shared by the dashboard.
abstract final class Bp {
  static const compact = 700.0;
  static const medium = 1100.0;
}

class Panel extends StatelessWidget {
  const Panel({required this.title, required this.child, this.action, this.padding = const EdgeInsets.all(16), super.key});

  final String title;
  final Widget child;
  final Widget? action;
  final EdgeInsets padding;

  // The white surface is a Material (not a coloured box) so ListTiles, InkWells
  // and SwitchListTiles inside a panel paint their highlights on it.
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(20),
      boxShadow: [BoxShadow(color: AppColors.wine.withValues(alpha: 0.06), blurRadius: 16, offset: const Offset(0, 6))],
    ),
    child: Material(
      color: AppColors.white,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: AppColors.gold.withValues(alpha: 0.28)),
      ),
      child: Padding(
        padding: padding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(width: 4, height: 16, decoration: BoxDecoration(color: AppColors.gold, borderRadius: BorderRadius.circular(4))),
                const SizedBox(width: 8),
                Expanded(child: Text(title, style: AppText.h3)),
                ?action,
              ],
            ),
            const SizedBox(height: 14),
            child,
          ],
        ),
      ),
    ),
  );
}

class StatCard extends StatelessWidget {
  const StatCard({required this.icon, required this.label, required this.value, this.hint, this.onTap, this.tint, super.key});

  final IconData icon;
  final String label;
  final String value;
  final String? hint;
  final VoidCallback? onTap;

  /// Accent color for the icon box and hint. Defaults to wine.
  final Color? tint;

  @override
  Widget build(BuildContext context) {
    final accent = tint ?? AppColors.wine;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: accent.withValues(alpha: 0.08), blurRadius: 14, offset: const Offset(0, 5))],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: Ink(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: AlignmentDirectional.topStart,
                end: AlignmentDirectional.bottomEnd,
                colors: [AppColors.card, accent.withValues(alpha: 0.10)],
              ),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.wine.withValues(alpha: 0.08)),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(label, style: AppText.caption, maxLines: 1, overflow: TextOverflow.ellipsis),
                        const SizedBox(height: 2),
                        Text(value, style: AppText.h1, maxLines: 1, overflow: TextOverflow.ellipsis),
                        if (hint != null) ...[
                          const SizedBox(height: 2),
                          Text(hint!, style: AppText.caption.copyWith(color: accent), maxLines: 1, overflow: TextOverflow.ellipsis),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Icon(icon, color: accent),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Responsive grid: as many columns as fit [minWidth].
class AutoGrid extends StatelessWidget {
  const AutoGrid({required this.children, this.minWidth = 240, this.spacing = 12, super.key});

  final List<Widget> children;
  final double minWidth;
  final double spacing;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) {
      final cols = math.max(1, ((c.maxWidth + spacing) / (minWidth + spacing)).floor());
      final w = (c.maxWidth - spacing * (cols - 1)) / cols;
      return Wrap(spacing: spacing, runSpacing: spacing, children: [for (final ch in children) SizedBox(width: w, child: ch)]);
    },
  );
}

/// Minimal horizontal bar chart (no chart dependency).
class BarList extends StatelessWidget {
  const BarList({required this.entries, this.maxRows = 8, this.suffix = '', super.key});

  final List<MapEntry<String, num>> entries;
  final int maxRows;
  final String suffix;

  @override
  Widget build(BuildContext context) {
    if (entries.isEmpty) return Text(context.t('dash.noData'), style: AppText.bodyMuted);
    final rows = entries.take(maxRows).toList();
    final top = rows.map((e) => e.value).fold<num>(0, math.max);
    return LayoutBuilder(
      builder: (context, box) {
        // Label and value columns share the width on phones instead of
        // keeping fixed sizes that would squeeze the bar.
        final labelW = (box.maxWidth * 0.30).clamp(68.0, 130.0);
        final valueW = (box.maxWidth * 0.16).clamp(38.0, 64.0);
        return Column(
          children: [
            for (final e in rows)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    SizedBox(width: labelW, child: Text(e.key, style: AppText.caption, maxLines: 1, overflow: TextOverflow.ellipsis)),
                    Expanded(
                      child: Stack(
                        children: [
                          Container(height: 14, decoration: BoxDecoration(color: AppColors.lavender.withValues(alpha: 0.65), borderRadius: BorderRadius.circular(7))),
                          FractionallySizedBox(
                            widthFactor: top == 0 ? 0 : (e.value / top).clamp(0.02, 1.0).toDouble(),
                            child: Container(
                              height: 14,
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: AlignmentDirectional.centerStart,
                                  end: AlignmentDirectional.centerEnd,
                                  colors: [AppColors.wine, AppColors.wine.withValues(alpha: 0.72)],
                                ),
                                borderRadius: BorderRadius.circular(7),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(
                      width: valueW,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: AlignmentDirectional.centerEnd,
                        child: Text('${e.value is double ? (e.value as double).toStringAsFixed(0) : e.value}$suffix', textAlign: TextAlign.end, style: AppText.caption),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}

/// Vertical column chart for a short time series.
class ColumnChart extends StatelessWidget {
  const ColumnChart({required this.entries, this.height = 150, super.key});

  final List<MapEntry<String, num>> entries;
  final double height;

  @override
  Widget build(BuildContext context) {
    if (entries.isEmpty) return Text(context.t('dash.noData'), style: AppText.bodyMuted);
    final top = entries.map((e) => e.value).fold<num>(0, math.max);
    return SizedBox(
      height: height + 34,
      child: Stack(
        children: [
          // Soft grid lines behind the bars.
          Positioned.fill(
            child: IgnorePointer(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  for (var g = 0; g < 3; g++)
                    Divider(height: 1, thickness: 1, color: AppColors.wine.withValues(alpha: 0.07)),
                ],
              ),
            ),
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (final e in entries)
                Expanded(
                  child: Tooltip(
                    message: '${e.key}: ${e.value is double ? (e.value as double).toStringAsFixed(0) : e.value}',
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 3),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text('${e.value is double ? (e.value as double).toStringAsFixed(0) : e.value}', style: AppText.caption),
                          ),
                          const SizedBox(height: 2),
                          // The bar takes what is left after the two labels (their height
                          // depends on the font and text scale), so the column never overflows.
                          Expanded(
                            child: LayoutBuilder(
                              builder: (context, c) => Align(
                                alignment: Alignment.bottomCenter,
                                child: Container(
                                  height: top == 0 ? 2 : math.max(2, c.maxHeight * (e.value / top).toDouble()),
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.bottomCenter,
                                      end: Alignment.topCenter,
                                      colors: [AppColors.wine, AppColors.wine.withValues(alpha: 0.62)],
                                    ),
                                    borderRadius: const BorderRadius.vertical(top: Radius.circular(7)),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(e.key, style: AppText.caption.copyWith(fontSize: 10), maxLines: 1, overflow: TextOverflow.ellipsis),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class Pill extends StatelessWidget {
  const Pill(this.text, {this.color, super.key});

  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = color ?? AppColors.wine;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(color: c.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(20)),
      child: Text(text, style: AppText.caption.copyWith(color: c, fontWeight: FontWeight.w700)),
    );
  }
}

class TableCol<T> {
  const TableCol(this.label, this.text, {this.sort, this.numeric = false, this.cell});

  final String label;
  final String Function(T) text;
  final Comparable<Object?> Function(T)? sort;
  final bool numeric;
  final Widget Function(T)? cell;
}

/// Searchable, sortable, paginated table that turns into cards on narrow
/// screens (no horizontal overflow).
class PagedTable<T> extends StatefulWidget {
  const PagedTable({required this.rows, required this.cols, required this.searchText, this.onTap, this.toolbar = const [], this.actions, this.empty, super.key});

  final List<T> rows;
  final List<TableCol<T>> cols;
  final String Function(T) searchText;
  final void Function(T)? onTap;
  final List<Widget> toolbar;
  final Widget Function(T)? actions;
  final String? empty;

  @override
  State<PagedTable<T>> createState() => _PagedTableState<T>();
}

class _PagedTableState<T> extends State<PagedTable<T>> {
  String _q = '';
  int _sort = -1;
  bool _asc = true;
  int _page = 0;
  int _size = 10;

  List<T> get _filtered {
    final q = _q.trim().toLowerCase();
    final l = q.isEmpty ? [...widget.rows] : [for (final r in widget.rows) if (widget.searchText(r).toLowerCase().contains(q)) r];
    if (_sort >= 0 && widget.cols[_sort].sort != null) {
      final f = widget.cols[_sort].sort!;
      l.sort((a, b) => _asc ? Comparable.compare(f(a), f(b)) : Comparable.compare(f(b), f(a)));
    }
    return l;
  }

  @override
  Widget build(BuildContext context) {
    final all = _filtered;
    final pages = math.max(1, (all.length / _size).ceil());
    if (_page >= pages) _page = pages - 1;
    final slice = all.skip(_page * _size).take(_size).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 12,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            SizedBox(
              width: 260,
              child: TextField(
                decoration: InputDecoration(prefixIcon: const Icon(Icons.search), hintText: context.t('dash.search'), isDense: true, filled: true, fillColor: AppColors.white, border: OutlineInputBorder(borderRadius: BorderRadius.circular(12))),
                onChanged: (v) => setState(() {
                  _q = v;
                  _page = 0;
                }),
              ),
            ),
            ...widget.toolbar,
          ],
        ),
        const SizedBox(height: 12),
        if (slice.isEmpty)
          Padding(padding: const EdgeInsets.all(24), child: Center(child: Text(widget.empty ?? context.t('dash.noData'), style: AppText.bodyMuted)))
        else
          LayoutBuilder(
            builder: (context, c) {
              if (c.maxWidth < 640) {
                return Column(
                  children: [
                    for (final r in slice)
                      Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: ListTile(
                          onTap: widget.onTap == null ? null : () => widget.onTap!(r),
                          title: widget.cols.first.cell?.call(r) ?? Text(widget.cols.first.text(r), style: AppText.body.copyWith(fontWeight: FontWeight.w700)),
                          subtitle: Text([for (final col in widget.cols.skip(1)) '${col.label}: ${col.text(r)}'].join('\n')),
                          isThreeLine: widget.cols.length > 2,
                          trailing: widget.actions?.call(r),
                        ),
                      ),
                  ],
                );
              }
              return SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: ConstrainedBox(
                  constraints: BoxConstraints(minWidth: c.maxWidth),
                  child: DataTable(
                    sortColumnIndex: _sort < 0 ? null : _sort,
                    sortAscending: _asc,
                    headingRowColor: WidgetStatePropertyAll(AppColors.blush),
                    showCheckboxColumn: false,
                    columns: [
                      for (final col in widget.cols)
                        DataColumn(
                          label: Text(col.label, style: AppText.body.copyWith(fontWeight: FontWeight.w800)),
                          numeric: col.numeric,
                          onSort: col.sort == null
                              ? null
                              : (idx, asc) => setState(() {
                                  _sort = idx;
                                  _asc = asc;
                                }),
                        ),
                      if (widget.actions != null) const DataColumn(label: Text('')),
                    ],
                    rows: [
                      for (final r in slice)
                        DataRow(
                          onSelectChanged: widget.onTap == null ? null : (_) => widget.onTap!(r),
                          cells: [
                            for (final col in widget.cols) DataCell(col.cell?.call(r) ?? Text(col.text(r))),
                            if (widget.actions != null) DataCell(widget.actions!(r)),
                          ],
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: Text(
                '${all.isEmpty ? 0 : _page * _size + 1}–${math.min(all.length, (_page + 1) * _size)} / ${all.length}',
                style: AppText.caption,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            DropdownButton<int>(
              value: _size,
              underline: const SizedBox.shrink(),
              items: [for (final n in const [10, 25, 50]) DropdownMenuItem(value: n, child: Text('$n'))],
              onChanged: (v) => setState(() {
                _size = v ?? 10;
                _page = 0;
              }),
            ),
            IconButton(onPressed: _page > 0 ? () => setState(() => _page--) : null, icon: const DirectionalIcon(Icons.chevron_left)),
            IconButton(onPressed: _page < pages - 1 ? () => setState(() => _page++) : null, icon: const DirectionalIcon(Icons.chevron_right)),
          ],
        ),
      ],
    );
  }
}
