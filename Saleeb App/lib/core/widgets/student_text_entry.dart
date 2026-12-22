import 'package:flutter/material.dart';
import 'package:saleeb_app/core/routing/nav.dart';

/// Paste is a presentation-level deterrent only; server authorization and
/// moderation remain authoritative. Hides selection/paste toolbars for student
/// authored-content inputs while keeping normal editing available to staff.
bool studentTextSelectionEnabled(BuildContext context) => !context.me.isStudent;

EditableTextContextMenuBuilder? studentPasteRestrictedContextMenu(BuildContext context) =>
    context.me.isStudent ? (_, _) => const SizedBox.shrink() : null;
