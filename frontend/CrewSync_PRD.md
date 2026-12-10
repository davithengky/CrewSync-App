---
title: CrewSync Product Requirements Document
version: 2.0
status: Development Specification
date: 10 December 2026
project: CrewSync
---

# CREWSYNC
# PRODUCT REQUIREMENTS DOCUMENT (PRD)

## 1. PROJECT OVERVIEW

### 1.1 Product Description

CrewSync merupakan aplikasi Workforce Management System berbasis
Android yang dirancang untuk membantu perusahaan mengelola aktivitas
operasional karyawan dalam satu platform terintegrasi.

Aplikasi ini berfokus pada perusahaan yang memiliki karyawan dengan
sistem kerja shift, seperti retail, minimarket, restoran, kafe, gudang,
dan perusahaan jasa.

CrewSync menyediakan fitur pengelolaan karyawan, departemen, lokasi
kerja, jadwal shift, absensi digital berbasis GPS, pembagian tugas,
pengajuan izin/cuti, evaluasi kinerja, dashboard, dan laporan.

CrewSync menggunakan satu aplikasi Flutter untuk seluruh role.
Setiap pengguna memperoleh tampilan dan hak akses berdasarkan
role yang dimilikinya.

### 1.2 Product Vision

Menjadi platform pengelolaan tenaga kerja yang membantu perusahaan
mengatur jadwal, memantau kehadiran, mengelola pekerjaan, dan
mengevaluasi kinerja karyawan secara lebih terstruktur, transparan,
dan efisien.

### 1.3 Product Goals

1. Memusatkan informasi karyawan dalam satu sistem.
2. Mempermudah pengelolaan jadwal kerja dan shift.
3. Meningkatkan keteraturan pencatatan absensi.
4. Memastikan tugas operasional memiliki penanggung jawab.
5. Mempermudah proses pengajuan dan persetujuan izin/cuti.
6. Menyediakan informasi kinerja karyawan.
7. Menghasilkan laporan operasional berdasarkan data aktual.
8. Membatasi akses informasi sesuai kewenangan pengguna.

### 1.4 Target Users

Target utama CrewSync adalah:

- Pemilik usaha.
- HR atau administrator perusahaan.
- Supervisor atau team leader.
- Karyawan operasional.

### 1.5 Platform dan Teknologi

| Komponen | Teknologi |
|---|---|
| Platform | Android |
| Frontend | Flutter |
| State Management | Riverpod |
| Navigation | GoRouter |
| HTTP Client | Dio |
| Backend | Laravel REST API |
| Authentication | Laravel Sanctum |
| Database | MySQL |
| Local Environment | Laragon |
| Notification | Database Notification, FCM tahap lanjutan |

## 2. BUSINESS PROBLEM

### 2.1 Permasalahan

Pengelolaan tenaga kerja secara manual sering menimbulkan masalah:

1. Jadwal kerja tersebar di spreadsheet atau grup pesan.
2. Perubahan jadwal tidak selalu diterima karyawan.
3. Pencatatan absensi membutuhkan rekap manual.
4. Supervisor kesulitan memantau kehadiran tim.
5. Pembagian tugas tidak terdokumentasi dengan baik.
6. Progres penyelesaian tugas sulit dipantau.
7. Pengajuan izin/cuti tidak memiliki alur terpusat.
8. Evaluasi kinerja tidak didukung data operasional yang konsisten.

### 2.2 Proposed Solution

CrewSync mengintegrasikan proses tersebut melalui:

| Problem | CrewSync Solution |
|---|---|
| Jadwal tersebar | Kalender jadwal terpusat |
| Perubahan jadwal tidak tersampaikan | Publikasi dan notifikasi jadwal |
| Rekap absensi manual | Absensi digital GPS |
| Pengawasan kehadiran sulit | Dashboard kehadiran |
| Pembagian tugas tidak jelas | Task assignment |
| Progres tidak terpantau | Status dan verifikasi tugas |
| Pengajuan izin tidak terstruktur | Leave management |
| Evaluasi tidak konsisten | Performance review dan laporan |

## 3. USER ROLES AND PERMISSIONS

CrewSync menggunakan Role-Based Access Control (RBAC).

### 3.1 Owner / Super Admin

Owner merupakan pemilik perusahaan dan memiliki kewenangan
tertinggi dalam lingkungan perusahaan.

Hak akses:

