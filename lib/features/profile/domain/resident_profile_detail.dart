import 'package:flutter/foundation.dart';

import '../../../core/forms/person_name.dart';
import 'office_record.dart';
import 'profile_fields.dart';

/// The resident's own record, as this app is willing to hold it.
///
/// ---
///
/// **A map keyed by a closed enum, not a class with a field per column.** Two
/// consequences, both deliberate:
///
/// 1. There is no property for a registry identifier, a staff note, a risk
///    score, an audit entry or a household member, because [ResidentProfileField]
///    has no case for one. The shape is the first privacy control; the decoder
///    is the second.
/// 2. Every value is optional. The `ResidentProfile` module is `planned`, so a
///    partially-populated record is the normal case, not an error — and a screen
///    that renders "not on file yet" per field degrades far better than one that
///    fails because a column was absent.
///
/// **Values are strings, already formatted by the server.** The app does not
/// parse a birth date into a `DateTime` and re-render it: reformatting a
/// government record is how "03/04/1990" becomes the wrong date in a different
/// locale, and the app has no reason to compute anything from it.
@immutable
class ResidentProfileDetail {
  const ResidentProfileDetail({
    this.values = const <ResidentProfileField, String>{},
    this.verificationTier,
    this.selfServiceFields,
    this.emailVerified = false,
    this.hasStreetLine = false,
    this.hasFreeAddress = false,
    this.hasAvatar = false,
    this.rejectionReason,
    this.closed = false,
    this.closedAt,
    this.createdAt,
    this.verificationDecidedAt,
    this.verificationMethod,
    this.linkedToOfficeRecord,
    this.officeRecord,
    this.nameParts = const PersonNameParts(),
    this.namePartsUnsure = false,
  });

  /// Only fields this app names. Anything else was dropped at the decoder.
  final Map<ResidentProfileField, String> values;

  /// The server's own tier string, unmapped. `AccessLevel.fromVerificationTier`
  /// is the only thing that interprets it, and it fails closed.
  final String? verificationTier;

  /// Wire names the office says the resident may change themselves.
  ///
  /// **Read, not hardcoded** (C-13). `GET me/profile` publishes `editable_fields`
  /// from `CorrectableField::selfServiceValues()`, with the server's own comment
  /// saying it is told explicitly rather than left for each client to infer.
  /// This app inferred it anyway, from a `FieldOwnership` written into
  /// `ResidentProfileField` — and the two disagreed: the office lets a resident
  /// change `street_address` directly, and the screen told them only the LGU
  /// could.
  ///
  /// Null means the server did not say, and [ownershipOf] falls back to the
  /// declared value so an older response behaves exactly as before.
  final Set<String>? selfServiceFields;

  /// True when the current email was confirmed with a code.
  final bool emailVerified;

  /// `street` or `street_address` on `GET /me` was a non-empty string.
  ///
  /// Kept apart from [hasFreeAddress] so a fill ratio can count both columns.
  /// The displayed street still falls back to `address` when the street is empty.
  final bool hasStreetLine;

  /// The free-text `address` column was a non-empty string.
  final bool hasFreeAddress;

  /// `avatar_media_id` was a non-empty string. The id itself is not stored.
  final bool hasAvatar;

  /// Notes from the latest rejection. Held so a later screen can show them.
  /// Never rendered today, and never included in [toString].
  final String? rejectionReason;

  /// `closed` from `GET /me` and from `POST /me/close`.
  final bool closed;

  final DateTime? closedAt;

  /// `created_at` on `GET /me`. When the account was opened.
  final DateTime? createdAt;

  /// `verification_decided_at` on `GET /me`.
  ///
  /// An ISO time when the LGU has verified or rejected the resident, and null
  /// otherwise. The instant is not personal copy and is not included in
  /// [toString].
  final DateTime? verificationDecidedAt;

  /// How a verified account was verified (`verification_method` on `GET /me`,
  /// backend `5209f75`). Null unless verified, for an account made verified
  /// some other way, from an older server, or for a value this build does not
  /// know. It describes; it grants nothing.
  final VerificationMethod? verificationMethod;

  /// `linked_to_office_record` on `GET /me` (backend `ab2c2b7`): whether the
  /// MSWDO has linked this account to her registry record, which applying for
  /// Tulong and My requests need (ADR 0004, D-226).
  ///
  /// Null when the server did not say: a staff account, an older API, or a
  /// value that is not a boolean. Null is "unknown", never "not linked": a
  /// screen that reads null behaves as it did before the flag existed. It
  /// describes; it grants nothing — the server refuses an unlinked send.
  final bool? linkedToOfficeRecord;

  /// `office_record` on `GET /me` (backend ADR 0016): the registry record the
  /// account is linked to, as the office keeps it. Null while not linked, from
  /// an older API, and for a value that is not a record. Shown read-only, under
  /// her own session; a `registry_record_updated` notice names what changed
  /// and sends her here for the values (D-235).
  final OfficeRecord? officeRecord;

