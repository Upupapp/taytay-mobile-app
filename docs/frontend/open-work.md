# Client-owed open work

**The working ledger for the front-end command sequence (TABs 01–09).** Everything here can be
closed by writing Dart in this repository. Nothing here waits on a person.

Its counterpart is `docs/integration/manual-tasks.md`, which holds what *cannot* be closed by a
commit. The two lists are disjoint by construction: an item moves between them only when its
nature changes, and the move is recorded. That split is the lesson F16 taught — most blockers that
look organisational have a seam somebody can build before the decision arrives.

Established by **TAB 00 of the front-end sequence, 19 August 2026**, against
`taytay-mobile-app@bc9cdb5` and `taytay-backend@4236b51`.

---

## Measured at TAB 00

Figures from the run, not from any document.

| | |
| --- | --- |
| `flutter analyze` | **clean** — no issues |
| `flutter test` | **1,386 passing, 1 skipped** |
| Wiring detector | **16 wired, 1 stubbed** (`registrationRepository`, blocked — F15) |
| `tool/check_backend_baseline.sh` | **OK — 17 modules agree** at `api-baseline-2026-08` (`eec71e6`) |
| Working tree | clean at start |
| `origin/main` | **61 commits behind local; nothing has ever been pushed** |

---

## The client-owed rows

| ID | Sev | Finding | Closes in |
| --- | --- | --- | --- |
| **C-01** | P1 | Two upload ceilings disagree, and neither is the server's | **TAB 01 — CLOSED** |
| **C-02** | P1 | A push registration cannot be withdrawn (F27) | **TAB 02 — CLOSED, as a seam** |
| **C-03** | P1 | A registration wizard with no server counterpart (F15, client half) | **TAB 03 — CLOSED, client half** |
| **C-04** | P1 | KYC corrections keyed by category here, by field on the server (F23) | **TAB 04 — CLOSED** |
| **C-05** | P2 | The client overrides the page size the server published for this channel | **TAB 05 — CLOSED** |
| **C-06** | P1 | "One refresh is one sign-out" is decided but never proven under concurrency (F22) | **TAB 06 — CLOSED, and it was not holding** |
| **C-07** | P1 | No TalkBack or VoiceOver session has ever been run | **TAB 07 — PARTIAL; still no screen reader** |
| **C-08** | P1 | No physical device run; no iOS run of any kind | **TAB 08 — PARTIAL; iOS runs, Android has never run** |
| **C-09** | **P1** | The app calls **four** routes that do not exist at its own pinned baseline | **detected and guarded; resolution still blocked** |
| **C-10** | P3 | The baseline guard's network path cannot work in this programme | **TAB 00A — CLOSED** |
| **C-11** | **P1** | The verification correction flow cannot render against the real backend | **CLOSED — the app now reads what the server sends** |
| **C-12** | P2 | Three privacy-critical decoders, ~29 tests, and no production caller | **CLOSED — all three deleted, assurance moved onto the real decoders** |
| **C-13** | **P1** | The app told residents only the LGU could change a field the office lets them edit | **CLOSED** |

C-01 through C-08 are the findings the front-end command was written from, each already carrying a
TAB. **C-09 and C-10 were found by TAB 00 and the command did not anticipate them.** They were
recorded here rather than quietly folded into a neighbouring TAB, and then taken as an inserted
**TAB 00A** on the owner's instruction.

**TAB 00A closed C-10 and closed the part of C-09 that a repository can close.** The app can now
*see* route-level drift — `lib/core/api/backend_routes.dart` declares every route it calls, a Dart
test keeps that declaration honest against the source, and `tool/check_backend_routes.sh` checks
each one against the pinned baseline. What remains open in C-09 is the resolution: routes are still
ahead of the pin, and moving the pin needs the backend repository to be still.

> **The counts that used to sit in this paragraph were wrong and contradicted the rest of the
> file.** It said "all 49 routes" and "two routes are still ahead"; the manifest declares **52** and
> C-09 has been **four** since 2026-08-27 — which the section at *"C-09 is now four routes"* below
> already said. A document disagreeing with itself about a live P1 count is worse than one that
> never gave the number.
>
> The counts now live in one place in this file, immediately below, and
> `test/integration/backend_routes_test.dart` asserts they match the manifest — derived there, not
> transcribed here. If the manifest changes and this line does not, the suite goes red.

