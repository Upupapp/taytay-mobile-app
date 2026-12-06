import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../app/app_dependencies.dart';
import '../../../core/api/paginated.dart';
import '../../../core/api/send_key.dart';
import '../../../core/design/design_tokens.dart';
import '../../../core/design/taytay_icons.dart';
import '../../../core/design/typography.dart';
import '../../../core/documents/document_capture.dart';
import '../../../core/documents/upload_policy.dart';
import '../../../core/forms/person_name.dart';
import '../../../core/forms/phone.dart';
import '../../../core/l10n/app_locales.dart';
import '../../../core/l10n/profile_copy.dart';
import '../../../core/l10n/settings_copy.dart';
import '../../../core/live/live_message.dart';
import '../../../core/live/live_refresh.dart';
import '../../../core/result/result.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/time/manila_time.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/app_dialog.dart';
import '../../../shared/widgets/app_sheet.dart';
import '../../../shared/widgets/barangay_picker.dart';
import '../../../shared/widgets/pill_button_row.dart';
import '../../../shared/widgets/soft_note.dart';
import '../../../shared/widgets/suffix_picker.dart';
import '../../../shared/widgets/taytay_icon.dart';
import '../../messaging/domain/message_send_failure.dart';
import '../../messaging/domain/office_messaging_repository.dart';
import '../../profile/domain/barangay_lock.dart';
import '../../profile/domain/name_lock.dart';
import '../../profile/domain/office_record.dart';
import '../../profile/domain/profile_fields.dart';
import '../../profile/domain/resident_profile_detail.dart';
import '../../registration/domain/registration_domain.dart';
import '../domain/account_password_client.dart';
import 'account_canvas.dart';
import 'change_password_form.dart';
import 'office_record_section.dart';

/// Office inbox. Verified. The shell keeps the tab bar.
class MessagesInboxScreen extends StatefulWidget {
  const MessagesInboxScreen({super.key});

  @override
  State<MessagesInboxScreen> createState() => _MessagesInboxScreenState();
}

class _MessagesInboxScreenState extends State<MessagesInboxScreen>
    with LiveRefresh<MessagesInboxScreen> {
  bool _started = false;

  /// Pages read since the last full load. A quiet re-read refreshes the first
  /// and keeps the rest.
  int _pages = 0;
  bool _loading = true;
  bool _failed = false;

  /// Why the first page could not be read.
  AppFailure? _failure;
  bool _loadingMore = false;
  bool _hasMore = false;
  String? _cursor;
  String? _pageError;
  List<OfficeThread> _threads = const <OfficeThread>[];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _load();
    // A reply from the office moves its thread up without a pull (D-218).
    listenLive(AppDependencies.of(context).live, const <String>{
      LiveTopics.threads,
    }, () => unawaited(_load(quiet: true)));
  }

  /// Try again shows the skeleton while the read is on its way, so the tap
  /// is seen to do something and cannot send a second read (D-221).
  void _retry() {
    if (_loading) return;
    setState(() {
      _loading = true;
      _failed = false;
      _failure = null;
    });
    unawaited(_load());
  }

  /// Reads the first page of threads.
  ///
  /// [quiet] is a re-read for a change (D-218): no loading state, the threads
  /// already paged in below the first page stay, and a failure keeps the list
  /// as it is and says nothing.
  Future<void> _load({bool quiet = false}) async {
    if (quiet && (_loading || _loadingMore)) return;
    final result = await AppDependencies.of(
      context,
    ).officeMessagingRepository.listThreads();
    if (!mounted) return;
    if (quiet) {
      if (_loading || _loadingMore) return;
      if (result case Ok(:final value)) {
        setState(() {
          final List<OfficeThread> fresh = _uniqueThreads(value.items);
          if (_pages <= 1) {
            _threads = fresh;
            _remember(value);
            _pages = 1;
          } else {
            final Set<String> seen = fresh
                .map((OfficeThread thread) => thread.id)
                .toSet();
            _threads = <OfficeThread>[
              ...fresh,
              for (final OfficeThread thread in _threads)
                if (seen.add(thread.id)) thread,
            ];
          }
          _failed = false;
          _failure = null;
        });
      }
      return;
    }
    setState(() {
      _loading = false;
      _loadingMore = false;
      switch (result) {
        case Ok(:final value):
          _threads = _uniqueThreads(value.items);
          _remember(value);
          _pages = 1;
          _pageError = null;
          _failed = false;
          _failure = null;
        case Err(:final failure):
          _threads = const <OfficeThread>[];
          _cursor = null;
          _hasMore = false;
          _pageError = null;
          _failed = true;
          _failure = failure;
      }
    });
  }

  Future<void> _loadMore() async {
    final String? cursor = _cursor;
    if (_loading || _loadingMore || !_hasMore || cursor == null) return;
    setState(() {
      _loadingMore = true;
      _pageError = null;
    });
    final result = await AppDependencies.of(
      context,
    ).officeMessagingRepository.listThreads(cursor: cursor);
    if (!mounted) return;
    setState(() {
      _loadingMore = false;
      if (result case Ok(:final value)) {
        final Set<String> seen = _threads.map((OfficeThread t) => t.id).toSet();
        _threads = <OfficeThread>[
          ..._threads,
          for (final OfficeThread thread in value.items)
            if (seen.add(thread.id)) thread,
        ];
        _remember(value);
        _pages++;
        _pageError = null;
      } else if (result case Err(:final failure)) {
        _pageError = localisedResidentMessage(context, failure);
      }
    });
  }

  List<OfficeThread> _uniqueThreads(List<OfficeThread> threads) {
    final Set<String> seen = <String>{};
    return <OfficeThread>[
      for (final OfficeThread thread in threads)
        if (seen.add(thread.id)) thread,
    ];
  }

  void _remember(Paginated<OfficeThread> page) {
    final String? next = page.nextCursor;
    _cursor = next;
    _hasMore = page.hasMore && next != null && next.isNotEmpty;
  }

  @override
  Widget build(BuildContext context) {
    final String title = AppStrings.of(context).acctMessages;
    if (_loading) {
      return AccountCanvas(
        frame: AccountFrame.inbox,
        title: title,
        showBack: true,
        loading: true,
        onBack: () => context.goNamed(AppRoute.profile.routeName),
        onBell: () => context.goNamed(AppRoute.notifications.routeName),
      );
    }
    final AccountFrame frame = _failed
        ? AccountFrame.inboxError
        : _threads.isEmpty
        ? AccountFrame.inboxEmpty
        : AccountFrame.inbox;
    return AccountCanvas(
      frame: frame,
      title: title,
      showBack: true,
      showSampleNote: AppDependencies.of(context).config.usesMockData,
      onBack: () => context.goNamed(AppRoute.profile.routeName),
      onBell: () => context.goNamed(AppRoute.notifications.routeName),
      onInboxRetry: _retry,
      failure: _failure,
      environment: AppDependencies.of(context).config.environment,
      onInboxNearEnd: _loadMore,
      inboxMoreMessage: _pageError,
      onInboxMoreRetry: _pageError == null ? null : _loadMore,
      inbox: <AccountInboxRow>[
        for (final OfficeThread thread in _threads)
          AccountInboxRow(
            office: thread.officeName,
            when: ManilaTime.formatTime(
              thread.lastMessageAt ?? thread.updatedAt,
            ),
            preview: thread.preview,
            icon: TaytayIcons.messageSquare,
            tile: BrandColors.blue50,
            iconColor: BrandColors.blue,
            badge: thread.unreadCount > 0 ? '${thread.unreadCount}' : null,
            onTap: () => context.goNamed(
              AppRoute.messageThread.routeName,
              pathParameters: <String, String>{'threadId': thread.id},
            ),
          ),
      ],
      onMessageOffice: () => context.goNamed(AppRoute.services.routeName),
    );
  }
}

