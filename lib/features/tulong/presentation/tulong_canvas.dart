import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../core/config/app_environment.dart';
import '../../../core/design/brand_gradients.dart';
import '../../../core/design/design_tokens.dart';
import '../../../core/design/taytay_glyphs.dart';
import '../../../core/design/taytay_icons.dart';
import '../../../core/design/typography.dart';
import '../../../core/l10n/directory_copy.dart';
import '../../../core/result/result.dart';
import '../../../core/time/manila_time.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/blue_header.dart';
import '../../../shared/widgets/detail_page.dart';
import '../../../shared/widgets/error_state.dart';
import '../../../shared/widgets/failure_view.dart';
import '../../../shared/widgets/header_search_field.dart';
import '../../../shared/widgets/icon_tile.dart';
import '../../../shared/widgets/loading_skeleton.dart';
import '../../../shared/widgets/media_bytes_image.dart';
import '../../../shared/widgets/pill_button_row.dart';
import '../../../shared/widgets/settings_list.dart';
import '../../../shared/widgets/soft_note.dart';
import '../../../shared/widgets/surface_cards.dart';
import '../../../shared/widgets/taytay_buttons.dart';
import '../../../shared/widgets/taytay_icon.dart';
import '../../../shared/widgets/taytay_rows.dart';
import '../../../shared/widgets/taytay_states.dart';
import '../domain/social_service.dart';

/// Which Tulong frame the canvas is painting.
enum TulongFrame { list, detail, offline, loading }

/// The Tulong tab, a service page, the featured page, and offline.
///
/// The tab is the glass main-tab pattern (`Home.dc.html` / `Balita.dc.html`):
/// the blue header with the search field, the list in a glass card. A service
/// page is the `Office.dc.html` detail pattern: the hero photo when the API
/// has one (otherwise the blue header), then the white sheet with pill
/// actions. The shell paints the tab bar and the offline banner.
///
/// A service uses the featured layout when it has a featured headline and at
/// least one claim step. The `featured` boolean alone does not.
class TulongCanvas extends StatelessWidget {
  const TulongCanvas({
    required this.frame,
    this.services = const <SocialService>[],
    this.service,
    this.saved = const <SocialService>[],
    this.offlineSubtitle,
    this.emptyMessage,
    this.staleSince,
    this.partialCatalogueCount,
    this.onOpen,
    this.onBell,
    this.onBack,
    this.onRetry,
    this.retrying = false,
    this.failure,
    this.environment = AppEnvironment.prod,
    this.onCall,
    this.onDirections,
    this.onMessage,
    this.onShare,
    this.onOffice,
    this.onApply,
    this.accountLinked,
    this.onSearch,
    this.searchController,
    this.loadHero,
    super.key,
  });

  final TulongFrame frame;
  final List<SocialService> services;
  final SocialService? service;
  final List<SocialService> saved;

  /// The offline header's second line. A live failure passes the list
  /// subtitle instead of inventing an office. Null says "Social services ·
  /// MSWDO" in the resident's language.
  final String? offlineSubtitle;

  /// The empty state's title when a search matches nothing.
  final String? emptyMessage;

  /// Set when a refresh failed and the list on screen is the one read at
  /// this time. The list stays, under a note that says so, with Try again
  /// ([onRetry]) (D-205). Null while the list is current.
  final DateTime? staleSince;

  /// Set when the catalogue is longer than the app reads: how many
  /// programmes were read. The list and the search cover only those, and a
  /// note says so (D-205). Null when the whole catalogue was read.
  final int? partialCatalogueCount;

  final ValueChanged<SocialService>? onOpen;
  final VoidCallback? onBell;
  final VoidCallback? onBack;
  final VoidCallback? onRetry;

  /// A Try again under [staleSince] is on its way: the button is off and
  /// says so, and cannot send a second read (D-221).
  final bool retrying;

  /// Why [TulongFrame.offline] could not read the list. Only no connection
  /// is said as offline; any other failure is a [FailureView] in its own
  /// words (D-221). Null draws the offline state, as the design frames do.
  final AppFailure? failure;

