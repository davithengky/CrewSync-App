---
title: CrewSync UI UX Specification
version: 2.0
status: Development Specification
date: 10 December 2026
project: CrewSync
---

# CREWSYNC
# UI/UX DESIGN SPECIFICATION

## 1. DESIGN OVERVIEW

### 1.1 Design Concept

CrewSync menggunakan konsep modern workforce management application.

Desain harus memberikan kesan:

- Professional.
- Modern.
- Clean.
- Minimalist.
- Organized.
- Easy to use.
- Consistent.

Antarmuka dirancang untuk karyawan dan pengelola perusahaan
yang menggunakan aplikasi dalam aktivitas operasional sehari-hari.

### 1.2 Design Principles

1. Clarity: informasi harus mudah dipahami.
2. Consistency: seluruh halaman menggunakan sistem desain yang sama.
3. Efficiency: aktivitas utama dapat dilakukan dengan langkah minimal.
4. Accessibility: teks dan tombol mudah dibaca serta digunakan.
5. Feedback: setiap tindakan memberikan respons yang jelas.
6. Role-based: tampilan disesuaikan dengan kewenangan pengguna.

### 1.3 Target Platform

- Android smartphone.
- Flutter.
- Responsive layout.
- Portrait orientation sebagai prioritas.

Tablet layout dapat disiapkan sebagai pengembangan,
tetapi MVP difokuskan pada smartphone.

## 2. DESIGN SYSTEM

### 2.1 Color Palette

Gunakan warna utama navy dan biru untuk menciptakan
identitas aplikasi yang profesional.

Primary Colors:

| Token | HEX | Usage |
|---|---|---|
| Primary | #2563EB | Tombol utama, link, active state |
| Primary Dark | #1D4ED8 | Pressed state |
| Primary Light | #DBEAFE | Background elemen aktif |
| Navy | #0F172A | Heading dan elemen penting |
| White | #FFFFFF | Card dan background |

Neutral Colors:

| Token | HEX | Usage |
|---|---|---|
| Background | #F8FAFC | Background halaman |
| Surface | #FFFFFF | Card dan container |
| Border | #E2E8F0 | Garis pembatas |
| Text Primary | #0F172A | Teks utama |
| Text Secondary | #64748B | Teks sekunder |
| Text Muted | #94A3B8 | Placeholder dan metadata |

Semantic Colors:

| Token | HEX | Usage |
|---|---|---|
| Success | #16A34A | Berhasil, approved |
| Success Light | #DCFCE7 | Background success |
| Warning | #D97706 | Perhatian, pending |
| Warning Light | #FEF3C7 | Background warning |
| Danger | #DC2626 | Error, rejected |
| Danger Light | #FEE2E2 | Background danger |
| Info | #0284C7 | Informasi |
| Info Light | #E0F2FE | Background info |

Aturan:

- Jangan menggunakan warna berbeda untuk status yang sama.
- Warna merah hanya untuk error, rejected, atau tindakan berisiko.
- Warna hijau digunakan untuk keberhasilan atau status approved.
- Warna kuning/oranye digunakan untuk pending atau perhatian.
- Warna biru digunakan untuk informasi dan elemen aktif.

### 2.2 Typography

Gunakan font Inter.

| Style | Size | Weight |
|---|---:|---|
| Display | 28 px | Bold |
| Heading 1 | 24 px | Bold |
| Heading 2 | 20 px | SemiBold |
| Heading 3 | 18 px | SemiBold |
| Body Large | 16 px | Regular |
| Body | 14 px | Regular |
| Caption | 12 px | Regular |
| Button | 14 px | SemiBold |

Aturan:

- Gunakan heading untuk hierarki halaman.
- Hindari terlalu banyak variasi ukuran.
- Teks utama harus memiliki kontras yang baik.
- Jangan menggunakan font terlalu kecil untuk informasi penting.

### 2.3 Spacing System