/// One thread. Full screen: the tab bar stays off this route.
class AccountThreadScreen extends StatefulWidget {
  const AccountThreadScreen({required this.threadId, super.key});

  final String threadId;

  @override
  State<AccountThreadScreen> createState() => _AccountThreadScreenState();
}

class _AccountThreadScreenState extends State<AccountThreadScreen>
    with LiveRefresh<AccountThreadScreen> {
  bool _started = false;

  /// Whether older messages were paged in above the newest page.
  bool _pagedOlder = false;
  bool _ready = false;
  bool _failed = false;
  bool _closed = false;
  bool _sending = false;
  bool _loadingMore = false;
  bool _hasMore = false;
  String? _cursor;

  /// The office's name once the thread is read; until then the header says
  /// Messages in the phone's language.
  String? _title;
  String _subtitle = 'Bayan ng Taytay · Rizal';
  String _ownerAccountId = '';
  String? _error;
  String? _pageError;
  String? _mediaId;
  OutgoingFile? _file;
  List<OfficeMessage> _messages = const <OfficeMessage>[];
  final TextEditingController _composer = TextEditingController();

  /// Kept across every retry of the same words and attachment.
  final SendKey _sendKey = SendKey();

  @override
  void dispose() {
    _composer.dispose();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _load();
    // The office's reply appears under the resident's own messages without a
    // pull. What the resident is typing, and the file they chose, stay
    // (D-218).
    listenLive(AppDependencies.of(context).live, const <String>{
      LiveTopics.threads,
    }, () => unawaited(_load(quiet: true)));
  }

  void _retry() {
    setState(() {
      _ready = false;
      _failed = false;
      _error = null;
    });
    _load();
  }

  Future<void> _load({bool quiet = false}) async {
    if (quiet && (!_ready || _sending || _loadingMore)) return;
    final dependencies = AppDependencies.of(context);
    final Result<OfficeThread> thread = await dependencies
        .officeMessagingRepository
        .loadThread(widget.threadId);
    final Result<Paginated<OfficeMessage>> messages = await dependencies
        .officeMessagingRepository
        .listMessages(widget.threadId);
    if (quiet) {
      await _applyQuiet(dependencies, thread, messages);
      return;
    }
    if (thread is Ok<OfficeThread>) {
      await dependencies.officeMessagingRepository.markThreadRead(
        widget.threadId,
      );
    }
    if (!mounted) return;
    setState(() {
      _ready = true;
      var failed = false;
      String? error;
      if (thread case Ok(:final value)) {
        _title = value.officeName;
        _subtitle = value.topic.isEmpty
            ? 'Bayan ng Taytay · Rizal'
            : value.topic;
        _ownerAccountId = value.ownerAccountId;
        _closed = value.status == 'closed';
      } else if (thread case Err(:final failure)) {
        failed = true;
        error = localisedResidentMessage(context, failure);
      }
      if (messages case Ok(:final value)) {
        _messages = _uniqueMessages(value.items.reversed.toList());
        _remember(value);
      } else if (messages case Err(:final failure)) {
        failed = true;
        error ??= localisedResidentMessage(context, failure);
      }
      _failed = failed;
      _error = error;
    });
  }

  /// A quiet re-read for a change (D-218): the thread's header and its newest
  /// page, merged under what is on screen. A failure changes nothing.
  ///
  /// The thread is marked read only when a message arrived that this screen
  /// had not shown. Marking it read on every re-read would itself be a
  /// change, and the stream would answer it with another re-read.
  Future<void> _applyQuiet(
    AppDependencies dependencies,
    Result<OfficeThread> thread,
    Result<Paginated<OfficeMessage>> messages,
  ) async {
    if (!mounted || _sending || _loadingMore) return;
    final List<OfficeMessage>? fresh = switch (messages) {
      Ok(:final value) => _uniqueMessages(value.items.reversed.toList()),
      Err() => null,
    };
    final Set<String> shown = _messages.map((OfficeMessage m) => m.id).toSet();
    final bool arrived =
        fresh != null && fresh.any((OfficeMessage m) => !shown.contains(m.id));
    if (arrived && thread is Ok<OfficeThread>) {
      await dependencies.officeMessagingRepository.markThreadRead(
        widget.threadId,
      );
    }
    if (!mounted || _sending || _loadingMore) return;
    setState(() {
      if (thread case Ok(:final value)) {
        _title = value.officeName;
        _subtitle = value.topic.isEmpty
            ? 'Bayan ng Taytay · Rizal'
            : value.topic;
        _ownerAccountId = value.ownerAccountId;
        _closed = value.status == 'closed';
      }
      if (fresh != null) {
        final Set<String> freshIds = fresh
            .map((OfficeMessage m) => m.id)
            .toSet();
        _messages = <OfficeMessage>[
          for (final OfficeMessage message in _messages)
            if (!freshIds.contains(message.id)) message,
          ...fresh,
        ];
        if (!_pagedOlder) {
          if (messages case Ok(:final value)) _remember(value);
        }
      }
      if (_failed && thread is Ok<OfficeThread> && fresh != null) {
        _failed = false;
        _error = null;
      }
    });
  }

  Future<void> _loadOlder() async {
    final String? cursor = _cursor;
    if (_loadingMore || !_hasMore || cursor == null || _failed) return;
    setState(() {
      _loadingMore = true;
      _pageError = null;
    });
    final result = await AppDependencies.of(
      context,
    ).officeMessagingRepository.listMessages(widget.threadId, cursor: cursor);
    if (!mounted) return;
    setState(() {
      _loadingMore = false;
      if (result case Ok(:final value)) {
        final Set<String> seen = _messages
            .map((OfficeMessage m) => m.id)
            .toSet();
        final List<OfficeMessage> older = <OfficeMessage>[
          for (final OfficeMessage message in value.items.reversed)
            if (seen.add(message.id)) message,
        ];
        _messages = <OfficeMessage>[...older, ..._messages];
        _pagedOlder = true;
        _remember(value);
        _pageError = null;
      } else if (result case Err(:final failure)) {
        _pageError = localisedResidentMessage(context, failure);
      }
    });
  }

  List<OfficeMessage> _uniqueMessages(List<OfficeMessage> messages) {
    final Set<String> seen = <String>{};
    return <OfficeMessage>[
      for (final OfficeMessage message in messages)
        if (seen.add(message.id)) message,
    ];
  }

  void _remember(Paginated<OfficeMessage> page) {
    final String? next = page.nextCursor;
    _cursor = next;
    _hasMore = page.hasMore && next != null && next.isNotEmpty;
  }

  Future<void> _attach() async {
    final DocumentPicker picker = AppDependencies.of(context).documentPicker;
    const UploadPolicy policy = UploadPolicy.fallback;
    if (!picker.supports(DocumentSource.file)) {
      final String message = AppStrings.of(context).acctCannotAttach;
      setState(() => _error = message);
      return;
    }
    final CapturedDocument? picked = await picker.pick(
      DocumentSource.file,
      policy,
    );
    if (!mounted || picked == null) return;
    final DocumentRejection? rejection = DocumentCapturePolicy.inspect(
      picked,
      policy,
    );
    if (rejection != null) {
      final String message = localisedDocumentRejection(
        context,
        rejection,
        actualBytes: picked.sizeBytes,
        policy: policy,
      );
      setState(() => _error = message);
      return;
    }
    setState(() {
      _file = OutgoingFile(
        bytes: picked.bytes,
        fileName: picked.fileName,
        mimeType: picked.mimeType,
      );
      _mediaId = null;
      _error = null;
    });
  }

  void _useMedia(String mediaId) {
    setState(() {
      _mediaId = mediaId;
      _file = null;
      _error = null;
    });
  }

  Future<void> _send() async {
    if (_sending || _closed || _failed || !_ready) return;
    final String body = _composer.text.trim();
    if (body.isEmpty) {
      final String message = AppStrings.of(context).acctWriteBeforeSending;
      setState(() => _error = message);
      return;
    }
    setState(() => _sending = true);
    final OutgoingFile? file = _file;
    final String? mediaId = file == null ? _mediaId : null;
    // The same reply keeps its key, so one whose answer was lost posts once
    // however often it is repeated. Other words or another attachment are a
    // new reply: the server refuses an old key on them.
    final String key = _sendKey.takeFor((widget.threadId, body, file, mediaId));
    final result = await AppDependencies.of(context).officeMessagingRepository
        .reply(
          threadId: widget.threadId,
          body: body,
          idempotencyKey: key,
          mediaId: mediaId,
          file: file,
        );
    _sendKey.settle(result);
    if (!mounted) {
      _sending = false;
      return;
    }
    switch (result) {
      case Ok(:final value):
        setState(() {
          _sending = false;
          final Set<String> seen = _messages
              .map((OfficeMessage message) => message.id)
              .toSet();
          final OfficeMessage sent = value.asFromResident();
          _messages = <OfficeMessage>[
            ..._messages,
            if (seen.add(sent.id)) sent,
          ];
          _composer.clear();
          _file = null;
          _mediaId = null;
          _error = null;
        });
      case Err(:final failure):
        setState(() {
          _sending = false;
          if (failure is ConflictFailure) _closed = true;
          // Once an answer was lost, a later failure is never "not sent"
          // until a reply goes through (D-192).
          _error = localisedMessageSendFailure(
            context,
            failure,
            act: MessageAct.reply,
            unconfirmed: _sendKey.unconfirmed,
          );
        });
    }
  }

  Future<void> _openMenu() async {
    final String title = _title ?? AppStrings.of(context).acctMessages;
    await AppSheet.show<void>(
      context: context,
      title: title,
      builder: (BuildContext sheetContext) {
        return _CloseConversationAction(
          onTap: () {
            Navigator.of(sheetContext).pop();
            unawaited(_close());
          },
        );
      },
    );
  }

  Future<void> _close() async {
    final AppStrings strings = AppStrings.of(context);
    final bool? confirmed = await AppDialog.confirm(
      context: context,
      title: strings.acctCloseConversationTitle,
      message: strings.acctCloseConversationBody,
      confirmLabel: strings.acctCloseConversationAction,
      destructive: true,
    );
    if (confirmed != true || !mounted) return;
    final result = await AppDependencies.of(
      context,
    ).officeMessagingRepository.closeThread(widget.threadId);
    if (!mounted) return;
    switch (result) {
      case Ok():
        setState(() {
          _closed = true;
          _file = null;
          _mediaId = null;
          _error = null;
        });
      case Err(:final failure):
        setState(() {
          if (failure is ConflictFailure) _closed = true;
          _error = localisedResidentMessage(context, failure);
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppStrings strings = AppStrings.of(context);
    final dependencies = AppDependencies.of(context);
    final bool mock = dependencies.config.usesMockData;
    final String? accountId =
        dependencies.session.state.residentOrNull?.accountId;
    final bool ownsOpenThread =
        _ready &&
        !_failed &&
        !_closed &&
        accountId != null &&
        accountId.isNotEmpty &&
        _ownerAccountId.isNotEmpty &&
        _ownerAccountId == accountId;
    final bool showComposer = _ready && !_failed && !_closed;
    final String title = _title ?? strings.acctMessages;
    final String? label = showComposer
        ? (_file?.fileName ??
              (_mediaId == null ? null : strings.acctAttachment))
        : null;
    return Scaffold(
      backgroundColor: BrandColors.background,
      body: Column(
        children: <Widget>[
          Expanded(
            child: AccountCanvas(
              frame: AccountFrame.thread,
              // A skeleton until the first read answers, never a blank
              // conversation (DESIGN_SYSTEM.md §5).
              loading: !_ready,
              title: title,
              subtitle: _subtitle,
              subtitleLines: _subtitle.length > 42 ? 2 : 1,
              showBack: true,
              showBell: false,
              onBack: () => context.goNamed(AppRoute.messagesInbox.routeName),
              showSampleNote: mock,
              bubbles: <AccountBubble>[
                for (final OfficeMessage message in _messages)
                  AccountBubble(
                    body: message.body,
                    when: ManilaTime.formatTime(message.sentAt),
                    fromResident:
                        message.fromResident ||
                        (accountId != null &&
                            accountId.isNotEmpty &&
                            message.senderId == accountId),
                    mediaIds: <String>[
                      for (final MessageAttachment attachment
                          in message.attachments)
                        attachment.mediaId,
                    ],
                  ),
              ],
              dayLabel: '',
              composer: showComposer ? _composer : null,
              onAttach: showComposer ? _attach : null,
              onSend: showComposer && !_sending ? _send : null,
              sendEnabled: !_sending,
              onThreadMenu: ownsOpenThread ? _openMenu : null,
              threadClosed: _ready && _closed && !_failed,
              hideComposer: !showComposer && !(_ready && _closed && !_failed),
              attachmentLabel: label,
              onClearAttachment: label == null
                  ? null
                  : () => setState(() {
                      _file = null;
                      _mediaId = null;
                    }),
              onUseMedia: showComposer ? _useMedia : null,
              onThreadNearStart: _ready && !_failed ? _loadOlder : null,
              threadMoreMessage: _pageError,
              onThreadMoreRetry: _pageError == null ? null : _loadOlder,
            ),
          ),
          if (_error case final String error)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                Spacing.lg,
                0,
                Spacing.lg,
                Spacing.md,
              ),
              child: SoftNote(
                tone: NoteTone.error,
                message: error,
                // A conversation that did not load can be read again.
                action: _failed
                    ? PillButtonRow(
                        padding: EdgeInsets.zero,
                        wrap: true,
                        actions: <PillAction>[
                          PillAction(
                            label: strings.actionTryAgain,
                            primary: true,
                            onPressed: _retry,
                          ),
                        ],
                      )
                    : null,
              ),
            ),
        ],
      ),
    );
  }
}

/// One destructive row in the thread menu.
class _CloseConversationAction extends StatelessWidget {
  const _CloseConversationAction({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final String label = AppStrings.of(context).acctCloseConversationAction;
    // One label, read once; the words wrap at 200% text rather than
    // overflowing a fixed height, and the target never drops under 48 dp.
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        key: const Key('account-thread-close'),
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: A11y.minTapTarget),
          child: Row(
            children: <Widget>[
              const TaytayIcon(
                icon: TaytayIcons.circleX,
                size: IconSizes.sm,
                color: BrandColors.redInk,
                semanticLabel: '',
                excludeSemantics: true,
              ),
              const SizedBox(width: Spacing.md),
              Flexible(
                child: Text(
                  label,
                  style: AppTypography.sectionTitle.copyWith(
                    fontWeight: AppTypography.strong,
                    color: BrandColors.redInk,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The name, mobile, email and barangay the resident sets on `PATCH /me`.
///
/// The name is the legal name, exactly as the government ID prints it. Taytay
/// LGU checks it against the ID, so it is a field only while no ID is pending
/// or approved, and read-only with the reason otherwise (D-195).
///
/// A verified resident's barangay is the office's to record, against proof of
/// her new address: read-only, with that sentence, and never sent (D-235).
/// Under the fields is her record at the MSWDO office, when the account is
/// linked to one, read-only; it re-reads when the office changes it, without
/// touching what she is typing (D-218, D-235).
class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen>
    with LiveRefresh<EditProfileScreen> {
  bool _started = false;
  // The name in its four parts (standards round, 6 Dec 2026): first, middle,
  // last and a suffix picked from the list. Never split from one string here.
  final TextEditingController _first = TextEditingController();
  final TextEditingController _middle = TextEditingController();
  final TextEditingController _last = TextEditingController();
  String _suffix = '';
  PersonNameParts _nameOriginal = const PersonNameParts();

  /// The name as the server shows it ("Juan S. Dela Cruz Jr."), for a locked
  /// name and the initials.
  String _nameShown = '';

  /// `name_parts_unsure`: the server could not split the name, so the form
  /// asks for the parts.
  bool _nameUnsure = false;
  List<String> _suffixes = nameSuffixes;
  final TextEditingController _mobile = TextEditingController();
  final TextEditingController _email = TextEditingController();
  NameLock _nameLock = NameLock.unknown;

  /// False until `GET /me` answered, so a loading screen does not say the
  /// status could not be checked.
  bool _nameRead = false;
  String _mobileOriginal = '';
  String _emailOriginal = '';
  String _barangay = '';

  /// What `GET /me` holds for the barangay: its id. [_barangay] is its name.
  String _barangayHeld = '';
  String? _barangayId;
  String? _barangayIdOriginal;
  List<Barangay> _barangays = const <Barangay>[];
  bool _emailVerified = false;
  String? _idempotencyKey;

  /// True once `GET /me` says the account is verified: the barangay is then
  /// the office's to change, drawn as text and never sent (D-235).
  bool _barangayLocked = false;

  /// `office_record` on `GET /me`. Null while the account is not linked.
  OfficeRecord? _officeRecord;

  @override
  void dispose() {
    _first.dispose();
    _middle.dispose();
    _last.dispose();
    _mobile.dispose();
    _email.dispose();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _load();
    unawaited(_loadSuffixes());
    // A notice that the office linked, unlinked or corrected her record, or
    // verified her, shows here without a pull (D-218, D-235).
    listenLive(AppDependencies.of(context).live, const <String>{
      LiveTopics.account,
      LiveTopics.notifications,
    }, () => unawaited(_reread()));
  }

  /// A quiet re-read for a change. Only what she does not type into moves:
  /// the record at the office, and whether the barangay is hers to change.
  /// The name, mobile and email she may be editing stay as they are, and a
  /// failed read keeps the screen as it is and says nothing.
  Future<void> _reread() async {
    final Result<ResidentProfileDetail> result = await AppDependencies.of(
      context,
    ).residentProfileRepository.loadOwnDetail();
    if (!mounted) return;
    if (result case Ok(:final value)) {
      setState(() {
        _officeRecord = value.officeRecord;
        if (BarangayLock.heldByOffice(value.verificationTier)) {
          // Locked now: show what the account holds, which the office's edit
          // may just have changed, and drop a pick that can no longer be sent.
          _barangayLocked = true;
          _showHeldBarangay(value.valueOf(ResidentProfileField.barangay) ?? '');
        }
      });
    }
  }

  /// Names [held] (the id `GET /me` gives) from the list already read, and
  /// makes it both the shown and the original barangay.
  void _showHeldBarangay(String held) {
    _barangayHeld = held;
    if (barangayFor(held, _barangays) case final Barangay named) {
      _barangay = named.name;
      _barangayId = named.id;
    } else if (_barangays.isNotEmpty) {
      _barangay = '';
      _barangayId = null;
    }
    _barangayIdOriginal = _barangayId;
  }

  Future<void> _load() async {
    final dependencies = AppDependencies.of(context);
    final result = await dependencies.residentProfileRepository.loadOwnDetail();
    if (!mounted) return;
    if (result case Ok(:final value)) {
      final String mobile =
          value.valueOf(ResidentProfileField.mobileNumber) ?? '';
      final String email =
          value.valueOf(ResidentProfileField.emailAddress) ?? '';
      _mobile.text = mobile;
      _email.text = email;
      _mobileOriginal = mobile.trim();
      _emailOriginal = email.trim();
      setState(() {
        _showName(value);
        // `GET /me` holds `barangay_id`. The field shows a name, once the
        // directory below names it, and never the id (D-228).
        _barangayHeld = value.valueOf(ResidentProfileField.barangay) ?? '';
        _emailVerified = value.emailVerified;
        _barangayLocked = BarangayLock.heldByOffice(value.verificationTier);
        _officeRecord = value.officeRecord;
      });
    } else {
      // A failed read is not a status. The name stays locked, and its note
      // says the app could not tell rather than inventing a reason.
      setState(() => _nameRead = true);
    }
    final Result<List<Barangay>> barangays = await dependencies
        .barangayDirectory
        .listBarangays();
    if (!mounted) return;
    if (barangays case Ok(:final value)) {
      setState(() {
        _barangays = value;
        if (barangayFor(_barangayHeld, value) case final Barangay held) {
          _barangay = held.name;
          _barangayId = held.id;
        }
        _barangayIdOriginal = _barangayId;
      });
    }
  }

  /// The name and whether it is the resident's to change, from one read.
  void _showName(ResidentProfileDetail detail) {
    final PersonNameParts parts = detail.nameParts;
    _first.text = parts.first;
    _middle.text = parts.middle;
    _last.text = parts.last;
    _suffix = parts.suffix;
    _nameOriginal = parts;
    _nameShown = detail.valueOf(ResidentProfileField.fullName) ?? '';
    // A name with no parts yet is asked for in its parts, as an unsure one.
    _nameUnsure =
        detail.namePartsUnsure || (parts.isEmpty && _nameShown.isNotEmpty);
    _nameLock = NameLock.forTier(detail.verificationTier);
    _nameRead = true;
  }

  /// The suffix list from the server's vocabulary; the bundled one until then.
  Future<void> _loadSuffixes() async {
    final vocabulary = await AppDependencies.of(context).vocabulary.load();
    if (!mounted) return;
    setState(() => _suffixes = vocabulary.suffixes);
  }

  PersonNameParts get _nameTyped => PersonNameParts(
    first: _first.text,
    middle: _middle.text,
    last: _last.text,
    suffix: _suffix,
  ).trimmed();

  Future<void> _pickSuffix() async {
    final String? picked = await showSuffixPicker(
      context,
      suffixes: _suffixes,
      selected: _suffix,
    );
    if (picked == null || !mounted) return;
    setState(() => _suffix = picked);
  }

  /// After a `409` on a name change, reads `GET /me` again.
  ///
  /// True when the name is no longer open: an ID was sent from somewhere else,
  /// or approved, since this screen loaded. The field locks and shows the
  /// account's name again. False when the read fails or the name is still
  /// open, because then the refusal was about something else.
  Future<bool> _nameLockedSinceLoad() async {
    final Result<ResidentProfileDetail> result = await AppDependencies.of(
      context,
    ).residentProfileRepository.loadOwnDetail();
    if (!mounted) return false;
    if (result case Ok(:final value)) {
      if (NameLock.forTier(value.verificationTier).allowsChange) return false;
      setState(() => _showName(value));
      return true;
    }
    return false;
  }

  Future<void> _pickBarangay() async {
    if (_barangayLocked || _barangays.isEmpty) return;
    final List<Barangay> listed = _barangays;
    // The list this screen already read, in the picker sign-up uses.
    final Barangay? picked = await showBarangayPicker(
      context,
      load: () async => Ok<List<Barangay>>(listed),
      selectedId: _barangayId,
    );
    if (picked == null || !mounted) return;
    setState(() {
      _barangay = picked.name;
      _barangayId = picked.id;
    });
  }

  Future<void> _save() async {
    final AppStrings strings = AppStrings.of(context);
    final nameCopy = nameCheckCopy(context);
    final barangayCopy = barangayLockCopy(context);
    final Map<String, Object?> changes = <String, Object?>{};

    final PersonNameParts name = _nameTyped;
    final String mobile = _mobile.text.trim();
    final String email = _email.text.trim();
    // The legal name, in its four parts; the server writes every shape of it
    // and never a client (standards round). Sent only while it is the
    // resident's to change: a locked name is drawn as text, so nothing typed
    // reaches here (D-195).
    if (_nameLock.allowsChange && name != _nameOriginal.trimmed()) {
      final String? problem = !name.isComplete
          ? strings.nameFirstLastRequired
          : name.display.length > NameLock.maxLength
          ? nameCopy.tooLong
          : null;
      if (problem != null) {
        await AppDialog.acknowledge(
          context: context,
          title: strings.acctNothingChangedTitle,
          message: problem,
        );
        return;
      }
      changes['first_name'] = name.first;
      changes['middle_name'] = name.middle.isEmpty ? null : name.middle;
      changes['last_name'] = name.last;
      changes['suffix'] = name.suffix.isEmpty ? null : name.suffix;
    }
    // Sent as typed: the server saves any Philippine mobile as 09XXXXXXXXX.
    // Read here only to say early that it is not one.
    if (mobile != _mobileOriginal) {
      if (mobile.isNotEmpty && !PhilippineMobile.reads(mobile)) {
        await AppDialog.acknowledge(
          context: context,
          title: strings.acctNothingChangedTitle,
          message: strings.mobileNotAMobile,
        );
        return;
      }
      changes['mobile'] = mobile;
    }
    if (email != _emailOriginal) changes['email'] = email;
    // Never sent once verified: the office records where she lives (D-235).
    if (!_barangayLocked &&
        _barangayId != null &&
        _barangayId != _barangayIdOriginal) {
      changes['barangay_id'] = _barangayId;
    }
    if (changes.isEmpty) {
      await AppDialog.acknowledge(
        context: context,
        title: strings.acctNothingChangedTitle,
        message: strings.acctNothingChangedBody,
      );
      return;
    }
    if (!mounted) return;
    final dependencies = AppDependencies.of(context);
    _idempotencyKey ??= DateTime.now().microsecondsSinceEpoch.toString();
    final result = await dependencies.residentProfileRepository.submitOwnUpdate(
      changes: changes,
      idempotencyKey: _idempotencyKey!,
    );
    if (!mounted) return;
    if (result case Err<void>(:final AppFailure failure)) {
      // `PATCH /me` sets each value outright, so saving again is safe. After
      // a timeout the office may already hold the change: keep the key, and
      // do not say nothing changed.
      if (failure.outcomeUnknown) {
        await AppDialog.acknowledge(
          context: context,
          title: strings.acctNotConfirmedTitle,
          message: strings.acctNotConfirmedBody,
        );
        return;
      }
      _idempotencyKey = null;
      // The account was verified after this screen drew the barangay as hers
      // to change. The code says so; the server's message is never shown
      // (Article 5.5). The field locks on what the account holds.
      if (failure is ConflictFailure && failure.isBarangayHeldByOffice) {
        setState(() {
          _barangayLocked = true;
          _showHeldBarangay(_barangayHeld);
        });
        await AppDialog.acknowledge(
          context: context,
          title: barangayCopy.refusedTitle,
          message: changes.length > 1
              ? strings.acctRefusedNothingSavedKeepOthers(barangayCopy.refused)
              : barangayCopy.refused,
        );
        return;
      }
      // A 409 is also an email another account uses, so the code alone does
      // not say it was the name. The status read after it does, and the
      // server's message is never shown (Article 5.5).
      if (failure is ConflictFailure &&
          changes.containsKey('first_name') &&
          await _nameLockedSinceLoad()) {
        if (!mounted) return;
        final String explanation = nameLockExplanation(context, _nameLock);
        await AppDialog.acknowledge(
          context: context,
          title: strings.acctNameNotChangedTitle,
          message: changes.length > 1
              ? strings.acctRefusedNothingSavedKeepOthers(explanation)
              : strings.acctRefusedNothingSaved(explanation),
        );
        return;
      }
      if (!mounted) return;
      await AppDialog.acknowledge(
        context: context,
        title: strings.acctNothingChangedTitle,
        message: strings.acctNothingChangedBody,
      );
      return;
    }
    if (!mounted) return;
    context.goNamed(AppRoute.profile.routeName);
  }

  @override
  Widget build(BuildContext context) {
    final AppStrings strings = AppStrings.of(context);
    final String nameLabel = nameCheckCopy(context).fieldLabel;
    final String nameNote = nameLockExplanation(context, _nameLock);
    return AccountCanvas(
      frame: AccountFrame.editProfile,
      // A skeleton until `GET /me` answers, never a blank form.
      loading: !_nameRead,
      title: strings.acctEditProfile,
      initials: _initialsOf(
        _nameLock.allowsChange && _nameTyped.isComplete
            ? _nameTyped.display
            : _nameShown,
      ),
      showBack: true,
      showBell: false,
      onBack: () => context.goNamed(AppRoute.profile.routeName),
      showLegalNameNote: false,
      fields: <AccountField>[
        if (_nameLock.allowsChange) ...<AccountField>[
          AccountField(
            label: strings.fieldFirstName,
            value: _first.text,
            controller: _first,
            note: _nameUnsure ? strings.namePartsAsk : null,
          ),
          AccountField(
            label: strings.nameMiddleOptional,
            value: _middle.text,
            controller: _middle,
          ),
          AccountField(
            label: strings.fieldLastName,
            value: _last.text,
            controller: _last,
          ),
          AccountField(
            label: strings.nameSuffixLabel,
            value: suffixShown(strings, _suffix),
            chevron: true,
            onTap: _pickSuffix,
            note: nameNote,
          ),
        ] else
          AccountField(
            label: nameLabel,
            value: _nameShown,
            locked: _nameRead,
            note: _nameRead ? nameNote : null,
          ),
        AccountField(
          label: strings.fieldMobileNumber,
          value: _mobile.text,
          controller: _mobile,
        ),
        AccountField(
          label: strings.acctFieldEmail,
          value: _email.text,
          controller: _email,
          verified: _emailVerified,
        ),
        if (_barangayLocked)
          AccountField(
            label: strings.fieldBarangay,
            value: _barangay,
            locked: true,
            note: barangayLockCopy(context).heldNote,
          )
        else
          AccountField(
            label: strings.fieldBarangay,
            value: _barangay,
            chevron: true,
            onTap: _pickBarangay,
          ),
      ],
      belowFields: switch (_officeRecord) {
        final OfficeRecord record => OfficeRecordSection(
          record: record,
          barangays: _barangays,
        ),
        null => null,
      },
      onSave: _save,
    );
  }
}

/// Notification, language and privacy rows.
///
/// **No switch of its own.** The notification settings are the one place a
/// resident's switches live (D-224); this page links to them. It used to draw
/// "Balita & advisories", "Office replies" and "Emergency alerts": nothing
/// sends a Balita or an emergency notice for a switch to silence, an emergency
/// switch contradicted "always sent", and two screens drawing office replies
/// could disagree.
class AccountSettingsScreen extends StatelessWidget {
  const AccountSettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final AppStrings strings = AppStrings.of(context);
    return AccountCanvas(
      frame: AccountFrame.settings,
      title: strings.acctSettingsTitle,
      showBack: true,
      showBell: false,
      onBack: () => context.goNamed(AppRoute.profile.routeName),
      onNotifications: () =>
          context.goNamed(AppRoute.notificationSettings.routeName),
      changePasswordSubtitle: '',
      showDataExport: false,
      onLanguage: () => AppDialog.acknowledge(
        context: context,
        title: strings.acctLanguageTitle,
        message: strings.acctLanguageBody,
      ),
      onChangePassword: () => _changePassword(context),
      onPrivacy: () => context.goNamed(AppRoute.profileNotice.routeName),
      onConsents: () => context.pushNamed(AppRoute.privacyControls.routeName),
    );
  }
}

Future<void> _changePassword(BuildContext context) async {
  final AccountPasswordClient client = AppDependencies.of(
    context,
  ).accountPasswordClient;
  final AppStrings strings = AppStrings.of(context);
  await AppDialog.show<void>(
    context: context,
    title: strings.acctChangePassword,
    builder: (BuildContext dialogContext) => ChangePasswordForm(
      client: client,
      onCancel: () => Navigator.of(dialogContext).pop(),
      onDone: () {
        Navigator.of(dialogContext).pop();
        AppDialog.acknowledge(
          context: context,
          title: strings.acctPasswordUpdatedTitle,
          message: strings.acctPasswordUpdatedBody,
        );
      },
    ),
  );
}

/// RA 10173 notice. The bundled draft stands in until `GET /app/config`
/// publishes a privacy notice whose version is not `placeholder`.
///
/// "Will appear when published" is said only when the API answered that no
/// notice is published. A read that failed is said as a failure with Try
/// again, in every build: a resident must not conclude the LGU has no notice
/// because the network dropped (D-221).
class PrivacyNoticeScreen extends StatefulWidget {
  const PrivacyNoticeScreen({super.key});

  @override
  State<PrivacyNoticeScreen> createState() => _PrivacyNoticeScreenState();
}

class _PrivacyNoticeScreenState extends State<PrivacyNoticeScreen> {
  bool _started = false;
  bool _ready = false;
  String? _markdown;
  bool _draft = false;
  AppFailure? _failure;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _load();
  }

  /// Try again shows the skeleton while the read is on its way, so the tap
  /// is seen to do something and cannot send a second read.
  void _retry() {
    if (!_ready) return;
    setState(() {
      _ready = false;
      _failure = null;
    });
    _load();
  }

  Future<void> _load() async {
    final dependencies = AppDependencies.of(context);
    final bool production = dependencies.config.environment.isProduction;
    final result = await dependencies.platformRepository.loadBootstrap();
    if (!mounted) return;
    setState(() {
      _ready = true;
      switch (result) {
        case Ok(:final value):
          final notice = value.privacyNotice;
          if (!notice.usesBundledDraft) {
            _markdown = notice.bodyMarkdown;
          } else if (!production) {
            _draft = true;
          }
        case Err(:final failure):
          _failure = failure;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final String title = AppStrings.of(context).acctPrivacyNotice;
    if (!_ready) {
      return AccountCanvas(
        frame: AccountFrame.privacy,
        title: title,
        showBack: true,
        showBell: false,
        loading: true,
        onBack: () => context.goNamed(AppRoute.profile.routeName),
      );
    }
    return AccountCanvas(
      frame: AccountFrame.privacy,
      title: title,
      showBack: true,
      showBell: false,
      onBack: () => context.goNamed(AppRoute.profile.routeName),
      showDataExport: false,
      showBundledDraft: _draft,
      noticeMarkdown: _markdown,
      failure: _failure,
      environment: AppDependencies.of(context).config.environment,
      onRetry: _retry,
    );
  }
}

/// About and the welcome-photo credits.
class PhotoCreditsScreen extends StatelessWidget {
  const PhotoCreditsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AccountCanvas(
      frame: AccountFrame.about,
      title: AppStrings.of(context).acctMenuCredits,
      showBack: true,
      showBell: false,
      onBack: () => context.goNamed(AppRoute.profile.routeName),
      onBanners: () => context.goNamed(AppRoute.profileBanners.routeName),
    );
  }
}

/// Office-banner credits. Every bundled office photograph is in the list.
class OfficeBannersScreen extends StatelessWidget {
  const OfficeBannersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AccountCanvas(
      frame: AccountFrame.banners,
      title: AppStrings.of(context).acctOfficeBannerPhotos,
      showBack: true,
      showBell: false,
      onBack: () => context.goNamed(AppRoute.photoCredits.routeName),
    );
  }
}

/// Two letters for the photo disc on Edit profile, from the name on the
/// account. Nothing when the name has not loaded.
String _initialsOf(String name) {
  final List<String> parts = name
      .split(RegExp(r'\s+'))
      .where((String part) => part.isNotEmpty)
      .toList(growable: false);
  if (parts.isEmpty) return '';
  if (parts.length == 1) return parts.first[0].toUpperCase();
  return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
}
