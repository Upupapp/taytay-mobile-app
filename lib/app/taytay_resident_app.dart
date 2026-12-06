import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../core/config/app_config.dart';
import '../core/config/app_environment.dart';
import '../core/design/app_theme.dart';
import '../core/design/design_tokens.dart';
import '../core/design/taytay_icons.dart';
import '../core/l10n/app_locales.dart';
import '../core/l10n/shared_copy.dart';
import '../core/router/app_router.dart';
import '../core/session/session_state.dart';
import '../core/telemetry/telemetry_route_observer.dart';
import '../features/auth/presentation/app_lock_screen.dart';
import '../l10n/app_localizations.dart';
import '../shared/widgets/session_expired_sheet.dart';
import '../shared/widgets/taytay_icon.dart';
import 'app_dependencies.dart';

/// Application root.
///
/// Owns exactly three things: the dependency scope, the themes, and the router.
/// Anything else that appears here is a responsibility that has escaped a
/// feature.
class TaytayResidentApp extends StatefulWidget {
  const TaytayResidentApp({required this.dependencies, super.key});

  final AppDependencies dependencies;

  @override
  State<TaytayResidentApp> createState() => _TaytayResidentAppState();
}

class _TaytayResidentAppState extends State<TaytayResidentApp> {
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();

  /// Null until the first usable frame. Dispose must not force this into
  /// existence: a misconfigured build renders [_MisconfiguredApp] with no
  /// router, and reading a `late` field here would build one on the way out.
  GoRouter? _router;

  AppLifecycleListener? _lifecycle;

  /// True until the stored session has been read.
  bool _restoring = false;

  void _onSession() {
    if (!_restoring) return;
    final SessionState state = widget.dependencies.session.state;
    if (state is SessionRestoring) return;
    _restoring = false;
    if (state is AuthenticatedSession) {
      unawaited(widget.dependencies.refreshAccount());
    }
  }

  @override
  void initState() {
    super.initState();

    // The stop screen is the whole app when configuration cannot start.
    // A lock read or a bootstrap request would do the work that screen
    // exists to prevent.
    if (widget.dependencies.config.isUsable) {
      // Reads the app-lock preference and asks the platform what it can do.
      // Until it completes the lock reports "off", which is the right default:
      // a lock that has not been confirmed to exist must not hide the app.
      unawaited(widget.dependencies.appLock.load());

      // Asks the server what it expects of this build: minimum supported
      // version, feature flags, support contact.
      //
      // FIRED, NOT AWAITED. Nothing here draws a frame, and nothing waits on
      // it. Startup must not sit on the network — a resident on a weak
      // connection gets the app, and a request that never answers leaves the
      // permissive defaults in place rather than a spinner or a lock-out.
      unawaited(widget.dependencies.platform.refresh());

      // Live updates (D-218) follow the foreground: the change stream is open
      // only while the app is resumed. A cold start reports no transition, so
      // the state the app starts in is passed once here. Before the first
      // frame the binding may not know it yet; a launched app is in front.
      widget.dependencies.live.handleLifecycle(
        WidgetsBinding.instance.lifecycleState ?? AppLifecycleState.resumed,
      );

      // A stored session resumes with the tier it was signed in with. The
      // account may have been verified since (at the counter, say), so the
      // first resolved session asks `GET /me` once (D-228).
      _restoring = widget.dependencies.session.state is SessionRestoring;
      widget.dependencies.session.addListener(_onSession);
    }

    _lifecycle = AppLifecycleListener(
      // Every transition, so the stream closes on `inactive` as well as on
      // `paused`, and reopens (and re-reads what is on screen) on `resumed`.
      onStateChange: widget.dependencies.config.isUsable
          ? widget.dependencies.live.handleLifecycle
          : null,
      // Leaving the foreground is the moment the phone might change hands.
      onHide: widget.dependencies.appLock.markBackgrounded,
      onPause: widget.dependencies.appLock.markBackgrounded,
      // Coming back is the moment to notice a token whose own `expires_at` has
      // passed, rather than letting the resident open a screen that can only
      // fail. Fails safe: it can end a session, never extend one.
      //
      // It is also when a Terms or Privacy Notice version published while the
      // app was away is noticed. Starting a session asks on its own; this
      // asks on return. A failed ask leaves the app open.
      onResume: () {
        unawaited(_resumed());
      },
    );
  }

  Future<void> _resumed() async {
    final AppDependencies dependencies = widget.dependencies;
    final bool ended = await dependencies.session.endSessionIfTokenExpired();
    if (ended || !dependencies.config.isUsable) return;
    // What the office decided while the app was away: the tier, and the name.
    unawaited(dependencies.refreshAccount());
    await dependencies.consentGate.checkOnResume();
  }

  GoRouter _buildRouter() {
    return buildAppRouter(
      observers: <NavigatorObserver>[
        TelemetryRouteObserver(widget.dependencies.telemetry),
      ],
      session: widget.dependencies.session,
      launch: widget.dependencies.launch,
      platform: widget.dependencies.platform,
      consent: widget.dependencies.consentGate,
      navigatorKey: _navigatorKey,
      allowDevRoutes:
          widget.dependencies.config.environment == AppEnvironment.dev,
    );
  }