- Melihat dashboard perusahaan.
- Mengelola pengaturan perusahaan.
- Mengelola akun HR/Admin.
- Melihat seluruh data karyawan.
- Mengelola departemen, jabatan, dan lokasi kerja.
- Mengelola shift dan jadwal.
- Memantau absensi.
- Memantau tugas.
- Melihat pengajuan izin/cuti.
- Melihat laporan kinerja.
- Melihat audit log.

### 3.2 HR / Admin

HR/Admin bertanggung jawab terhadap administrasi tenaga kerja.

Hak akses:

- Mengelola data karyawan.
- Mengelola departemen dan jabatan.
- Mengelola lokasi kerja.
- Mengelola master shift.
- Membuat dan mengubah jadwal.
- Mempublikasikan jadwal.
- Memantau absensi.
- Mengelola koreksi absensi.
- Memproses izin/cuti sesuai kebijakan.
- Melihat laporan operasional.
- Mengelola akun sesuai izin yang diberikan.

### 3.3 Supervisor / Team Leader

Supervisor bertanggung jawab terhadap pengawasan tim.

Hak akses:

- Melihat anggota tim yang berada dalam cakupannya.
- Melihat jadwal tim.
- Melihat kehadiran tim.
- Membuat tugas.
- Menetapkan tugas kepada anggota tim.
- Memantau progres tugas.
- Memeriksa bukti penyelesaian tugas.
- Menyetujui atau meminta revisi tugas.
- Melakukan evaluasi karyawan.
- Menyetujui izin/cuti apabila ditetapkan sebagai approver.

Supervisor tidak boleh melihat atau mengubah data tim lain
di luar kewenangannya.

### 3.4 Employee / Karyawan

Employee merupakan pengguna yang menjalankan aktivitas kerja.

Hak akses:

- Melihat dashboard pribadi.
- Melihat jadwal kerja.
- Melakukan check-in dan check-out.
- Melihat riwayat absensi sendiri.
- Melihat tugas yang diberikan.
- Memperbarui progres tugas.
- Mengunggah bukti penyelesaian tugas.
- Mengajukan izin/cuti.
- Melihat status pengajuan.
- Melihat ringkasan evaluasi pribadi.
- Mengelola profil pribadi.

Employee tidak dapat mengakses data karyawan lain.

## 4. PRODUCT SCOPE

### 4.1 MVP Features

Seluruh fitur berikut merupakan ruang lingkup utama MVP.

| Modul | Fitur |
|---|---|
| Authentication | Login, logout, profile, change password |
| User Management | Pengelolaan akun dan role |
| Employee Management | CRUD karyawan |
| Organization | Departemen dan jabatan |
| Work Location | Lokasi kerja dan geofence |
| Shift Management | Master shift |
| Schedule Management | Kalender dan pengelolaan jadwal |
| Attendance | Check-in, check-out, riwayat |
| Task Management | Pembuatan dan penugasan tugas |
| Task Verification | Submit, approve, revision |
| Leave Management | Pengajuan dan persetujuan izin/cuti |
| Dashboard | Dashboard berdasarkan role |
| Notification | Notifikasi dalam aplikasi |
| Reporting | Laporan operasional dasar |
| Audit Log | Pencatatan aktivitas penting |

### 4.2 Future Development

Fitur yang dapat ditambahkan setelah MVP stabil:

- Firebase Cloud Messaging.
- Export PDF dan Excel.
- Pertukaran shift.
- KPI yang dapat dikonfigurasi.
- Integrasi kalender eksternal.
- Multi-company.
- Analisis operasional lanjutan.
- Deteksi anomali absensi.

### 4.3 Out of Scope

Fitur berikut tidak termasuk MVP:

- Payroll dan perhitungan gaji.
- Slip gaji.
- Pajak dan BPJS.
- Face recognition.
- Fingerprint.
- Pelacakan lokasi secara terus-menerus.
- Rekrutmen.
- Penjadwalan otomatis menggunakan AI.
- Aplikasi web admin terpisah.

## 5. FUNCTIONAL REQUIREMENTS

Prioritas:
- P0: wajib tersedia pada MVP.
- P1: penting, dapat diselesaikan setelah alur inti.
- P2: pengembangan lanjutan.

### 5.1 Authentication

