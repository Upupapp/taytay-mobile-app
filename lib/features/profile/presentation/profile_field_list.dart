import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../app/app_dependencies.dart';
import '../../../core/design/design_tokens.dart';
import '../../../core/design/taytay_icons.dart';
import '../../../core/design/typography.dart';
import '../../../core/forms/phone.dart';
import '../../../core/l10n/app_locales.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/session/access_level.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/app_dialog.dart';
import '../../../shared/widgets/loading_skeleton.dart';
import '../../../shared/widgets/settings_list.dart';
import '../../../shared/widgets/taytay_icon.dart';
import '../domain/profile_fields.dart';
import '../domain/resident_profile_detail.dart';

/// One ownership group, with its heading, its explanation and its affordance.
///
/// ---
///
/// **The heading and the icon are the acceptance criterion.** A resident sees
/// "Your account details — you can change these yourself" above one group, and
/// "Confirmed by Taytay LGU — only the LGU can change them" above the other,
/// with a chevron on one and a lock on the other. The difference is legible
/// before anything is tapped, and it is stated in words as well as in iconography
/// so it survives monochrome vision (WCAG 2.2 §1.4.1).
///
/// **A locked row is still tappable.** It opens the correction path rather than
/// doing nothing: a row that ignores a tap reads as broken, and the resident who
/// tapped it is exactly the one who thinks the value is wrong.
class ProfileFieldList extends StatelessWidget {
  const ProfileFieldList({
    required this.ownership,
    required this.detail,
    required this.loading,
    required this.unavailable,
    this.onEdit,
    this.glass = false,
    super.key,
  });

  final FieldOwnership ownership;
  final ResidentProfileDetail? detail;
  final bool loading;

  /// True when the record could not be read at all.
  final bool unavailable;

  /// Present only for the group the resident owns.
  final VoidCallback? onEdit;

  /// Frosted rows, for the glass My Account tab.
  final bool glass;

