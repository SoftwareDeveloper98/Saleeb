import 'package:flutter/material.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';

/// A text field for a `#RRGGBB` colour with a live swatch. Clearing it (or
/// the x button) reports `null`, meaning "automatic".
class HexColorField extends StatefulWidget {
  const HexColorField({super.key, required this.label, required this.value, required this.fallback, required this.onChanged});

  final String label;
  final int? value;
  final Color fallback;
  final ValueChanged<int?> onChanged;

  @override
  State<HexColorField> createState() => HexColorFieldState();
}

class HexColorFieldState extends State<HexColorField> {
  late final TextEditingController _c = TextEditingController(text: _hex(widget.value));

  static String _hex(int? v) => v == null ? '' : '#${(v & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';

  static int? parse(String raw) {
    var s = raw.trim().replaceFirst('#', '');
    if (s.length == 3) s = s.split('').map((c) => '$c$c').join();
    if (s.length != 6 || int.tryParse(s, radix: 16) == null) return null;
    return 0xFF000000 | int.parse(s, radix: 16);
  }

  @override
  void didUpdateWidget(HexColorField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value && parse(_c.text) != widget.value) _c.text = _hex(widget.value);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => TextField(
    controller: _c,
    maxLength: 7,
    decoration: InputDecoration(
      labelText: widget.label,
      hintText: _hex(widget.fallback.toARGB32()),
      counterText: '',
      prefixIcon: Padding(
        padding: const EdgeInsets.all(12),
        child: Container(
          width: 22,
          height: 22,
          decoration: BoxDecoration(color: Color(widget.value ?? widget.fallback.toARGB32()), shape: BoxShape.circle, border: Border.all(color: AppColors.textMuted.withValues(alpha: 0.4))),
        ),
      ),
      suffixIcon: widget.value == null ? null : IconButton(icon: const Icon(Icons.close_rounded, size: 18), tooltip: context.t('dash.dlg.auto'), onPressed: () => widget.onChanged(null)),
    ),
    onChanged: (v) {
      if (v.trim().isEmpty) {
        widget.onChanged(null);
      } else {
        final p = parse(v);
        if (p != null) widget.onChanged(p);
      }
    },
  );
}
