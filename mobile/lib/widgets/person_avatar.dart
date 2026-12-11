import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

/// "Ana Martínez" → "Ana M.", the same short name the business sees
/// (short_display_name() in migration 008).
String? shortDisplayName(String? full) {
  final parts = (full ?? '').trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
  if (parts.isEmpty) return null;
  if (parts.length == 1) return parts.first;
  return '${parts[0]} ${parts[1].characters.first.toUpperCase()}.';
}

/// A person's photo from their login, or their initials when there is none.
class PersonAvatar extends StatelessWidget {
  final String? name;
  final String? url;
  final double size;
  const PersonAvatar({super.key, this.name, this.url, this.size = 40});

  String get _initials {
    final parts = (name ?? '').trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty);
    final s = parts.take(2).map((p) => p.characters.first.toUpperCase()).join();
    return s.isEmpty ? '?' : s;
  }

  @override
  Widget build(BuildContext context) {
    final fallback = Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: const BoxDecoration(color: Color(0xFF111215), shape: BoxShape.circle),
      child: Text(
        _initials,
        style: TextStyle(
          fontFamily: 'Jakarta',
          fontSize: size * 0.36,
          fontWeight: FontWeight.w600,
          color: Colors.white,
        ),
      ),
    );
    final u = url;
    if (u == null || !u.startsWith('https://')) return fallback;
    return ClipOval(
      child: CachedNetworkImage(
        imageUrl: u,
        width: size,
        height: size,
        fit: BoxFit.cover,
        placeholder: (_, __) => fallback,
        errorWidget: (_, __, ___) => fallback,
      ),
    );
  }
}