Gunakan sistem kelipatan 4.

| Token | Value |
|---|---:|
| XS | 4 px |
| SM | 8 px |
| MD | 12 px |
| LG | 16 px |
| XL | 20 px |
| 2XL | 24 px |
| 3XL | 32 px |
| 4XL | 40 px |

Default:

- Horizontal page padding: 20 px.
- Card padding: 16 px.
- Section spacing: 24 px.
- Form field spacing: 16 px.
- Button height: 48–52 px.

### 2.4 Border Radius

| Component | Radius |
|---|---:|
| Small Button | 8 px |
| Input | 10 px |
| Card | 14 px |
| Large Card | 18 px |
| Bottom Sheet | 20 px |
| Dialog | 16 px |
| Badge | 999 px |

### 2.5 Shadow

Gunakan shadow secara ringan.

Card:
- Shadow sangat halus.
- Border tipis #E2E8F0.
- Background putih.

Jangan menggunakan shadow berlebihan pada seluruh elemen.

### 2.6 Iconography

Gunakan satu keluarga ikon yang konsisten.

Rekomendasi:
Material Symbols atau Lucide Icons.

Aturan:

- Gunakan ikon yang mudah dikenali.
- Jangan mencampur banyak gaya ikon.
- Ikon harus memiliki ukuran konsisten.
- Tombol ikon penting harus memiliki tooltip atau label yang jelas.

## 3. COMPONENT LIBRARY

Seluruh halaman harus menggunakan reusable components.

### 3.1 Buttons

Jenis:

Primary Button:
- Background Primary.
- Text White.
- Digunakan untuk tindakan utama.

Secondary Button:
- Background White.
- Border Border.
- Text Primary atau Navy.

Danger Button:
- Background Danger.
- Text White.

Text Button:
- Tanpa background.
- Digunakan untuk tindakan sekunder.

Button states:

- Default.
- Pressed.
- Disabled.
- Loading.

### 3.2 Input Fields

Komponen:

- Text Input.
- Email Input.
- Password Input.
- Phone Input.
- Date Picker.
- Time Picker.
- Dropdown.
- Search Field.
- Text Area.

Setiap input harus mendukung:

- Label.
- Placeholder.
- Validation message.
- Error state.
- Disabled state.
- Focus state.

### 3.3 Cards

Jenis:

- Summary Card.
- Employee Card.
- Schedule Card.
- Attendance Card.
- Task Card.
- Leave Card.
- Report Card.

Card harus memiliki:

- Padding konsisten.
- Border radius konsisten.
- Hierarki teks.
- Informasi utama yang jelas.
- Action jika diperlukan.

### 3.4 Status Badges

| Status | Color |
|---|---|
| Active | Success |
| Inactive | Neutral |
| Draft | Neutral |
| Published | Info |
| Pending | Warning |
| Approved | Success |
| Rejected | Danger |
| Cancelled | Danger |
| In Progress | Info |
| Submitted | Warning |
| Revision Requested | Warning |
| Completed | Success |
| Late | Danger |

### 3.5 Other Components

Buat reusable components untuk:

- AppBar.
- Bottom Navigation.
- Side Drawer jika diperlukan.
- Search Bar.
- Filter Chip.
- Date Filter.
- Empty State.
- Error State.
- Loading Skeleton.
- Confirmation Dialog.
- Bottom Sheet.
- Pagination.
- Calendar.
- Data Summary.
- Notification Item.
- Avatar.
- Profile Header.

## 4. APPLICATION NAVIGATION

CrewSync menggunakan navigasi yang menyesuaikan role.

### 4.1 Owner Navigation

Menu utama:

1. Dashboard.
2. Employees.
3. Schedules.
4. Attendance.
5. Reports.
6. Profile.

Fitur tambahan dapat diakses melalui menu More:

- Departments.
- Positions.
- Work Locations.
- Shifts.
- Tasks.
- Leave Management.
- Performance.
- User Management.
- Audit Logs.
- Company Settings.

