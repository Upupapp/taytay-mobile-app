# Backend integration baseline

**Status:** historical contract pin for this repository. Every statement in the tables
below was produced by reading or running the two repositories on the date below. Nothing
is taken from a status document, because on this platform the status documents have
already been shown to drift from the code — that is the whole reason this file exists.

**Authority from 20 October 2026 (decision D1, updated the same day).** The backend this
app will speak is Clarence Taytay's Node.js API in `Upupapp/taytay-backend`: Firebase Auth
only, everything else on Linode. The published contract is `openapi/openapi.json` on pull
request 1, branch `cursor/sprint-0-foundation-b3f2`.

That document describes the envelope this client already decodes in `ApiEnvelopeDecoder`:
success `{ data, meta }`, failure `{ error: { code, message, details, request_id } }`.
The resident copy is never `error.message`. In dev the credential is
`Authorization: Bearer mock:<role>:<id>`. The Role enum is `guest`, `registered`,
`verified`, `staff`, `admin`. This app mints only `registered` and `verified`.

The file was read. It is vendored at `docs/integration/taytay-node-openapi.json`.
The Balita paths in that copy were refreshed from backend `6f4c582`: `NewsItem`
carries `cover_url`, `pinned`, `pinned_at`, and `share_url`, and
`GET /news/categories` publishes `{slug, label}`. Staff pin and unpin stay out of
`backend_routes.dart`. Bookmarks are not on that contract. Backend `f32a631`
adds `short_name` (`string` or null) on `Office` for `GET /offices` and
`GET /offices/{slug}`. The whole export was re-vendored from backend `580acbb`
on 8 November 2026 for the resident events routes (D-191): `GET /events`,
`GET /events/{id}`, `POST /events/{id}/registrations` and
`POST /events/{id}/registrations/{registration_id}/cancel`. The staff routes
under `/office/events` came with it and are not called. Events left F32 then.
It was re-vendored again from backend `7522174` the same day for
`GET /events/{id}/cover`, read by `MediaBytesApi.eventCover` (D-193), and
from backend `cf30686` on 9 November 2026 for `registration.open_to` and
corrected events' notices (D-194); that commit adds no route this app calls.
It was re-vendored from backend `c5e1a7d` the same day for the name check
(D-195): `PATCH /me` answers `409` to a change of `name` or `birthdate` while
`verification_status` is `pending` or `verified`, and the staff approval
carries the confirmed name. No route this app calls was added.
It was re-vendored from backend `39d650b` on 11 November 2026 for the ID review
time (D-200): `GET /app/config` now always sends `verification_review_working_days`,
`{min, max}` (integers, 1 <= min <= max <= 30) or `null`, in the new
`VerificationReviewWorkingDays` schema. The staff name-correction route of
`09e1cd0` came with it and is not called. No route this app calls was added.
It was re-vendored from backend `5209f75` on 12 November 2026 for consents
recorded by `kind` and `GET /me/consents/current` (`6c82f32`, D-208), the
selfie's biometric consent and `selfie_erased_at` (`44cae1b`, D-209 to D-212),
`idempotency_key` on `POST /me/verification-requests` (`0ff7682`, D-213), hotline
`kind` (`ebd7aeb`, D-214) and in-person verification (`5209f75`: the final
request status `superseded` and `verification_method` on `GET /me`, D-210). The
staff and admin routes that came with it (in-person verification, the digital
ID list, the residents summary) are not called.
It was re-vendored from backend `98a4f19` the same day for the resident's own
sectors (D-215): `GET /me/sectors`, `GET` and `POST /me/sector-applications`
(`7132698`) with the `OwnSector`, `OwnSectorApplication` and
`SectorApplicationBody` schemas and their envelopes, and
`sector_application_decided` on `Notification.type` (`d7ecd39`). The staff and
admin routes that came with it (registry imports, sector-application review,
the counter card photo) are not called.
It was re-vendored from backend `52c82cb` on 15 November 2026 for the change
stream (D-218, DL-222): `GET /changes` (`streamChanges`, `17a604c`), a
`text/event-stream` of topic hints, opened by `ApiClient.openChangeStream`.
`86234bd` came with it and reworded who may read `GET /media/{id}` and
`GET /media/{id}/content`; a resident still reads their own uploads, and no
route or schema this app calls changed.
It was re-vendored again from backend `ff7eac7` the same day.
- `NewsItem`, the Balita article in `GET /news`, `GET /news/{id}` and `GET /home`, no longer
  carries `author_id`, the author's staff account id (data minimisation). This app never read it.
- No route changed.

It was re-vendored from backend `ca71f23` on 2026-11-16 (archive, never delete: `cc86189`, and
the hotline ceiling: `ca71f23`).
- The office archives what it used to delete. An archived office, Tulong service, hotline, home
  banner or quick link is simply absent from `GET /offices`, `/services`, `/hotlines` and `/home`,
  and its own page (`GET /offices/{slug}`, `/services/{slug}`) answers 404, which this app shows
  as not found, also on a live re-read of a page already open (D-222; before it, an open page was
  kept). An archived feature flag is absent from `GET /app/config`.
- Starting a conversation with an archived office answers 422, as for an unknown office.
- `GET /hotlines` and `GET /home` answer 503 rather than cutting the hotline list short past 100
  rows, which this app shows as a failed load with Try again. Its `SERVICE_UNAVAILABLE` code also
  raises the app's maintenance gate until a request succeeds (D-222, left for the owner).