  /// Decides whether a failure's diagnostics show. Production by default, so
  /// a caller that forgets it never shows them.
  final AppEnvironment environment;
  final VoidCallback? onCall;
  final VoidCallback? onDirections;
  final VoidCallback? onMessage;
  final VoidCallback? onShare;
  final VoidCallback? onOffice;

  /// Opens the Apply wizard (D-226). Drawn only on a page whose `can_apply`
  /// is true; null draws nothing either way.
  final VoidCallback? onApply;

  /// `linked_to_office_record` from `GET /me`: the Apply card says whether the
  /// MSWDO has linked the account. Null says nothing (D-226).
  final bool? accountLinked;
  final ValueChanged<String>? onSearch;
  final TextEditingController? searchController;

  /// `GET /services/{slug}/hero` when the service has a hero URL.
  /// Null on a dev mock. The list does not paint it.
  final MediaBytesLoader? loadHero;

  // The English words below are kept for tests and as the no-context
  // fallback. The page draws the same sentences from [AppStrings]
  // (`tulong…`).

  /// The tab's second line.
  static const String listSubtitle = 'Social services & programmes';

  /// The note under a list where no page takes applications in the app.
  static const String noteInformationOnly =
      'Information on municipal programmes. These are information pages; '
      'they do not take Tulong requests.';

  /// The note under a list where at least one page takes applications in the
  /// app (`can_apply`, D-226).
  static const String noteSomeApply =
      'Information on municipal programmes. Some pages also take Tulong '
      'requests in the app: open a page to see whether it does.';

  /// The note over a list a refresh could not replace (D-205).
  static const String staleHeading = "Couldn't refresh the list";

  /// Says when the list on screen was read, in Manila time like every LGU
  /// timestamp in this app.
  static String staleMessage(DateTime readAt) =>
      'Showing the list from ${ManilaTime.formatDateTime(readAt)}. '
      'It may have changed.';

  /// Said when the catalogue is longer than the app reads (D-205). [shown] is
  /// how many programmes were read, before any search.
  static String incompleteMessage(int shown) =>
      'Taytay LGU lists more programmes than this app loads. This list and '
      'the search cover the first $shown only.';

  static const Key staleNoteKey = Key('tulong-stale-note');
  static const Key staleRetryKey = Key('tulong-stale-retry');
  static const Key incompleteNoteKey = Key('tulong-incomplete-note');

  @override
  Widget build(BuildContext context) {
    final SocialService? current = service;
    return Material(
      type: MaterialType.transparency,
      child: frame == TulongFrame.detail && current != null
          ? _DetailPage(
              service: current,
              loadHero: loadHero,
              onBack: onBack,
              onCall: onCall,
              onDirections: onDirections,
              onMessage: onMessage,
              onOffice: onOffice,
              onShare: onShare,
              onApply: onApply,
              accountLinked: accountLinked,
            )
          : _ListPage(canvas: this),
    );
  }
}

/// The glass tab: blue header with the seal, the bell and the search field,
/// then the frame's body pulled up over the header.
class _ListPage extends StatelessWidget {
  const _ListPage({required this.canvas});

  final TulongCanvas canvas;