### 4.2 HR/Admin Navigation

Menu utama:

1. Dashboard.
2. Employees.
3. Schedules.
4. Attendance.
5. Reports.
6. Profile.

Menu tambahan:

- Departments.
- Positions.
- Work Locations.
- Shifts.
- Leave Management.
- Notifications.

### 4.3 Supervisor Navigation

Menu utama:

1. Dashboard.
2. My Team.
3. Schedule.
4. Tasks.
5. Attendance.
6. Profile.

Menu tambahan:

- Task Reviews.
- Leave Approvals.
- Performance Reviews.

Menu persetujuan hanya ditampilkan jika Supervisor memiliki
kewenangan sebagai approver.

### 4.4 Employee Navigation

Bottom Navigation:

1. Home.
2. Schedule.
3. Attendance.
4. Tasks.
5. Profile.

Leave Request, Notifications, dan Performance dapat diakses
dari dashboard atau halaman profile/menu terkait.

### 4.5 Navigation Rules

- Pengguna hanya melihat menu yang sesuai role.
- Route harus dilindungi authentication guard.
- Route harus memeriksa role dan permission.
- Deep link tidak boleh melewati authorization backend.
- Setelah logout, pengguna diarahkan ke login.
- Setelah login, pengguna diarahkan ke dashboard sesuai role.

## 5. GLOBAL APPLICATION SCREENS

### 5.1 Splash Screen

Tujuan:
Menampilkan identitas CrewSync ketika aplikasi dibuka.

Komponen:
- CrewSync logo.
- Nama aplikasi.
- Loading indicator.

Behavior:
- Memeriksa authentication state.
- Memeriksa token.
- Mengarahkan user ke login atau dashboard.

### 5.2 Login Screen

Komponen:
- Logo CrewSync.
- Heading "Welcome Back".
- Deskripsi singkat.
- Email input.
- Password input.
- Show/hide password.
- Forgot Password.
- Login Button.

Validation:
- Email wajib.
- Format email valid.
- Password wajib.

Behavior:
- Tombol login menampilkan loading.
- Error kredensial ditampilkan secara jelas.
- Login berhasil diarahkan sesuai role.

### 5.3 Forgot Password

Komponen:
- Heading.
- Penjelasan.
- Email input.
- Submit button.
- Back to Login.

Behavior:
- Meminta reset password.
- Menampilkan feedback sesuai response API.

### 5.4 Profile Screen

Komponen:
- Avatar.
- Nama.
- Role.
- Employee Code jika tersedia.
- Email.
- Phone.
- Department.
- Position.
- Work Location.
- Edit Profile.
- Change Password.
- Logout.

## 6. OWNER DASHBOARD

### 6.1 Dashboard Overview

Tujuan:
Memberikan gambaran kondisi operasional perusahaan.

Layout:

1. Header.
2. Greeting.
3. Date information.
4. Summary cards.
5. Attendance overview.
6. Schedule overview.
7. Task overview.
8. Department summary.
9. Recent activities.

### 6.2 Summary Cards

Card yang ditampilkan:

- Total Employees.
- Present Today.
- Late Today.
- Active Tasks.

Setiap card menampilkan:
- Label.
- Angka utama.
- Ikon.
- Deskripsi singkat.

### 6.3 Attendance Overview

Menampilkan ringkasan:

- Present.
- Late.
- Absent.
- Incomplete.

Gunakan progress indicator atau chart sederhana.

### 6.4 Schedule Overview

Menampilkan:

- Jadwal hari ini.
- Total shift.
- Jadwal belum dipublikasikan.
- Jadwal dibatalkan jika relevan.

### 6.5 Recent Activities

Menampilkan aktivitas penting:

- Karyawan baru.
- Perubahan jadwal.
- Pengajuan cuti.
- Tugas baru.
- Aktivitas penting lainnya.

