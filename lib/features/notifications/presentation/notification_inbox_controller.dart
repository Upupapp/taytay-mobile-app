import 'package:flutter/foundation.dart';

import '../../../core/result/result.dart';
import '../../../core/time/manila_time.dart';
import '../../../l10n/app_localizations.dart';
import '../domain/notification_filter.dart';
import '../domain/notification_repository.dart';

/// How the inbox groups a message by when it arrived.
///
/// **Grouped by recency, not by date heading.** "Today" and "This week" are what
/// a resident is actually asking when they open an inbox; a run of date headers
/// makes them do the arithmetic themselves.
enum InboxGroup {
  today('Today'),
  thisWeek('Earlier this week'),
  thisMonth('Earlier this month'),
  older('Older'),
  undated('No date');

  const InboxGroup(this.label);

  /// The heading in the resident's language.
  ///
  /// An accessor rather than a function in `app_locales.dart` — the second of
  /// the two shapes `resident_copy_localisation_test.dart` accepts, and the one
  /// `ShellDestination` uses. It has to be this shape here: `InboxGroup` lives
  /// in a presentation file, and `core/l10n` importing `features/**/presentation`
  /// would be a layering violation that only `app_router.dart` is allowed.
  String labelIn(AppStrings strings) => switch (this) {
    InboxGroup.today => strings.inboxGroupToday,
    InboxGroup.thisWeek => strings.inboxGroupThisWeek,
    InboxGroup.thisMonth => strings.inboxGroupThisMonth,
    InboxGroup.older => strings.inboxGroupOlder,
    InboxGroup.undated => strings.inboxGroupUndated,
  };

  final String label;

  /// Which group [sentAt] belongs to, in Manila days.
  ///
  /// Compared in **Manila** wall time rather than the device's: a message sent
  /// at 9 AM in Taytay should read as "today" for a resident whose phone is set
  /// to another timezone, not as yesterday.
  static InboxGroup of(DateTime? sentAt, {DateTime? now}) {
    if (sentAt == null) return InboxGroup.undated;

    final sent = ManilaTime.of(sentAt);
    final today = ManilaTime.of(now ?? DateTime.now());

    final sentDay = DateTime.utc(sent.year, sent.month, sent.day);
    final todayDay = DateTime.utc(today.year, today.month, today.day);
    final days = todayDay.difference(sentDay).inDays;

    if (days <= 0) return InboxGroup.today;
    if (days < 7) return InboxGroup.thisWeek;
    if (days < 31) return InboxGroup.thisMonth;
    return InboxGroup.older;
  }
}

/// One group of messages, ready to render.
@immutable
class InboxSection {
  const InboxSection({required this.group, required this.items});

  final InboxGroup group;
  final List<ResidentNotification> items;

  @override
  String toString() => 'InboxSection(${group.name}, ${items.length})';
}

/// Loads the inbox, groups it, and marks things read.
///
/// ---
///
/// ## What this class guarantees
///
/// * **Reading is optimistic and reconciles.** Tapping a message clears its
///   unread mark immediately — a badge that lingers after a tap reads as a
///   broken app — and the mark comes back if the server refuses.
/// * **The server's order is kept inside every group.** The office decides what
///   is most recent; the app only decides which heading a message sits under.
/// * **A page failure never discards what was already read.**
/// * **The filters are a view over what is loaded (D-238).** `GET
///   notifications` takes a page size and a cursor and nothing else, so
///   [refresh] reads on past the first page, up to [pagesReadAtOnce] pages,
///   and the All / Unread counts, the Category list and every filter cover
///   the inbox rather than its first page. Beyond that, Load older reads on
///   one page at a time, as before.
class NotificationInboxController extends ChangeNotifier {
  NotificationInboxController({
    required NotificationRepository repository,
    DateTime Function()? clock,
    this.shownWords,
  }) : _repository = repository,
       _clock = clock ?? DateTime.now;

  /// The words a row shows for a notice, in the resident's language (TV-20),
  /// so the search finds what she reads as well as what was sent.
  final String Function(ResidentNotification notice)? shownWords;

  /// How many pages [refresh] reads before it stops and leaves the rest to
  /// Load older: 200 notices at the API's default 25 a page.
  static const int pagesReadAtOnce = 8;

  final NotificationRepository _repository;
  final DateTime Function() _clock;

  final List<ResidentNotification> _items = <ResidentNotification>[];
  int _page = 0;
  String? _cursor;
  bool _hasMore = true;
  bool _loadingFirstPage = true;
  bool _loadingMore = false;
  AppFailure? _failure;
  AppFailure? _pageFailure;
  NotificationFilter _filter = NotificationFilter.none;

