import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zero_trust_core/zero_trust_core.dart';

/// Whether someone is signed in. Signing in adds the account's photos and
/// shared albums: the phone's photos work the same without it.
final signedInProvider = Provider<bool>(
  (ref) => ref.watch(ztSignedInUserIdProvider) != null,
);

/// A sign-in that still has to show its new recovery key (new account, or
/// a password reset) before the vault opens.
final pendingRecoveryKeyProvider =
    NotifierProvider<PendingRecoveryKey, UnlockResult?>(PendingRecoveryKey.new);

class PendingRecoveryKey extends Notifier<UnlockResult?> {
  @override
  UnlockResult? build() => null;

  void set(UnlockResult? result) => state = result;

  /// Zeroes a key still waiting (the app left the screen).
  void drop() {
    final pending = state;
    if (pending == null) return;
    pending.dek.fillRange(0, pending.dek.length, 0);
    state = null;
  }
}

/// Opens the vault after a sign-in or unlock, or first shows the new
/// recovery key when there is one.
void openVault(WidgetRef ref, UnlockResult result) {
  if (result.newRecoveryKey != null) {
    ref.read(pendingRecoveryKeyProvider.notifier).set(result);
    return;
  }
  unlockVault(ref, result.dek, legacyDek: result.legacyDek);
}

/// Opens the vault with the account key.
void unlockVault(WidgetRef ref, Uint8List dek, {required bool legacyDek}) => ref
    .read(vaultControllerProvider.notifier)
    .unlock(dek, legacyDek: legacyDek);

void openForgotPassword(BuildContext context) => Navigator.of(context).push(
  MaterialPageRoute<void>(
    builder: (_) => ZtForgotPasswordScreen(
      redirectTo: ZtEmailLinks.passwordResetFor('gallery'),
    ),
  ),
);

/// The shared sign-in screen, opened from Settings or the Account tab. Back
/// returns to the app as it was; signing in returns to the photos.
class GallerySignInPage extends ConsumerWidget {
  const GallerySignInPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => Stack(
    children: [
      ZtSignInScreen(
        emailRedirectTo: ZtEmailLinks.confirmed,
        onForgotPassword: () => openForgotPassword(context),
        onUnlocked: (result) {
          openVault(ref, result);
          Navigator.of(context).popUntil((r) => r.isFirst);
        },
      ),
      // The shared screen has no way back; here it is optional.
      const SafeArea(
        child: Padding(
          padding: EdgeInsetsDirectional.only(start: 4, top: 4),
          child: Material(type: MaterialType.transparency, child: BackButton()),
        ),
      ),
    ],
  );
}