Data harus berasal dari backend.

## 7. HR DASHBOARD

Informasi:

- Total karyawan.
- Karyawan aktif.
- Jadwal hari ini.
- Jadwal draft.
- Pengajuan pending.
- Ringkasan kehadiran.

Quick Actions:

- Add Employee.
- Create Schedule.
- Manage Shift.
- View Attendance.
- Review Leave Requests.

## 8. SUPERVISOR DASHBOARD

Informasi:

- Total anggota tim.
- Hadir hari ini.
- Terlambat.
- Tugas aktif.
- Tugas menunggu review.
- Pengajuan menunggu persetujuan.

Quick Actions:

- Create Task.
- View Team.
- View Schedule.
- Review Tasks.
- View Attendance.

## 9. EMPLOYEE DASHBOARD

Dashboard Employee harus berfokus pada aktivitas harian.

### 9.1 Header

Menampilkan:
- Greeting.
- Nama karyawan.
- Avatar.
- Notification icon.

### 9.2 Today's Schedule Card

Informasi:

- Nama shift.
- Jam mulai.
- Jam selesai.
- Lokasi kerja.
- Status jadwal.

### 9.3 Attendance Card

Menampilkan:

- Status check-in.
- Jam check-in.
- Jam check-out.
- Tombol Check-in atau Check-out sesuai kondisi.

Tombol tidak boleh selalu aktif.
Status harus mengikuti data backend.

### 9.4 Task Summary

Menampilkan:
- Jumlah tugas aktif.
- Deadline terdekat.
- Tugas yang menunggu revisi.

### 9.5 Leave Summary

Menampilkan:
- Pengajuan pending.
- Pengajuan approved.
- Pengajuan rejected.

## 10. EMPLOYEE MANAGEMENT UI

### 10.1 Employee List

Komponen:

- Page title.
- Search bar.
- Filter department.
- Filter position.
- Filter status.
- Add Employee button.
- Employee list.

Employee card menampilkan:

- Avatar.
- Nama.
- Employee Code.
- Department.
- Position.
- Status.

Action:
- View Detail.
- Edit.
- Deactivate.

### 10.2 Employee Detail

Bagian:

1. Profile Header.
2. Personal Information.
3. Employment Information.
4. Department and Position.
5. Supervisor.
6. Work Location.
7. Employment Status.

### 10.3 Add Employee

Form:

- Full Name.
- Email.
- Phone.
- Employee Code.
- Department.
- Position.
- Work Location.
- Supervisor.
- Join Date.
- Account Role.

Aturan:
- Field wajib harus divalidasi.
- Employee Code harus unik.
- Email harus valid.
- Dropdown mengambil data dari API.

### 10.4 Edit Employee

Menggunakan form yang sama dengan Add Employee.

Tampilkan nilai lama sebagai initial value.

## 11. ORGANIZATION MANAGEMENT UI

### 11.1 Department

Menampilkan:
- Department Name.
- Description.
- Employee Count.
- Status.

Actions:
- Add.
- Edit.
- Deactivate.

### 11.2 Position

Menampilkan:
- Position Name.
- Description.
- Employee Count.
- Status.

### 11.3 Work Location

Menampilkan:
- Location Name.
- Address.
- Radius.
- Status.

Form:
- Location Name.
- Address.
- Latitude.
- Longitude.
- Attendance Radius.

Koordinat dapat dimasukkan secara manual pada MVP.
Integrasi pemilihan lokasi melalui peta dapat menjadi pengembangan.

## 12. SHIFT MANAGEMENT UI

### 12.1 Shift List

Menampilkan:

- Shift Name.
- Start Time.
- End Time.
- Break Duration.
- Grace Period.
- Status.

### 12.2 Create Shift

Form:

- Shift Name.
- Start Time.
- End Time.
- Break Duration.
- Grace Period.