- No public response gained a field, and no route this app calls was removed. The removed routes
  were all admin (`DELETE /admin/...`, `DELETE /office/saved-views/{id}`).

It was re-vendored from backend `70c8b84` the same day. A hotline list too long to send whole
now answers `503 LIST_TOO_LONG` instead of `SERVICE_UNAVAILABLE`, which this app reads as
maintenance. `ApiErrorCode.listTooLong` maps it to a temporary server failure that is never
maintenance, so a resident sees the failed load with Try again and is not sent to the maintenance
screen (D-222's open question, closed). No route changed.

It was re-vendored from backend `d1e997c` on 16 November 2026, for D-223. One route was added and
this app calls it: `GET /me/assistance-requests` (registered or verified, a cursor page), the
resident's own filed assistance requests with the minimum that says where each stands (ADR 0003,
C). `Notification.type` gained `assistance_request_updated`, which this app opens on My requests.
In between, backend `dd8dbc3` (ADR 0003, B) changed only descriptions on routes this app calls:
`GET /me/sectors` now reads her whole person after a same-person finding, and a re-sent ID image a
reviewer decided on is kept (backend `9d4072c`). No response this app reads lost or renamed a
field, and no route it calls was removed.

It was re-vendored from backend `769deea` on 16 November 2026, for D-224. No route changed. The
preference types of `GET` and `PATCH /me/notification-preferences` gained every notice type the
server sends (`issuance_request_updated`, `event_registration_updated`,
`sector_application_decided`, `assistance_request_updated`), each gated where the notice is made
by the row of its own type; `balita` and `emergency` stay accepted and are said to gate nothing.
The notification settings now read and write the six notice types and no other.

It was re-vendored from backend `f7f0cb5` the same day, after the full-flow simulation. No
operation was added or removed and no response this app reads changed shape: `GET /me` already
carried `linked_to_office_record` (`ab2c2b7`); `OwnAssistanceRequest` for a request imported from
a past report now carries real dates where it sent the word "null" (`f7f0cb5`); the rest is the
office's (a registry record's `app_account` and `origin`, an import row's `creates_with_row`, the
payout method `not-recorded`).

It was re-vendored from backend `6794f8d` on 20 November 2026, for D-226. Fourteen operations were
added and none removed. This app calls two of them: `POST /me/assistance-applications` (a verified
resident whose account the office has linked applies for Tulong, multipart, ADR 0004 decision 2) and
`POST /me/assistance-requests/{id}/documents` (more documents while the office has returned her
request). `Service` gained `can_apply` and, on `GET /services/{slug}`, `application_requirements`;
`OwnAssistanceRequest` gained `channel` and `missing_documents`. The other twelve are the office's:
the account link at verification (`GET /admin/users/{id}/registry-matches`, backend `bd2e479`),
the past-assistance import (`/office/assistance-imports*`, `/office/imports/template`, `625bb77`)
and the summary report (`/office/reports/summary*`, `6794f8d`). No response this app reads lost or
renamed a field.

