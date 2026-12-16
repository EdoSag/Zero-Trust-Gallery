import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zero_trust_core/zero_trust_core.dart';

import 'account/account_photos.dart';
import 'app/gallery_config.dart';
import 'app/gallery_gate.dart';
import 'l10n/l10n.dart';
import 'shared/join_links.dart';
import 'shared/shared_album.dart';
import 'viewer/share_out.dart';

/// The core's start (ztRunApp): the language picked in Settings, then the
/// account server and the links that open the app (reset links, and
/// shared album invites for [JoinLinks]), before the first screen.
///
/// The Zero-Trust account is optional here: the phone's photos show
/// without it. Signing in adds the account's photos and shared albums. A
/// failure to reach the account's set-up must not keep the photos away
/// (`needsServer: false`).
Future<void> main() => ztRunApp(
  config: galleryAppConfig,
  needsServer: false,
  beforeStart: () async {
    try {
      await dotenv.load(fileName: '.env');
    } on Object catch (e) {
      debugPrint('Account setup failed: $e');
    }
  },
  server: () => ZtServer.fromEnv(dotenv.env),
  linkHandlers: const [JoinLinks.handle],
  overrides: [
    // Only owners rename an album; each photo is its adder's alone.
    ztSpacePolicyProvider.overrideWithValue(gallerySpacePolicy),
  ],
  app: const ZeroTrustGalleryApp(),
);

class ZeroTrustGalleryApp extends ConsumerStatefulWidget {
  const ZeroTrustGalleryApp({super.key, this.home = const GalleryGate()});

  final Widget home;

  @override
  ConsumerState<ZeroTrustGalleryApp> createState() =>
      _ZeroTrustGalleryAppState();
}

class _ZeroTrustGalleryAppState extends ConsumerState<ZeroTrustGalleryApp>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _tidy();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// Back in the app: copies made for sharing, and videos put together to
  /// play, are no longer needed.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _tidy();
  }

  void _tidy() {
    () async {
      try {
        await ShareOut.clear(await ref.read(outgoingDirProvider)());
        await ShareOut.clear(await ref.read(playDirProvider)());
      } on Object {
        // No temporary folder (tests): nothing to tidy.
      }
    }();
  }

  @override
  Widget build(BuildContext context) => ZtAppFrame(
    // On-device task switcher label; the store name is Zero-Trust Gallery.
    title: 'ZT Gallery',
    localizationsDelegates: const [AppL10n.delegate],
    home: widget.home,
  );
}
