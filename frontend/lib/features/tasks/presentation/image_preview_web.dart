import 'package:flutter/material.dart';

Widget buildPreviewImage(String path, {double? width, double? height, BoxFit fit = BoxFit.cover}) {
  return Image.network(
    path,
    width: width,
    height: height,
    fit: fit,
    errorBuilder: (_, __, ___) => const Icon(Icons.image),
  );
}

bool checkPreviewExists(String? path) {
  return path != null && path.isNotEmpty;
}