  @override
  Widget build(BuildContext context) {
    final TulongCanvas c = canvas;
    final bool offline = c.frame == TulongFrame.offline;
    final AppStrings strings = AppStrings.of(context);
    return GlassBackground(
      child: ListView(
        // No per-item repaint / semantics wrappers: they hit-test only their
        // own box, so the strip GlassOverlap raises over the header would not
        // take a tap.
        addRepaintBoundaries: false,
        addSemanticIndexes: false,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(bottom: Spacing.xl),
        children: <Widget>[
          BlueHeader(
            overlap: true,
            leading: const HeaderSeal(),
            title: strings.navTulong,
            subtitle: offline
                ? c.offlineSubtitle ?? strings.tulongSubtitleMswdo
                : strings.tulongSubtitle,
            actions: <Widget>[
              HeaderIconButton(
                key: const Key('tulong-bell'),
                icon: TaytayIcons.bell,
                semanticLabel: strings.dirNotifications,
                onPressed: c.onBell,
              ),
            ],
            bottom: offline
                ? null
                : HeaderSearchField(
                    hint: strings.tulongSearchHint,
                    fieldKey: const Key('tulong-search'),
                    controller: c.searchController,
                    onChanged: c.onSearch,
                  ),
          ),
          GlassOverlap(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: Spacing.lg),
              child: _body(strings, c),
            ),
          ),
        ],
      ),
    );
  }

  Widget _body(AppStrings strings, TulongCanvas c) {
    return switch (c.frame) {
      TulongFrame.loading => LoadingSkeleton(
        count: 6,
        semanticLabel: strings.tulongLoading,
      ),
      TulongFrame.offline => _OfflineBody(
        saved: c.saved,
        onRetry: c.onRetry,
        onOpen: c.onOpen,
        failure: c.failure,
        environment: c.environment,
      ),
      _ => _ListBody(
        services: c.services,
        emptyMessage: c.emptyMessage,
        staleSince: c.staleSince,
        partialCount: c.partialCatalogueCount,
        onRetry: c.onRetry,
        retrying: c.retrying,
        onOpen: c.onOpen,
      ),
    };
  }
}

class _ListBody extends StatelessWidget {
  const _ListBody({
    required this.services,
    this.emptyMessage,
    this.staleSince,
    this.partialCount,
    this.onRetry,
    this.retrying = false,
    this.onOpen,
  });

  final List<SocialService> services;
  final String? emptyMessage;
  final DateTime? staleSince;
  final int? partialCount;
  final VoidCallback? onRetry;
  final bool retrying;
  final ValueChanged<SocialService>? onOpen;

  @override
  Widget build(BuildContext context) {
    final String? noMatch = emptyMessage;
    final ValueChanged<SocialService>? open = onOpen;
    final DateTime? stale = staleSince;
    final VoidCallback? retry = onRetry;
    final int? partial = partialCount;
    final AppStrings strings = AppStrings.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (stale != null) ...<Widget>[
          SoftNote(
            key: TulongCanvas.staleNoteKey,
            tone: NoteTone.warning,
            heading: strings.tulongStaleHeading,
            message: strings.tulongStaleMessage(
              ManilaTime.formatDateTime(
                stale,
                languageCode: Localizations.localeOf(context).languageCode,
              ),
            ),
            action: retry == null
                ? null
                : PillButtonRow(
                    wrap: true,
                    padding: EdgeInsets.zero,
                    actions: <PillAction>[
                      PillAction(
                        label: retrying
                            ? strings.tulongTryingAgain
                            : strings.actionTryAgain,
                        onPressed: retrying ? null : retry,
                        buttonKey: TulongCanvas.staleRetryKey,
                      ),
                    ],
                  ),
          ),
          const SizedBox(height: Spacing.section),
        ],
        if (partial != null) ...<Widget>[
          SoftNote(
            key: TulongCanvas.incompleteNoteKey,
            message: strings.tulongIncomplete(partial),
            live: false,
          ),
          const SizedBox(height: Spacing.section),
        ],
        if (services.isNotEmpty)
          SettingsList(
            glass: true,
            children: <Widget>[
              for (final SocialService service in services)
                _ServiceRow(
                  service: service,
                  onTap: open == null ? null : () => open(service),
                ),
            ],
          )
        else if (noMatch != null)
          EmptyState(
            title: noMatch,
            message: strings.tulongNoMatchBody,
            boxed: true,
          )
        else
          EmptyState(
            title: strings.tulongEmptyTitle,
            message: strings.tulongEmptyBody,
            boxed: true,
          ),
        _Note(
          takesApplications: services.any(
            (SocialService service) => service.takesApplications,
          ),
        ),
      ],
    );
  }
}

/// What the list is, said under it. A page whose `can_apply` is true takes
/// applications in the app (D-226), so the note says "not applications" only
/// while no listed page does (D-228).
class _Note extends StatelessWidget {
  const _Note({required this.takesApplications});