Validation:
- Nama wajib.
- Waktu valid.
- Durasi istirahat tidak negatif.
- Grace period tidak negatif.

Shift malam harus dapat disimpan tanpa menganggap
jam selesai yang lebih kecil sebagai data tidak valid.

## 13. SCHEDULE MANAGEMENT UI

### 13.1 Schedule Calendar

Komponen:

- Page title.
- Date navigation.
- Calendar view.
- Employee filter.
- Location filter.
- Department filter.
- Schedule status filter.
- Create Schedule button.

View:
- Day.
- Week.
- Month.

MVP dapat memprioritaskan Week dan Month.

### 13.2 Schedule Card

Menampilkan:

- Nama karyawan.
- Shift.
- Lokasi.
- Jam mulai.
- Jam selesai.
- Status.

### 13.3 Create Schedule

Form:

- Employee.
- Shift.
- Work Location.
- Work Date.
- Start Time.
- End Time.
- Notes jika diperlukan.

Behavior:
- Data shift dapat digunakan untuk mengisi jam default.
- Jam dapat disesuaikan sesuai kebijakan.
- Backend melakukan validasi konflik.
- Hasil konflik ditampilkan dengan pesan jelas.

### 13.4 Schedule Detail

Menampilkan:
- Employee.
- Shift.
- Work Location.
- Work Date.
- Start At.
- End At.
- Status.
- Created By.
- Published At.
- History.

Actions:
- Edit.
- Publish.
- Cancel.

Action ditampilkan berdasarkan status dan permission.

## 14. ATTENDANCE UI

### 14.1 Employee Attendance Screen

Menampilkan:

- Today's Schedule.
- Work Location.
- Current attendance status.
- Check-in time.
- Check-out time.
- Check-in button.
- Check-out button.

### 14.2 Check-in Interaction

Alur:

1. Employee menekan Check-in.
2. Aplikasi meminta izin lokasi jika belum diberikan.
3. Aplikasi mengambil GPS.
4. Aplikasi menampilkan proses validasi.
5. Aplikasi mengirim koordinat ke backend.
6. Backend memvalidasi jadwal dan geofence.
7. Aplikasi menampilkan hasil.

UI harus menangani:

- Location permission denied.
- GPS disabled.
- Location unavailable.
- Low GPS accuracy.
- Outside geofence.
- No active schedule.
- Already checked in.
- Network error.
- Successful check-in.

Jangan hanya menampilkan pesan "Gagal".
Tampilkan alasan yang dapat dipahami pengguna.

### 14.3 Attendance History

Filter:
- Date range.
- Status.

List menampilkan:

- Date.
- Shift.
- Check-in.
- Check-out.
- Status.

### 14.4 Admin Attendance Monitoring

Menampilkan:
- Employee.
- Department.
- Work Location.
- Schedule.
- Check-in.
- Check-out.
- Status.

Filter:
- Date.
- Department.
- Location.
- Status.

Supervisor hanya melihat data timnya.

## 15. TASK MANAGEMENT UI

### 15.1 Task List

Filter:
- Status.
- Priority.
- Deadline.

Task card:
- Task Title.
- Priority.
- Deadline.
- Assignee.
- Status.

### 15.2 Create Task

Form:

- Title.
- Description.
- Priority.
- Due Date.
- Work Location.
- Assigned Employees.

Behavior:
- Supervisor hanya dapat memilih karyawan dalam cakupannya.
- Backend memvalidasi penerima tugas.

### 15.3 Employee Task Detail

Menampilkan:

- Task Title.
- Description.
- Priority.
- Deadline.
- Status.
- Instructions.
- Attachments.
- Comments.

Actions:
- Start Task.
- Upload Evidence.
- Submit Task.

### 15.4 Task Submission

Komponen:
- Upload file.
- Preview attachment.
- Description/notes.
- Submit button.

Behavior:
- Validasi ukuran file.
- Validasi format file.
- Loading ketika upload.
- Success feedback.
- Error feedback.

