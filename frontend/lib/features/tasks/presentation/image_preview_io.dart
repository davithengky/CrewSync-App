import 'dart:io';
import 'package:flutter/material.dart';

Widget buildPreviewImage(String path, {double? width, double? height, BoxFit fit = BoxFit.cover}) {
  return Image.file(File(path), width: width, height: height, fit: fit);
}

bool checkPreviewExists(String? path) {
  if (path == null) return false;
  try {
    return File(path).existsSync();
  } catch (_) {
    return false;
  }
}
