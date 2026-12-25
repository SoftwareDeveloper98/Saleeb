import 'package:flutter/material.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/theme/app_design.dart';
import 'package:saleeb_app/core/theme/app_text_theme.dart';

/// Rounded white input with the leading icon on the start side (RTL: right).
class SaleebTextField extends StatefulWidget {
  const SaleebTextField({
    required this.label,
    required this.icon,
    this.controller,
    this.obscure = false,
    this.keyboardType,
    this.validator,
    this.onChanged,
    this.onSubmitted,
    this.textInputAction,
    this.enabled = true,
    this.maxLength,
    this.maxLines,
    super.key,
  });

  final String label;
  final IconData icon;
  final TextEditingController? controller;
  final bool obscure;
  final TextInputType? keyboardType;
  final String? Function(String?)? validator;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final TextInputAction? textInputAction;
  final bool enabled;
  final int? maxLength;
  final int? maxLines;

  @override
  State<SaleebTextField> createState() => _SaleebTextFieldState();
}

class _SaleebTextFieldState extends State<SaleebTextField> {
  late bool _hidden = widget.obscure;

  OutlineInputBorder _border(Color color, [double width = 1.2]) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadii.control),
        borderSide: BorderSide(color: color, width: width),
      );

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: widget.controller,
      obscureText: _hidden,
      keyboardType: widget.keyboardType,
      validator: widget.validator,
      onChanged: widget.onChanged,
      onFieldSubmitted: widget.onSubmitted,
      textInputAction: widget.textInputAction,
      enabled: widget.enabled,
      maxLength: widget.maxLength,
      maxLines: widget.maxLines ?? 1,
      style: AppText.body,
      cursorColor: AppColors.wine,
      decoration: InputDecoration(
        labelText: widget.label,
        labelStyle: AppText.bodyMuted,
        floatingLabelStyle: AppText.caption.copyWith(color: AppColors.wine),
        counterText: '',
        filled: true,
        fillColor: AppColors.white.withValues(alpha: 0.85),
        prefixIcon: Icon(widget.icon, color: AppColors.wine),
        suffixIcon: widget.obscure
            ? IconButton(
                icon: Icon(
                  _hidden
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                  color: AppColors.textMuted,
                ),
                onPressed: () => setState(() => _hidden = !_hidden),
              )
            : null,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpace.lg,
          vertical: AppSpace.md,
        ),
        errorMaxLines: 2,
        errorStyle: AppText.caption.copyWith(color: AppColors.danger),
        border: _border(AppColors.gold.withValues(alpha: 0.5)),
        enabledBorder: _border(AppColors.gold.withValues(alpha: 0.5)),
        focusedBorder: _border(AppColors.wine, 1.8),
        errorBorder: _border(AppColors.danger),
        focusedErrorBorder: _border(AppColors.danger, 1.8),
        disabledBorder: _border(AppColors.lavender),
      ),
    );
  }
}

/// A field-looking tile that opens a picker (used instead of a dropdown).
class SelectField extends StatelessWidget {
  const SelectField({
    required this.label,
    required this.icon,
    required this.onTap,
    this.value,
    this.errorText,
    this.leading,
    super.key,
  });

  final String label;
  final IconData icon;
  final String? value;
  final String? errorText;
  final Widget? leading;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          button: true,
          label: value ?? label,
          child: Material(
            color: AppColors.white.withValues(alpha: 0.85),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadii.control),
              side: BorderSide(
                color: errorText == null
                    ? AppColors.gold.withValues(alpha: 0.5)
                    : AppColors.danger,
                width: 1.2,
              ),
            ),
            child: InkWell(
              customBorder: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadii.control),
              ),
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpace.lg,
                  vertical: AppSpace.md,
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: AppSpace.touchTarget),
                  child: Row(
                    children: [
                      leading ?? Icon(icon, color: AppColors.wine),
                      const SizedBox(width: AppSpace.md),
                      Expanded(
                        child: Text(
                          value ?? label,
                          style: value == null ? AppText.bodyMuted : AppText.body,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Icon(
                        Icons.keyboard_arrow_down_rounded,
                        color: AppColors.wine,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        if (errorText != null)
          Padding(
            padding: const EdgeInsetsDirectional.only(start: 18, top: 4),
            child: Text(
              errorText!,
              style: AppText.caption.copyWith(color: AppColors.danger),
            ),
          ),
      ],
    );
  }
}

/// Searchable bottom-sheet picker; returns the chosen id.
Future<String?> showOptionPicker(
  BuildContext context, {
  required String title,
  required List<({String id, String label})> options,
  String? selectedId,
  Map<String, Widget>? leading,
}) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.ivory,
    showDragHandle: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadii.sheet)),
    ),
    builder: (sheetContext) => _OptionPickerSheet(
      title: title,
      options: options,
      selectedId: selectedId,
      leading: leading,
    ),
  );
}

class _OptionPickerSheet extends StatefulWidget {
  const _OptionPickerSheet({
    required this.title,
    required this.options,
    this.selectedId,
    this.leading,
  });

  final String title;
  final List<({String id, String label})> options;
  final String? selectedId;
  final Map<String, Widget>? leading;

  @override
  State<_OptionPickerSheet> createState() => _OptionPickerSheetState();
}

class _OptionPickerSheetState extends State<_OptionPickerSheet> {
  late final TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final availableHeight = (media.size.height - media.viewInsets.bottom - media.padding.top)
        .clamp(0.0, media.size.height)
        .toDouble();
    final needle = _searchController.text.trim().toLowerCase();
    final filtered = needle.isEmpty
        ? widget.options
        : widget.options.where((option) => option.label.toLowerCase().contains(needle)).toList();
    return SafeArea(
      child: SizedBox(
        height: availableHeight * 0.82,
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(
            AppSpace.lg,
            AppSpace.md,
            AppSpace.lg,
            AppSpace.sm,
          ),
          child: Column(
            children: [
              Text(widget.title, style: AppText.h2),
              const SizedBox(height: AppSpace.md),
              TextField(
                controller: _searchController,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  hintText: context.t('common.search'),
                  prefixIcon: const Icon(Icons.search_rounded),
                  filled: true,
                  fillColor: AppColors.white,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                  contentPadding: const EdgeInsets.symmetric(vertical: 12),
                ),
              ),
              const SizedBox(height: AppSpace.sm),
              Expanded(
                child: filtered.isEmpty
                    ? Center(child: Text(context.t('state.empty'), style: AppText.bodyMuted))
                    : ListView.builder(
                        itemCount: filtered.length,
                        itemBuilder: (context, index) {
                          final option = filtered[index];
                          return ListTile(
                            leading: widget.leading?[option.id],
                            title: Text(option.label, style: AppText.body),
                            trailing: option.id == widget.selectedId
                                ? Icon(Icons.check_circle, color: AppColors.wine)
                                : null,
                            onTap: () => Navigator.of(context).pop(option.id),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