### 15.5 Task Review

Supervisor melihat:

- Task information.
- Employee.
- Submitted evidence.
- Submission time.
- Comments.

Actions:

- Approve.
- Request Revision.

Jika Request Revision dipilih, catatan revisi harus diisi.

## 16. LEAVE MANAGEMENT UI

### 16.1 Leave Request List

Menampilkan:

- Employee.
- Leave Type.
- Date Range.
- Submission Date.
- Status.

Filter:
- Status.
- Date range.
- Leave Type.

### 16.2 Create Leave Request

Form:

- Leave Type.
- Start Date.
- End Date.
- Reason.
- Attachment jika diperlukan.

Validation:
- Leave Type wajib.
- Tanggal valid.
- End Date tidak boleh sebelum Start Date.
- Reason wajib.
- Attachment mengikuti konfigurasi jenis izin.

### 16.3 Leave Detail

Menampilkan:

- Applicant.
- Leave Type.
- Date Range.
- Reason.
- Attachment.
- Status.
- Reviewer.
- Review Note.

### 16.4 Approval Interface

Approver dapat:

- Melihat detail.
- Approve.
- Reject.

Jika Reject dipilih, alasan penolakan harus tersedia.

## 17. PERFORMANCE UI

### 17.1 Performance Overview

Employee melihat:

- Review period.
- Attendance score.
- Task score.
- Supervisor score jika digunakan.
- Total score.
- Reviewer comments.

### 17.2 Supervisor Review

Supervisor dapat:

- Memilih employee.
- Menentukan periode.
- Melihat indikator.
- Mengisi nilai.
- Menambahkan komentar.
- Menyimpan review.

Rumus dan bobot penilaian harus mengikuti
konfigurasi bisnis yang telah ditetapkan.

Jangan membuat rumus penilaian secara acak.

## 18. REPORTING UI

### 18.1 Report Dashboard

Jenis laporan:

- Attendance Report.
- Schedule Report.
- Task Report.
- Leave Report.
- Performance Report.

### 18.2 Report Filters

Filter:

- Date Range.
- Department.
- Location.
- Employee.
- Status.

Filter harus menyesuaikan role dan permission.

### 18.3 Report Visualization

Gunakan visualisasi sederhana:

- Summary cards.
- Bar chart.
- Line chart.
- Donut chart.
- Data table.

Jangan menampilkan terlalu banyak chart dalam satu layar.

### 18.4 Report Data Table

Tabel harus:

- Memiliki heading yang jelas.
- Mendukung pagination.
- Mendukung sorting jika tersedia.
- Memiliki empty state.
- Memiliki loading state.

Export PDF/XLSX termasuk pengembangan lanjutan.

## 19. NOTIFICATION UI

### 19.1 Notification List

Menampilkan:

- Notification title.
- Message.
- Date.
- Read/unread status.

Jenis:

- Schedule.
- Attendance.
- Task.
- Leave.
- Performance.

### 19.2 Notification Interaction

- Pengguna dapat membuka notifikasi.
- Status read diperbarui.
- Notifikasi dapat mengarahkan ke halaman terkait.
- Pengguna hanya dapat membaca notifikasinya sendiri.

## 20. PROFILE UI

Menampilkan:

- Avatar.
- Full Name.
- Email.
- Phone.
- Role.
- Employee Code.
- Department.
- Position.
- Work Location.

Actions:

- Edit Profile.
- Change Password.
- Logout.

## 21. GLOBAL UI STATES

Setiap halaman wajib memiliki state yang sesuai.

### 21.1 Loading State

Gunakan:
- Circular progress.
- Skeleton card.
- Loading button.

Hindari layar kosong ketika request berlangsung.

### 21.2 Empty State

Contoh:

- Belum ada karyawan.
- Belum ada jadwal.
- Belum ada tugas.
- Belum ada pengajuan.
- Belum ada notifikasi.

