import '../../../core/time/manila_time.dart';
import '../../../l10n/app_localizations.dart';

/// Stamps for the verification screens, in Philippine Standard Time.
///
/// The device clock is not the source. A UTC instant from `/me` or
/// `/me/verification-requests/current` is shown at UTC+8 so a capture host
/// set to UTC does not move the date. The shapes are the standard's
/// (`ManilaTime`): "Oct 22, 2026" and "Oct 22, 2026, 9:30 AM", in English and
/// Filipino alike. [AppStrings] is still taken so callers need not change.
DateTime manilaTime(DateTime instant) => ManilaTime.of(instant);

String formatManilaDate(DateTime instant, [AppStrings? strings]) =>
    ManilaTime.formatDate(instant);

String formatManilaStamp(DateTime instant, [AppStrings? strings]) =>
    ManilaTime.formatDateTime(instant);
