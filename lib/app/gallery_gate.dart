import 'package:flutter/material.dart';
import 'package:zero_trust_core/zero_trust_core.dart';

import '../ui/gallery_home.dart';

/// What the app opens on: the core's gate in its "optional account" mode.
/// Like ZT Clock, Gallery needs no account: signed out it goes straight to
/// the phone's photos, and "Sign in" ([askToSignIn]) shows the sign-in
/// screen with a close button back to them. Signed in, it adds the
/// account's encrypted photos and shared albums, and then, like every
/// Zero-Trust app, asks to unlock after a cold start or auto-lock (which
/// also closes any page left open over the photos).
class GalleryGate extends StatelessWidget {
  const GalleryGate({super.key, this.home = const GalleryHome()});

  /// The app's tabs; tests pass their own.
  final Widget home;

  @override
  Widget build(BuildContext context) => ZtAccountGate(
    // Without an account the phone's photos are the app; there is nothing
    // to keep "on this device only".
    allowLocal: false,
    emailRedirectTo: ZtEmailLinks.confirmed,
    passwordResetRedirectTo: ZtEmailLinks.passwordResetFor('gallery'),
    signedOutHome: (_) => home,
    home: (_) => home,
  );
}