  final bool takesApplications;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(Spacing.xs, Spacing.md, Spacing.xs, 0),
      child: Text(
        takesApplications
            ? AppStrings.of(context).tulongNoteSomeApply
            : AppStrings.of(context).tulongNoteInformationOnly,
        style: AppTypography.listDetail.copyWith(color: BrandColors.muted),
      ),
    );
  }
}

class _ServiceRow extends StatelessWidget {
  const _ServiceRow({required this.service, this.onTap, this.saved = false});

  final SocialService service;
  final VoidCallback? onTap;

  /// A saved row reads the saved line and may carry the sample tag.
  final bool saved;

  @override
  Widget build(BuildContext context) {
    final bool sample = saved && (service.presentation?.heroSample ?? false);
    return SettingsRow(
      key: Key('tulong-open-${service.slug}'),
      title: saved ? service.name : service.listTitle,
      detail: saved ? service.savedLine : service.summary,
      leading: _ServiceTile(service: service),
      trailing: sample ? const SampleTag() : null,
      titleMaxLines: 2,
      detailMaxLines: 2,
      onTap: onTap,
    );
  }
}

/// The service's gradient tile (CSS `.gt`). The icon is the service's own
/// Lucide glyph (the API's icon key); the tone follows its tile colour.
class _ServiceTile extends StatelessWidget {
  const _ServiceTile({
    required this.service,
    this.tileSize = IconTileSize.medium,
  });

  final SocialService service;
  final IconTileSize tileSize;

  @override
  Widget build(BuildContext context) {
    final BrandGradient gradient = BrandGradients.tile(
      _toneOf(service.tileColor),
    );
    return ExcludeSemantics(
      child: Container(
        key: Key('tulong-tile-${service.slug}'),
        width: tileSize.dimension,
        height: tileSize.dimension,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          gradient: gradient.toLinearGradient(),
          borderRadius: BorderRadius.circular(tileSize.radius),
        ),
        child: TaytayIcon(
          icon: _glyph(service.iconKey),
          semanticLabel: '',
          excludeSemantics: true,
          size: tileSize.glyphSize,
          color: gradient.onColor,
        ),
      ),
    );
  }
}

/// The list could not be read: the offline state with Try again, then the
/// pages this phone kept.
class _OfflineBody extends StatelessWidget {
  const _OfflineBody({
    required this.saved,
    required this.environment,
    this.onRetry,
    this.onOpen,
    this.failure,
  });

  final List<SocialService> saved;
  final VoidCallback? onRetry;
  final ValueChanged<SocialService>? onOpen;
  final AppFailure? failure;
  final AppEnvironment environment;

  @override
  Widget build(BuildContext context) {
    final ValueChanged<SocialService>? open = onOpen;
    final AppFailure? failure = this.failure;
    final AppStrings strings = AppStrings.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (failure != null && !FailureView.isOffline(failure))
          FailureView(
            failure: failure,
            environment: environment,
            onRetry: onRetry,
            boxed: true,
          )
        else
          ErrorState(
            title: strings.tulongOfflineTitle,
            message: saved.isEmpty
                ? strings.tulongOfflineBody
                : strings.tulongOfflineBodySaved,
            onRetry: onRetry,
            offline: true,
            boxed: true,
          ),
        if (saved.isNotEmpty) ...<Widget>[
          const SizedBox(height: Spacing.formGap),
          SettingsSectionTitle(strings.tulongSavedPages),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              Spacing.xxs,
              0,
              Spacing.xxs,
              Spacing.sm,
            ),
            child: Text(
              strings.dirOfflineShowingSaved,
              style: AppTypography.listDetail.copyWith(
                color: BrandColors.muted,
              ),
            ),
          ),
          SettingsList(
            glass: true,
            children: <Widget>[
              for (final SocialService service in saved)
                _ServiceRow(
                  service: service,
                  saved: true,
                  onTap: open == null ? null : () => open(service),
                ),
            ],
          ),
        ],
      ],
    );
  }
}

/// A service page. The hero photo arrives through the API; until it does
/// (or when there is none) the page has the blue header instead.
class _DetailPage extends StatelessWidget {
  const _DetailPage({
    required this.service,
    this.loadHero,
    this.onBack,
    this.onCall,
    this.onDirections,
    this.onMessage,
    this.onOffice,
    this.onShare,
    this.onApply,
    this.accountLinked,
  });

