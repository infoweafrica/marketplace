import 'package:flutter/material.dart';

/// Drop-in replacement for Image.network with built-in error builder.
///
/// Usage: SafeNetworkImage(url, width: 100, height: 100, fit: BoxFit.cover)
class SafeNetworkImage extends StatelessWidget {
  const SafeNetworkImage(
    this.url, {
    super.key,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.fallbackIcon = Icons.image,
  });

  final String? url;
  final double? width;
  final double? height;
  final BoxFit? fit;
  final IconData? fallbackIcon;

  @override
  Widget build(BuildContext context) {
    if (url == null || url!.isEmpty) {
      return _fallback();
    }
    return Image.network(
      url!,
      width: width,
      height: height,
      fit: fit,
      errorBuilder: (_, __, ___) => _fallback(),
    );
  }

  Widget _fallback() {
    return Container(
      width: width,
      height: height,
      color: Colors.grey.shade200,
      child: Center(
        child: Icon(
          fallbackIcon,
          size: (height ?? 80) * 0.4,
          color: Colors.grey,
        ),
      ),
    );
  }
}