**C-09, current: 76 declared routes, 76 on the Node contract, 0 recorded ahead.** The one added last, on 2026-12-06, is `GET vocabularies` (the standards round: the server's labels, suffixes and limits, with the contract re-vendored at backend 23da743). Before it, on 2026-11-20, came `POST me/assistance-applications` and `POST me/assistance-requests/{id}/documents` (D-226), applying for Tulong from the app and sending more documents while a request is returned, on the Node export vendored from backend `6794f8d` (operations `applyForAssistance` and `addMyAssistanceRequestDocuments`). The one added before them, on 2026-11-16, is `GET me/assistance-requests` (D-223), the resident's own assistance requests, on the Node export vendored from backend `d1e997c` (operation `listMyAssistanceRequests`). The one added before it, on 2026-11-15, is the change stream `GET changes` (D-218, DL-222), opened by `ApiClient.openChangeStream`, on the Node export vendored from backend `52c82cb` (operation `streamChanges`). The three added before it on 2026-11-12 are the resident sector routes (D-215): `GET me/sectors`, `GET me/sector-applications` and `POST me/sector-applications`, citizen pack B4, on the backend's B4 contract (`7132698`), on the Node export vendored from backend `98a4f19`. The one added on 2026-11-12 is `GET me/consents/current` (D-208), on the Node export vendored from backend `5209f75`. The one added later on 2026-11-08 is `GET events/{id}/cover`, on the Node export vendored from backend `7522174` (D-193). The four added before it that day are the resident events routes, on the Node export vendored from backend `580acbb` (D-191). The eight added on 2026-11-07 are the document-request (issuance) routes, on the Node export vendored from backend `2fd0566`.

---

## C-09 — the app is wired to routes newer than the baseline it pins itself to

**Severity P1. Found by TAB 00, step 2.**

`lib/core/api/backend_baseline.dart` pins this app to `api-baseline-2026-08` = `eec71e6`, and
`docs/integration/backend-baseline.md` is described as the authority for module status, guarded in
both directions. Two wired client features call routes that **do not exist at that commit**:

| Client call site | Route | At `eec71e6` | At backend HEAD `4236b51` |
| --- | --- | --- | --- |
| `lib/features/registration/data/barangay_api_repository.dart:32` | `GET barangays` | **absent** | present (`BarangayDirectoryController`) |
| `lib/features/news/data/newsfeed_api_repository.dart:208` | `POST newsfeed-comments/{comment}/reports` | **absent** | present (`EngagementController::reportComment`) |

Thirty-three commits separate the tag from backend HEAD. Both routes landed inside that gap — they
are what closed F14 and F26.

**Why the guard did not catch it, and this is the important half.**
`check_backend_baseline.sh` compares **module status** — seventeen rows of built/enabled — and both
routes were added *inside modules that were already implemented at the tag*. `ResidentProfile` and
`Content` did not change status, so the guard passed, and it will keep passing no matter how many
routes appear or disappear inside a module the client depends on. **The guard is structurally blind
to the drift that actually breaks a client.** It answers "does this module exist" when the question
a client needs answered is "does this route exist".

Nothing is broken today: the app is correct against the backend as it stands, and both features
were proven against the API running locally. What is wrong is the *claim*. The repository states a
baseline it has already moved past, and its own guard reports agreement.

**Two honest closures, and why neither was taken in TAB 00:**

1. **Move the baseline forward** to a tag at or after the commit that added both routes, re-derive
   `backend-baseline.md`, and re-pin. This is the correct fix and it is **blocked right now**:
   `taytay-backend` is under another session's active control — its HEAD moved from `5bdc7d6` to
   `4236b51` during this TAB — and a baseline taken from a repository that is moving is stale
   before it is written. It also requires creating a tag in a repository this sequence does not own.
2. **Extend the guard to assert routes, not only modules** — the app declares the routes it calls
   and the guard checks each exists at the pinned baseline. This belongs in this repository and
   would have caught C-09 on the day it was introduced.

**Taken as TAB 00A, 19 August 2026.** Option 2 is done. Option 1 remains blocked and is the whole
of what is still open here: `routesAheadOfBaseline` in `backend_routes.dart` names the two routes,
and the guard fails if a third appears **or** if one of the two turns out to be served — so the
list can only shrink, and it cannot outlive the finding.

---

## C-10 — the baseline guard's network path is dead in a no-push programme

**Severity P3. Found by TAB 00, step 1.** *Superseded 2026-11-15 (D-219): neither backend guard reads the PHP tag or the network any more; see `docs/integration/backend-baseline.md`, "The guard".*

`tool/check_backend_baseline.sh` fetches the backend's boundary map from
`raw.githubusercontent.com` at the pinned tag unless `TAYTAY_BACKEND` names a local clone. Run
without that variable it fails:

```
curl: (56) The requested URL returned error: 404
FAIL: could not fetch docs/architecture/domain-boundary-map.md at api-baseline-2026-08.
```

**The tag exists only locally.** `api-baseline-2026-08` was created as a local annotated tag on
`taytay-backend` and, under this programme's standing boundary, has never been pushed — so GitHub
has never heard of it and the HTTP path can never succeed. The script's own header calls the local
clone "preferred in CI"; here it is not preferred, it is **the only path that can work**.

Nothing is wrong with the check — it passes correctly with `TAYTAY_BACKEND` set, which is how it
was run in TAB 00. What is wrong is that the documented default is one that cannot work, so the
first person to run it plainly reads a 404 as a broken guard rather than a missing variable.

**CLOSED in TAB 00A.** The guard now defaults to the conventional sibling checkout, keeps
`TAYTAY_BACKEND` as an override, distinguishes "that is not a checkout" from "that checkout lacks
the tag", and — if it ever does fall through to the network — says that a 404 is the *expected*
answer for an unpushed tag rather than reporting a broken guard.

---

## Not client-owed — restated, not adopted

Unchanged by TAB 00 and re-verified against `taytay-backend@4236b51`. Detail lives in
`docs/integration/manual-tasks.md`; this is the index, so that no front-end TAB adopts one by
accident.

| Finding | Route at backend HEAD | Owner |
| --- | --- | --- |
| **F03** signing keystore custody | n/a | LGU |
| **F13** account closure | **`POST /me/close` is published** and the repository calls it. The screen still does not offer deletion until the LGU retention schedule says what is kept | LGU retention schedule |
| **F15** no self-registration route | **still absent** | LGU product decision, then backend |
| **F16** codes reach nobody | seam present (`TransactionalSender`); bound to `NullTransactionalSender`, no vendor adapter exists | LGU procurement |
| **F24** no per-service intake form | **still absent** | the office that adjudicates each service |
| **F25** proxy body limit unknown | n/a — a deployment fact | whoever operates the deployment |
| **F29** no data-portability export | **still absent** | backend |
| KYC case has nowhere to put a document | **still absent** under `me/kyc` | backend |
| DPO, retention schedule, store accounts, staging, privacy policy | n/a | LGU |

**F14 and F26 are closed and leave this list.** Verified by opening the routes, not by reading a
commit message.

---

## Document divergences found, and what each was believed to be

TAB 00's fifth step. Recorded with file and line so the next reader can see which document was
trusted and why.

| # | Divergence | Resolution |
| --- | --- | --- |
| D-1 | `.claude/master-supervisor/integration/state.json` lists **F14, F16 and F26 as open P0**. F14 and F26 are closed on both sides; F16's engineering half is closed and only procurement remains. | `state.json` corrected in this TAB. The routes were opened to confirm it. |
| D-2 | `docs/integration/launch-dossier.md` strikes F14 and F26 through, and `state.json` was never updated to match — the two documents have contradicted each other since the dossier was amended. | Dossier was right. `state.json` now agrees. |
| D-3 | **`F28` names two different findings.** The dossier's F28 is "the release artifact declares four Android permissions, not two" (accepted, guarded). `manual-tasks.md`'s F28 is "a KYC case has nowhere to put a document". Two findings, one identifier, in the same repository. | Both are real. Neither is renumbered here — renumbering breaks every back-reference. The KYC-document one is listed **by description, not by number**, in the table above, and `manual-tasks.md`'s own rule ("items refer to each other by name, never by number") is the right one to extend to findings. |
| D-4 | The front-end master command's header states the backend baseline "plus the routes closed since". That phrasing is accurate but it conceals C-09 — it reads as though the pin covers those routes. | Accurate, and now qualified by C-09. |

---

## What this TAB did not establish

* **Nothing here has run against a deployed Taytay backend.** Every "present at HEAD" above was
  established by reading `taytay-backend` at `4236b51` on this machine. That repository was being
  actively modified by another session throughout this TAB, so its HEAD is a moving reference and
  is recorded as the commit observed rather than as a stable baseline.
* The 25-TAB integration sequence's own state is **preserved, not superseded**. Its verdict
  (NO-GO, platform scope) stands and is not restated as a client verdict — that is TAB 09's job.

---

## C-01 closed — TAB 01, 19 August 2026

The client now refuses what the server refuses, using the server's own number.

* `UploadPolicy` (`lib/core/documents/upload_policy.dart`) is **the only place in
  `lib/` that states an upload ceiling or an accepted-type set.** It is decoded from the
  `accepts` block the requirements response has been carrying all along.
* Both enforcement points take it as a parameter — `DocumentCapturePolicy.inspect` when the
  file is chosen, and the repository before the body is sent. The 8 MB constant is gone.
* The system picker's extension list is **derived** from the served MIME types rather than
  hand-listed, so it cannot offer a type the upload would refuse.
* A response without a usable `accepts` falls back to **8 MB — the lower** of the two ceilings
  replaced — labelled `UploadPolicySource.fallback` and recorded as
  `client_limitation_hit / unpublished_upload_policy` telemetry, so a fallback can never later
  be read as a measurement.
* Refusal copy names both real figures in English and Filipino. The file rounds **up** and the
  ceiling rounds **down**, so a refusal can never read "that file is 10 MB and the limit is
  10 MB".

**What this does not close.** F25 stays open: the deployed proxy's `client_max_body_size` is
still unknown (manual item 6), and it is a different limit from the application's. The client no
longer guesses low against it — a guess that was refusing documents the office would have
accepted — and a body refused by the proxy still surfaces through `ApiEnvelope`'s non-JSON
non-2xx path.

---

## C-02 closed — TAB 02, 19 August 2026

**F27 was misdiagnosed, and the misdiagnosis is the finding.** The note in
`notification_api_repository.dart` read: *"There is no route that removes a registration by push
token; `me/devices` deletes by device id, which this app does not hold."* Both halves are true and
the conclusion did not follow. `DELETE me/devices/{device}` exists, it existed at the pinned
baseline, and the id was **not unavailable — it was being discarded.** `POST me/devices` answers
`{"id": …}` with 201, and the client decoded it as `(_) {}`.

What changed:

* `registerPushToken` returns the server's id instead of throwing it away.
* `StoredSession.deviceId` holds it, with **exactly the lifetime of the token that can revoke
  it** — an id outliving its token names a registration the app can no longer revoke; a token
  outliving its id leaves a registration nothing knows to revoke, which is F27 itself.
* `PushRegistrationWithdrawal` is a port in `core/session`, because `SessionController` is the only
  thing that knows a session is ending and `core/` may not import `features/` (Article 2.3). The
  notifications repository implements it; the composition root binds it after `apiClient` exists,
  which is where the cycle had to be broken.
* Withdrawal runs on **both** session-ending paths — deliberate sign-out and `401` — and **before**
  the store is cleared, because the call needs the credential the sign-out is about to discard.
  All three properties are asserted, and each was proven red.
* **Sign-out is never blocked.** A refusal is recorded on `lastWithdrawalSucceeded`; an
  implementation that throws is caught. The port says implementations must not throw and the
  controller catches anyway — a rule this important should not rest on every future implementer
  having read a doc comment.

**What this does not do, stated plainly: nothing in production calls `registerPushToken`.** There
is no push service in this build — the launch dossier recommends launching without one until a DPO
has reviewed a processor — so today there is never a registration to withdraw. This is therefore a
**seam, not a live path**: it is complete, tested and proven red, and the day push is adopted the
withdrawal is already correct instead of being remembered. That is the shape F16 took, and it is
the shape this programme keeps choosing on purpose.

**The route guard earned itself here.** `DELETE me/devices/{}` was added by this TAB, and
`backend_routes_test.dart` failed the suite until it was declared — one TAB after being built, on
the first new route anybody wrote.

---

## C-03 closed — TAB 03, 19 August 2026

**The LGU's decision was not taken, and could not have been.** Whether residents should enrol
themselves is manual-tasks item 5 and it needs the municipality, not this repository. What the
client owed was to stop being wrong in the meantime: there is no self-registration route on the
server, so a resident who downloads this app fills in seven fields and meets a dead end.

* `OnboardingMode` has exactly two values and is read from `app/bootstrap`'s
  `features.self_registration` — the same arrangement `digital_id` already uses, where **both
  states ship in one build and the server decides which one a resident sees.** The day the LGU
  answers, it costs a line of configuration rather than a store release.
* **Default is staff-mediated**, including before the bootstrap has answered and if it never
  answers. A default that describes the platform is the safe one; a default that describes an
  intention is a bug waiting for the intention to change. The backend publishes no such flag
  today, which is correct — it has no route behind it.
* **The wizard is kept**, and made unreachable **in the route guard** rather than by hiding a
  button. A screen that hides its own entrance is still reachable by deep link, by the back stack
  and by the two other places in this app that navigate to it. `/register` resolves to sign-in,
  which is the honest next step.
* The staff-mediated entry is **a panel, not a disabled control**: what the office does, what to
  bring, and the office's own contact details **taken from the server**, because a phone number
  compiled into a released app is one the municipality cannot correct without a store submission.
  Both languages; both modes asserted by widget test.
* `registrationRepository` **stays stubbed** and its ledger entry now names this TAB. The stub
  count is still 1. TAB 03 built the seam around it and deliberately did not wire it.

**No identity-assurance step was invented.** No document capture, no selfie, no verification added
to the wizard on the theory that it will be wanted — that is the LGU's policy, and writing it here
would be inventing a rule the office never agreed to.

---

## C-04 closed — TAB 04, 19 August 2026

F23 was recorded as needing "a decision rather than code — either this app models corrections per
field, or the server accepts a KYC-shaped one". **The first was always available**, and it is what
TAB 04 built. No server change.

* `CorrectableField` models the server's **twelve** fields, read from
  `Modules\ResidentProfile\Contracts\CorrectableField` at the pinned baseline rather than
  inferred from the category names.
* Categories now carry a **list** of fields, not an optional single one. The old shape made "one
  field" the normal case and "several" the exception; it is the other way round, and every
  correctable category spans more than one.
* **The resident is asked which detail.** `address` is a barangay, a street *and* a purok — the old
  code silently sent `street_address`, so a resident correcting their barangay filed a street
  correction the office would read, find nothing wrong with, and close.
* **A document is refused before the input, not after the typing.** `identityDocument` and `photo`
  map to no profile field; the screen says so where the text box used to be. A refusal that arrives
  after the form is a refusal disguised as a form.
* Changing the chosen detail **drops the text typed against the old one**, so nothing is re-filed
  against a field the resident no longer means.
* Twelve field labels in English and Filipino — the server's own names are operator-facing and no
  resident has seen `purok_or_sitio`.

**Two guards, both directions each.** `tool/check_correctable_fields.sh` fails on a field this app
invents (the server refuses the whole request on an unknown key) **and** on a field the server
accepts that no category offers — a correction nobody can ask for, which nothing would otherwise
report. `test/features/correctable_field_test.dart` holds coverage inside the app. All proven red.

The vendored contract could not be used for this: it publishes the path and no request schema
(backend finding L-11), so the guard reads the backend clone like the route check does.

---

## C-05 closed — TAB 05, 19 August 2026

The finding said the client sent 25 where the server published 15. **It was worse than that.**

| | before | after |
| --- | --- | --- |
| declared defaults in `lib/` | **3** — `PageMeta`, `ProgramApiRepository`, `ServiceCatalogApiRepository` | 1, in `PagePolicy` |
| distinct values actually sent | **20 and 25**, depending on the screen | whatever the server publishes |
| inline ceilings (`clamp(1, 100)`) | **5** | 0 |

Nothing was broken, which is exactly why it was worth closing: three copies of a default agree
until one of them is edited, and no reader could have told which screen sent which number.

* `PagePolicy` holds the size and the contract's ceiling, and is **read** from
  `app/bootstrap`'s `client.default_page_size` — the per-channel value the server chose.
* It lives on `ApiClient` because every paged call already holds one, and because it is
  channel-level contract state of the same kind as the base URL — not because the transport
  decides it. `PlatformController` publishes it through a callback, so it still knows nothing
  about transport.
* **Clamped, not trusted.** An absurd value is brought into range rather than rejected, and
  `wasClamped` says it happened so the result is never read as the server's choice.
* **The fallback stays 25, not 15.** An app that quietly halved its page size on every screen the
  moment a fallback engaged would look like a performance regression with no cause anybody could
  find. Labelled `PagePolicySource.fallback` and recorded as
  `client_limitation_hit / unpublished_page_size`.
* **One deliberate exception, and it is argued in place**: the barangay directory asks for
  `PagePolicy.maxPerPage`, because a partial list of barangays is not a shorter list — it is an
  address a resident cannot select. It still goes through the policy so it cannot exceed what the
  server will serve.

An existing guard asserted each paged repository contained `clamp(`. It now asserts
`pages.clampRequest(` **and** the absence of `clamp(1, 100)` — a stronger statement, because the
old one would have passed a repository that clamped to a ceiling of its own.

**One red-proof in this TAB proved nothing and was redone.** It pointed at
`test/core/startup_test.dart`, which does not exist; the run "failed" on a missing file and looked
like a guard firing. Recorded because it is the exact failure this programme keeps finding — a
check that appears to work and is measuring nothing.

---

## C-06 closed — TAB 06, 19 August 2026

**The decision was recorded and the behaviour was not there.** Writing the concurrency test first
is what found it.

`SessionController.handleUnauthenticated` carried a doc comment reading *"Idempotent: several
in-flight requests can fail at once, and the resident should be told the session expired exactly
once."* That had been true — the body was synchronous up to `_set`, and `_set` collapses a repeated
state — and **TAB 02 ended it two hours earlier** by putting an `await` in front of it: the push
withdrawal.

Measured before the fix: **ten concurrent 401s produced ten teardowns.** The resident was still told
once, because the state still only changed once, so nothing visible was wrong. What actually
happened was **nine extra `DELETE me/devices` calls carrying a credential the server had just
refused**, on the connection of somebody whose session had died mid-screen. An expiry racing a
deliberate sign-out produced two.

* One `_endSession`, shared by both paths, single-flighted on an in-flight future rather than on a
  flag — a flag read before an `await` is a flag two callers read before either writes it.
* **The first reason wins** when an expiry races a sign-out. Neither is wrong, and inventing a
  precedence rule would mean claiming to know which the resident experienced.
* Clearing in `whenComplete`, so a teardown that fails cannot wedge the controller into a state
  where no session can ever end again.

**The sheet was making a promise the app cannot keep.** It said *"Nothing you submitted has been
lost."* Narrowly true and read as something else entirely — a resident does not separate what they
*submitted* from what they *typed*, and this app queues nothing (`DL-118`), so work not yet sent
when a session dies is gone. It now says what is true: what was sent is with the office, what was
not is not kept. That is `DL-87`'s rule about failed sends, applied to the moment a session ends.

Three notices, now localised and asserted distinct: expiry, deliberate sign-out, network failure.
Seven session-ending strings in both locales.

**No refresh was built, and a guard now says so.** There is no refresh endpoint at the pinned
baseline; the composition root registers no `TokenRefresher`, and a source-level test fails if one
appears — a behavioural test would pass just as well against a build that had quietly acquired one,
which is the change worth catching.

---

## C-07 — TAB 07, 19 August 2026: **PARTIAL, and the partiality is the point**

**No screen reader was run, and none could be.** No physical device has ever been attached to this
programme; no Android emulator image is installed; and **VoiceOver does not run on the iOS
Simulator**, which is the only runtime this machine has. `docs/frontend/accessibility-session.md`
records the whole of it, criterion by criterion.

What was delivered is the half a machine can prove — the semantics tree a screen reader reads:

* `labeledTapTargetGuideline`, `androidTapTargetGuideline` and `iOSTapTargetGuideline` across
  **11 routes × 3 access levels × 2 languages**, plus `/verification`. All pass. Both directions
  proven with planted defects.

**Two findings, and neither is a pass.**

**`textContrastGuideline` cannot judge this app.** It samples pixels; the primary buttons are a
brand gradient with white text, so the sample is nearly all fill and it called a 4.5:1 button
**1.06:1** — naming `#0B3D91`, which is `BrandColors.taytayBlue` exactly. It was dropped and
contrast was **not** weakened: `BrandGradient.worstCaseContrastRatio()` already proves the declared
foreground across the whole ramp including interpolated midpoints, which is stronger than sampling.

**This audit had a hole on its first draft.** The tap-target and Filipino sweeps ran only at
`verified`, and `resolveRedirect` moves a signed-in resident off `/sign-in` — so those routes booted,
redirected, and passed without rendering. A deliberately undersized button planted on the sign-in
screen **went undetected**. Fixed by running every level; re-planted to confirm it is caught now.

That is the **second** check in this sequence that appeared to work and measured nothing (the first
was a TAB 05 red-proof pointing at a file that does not exist). Recorded both times, because the
pattern is the finding.

**The single most valuable next step is one hour with a real Android phone and TalkBack, in
Filipino**, walking sign-in → home → KYC claim → upload. It answers most of the deferred table and
cannot be answered from here.

---

## C-08 — TAB 08, 19 August 2026: **PARTIAL**

**The app ran on an Apple runtime for the first time in this programme's history.** Built on a
Windows host through twenty-eight TABs, established as *compiling* for iOS during the integration
sequence — and never launched. On 19 August it was installed on an iPhone 17 simulator and rendered
its first screen correctly: brand blue, notch cleared, the `DEV` banner Article 7 requires, white
text on the brand-blue button.

That last detail settles TAB 07's contrast finding **by eye**: the button is white on blue, and
`textContrastGuideline`'s 1.06:1 really was the sampler weighing fill against fill.

`integration_test/device_journey_test.dart` is the first thing here to drive the app on a real
engine rather than a fake window — cold start to a readable frame, past the welcome scenes via
**Skip** (the escape nobody exercises by hand), and every shell destination in turn against an
unreachable API, so what is exercised is each screen's own empty and error state. Given F15 and
F16 that is **every journey a resident can complete today**: no account can be created and no code
is dispatched, so there is no authenticated journey to walk.

`integration_test` was added as a dev dependency with a stated reason (Article 1): it ships with the
Flutter SDK, adds nothing to a release artifact, and touches no identity, storage, networking or
crypto surface.

**Correction, made in TAB 09 before the gate: "neither could be run" was wrong.** `flutter
emulators` reports "unable to find any emulator sources", and that means *no AVD is configured*, not
*Android cannot run here*. Android Studio was installed the whole time, `sdkmanager` and
`avdmanager` were on disk, and `system-images;android-24;default;arm64-v8a` was one download away —
`minSdk = 24` exactly, and arm64, so it runs natively rather than under emulation.

The image was installed (4.2 GB), an AVD created, and **Android 7.0 / API 24 / arm64-v8a booted and
visible to Flutter**. It is the first time this app has run on Android in twenty-eight build TABs,
twenty-five integration TABs and eight TABs of this sequence.

**This is the fourth time in this sequence a tool said something true and I heard something
stronger** — after a red-proof pointing at a file that does not exist (TAB 05), an audit passing by
redirection (TAB 07), and a cold-start figure that was really `pumpAndSettle` timing out (TAB 08).
Recorded in place rather than quietly corrected, because four instances is a pattern and not a run
of bad luck.

An emulator is still not a handset: no thermals, no real camera, no network transitions, no screen
reader. And the row reading "Android, at any version" only **half** closes.

**Android builds, installs, launches and renders at API 24. Android journeys did not run.** The
driven walk was killed after 74 minutes having never left the onboarding screen, and a bounded
probe — an `integration_test` containing one `Text` widget — hung for twelve hours on a test that
cannot fail. That rules the app out of the diagnosis: **`integration_test` does not complete against
an emulated arm64 API 24 image on this machine**, while the same harness and the same file pass on
the iOS Simulator in ninety seconds.

A physical handset over `adb` would settle it in minutes and remains the thing worth an hour of
somebody's time.

**No performance figure here is a pass.** The budgets say each target needs a low-end device; an
iPhone 17 simulator on an Apple-silicon Mac is the opposite of one. Cold start is **reported and not
compared**, because comparing it would turn an untested claim into a green tick. The budgets stay
unmet in the honest sense: nothing has been measured on a device that could fail them.

The signing guardrail was re-verified rather than assumed: `key.properties` is absent and the
release build refuses instead of falling back to the debug key.

`docs/frontend/device-matrix.md` carries the per-criterion simulator-versus-device split. Nothing in
its right-hand column is claimed anywhere in this repository.

**Also corrected here:** `docs/integration/performance-budgets.md` still said "a feed page is 25
rows". TAB 05 made the page size the server's — 15 at the pinned baseline. Fixed rather than left
as a document contradicting the code.

---

## C-09 grew to four, and the guard earned itself twice on one day — 2026-08-27

The pre-push sweep ran the route guard and it went **red**. Both failures are worth recording,
because only one of them was real.

### The real one: two more routes ahead of the baseline

F28's client half — an applicant sending their identity document — calls `GET me/kyc/documents` and
`POST me/kyc/documents`. Verified both ways: **absent at `eec71e6`, present at backend HEAD**, added
on 24 August. Same condition as `GET barangays` and the comment-report route.

The ratchet refused the push until it was argued and written down, which is what an equality
assertion rather than a ceiling is for. **C-09 is now four routes**, and four is a different
statement from two: this app's baseline has been stale for a fortnight while both sides kept
building. The resolution is unchanged — move the pin.

### The false one: my own guard, defeated by a formatter

The guard also reported `POST newsfeed-comments/{}/reports` as an exception the baseline now
serves. **It does not.** `dart format` had wrapped the longer `BackendRoute(...)` constructors
across lines, and the guard's line-oriented extractor saw **37 of 53** declarations — so a declared
route looked undeclared, and the "stale exception" branch fired.

Two defects in one, and both mine:

* the extractor was line-oriented against a file a formatter owns;
* the failure message named only one of the two conditions that reach it — "the baseline DOES
  serve" — when "the app no longer declares it" reaches the same branch. It described the wrong
  cause with total confidence.

Fixed by squeezing newlines before matching, and by adding an assertion that the parser sees every
`BackendRoute(` in the file. That assertion was proven red: with the fix reverted it reports
`the manifest parser sees 37 of 52`. It would have caught the original bug on the day it appeared.

**This is the fifth instance of the sequence's own pattern, and the first inside code written to
prevent it.** A guard built to catch drift was silently defeated by a reformat, and reported a
cause that was not the cause. The lesson holds and now has a sharper edge: *a passing check is not
evidence until somebody has watched it fail* — and a **failing** check is not a diagnosis until
somebody has checked which branch produced it.

---

## C-11 — the correction flow cannot appear for a real resident (sweep, 2026-08-27)

**Three decoders, three different contracts, and only one of them exists.**

| | reads | |
| --- | --- | --- |
| **Server**, `GET me/kyc` → `applicantProjection` | `id`, `status`, `can_edit`, `submitted_at`, `message`, `claimed{}`, `resident_id`, `documents` | what is actually sent |
| **Production**, `KycApiRepository._decodeStatus` | `status`, `message` — **2 of 8** | drops `submitted_at`, `can_edit`, `documents` |
| **`VerificationStatusDto.fromJson`** — 145 lines, 12 tests | `state`, `issues`, `submitted_categories`, `resident_guidance`, `manual_review_available`, `submitted_at` | **the server sends none of these names** |

`loadOwnStatusDetail` builds a `VerificationStatusDetail` from **three** fields — stage, rawState,
residentGuidance — and never populates `issues`, `submittedCategories`, `manualReviewAvailable` or
`submittedAt`.

`verification_screen.dart:446` renders *"N things to fix"* from `status.issues`, and every input in
the correction section is built by iterating it. **`issues` is empty in production and the backend
has no `issues` key anywhere**, so that section renders for nobody.

**This is recorded against TAB 04's own work.** That TAB rebuilt the category→field keying for this
exact flow — modelled the server's twelve correctable fields, made the resident choose which detail,
refused documents before the input, added two guards and proved them red. All of it correct, and all
of it on a screen that cannot appear against the real backend. The mapping was traced meticulously;
where `issues` came from was never traced at all.

**It needs a decision, not a patch.** Either the backend publishes an `issues` projection for the
applicant — which is a real product question about how a reviewer's findings reach a resident — or
the correction UI comes out and the app tells a returned applicant to visit the office. Both are
defensible; neither is the client's to take alone.

**Until then the flow is dead, not broken.** Nothing misleads a resident today, because nothing
renders. That is the only reason this is P1 and not P0.

## C-12 — 403 lines of privacy decoder that nothing calls

`VerificationStatusDto` (145 lines, 12 test references), `ResidentProfileDto` (123, 8) and
`HouseholdDto` (135, 9) are **imported by no production file**. Each repository decodes inline with
its own private `_decode` static instead.

Their doc comments describe them as the privacy control — allow-list decoders whose tests feed
hostile payloads carrying `reviewed_by`, `risk_score`, `internal_notes`, `audit_trail` and another
resident's record, and assert none survives.

**Those ~29 tests certify a control the app does not use.** The production decoders were checked
during this sweep and are *also* allow-list — `_decodeStatus` names two keys and takes nothing else
— so **no leak is being claimed here**. What is claimed is that the assurance and the code have
come apart: the tests prove a property of a file, and the file is not on any path a resident's data
travels.

Same class as C-11 and found by the same scan. Closing it is a choice between adopting the DTOs in
the repositories or deleting them and moving their hostile-payload tests onto the private decoders —
the second is smaller and keeps the assurance where the data actually flows.

## Method note — the scan that found these was wrong twice first

The connectivity scan reported `app_lock_screen.dart` and `unwired_repository.dart` as orphans.
Both are false: the first is mounted by `taytay_resident_app.dart:162` rather than routed, and the
second **is** imported — the scan's import resolver missed it.

Both were caught by re-checking with an independent method before anything was reported. Recorded
because it is the same pattern this sequence has now hit six times, and because a stitch audit that
reports orphans without verifying them produces exactly the confident wrong answer it exists to
prevent.

---

## C-11 closed — and the defect was sharper than the finding

The finding said the correction flow could not render. True, and the more consequential half was
next to it: **`loadOwnStatusDetail` read three fields off an eight-field projection and dropped the
rest.**

* **`can_edit` is now read.** The office computes it from the case status
  (`KycStatus::isEditableByApplicant()`); this app inferred the same thing from its own reading of
  the stage and ignored the server's answer. `isEditableByApplicant` prefers the server and falls
  back to the inference **only when the field is absent**, so a response that does not carry it
  behaves exactly as before rather than locking a resident out of an open case.
* **`submitted_at` is now read.** That is why *"Sent on …"* never appeared for anybody — the screen
  had always known how to render it.
* `id`, `resident_id` and `claimed` are named in the decoder as deliberately not carried, so they
  read as considered rather than missed. `documents` is left to the endpoint that owns it, because
  taking it from two places gives the screen two answers the moment one goes stale.
* The document-upload affordance now gates on `status.isEditableByApplicant` rather than on the
  stage — a resident offered an upload the server will refuse has been invited to waste their data.

**Same class as the upload ceiling and the page size: a value the server publishes, derived locally
rather than read.** Third time this sequence has found it.

The `issues` question itself is untouched and stays with the backend: whether a reviewer's findings
reach a resident in-app is a product decision, and the flow remains dead rather than wrong.

## C-12 partial — and the three DTOs turned out not to be one case

Porting the first changed what was known about the other two, so they were **not** treated alike.

| DTO | Verdict | State |
| --- | --- | --- |
| `VerificationStatusDto` | **Fiction.** Read `state`, `in_progress`, `under_review`, `verified`. The server's `KycStatus` sends `draft`, `submitted`, `screening`, `manual-review`, `needs-more-information`, `approved`, `rejected`, `withdrawn`, `expired` — and **production's `VerificationAttemptState.parse` matches that list exactly**. | **Deleted**, its hostile-payload tests re-pointed at the repository |
| `HouseholdDto` | **Partly fiction** — reads `label`, `barangay`, `role`; the server sends `name`, `barangay_id`, `is_head`/`relationship_to_me`. **2 of 5 keys exist.** Also carries an `encodeCorrection` path with no production equivalent. | **Left in place** |
| `ResidentProfileDto` | **Unproven.** Its visible key constant (`verification_tier`) is one production also reads. | **Left in place** |

**The port caught me being wrong, and that is the strongest evidence in this entry.** The new
state-mapping assertions were written from the DTO's vocabulary; they failed, and the backend's own
enum settled it — production right, DTO fiction. A decoder whose tests certify an imagined API is
worse than no decoder, because the tests read as assurance.

The remaining two are **not** deleted in this pass. Porting the first revealed a contract mismatch
that needed care; `HouseholdDto` carries an encode path as well as a decode one; and rushing two
more on a pattern that has already surprised me once would be the seventh instance of this
sequence's own failure mode rather than a tidy finish.

**What is proven and should be believed:** no leak. The production decoders for all three surfaces
were read during this sweep and every one names its keys and walks past the rest.

---

## C-13 closed — a wrong statement about a resident's own rights

Found while establishing the profile contract for C-12, and the worst of the three because **it was
live on a screen that renders today**, unlike C-11's dead flow.

`GET me/profile` publishes `editable_fields` from `CorrectableField::selfServiceValues()`, and the
server's own comment says it is *"told explicitly rather than left for the client to infer from
which fields happen to be editable — an inference every client would implement slightly
differently."* **This app inferred it anyway**, from a `FieldOwnership` hardcoded into
`ResidentProfileField`, and named neither published field anywhere except a comment.

| Field | Server `isSelfService()` | App's declaration | |
| --- | --- | --- | --- |
| `mobile_number` | self-service | `accountOwned` | agrees |
| `email` | self-service | `accountOwned` | agrees |
| **`street_address`** | **self-service** | **`lguVerified`** | **wrong** |
| **`purok_or_sitio`** | **self-service** | **absent from the app entirely** | **wrong** |

So the profile screen told a resident *"Taytay LGU checked these against your documents. They decide
what you are entitled to, so only the LGU can change them"* about their own street address — which
the office lets them change themselves. That is not a cosmetic mismatch; it is the app misinforming
somebody about what they are allowed to do with their own record.

**Fixed by reading the list.** `ResidentProfileDetail.selfServiceFields` carries what the server
published; `ownershipOf` prefers it and falls back to the declaration only when the field is absent,
so an older response behaves exactly as before. An empty or malformed list stays **null** rather
than becoming an empty set — "the resident may change nothing" is the wrong way to fail. Both
surfaces follow it: the profile grouping and the contact editor's field list.

**Fourth instance of one pattern, and the clearest.** The upload ceiling (TAB 01), the page size
(TAB 05), `can_edit` (C-11) and now `editable_fields` — every time, a value the server publishes,
derived locally instead. Three of the four were found by reading the server rather than by any test
failing.

**And it lands on TAB 04.** That TAB hardcoded the twelve correctable fields into `CorrectableField`
and built `tool/check_correctable_fields.sh` — a guard requiring a local backend clone — to keep the
copy in sync. The list is on the wire. The guard exists because the app does not read it.

`purok_or_sitio` is **not** added here: the app has no label, hint or section for it, and inventing
those is a content decision rather than a decode fix. Recorded as open — a resident currently cannot
see or correct part of their own address.

---

## `purok_or_sitio` added, and an authorization rule corrected — 2026-08-28

Recorded as its own entry because what looked like adding a missing field turned into a conflict
between two rules, and the server settled it.

**The conflict.** This app holds a rule — *every eligibility-bearing field belongs to the LGU* —
with a sound reason: a resident who could edit their own birth date could grant themselves a senior
citizen benefit. It marked `street_address` eligibility-bearing. The server marks `street_address`
**self-service**.

**The server's own split resolves it.** `CorrectableField::isSelfService()` returns
`street_address`, `purok_or_sitio`, `mobile_number` and `email` — and **not** `barangay_id`. The
office distinguishes *which barangay serves you* from *where in it you live*. This app conflated the
two and put the eligibility flag on the wrong one.

So the rule keeps its teeth and the field wearing the flag wrongly was corrected. Birth date, sex,
civil status and **barangay** stay LGU-owned and eligibility-bearing — barangay is the case the rule
exists for, and it must never gain a control on the contact editor.

**The editable set is four because the office says four.** Changed across four layers: the field
enum, `ContactDetailsUpdate`, the repository's change map, and the editor's controls. The
declaration was corrected as well as the runtime read, so the **fallback** is right too — a response
that stops publishing `editable_fields` must not reintroduce the wrong sentence.

**A false comment found on the way.** The editor's field switch claimed *"adding an account-owned
field is a compile error until it has a control"*. The `_ =>` catch-all meant it never was: a new
editable field would have rendered as an **empty row**. Replaced with a test that asserts what the
comment described. Same shape as TAB 06's `Idempotent`, which was also false when checked.

## Still open

* **`check_correctable_fields.sh`'s future.** It can no longer catch "you will send a field the
  server refuses" — the runtime read does that. It can still catch "the office offers a field this
  build has no label for", which is exactly the `purok_or_sitio` gap. Owner decision.
* ~~**The profile field labels are not localised.**~~ **CLOSED 2026-08-28** — see below.

---

## The profile surface now speaks Filipino — 2026-08-28

`ResidentProfileField` carried English labels and hints as enum constants and the screens rendered
them directly, so **the one surface where a resident reads their own government record stayed in
English while the rest of the app translated.** In a municipality where Filipino is the language the
service is actually for, that is not a polish item.

21 keys in both locales: nine field labels, seven hints, both section headings and their
explanations, and the "(optional)" suffix. Every render on both profile screens goes through the
localiser — a grep for hardcoded copy on those surfaces returns nothing. The enum keeps its English
as the no-context fallback, the arrangement `AppFailure.residentMessage` already uses.

Guards, both proven red: a screen reverted to the enum's English, and one Filipino key deleted.

### A live bug, already caught, that I had explained away

The `purok_or_sitio` control's label was the literal string `${field.label} (optional)` — an escape
that survived an edit earlier the same evening, so the field rendered a raw Dart expression as its
label.

**It had already been caught.** `find.textContaining('Purok or sitio')` found nothing, and I read
that as *"the field is below the fold in a lazily-built ListView"*, removed the assertion, and moved
on. The finder was right, the diagnosis was wrong, and deleting the assertion deleted the evidence.

The assertion is restored with that history written into it. **This is the seventh instance of this
sequence's pattern and the first where a working check was actively removed** — the others were
checks that never worked. A failing assertion is a fact; the explanation for it is a hypothesis, and
they should not be given the same weight.

## Still open

* **`check_correctable_fields.sh`'s future** — owner decision, unchanged.
* **Other enums may carry the same untranslated copy.** `KycDocumentType`,
  `HouseholdCorrectionKind` and `VerificationItemCategory` all hold `label` constants.
  `ResidentProfileField` was fixed because it was the surface in hand, not because it was shown to
  be the only one. **Not yet swept.**

---

## The copy sweep — what it measured, and what it missed — 2026-08-28

Started as "localise the profile labels" and turned into three findings, two of them about my own
scanning rather than about the app.

**Localised in this pass:** the profile surface (21 keys), the verification surface (20 keys,
including the screen's **headline** — the sentence by which somebody learns whether they can hold a
digital ID), and the assistance-intake validation messages (11 keys).

**A guard now classifies every enum carrying resident-facing copy** —
`test/core/resident_copy_localisation_test.dart`. Eighteen of them: **6 localised, 4 argued as
never rendered, 8 recorded as untranslated debt on a ceiling that only shrinks.** A new enum with
copy fails the suite until somebody says which it is.

It is a **coverage** guard rather than a render-site scan, and the reason is written into it: a
`.label` scan cannot be honest without type information, and the ad-hoc version written during this
sweep reported every enum as rendered in thirty files. That result was discarded rather than acted
on.

### Two corrections to my own record

**The guard's first two entries were wrong.** `ConsentKind` was recorded as reaching
`event_registration_controller.dart`. It does not — that code operates on `ServerConsent`, whose
label comes from the server. And both `ConsentKind` and `RegistrationStep` render only in the
registration wizard, which **TAB 03 made unreachable**. I was one command from spending a TAB
translating a screen no resident can open, which is precisely the mistake TAB 04 made on the
correction flow and which this ledger criticises at length.

Caught by checking the type before editing. The corrections are kept in the guard rather than
edited out.

**The guard measures one class of the problem and I reported its number as the whole.** There are
**21 hardcoded English sentences in domain and controller code** — validation messages, not enum
copy — and no enum-based guard can see them. `assistance_intake_validation.dart` was live and
untranslated on the screen a resident uses to ask for help; it is fixed. The rest are not yet
audited.

### The design the validation fix needed

`FieldError.message` is a mixed carrier: some of it this app's prose, the rest the server's
validation text, which Article 5.5 deliberately allows through. That mix is *why* the client half
stayed English — a localiser cannot translate a `String` without knowing which half it came from.

So the client half now carries a `ValidationMessage` kind, with `subject` and `limit` held
separately rather than baked into the sentence, so a translation can place them where its own
grammar wants them. A `FieldError` with a kind is this app's and is translated; one without is the
server's and is shown as sent.

### The 4 "not resident-facing" claims — checked, and 3 were wrong (2026-08-28)

The line below predicted this was the likeliest place the guard was wrong. It was, and by a wider
margin than the prediction: **three of the four claims were false, and the fourth was right for the
wrong reason.**

| Enum | Claim | Truth |
|---|---|---|
| `ResidentCapability` | "the gate sheet composes the sentence" | **Wrong.** `capability_gate.dart:111` → `StatusView(title:)`, rendered at `titleMedium`, on **12 mounted screens**. |
| `ResidentIntentKind` | "diagnostic, never rendered" | **Wrong.** Interpolated into both gate sheets, `access_gate_sheet.dart:147` and `:190`. |
| `DocumentSource` | "the picker sheet composes its own copy" | **Wrong.** `requirements_screen.dart:478` → `AppButton(label:)`. The field's own comment reads *"Resident-facing action label"*. |
| `ServiceCategoryIcon` | "the label picks a glyph" | **Right conclusion, wrong reason.** `.icon` picks the glyph; `.label` is the screen-reader name. It is unrendered only because `FeatureIcon` has **no production caller at all**. |

So the single largest heading on every gated screen in the app was English on a Filipino device,
and the guard written to catch exactly that was asserting it could not happen.

**Every one of the four was written by reading the enum's doc comment instead of following the
value to a widget.** Two of them contradicted a comment sitting one line away in the same file.
Reading tells you what a name suggests; only tracing tells you where a string lands. This is the
same failure as the `ConsentKind` entry above, and it is now the third time in this programme.

**What changed as a result:**

* All three now have localisers — `capabilityLabel`, `gateSignInMessage` / `gateVerificationMessage`,
  `documentSourceLabel` — and 32 new keys in both `.arb` files.
* The gate sentences moved from **fragment substitution to whole sentences**. Translating
  `intent.description` alone would not have worked: Filipino needs `mag-apply` after *para* and
  `makapag-apply` after *bago ka*, so one fragment cannot serve both frames.
* **`test/core/gate_copy_render_test.dart` is new**, and is the real lesson. A coverage guard can
  only catch an enum nobody *classified*; it is structurally blind to one classified **wrongly**.
  The new file pumps the widgets in Filipino and reads what comes out. `CapabilityGate` — on 12
  screens — had **no test of any kind** before it, which is how this survived.
* **The guard was lying about itself.** `every enum called localised actually has a localiser` was
  `locales.contains(name)` — satisfied by an import line. Renaming `capabilityLabel` away left it
  green. It now requires a real signature. Found only by red-proofing; the check had passed every
  run since it was written.

### The gate screens are now Filipino end to end (2026-08-29)

Fixing the enum copy left those two screens **half-localised** — a Filipino headline over English
buttons, which is arguably worse than consistent English. The remaining 24 literals are now
translated: `CapabilityService.explain` and `requirementLabel` (kept as no-context fallbacks, the
`AppFailure.residentMessage` arrangement), the locked view's actions, and every title, reassurance
and button on the gate sheet. 187 keys per locale, at parity.

**A third guard was overstating itself.** `the two locales actually differ` claimed to catch "a
Filipino file that is an English copy" and asserted on **two hand-picked keys out of 187** — it
would not have noticed 24 new keys shipping untranslated. It now walks every key, with a
ratchet allow-list of 8 that may only shrink, and fails in both directions. That is the third
check in two days whose name promised more than its body delivered:

| Check | Claimed | Actually did |
|---|---|---|
| `every enum called localised actually has a localiser` | a localiser exists | the enum is *mentioned* in the file |
| `the two locales actually differ` | the files differ | 2 of 187 keys differ |
| `notResidentFacing` entries | the string cannot render | the doc comment said so |

`fieldSuffix` is on the allow-list marked **UNREVIEWED** rather than justified — nobody who
speaks Filipino has looked at `'Suffix (Jr., III)'`, and recording that honestly is better than
inventing a reason.

### The third blind spot is closed (2026-08-29)

An enum could be correctly classified, correctly localised, fully translated — and still render in
English, because nothing checked the call sites. `test/core/raw_enum_render_test.dart` now does.

**Its first run found four raw renders, three of them unknown:**

| Site | What rendered in English |
|---|---|
| `home_sections.dart:406-407` | `s.label`, `s.summary` — the first card a resident sees after signing in |
| `profile_screen.dart:369` | `capability.label` — **one line below** an edit made the day before; the subtitle was localised, the title was not |
| `verification_screen.dart:558` | `stage.nextActionLabel` |

`verificationStageCopy` had existed all along and the verification screen used it. The home card
did not.

**Why no guard objected.** `nextActionLabel` was missing from the copy-field list in
`resident_copy_localisation_test.dart`, so a button label holding resident copy was invisible to
it. The field is a getter rather than a `final String`, so that scanner would not have matched it
regardless — the addition there is defensive; the new guard is what actually catches it.

**What the new guard can and cannot see**, stated because three checks in this suite have now
promised more than they delivered. It sees copy fields read from a variable whose type is *written
down*, and constants accessed directly. It does **not** see a variable whose type is inferred —
`final stage = _status?.stage;` then `stage.nextActionLabel` is invisible. Closing that needs the
analyzer package and a custom lint. It is a floor, not a ceiling.

It also flagged its own explanatory comment on the first run, which named `s.label` while
describing the bug it had just fixed. Comments are now blanked before scanning, newlines preserved
so line numbers stay true — rather than rewording the prose to satisfy the regex.

### The reachable copy debt is closed (2026-08-29)

Five enums localised — `HouseholdCorrectionKind`, `HouseholdRole`, `ReportReason`,
`NotificationCategory`, `InboxGroup` — 36 keys, 233 per locale, at parity. That is the last of the
resident-facing enum copy that a person can actually reach.

**`InboxGroup` uses the accessor shape, not a function in `app_locales.dart`.** It had to: the enum
lives in a presentation file, and `core/l10n` importing `features/**/presentation` is a layering
violation that only `app_router.dart` is permitted. The first attempt did exactly that and it went
unnoticed until the import list was read — no guard covers the layering rule.

**`VerificationItemCategory` stays untranslated, and the recorded reason was wrong.** It said the
correction flow "cannot render against the real backend". True, but the real reason is worse:
**nothing populates `submittedCategories` or `issues`.** `_decodeDetail` decodes five fields and
neither is among them, so both lists are always empty and **two whole sections of the verification
screen are dead on every device** — the "What Taytay LGU has from you" card and the issues list.
`verification_screen_test.dart` constructs those lists directly and passes, so the widgets are
proven to work and nothing proves they are ever reached.

### A fourth guard could not fail

`date_dependence_test.dart` — "anything that groups or labels by recency takes a clock" — asked
whether the **file** mentioned a clock, not whether the code that labels by recency took one.
`notification_inbox_controller.dart` holds both `InboxGroup` and a controller with an injected
`DateTime Function()`, so the file passed however `InboxGroup.of` was written. Deleting that enum's
`now` parameter outright left the test **green**.

Found by red-proofing: the proof produced no red. It is now scoped per top-level declaration and
fails as it should. That is the fourth check in three days whose name promised more than its body
delivered — the pattern is now the finding, not the individual bugs.

It also fired a false positive first: translating `InboxGroup` put 'Today' and 'Earlier this week'
into the **generated** `app_localizations_en.dart`, a string table that cannot read a clock at all.
Generated output is now skipped, keyed off `gen-l10n`'s own marker rather than a path, so a
hand-written file cannot opt out by moving into `lib/l10n/`.

### C-14 — two sections of the verification screen are dead, and it is backend-owed (2026-08-29)

`verification_screen.dart` draws a "What Taytay LGU has from you" card from `submittedCategories`
and a corrections list from `issues`. **Neither list is populated by any production code**, so both
sit behind an `isNotEmpty` check that is always false, on every device.

**Checked against the backend before writing a line of client code.** `applicantProjection` in
`KycController` serves exactly seven things at `backend@api-baseline-2026-08` — `id`, `status`,
`can_edit`, `submitted_at`, `message`, `claimed`, `resident_id`. No category list, no issue list.
**This is not a client decoder gap and cannot be fixed here.**

**Why `claimed` is not the answer, though it looks like it.** `claimed` carries the resident's
actual submitted *values* — names, birth date. `submittedCategories` is a privacy-safe summary of
the *kinds* of information held. Filling that card from `claimed` would convert a category summary
into a re-display of personal data under the same heading — a more exposing feature, not the one
that was designed. The categories cannot be derived from anything on the wire.

**The trap this exposes.** `verification_screen_test.dart` constructs both lists directly and
passes. The widgets are proven to work and **nothing was proving they are ever reached**. A green
suite meant "renders correctly when given data" and was read as "renders". That is the same shape
as every other finding this week, in a different disguise.

`test/features/verification_dead_sections_test.dart` now holds the gap open: it documents the
decode and ratchets on any client-side producer appearing, at which point `VerificationItemCategory`
needs localising.

**Handed off 2026-08-29.** Written up in `docs/integration/backend-baseline.md` under
*C-14*, with an owner, alongside the two genuine module gaps — that file is where findings closable
by code belong, per `manual-tasks.md`'s own rule. The request is grounded in the server's schema
rather than in what the client wishes existed: `kyc_cases.claimed_*` and `kyc_documents.document_type`
already carry everything `submitted_categories` needs, so it is a projection change, not a schema
question. Two things are deliberately left to the backend to decide — the **wire vocabulary** (the
client's enum has English labels and no wire values, and guessing them here would fork the contract)
and whether a `contact` category exists at all, since `kyc_cases` has no contact column and that
member may be the client's invention.

`issues` was **not** requested as a field. The server stores `review_note` per *document* and one
`applicant_message` per case; the client's list wants per-*field* items. That is a design decision
somebody has to make, not a value to publish, and the client is not blocked on it — `message`
renders today. **It does not detect the server growing the field** — the decoder allow-lists its
keys and walks past unknown ones by design. That is `check_fixture_drift.sh`'s job, and that guard
is unproven while `TAYTAY_STAGING` is unset. Stated because the first draft of the test claimed
otherwise and red-proofing caught it.

### Residents were reading the backend's wire codes (2026-08-29)

`services_screen.dart` passed `service.category.raw` to the category tag and `category.wireValue`
to the filter chips, so the service catalogue labelled its categories **`dokumento`, `buwis`,
`kalusugan`, `trabaho`, `ids`, `national`** — the backend's own enum codes.

**Why it survived a whole programme.** Four of the six are Filipino words by coincidence, so on a
Filipino device it looked like copy. `ids` and `national` are not words in either language, and a
lower-case wire code is not presentation copy in any of them.

**The labels already existed and were stranded.** `ServiceCategoryIcon` in
`shared/illustrations/feature_icons.dart` carried "Documents", "Taxes and fees", "Health"… and
nothing rendered them, because nothing mounts `FeatureIcon`. So the unmounted-widget item and this
defect were the same item: the names the screen needed were sitting on a widget no screen used.

**Resolved by having one source of truth, not three.** `serviceCategoryLabel` owns the six names
and translates them. `ServiceCategoryIcon` is now **icon-only** — its `label` field is deleted,
because a second source of truth that could never be translated (an enum constant has no
`BuildContext`) is exactly what caused this. `FeatureIcon.category` takes its accessible name from
the caller, who has a context and can translate it.

That also empties `notResidentFacing` in `resident_copy_localisation_test.dart`. Worth stating
plainly: **every entry that list ever held turned out to be wrong.**

**New guard: no screen renders a wire value as copy.** `wireValue` and `raw` are correct
everywhere else — they are what the API is called with — so the check bans one reaching a `Text` or
a `label:` in presentation code. Red-proofed against both original sites.

### Article 2 is enforced now, and one clause of it is not true (2026-08-29)

The layering rules had no test. `test/core/architecture_test.dart` covers all four, each
red-proofed by breaking it and watching the suite go red — six checks, six proofs.

**Rules 2.1 and 2.2 were clean on first measurement** — zero violations — so they are enforced
outright with no exception list. Worth recording: a guard adopted with a long list of exemptions is
usually a guard that will never go red.

**Article 2.3 as written is not true, and the test says so rather than papering over it.** The
constitution says `core/` never imports `features/`, with `app_router.dart` the only exception.
**The code has never obeyed that**: thirteen imports cross from `core/` into `features/**/domain/`,
and they are deliberate — a localiser cannot translate an enum it may not name. Every one points at
`domain/`, the layer with no Flutter and no JSON in it, so none is the coupling the rule guards
against.

So the guard enforces the absolute half — **`core/` must not reach a feature's `data/` or
`presentation/`**, which is exactly what was broken on 2026-08-29 — and admits `core/ ->
features/**/domain/` from a named list of three files. New imports inside those files are routine;
a new file on the list is a decision. **RESOLVED the same day: the owner ruled "allow core".** Article 2.3 is amended
to say `core/` must not reach a feature's `data/` or `presentation/`, with `domain/` permitted and
the reasoning written into the clause. The three-file allow-list in the guard is **deleted** — it
enforced something stricter than the constitution now says, and a test that fails on permitted
behaviour is the same mistake as one that passes on forbidden behaviour, pointed the other way.

Following the Article 10 precedent, `release_readiness_test.dart` now asserts that Article 2.3
still *states* the prohibition the guard enforces, so a later amendment cannot delete the clause
and leave a test citing a rule that no longer exists. Red-proofed three ways: deleting the clause,
importing a presentation file, and adding a new `core -> domain` import (which must stay green).

**Article 2.4 needed two documented decode boundaries.** `keystore_session_store.dart` type-guards
what it itself wrote — it is its own data layer, with no repository beneath it — and
`upload_policy.dart` type-guards the server's `accepts` block, inspecting and discarding the map
rather than carrying it up. Both are named with reasons rather than allowed by a pattern.

### The release-hardening gate was broken, and its red was accidentally protective (2026-08-29)

`tool/check_release_hardening.sh` had reported **"the artifact has no readable signature"** for
eleven days. The artifact was fine. **The gate was not.**

`apksigner` is a shell wrapper around a JAR and needs a JRE. This Mac has no working Java on
`PATH`, so it printed *"Unable to locate a Java Runtime"*, `2>/dev/null` swallowed that, `CERT` came
back empty, and the script reported a finding about the APK. That is the exact failure the file
warns about thirty lines earlier — cannot-read reported as a fact about the artifact.

**The part worth stopping on.** The artifact is signed
`CN=THROWAWAY DO NOT USE, O=Verification Only, C=PH`. The gate only recognised `CN=Android Debug`
as an unpublishable signer, so **fixing the Java fault alone would have turned this gate GREEN on
an artifact whose own certificate says it must not be used.** The red was noise, and it was also
the only thing standing in front of that. A broken check and a passing check can hide the same
defect.

**Three fixes:**

* Resolve a JRE — Android Studio ships a JBR at a known path — and **distinguish "could not read"
  from "no signature"**, printing what `apksigner` actually said instead of swallowing it.
* Reject self-declared non-production certificates (`do not use`, `throwaway`, `verification only`,
  `test key`), not just the Android debug key.
* Check signer **identity**, not merely "not obviously bad": `TAYTAY_RELEASE_CERT_SHA256` is
  compared when set, and when unset the script prints **NOT PROVEN** with the fingerprint it saw,
  rather than an `OK` that would overstate what was checked.

**`command -v java` is not the test.** macOS ships a `/usr/bin/java` **stub** that exists, is
executable, and only prints an error — so the first version of this fix passed its own existence
check and fixed nothing. The script now runs `java -version`. Existence is not function; that is
the same lesson as *trace the operation, not the file*.

Red-proofed: debug key (against a real `app-debug.apk`), wrong fingerprint, matching fingerprint
staying quiet, and the throwaway certificate. **The no-Java branch is NOT red-proven** — Android
Studio is installed, so the fallback always succeeds and that branch is unreachable here. It is
reasoned, not demonstrated, and the script says so.

**Then two corrections to that same fix, within the hour.**

**1. My own NOT PROVEN message handed over the wrong value to copy.** It printed the observed
fingerprint and said "set it to this once that is known to be the real release certificate" — on
the only artifact here, that invites pinning `CN=THROWAWAY DO NOT USE` as the production key.
`docs/integration/release-engineering.md` is explicit that the production key is **the LGU's to
hold** and "a keystore generated here would be a credential in the wrong hands from the moment it
existed". There is no `android/key.properties` and no keystore on this machine, so the fingerprint
cannot come from here at all. The message now says that instead of offering a value. A gate that
hands you the wrong thing to copy is worse than one that stays quiet.

**2. The gate was reporting on a stale artifact as though it described the code.** That, more than
the Java fault, is why it sat ignored: every artifact in `build/` dates from 18 August. Three of the
four release APKs are signed with the **Android debug key**, which reads as F03 unfixed — they were
built at 15:47 and the F03 fix landed in `3de3f80` at 16:12 the same day. **They are stale, not
evidence, and F03 is not reopened.** The gate now compares the artifact against
`android/app/build.gradle.kts` and exits 3 (NOT PROVEN) rather than pass or fail, because a finding
about a nine-day-old build output is not a finding about this repository.

The final line is no longer a bare `OK` when the signer was not verified: it says `OK (PARTIAL)`
and points at the note. Saying only the half that passed is how a gate comes to mean less than its
reader thinks.

**Current state: exit 3, NOT PROVEN — stale artifact.** Rebuild with
`flutter build apk --release --dart-define=TAYTAY_ENV=prod` to get a real answer. Red-proofed by
touching copies: a fresh throwaway-signed artifact fails on the certificate, a fresh debug-signed
one fails on the key, and neither is called stale.

### The gate sweep: two false-PASS faults, and two regressions I nearly shipped fixing them (2026-08-29)

After `check_release_hardening` turned out to be confidently wrong for eleven days, the other five
scripts in `tool/` were swept for the same idiom — a tool error swallowed by `2>/dev/null || true`
and reported as a finding, or as nothing at all.

**The three cross-repo guards were already sound.** Each has a "parsed to nothing" floor. Nothing
to do, and worth recording as a measurement rather than an assumption.

**Two genuine false-PASS faults, which are worse than the false-FAIL that started this.** A false
FAIL gets investigated; a false OK gets believed.

* `check_release_hardening.sh` read the manifest with `aapt2 … 2>/dev/null || true`. If aapt2 ever
  failed, `DUMP` and `MANIFEST` came back empty, the cleartext greps matched nothing and passed, and
  the permission loop iterated an empty list and passed — **a silent OK on an artifact nobody
  managed to open.** aapt2 is native and works here, so it never fired; *never fired* and *cannot
  fire* are different claims. Now floored on a real badging dump.
* `check_fixture_drift.sh` computed both sides as `jq … || echo '{}'`. An unparseable fixture gave
  `{}`, an unparseable reply gave `{}`, and `{}` equals `{}` — so it printed
  **"OK: N fixtures still match staging" having compared nothing to nothing.** No sentinels now: a
  side that cannot be read is an error.

**Two regressions I nearly shipped while hardening.** Both came from inferring a defect from a
pattern without checking how the thing is used, which is the mistake this whole week has been about.

* I added `curl -f` so HTTP errors would fail. **Three fixtures are deliberate error envelopes** —
  `me` and `newsfeed` at 401, `no-such-endpoint` at 404 — because the shape of `error.code` and
  `request_id` is part of the contract, and `golden_fixture_test.dart:226` depends on it. `-f` would
  have broken drift-checking for three of ten fixtures *while looking stricter*. Replaced with a
  status comparison: transport failure is fatal, and a **status change is drift** — `me` answering
  200 where 401 was recorded is a contract change that body-shape comparison alone would miss.
* I made `record_fixtures.sh` reject non-2xx replies. Same three fixtures; the script's own line
  reads `capture "me" yes  # 401 when the token is absent or expired`. **Reverted in full.**

**One fault found by red-proofing rather than by reading.** `endpoint="$(jq -r '.endpoint' "$f")"`
was unguarded, so `set -e` aborted with **exit 1 — which in that script means DRIFT FOUND** — and
printed only jq's parse error. A malformed fixture reported itself as a contract change. It was in
the line next to the one being proofed, which is the argument for red-proofing.

### Documentation audit — what nothing was checking (2026-08-29)

Four guards and one constitution clause turned out this week to claim more than was true. The
documentation had never had the equivalent sweep, so it got one.

**Mechanically checkable references are sound.** Every `*_test.dart` and `tool/*.sh` named across
`docs/` was resolved: **88 of 89 exist**, and the one that does not — `test/core/startup_test.dart`
— is cited precisely *because* it does not exist, as the record of a red-proof that proved nothing.
Correct usage.

**My first scan reported 51 broken paths and was wrong.** It assumed every backticked path was a
path in this repository. All six backend documents cited (`docs/api/conventions.md`,
`docs/contracts/*`, ADR 0005) **exist in `taytay-backend` at the pinned tag**, and
`esperanza-mobile-feature-audit.md` / `servana-client-design-audit.md` are deliberate comparative
audits citing *those* products' source trees. Checked before reporting, which is the only reason
this paragraph is not a list of imaginary defects.

**Two numeric claims looked wrong and were not.** `backend-baseline.md` says *15 module
directories* while the guard says *17 modules* — different quantities, both correct: two planned
modules have no directory. `client-readiness.md` states `1,464 passing` under an explicit `HEAD
efa74d1` row, which makes it a stamped snapshot rather than a stale claim.

**One was genuinely wrong, and it contradicted the same file.** The C-09 paragraph said the manifest
declared **49 routes** and that **two** were ahead of the pin. It declares **52**, and C-09 has been
**four** since 2026-08-27 — which a later section of the same document already said. **A ledger
disagreeing with itself about a live P1 is worse than one that never gave the number**, because the
earlier paragraph is the one a reader meets first.

Fixed by removing the figures from the prose and stating them once, with
`test/integration/backend_routes_test.dart` asserting the ledger contains the counts **derived from
the manifest**. A number transcribed into prose has no relationship to the number it was copied
from; a number a test derives does. Red-proofed by adding a route and watching the ledger assertion
go red.

**Followed up on 2026-08-30, and half of that paragraph was wrong.** `launch-dossier.md` is
**properly stamped** — *"Recorded 18 August 2026 … every figure below was re-measured at decision
time"* — so its `1,346` is a dated measurement, not drift. Calling it stale was a misreading of a
document that had done the right thing.

`qa-and-evidence.md` was the real problem, and worse than "stale": **it disagreed with itself.**
The title said *1,381 passing tests*, a section below said *1,346*, and the live figure was
**1,511** — three numbers, one document, none of them checked, and no stamp anywhere. The 1,346 sat
inside the paragraph arguing that *the count is not the evidence*, having drifted by 165 while
making that argument.

Fixed by removing the count from the title — a title reads as a current claim however old the file
is — and from that paragraph, which only ever needed the *direction* of change (1,296 → 1,276) to
make its point. The historical `1,204` stays: it is a fact about the original build that reported
readiness while a test was failing, and it must not move. The live figure is stated in exactly one
place, `gate-certification.md`, against a named SHA.

### The last hole in the copy guards, closed with real types (2026-08-30)

`raw_enum_render_test.dart` stated its own limit: it sees a copy field read from a variable whose
type is **written down**, and cannot see `final stage = _status?.stage;` then `stage.label`.
`tool/check_typed_renders.dart` resolves real types with `package:analyzer`, and **found two live
defects on its first run**:

* **`requirements_screen.dart:452`** rendered the raw English `rejection.residentMessage` when the
  refused file's size was unknown, and the localiser otherwise — **the same banner in Filipino or
  English depending on whether a size had been captured.** Fixed by making `actualBytes` nullable,
  which removes the case the localiser could not answer and so removes the caller's reason to go
  around it.
* **`intent_resumer.dart:78`** said `'You can now ${intent.kind.description}.'` — an English
  sentence with an English enum fragment interpolated, the **exact shape fixed in the gate sheets
  days earlier**, in a third place nobody had found. `intent.kind` is a property access whose type
  is never written down.

**Then it found that my own guard had gone stale within hours.** The typed guard keeps its own copy
of the localised-enum list, so the two are compared by a test — which failed immediately:
`raw_enum_render_test.dart` was watching **nine of fifteen** enums. The six localised earlier the
same day were added to `localised` in the classification guard and never here, so the render guard
reported clean while watching 60% of what its name implied. **A guard that silently narrows is
worse than one never written, because its green is believed.**

**And the typed guard itself shipped a false PASS, caught only by checking an exit code.**
`Future<int> main()` does **not** set Dart's exit code. The first version printed `FAIL`, named the
offending line, and exited **0** — `certify.sh` would have recorded a pass. The output looked
right; only the red-proof's `echo $?` disagreed. A false OK in the guard written to catch false OKs.

It is a `dart run` from `tool/certify.sh`, not a test: inside `flutter test` the analyzer cannot
locate the Dart SDK. That trade is stated in the file rather than left to be discovered — it does
not run on a bare `flutter test`.

### Auditing every hand-maintained list in the suite (2026-08-30)

`raw_enum_render_test.dart` was found watching **nine of fifteen** enums while reporting clean. That
is not a bug in one file; it is a property of any list a human maintains, so every list in the suite
was checked for the same shape. The dangerous kind is an **exemption list** — entries that permit
something the rule forbids — because an entry outliving its reason silently widens what is allowed.

| List | Kind | Before |
|---|---|---|
| `identicalOnPurpose` | exemption | shrink-checked |
| `knownUntranslated` | exemption | shrink-checked |
| `knownLiteralErrors` | exemption | union-checked |
| `routesAheadOfBaseline` | exemption | asserted exactly |
| `decodeBoundaries` | exemption | **nothing** |
| `copyFields` ×3 | detection | **nothing** |

**Two gaps, both now closed and red-proofed.**

`decodeBoundaries` in `architecture_test.dart` exempts files from Article 2.4. Nothing checked that
an exempted file still *needs* the exemption, so an entry would outlive the wire type it was granted
for and permanently widen the rule. It now fails when a listed file is gone or no longer names a
`Map<String, dynamic>`.

`copyFields` exists in **three** places — this suite twice and `tool/check_typed_renders.dart` once,
none able to import the others because one runs under `dart run`. They were identical, and nothing
kept them that way: precisely the state `localisedEnums` was in the morning it turned out to be
watching 60% of its own name. They are compared now.

**Not closed, and named:** `recencyLabels` in `date_dependence_test.dart` is a *detection* list — a
recency word nobody thought of ("Last week", "Just now") is simply not detected. That cannot be
solved by cross-checking two lists, because there is no second list to check against. It is a floor,
like the typed guard's, and saying so is better than pretending the enumeration is complete.

### The release-hardening gate can never return a verdict here, and that is correct (2026-08-30)

`flutter build apk --release --dart-define=TAYTAY_ENV=prod` was run to turn the hardening gate's
**SKIP** into an answer. It produced the opposite result, and a better one.

**The build fails, by design:** `SigningConfig "release" is missing required property "storeFile"`.
That is **F03 proven closed by a build** rather than asserted by a document — the dossier recorded it
on 18 August and nothing had re-run it since. Twelve days on, the release build still refuses to
sign itself instead of quietly using the debug key.

**So there is no artifact, and there cannot be one on this machine.** The production keystore is the
LGU's to hold and must never be generated here. It follows that
`tool/check_release_hardening.sh` **cannot reach a verdict in this repository at all** — not today,
not after any amount of work by an agent. Its honest states here are:

* **exit 3, STALE** — what it says now, judging an 18 August artifact
* **exit 3, SKIP** — what it says in a clean tree, which is what `certify.sh` sees

Both are already correct. **This retires the item rather than leaving "rebuild the APK" on a
to-do list where it reads as achievable work.** The gate becomes useful the day somebody with the
keystore builds a signed artifact; until then its skip is the finding.

**Also measured, since a push was involved:** this repository has **no `.github` and no Netlify
configuration**. A push here triggers nothing. That answers the open question of whether
`certify.sh` could be wired into CI: there is no CI to wire it into, and creating one is not a
front-end decision.

### Still not fixed

* **The repo was not fully formatted at `ce8f54d`.** `dart format lib/ test/` changed 8 files
  unrelated to this work; they were reverted to keep those commits focused, and remain unformatted.

## Still open

* **6 enums untranslated** (down from 8), two more gated behind TAB 03 and therefore not urgent.
* **`ServiceCategoryIcon` / `FeatureIcon` is built and never mounted** — a defect in its own right,
  not just a localisation question.
* **~20 hardcoded English literals on the access-gate screens** — `CapabilityService.explain`,
  `requirementLabel`, and the sheet's own titles and buttons. These sit on the very screens just
  fixed, and no enum-based guard can see them.
* **The other 20 hardcoded validation sentences** — not audited for reachability.
* **The guard cannot see hardcoded sentences at all.** Extending it is the honest next step.

