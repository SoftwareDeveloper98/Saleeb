import 'package:flutter/material.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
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
        borderRadius: BorderRadius.circular(30),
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
        hintText: widget.label,
        hintStyle: AppText.bodyMuted,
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
          horizontal: 18,
          vertical: 16,
        ),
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
        Material(
          color: AppColors.white.withValues(alpha: 0.85),
          shape: StadiumBorder(
            side: BorderSide(
              color: errorText == null
                  ? AppColors.gold.withValues(alpha: 0.5)
                  : AppColors.danger,
              width: 1.2,
            ),
          ),
          child: InkWell(
            customBorder: const StadiumBorder(),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
              child: Row(
                children: [
                  leading ?? Icon(icon, color: AppColors.wine),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      value ?? label,
                      style: value == null ? AppText.bodyMuted : AppText.body,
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
  final search = TextEditingController();
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.ivory,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
    ),
    builder: (sheetContext) => StatefulBuilder(
      builder: (context, setSheetState) {
        final needle = search.text.trim().toLowerCase();
        final filtered = needle.isEmpty
            ? options
            : options.where((option) => option.label.toLowerCase().contains(needle)).toList();
        return SafeArea(
          child: SizedBox(
            height: MediaQuery.sizeOf(context).height * 0.78,
            child: Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(16, 14, 16, 8),
              child: Column(
                children: [
                  Text(title, style: AppText.h2),
                  const SizedBox(height: 12),
                  TextField(
                    controller: search,
                    onChanged: (_) => setSheetState(() {}),
                    decoration: InputDecoration(
                      hintText: context.t('common.search'),
                      prefixIcon: const Icon(Icons.search_rounded),
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                      contentPadding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Expanded(
                    child: filtered.isEmpty
                        ? Center(child: Text(context.t('state.empty'), style: AppText.bodyMuted))
                        : ListView.builder(
                            itemCount: filtered.length,
                            itemBuilder: (context, index) {
                              final option = filtered[index];
                              return ListTile(
                                leading: leading?[option.id],
                                title: Text(option.label, style: AppText.body),
                                trailing: option.id == selectedId
                                    ? Icon(Icons.check_circle, color: AppColors.wine)
                                    : null,
                                onTap: () => Navigator.of(sheetContext).pop(option.id),
                              );
                            },
                          ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    ),
  ).whenComplete(search.dispose);
}