| ID | Requirement | Priority |
|---|---|---|
| AUTH-01 | Login menggunakan email dan password | P0 |
| AUTH-02 | Logout dan pencabutan token | P0 |
| AUTH-03 | Menampilkan profil pengguna | P0 |
| AUTH-04 | Mengubah password | P0 |
| AUTH-05 | Reset password | P1 |
| AUTH-06 | Akun dapat diaktifkan/nonaktifkan | P0 |
| AUTH-07 | Sistem menerapkan role dan permission | P0 |

Acceptance Criteria:

- Pengguna dengan kredensial benar dapat login.
- Password salah menghasilkan pesan kesalahan.
- Akun nonaktif tidak dapat login.
- Token tidak valid tidak dapat mengakses endpoint terlindungi.
- Logout mencabut token aktif.
- Pengguna tidak dapat mengubah role sendiri.

### 5.2 Employee Management

| ID | Requirement | Priority |
|---|---|---|
| EMP-01 | Menambahkan karyawan | P0 |
| EMP-02 | Mengubah data karyawan | P0 |
| EMP-03 | Melihat detail karyawan | P0 |
| EMP-04 | Menonaktifkan karyawan | P0 |
| EMP-05 | Mengelola departemen | P0 |
| EMP-06 | Mengelola jabatan | P0 |
| EMP-07 | Menetapkan supervisor | P0 |
| EMP-08 | Mencari dan memfilter karyawan | P1 |

Data karyawan minimal:

- Employee ID.
- Employee Code.
- Nama lengkap.
- Email.
- Nomor telepon.
- Departemen.
- Jabatan.
- Lokasi kerja.
- Supervisor.
- Tanggal bergabung.
- Status karyawan.

Aturan:

- Employee Code unik dalam perusahaan.
- Email akun harus unik.
- Karyawan nonaktif tidak boleh memperoleh jadwal baru.
- Riwayat transaksi karyawan tidak boleh dihapus hanya karena
  statusnya nonaktif.

### 5.3 Work Location Management

Data lokasi kerja:

- Nama lokasi.
- Alamat.
- Latitude.
- Longitude.
- Attendance radius.
- Status aktif.

Aturan:

- Koordinat harus valid.
- Radius harus bernilai positif.
- Lokasi nonaktif tidak dapat digunakan untuk jadwal baru.
- Geofence digunakan ketika melakukan absensi.

### 5.4 Shift Management

HR/Admin dapat membuat master shift.

Data shift:

- Nama shift.
- Jam mulai.
- Jam selesai.
- Durasi istirahat.
- Grace period keterlambatan.
- Status aktif.

Contoh:

| Shift | Start | End |
|---|---|---|
| Morning | 08:00 | 16:00 |
| Afternoon | 14:00 | 22:00 |
| Night | 22:00 | 06:00 |

Aturan:

- Shift dapat melewati tengah malam.
- Waktu aktual jadwal disimpan sebagai datetime.
- Shift tidak aktif tidak dapat digunakan untuk jadwal baru.

### 5.5 Schedule Management

HR/Admin dapat:

- Membuat jadwal.
- Mengubah jadwal.
- Menghapus draft jadwal.
- Melihat kalender jadwal.
- Mempublikasikan jadwal.
- Membatalkan jadwal.
- Melihat histori perubahan.

Data jadwal:

- Employee.
- Shift.
- Work Location.
- Work Date.
- Start At.
- End At.
- Status.
- Created By.

Status jadwal:

- draft
- published
- cancelled
- completed

Aturan:

1. Jadwal harus memiliki karyawan, shift, lokasi, dan periode.
2. Karyawan tidak boleh memiliki jadwal yang overlap.
3. Jadwal draft belum menjadi jadwal resmi.
4. Jadwal published dapat dilihat karyawan.
5. Perubahan jadwal harus dicatat.
6. Karyawan terdampak harus menerima informasi perubahan.
7. Jadwal yang sudah memiliki transaksi absensi tidak boleh
   dihapus sembarangan.

Acceptance Criteria:

- Jadwal overlap ditolak backend.
- Karyawan hanya dapat melihat jadwal miliknya.
- Supervisor hanya dapat melihat jadwal timnya.
- Perubahan jadwal menghasilkan histori.

### 5.6 Attendance Management

Fitur:

- Check-in.
- Check-out.
- GPS validation.
- Geofence validation.
- Attendance history.
- Late detection.
- Attendance monitoring.
- Attendance correction.

Data absensi:

- Employee.
- Schedule.
- Check-in timestamp.
- Check-in latitude/longitude.
- Check-in accuracy.
- Check-out timestamp.
- Check-out latitude/longitude.
- Check-out accuracy.
- Attendance status.

Aturan:

1. Waktu resmi berasal dari server.
2. Check-in harus terhubung dengan jadwal yang valid.
3. Check-in hanya dapat dilakukan satu kali untuk satu jadwal.
4. Check-out hanya dapat dilakukan setelah check-in.
5. Jarak GPS dihitung backend.
6. Check-in di luar radius ditolak.
7. Accuracy GPS harus memenuhi konfigurasi perusahaan.
8. Keterlambatan dihitung menggunakan grace period.
9. Shift lintas tengah malam tetap menggunakan schedule_id yang sama.
10. Retry request tidak boleh membuat absensi ganda.

Status absensi:

- present
- late
- absent
- incomplete
- corrected

Acceptance Criteria:

- Check-in di dalam geofence berhasil.
- Check-in di luar geofence ditolak.
- Check-out tanpa check-in ditolak.
- Waktu perangkat tidak digunakan sebagai waktu resmi.
- Riwayat absensi hanya dapat dilihat pemiliknya,
  kecuali role yang berwenang.

### 5.7 Task Management

Supervisor dapat membuat tugas dan menetapkan penerima.

Data tugas:

- Judul.
- Deskripsi.
- Prioritas.
- Deadline.
- Lokasi kerja.
- Pembuat.
- Penerima tugas.

Prioritas:

- low
- medium
- high
- urgent

Status assignment:

- todo
- in_progress
- submitted
- revision_requested
- approved

Alur:

1. Supervisor membuat tugas.
2. Supervisor memilih karyawan.
3. Sistem memvalidasi cakupan tim.
4. Karyawan menerima tugas.
5. Karyawan memulai tugas.
6. Karyawan mengunggah bukti.
7. Karyawan mengirim tugas.
8. Supervisor memeriksa hasil.
9. Supervisor menyetujui atau meminta revisi.

Aturan:

- Karyawan hanya dapat memperbarui assignment miliknya.
- Supervisor hanya dapat memeriksa assignment dalam cakupannya.
- Bukti tugas harus melalui validasi file.
- Setiap perubahan status dicatat.
- Tugas yang direvisi dapat dikirim ulang.

### 5.8 Leave Management

Jenis pengajuan:

- Cuti.
- Izin.
- Sakit.
- Keperluan pribadi.

Jenis dan kebijakan dapat dikonfigurasi perusahaan.

Data pengajuan:

- Employee.
- Leave Type.
- Start Date.
- End Date.
- Reason.
- Attachment.
- Status.
- Reviewer.
- Review Note.

Status:

- pending
- approved
- rejected
- cancelled

Aturan:

- Tanggal akhir tidak boleh sebelum tanggal mulai.
- Pengajuan harus dimiliki oleh pemohon.
- Hanya approver yang berwenang dapat menyetujui.
- Keputusan harus menyimpan waktu dan reviewer.
- Pengajuan yang disetujui ditampilkan pada informasi ketidakhadiran.
- Kebijakan bentrok dengan jadwal harus ditangani backend.

### 5.9 Performance Management

MVP menyediakan ringkasan evaluasi berdasarkan data operasional.

Indikator yang dapat digunakan:

- Kehadiran.
- Ketepatan waktu.
- Penyelesaian tugas.
- Hasil review supervisor.

Performance review minimal menyimpan:

- Employee.
- Reviewer.
- Periode.
- Nilai tiap indikator.
- Total score.
- Komentar.
- Status.

Catatan:

Rumus penilaian harus ditetapkan sebelum implementasi final.
Jangan membuat bobot penilaian secara diam-diam.

### 5.10 Dashboard

Owner:
- Total karyawan aktif.
- Ringkasan kehadiran.
- Jumlah keterlambatan.
- Jadwal hari ini.
- Tugas aktif.
- Ringkasan per departemen/lokasi.

HR/Admin:
- Total karyawan.
- Jadwal draft.
- Pengajuan pending.
- Ringkasan absensi.
- Data karyawan.

Supervisor:
- Jumlah anggota tim.
- Kehadiran tim.
- Tugas aktif.
- Tugas menunggu review.
- Ringkasan pekerjaan tim.