  @override
  Widget build(BuildContext context) {
    // THE OFFICE'S GROUPING, NOT THIS APP'S (C-13).
    //
    // `ResidentProfileField.ownedBy` is a declaration written into the enum;
    // `detail.fieldsOwnedBy` is what the server published on this response. They
    // disagreed on `street_address` — the office lets a resident change it and
    // this heading told them "only the LGU can change them", which is a wrong
    // statement about their own rights rather than a cosmetic mismatch.
    //
    // The static list remains the fallback for a response that did not say.
    final fields =
        detail?.fieldsOwnedBy(ownership) ??
        ResidentProfileField.ownedBy(ownership);
    final editable = ownership.isEditableInApp;
    final copy = profileSectionCopy(context, ownership);
    final strings = AppStrings.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          children: <Widget>[
            SettingsIcon(
              icon: editable ? TaytayIcons.user : TaytayIcons.badgeCheck,
              tone: editable ? SettingsTone.blue : SettingsTone.green,
            ),
            const SizedBox(width: Spacing.md),
            Expanded(
              child: Semantics(
                header: true,
                child: Text(
                  copy.title,
                  style: AppTypography.sectionTitle.copyWith(
                    color: BrandColors.ink,
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: Spacing.sm),
        Text(
          copy.explanation,
          style: AppTypography.listDetail.copyWith(color: BrandColors.muted),
        ),
        const SizedBox(height: Spacing.md),
        if (loading)
          LoadingSkeleton(semanticLabel: strings.profLoadingRecord)
        else
          SettingsList(
            glass: glass,
            children: <Widget>[
              for (final field in fields)
                _FieldRow(
                  field: field,
                  value: switch (field) {
                    // "0917 123 4567", however it was stored (standards round).
                    ResidentProfileField.mobileNumber
                        when detail?.valueOf(field) != null =>
                      PhilippineMobile.display(detail?.valueOf(field)),
                    _ => detail?.valueOf(field),
                  },
                  unavailable: unavailable,
                  onEdit: onEdit,
                ),
            ],
          ),
        if (unavailable) ...<Widget>[
          const SizedBox(height: Spacing.sm),
          Text(
            editable
                ? strings.profAccountDetailsUnavailable
                : strings.profRecordUnavailable,
            style: AppTypography.listDetail.copyWith(color: BrandColors.muted),
          ),
        ],
      ],
    );
  }
}

/// One field: its label, its value if known, and what can be done about it.
class _FieldRow extends StatelessWidget {
  const _FieldRow({
    required this.field,
    required this.value,
    required this.unavailable,
    this.onEdit,
  });

  final ResidentProfileField field;
  final String? value;
  final bool unavailable;
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) {
    final String? value = this.value;
    final bool known = value != null && value.isNotEmpty;

    return SettingsRow(
      title: profileFieldLabel(context, field),
      detail: known
          ? value
          // Never "—" or a blank: an empty row on a government record reads
          // as data loss. Saying which it is costs one sentence.
          : unavailable
          ? AppStrings.of(context).profNotAvailableYet
          : AppStrings.of(context).hhNotOnFile,
      detailStyle: AppTypography.listDetail.copyWith(
        color: known ? BrandColors.text : BrandColors.muted,
        fontWeight: known ? AppTypography.medium : null,
        fontStyle: known ? null : FontStyle.italic,
      ),
      trailing: TaytayIcon(
        icon: field.isEditableInApp
            ? TaytayIcons.chevronRight
            : TaytayIcons.lock,
        semanticLabel: '',
        excludeSemantics: true,
        size: IconSizes.sm,
        color: field.isEditableInApp ? BrandColors.chevron : BrandColors.blue,
      ),
      onTap: field.isEditableInApp
          ? onEdit
          : () => CanonicalFieldSheet.show(context, field),
    );
  }
}

/// Explains why a canonical field cannot be edited, and what to do instead,
/// in a centred dialog (design rule: popups are centred; the name is kept).
///
/// ---
///
/// **This is the correction pattern, and it is a sentence rather than a form**
/// (acceptance 2). The committed contract defines no resident-initiated
/// correction endpoint: `PATCH /me/profile` is contact-only, and
/// `PATCH /api/v1/residents/{id}` needs a staff permission this app must never
/// hold. A form here would collect a resident's evidence and have nowhere to
/// send it — and a submission that silently goes nowhere is worse than a clear
/// instruction, because the resident who followed the instruction gets their
/// record fixed.
///
/// The one shortcut offered is verification: if the LGU has already asked them
/// for a correction there, answering it is cheaper than a second trip.
abstract final class CanonicalFieldSheet {
  static Future<void> show(
    BuildContext context,
    ResidentProfileField field,
  ) async {
    final router = GoRouter.of(context);
    final session = AppDependencies.of(context).session.state;
    final strings = AppStrings.of(context);
    // A switch rather than an equality test: exhaustive over the level, so a
    // new access level cannot silently fall into the wrong branch, and no
    // scattered comparison creeps back in (TAB 10's rule).
    final midVerification = switch (session.accessLevel) {
      AccessLevel.unverified => true,
      AccessLevel.guest || AccessLevel.verified => false,
    };

    await AppDialog.show<void>(
      context: context,
      title: strings.profCanonicalTitle,
      builder: (sheetContext) {
        final theme = Theme.of(sheetContext);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text(
              profileFieldLabel(context, field),
              style: theme.textTheme.titleMedium,
            ),
            if (profileFieldHint(context, field) case final hint?) ...<Widget>[
              const SizedBox(height: Spacing.xs),
              Text(
                hint,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
            const SizedBox(height: Spacing.lg),
            Text(
              strings.profCanonicalExplanation,
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: Spacing.md),
            Text(
              strings.profCanonicalNextStep,
              style: theme.textTheme.bodyMedium,
            ),
            if (midVerification) ...<Widget>[
              const SizedBox(height: Spacing.md),
              Text(
                strings.profCanonicalDuringVerification,
                style: theme.textTheme.bodyMedium,
              ),
            ],
          ],
        );
      },
      actions: (dialog) => AppDialogActions(
        primary: midVerification
            ? DialogButton(
                label: strings.profCheckMyVerification,
                onPressed: () {
                  Navigator.of(dialog).pop();
                  router.goNamed(AppRoute.verification.routeName);
                },
              )
            : null,
        text: DialogButton(
          label: strings.actionClose,
          onPressed: () => Navigator.of(dialog).pop(),
        ),
      ),
    );
  }
}

/// The verification state, as a badge.
///
/// Reads the session's access level rather than fetching anything: the level
/// came from the server's own tier and is already the app's single source of
/// truth for it (TAB 08). Fetching again here would be a second `/me/` read for
/// a fact the app already holds.
class VerificationBadge extends StatelessWidget {
  const VerificationBadge({super.key});

  @override
  Widget build(BuildContext context) {
    final level = AppDependencies.of(context).session.accessLevel;
    final strings = AppStrings.of(context);

    final (
      String label,
      IconData icon,
      Color background,
      Color foreground,
    ) = switch (level) {
      AccessLevel.guest => (
        strings.profBadgeNotSignedIn,
        TaytayIcons.circleUser,
        BrandColors.chipFill,
        BrandColors.text,
      ),
      AccessLevel.unverified => (
        strings.profBadgeNotVerified,
        TaytayIcons.hourglass,
        BrandColors.gold50,
        BrandColors.goldInk,
      ),
      AccessLevel.verified => (
        strings.profBadgeVerified,
        TaytayIcons.badgeCheck,
        BrandColors.green50,
        BrandColors.green,
      ),
    };

    return Align(
      alignment: Alignment.centerLeft,
      child: DecoratedBox(
        decoration: ShapeDecoration(
          color: background,
          shape: const StadiumBorder(),
        ),
        // A badge is exactly the component that becomes colour-only. The icon
        // and the words carry the state; the colour reinforces it.
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: Spacing.md,
            vertical: Spacing.xs + Spacing.xxs,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              TaytayIcon(
                icon: icon,
                semanticLabel: '',
                excludeSemantics: true,
                size: IconSizes.sm - Spacing.xxs,
                color: foreground,
              ),
              const SizedBox(width: Spacing.xs + Spacing.xxs),
              // Flexible, not a bare Text: "Verified by Taytay LGU" at a large
              // text scale is wider than a phone, and a badge that overflows is
              // a badge whose meaning is cut off.
              Flexible(
                child: Text(
                  label,
                  style: AppTypography.pill.copyWith(color: foreground),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
