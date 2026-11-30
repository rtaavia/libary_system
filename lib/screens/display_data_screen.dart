import 'package:flutter/material.dart';
import '../db/database_helper.dart';

class DisplayDataScreen extends StatefulWidget {
  final String nim;

  const DisplayDataScreen({super.key, required this.nim});

  @override
  State<DisplayDataScreen> createState() => _DisplayDataScreenState();
}

class _DisplayDataScreenState extends State<DisplayDataScreen> {
  List<Map<String, dynamic>> _dataPeminjaman = [];
  bool _isLoading = true;

  final List<String> _bulanList = [
    '', 'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni',
    'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember'
  ];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    final data = await DatabaseHelper.instance.getPeminjamanByNim(widget.nim);
    setState(() {
      _dataPeminjaman = data;
      _isLoading = false;
    });
  }

  // ===== CEK KETERLAMBATAN & HITUNG DENDA =====
  Map<String, dynamic> _hitungStatusKeterlambatan(String tglPinjam, String jenisPinjam, String status) {
    if (status == 'Sudah Dikembalikan') {
      return {'terlambat': false, 'hari': 0, 'denda': 0};
    }

    try {
      final parts = tglPinjam.split(' ');
      if (parts.length == 3) {
        final day = int.parse(parts[0]);
        final bulanName = parts[1];
        final year = int.parse(parts[2]);
        final bulanIndex = _bulanList.indexOf(bulanName);

        if (bulanIndex > 0) {
          final now = DateTime.now();
          DateTime deadline;

          if (jenisPinjam == 'Baca di Tempat') {
            // Deadline: Hari yang sama pukul 16:30
            deadline = DateTime(year, bulanIndex, day, 16, 30);
          } else {
            // Deadline: 7 hari setelah pinjam pukul 16:30
            final batasTgl = DateTime(year, bulanIndex, day).add(const Duration(days: 7));
            deadline = DateTime(batasTgl.year, batasTgl.month, batasTgl.day, 16, 30);
          }

          if (now.isAfter(deadline)) {
            final selisih = now.difference(deadline);
            // Minimal 1 hari jika sudah melewati deadline
            final hariTerlambat = (selisih.inHours / 24).ceil().clamp(1, 999);
            // Denda Rp 2.000 / hari
            final totalDenda = hariTerlambat * 2000;

            return {
              'terlambat': true,
              'hari': hariTerlambat,
              'denda': totalDenda,
            };
          }
        }
      }
    } catch (_) {}

    return {'terlambat': false, 'hari': 0, 'denda': 0};
  }

  // ===== HITUNG BATAS KEMBALI =====
  String _hitungBatasKembali(String tglPinjam, String jenisPinjam) {
    if (jenisPinjam == 'Baca di Tempat') {
      return 'Hari ini (pkl 16:30 WIB)';
    }

    try {
      final parts = tglPinjam.split(' ');
      if (parts.length == 3) {
        final day = int.parse(parts[0]);
        final bulanName = parts[1];
        final year = int.parse(parts[2]);

        final bulanIndex = _bulanList.indexOf(bulanName);
        if (bulanIndex > 0) {
          final dt = DateTime(year, bulanIndex, day).add(const Duration(days: 7));
          return '${dt.day} ${_bulanList[dt.month]} ${dt.year}, pkl 16:30 WIB';
        }
      }
    } catch (_) {}

    return 'Maksimal 7 Hari (pkl 16:00 WIB)';
  }

  // ===== DIALOG KONFIRMASI KEMBALIKAN BUKU =====
  Future<void> _kembalikanBuku(int id, String judul, bool terlambat, int hari, int denda) async {
    final now = DateTime.now();
    final jamStr = '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')} WIB';
    final tglStr = '${now.day} ${_bulanList[now.month]} ${now.year}, $jamStr';

    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: terlambat ? const Color(0xFFFFEBEE) : const Color(0xFFE8F5E9),
                shape: BoxShape.circle,
              ),
              child: Icon(
                terlambat ? Icons.warning_amber_rounded : Icons.assignment_turned_in_rounded,
                color: terlambat ? const Color(0xFFC62828) : const Color(0xFF2E7D32),
                size: 36,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              terlambat ? 'Pengembalian Terlambat!' : 'Kembalikan Buku?',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: terlambat ? const Color(0xFFC62828) : Colors.black87,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'Apakah buku "$judul" sudah selesai dibaca dan diserahkan kembali ke petugas perpustakaan?',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 13, color: Colors.grey),
            ),
            if (terlambat) ...[
              const SizedBox(height: 14),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF3E0),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFFFB74D)),
                ),
                child: Column(
                  children: [
                    Text(
                      'Terlambat: $hari Hari',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFFE65100)),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Total Denda: Rp ${denda.toString().replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (m) => '${m[1]}.')}',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Color(0xFFC62828)),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      '*Harap bayar denda tunai kepada petugas perpus',
                      style: TextStyle(fontSize: 10, color: Colors.black54),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Belum', style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: terlambat ? const Color(0xFFC62828) : const Color(0xFF2E7D32),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            child: Text(terlambat ? 'Ya, Lunasi & Kembalikan' : 'Ya, Sudah Selesai!'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await DatabaseHelper.instance.kembalikanBuku(id, tglStr);
      _loadData();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Buku berhasil ditandai: SUDAH DIKEMBALIKAN!'),
          backgroundColor: Colors.green,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  // ===== DIALOG HAPUS DATA =====
  Future<void> _hapusData(int id, String nama) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: const BoxDecoration(color: Color(0xFFFFEBEE), shape: BoxShape.circle),
              child: const Icon(Icons.delete_forever_rounded, color: Color(0xFFC62828), size: 36),
            ),
            const SizedBox(height: 16),
            const Text('Hapus Data?',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            Text(
              'Data peminjaman atas nama $nama akan dihapus secara permanen. Tindakan ini tidak dapat dibatalkan.',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 13, color: Colors.grey),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal', style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFC62828),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text('Ya, Hapus!'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await DatabaseHelper.instance.deletePeminjaman(id);
      _loadData();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Data berhasil dihapus.'),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Color _chipColor(String kategori) {
    switch (kategori) {
      case 'Sains & Teknologi': return const Color(0xFF1565C0);
      case 'Ekonomi & Bisnis':  return const Color(0xFFF57F17);
      case 'Sastra & Humaniora': return const Color(0xFF6A1B9A);
      case 'Hukum & Politik':   return const Color(0xFFC62828);
      case 'Ilmu Kedokteran':   return const Color(0xFF2E7D32);
      default: return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    final totalDipinjam = _dataPeminjaman.where((d) => (d['status'] ?? 'Sedang Dipinjam') == 'Sedang Dipinjam').length;
    final totalSelesai = _dataPeminjaman.where((d) => (d['status'] ?? '') == 'Sudah Dikembalikan').length;
    final totalTerlambat = _dataPeminjaman.where((d) {
      final info = _hitungStatusKeterlambatan(d['tanggal_pinjam'], d['jenis_pinjam'], d['status'] ?? '');
      return info['terlambat'] == true;
    }).length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Daftar Peminjaman Buku',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        backgroundColor: const Color(0xFF1565C0),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.white),
            onPressed: _loadData,
          ),
        ],
      ),
      backgroundColor: const Color(0xFFEFF3FB),
      body: Column(
        children: [
          // Statistik strip
          Container(
            color: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Row(
              children: [
                _statItem('Total Riwayat', _dataPeminjaman.length.toString(), const Color(0xFF1565C0)),
                Container(width: 1, height: 36, color: Colors.grey.shade200),
                _statItem('Dipinjam', totalDipinjam.toString(), const Color(0xFFE65100)),
                Container(width: 1, height: 36, color: Colors.grey.shade200),
                _statItem('Terlambat', totalTerlambat.toString(), const Color(0xFFC62828)),
                Container(width: 1, height: 36, color: Colors.grey.shade200),
                _statItem('Kembali', totalSelesai.toString(), const Color(0xFF2E7D32)),
              ],
            ),
          ),

          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _dataPeminjaman.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.inbox_rounded, size: 72, color: Colors.grey.shade300),
                            const SizedBox(height: 12),
                            Text('Belum ada data peminjaman',
                                style: TextStyle(color: Colors.grey.shade500)),
                          ],
                        ),
                      )
                    : RefreshIndicator(
                        onRefresh: _loadData,
                        child: ListView.builder(
                          padding: const EdgeInsets.all(14),
                          itemCount: _dataPeminjaman.length,
                          itemBuilder: (context, index) {
                            return _buildCard(_dataPeminjaman[index]);
                          },
                        ),
                      ),
          ),
        ],
      ),
    );
  }

  Widget _statItem(String label, String value, Color color) => Expanded(
    child: Column(
      children: [
        Text(value, style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: color)),
        Text(label, style: const TextStyle(fontSize: 11, color: Colors.grey)),
      ],
    ),
  );

  Widget _buildCard(Map<String, dynamic> item) {
    final color = _chipColor(item['kategori_buku']);
    final isBawaPulang = item['jenis_pinjam'] == 'Bawa Pulang';
    final batasKembali = _hitungBatasKembali(item['tanggal_pinjam'], item['jenis_pinjam']);
    final status = item['status'] ?? 'Sedang Dipinjam';
    final isSelesai = status == 'Sudah Dikembalikan';
    final jamPinjam = item['jam_pinjam'] ?? '10:00 WIB';

    // Perhitungan keterlambatan & denda
    final infoTerlambat = _hitungStatusKeterlambatan(item['tanggal_pinjam'], item['jenis_pinjam'], status);
    final bool isTerlambat = infoTerlambat['terlambat'];
    final int hariTerlambat = infoTerlambat['hari'];
    final int totalDenda = infoTerlambat['denda'];

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border(
          left: BorderSide(
            color: isSelesai
                ? const Color(0xFF2E7D32)
                : (isTerlambat ? const Color(0xFFC62828) : color),
            width: 4,
          ),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 8,
            offset: const Offset(0, 3),
          )
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Baris Atas: Icon Buku, Judul, dan Status Badge
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: (isSelesai
                            ? const Color(0xFF2E7D32)
                            : (isTerlambat ? const Color(0xFFC62828) : color))
                        .withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    isSelesai
                        ? Icons.check_circle_rounded
                        : (isTerlambat ? Icons.warning_rounded : Icons.menu_book_rounded),
                    color: isSelesai
                        ? const Color(0xFF2E7D32)
                        : (isTerlambat ? const Color(0xFFC62828) : color),
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(item['judul_buku'],
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                          maxLines: 2, overflow: TextOverflow.ellipsis),
                      const SizedBox(height: 4),
                      Text('${item['nim_mahasiswa']} • ${item['nama_mahasiswa']}',
                          style: const TextStyle(fontSize: 12, color: Colors.grey)),
                    ],
                  ),
                ),
                // Status Badge
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: isSelesai
                        ? const Color(0xFFE8F5E9)
                        : (isTerlambat ? const Color(0xFFFFEBEE) : const Color(0xFFFFF3E0)),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: isSelesai
                          ? const Color(0xFF81C784)
                          : (isTerlambat ? const Color(0xFFEF9A9A) : const Color(0xFFFFB74D)),
                    ),
                  ),
                  child: Text(
                    isSelesai
                        ? 'Selesai'
                        : (isTerlambat ? '⚠️ Terlambat' : 'Dipinjam'),
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: isSelesai
                          ? const Color(0xFF2E7D32)
                          : (isTerlambat ? const Color(0xFFC62828) : const Color(0xFFE65100)),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),

            // Kategori Chips
            Wrap(
              spacing: 6, runSpacing: 4,
              children: [
                _chip(item['kategori_buku'], color),
                _chip(item['semester'], const Color(0xFFF57F17)),
                _chip(item['jenis_pinjam'], isBawaPulang ? const Color(0xFF1565C0) : const Color(0xFF00897B)),
              ],
            ),
            const Divider(height: 20),

            // Kotak Informasi Tanggal & Jam Peminjaman
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: isSelesai
                    ? const Color(0xFFF1F8E9)
                    : (isTerlambat
                        ? const Color(0xFFFFEBEE)
                        : (isBawaPulang ? const Color(0xFFFFF8E1) : const Color(0xFFE0F2F1))),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: isSelesai
                      ? const Color(0xFFC8E6C9)
                      : (isTerlambat
                          ? const Color(0xFFEF9A9A)
                          : (isBawaPulang ? const Color(0xFFFFE082) : const Color(0xFF80CBC4))),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.access_time_rounded, size: 13, color: Colors.grey),
                      const SizedBox(width: 6),
                      Text(
                        'Waktu Pinjam: ${item['tanggal_pinjam']}, pkl $jamPinjam',
                        style: const TextStyle(fontSize: 11, color: Colors.black87),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Icon(
                        isSelesai
                            ? Icons.verified_rounded
                            : (isTerlambat
                                ? Icons.warning_amber_rounded
                                : (isBawaPulang ? Icons.timelapse_rounded : Icons.place_rounded)),
                        size: 14,
                        color: isSelesai
                            ? const Color(0xFF2E7D32)
                            : (isTerlambat
                                ? const Color(0xFFC62828)
                                : (isBawaPulang ? const Color(0xFFE65100) : const Color(0xFF00796B))),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          isSelesai
                              ? 'Status: Sudah Dikembalikan (${item['tanggal_kembali'] ?? 'Selesai'})'
                              : 'Batas Kembali: $batasKembali',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: isSelesai
                                ? const Color(0xFF2E7D32)
                                : (isTerlambat
                                    ? const Color(0xFFC62828)
                                    : (isBawaPulang ? const Color(0xFFE65100) : const Color(0xFF00796B))),
                          ),
                        ),
                      ),
                    ],
                  ),

                  // Banner Keterlambatan dan Rincian Denda
                  if (isTerlambat) ...[
                    const Divider(height: 14, color: Color(0xFFFFCDD2)),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.error_outline_rounded, size: 13, color: Color(0xFFC62828)),
                            const SizedBox(width: 4),
                            Text(
                              'Terlambat: $hariTerlambat Hari',
                              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFFC62828)),
                            ),
                          ],
                        ),
                        Text(
                          'Denda: Rp ${totalDenda.toString().replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (m) => '${m[1]}.')}',
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFFC62828)),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 12),

            // Baris Tombol Aksi (Kembalikan Buku & Hapus)
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                if (!isSelesai) ...[
                  ElevatedButton.icon(
                    onPressed: () => _kembalikanBuku(
                      item['id'],
                      item['judul_buku'],
                      isTerlambat,
                      hariTerlambat,
                      totalDenda,
                    ),
                    icon: Icon(
                      isTerlambat ? Icons.payments_outlined : Icons.check_circle_outline,
                      size: 16,
                    ),
                    label: Text(
                      isTerlambat ? 'Kembalikan & Denda' : 'Kembalikan Buku',
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: isTerlambat ? const Color(0xFFC62828) : const Color(0xFF2E7D32),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      elevation: 1,
                    ),
                  ),
                  const SizedBox(width: 8),
                ] else ...[
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE8F5E9),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: const [
                        Icon(Icons.check_rounded, color: Color(0xFF2E7D32), size: 14),
                        SizedBox(width: 4),
                        Text('Selesai Dipinjam', style: TextStyle(fontSize: 11, color: Color(0xFF2E7D32), fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ),
                  const Spacer(),
                ],
                IconButton(
                  onPressed: () => _hapusData(item['id'], item['nama_mahasiswa']),
                  icon: const Icon(Icons.delete_outline_rounded, color: Color(0xFFC62828), size: 20),
                  style: IconButton.styleFrom(backgroundColor: const Color(0xFFFFEBEE)),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _chip(String label, Color color) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(
      color: color.withOpacity(0.1),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(label, style: TextStyle(fontSize: 10, color: color, fontWeight: FontWeight.w600)),
  );
}
