import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../theme.dart';
import '../utils.dart';

class LumioAvatar extends StatelessWidget {
  final Map<String, dynamic>? profile;
  final double size;
  final VoidCallback? onTap;

  const LumioAvatar({super.key, this.profile, this.size = 40, this.onTap});

  @override
  Widget build(BuildContext context) {
    final avatarUrl = profile?['avatar_url'] as String?;
    final username = profile?['username'] as String? ?? '';
    final name = profile?['name'] as String? ?? '';
    final color = AppColors.avatarColor(username);

    Widget avatar;
    if (avatarUrl != null && avatarUrl.isNotEmpty) {
      avatar = ClipOval(
        child: CachedNetworkImage(
          imageUrl: avatarUrl,
          width: size,
          height: size,
          fit: BoxFit.cover,
          placeholder: (_, __) => _fallback(color, name, size),
          errorWidget: (_, __, ___) => _fallback(color, name, size),
        ),
      );
    } else {
      avatar = _fallback(color, name, size);
    }

    if (onTap != null) {
      return GestureDetector(onTap: onTap, child: avatar);
    }
    return avatar;
  }

  Widget _fallback(Color color, String name, double size) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      alignment: Alignment.center,
      child: Text(
        initials(name),
        style: TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w700,
          fontSize: size * 0.35,
        ),
      ),
    );
  }
}