It was re-vendored from backend `28f246f` on 21 November 2026, for D-227. No operation was added
or removed. `OwnAssistanceRequest` gained `source_reference` (for a request imported from the
office's old paper records, the control or voucher number printed on them; null otherwise), and
its `channel` gained `imported`, which those rows now say where they said `office`. In between,
backend `577c6c9` and `747f004` changed only the office's reports and programme categories. No
response this app reads lost or renamed a field.

It was re-vendored from backend `7fa7dfe` on 22 November 2026, for D-230 (backend ADR 0009). No
operation was added or removed. `OwnAssistanceRequest` gained `documents_sent_at` (while the request
stands `returned`, when she last sent documents from the app since the return; null otherwise), and
each `missing_documents[]` entry gained `applicant_note` (the note an officer wrote for her about that
document, or null; never the office's remarks). The office's requirement review accepts and returns
`applicant_note` too (backend `a74c97d`). In between, backend `aee34cf` reworded the descriptions of
five of the office's release and transition operations, and `9c35379` and `fa8e6fc` did not touch the
spec. No response this app reads lost or renamed a field.

It was re-vendored from backend `37f3fe5` on 22 November 2026, for D-232. No operation was added or
removed. `Notification` gained `outcome` (backend `31038a5`, migration `0077`): `approved`,
`rejected` or `verified-in-person` on a `verification_decided` notice, null on every other type and on
an older verification notice whose words matched none of the three. It is answered by
`GET /notifications` and `POST /notifications/{id}/read`. In between, backend `596c0a7` described the
`email` of a staff account in the admin users list, and `716876e` and `37f3fe5` did not touch the
spec. No response this app reads lost or renamed a field.

It was re-vendored from backend `fd1293e` on 26 November 2026, for D-235 (backend ADR 0015 and
ADR 0016). Five operations were added, all of them the office's: `POST /admin/users/{id}/registry-link`,
`POST /admin/users/{id}/registry-unlink`, `GET /admin/users/{id}/registry-link-history`,
`GET /office/residents/{id}/identity-history` and `GET /office/residents/{id}/identity-history/{changeId}`;
this app calls none of them. None was removed. For this app: `UserProfile` gained `office_record` (the
linked registry record's name parts, sex, birth date and barangay, or null); `Notification.type` and
`NotificationPreference.type` gained `registry_record_updated`; and the error codes gained
`BARANGAY_HELD_BY_OFFICE` (409 on `PATCH /me` when a verified account sends a different barangay). In
between, backend `aec29d1`, `100b611`, `af79298`, `9096130`, `fa1d216` and `7768dc5` changed the office's
dashboard, report, registry and request schemas, which this app does not read. No response this app
reads lost or renamed a field.

It was re-vendored from backend `23da743` on 6 December 2026, for the standards round (backend
`docs/api/standards-2026-12-06.md`, migrations 0082 to 0084). Added for this app: `GET /vocabularies`
(public: the stored keys and labels, the suffix list, one maximum per kind of amount) and
`GET /directory-categories`; the office's record-checks and category routes are not called. For this
app: `UserProfile` gained `first_name`, `middle_name`, `last_name`, `suffix`, `name_parts_unsure`,
`name_sort`, `full_name` and `official_name` (`name` is now the display form); `PATCH /me` takes the
four parts and the mobile in any form; offices, services and hotlines gained `category_label`;
`Notification` gained `key` and `params`; a household member's relation lost `other`. No response
this app reads lost or renamed a field.

`backend_routes.dart` names the citizen routes this app calls. Admin paths are not
called. Decision D-184 is closed.

### The Node contract pin (D-219)

The vendored file is held to the commit it was copied from. The record lives in
`lib/core/api/backend_baseline.dart` (`nodeContractCommit`, `nodeContractSha256`), and
`test/integration/backend_baseline_test.dart` fails if this table stops naming both.

| | |
| --- | --- |
| **Vendored file** | `docs/integration/taytay-node-openapi.json` |
| **Copied from** | backend `openapi/openapi.json` |
| **Backend commit** | `23da74379f71a8bb9492bce420ebb4e4cb8d5abe` (`23da743`) |
| **sha256** | `bfdc1d55fefc1170ec01440d9fb44ce727714f066bca590c4bc3f44c95283ed9` |
| **Vendored on** | 6 December 2026 (standards round) |

To re-vendor: copy the backend's `openapi/openapi.json` at a commit, byte for byte, then change
the commit and the sha256 here and in `backend_baseline.dart` in the same commit, and run the two
scripts in [The guard](#the-guard). `.gitattributes` marks the file `-text`, so a Windows
checkout with `core.autocrlf` never rewrites its line endings and breaks the hash.

The tables below stay as the historical PHP contract (tag, commit, and date). No guard reads
that tag any more: the backend has been Node since 20 October 2026 and the tag is not in it
(D-219). They are not the forward authority.

| | |
| --- | --- |
| **Backend repository** | `Upupapp/taytay-backend` |
| **Baseline tag** | `api-baseline-2026-08` |
| **Commit** | `eec71e671378b7a2cd933bf37f8b519e7e82e361` (`eec71e6`) |
| **Commit subject** | TAB 01 — publish the contract the API actually serves |
| **Baselined on** | 18 August 2026 (`2026-08-18`) |
| **Derived from** | `docs/architecture/domain-boundary-map.md` at that tag |
| **App commit at baseline** | `86e92b3` (TAB 28) |

## Why `eec71e6` and not `22cb10d`

The Master Command names `22cb10d` as the backend baseline. This baseline is two commits
later, and deliberately so. `22cb10d` is an ancestor of `eec71e6`, so nothing is lost, and
both intervening commits are contract-publication work that this integration consumes
directly:

* **`eec71e6` fixes the published error codes** — the defect the Master Command raises as
  F05. Both generators emitted the PHP enum *case name* (`ValidationFailed`) where the wire
  carries the backing value (`VALIDATION_FAILED`). Baselining at `22cb10d` would vendor a
  contract known to be wrong on the one field clients are told to branch on, and would put
  TAB 01 to work routing around a defect that is already closed upstream.
* **`eec71e6` publishes the `Pagination` schema.** Before it, `meta` was a bare
  `{"type":"object"}` on every response — so the envelope conformance tests TAB 01 asks for
  would have had nothing to assert against, on a contract this app already implements
  correctly.

Verified at the tag: the published error enum carries all thirteen wire values, and
`Pagination` requires `page`, `per_page`, `total`, `total_pages` and `has_more`.

**F05 is therefore closed at the source, not routed around.** The instruction in the Master
Command's TAB 01 §2 — "do not generate the app's error enum from `openapi.json` while F05
stands" — no longer binds. It is safe to generate from the contract at this tag onward. The
exception it asked to be recorded is recorded here as *lifted*, with the commit that lifted
it, and `test/contract/contract_conformance_test.dart` now uses the published enum as the
authority in both directions. A guard named `_wire values are SCREAMING_SNAKE_CASE, not PHP
case names_` keeps the regression visible if a future generator change reintroduces it.

The tag is a local annotated tag. It has not been pushed; pushing is outside the boundary
this programme runs under.

## Module status — the two axes

A module has **two** statuses and reading only the first is how TAB 06 would have been
planned against a false premise in exactly the way this app was. `Credential` is built and
switched off; "implemented" alone does not tell you a resident can use it.

| Module | Built | Enabled | Publishes `api/v1` routes |
| --- | --- | --- | --- |
| `Shared` | implemented | yes | yes |
| `AccessControl` | implemented (TAB 07) | yes | yes |
| `ServiceCatalog` | implemented | yes | yes |
| `Identity` | implemented (TAB 05) | yes | yes |
| `ResidentProfile` | implemented (TAB 06, 08, 09, 10) | yes | yes |
| `Credential` | implemented (TAB 06) | **no — `credential.enabled` is false** | yes |
| `Welfare` | implemented (TAB 11, 14, 16) | yes | yes |
| `Files` | implemented (TAB 15, 28) | yes | no (served through owning modules) |
| `Tasks` | implemented (TAB 19) | yes | yes |
| `Notification` | implemented (TAB 20) | yes | yes |
| `Reporting` | implemented (TAB 21) | yes | yes |
| `Search` | implemented (TAB 22) | yes | yes |
| `Content` | implemented (TAB 23, 24) | yes | yes |
| `Events` | implemented (TAB 25, 26) | yes | yes |
| `Audit` | implemented (TAB 29, 32) | yes | yes |
| **`Verification`** | **planned** | — | no |
| **`ServiceDelivery`** | **planned** | — | no |

Measured at the tag: **15 module directories**, 14 of which publish `Routes/api_v1.php`;
`Files` has no HTTP surface of its own by design (ADR 0020 §1). `Verification` and
`ServiceDelivery` have no directory at all. **262 `api/v1` routes** in total, of which
**33** are outside the `admin/`, `staff/` and `me/` prefixes.

The enabled column is not derived from the boundary map, which does not carry it. It is
read from `config/client.php`, which is also the source `GET app/bootstrap` publishes to
clients — one source per flag, so the endpoint cannot claim a feature is on while the module
refuses it.

## The two genuine gaps

`PlannedModule` in `lib/core/api/planned_backend.dart` has exactly these two members and no
others. Neither has a repository in this app.

### `Verification`

Owns verification attempts, scan events, the verifier registry and offline-verification key
distribution. This is the **verifier** side: a device or kiosk scanning a resident's QR at a
counter, on the `verifier-device` channel.

* **What this app does instead:** nothing, and correctly. Building it here would put a staff
  surface in the resident repository, which Article 0 of this repository's constitution
  forbids outright.
* **What the resident sees:** no change. Nothing in the resident app depends on it.
* **Launch decision:** a credential QR can be *produced* at launch and cannot be *proven*
  end-to-end until the verifier client exists. The launch scope must say so. "The digital ID
  works" must not be reported when only half the loop is testable.
* **Note:** the app's `PlannedVerificationRepository` was named after this module and is not
  about it. See F17.

### `ServiceDelivery`

Owns service applications and transactions against catalogue entries — dokumento, buwis,
kalusugan, trabaho, national referrals — their state machines and attachments.

* **What this app does instead:** nothing. No screen offers a national service transaction.
* **What the resident sees:** the services directory lists what the LGU offers; it does not
  offer to transact.
* **Launch decision:** out of scope, stated rather than discovered. Residents and frontline
  staff must be told before launch that the app does not yet submit national service
  transactions.
* **Note:** three of this app's repositories were filed under this module and none of them
  belongs to it. See F17.

## C-14 — two live screens depend on fields the applicant projection does not serve

**Owner: backend. Raised by the client on 2026-08-29. Closable by code, which is why it is
here and not in `manual-tasks.md`.**

### What is broken, from a resident's side

`verification_screen.dart` draws two sections that **render on no device**:

* the card headed *"What Taytay LGU has from you"* (`:370`), from `status.submittedCategories`
* the corrections list (`:466`), from `status.issues`

Both sit behind an `isNotEmpty` check that is always false, because nothing populates either
list. A resident who has submitted a verification case is shown nothing about what the LGU
holds, and a resident asked to correct something sees only the free-text `message`.

### The evidence

`KycController::applicantProjection()` at `api-baseline-2026-08` returns exactly seven things:

```
id · status · can_edit · submitted_at · message · claimed{…} · resident_id
```

No category list and no issue list. **This is not a client decoder gap** —
`_decodeDetail` in `kyc_api_repository.dart` reads every field that arrives, and
`test/features/verification_dead_sections_test.dart` holds the gap open and ratchets the day a
client-side producer appears.

### What NOT to do

**Do not point the client at `claimed`.** It carries the resident's actual submitted *values*
— names, birth date — whereas `submittedCategories` is a privacy-safe summary of the *kinds*
of information held. Filling that card from `claimed` converts a category summary into a
re-display of personal data under the same heading: a more exposing feature wearing the same
title. The client has already considered and rejected this.

### What is being asked for — `submitted_categories`

A list of the kinds of information this case holds. **The server already has everything needed
to compute it**, which is why this is a small change rather than a schema question:

| category | already derivable from |
|---|---|
| personal details | `kyc_cases.claimed_first_name` / `claimed_last_name` / `claimed_birth_date` — always present once a case exists |
| address | `kyc_cases.claimed_barangay_id` + `claimed_street_address` — likewise |
| identity document | a `kyc_documents` row whose `document_type` is an ID |
| photo | a `kyc_documents` row whose `document_type` is a portrait |

The client's `VerificationItemCategory` also has a `contact` member. **`kyc_cases` has no
contact column**, so unless a case does hold a mobile number or email, that member is the
client's invention and the client should drop it rather than the server invent a category to
match. Please say which.

**The wire vocabulary is the backend's to choose**, and the client currently has none — its
enum carries English labels and no wire values. Name the strings and the client will map them;
do not match the client's constant names by guesswork.

### `issues` — a design question, not a missing field

The client's `issues` list wants **per-field** correction items. The server stores
`kyc_documents.review_note` with `review_status`, which is **per-document**, plus a single
`kyc_cases.applicant_message` the client already renders. So this one cannot simply be
published; somebody has to decide whether corrections are per-field, per-document, or remain
one free-text message. **The client is not blocked on it** — `message` is rendered today — so
`submitted_categories` is the useful half to ship first.

### How to know it landed

The fixture recorder runs against the pinned tag, so move the pin and re-record.
(`tool/check_backend_routes.sh` ran against that tag too until 15 November 2026; it now reads
the vendored Node contract, D-219.) On the client side
`test/features/verification_dead_sections_test.dart` turns red the moment the client starts
decoding either list, which is the prompt to localise `VerificationItemCategory` — it is
currently excused from translation only because no resident can read it.

## Findings raised by this re-baseline

The Master Command carries F01–F12. These are additional, found while re-deriving. F13–F16
are **backend gaps**: the module is built and the route is absent. They are neither planned
work nor wiring work, which is why they had no name before and why they are the ones most
likely to be planned around by both sides and closed by neither.

| ID | Sev | Finding | Owner |
| --- | --- | --- | --- |
| **F13** | P1 | **No route closes, erases or deletes an account.** `Audit` serves consents and acknowledgements; nothing serves closure. Both app stores require an in-app account deletion path, so this blocks store submission. Needs TAB 18's retention schedule before it can even be specified — a municipal record cannot always simply be erased. | backend · TAB 22 |
| **F28** | **CLOSED, both sides** (`backend@c886eb6`) | **A KYC case had nowhere to put an identity document.** `POST me/kyc/documents` now attaches one, and the reviewer deciding the case can see and open it — without that half it would be a write nobody reads, which is the mistake F26 made one commit earlier. **No new table**: `Files` already owns slots, versioning, supersession, scan status and retention. Two types, closed; **no selfie, no liveness, no biometric**, because a facial image is not revocable the way a password is and a released build cannot grade its own verification. Accepted only while the case is the resident’s to change. The app offers them as *"documents you can send"*, never a checklist — a KYC case is adjudicated against the register first, and most residents are already in it. | closed |
| **F15** | **P0** | **No resident can create their own account.** The entire public `Identity` surface is sign-in. `auth/otp` answers "if that number is registered, a code has been sent to it" and returns null for a number it does not hold. Citizen accounts are created by staff at `POST admin/residents` and bound to a login at `POST admin/residents/{resident}/account-links` — admin-console surfaces this app may not call. **Onboarding on this platform is staff-mediated by construction, and this app ships a seven-field self-registration wizard with no server counterpart.** | product · LGU |
| **F16** | **CLOSED upstream** (`backend@7922e84`) | **A sign-in code was issued, recorded, and never sent.** Now sent, through a new `Modules\Shared\Contracts\TransactionalSender` — delivery that persists nothing, because `Notifier::notify()` writes title and body to a row read back over an authenticated API, and a one-time code stored there is a credential in an inbox. `requestSignInCode` no longer returns the code at all. Proven against the API running locally: 202, the code read out of the delivery, exchanged at `auth/otp/verify` for a Bearer token, `code-issued → code-sent → token-issued` in the audit trail. **But no SMS provider exists** — not unconfigured, *not chosen* — so a real resident still receives nothing until the LGU contracts one. That is procurement, and it is item 2 on `manual-tasks.md`. Nothing in this app changes either way: the client half of sign-in has been wired since TAB 02. | backend · TAB 02 |
| **F27** | P1 | **A push registration cannot be removed at sign-out.** `me/devices` deletes by device id; registering returns one, but this client discards it and holds only the push token, so there is no way to withdraw the registration it created. Sign-out tears down the local push service, so nothing arrives on the device — but the registration outlives the session server-side until it expires. On a shared handset that is the previous resident's case updates addressed to a phone somebody else is now holding, arriving on a lock screen that needs no password. Fixable client-side by keeping the returned device id; recorded because it is a privacy consequence, not a tidiness one. | this repo · TAB 13 |
| **F26** | **CLOSED, both sides** (`backend@c7a902d`) | **A resident could not report objectionable content**, which both stores require for user-generated content. `POST newsfeed-comments/{comment}/reports` now serves a resident surface — the staff moderation route is untouched and this app still never calls it. **A report changes nothing about the comment**: the first backend version moved it to `review-needed`, which `visibleComments()` filters out, so one resident reporting another would have removed them from the municipality’s feed; moderators find reports through `?reported=true` instead. The reason is a closed vocabulary with **no `other` and no free text**, because that box is where a resident writes a neighbour’s name and address into a municipal record. This app offers Report on every comment but its own, names what a report does and does not do, and **says plainly when the send failed** — a report button that silently does nothing is the defect F26 was filed about. | closed |
| **F25** | P1 | **The proxy body limit is unknown and is currently a guess.** A body over nginx's `client_max_body_size` is refused *by nginx*, before the application — so the answer is not the JSON envelope, carries no error code, and on some stacks arrives looking like a dropped connection. The app therefore refuses oversized uploads client-side first, at 8 MB, which is a number nobody has confirmed. **It must be reconciled with the deployed proxy before launch**: too high and residents still meet an unreadable failure after paying to upload; too low and the app refuses documents the office would have accepted. | backend · TAB 10 |
| **F24** | P1 | **There is no per-service intake form.** The app asks the server what to put on an application form, so a change to a programme does not need an app release. Nothing publishes that. The closest thing is a programme's requirement template (wired at TAB 07), but it is keyed by programme UUID rather than service code and lists documents to bring rather than questions to answer. Hardcoding a question list is a form the office never agreed to, collecting answers nobody reads — discovered wrong once a caseworker opens the first application. | backend · TAB 08 |
| **F23** | P1 | **A KYC correction cannot be filed the way the office asks for it.** `POST me/profile/corrections` takes named fields; this app groups what a resident recognises — "your details", "proof of identity" — because those are the categories a reviewer flags. "Your details" is three fields and a document is none of them. Categories that map to exactly one field are sent; the rest decline, because a correction filed against the wrong field is worse than one not filed — the resident believes the office has been told. Closing it needs per-field corrections in the app or a KYC-shaped route on the server. | decided · TAB 04 |
| **F14** | **CLOSED, both sides, proven live.** The backend publishes a public `GET barangays` carrying a UUID and a stable `code`, and `POST me/kyc` accepts `barangay_code` alongside the integer the admin console still sends. This app reads the directory with `BarangayApiRepository` and files a claim with `KycApiRepository.openCase`, which sends the code and never an integer. **Proven by this app’s own repositories against the API running locally** (`test/live/f14_live_proof_test.dart`): read the directory, take a `code` from what came back, open a case with nothing the server did not publish — case `01a014b2…` created, `claimed_barangay_id=1` resolved from `brgy-dolores`, birth date stored `1990-03-07` with no timezone drift. **Proven red the same way**: sending the directory’s own identifier as `barangay_id` instead is refused 422, which is exactly the shape of the original defect. `POST me/kyc/submit` then answered 200 and moved the case `draft → manual-review`. | **No barangay directory blocked the Verified state outright.** `POST me/kyc` required a `barangay_id` validated against the `barangays` table, and no route published that list to a resident. A resident cannot supply an identifier they have no way to obtain, so opening a KYC case was impossible from any client — which put the Verified state, the digital ID and every service resting on them out of reach. Filed at P2 as a registration-form inconvenience; it was the critical path. | backend · TAB 04 |
| **F22** | P1 | **There is no token-refresh endpoint, so "one refresh under concurrency" is "one sign-out under concurrency".** TAB 03 asks that an expired token trigger exactly one refresh with concurrent requests queued behind it. `Identity` publishes no refresh route at this baseline and inventing one would be a path the server never agreed to. `AuthCoordinator` already serialises recovery and its refresher is deliberately unregistered, so the guarantee holds with the honest verb: ten concurrent `401`s produce exactly one invalidation, asserted by test. | decided · TAB 03 (closed) |
| **F20** | **P0** | **Three of the six endpoints TAB 02 names are staff surfaces.** `POST auth/tokens`, `POST auth/tokens/mfa` and `POST auth/password/forgot` all filter `account_type = Staff` server-side and take an email and a password; a citizen account is excluded before the password is even checked. Wiring them would put admin-console surfaces in the resident repository, which Article 0 forbids outright, and the code could never do anything but fail. **Not wired, deliberately.** The consequence for TAB 02's definition of done: "signs in by password" and "with MFA enabled and disabled" are not applicable to this app — citizen sign-in is OTP only and `verifySignInCode` has no MFA branch. | decided · TAB 02 (closed) |
| **F21** | P1 | **The verification tier is not on `GET me`.** TAB 02 and TAB 04 both say the tier comes from `GET me`; that endpoint returns account fields — id, status, display name, `mobile_verified`, `mfa_enabled`, permissions, roles, `resident_id` — and no tier. It is `ResidentProfile`'s, on `GET me/profile`. Sign-in therefore reads both, and an account with no resident link or a failed profile read stays **unverified**. Without this, no resident could reach the Verified state at all. | this repo · TAB 02 (closed) |
| **F19** | P1 | **The programme contract was wrong on three axes, and one of them locked a door.** `ProgramRepository` declared programmes bearer-authenticated at `GET programs?status=active`; the route carries no `auth:sanctum`, there is no `status` parameter anywhere in the contract, and `programs/{program}` resolves by **UUID** rather than by the code the app was sending. The auth error was the expensive one: `/programs` required an account, so a guest could not read what the municipality had deliberately published for everyone — withheld from exactly the residents least likely to already have an account. The projection was also modelled from a "visibility matrix §5" the server no longer follows, which would have rendered every programme with a name and nothing else. | this repo · TAB 07 (closed) |
| **F18** | P2 | **`app/bootstrap` publishes no maintenance state.** The payload carries `service`, `api_version`, `server_time`, `timezone`, `client`, `features`, `support` and `conventions` — TAB 01 asks for a maintenance screen driven by it and there is no field. **Recorded with a decision rather than a request: the app infers maintenance from a live `503 SERVICE_UNAVAILABLE` instead.** Maintenance changes minute to minute; a flag read once at startup would announce it after it ended and miss one that began, and a client caching it to survive a cold start caches the most perishable fact the server has. A 503 is the server saying so, at the moment it is true. Do not "fix" this by adding the field. | decided · TAB 01 (closed) |
| **F17** | P1 | **Four repositories name the wrong module, and shrinking `PlannedModule` cannot catch them.** Removing the four shipped members made the compiler point at six files. It could not point at these, because the names they reference still exist and still mean something real — just not this. See the table below. | this repo · TAB 00 (closed) |
| **F31** | **CLOSED** | **Resident-to-office messaging is on the Node API.** `GET/POST /threads`, the message list and reply, mark-read, and close are citizen routes. Lists page with `limit` and `cursor`. An attachment is `media_id` or multipart `file`. The account thread calls reply, read, and close. Office pages stay public. The vendored contract is taytay-backend pull request 2, head `5f6fe0f`. | closed |
| **F32** | P1 | **Several resident screens still need routes the Node OpenAPI does not publish.** OTP sign-in, token revocation, programmes, the digital ID, household, assistance intake, notification devices and preferences, news comments, and account closure are absent. Those calls decline. The designs that need them are listed in the sprint sign-off. | backend |

### F17 in detail — the mis-attributions

| Repository | Claimed | Actually served by | Status |
| --- | --- | --- | --- |
| `PlannedVerificationRepository` | `Verification` (planned) | `ResidentProfile` — `me/kyc`, `me/kyc/submit`, `me/profile/corrections` | implemented |
| `PlannedProgramRepository` | `ServiceDelivery` (planned) | `ServiceCatalog` — `programs`, `programs/{program}` | implemented |
| `PlannedServiceRequestRepository` | `ServiceDelivery` (planned) | `Welfare` — `me/assistance/drafts`, `me/cases`, `me/assistance-history` | implemented |
| `PlannedRequirementRepository` | `ServiceDelivery` (planned) | `Welfare` + `Files` — `me/cases/{case}/requirements`, `documents/{handle}` | implemented |

`PlannedVerificationRepository` is the sharpest of these and turns on a single English word.
The backend's `Verification` is a verifier scanning a QR. What the repository actually does —
open an attempt, submit documents, read the outcome, answer a request for more information —
is KYC, which `ResidentProfile` has served since backend TAB 06. Its own domain file still
says "wire values are not published, so none are assigned here"; `me/kyc` publishes them.

### Additional staleness sources found

The app's beliefs were pinned to **three different backend commits**, not one:

* `lib/core/api/planned_backend.dart` — `7844859`
* `lib/features/registration/data/planned_registration_repository.dart` — `896cec9`, and it
  asserted `Identity` was "absent from `modules/`"
* `PlannedAnnouncementRepository`, `PlannedEventRepository`,
  `PlannedDeviceSessionRepository` — an unnamed "committed endpoint matrix", with no commit
  at all, and hardcoded reason strings that no enum change could ever invalidate

`PlannedAnnouncementRepository` also asked for a path that has **never existed** on this
backend: `GET announcements` is served by no module at any commit, while `Content` has served
`GET newsfeed` since backend TAB 23. A wrong path and a wrong module status are separate
errors and that file carried both.

## Corrections to the Master Command's measured figures

Stated in the spirit of the document itself, which says to re-measure rather than trust.

| Master Command | Measured at this baseline |
| --- | --- |
| "16 of its 18 repositories are bound to stubs" | **14 of 16.** The composition root binds 16 repositories; 14 were stubs, 2 were real (`PlannedRepository` count verified against `app_dependencies.dart`). |
| "four of six planned modules have since shipped" | Correct — but understated. **Zero of the 14 stubbed repositories are blocked on a genuinely planned module.** Every one has endpoints serving today, or a backend gap (F13–F16) that is not a planned module either. |
| "~70 resident endpoints" | Broadly right and incomplete: the inventory omits `Audit`'s resident privacy surface (`GET/POST me/privacy/consents`, `DELETE me/privacy/consents/{purpose}`, `POST me/privacy/acknowledgement`) and the public `GET privacy/notice`. |
| "Flutter 3.44.0 stable — present and working on this machine" | This machine runs **Flutter 3.47.0 / Dart 3.13.0**, inside the `^3.12.0` constraint. Suite and analyzer both clean on it. |
| F05 "the backend publishes the wrong error codes" | **Closed upstream** at this baseline. |

## The work plan for TABs 02–13

This is the failure list the re-baseline produced, captured as required by TAB 00's
definition of done. Six files came from the compiler; four more came from reading the two
contracts side by side, and would have shipped silently otherwise.

| Repository | Module | Endpoints | Wired by | Caught by |
| --- | --- | --- | --- | --- |
| `PendingBackendAuthRepository` | `Identity` | `auth/otp`, `auth/otp/verify`, `auth/tokens`, `auth/tokens/mfa`, `auth/password/forgot`, `DELETE auth/tokens/current` | TAB 02 | reading (no enum reference) |
| `PlannedDeviceSessionRepository` | `Identity` | `me/sessions` ×3, `me/devices` ×3 | TAB 03 | reading (no enum reference) |
| `PlannedRegistrationRepository` | `ResidentProfile` (directory only) | `barangays` served; **the rest blocked, F15** | product decision; `listBarangays` wired via `BarangayDirectory` | compiler |
| `PlannedResidentProfileRepository` | `ResidentProfile` | `me`, `me/profile` | TAB 04 | compiler |
| ~~`PlannedVerificationRepository`~~ → `KycApiRepository` | `ResidentProfile` | `me/kyc` ×3, `me/profile/corrections` ×3 | **TAB 04 — wired; `POST me/kyc` closed F14** | reading (F17) |
| `PlannedHouseholdRepository` | `ResidentProfile` | `me/household` | TAB 05 | compiler |
| `PlannedCredentialRepository` | `Credential` (flagged off) | `me/credential`, `me/credential/qr` | TAB 06 | compiler |
| ~~`PlannedProgramRepository`~~ → `ProgramApiRepository` | `ServiceCatalog` | `programs`, `programs/{program}` | **TAB 07 — wired** | reading (F17) |
| `PlannedServiceRequestRepository` | `Welfare` | `me/assistance/drafts` ×5, `me/cases` ×3, `me/assistance-history`, `me/referrals` | TAB 08, TAB 09 | reading (F17) |
| `PlannedRequirementRepository` | `Welfare` + `Files` | `me/cases/{case}/requirements`, document upload and access, `documents/{handle}` | TAB 10 | reading (F17) |
| `PlannedAnnouncementRepository` | `Content` | `newsfeed` ×9 | TAB 11 | reading (no enum reference) |
| `PlannedEventRepository` | `Events` | `events` ×4, `me/event-registrations` ×2 | TAB 12 | reading (no enum reference) |
| `PlannedNotificationRepository` | `Notification` | `me/notifications` ×3, `me/notification-preferences` ×2 | TAB 13 | compiler |
| `PlannedAccountControlsRepository` | `Audit` (consents) | `me/privacy/consents` ×3, `me/privacy/acknowledgement`; **closure blocked, F13** | TAB 18, TAB 22 | compiler |

**Four of fourteen would have survived the mechanism TAB 00 specifies.** That is recorded
here rather than smoothed over, because it is the argument for the guard below: a compiler
check catches only the beliefs expressed as types, and the most confident wrong statements
in this app were expressed as prose.

## The three honest statements

The single sentence "the module is planned" was flattening three different situations with
three different owners. They are now three types, and telling them apart is the mechanism
this TAB delivers.

| Type | Means | Remedy | Members |
| --- | --- | --- | --- |
| `PlannedModule` | the backend has not built the module | backend roadmap | 2, no repositories |
| `BackendGap` | the module is built; **this route is not** | a named backend change | 4 (F13–F16) |
| `UnwiredRepository` | the route serves; we have not called it | an indexed TAB here | 14 |

Resident-visible behaviour is identical across all three — a temporary `ServerFailure`,
because "not built", "not routed" and "not connected" are the same afternoon to somebody
standing in a barangay hall. Only `AppFailure.debugMessage` differs, and that is for logs
and support tooling, never for a screen.

`UnwiredRepository.wiredBy` carries the TAB. The backlog is readable out of the source
rather than out of a document, because a document is what went stale.

## The guard

Three parts since 15 November 2026 (D-219). None of them uses the network. `tool/certify.sh`
runs both scripts, and names the backend clone it uses.

1. **`test/integration/backend_baseline_test.dart`** — runs in `flutter test`.
   Asserts that `PlannedModule`, `BackendGap` and `UnwiredRepository` agree with the tables
   in *this file*, and that this file names the Node contract's commit and sha256. Editing one
   without the other goes red.
2. **`tool/check_backend_baseline.sh`** — is the vendored contract the backend's own? It fails
   if `docs/integration/taytay-node-openapi.json` no longer has the recorded sha256 (an edit
   nobody declared), on any machine. When the backend clone (`TAYTAY_BACKEND`, or the sibling
   `../taytay-backend`) has the recorded commit, it also fails unless
   `git show <commit>:openapi/openapi.json` is the vendored file byte for byte. With no clone, or
   a clone without that commit, it exits 3: the hash agrees and the origin is NOT PROVEN.
3. **`tool/check_backend_routes.sh`** — does the contract publish every route this app calls?
   It reads each `BackendRoute(verb, path, …)` in `lib/core/api/backend_routes.dart` and fails
   unless the vendored spec publishes that path under `/api/v1` at that verb, with the spec's
   `{param}` names flattened to `{}`. `routesAheadOfBaseline` is its ratchet: it fails on a
   missing route the list does not name, and on a named route the spec does publish. It walks
   the JSON rather than matching lines (the spec's indentation is not uniform), and refuses to
   run when the walk disagrees with the file's own count of path keys and `operationId`s.

Both scripts were proven against planted regressions on 15 November 2026: an undeclared edit
to the vendored file, the same edit with its sha256 re-recorded by hand, a CRLF checkout, a
recorded commit the clone lacks or that has no spec, no clone; a declared route the spec does
not publish, a wrong verb, a spec that stops publishing a called path, a stale entry in
`routesAheadOfBaseline`, an operation without an `operationId`, unbalanced JSON.

Until that date the second script compared the backend's
`docs/architecture/domain-boundary-map.md` at the tag `api-baseline-2026-08` with the module
table committed here, and the third read `Routes/api_v1.php` at the same tag. The Node backend
has neither the tag nor those files (its Laravel tree survives only at `laravel-archive`), so
both could only exit 2. The module table is now checked only against the enums, by part 1.

**Do not re-derive module status by grepping route files.** Routes tell you what is exposed,
not what is supported; a module can publish a route it considers internal. The committed
boundary map is the backend's own declaration and is the authority. Route evidence in this
document is used only to confirm that a specific endpoint exists, which is a different
question.

**Do not baseline against `main`.** A moving baseline makes the guard oscillate, and a guard
that cries wolf gets disabled, which returns this repository to the condition this document
exists to end. The Node pin is a commit for the same reason: vendor from a commit and record
it, never from a branch name.
