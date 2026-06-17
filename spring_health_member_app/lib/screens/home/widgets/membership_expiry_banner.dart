import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_colors.dart';
import '../../../models/member_model.dart';
import '../../renewal/renewal_screen.dart';

class MembershipExpiryBanner extends StatelessWidget {
  final MemberModel member;
  final VoidCallback? onRenewTap;

  const MembershipExpiryBanner({
    super.key,
    required this.member,
    this.onRenewTap,
  });

  @override
  Widget build(BuildContext context) {
    final days = member.daysRemaining;

    // Only render for expiring soon — expired goes to lock-out screen
    if (!member.isExpiringSoon) return const SizedBox.shrink();

    // Choose severity colour
    final Color accent = days <= 1 ? Colors.redAccent : AppColors.neonOrange;
    final bool isCritical = days <= 1;

    final String title = days <= 1
        ? 'Expires Today!'
        : 'Expiring in $days Day${days == 1 ? '' : 's'}';

    final String subtitle =
        'Renew before ${DateFormat('dd MMM').format(member.expiryDate)} '
        'to avoid losing access.';

    return Container(
          margin: const EdgeInsets.fromLTRB(16, 8, 16, 4),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: accent.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: accent.withValues(alpha: 0.45),
              width: 1.2,
            ),
          ),
          child: Row(
            children: [
              // Icon — pulsing shimmer on critical day
              isCritical
                  ? Icon(Icons.warning_amber_rounded, color: accent, size: 26)
                        .animate(onPlay: (c) => c.repeat())
                        .shimmer(
                          duration: 1600.ms,
                          color: accent.withValues(alpha: 0.5),
                        )
                  : Icon(Icons.schedule_rounded, color: accent, size: 24),
              const SizedBox(width: 12),
              // Text
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        color: accent,
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.2,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.5),
                        fontSize: 11.5,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              // Renew CTA
              GestureDetector(
                onTap: onRenewTap ?? () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => RenewalScreen(member: member),
                    ),
                  );
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: accent.withValues(alpha: 0.45)),
                  ),
                  child: Text(
                    'Renew',
                    style: TextStyle(
                      color: accent,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ],
          ),
        )
        .animate()
        .fadeIn(duration: 300.ms)
        .slideY(begin: -0.12, end: 0, curve: Curves.easeOut);
  }
}