  final SocialService service;
  final MediaBytesLoader? loadHero;
  final VoidCallback? onBack;
  final VoidCallback? onCall;
  final VoidCallback? onDirections;
  final VoidCallback? onMessage;
  final VoidCallback? onOffice;
  final VoidCallback? onShare;
  final VoidCallback? onApply;
  final bool? accountLinked;

  @override
  Widget build(BuildContext context) {
    final String? url = service.heroUrl;
    final MediaBytesLoader? load = loadHero;
    final AppStrings strings = AppStrings.of(context);
    if (url == null || url.isEmpty || load == null) {
      return _page(strings, null);
    }
    return MediaBytesHost(
      id: service.slug,
      load: load,
      builder: (Uint8List? bytes) => _page(strings, bytes),
    );
  }

  Widget _page(AppStrings strings, Uint8List? bytes) {
    final Widget sheet = DetailSheet(
      children: service.showsFeaturedLayout
          ? _featured(
              strings,
              service,
              onShare,
              onApply: onApply,
              accountLinked: accountLinked,
            )
          : _standard(
              strings,
              service,
              onCall: onCall,
              onDirections: onDirections,
              onMessage: onMessage,
              onOffice: onOffice,
              onApply: onApply,
              accountLinked: accountLinked,
            ),
    );
    return ColoredBox(
      color: BrandColors.white,
      child: ListView(
        addRepaintBoundaries: false,
        addSemanticIndexes: false,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(bottom: Spacing.xl),
        children: <Widget>[
          if (bytes != null && bytes.isNotEmpty) ...<Widget>[
            DetailHero(
              onBack: onBack,
              photo: DecodedMemoryImage(
                bytes: bytes,
                height: DetailHero.photoHeight,
                semanticLabel: service.name,
                placeholder: const SizedBox.expand(),
              ),
            ),
            GlassOverlap(amount: Radii.sheetLarge, child: sheet),
          ] else ...<Widget>[
            BlueHeader(
              title: service.headerTitle,
              subtitle: service.headerSubtitle,
              showBack: true,
              onBack: onBack,
            ),
            sheet,
          ],
        ],
      ),
    );
  }
}

/// The service page: tile and name, Call / Directions / Message, what the
/// programme is, who can avail, the requirements (information only), the
/// office's facts and the legal source.
List<Widget> _standard(
  AppStrings strings,
  SocialService service, {
  VoidCallback? onCall,
  VoidCallback? onDirections,
  VoidCallback? onMessage,
  VoidCallback? onOffice,
  VoidCallback? onApply,
  bool? accountLinked,
}) {
  final String? eligibility = service.eligibility;
  final String? source = service.legalBasis;
  final List<_Fact> facts = _factsOf(strings, service);
  return <Widget>[
    _SheetTitle(service: service, title: service.name),
    const SizedBox(height: Spacing.formGap),
    PillButtonRow(
      padding: EdgeInsets.zero,
      wrap: true,
      actions: <PillAction>[
        PillAction(
          buttonKey: const Key('tulong-call'),
          label: strings.dirActionCall,
          glyph: TaytayGlyph.phone,
          primary: true,
          onPressed: onCall,
        ),
        PillAction(
          buttonKey: const Key('tulong-directions'),
          label: strings.dirActionDirections,
          glyph: TaytayGlyph.pin,
          onPressed: onDirections,
        ),
        PillAction(
          buttonKey: const Key('tulong-message'),
          label: strings.dirActionMessage,
          glyph: TaytayGlyph.chat,
          onPressed: onMessage,
        ),
      ],
    ),
    if (service.takesApplications && onApply != null) ...<Widget>[
      const SizedBox(height: Spacing.formGap),
      _ApplyCard(onApply: onApply, linked: accountLinked),
    ],
    if (service.details.isNotEmpty) ...<Widget>[
      const SizedBox(height: Spacing.formGap),
      _BodyText(service.details),
    ],
    if (eligibility != null && eligibility.isNotEmpty) ...<Widget>[
      const SizedBox(height: Spacing.formGap),
      _SectionTitle(strings.tulongWhoCanAvail),
      const SizedBox(height: Spacing.xs + Spacing.xxs),
      _BodyText(eligibility),
    ],
    if (service.requirements.isNotEmpty) ...<Widget>[
      const SizedBox(height: Spacing.formGap),
      Semantics(
        header: true,
        child: Text.rich(
          TextSpan(
            text: '${strings.tulongRequirements} ',
            style: AppTypography.sectionTitle.copyWith(color: BrandColors.ink),
            children: <InlineSpan>[
              TextSpan(
                text: strings.tulongInformationOnly,
                style: AppTypography.listDetail.copyWith(
                  fontWeight: AppTypography.medium,
                  color: BrandColors.muted,
                ),
              ),
            ],
          ),
        ),
      ),
      for (final ServiceRequirement item in service.requirements)
        _RequirementLine(requirement: item),
    ],
    if (facts.isNotEmpty) ...<Widget>[
      const SizedBox(height: Spacing.formGap),
      const Divider(height: 1, thickness: 1, color: BrandColors.divider),
      for (final _Fact fact in facts)
        DetailFactRow(
          icon: fact.icon,
          label: fact.label,
          value: fact.value,
          onTap: fact.office ? onOffice : null,
          tapKey: fact.office ? const Key('tulong-office') : null,
        ),
    ],
    if (source != null && source.isNotEmpty) ...<Widget>[
      const SizedBox(height: Spacing.section),
      Text(
        source,
        style: AppTypography.small.copyWith(color: BrandColors.muted),
      ),
    ],
  ];
}