  /// The account's name in its four parts (`first_name`, `middle_name`,
  /// `last_name`, `suffix` on `GET /me`, standards round 6 Dec 2026). Empty
  /// while the server holds the name in one box only; the app never splits
  /// [ResidentProfileField.fullName] to fill it.
  final PersonNameParts nameParts;

  /// `name_parts_unsure` on `GET /me`: the server could not split the name
  /// for certain, so the app asks the resident for the parts.
  final bool namePartsUnsure;

  /// The first name, for a greeting.
  String? get greeting => greetingName(
    firstName: nameParts.first,
    displayName: values[ResidentProfileField.fullName],
  );

  /// Who may change [field], preferring the office's answer.
  ///
  /// A field the server lists is the resident's to edit; one it does not list is
  /// the LGU's. When the list is absent the field's own declaration stands.
  FieldOwnership ownershipOf(ResidentProfileField field) {
    final Set<String>? served = selfServiceFields;
    final String? wire = field.wireName;
    if (served == null || wire == null) return field.ownership;

    return served.contains(wire)
        ? FieldOwnership.accountOwned
        : FieldOwnership.lguVerified;
  }

  /// The fields in [ownership], as the office currently has it.
  List<ResidentProfileField> fieldsOwnedBy(FieldOwnership ownership) =>
      ResidentProfileField.values
          .where((ResidentProfileField f) => ownershipOf(f) == ownership)
          .toList(growable: false);

  String? valueOf(ResidentProfileField field) => values[field];

  bool has(ResidentProfileField field) {
    final value = values[field];
    return value != null && value.isNotEmpty;
  }

  /// Whether the LGU holds anything at all under [ownership].
  bool hasAny(FieldOwnership ownership) => fieldsOwnedBy(ownership).any(has);

  /// Redacted in full. Every value in here is personal data about a named
  /// resident, and this is exactly the object that reaches a crash report.
  @override
  String toString() => 'ResidentProfileDetail(fields: ${values.length})';
}

/// What a resident may change about their own contact details.
///
/// Mirrors `PATCH /api/v1/me/profile`, which the matrix restricts to **contact
/// fields only**. Nothing else can be expressed by this type, so no caller can
/// assemble a request that asks the server to change a canonical field — the
/// server would refuse it, and a refusal a resident sees after filling in a form
/// is a worse experience than a form that never offered the field.
@immutable
class ContactDetailsUpdate {
  const ContactDetailsUpdate({
    this.mobileNumber,
    this.emailAddress,
    this.streetAddress,
    this.purokOrSitio,
  });

  /// `null` means "leave unchanged"; an empty string is not sent.
  final String? mobileNumber;
  final String? emailAddress;

  /// The address parts the office lets a resident maintain (C-13).
  ///
  /// `barangay_id` is deliberately absent and must stay absent: which barangay
  /// serves somebody is the LGU's to decide, and the server does not list it as
  /// self-service.
  final String? streetAddress;
  final String? purokOrSitio;

  bool get isEmpty =>
      (mobileNumber == null || mobileNumber!.isEmpty) &&
      (emailAddress == null || emailAddress!.isEmpty) &&
      (streetAddress == null || streetAddress!.isEmpty) &&
      (purokOrSitio == null || purokOrSitio!.isEmpty);

  /// The fields this update touches. Used to prove, in a test, that it can
  /// never carry anything the resident does not own.
  Set<ResidentProfileField> get touchedFields => <ResidentProfileField>{
    if (mobileNumber != null && mobileNumber!.isNotEmpty)
      ResidentProfileField.mobileNumber,
    if (streetAddress != null && streetAddress!.isNotEmpty)
      ResidentProfileField.streetAddress,
    if (purokOrSitio != null && purokOrSitio!.isNotEmpty)
      ResidentProfileField.purokOrSitio,
    if (emailAddress != null && emailAddress!.isNotEmpty)
      ResidentProfileField.emailAddress,
  };

  /// Redacted: a mobile number and an email address are both personal data
  /// under RA 10173.
  @override
  String toString() => 'ContactDetailsUpdate(${touchedFields.length} fields)';
}

/// How the office verified an account (D-210).
enum VerificationMethod {
  /// An approved request with an ID photo and a selfie.
  selfie('selfie'),

  /// A check at the office against an ID shown at the counter. No selfie.
  inPerson('in-person');

  const VerificationMethod(this.wireValue);

  final String wireValue;

  /// Null for anything else, so an unknown method is never named.
  static VerificationMethod? parse(Object? raw) {
    for (final VerificationMethod method in values) {
      if (method.wireValue == raw) return method;
    }
    return null;
  }
}
