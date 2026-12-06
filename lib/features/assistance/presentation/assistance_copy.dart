import 'package:flutter/widgets.dart';

import '../../../core/design/design_tokens.dart';
import '../../../core/design/taytay_icons.dart';
import '../../../core/time/manila_time.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/pills.dart';
import '../../issuance/domain/issuance_terms.dart';
import '../domain/own_assistance_request.dart';

/// How a request's stage is said and drawn on My requests (D-223).
///
/// One switch for the words and one for the look, so the list and the
/// request never word the same status two ways. The words carry the meaning;
/// the icon and the ink repeat it, so colour is never the only signal.
abstract final class AssistanceCopy {
  static String stage(AppStrings s, AssistanceStage stage) => switch (stage) {
    AssistanceStage.received => s.assistanceStageReceived,
    AssistanceStage.beingAssessed => s.assistanceStageBeingAssessed,
    AssistanceStage.approved => s.assistanceStageApproved,
    AssistanceStage.payoutScheduled => s.assistanceStagePayoutScheduled,
    AssistanceStage.released => s.assistanceStageReleased,
    AssistanceStage.needsMore => s.assistanceStageNeedsMore,
    AssistanceStage.documentsSent => s.assistanceStageDocumentsSent,
    AssistanceStage.notApproved => s.assistanceStageNotApproved,
    AssistanceStage.cancelled => s.assistanceStageCancelled,
    AssistanceStage.expired => s.assistanceStageExpired,
    AssistanceStage.updated => s.assistanceStageUpdated,
  };

  /// The status's English name, as the console shows it (TV-08, TV-10:
  /// status names stay English in both languages).
  static String statusName(AppStrings s, AssistanceRequestStatus? status) =>
      switch (status) {
        AssistanceRequestStatus.submitted => s.statusSubmitted,
        AssistanceRequestStatus.intakeReview => s.statusIntakeReview,
        AssistanceRequestStatus.returned => s.statusReturned,
        AssistanceRequestStatus.assessment => s.statusAssessment,
        AssistanceRequestStatus.endorsed => s.statusEndorsed,
        AssistanceRequestStatus.approved => s.statusApproved,
        AssistanceRequestStatus.rejected => s.statusRejected,
        AssistanceRequestStatus.scheduled => s.statusScheduled,
        AssistanceRequestStatus.released => s.statusReleased,
        AssistanceRequestStatus.completed => s.statusCompleted,
        AssistanceRequestStatus.cancelled => s.statusCancelled,
        AssistanceRequestStatus.expired => s.statusExpired,
        null => s.statusUpdated,
      };

  /// The status's tone, as the server's lifecycle gives it
  /// (`office-requests/lifecycle.ts`) and the console shows it (TV-09):
  /// Expired is danger, like Rejected.
  static PillTone tone(AssistanceRequestStatus? status) => switch (status) {
    AssistanceRequestStatus.submitted ||
    AssistanceRequestStatus.scheduled => PillTone.blue,
    AssistanceRequestStatus.intakeReview ||
    AssistanceRequestStatus.assessment ||
    AssistanceRequestStatus.endorsed => PillTone.purple,
    AssistanceRequestStatus.returned => PillTone.gold,
    AssistanceRequestStatus.approved ||
    AssistanceRequestStatus.released ||
    AssistanceRequestStatus.completed => PillTone.green,
    AssistanceRequestStatus.rejected ||
    AssistanceRequestStatus.expired => PillTone.red,
    AssistanceRequestStatus.cancelled || null => PillTone.neutral,
  };

  /// What the resident is to do or know beside the status name: only for a
  /// stage whose words say more than the name does.
  static String? phrase(AppStrings s, AssistanceStage stage) => switch (stage) {
    AssistanceStage.needsMore ||
    AssistanceStage.documentsSent ||
    AssistanceStage.notApproved => AssistanceCopy.stage(s, stage),
    _ => null,
  };

  static IconData icon(AssistanceStage stage) => switch (stage) {
    AssistanceStage.received => TaytayIcons.inbox,
    AssistanceStage.beingAssessed => TaytayIcons.hourglass,
    AssistanceStage.approved => TaytayIcons.circleCheck,
    AssistanceStage.payoutScheduled => TaytayIcons.calendar,
    AssistanceStage.released => TaytayIcons.handCoins,
    AssistanceStage.needsMore => TaytayIcons.triangleAlert,
    AssistanceStage.documentsSent => TaytayIcons.hourglass,
    AssistanceStage.notApproved => TaytayIcons.circleX,
    AssistanceStage.cancelled => TaytayIcons.circleSlash,
    AssistanceStage.expired => TaytayIcons.clock,
    AssistanceStage.updated => TaytayIcons.info,
  };

  static Color ink(AssistanceStage stage) => switch (stage) {
    AssistanceStage.received ||
    AssistanceStage.payoutScheduled ||
    AssistanceStage.updated => BrandColors.blue,
    AssistanceStage.beingAssessed => BrandColors.purple,
    AssistanceStage.approved || AssistanceStage.released => BrandColors.green,
    AssistanceStage.needsMore ||
    AssistanceStage.documentsSent => BrandColors.goldInk,
    AssistanceStage.notApproved ||
    AssistanceStage.expired => BrandColors.redInk,
    AssistanceStage.cancelled => BrandColors.muted,
  };

  /// The programme's name, or a neutral one when the API names none.
  static String programme(AppStrings s, OwnAssistanceRequest request) =>
      request.programName ?? s.myRequestsUnnamedProgramme;

  /// `05 Aug 2026` in Manila, or null.
  static String? date(DateTime? instant, [String languageCode = 'en']) =>
      instant == null
      ? null
      : ManilaTime.formatDate(instant, languageCode: languageCode);

  /// "Applied in the app", "Filed at the office" (D-226) or "From the
  /// office's records" (D-227); null when the row does not say.
  static String? channel(AppStrings s, AssistanceChannel? channel) =>
      switch (channel) {
        AssistanceChannel.online => s.myRequestsChannelOnline,
        AssistanceChannel.office => s.myRequestsChannelOffice,
        AssistanceChannel.imported => s.myRequestsChannelImported,
        null => null,
      };

  /// "Control no. MSWDO-2024-0046": the number on the office's old paper
  /// records she holds, for an imported request (D-227); null otherwise.
  static String? controlNumber(AppStrings s, OwnAssistanceRequest request) =>
      switch (request.sourceReference) {
        final String number => s.myRequestControlNumber(number),
        null => null,
      };

  /// What a missing document's state asks of her (D-226).
  static String missingState(AppStrings s, MissingDocumentState state) =>
      switch (state) {
        MissingDocumentState.notSent => s.addDocsStateNotSent,
        MissingDocumentState.sendAgain => s.addDocsStateSendAgain,
        MissingDocumentState.other => s.addDocsStateOther,
      };

  /// `₱5,000.00` from integer centavos, or null.
  static String? amount(int? centavos) =>
      centavos == null ? null : formatPesos(centavos);

  /// Parts read as one label, skipping the empty ones.
  static String join(Iterable<String?> parts) => <String>[
    for (final String? part in parts)
      if (part != null && part.isNotEmpty) part,
  ].join(', ');
}