Empty state dapat memiliki ilustrasi sederhana dan action
jika pengguna memiliki permission untuk membuat data.

### 21.3 Error State

Tampilkan:

- Pesan error.
- Tombol Retry jika relevan.

Jangan menampilkan stack trace atau detail server.

### 21.4 Success State

Gunakan:
- Success snackbar.
- Success message.
- Updated list/detail.

### 21.5 Offline State

Jika koneksi tidak tersedia:

- Tampilkan pesan koneksi.
- Jangan menganggap transaksi berhasil.
- Berikan opsi retry.
- Jangan menyimpan transaksi absensi sebagai sukses
  jika server belum mengonfirmasi.

### 21.6 Permission State

Untuk lokasi:

- Jelaskan alasan permission dibutuhkan.
- Berikan instruksi jika permission ditolak.
- Jangan memaksa pengguna memberikan permission tanpa penjelasan.

## 22. RESPONSIVE DESIGN

Prioritas utama adalah smartphone Android.

Aturan:

- Gunakan SafeArea.
- Hindari overflow.
- Gunakan SingleChildScrollView/ListView sesuai kebutuhan.
- Form tidak boleh tertutup keyboard.
- Tombol utama mudah dijangkau.
- Bottom navigation tidak menutupi konten.
- Gunakan layout adaptif untuk ukuran layar berbeda.
- Jangan menggunakan ukuran fixed yang menyebabkan
  tampilan rusak pada layar kecil.

Untuk tablet, layout dapat dikembangkan menjadi
dua kolom atau sidebar.

## 23. ACCESSIBILITY

- Kontras warna harus cukup.
- Ukuran tombol mudah disentuh.
- Icon penting memiliki label.
- Jangan menggunakan warna saja untuk membedakan status.
- Teks harus dapat dibaca.
- Form error harus memiliki penjelasan.
- Gunakan semantic label jika diperlukan.

## 24. DESIGN IMPLEMENTATION RULES

AI coding agent wajib:

1. Mengikuti color palette.
2. Mengikuti typography.
3. Mengikuti spacing system.
4. Menggunakan reusable components.
5. Tidak membuat warna berbeda tanpa alasan.
6. Tidak membuat style per halaman yang tidak konsisten.
7. Tidak menggunakan dummy data pada fitur yang sudah terintegrasi.
8. Menggunakan data API untuk dashboard dan list.
9. Membuat loading, empty, error, dan success state.
10. Mengikuti navigation berdasarkan role.
11. Menggunakan responsive layout.
12. Memastikan seluruh tombol memiliki fungsi.
13. Memastikan form memiliki validasi.
14. Tidak membuat halaman yang tidak ada dalam PRD
    tanpa persetujuan.
15. Memperbarui spesifikasi jika ada perubahan desain yang disetujui.

## 25. UI/UX ACCEPTANCE CRITERIA

Desain dianggap memenuhi spesifikasi apabila:

- Seluruh halaman menggunakan design system yang konsisten.
- Login dapat digunakan.
- Navigasi sesuai role.
- Dashboard sesuai role.
- Form memiliki validasi.
- List memiliki loading dan empty state.
- Detail menampilkan data yang benar.
- Tombol menjalankan fungsi yang sesuai.
- Status ditampilkan secara konsisten.
- Tampilan tidak mengalami overflow.
- UI dapat digunakan pada ukuran layar Android yang berbeda.
- Integrasi API tidak mengubah konsistensi desain.

## 26. FINAL DESIGN PRINCIPLE

CrewSync harus memiliki antarmuka yang profesional,
sederhana, dan mudah dipahami oleh pengguna operasional.

Desain tidak boleh mengorbankan kejelasan hanya demi tampilan visual.

Setiap halaman harus membantu pengguna menyelesaikan pekerjaan
dengan cepat, mengetahui status aktivitasnya, dan memahami
tindakan yang dapat dilakukan.