import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../core/theme.dart';

class Avatar extends StatelessWidget {
  final String? url;
  final String name;
  final double size;
  final bool ring;
  final Color? ringColor;

  const Avatar({
    super.key,
    this.url,
    required this.name,
    this.size = 42,
    this.ring = false,
    this.ringColor,
  });

  @override
  Widget build(BuildContext context) {
    final initials = name.trim().isEmpty
        ? '?'
        : name.trim().split(RegExp(r'\s+')).take(2).map((p) => p.characters.first.toUpperCase()).join();

    Widget child = Container(
      width: size,
      height: size,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.primary, AppColors.accent],
        ),
      ),
      alignment: Alignment.center,
      clipBehavior: Clip.antiAlias,
      child: url == null || url!.isEmpty
          ? Text(initials, style: TextStyle(color: Colors.white, fontSize: size * 0.34, fontWeight: FontWeight.w700))
          : CachedNetworkImage(
              imageUrl: url!,
              fit: BoxFit.cover,
              width: size,
              height: size,
              placeholder: (_, __) => Center(
                child: SizedBox(
                  width: size * 0.3,
                  height: size * 0.3,
                  child: const CircularProgressIndicator(strokeWidth: 2, color: Colors.white70),
                ),
              ),
              errorWidget: (_, __, ___) => Center(
                child: Text(initials,
                    style: TextStyle(color: Colors.white, fontSize: size * 0.34, fontWeight: FontWeight.w700)),
              ),
            ),
    );

    if (!ring) return child;
    return Container(
      padding: const EdgeInsets.all(2.4),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: ringColor ?? AppColors.primary, width: 2),
      ),
      child: child,
    );
  }
}

class VerifiedBadge extends StatelessWidget {
  final double size;
  const VerifiedBadge({super.key, this.size = 15});

  @override
  Widget build(BuildContext context) => Icon(Icons.verified, size: size, color: AppColors.primary);
}

/// Plain icon button used in the page headers (bell, send, settings).
class CircleIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;
  final int badge;
  final Color? color;
  final String? tooltip;
  final bool filled;

  const CircleIconButton({
    super.key,
    required this.icon,
    this.onTap,
    this.badge = 0,
    this.color,
    this.tooltip,
    this.filled = false,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: tooltip,
      button: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(30),
        child: Container(
          width: 40,
          height: 40,
          decoration: filled
              ? BoxDecoration(color: Colors.white, shape: BoxShape.circle, boxShadow: [softShadow])
              : null,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Icon(icon, size: 23, color: color ?? AppColors.textPrimary),
              if (badge > 0)
                Positioned(
                  top: 9,
                  right: 8,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1.5),
                    constraints: const BoxConstraints(minWidth: 15),
                    decoration: BoxDecoration(color: AppColors.coral, borderRadius: BorderRadius.circular(10)),
                    child: Text(
                      badge > 9 ? '9+' : '$badge',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.w700),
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