Employee:
- Jadwal hari ini.
- Status absensi.
- Tugas aktif.
- Pengajuan izin.
- Ringkasan performa pribadi.

### 5.11 Notification

Jenis notifikasi:

- Jadwal baru.
- Perubahan jadwal.
- Pembatalan jadwal.
- Tugas baru.
- Deadline tugas.
- Tugas diminta revisi.
- Tugas disetujui.
- Pengajuan izin disetujui.
- Pengajuan izin ditolak.

MVP menggunakan notifikasi dalam aplikasi.
Push notification dapat ditambahkan menggunakan FCM.

### 5.12 Reporting

Laporan MVP:

- Attendance Report.
- Schedule Report.
- Task Report.
- Leave Report.
- Performance Summary.

Laporan harus memiliki filter periode dan cakupan akses.
Data laporan harus dihitung dari transaksi aktual.

## 6. BUSINESS RULES

### 6.1 Company Scope

MVP hanya menjalankan satu perusahaan.

Namun, tabel utama tetap memiliki company_id untuk
mempermudah pengembangan multi-company.

### 6.2 Schedule Conflict

Dua jadwal dianggap overlap jika:

existing.start_at < new.end_at
AND
existing.end_at > new.start_at

Jadwal yang overlap untuk karyawan yang sama harus ditolak.

### 6.3 Overnight Shift

Contoh:

Work Date: 10 Desember 2026
Start At: 10 Desember 2026 22:00
End At: 11 Desember 2026 06:00

Work Date menunjukkan tanggal dimulainya shift.

### 6.4 Attendance Grace Period

Karyawan dinyatakan terlambat apabila:

check_in_at > scheduled_start + grace_period_minutes

Perhitungan menggunakan waktu server.

### 6.5 Geofence

Backend menghitung jarak antara koordinat perangkat
dan koordinat lokasi kerja menggunakan Haversine.

Absensi ditolak apabila jarak melebihi radius yang diizinkan
atau akurasi GPS tidak memenuhi konfigurasi.

### 6.6 Data Access

- Owner dapat mengakses seluruh data perusahaan.
- HR/Admin mengakses data sesuai permission.
- Supervisor mengakses data tim yang menjadi tanggung jawabnya.
- Employee hanya mengakses data pribadi.

## 7. NON-FUNCTIONAL REQUIREMENTS

### 7.1 Security

- Password menggunakan hashing.
- Authentication menggunakan Sanctum.
- Authorization dilakukan backend.
- Token disimpan dalam secure storage.
- Endpoint sensitif menggunakan rate limiting.
- File upload divalidasi.
- Data tidak boleh bocor lintas pengguna.

### 7.2 Performance

- List menggunakan pagination.
- Query menggunakan indexing yang sesuai.
- Dashboard menggunakan query agregasi efisien.
- File upload tidak boleh memblokir proses lain secara berlebihan.

### 7.3 Reliability

- Transaksi penting menggunakan database transaction.
- Request absensi harus aman terhadap retry.
- Error ditampilkan dengan pesan yang dapat dipahami.
- Data transaksi historis tidak dihapus sembarangan.

### 7.4 Usability

- Navigasi konsisten.
- Tampilan mengikuti role.
- Form memiliki validasi.
- Status memiliki label yang jelas.
- Loading, empty, error, dan success state tersedia.

### 7.5 Maintainability

- Kode Flutter dibagi berdasarkan feature.
- Backend menggunakan pemisahan Controller, Service,
  Model, Request, Policy, dan Resource.
- API menggunakan versi `/api/v1`.
- Konfigurasi tidak di-hardcode.

## 8. USER FLOWS

### 8.1 HR Membuat Jadwal

Login
-> Dashboard HR
-> Schedule Management
-> Create Schedule
-> Select Employee
-> Select Shift
-> Select Work Location
-> Set Date
-> Validate Conflict
-> Save Draft
-> Publish
-> Notification to Employee

### 8.2 Employee Melakukan Absensi

Login
-> Employee Dashboard
-> Attendance
-> Request Location Permission
-> Get GPS
-> Check Geofence
-> Check-in
-> Backend Validation
-> Save Attendance
-> Display Success

Check-out menggunakan alur yang sama,
tetapi hanya dapat dilakukan setelah check-in.

### 8.3 Supervisor Mengelola Tugas

