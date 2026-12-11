import 'dart:ui';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

/// Photo files that ship with the app.
///
/// They are used as a soft loading placeholder and as a fallback when a
/// network photo fails, so a photo area is never empty.
class AppImages {
  static const music = 'assets/images/music.jpg';
  static const tech = 'assets/images/tech.jpg';
  static const sports = 'assets/images/sports.jpg';
  static const travel = 'assets/images/travel.jpg';
  static const food = 'assets/images/food.jpg';
  static const community = 'assets/images/community.jpg';
  static const people = 'assets/images/people.jpg';
  static const city = 'assets/images/city.jpg';

  static const all = [music, tech, sports, travel, food, community, people, city];

  static const _byCategory = <String, String>{
    'music': music,
    'concert': music,
    'art': music,
    'nightlife': music,
    'technology': tech,
    'tech': tech,
    'business': tech,
    'startup': tech,
    'education': tech,
    'sports': sports,
    'fitness': sports,
    'travel': travel,
    'outdoors': travel,
    'photography': travel,
    'hiking': travel,
    'food': food,
    'coffee': food,
    'social': community,
    'community': community,
    'general': community,
    'meetup': community,
  };

  /// Asset photo for a category name, or a stable photo from the seed text.
  static String forCategory(String? category, {String seed = ''}) {
    final key = (category ?? '').toLowerCase().trim();
    final exact = _byCategory[key];
    if (exact != null) return exact;
    for (final entry in _byCategory.entries) {
      if (key.isNotEmpty && key.contains(entry.key)) return entry.value;
    }
    return pick(seed.isEmpty ? key : seed);
  }

  /// Stable pick from any text, so the same post always gets the same photo.
  static String pick(String seed) {
    if (seed.isEmpty) return all.first;
    return all[seed.hashCode.abs() % all.length];
  }
}

/// Network photo with a photo placeholder and a local photo fallback.
class RemoteImage extends StatelessWidget {
  final String? url;
  final String fallback;
  final BoxFit fit;
  final double? width;
  final double? height;
  final Alignment alignment;
  final bool showErrorHint;

  const RemoteImage({
    super.key,
    required this.url,
    required this.fallback,
    this.fit = BoxFit.cover,
    this.width,
    this.height,
    this.alignment = Alignment.center,
    this.showErrorHint = false,
  });

  @override
  Widget build(BuildContext context) {
    final value = url?.trim();
    if (value == null || value.isEmpty) {
      return Image.asset(
        fallback,
        fit: fit,
        width: width,
        height: height,
        alignment: alignment,
        errorBuilder: (_, __, ___) => _PhotoPlate(width: width, height: height),
      );
    }
    return CachedNetworkImage(
      imageUrl: value,
      fit: fit,
      width: width,
      height: height,
      alignment: alignment,
      fadeInDuration: const Duration(milliseconds: 220),
      placeholder: (_, __) => _BlurredPhoto(asset: fallback, width: width, height: height),
      errorWidget: (_, __, ___) => Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            fallback,
            fit: fit,
            width: width,
            height: height,
            alignment: alignment,
            errorBuilder: (_, __, ___) => _PhotoPlate(width: width, height: height),
          ),
          if (showErrorHint)
            const Align(
              alignment: Alignment.bottomRight,
              child: Padding(
                padding: EdgeInsets.all(6),
                child: Icon(Icons.cloud_off_rounded, size: 14, color: Colors.white70),
              ),
            ),
        ],
      ),
    );
  }
}

class _BlurredPhoto extends StatelessWidget {
  final String asset;
  final double? width;
  final double? height;
  const _BlurredPhoto({required this.asset, this.width, this.height});

  @override
  Widget build(BuildContext context) {
    return ImageFiltered(
      imageFilter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
      child: Image.asset(
        asset,
        fit: BoxFit.cover,
        width: width,
        height: height,
        errorBuilder: (_, __, ___) => _PhotoPlate(width: width, height: height),
      ),
    );
  }
}

class _PhotoPlate extends StatelessWidget {
  final double? width;
  final double? height;
  const _PhotoPlate({this.width, this.height});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFEDE7FF), Color(0xFFDCD3FF)],
        ),
      ),
    );
  }
}