/// The featured page: the headline, what it is, how to claim, when and
/// whom to ask, and Share.
List<Widget> _featured(
  AppStrings strings,
  SocialService service,
  VoidCallback? onShare, {
  VoidCallback? onApply,
  bool? accountLinked,
}) {
  final TulongPresentation? presentation = service.presentation;
  final String headline = service.featuredHeadline ?? service.name;
  final List<String> steps = service.claimSteps;
  final String? schedule = service.schedule;
  final String? questions = presentation?.questionsValue;
  return <Widget>[
    _SheetTitle(service: service, title: headline),
    if (service.details.isNotEmpty) ...<Widget>[
      const SizedBox(height: Spacing.formGap),
      _BodyText(service.details),
    ],
    if (steps.isNotEmpty) ...<Widget>[
      const SizedBox(height: Spacing.formGap),
      _SectionTitle(strings.tulongHowToClaim),
      for (var i = 0; i < steps.length; i++)
        _StepLine(number: i + 1, text: steps[i]),
    ],
    if (service.takesApplications && onApply != null) ...<Widget>[
      const SizedBox(height: Spacing.formGap),
      _ApplyCard(onApply: onApply, linked: accountLinked),
    ],
    if (schedule != null || questions != null) ...<Widget>[
      const SizedBox(height: Spacing.formGap),
      const Divider(height: 1, thickness: 1, color: BrandColors.divider),
      if (schedule != null)
        DetailFactRow(
          icon: TaytayIcons.calendar,
          label: strings.tulongSchedule,
          value: schedule,
        ),
      if (questions != null)
        DetailFactRow(
          icon: TaytayIcons.phone,
          label: presentation?.questionsLabel ?? strings.tulongQuestions,
          value: questions,
        ),
    ],
    const SizedBox(height: Spacing.formGap),
    FilledButton.icon(
      key: const Key('tulong-share'),
      style: TaytayButtonStyles.soft(),
      onPressed: onShare,
      icon: const TaytayIcon(
        icon: TaytayIcons.share,
        semanticLabel: '',
        excludeSemantics: true,
        size: IconSizes.sm,
      ),
      label: Text(presentation?.shareLabel ?? strings.tulongShare),
    ),
  ];
}

/// "You can apply in the app" and the Apply button, on a page whose
/// programme takes applications (D-226). What the wizard asks for, and who
/// may send it, is said on its first step, not here — except whether the
/// MSWDO has linked her account, when `GET /me` said (D-226).
class _ApplyCard extends StatelessWidget {
  const _ApplyCard({required this.onApply, this.linked});