Login
-> Supervisor Dashboard
-> Task Management
-> Create Task
-> Assign Employee
-> Publish Task
-> Employee Receives Task
-> Employee Starts Task
-> Upload Evidence
-> Submit Task
-> Supervisor Review
-> Approve or Request Revision

### 8.4 Employee Mengajukan Cuti

Login
-> Leave Management
-> Create Request
-> Select Leave Type
-> Set Date
-> Enter Reason
-> Submit
-> Approver Review
-> Approved or Rejected
-> Employee Receives Result

## 9. ACCEPTANCE CRITERIA MVP

MVP dianggap memenuhi kebutuhan apabila:

1. Semua role dapat login menggunakan akun masing-masing.
2. Menu dan data menyesuaikan role.
3. Owner dan HR dapat mengelola karyawan.
4. HR dapat membuat shift dan jadwal.
5. Sistem menolak jadwal overlap.
6. Employee dapat melihat jadwal pribadi.
7. Employee dapat melakukan absensi sesuai geofence.
8. Waktu absensi berasal dari server.
9. Supervisor dapat membuat dan membagikan tugas.
10. Employee dapat mengirim bukti tugas.
11. Supervisor dapat approve atau request revision.
12. Employee dapat mengajukan izin/cuti.
13. Approver dapat memproses pengajuan.
14. Dashboard menampilkan data sesuai role.
15. Laporan menggunakan data aktual.
16. Pengguna tidak dapat mengakses data di luar kewenangannya.
17. Aktivitas penting tercatat dalam audit log.

## 10. IMPLEMENTATION PRIORITY

Urutan pembangunan:

Phase 1 - Foundation
- Project setup.
- Database.
- Authentication.
- Role and permission.
- Profile.

Phase 2 - Organization
- Department.
- Position.
- Work location.
- Employee management.

Phase 3 - Scheduling
- Shift management.
- Schedule management.
- Conflict validation.
- Schedule calendar.

Phase 4 - Attendance
- GPS permission.
- Geofence.
- Check-in.
- Check-out.
- Attendance history.

Phase 5 - Task Management
- Task creation.
- Assignment.
- Evidence upload.
- Review workflow.

Phase 6 - Leave Management
- Leave types.
- Leave request.
- Approval workflow.

Phase 7 - Dashboard and Reporting
- Dashboard per role.
- Attendance report.
- Task report.
- Leave report.

Phase 8 - Stabilization
- Testing.
- Security review.
- Bug fixing.
- Deployment.

## 11. AI AGENT IMPLEMENTATION RULES

AI coding agent wajib mengikuti aturan berikut:

1. Baca seluruh dokumen CrewSync sebelum menulis kode.
2. Jangan mengubah teknologi utama tanpa persetujuan.
3. Jangan menambahkan fitur di luar MVP tanpa persetujuan.
4. Jangan membuat endpoint yang tidak memiliki kebutuhan jelas.
5. Jangan membuat database field yang bertentangan dengan System Design.
6. Backend merupakan sumber kebenaran untuk permission dan business rules.
7. Jangan menggunakan data dummy sebagai pengganti integrasi API
   pada fitur yang sudah masuk tahap integrasi.
8. Jangan menyimpan token secara tidak aman.
9. Jangan menggunakan waktu perangkat sebagai waktu absensi resmi.
10. Jangan menghapus data transaksi historis secara permanen.
11. Setiap fitur harus memiliki loading, error, empty, dan success state.
12. Setiap implementasi harus disertai pengujian yang relevan.
13. Jangan menganggap fitur selesai sebelum acceptance criteria terpenuhi.
14. Jika terdapat konflik antardokumen, hentikan bagian terkait dan
    laporkan konflik sebelum mengubah rancangan.

## 12. DEFINITION OF DONE

Fitur dianggap selesai jika:

- UI telah dibuat.
- API telah terintegrasi.
- Validasi frontend dan backend tersedia.
- Permission telah diuji.
- Loading dan error state tersedia.
- Tidak ada error kritis.
- Test terkait berhasil.
- Dokumentasi endpoint diperbarui.
- Acceptance criteria terpenuhi.

## 13. FINAL PRODUCT PRINCIPLE

CrewSync harus dibangun sebagai aplikasi operasional yang konsisten,
aman, mudah digunakan, dan dapat dikembangkan.

Prioritas utama bukan banyaknya fitur, melainkan alur kerja inti
yang berjalan dengan benar dari frontend, backend, database,
hingga laporan.