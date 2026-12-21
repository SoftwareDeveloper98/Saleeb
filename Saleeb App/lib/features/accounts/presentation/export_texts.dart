import 'package:flutter/widgets.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/features/accounts/domain/user_export.dart';

/// The localized words used in a copy, in the language the app is showing.
ExportTexts exportTextsOf(BuildContext context) => ExportTexts(
  label: (f) => context.t('prof.f.${f.name}'),
  role: (id) => context.t('role.$id'),
  yesNo: (v) => context.t(v ? 'prof.yes' : 'prof.no'),
  area: (inside) => context.t(inside ? 'prof.inside' : 'prof.outside'),
  status: (active) => context.t(active ? 'org.status.active' : 'org.status.inactive'),
  addressTitle: context.t('prof.f.address'),
);