  final VoidCallback onApply;

  /// Null says nothing: a guest, an unverified resident, an older API.
  final bool? linked;

  @override
  Widget build(BuildContext context) {
    final AppStrings s = AppStrings.of(context);
    return SoftCard(
      key: const Key('tulong-apply-card'),
      filled: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            s.applyCardTitle,
            style: AppTypography.listTitle.copyWith(color: BrandColors.ink),
          ),
          const SizedBox(height: Spacing.xs),
          Text(
            s.applyCardBody,
            style: AppTypography.listDetail.copyWith(
              color: BrandColors.muted,
              height: 1.5,
            ),
          ),
          if (linked case final bool isLinked) ...<Widget>[
            const SizedBox(height: Spacing.xs),
            Text(
              isLinked ? s.accountLinkedNote : s.accountNotLinkedNote,
              key: Key(
                isLinked ? 'tulong-apply-linked' : 'tulong-apply-not-linked',
              ),
              style: AppTypography.listDetail.copyWith(
                color: BrandColors.ink,
                height: 1.5,
              ),
            ),
          ],
          const SizedBox(height: Spacing.md),
          PrimaryButton(
            key: const Key('tulong-apply'),
            label: s.applyCardButton,
            onPressed: onApply,
          ),
        ],
      ),
    );
  }
}

/// The sheet's first row: the large tile beside the badge and the title.
class _SheetTitle extends StatelessWidget {
  const _SheetTitle({required this.service, required this.title});

  final SocialService service;
  final String title;

  @override
  Widget build(BuildContext context) {
    final String? badge = service.heroBadge;
    final bool sample = service.presentation?.heroSample ?? false;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        _ServiceTile(service: service, tileSize: IconTileSize.large),
        const SizedBox(width: Spacing.section),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              if (badge != null || sample) ...<Widget>[
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: Spacing.xs + Spacing.xxs,
                  runSpacing: Spacing.xs,
                  children: <Widget>[
                    if (badge != null) _Badge(badge),
                    if (sample) const SampleTag(),
                  ],
                ),
                const SizedBox(height: Spacing.xs + Spacing.xxs),
              ],
              Semantics(
                header: true,
                child: Text(
                  title,
                  style: AppTypography.pageTitle.copyWith(
                    color: BrandColors.ink,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// The office or programme badge: a category label in a soft blue pill.
class _Badge extends StatelessWidget {
  const _Badge(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: BrandColors.blue50,
        borderRadius: BorderRadius.circular(Radii.pill),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: Spacing.sm + Spacing.xxs,
          vertical: Spacing.xxs + 1,
        ),
        child: Text(
          label.toUpperCase(),
          style: AppTypography.category.copyWith(color: BrandColors.blue),
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      header: true,
      child: Text(
        text,
        style: AppTypography.sectionTitle.copyWith(color: BrandColors.ink),
      ),
    );
  }
}

class _BodyText extends StatelessWidget {
  const _BodyText(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: AppTypography.bodyStyle.copyWith(
        color: BrandColors.text,
        height: 1.55,
      ),
    );
  }
}

/// One requirement: a dot, the text, and the sample tag on bundled lines.
class _RequirementLine extends StatelessWidget {
  const _RequirementLine({required this.requirement});

  final ServiceRequirement requirement;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: Spacing.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Padding(
            padding: EdgeInsets.only(top: Spacing.sm, right: Spacing.md),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: BrandColors.blue,
                shape: BoxShape.circle,
              ),
              child: SizedBox.square(dimension: Spacing.xs + Spacing.xxs),
            ),
          ),
          Expanded(
            child: Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: Spacing.xs + Spacing.xxs,
              runSpacing: Spacing.xs,
              children: <Widget>[
                _BodyText(requirement.text),
                if (requirement.sample) const SampleTag(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// One claim step: the number in a blue disc, then the step.
class _StepLine extends StatelessWidget {
  const _StepLine({required this.number, required this.text});

  final int number;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: Spacing.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            constraints: const BoxConstraints(
              minWidth: ComponentSizes.stepDisc,
              minHeight: ComponentSizes.stepDisc,
            ),
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: BrandColors.blue,
              shape: BoxShape.circle,
            ),
            child: Text(
              '$number',
              style: AppTypography.small.copyWith(
                fontWeight: AppTypography.black,
                color: BrandColors.white,
              ),
            ),
          ),
          const SizedBox(width: Spacing.md),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: Spacing.xxs),
              child: _BodyText(text),
            ),
          ),
        ],
      ),
    );
  }
}

