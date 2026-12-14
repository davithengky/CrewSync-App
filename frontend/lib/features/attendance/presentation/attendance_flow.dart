import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';

import '../../../app/config/app_config.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/models/models.dart';
import '../../../shared/widgets/app_widgets.dart';
import '../../../shared/widgets/dialogs.dart';
import '../../dashboard/data/dashboard_provider.dart';
import '../data/attendance_repository.dart';

/// Hanya untuk mode demo: mensimulasikan posisi perangkat agar geofence dapat diuji di emulator.
enum LocSim { inside, outside, lowAccuracy, device }

final locSimProvider = StateProvider<LocSim>((ref) => AppConfig.useMockApi ? LocSim.inside : LocSim.device);

class LocationFailure implements Exception {
  final String type;
  LocationFailure(this.type);
}

typedef Pos = ({double lat, double lng, double acc});

Future<Pos> _position(LocSim sim, Schedule s) async {
  final loc = s.location;
  if (sim != LocSim.device && loc != null) {
    await Future.delayed(const Duration(milliseconds: 700));
    switch (sim) {
      case LocSim.inside:
        return (lat: loc.lat + 0.00008, lng: loc.lng + 0.00005, acc: 12.5);
      case LocSim.outside:
        return (lat: loc.lat + 0.012, lng: loc.lng, acc: 10.0);
      case LocSim.lowAccuracy:
        return (lat: loc.lat, lng: loc.lng, acc: 120.0);
      case LocSim.device:
        break;
    }
  }
  if (!await Geolocator.isLocationServiceEnabled()) throw LocationFailure('service_disabled');
  var perm = await Geolocator.checkPermission();
  if (perm == LocationPermission.denied) perm = await Geolocator.requestPermission();
  if (perm == LocationPermission.denied) throw LocationFailure('denied');
  if (perm == LocationPermission.deniedForever) throw LocationFailure('denied_forever');
  try {
    final p = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high, timeLimit: const Duration(seconds: 20));
    return (lat: p.latitude, lng: p.longitude, acc: p.accuracy);
  } catch (_) {
    throw LocationFailure('unavailable');
  }
}

Future<void> runAttendanceFlow(BuildContext context, WidgetRef ref, Schedule s, {required bool checkIn}) async {
  final label = checkIn ? 'Check-in' : 'Check-out';
  final sim = AppConfig.useMockApi ? ref.read(locSimProvider) : LocSim.device;

  if (sim == LocSim.device) {
    final perm = await Geolocator.checkPermission();
    if (perm == LocationPermission.denied && context.mounted) {
      final ok = await confirmDialog(context,
          title: 'Izinkan akses lokasi',
          message: 'CrewSync memakai lokasi hanya saat Anda $label untuk memastikan Anda berada di lokasi kerja. Lokasi tidak dilacak terus-menerus.',
          confirmLabel: 'Lanjutkan');
      if (!ok) return;
    }
  }
  if (!context.mounted) return;
  final p = ProgressDialog.show(context, 'Mengambil lokasi GPS...');
  var closed = false;
  void close() {
    if (!closed) {
      closed = true;
      p.close();
    }
  }

  void retry() {
    if (context.mounted) runAttendanceFlow(context, ref, s, checkIn: checkIn);
  }

  try {
    final pos = await _position(sim, s);
    p.message.value = 'Memvalidasi jadwal dan lokasi...';
    final repo = ref.read(attendanceRepoProvider);
    final res = checkIn
        ? await repo.checkIn(s.id, pos.lat, pos.lng, pos.acc)
        : await repo.checkOut(s.id, pos.lat, pos.lng, pos.acc);
    close();
    ref.invalidate(todaySchedulesProvider);
    ref.invalidate(dashboardProvider);
    if (!context.mounted) return;
    final at = checkIn ? res.checkInAt : res.checkOutAt;
    await showResultSheet(
      context,
      success: true,
      title: '$label berhasil',
      message: '${s.location?.name ?? 'Lokasi kerja'} • ${Fmt.time(at)}',
      details: [
        const SizedBox(height: 14),
        Wrap(spacing: 8, runSpacing: 8, alignment: WrapAlignment.center, children: [
          StatusBadge(res.status),
          if (res.distance != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(color: AppColors.neutralLight, borderRadius: BorderRadius.circular(99)),
              child: Text('Jarak ${res.distance!.round()} m dari lokasi', style: AppText.caption),
            ),
        ]),
      ],
    );
  } on LocationFailure catch (e) {
    close();
    if (!context.mounted) return;
    final m = {
      'service_disabled': ['GPS tidak aktif', 'Aktifkan layanan lokasi (GPS) di pengaturan perangkat, lalu coba lagi.', Icons.location_disabled, 'Buka Pengaturan Lokasi'],
      'denied': ['Izin lokasi ditolak', 'Absensi membutuhkan lokasi untuk memastikan Anda berada di area kerja. Izinkan akses lokasi lalu coba lagi.', Icons.location_off, 'Coba lagi'],
      'denied_forever': ['Izin lokasi diblokir', 'Buka Pengaturan aplikasi > Izin > Lokasi, lalu pilih "Izinkan saat aplikasi digunakan".', Icons.location_off, 'Buka Pengaturan Aplikasi'],
      'unavailable': ['Lokasi tidak tersedia', 'Perangkat belum mendapatkan sinyal GPS. Pindah ke area terbuka lalu coba lagi.', Icons.gps_not_fixed, 'Coba lagi'],
    }[e.type]!;
    await showResultSheet(context, success: false, title: m[0] as String, message: m[1] as String, icon: m[2] as IconData, actionLabel: m[3] as String,
        onAction: () {
      if (e.type == 'service_disabled') {
        Geolocator.openLocationSettings();
      } else if (e.type == 'denied_forever') {
        Geolocator.openAppSettings();
      } else {
        retry();
      }
    });
  } on ApiException catch (e) {
    close();
    if (!context.mounted) return;
    IconData icon = Icons.error_outline;
    String title = '$label gagal';
    var canRetry = false;
    if (e.isOffline) {
      icon = Icons.wifi_off;
      title = 'Tidak ada koneksi';
      canRetry = true;
    } else {
      switch (e.code) {
        case 'outside_geofence':
          icon = Icons.wrong_location;
          title = 'Di luar area kerja';
          canRetry = true;
        case 'low_accuracy':
          icon = Icons.gps_not_fixed;
          title = 'Akurasi GPS rendah';
          canRetry = true;
        case 'already_checked_in':
        case 'already_checked_out':
          icon = Icons.info_outline;
          title = 'Sudah tercatat';
        case 'no_active_schedule':
          icon = Icons.event_busy;
          title = 'Tidak ada jadwal aktif';
        case 'too_early':
          icon = Icons.schedule;
          title = 'Belum waktunya';
        case 'schedule_ended':
          icon = Icons.event_busy;
          title = 'Jadwal sudah berakhir';
        case 'not_checked_in':
          icon = Icons.info_outline;
          title = 'Belum check-in';
      }
    }
    if (e.code == 'already_checked_in' || e.code == 'already_checked_out') {
      ref.invalidate(todaySchedulesProvider);
    }
    await showResultSheet(context,
        success: false,
        title: title,
        message: e.isOffline ? '${e.message}\nAbsensi belum tercatat di server.' : e.message,
        icon: icon,
        actionLabel: canRetry ? 'Coba lagi' : null,
        onAction: canRetry ? retry : null);
  } catch (_) {
    close();
    if (context.mounted) showSnack(context, 'Terjadi kesalahan tak terduga. Silakan coba lagi.', error: true);
  }
}
