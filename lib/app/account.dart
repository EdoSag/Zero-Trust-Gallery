import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zero_trust_core/zero_trust_core.dart';

/// Whether someone is signed in. Signing in adds the account's photos and
/// shared albums: the phone's photos work the same without it.
final signedInProvider = Provider<bool>(
  (ref) => ref.watch(ztSignedInUserIdProvider) != null,
);

/// "Sign in" from a tab or a page: back to the photos, where the gate
/// (`GalleryGate`) shows the shared sign-in screen. Its close button
/// returns to the app as it was; signing in returns to the photos.
void askToSignIn(BuildContext context, WidgetRef ref) {
  Navigator.of(context).popUntil((r) => r.isFirst);
  ref.read(ztWantsSignInProvider.notifier).ask();
}