  @override
  void dispose() {
    widget.dependencies.session.removeListener(_onSession);
    _lifecycle?.dispose();
    _router?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final config = widget.dependencies.config;

    if (!config.isUsable) {
      // A build whose API target is wrong must fail loudly here rather than
      // quietly talk to the wrong environment. See AppConfig.
      return _MisconfiguredApp(config: config);
    }

    return AppDependenciesScope(
      dependencies: widget.dependencies,
      child: MaterialApp.router(
        title: 'Taytay Social Welfare',
        debugShowCheckedModeBanner: false,

        // Both app copy and Material's own widget strings. Without the second,
        // a Filipino build would show translated content inside untranslated
        // chrome — a date picker and a "Back" button still in English.
        localizationsDelegates: AppStrings.localizationsDelegates,
        supportedLocales: AppLocales.supported,
        // The device's preference decides, matched on the language subtag so
        // `fil_PH` resolves to Filipino rather than falling through to English
        // on a region mismatch. There is no in-app switcher: a resident who has
        // told their phone they read Filipino has already answered.
        localeResolutionCallback: AppLocales.resolve,
        theme: AppTheme.light(),
        darkTheme: AppTheme.dark(),
        // Decision D9: the mockups are light, and the dark scheme is a later
        // pass. The dark ThemeData stays built so contrast tests can see it.
        // The running app does not follow the OS into dark until that pass.
        themeMode: AppTheme.themeMode,
        routerConfig: _router ??= _buildRouter(),
        builder: (context, child) {
          // Order matters. The lock is innermost so it covers the router's
          // output on every route including a cold-start deep link; the expiry
          // watcher is outside it so it survives route changes, and shows its
          // sheet against the router's own navigator.
          final app = AppTheme.applyAccessibilityMediaQuery(
            context: context,
            child: SessionExpiryWatcher(
              session: widget.dependencies.session,
              navigatorKey: _navigatorKey,
              child: _AppLockGate(
                dependencies: widget.dependencies,
                child: child ?? const SizedBox.shrink(),
              ),
            ),
          );
          return config.environment.showsCornerRibbon
              ? _EnvironmentBanner(
                  label: config.environment.badgeLabel,
                  child: app,
                )
              : app;
        },
      ),
    );
  }
}

/// Replaces the app's content with the lock screen while the local lock is
/// unsatisfied.
///
/// It *replaces* rather than overlays, so the content underneath is not built
/// and cannot appear in the OS task switcher's screenshot, which is the very
/// place a locked app most often leaks what it was showing.
class _AppLockGate extends StatelessWidget {
  const _AppLockGate({required this.dependencies, required this.child});

  final AppDependencies dependencies;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final lock = dependencies.appLock;
    return ListenableBuilder(
      listenable: lock,
      builder: (context, _) {
        if (!lock.isLocked) return child;
        return AppLockScreen(
          lock: lock,
          onUnlock: () => lock.unlock(
            reason: sharedStrings(context).coreAppLockUnlockReason,
          ),
          onSignOut: () async {
            // Sign-out is the escape hatch, so it must not depend on the
            // network: the local session is cleared regardless of what the
            // server-side revocation returns.
            await dependencies.authRepository.signOut();
            await dependencies.session.signOut();
          },
        );
      },
    );
  }
}

/// Corner ribbon shown in a developer's own (dev) build only.
///
/// Staging carries no ribbon (D-233): Settings says it is a test build, and
/// staging's API holds test data only.
class _EnvironmentBanner extends StatelessWidget {
  const _EnvironmentBanner({required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Banner(
      message: label,
      location: BannerLocation.topEnd,
      color: BrandColors.warning,
      child: child,
    );
  }
}

/// Shown when configuration is unusable.
///
/// Theme, type, and one Lucide glyph. No session, router, or repository: it
/// has to render when nothing else was built. Material Icons are not bundled,
/// so the mark is [TaytayIcons.settings].
class _MisconfiguredApp extends StatelessWidget {
  const _MisconfiguredApp({required this.config});

  final AppConfig config;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      // A release build can stop here (Firebase refusing to start on the
      // phone), in front of a resident: the headline follows the phone's
      // language like the rest of the app. The issues under it are for
      // whoever builds the app, and stay as written.
      localizationsDelegates: AppStrings.localizationsDelegates,
      supportedLocales: AppLocales.supported,
      localeResolutionCallback: AppLocales.resolve,
      theme: AppTheme.light(),
      home: Scaffold(
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              return SingleChildScrollView(
                padding: const EdgeInsets.all(Spacing.xl),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: constraints.maxHeight - Spacing.xl * 2,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: <Widget>[
                      _ConfigStopBanner(issues: config.issues),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

/// Error-banner treatment: error container, on-error ink, the banner radius,
/// and the theme's title and body roles. The glyph is Lucide, not a Material
/// icon.
class _ConfigStopBanner extends StatelessWidget {
  const _ConfigStopBanner({required this.issues});

  final List<ConfigIssue> issues;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final foreground = theme.colorScheme.onErrorContainer;
    final strings = sharedStrings(context);
    return Semantics(
      container: true,
      liveRegion: true,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(Spacing.md),
        decoration: BoxDecoration(
          color: theme.colorScheme.errorContainer,
          borderRadius: BorderRadius.circular(Radii.md),
          border: Border.all(color: foreground.withValues(alpha: 0.24)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            TaytayIcon(
              icon: TaytayIcons.settings,
              semanticLabel: strings.sharedConfigStopIconLabel,
              size: IconSizes.md,
              color: foreground,
            ),
            const SizedBox(width: Spacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    strings.sharedConfigStopTitle,
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: foreground,
                    ),
                  ),
                  for (final issue in issues) ...<Widget>[
                    const SizedBox(height: Spacing.sm),
                    Text(
                      issue.message,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: foreground,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