class _Fact {
  const _Fact({
    required this.label,
    required this.value,
    required this.icon,
    this.office = false,
  });

  final String label;
  final String value;
  final IconData icon;
  final bool office;
}

List<_Fact> _factsOf(AppStrings strings, SocialService service) {
  final List<_Fact> rows = <_Fact>[];
  final String? office = service.officeName;
  if (office != null && office.isNotEmpty) {
    rows.add(
      _Fact(
        label: strings.tulongFactOffice,
        value: office,
        icon: TaytayIcons.handHeart,
        office: service.officeSlug != null,
      ),
    );
  }
  for (final ServiceLocation location in service.locations) {
    rows.add(
      _Fact(
        label: location.name,
        value: location.address,
        icon: TaytayIcons.mapPin,
      ),
    );
  }
  final bool hoursContact = service.contacts.any(
    (ServiceContact contact) =>
        (contact.label?.toLowerCase() ?? '').contains('hour'),
  );
  final String? hours = service.officeHours;
  if (!hoursContact && hours != null && hours.isNotEmpty) {
    rows.add(
      _Fact(
        label: strings.tulongFactHours,
        value: hours,
        icon: TaytayIcons.clock,
      ),
    );
  }
  for (final ServiceContact contact in service.contacts) {
    rows.add(
      _Fact(
        label: serviceContactLabel(strings, contact),
        value: contact.value,
        icon: _contactIcon(contact),
      ),
    );
  }
  return rows;
}

/// The tile tone for the API's tile colour. An unknown colour is blue.
TileTone _toneOf(int? tile) {
  return switch (tile) {
    0xFF0F7A4D => TileTone.green,
    0xFF7A5E0C => TileTone.gold,
    0xFFB3261E => TileTone.red,
    _ => TileTone.blue,
  };
}

IconData _glyph(String name) {
  return switch (name) {
    'accessibility' => TaytayIcons.accessibility,
    'users' => TaytayIcons.users,
    'baby' => TaytayIcons.baby,
    'handCoins' => TaytayIcons.handCoins,
    'graduationCap' => TaytayIcons.graduationCap,
    'heart' => TaytayIcons.heart,
    'heartPulse' => TaytayIcons.heartPulse,
    'briefcase' => TaytayIcons.briefcase,
    'briefcaseBusiness' => TaytayIcons.briefcaseBusiness,
    // Font name `users-2`, codepoint 58478. The design calls it users-round.
    'usersRound' => TaytayIcons.usersRound,
    'wifiOff' => TaytayIcons.wifiOff,
    _ => TaytayIcons.handHeart,
  };
}

IconData _contactIcon(ServiceContact contact) {
  final String lower = contact.label?.toLowerCase() ?? '';
  if (lower.contains('hour')) return TaytayIcons.clock;
  if (lower.contains('traffick') || lower.contains('siren')) {
    return TaytayIcons.siren;
  }
  if (lower.contains('facebook') || lower.contains('message')) {
    return TaytayIcons.messageSquare;
  }
  if (lower.contains('schedule') || lower.contains('calendar')) {
    return TaytayIcons.calendar;
  }
  return switch (contact.type) {
    ServiceContactType.email => TaytayIcons.mail,
    ServiceContactType.facebook => TaytayIcons.messageSquare,
    ServiceContactType.landline ||
    ServiceContactType.hotline ||
    ServiceContactType.mobile => TaytayIcons.phone,
    ServiceContactType.unknown =>
      lower.contains('phone') ||
              lower.contains('contact') ||
              lower.contains('landline') ||
              lower.contains('question')
          ? TaytayIcons.phone
          : TaytayIcons.mapPin,
  };
}
