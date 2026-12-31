import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/routing/app_routes.dart';
import '../../profile/application/profile_providers.dart';
import '../application/favorites_providers.dart';
import '../domain/favorites.dart';

/// Follow a traveler or save a destination (SPEC 22-A, 22-B). Guests are
/// sent to sign in and come back to [returnPath].
class FavoriteButton extends ConsumerStatefulWidget {
  const FavoriteButton({
    required this.type,
    required this.targetId,
    required this.returnPath,
    this.compact = false,
    super.key,
  });

  final FavoriteType type;
  final String targetId;
  final String returnPath;

  /// Icon only (app bars and list tiles).
  final bool compact;

  @override
  ConsumerState<FavoriteButton> createState() => _FavoriteButtonState();
}

class _FavoriteButtonState extends ConsumerState<FavoriteButton> {
  bool _busy = false;

  Future<void> _toggle(bool saved) async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    if (ref.read(sessionStatusProvider) != SessionStatus.ready) {
      context.go(AppRoutes.signInFrom(widget.returnPath));
      return;
    }
    setState(() => _busy = true);
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    try {
      await ref
          .read(favoritesRepositoryProvider)
          .setFavorite(widget.type, widget.targetId, !saved);
    } on FavoriteException catch (e) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(switch (e.failure) {
              FavoriteFailure.limitReached => l10n.favoritesLimit,
              FavoriteFailure.tooManyRequests => l10n.authErrorTooManyRequests,
              FavoriteFailure.network => l10n.authErrorNetwork,
              FavoriteFailure.notFound ||
              FavoriteFailure.unknown => l10n.errorGeneric,
            }),
          ),
        );
    } catch (e) {
      if (kDebugMode) debugPrint('Bilmarra favorite error: ${e.runtimeType}');
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l10n.errorGeneric)));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final bool saved =
        ref
            .watch(favoritesProvider)
            .value
            ?.contains(widget.type, widget.targetId) ??
        false;
    final bool traveler = widget.type == FavoriteType.traveler;
    final String label = traveler
        ? (saved ? l10n.unfollowTraveler : l10n.followTraveler)
        : (saved ? l10n.unsaveDestination : l10n.saveDestination);
    // Visible text says the state ("Following"); the tooltip and screen
    // reader say what a tap does ("Unfollow").
    final String action = saved
        ? (traveler ? l10n.unfollowAction : l10n.unsaveAction)
        : label;
    final IconData icon = traveler
        ? (saved ? Icons.person_remove_outlined : Icons.person_add_alt)
        : (saved ? Icons.bookmark : Icons.bookmark_border);
    final VoidCallback? onPressed = _busy ? null : () => _toggle(saved);
    if (widget.compact) {
      return IconButton(
        tooltip: action,
        isSelected: saved,
        onPressed: onPressed,
        icon: Icon(icon),
      );
    }
    return saved
        ? Tooltip(
            message: action,
            excludeFromSemantics: true,
            child: Semantics(
              label: action,
              button: true,
              excludeSemantics: true,
              onTap: onPressed,
              child: OutlinedButton.icon(
                onPressed: onPressed,
                icon: Icon(icon),
                label: Text(label),
              ),
            ),
          )
        : FilledButton.tonalIcon(
            onPressed: onPressed,
            icon: Icon(icon),
            label: Text(label),
          );
  }
}