  /// Bumped by every read or mark that changes the list, so a quiet re-read
  /// that started before it is dropped rather than applied over newer state.
  int _generation = 0;

  /// Bumped by [refresh], so a page still arriving from the list it replaced
  /// is dropped rather than appended to the new one.
  int _epoch = 0;
  bool _quietInFlight = false;
  bool _disposed = false;

  List<ResidentNotification> get items =>
      List<ResidentNotification>.unmodifiable(_items);

  bool get isLoadingFirstPage => _loadingFirstPage;
  bool get isLoadingMore => _loadingMore;
  bool get hasMore => _hasMore;
  AppFailure? get failure => _failure;
  AppFailure? get pageFailure => _pageFailure;

  /// The inbox holds nothing at all — not "nothing matches".
  bool get isEmptyAndHealthy => _items.isEmpty && _failure == null;

  /// Every notice loaded, whatever is filtered: the All chip's count.
  int get totalCount => _items.length;

  /// Every unread notice loaded, whatever is filtered: the Unread chip's
  /// count.
  int get unreadCount => _items.where((item) => item.isUnread).length;

  /// What the resident has narrowed the list to.
  NotificationFilter get filter => _filter;

  /// The notices [filter] shows, in the server's order.
  List<ResidentNotification> get visibleItems =>
      filterNotifications(_items, _filter, now: _clock(), shown: shownWords);

  /// The inbox holds notices, and the filters leave none of them.
  bool get hasNoMatch => _items.isNotEmpty && visibleItems.isEmpty;

  /// The kinds the inbox holds, with their counts (DL-291) — and the chosen
  /// kind with nothing in it, if it has gone, so the Category chip never
  /// names a choice the list does not offer.
  List<NoticeKindCount> get kinds {
    final List<NoticeKindCount> present = kindsPresent(_items);
    final NoticeKind? chosen = _filter.kind;
    if (chosen == null ||
        present.any((NoticeKindCount entry) => entry.kind == chosen)) {
      return present;
    }
    return <NoticeKindCount>[
      ...present,
      NoticeKindCount(kind: chosen, count: 0),
    ];
  }

  void showUnreadOnly(bool unreadOnly) =>
      _setFilter(_filter.withUnreadOnly(unreadOnly));

  /// [kind] null shows every kind.
  void chooseKind(NoticeKind? kind) => _setFilter(_filter.withKind(kind));

  /// [day] is read only for [NotificationPeriod.onDay].
  void choosePeriod(NotificationPeriod period, {DateTime? day}) =>
      _setFilter(_filter.withPeriod(period, day: day));

  void search(String words) => _setFilter(_filter.withWords(words));

  /// Clears Category, When and the search; All / Unread stays as chosen.
  void clearFilters() => _setFilter(_filter.cleared());

  void _setFilter(NotificationFilter next) {
    if (next == _filter) return;
    _filter = next;
    notifyListeners();
  }

  /// The notices [filter] shows, grouped. Empty groups are omitted rather
  /// than shown as headings with nothing under them.
  List<InboxSection> get sections {
    final now = _clock();
    final buckets = <InboxGroup, List<ResidentNotification>>{};

    for (final item in filterNotifications(
      _items,
      _filter,
      now: now,
      shown: shownWords,
    )) {
      final group = InboxGroup.of(item.sentAt, now: now);
      buckets.putIfAbsent(group, () => <ResidentNotification>[]).add(item);
    }

    return <InboxSection>[
      for (final group in InboxGroup.values)
        if (buckets[group]?.isNotEmpty ?? false)
          InboxSection(group: group, items: buckets[group]!),
    ];
  }

  /// Reads the inbox from the top: the first page, then on up to
  /// [pagesReadAtOnce] pages while the server names a next one (D-238).
  ///
  /// The list shows as soon as the first page arrives; the rest come in under
  /// it with the Load older line showing they are on their way. A page that
  /// fails stops the reading and keeps what arrived, with Try again.
  Future<void> refresh() async {
    final int epoch = ++_epoch;
    _generation++;
    _items.clear();
    _page = 0;
    _cursor = null;
    _hasMore = true;
    _failure = null;
    _pageFailure = null;
    _loadingFirstPage = true;
    _loadingMore = false;
    notifyListeners();

    await _fetch(isFirstPage: true, epoch: epoch);
    while (!_disposed &&
        epoch == _epoch &&
        _failure == null &&
        _pageFailure == null &&
        _hasMore &&
        !_loadingMore &&
        _page < pagesReadAtOnce) {
      _loadingMore = true;
      notifyListeners();
      await _fetch(isFirstPage: false, epoch: epoch);
    }
  }

