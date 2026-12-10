import 'package:flutter/material.dart';

import '../../core/widgets/app_empty_state.dart';

/// Fallback page for unknown or removed deep links.
class UnknownRoutePage extends StatelessWidget {
  const UnknownRoutePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(),
      body: const AppEmptyState(
        title: 'Halaman tidak ditemukan',
        message: 'Tautan yang Anda buka tidak tersedia atau sudah dipindahkan.',
        icon: Icons.link_off_rounded,
      ),
    );
  }
}
