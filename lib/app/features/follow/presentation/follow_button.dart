import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../auth/auth.dart';
import '../domain/follow_entity.dart';
import '../infra/follow_providers.dart';

/// Follow / Following toggle for a player or tournament.
class FollowButton extends ConsumerStatefulWidget {
  const FollowButton({
    super.key,
    required this.targetId,
    required this.targetName,
    required this.type,
    this.onDark = false,
  });

  final String targetId;
  final String targetName;
  final FollowType type;

  /// True when drawn over the green Broadcast header (white styling).
  final bool onDark;

  @override
  ConsumerState<FollowButton> createState() => _FollowButtonState();
}

class _FollowButtonState extends ConsumerState<FollowButton> {
  bool _busy = false;

  Future<void> _toggle(bool following) async {
    final uid = ref.read(currentUserProvider)?.uid;
    if (uid == null || _busy) return;
    setState(() => _busy = true);
    final repo = ref.read(followRepositoryProvider);
    try {
      if (following) {
        await repo.unfollow(uid, widget.targetId);
      } else {
        await repo.follow(
          followerUid: uid,
          targetId: widget.targetId,
          type: widget.type,
          targetName: widget.targetName,
        );
      }
      ref.invalidate(followerCountProvider(widget.targetId));
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Could not update follow: $e')));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final me = ref.watch(currentUserProvider)?.uid;
    // Never offer to follow yourself.
    if (me == null || (widget.type == FollowType.player && me == widget.targetId)) {
      return const SizedBox.shrink();
    }
    final following = ref.watch(isFollowingProvider(widget.targetId));
    final fg = widget.onDark ? Colors.white : AppTheme.primary;
    final style = following
        ? OutlinedButton.styleFrom(
            foregroundColor: fg,
            side: BorderSide(color: fg.withValues(alpha: 0.6)),
            visualDensity: VisualDensity.compact,
          )
        : FilledButton.styleFrom(
            backgroundColor: widget.onDark ? Colors.white : AppTheme.primary,
            foregroundColor: widget.onDark ? AppTheme.primary : Colors.white,
            visualDensity: VisualDensity.compact,
          );
    final label = Text(following ? 'Following' : '+ Follow');
    final onPressed = _busy ? null : () => _toggle(following);
    return following
        ? OutlinedButton(onPressed: onPressed, style: style, child: label)
        : FilledButton(onPressed: onPressed, style: style, child: label);
  }
}