  Future<void> loadMore() async {
    if (_loadingMore || _loadingFirstPage || !_hasMore) return;
    _loadingMore = true;
    _pageFailure = null;
    notifyListeners();

    await _fetch(isFirstPage: false, epoch: _epoch);
  }

  /// Re-reads what is loaded, with no loading state (D-218).
  ///
  /// The pages already read are read again from the top, following the
  /// server's cursors, and replace the list only when all of them arrive. A
  /// failure keeps what is on screen and says nothing. Skipped while another
  /// read is running.
  Future<void> refreshQuietly() async {
    if (_quietInFlight || _loadingFirstPage || _loadingMore) return;
    final int generation = _generation;
    final int pages = _page < 1 ? 1 : _page;
    final List<ResidentNotification> fresh = <ResidentNotification>[];
    var read = 0;
    String? cursor;
    var hasMore = true;
    _quietInFlight = true;
    try {
      while (read < pages && hasMore) {
        final result = await _repository.listOwn(
          page: read + 1,
          cursor: cursor,
        );
        if (_disposed || generation != _generation) return;
        switch (result) {
          case Ok(:final value):
            fresh.addAll(value.items);
            cursor = value.nextCursor;
            hasMore =
                value.hasMore &&
                value.nextCursor != null &&
                value.nextCursor!.isNotEmpty;
            read++;
          case Err():
            return;
        }
      }
    } finally {
      _quietInFlight = false;
    }
    _items
      ..clear()
      ..addAll(fresh);
    _page = read;
    _cursor = cursor;
    _hasMore = hasMore;
    _failure = null;
    _pageFailure = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  Future<void> _fetch({required bool isFirstPage, required int epoch}) async {
    final next = _page + 1;
    final result = await _repository.listOwn(
      page: next,
      cursor: isFirstPage ? null : _cursor,
    );
    // A refresh started while this page was on its way: the list it belonged
    // to is gone, and the new one reads its own pages.
    if (_disposed || epoch != _epoch) return;
    _generation++;

    result.fold(
      onOk: (page) {
        _page = next;
        _items.addAll(page.items);
        _cursor = page.nextCursor;
        // A further page exists only when the server named the cursor for it.
        // Asking again without one would repeat the first page.
        _hasMore =
            page.hasMore &&
            page.nextCursor != null &&
            page.nextCursor!.isNotEmpty;
        _failure = null;
        _pageFailure = null;
      },
      onErr: (failure) {
        if (isFirstPage) {
          _failure = failure;
        } else {
          _pageFailure = failure;
        }
      },
    );

    _loadingFirstPage = false;
    _loadingMore = false;
    notifyListeners();
  }

  /// Marks one message read, optimistically.
  Future<void> markRead(String id) async {
    final index = _items.indexWhere((item) => item.id == id);
    if (index < 0 || !_items[index].isUnread) return;

    final before = _items[index];
    _items[index] = _copyRead(before, _clock());
    _generation++;
    notifyListeners();

    final result = await _repository.markRead(id);
    if (_disposed) return;
    result.fold(
      onOk: (_) {},
      // Put the unread mark back. A badge that cleared for something the server
      // never recorded means the resident loses track of what they have seen.
      onErr: (_) {
        final current = _items.indexWhere((item) => item.id == id);
        if (current >= 0) _items[current] = before;
        notifyListeners();
      },
    );
  }

  /// Marks everything read, optimistically.
  Future<void> markAllRead() async {
    if (unreadCount == 0) return;

    final before = List<ResidentNotification>.from(_items);
    final now = _clock();
    for (var i = 0; i < _items.length; i++) {
      if (_items[i].isUnread) _items[i] = _copyRead(_items[i], now);
    }
    _generation++;
    notifyListeners();

    final result = await _repository.markAllRead();
    if (_disposed) return;
    result.fold(
      onOk: (_) {},
      onErr: (_) {
        _items
          ..clear()
          ..addAll(before);
        notifyListeners();
      },
    );
  }

  static ResidentNotification _copyRead(
    ResidentNotification item,
    DateTime readAt,
  ) => ResidentNotification(
    id: item.id,
    title: item.title,
    body: item.body,
    sentAt: item.sentAt,
    readAt: readAt,
    category: item.category,
    target: item.target,
    verificationOutcome: item.verificationOutcome,
    noticeKey: item.noticeKey,
    params: item.params,
  );
}
