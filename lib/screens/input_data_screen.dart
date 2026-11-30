import 'package:flutter/material.dart';
import '../db/database_helper.dart';

class InputDataScreen extends StatefulWidget {
  final String nim;
  final String nama;

  const InputDataScreen({
    super.key,
    this.nim = 'A22.2025.03094',
    this.nama = 'Oktavia Ramadhani',
  });

  @override
  State<InputDataScreen> createState() => _InputDataScreenState();
}

class _InputDataScreenState extends State<InputDataScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nimController;
  late final TextEditingController _namaController;
  final _judulController = TextEditingController();

  String? _selectedKategori;
  String? _selectedSemester;
  String _selectedJenis = 'Bawa Pulang';
  DateTime? _selectedTanggal;

  // Cek apakah sekarang sudah melewati jam 16:30 WIB
  bool get _isPerpusTutup {
    final now = DateTime.now();
    return now.hour > 16 || (now.hour == 16 && now.minute >= 30);
  }

  // Jam saat ini sebagai string untuk ditampilkan
  String get _jamSekarang {
    final now = DateTime.now();
    return '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')} WIB';
  }

  final List<String> _kategoriList = [
    'Sains & Teknologi',
    'Ekonomi & Bisnis',
    'Sastra & Humaniora',
    'Hukum & Politik',
    'Ilmu Kedokteran',
  ];

  final List<String> _semesterList = [
    'Semester 1', 'Semester 2', 'Semester 3', 'Semester 4',
    'Semester 5', 'Semester 6', 'Semester 7', 'Semester 8',
  ];

  final List<String> _bulanList = [
    '', 'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni',
    'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember'
  ];

  @override
  void initState() {
    super.initState();
    _nimController = TextEditingController(text: widget.nim);
    _namaController = TextEditingController(text: widget.nama);
    _selectedTanggal = DateTime.now(); // Default hari ini
  }

  @override
  void dispose() {
    _nimController.dispose();
    _namaController.dispose();
    _judulController.dispose();
    super.dispose();
  }

  String _formatTanggal(DateTime dt) {
    return '${dt.day} ${_bulanList[dt.month]} ${dt.year}';
  }

  Future<void> _pickTanggal() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedTanggal ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: const ColorScheme.light(primary: Color(0xFF1565C0)),
        ),
        child: child!,
      ),
    );
    if (picked != null) setState(() => _selectedTanggal = picked);
  }

  Future<void> _simpanData() async {
    if (_formKey.currentState!.validate()) {
      if (_selectedTanggal == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Tanggal pinjam wajib dipilih!'),
            backgroundColor: Colors.orange,
            behavior: SnackBarBehavior.floating,
          ),
        );
        return;
      }

      // ===== CEK: Perpustakaan tutup jam 16:30 - semua peminjaman ditolak =====
      if (_isPerpusTutup) {
        showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: const BoxDecoration(
                    color: Color(0xFFFFEBEE),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.store_mall_directory_rounded, color: Color(0xFFC62828), size: 40),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Perpustakaan Sudah Tutup!',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFFC62828)),
                ),
                const SizedBox(height: 10),
                Text(
                  'Jam sekarang sudah pukul $_jamSekarang.\n\n'
                  'Perpustakaan beroperasi setiap hari sampai pukul 16:30 WIB.\n\n'
                  'Silakan datang kembali besok untuk meminjam buku.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 13, color: Colors.black87, height: 1.5),
                ),
              ],
            ),
            actions: [
              ElevatedButton(
                onPressed: () => Navigator.pop(ctx),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFC62828),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  minimumSize: const Size(double.infinity, 44),
                ),
                child: const Text('Mengerti'),
              ),
            ],
          ),
        );
        return;
      }

      try {
        final now = DateTime.now();
        final jamPinjam = '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')} WIB';

        final data = {
          'nim_mahasiswa'  : _nimController.text.trim(),
          'nama_mahasiswa' : _namaController.text.trim(),
          'judul_buku'     : _judulController.text.trim(),
          'kategori_buku'  : _selectedKategori!,
          'semester'       : _selectedSemester!,
          'jenis_pinjam'   : _selectedJenis,
          'tanggal_pinjam' : _formatTanggal(_selectedTanggal!),
          'jam_pinjam'     : jamPinjam,
          'status'         : 'Sedang Dipinjam',
          'tanggal_kembali': null,
        };

        await DatabaseHelper.instance.insertPeminjaman(data);

        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Data peminjaman berhasil disimpan!'),
            backgroundColor: Colors.green,
            behavior: SnackBarBehavior.floating,
          ),
        );

        // Reset data buku
        _formKey.currentState!.reset();
        _nimController.text = widget.nim;
        _namaController.text = widget.nama;
        _judulController.clear();
        setState(() {
          _selectedKategori = null;
          _selectedSemester = null;
          _selectedJenis = 'Bawa Pulang';
          _selectedTanggal = DateTime.now();
        });
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${e.toString()}'),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  Widget _sectionLabel(String title) => Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    margin: const EdgeInsets.only(bottom: 12),
    decoration: BoxDecoration(
      color: const Color(0xFFE8F0FE),
      borderRadius: BorderRadius.circular(6),
      border: const Border(left: BorderSide(color: Color(0xFF1565C0), width: 4)),
    ),
    child: Text(title,
        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold,
            color: Color(0xFF1565C0), letterSpacing: 0.5)),
  );

  Widget _fieldLabel(String label) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Text(label,
        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF333333))),
  );

  @override
  Widget build(BuildContext context) {
    // Hitung tanggal batas pengembalian
    final tglPinjam = _selectedTanggal ?? DateTime.now();
    final tglBatas = tglPinjam.add(const Duration(days: 7));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Input Peminjaman Buku',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        backgroundColor: const Color(0xFF1565C0),
        actions: const [Padding(padding: EdgeInsets.only(right: 12),
            child: Icon(Icons.book_outlined, color: Colors.white))],
      ),
      backgroundColor: const Color(0xFFEFF3FB),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(14),
        child: Form(
          key: _formKey,
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.07),
                  blurRadius: 10, offset: const Offset(0, 4))],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _sectionLabel('DATA MAHASISWA PEMINJAM (TERVERIFIKASI)'),

                _fieldLabel('NIM Mahasiswa'),
                TextFormField(
                  controller: _nimController,
                  readOnly: true,
                  style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF1E293B)),
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.badge_outlined, color: Color(0xFF1565C0)),
                    suffixIcon: const Tooltip(
                      message: 'Terisi otomatis dari akun login',
                      child: Icon(Icons.lock_outline_rounded, color: Colors.grey, size: 20),
                    ),
                    filled: true,
                    fillColor: const Color(0xFFF1F5F9),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                  ),
                ),
                const SizedBox(height: 14),

                _fieldLabel('Nama Lengkap Peminjam'),
                TextFormField(
                  controller: _namaController,
                  readOnly: true,
                  style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF1E293B)),
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.person_outline, color: Color(0xFF1565C0)),
                    suffixIcon: const Tooltip(
                      message: 'Terisi otomatis dari akun login',
                      child: Icon(Icons.check_circle_rounded, color: Colors.green, size: 20),
                    ),
                    filled: true,
                    fillColor: const Color(0xFFF1F5F9),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                  ),
                ),
                const SizedBox(height: 20),

                _sectionLabel('DATA BUKU YANG INGIN DIPINJAM'),

                _fieldLabel('Judul Buku *'),
                TextFormField(
                  controller: _judulController,
                  decoration: InputDecoration(
                    hintText: 'Masukkan judul buku',
                    prefixIcon: const Icon(Icons.menu_book_outlined, color: Color(0xFF1565C0)),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: const BorderSide(color: Color(0xFF1565C0), width: 2),
                    ),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                  ),
                  validator: (v) => v!.isEmpty ? 'Judul buku wajib diisi' : null,
                ),
                const SizedBox(height: 14),

                _fieldLabel('Kategori Buku *'),
                DropdownButtonFormField<String>(
                  value: _selectedKategori,
                  hint: const Text('Pilih kategori buku'),
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.category_outlined, color: Color(0xFF1565C0)),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: const BorderSide(color: Color(0xFF1565C0), width: 2),
                    ),
                  ),
                  items: _kategoriList.map((k) => DropdownMenuItem(value: k, child: Text(k))).toList(),
                  onChanged: (v) => setState(() => _selectedKategori = v),
                  validator: (v) => v == null ? 'Kategori wajib dipilih' : null,
                ),
                const SizedBox(height: 20),

                _sectionLabel('INFORMASI & BATAS WAKTU PEMINJAMAN'),

                _fieldLabel('Semester Anda Saat Ini *'),
                DropdownButtonFormField<String>(
                  value: _selectedSemester,
                  hint: const Text('Pilih semester'),
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.school_outlined, color: Color(0xFF1565C0)),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: const BorderSide(color: Color(0xFF1565C0), width: 2),
                    ),
                  ),
                  items: _semesterList.map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
                  onChanged: (v) => setState(() => _selectedSemester = v),
                  validator: (v) => v == null ? 'Semester wajib dipilih' : null,
                ),
                const SizedBox(height: 14),

                _fieldLabel('Jenis Peminjaman *'),
                Material(
                  color: const Color(0xFFF5F5F5),
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: Colors.grey.shade300),
                    ),
                    child: Row(
                      children: ['Bawa Pulang', 'Baca di Tempat'].map((jenis) {
                        final isDisabled = _isPerpusTutup; // Semua disabled jika tutup
                        return Expanded(
                          child: RadioListTile<String>(
                            title: Text(
                              jenis,
                              style: TextStyle(
                                fontSize: 12,
                                color: isDisabled ? Colors.grey.shade400 : Colors.black87,
                              ),
                            ),
                            value: jenis,
                            groupValue: _selectedJenis,
                            activeColor: const Color(0xFF1565C0),
                            contentPadding: EdgeInsets.zero,
                            onChanged: isDisabled
                                ? null // Semua pilihan dikunci saat perpus tutup
                                : (v) => setState(() => _selectedJenis = v!),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ),

                // Banner peringatan perpus tutup (muncul untuk semua jenis)
                if (_isPerpusTutup) ...[
                  const SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFEBEE),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFFEF9A9A)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.store_mall_directory_rounded, color: Color(0xFFC62828), size: 18),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Perpustakaan sudah tutup (pkl $_jamSekarang). Peminjaman tidak dapat dilakukan. Datang kembali besok sebelum pkl 16:30 WIB.',
                            style: const TextStyle(fontSize: 11, color: Color(0xFFC62828), height: 1.4),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 14),

                _fieldLabel('Tanggal Pinjam *'),
                GestureDetector(
                  onTap: _pickTanggal,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.grey.shade400),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.calendar_today, color: Color(0xFF1565C0), size: 20),
                        const SizedBox(width: 12),
                        Text(
                          _formatTanggal(tglPinjam),
                          style: const TextStyle(fontSize: 14, color: Colors.black, fontWeight: FontWeight.w600),
                        ),
                        const Spacer(),
                        const Icon(Icons.arrow_drop_down, color: Colors.grey),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // ===== KARTU OTOMATIS BATAS PENGEMBALIAN BUKU =====
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: _isPerpusTutup
                        ? const Color(0xFFFFEBEE)
                        : (_selectedJenis == 'Bawa Pulang' ? const Color(0xFFFFF3E0) : const Color(0xFFE8F5E9)),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: _isPerpusTutup
                          ? const Color(0xFFEF9A9A)
                          : (_selectedJenis == 'Bawa Pulang' ? const Color(0xFFFFB74D) : const Color(0xFF81C784)),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            _isPerpusTutup
                                ? Icons.store_mall_directory_rounded
                                : (_selectedJenis == 'Bawa Pulang' ? Icons.timelapse_rounded : Icons.menu_book_rounded),
                            color: _isPerpusTutup
                                ? const Color(0xFFC62828)
                                : (_selectedJenis == 'Bawa Pulang' ? const Color(0xFFE65100) : const Color(0xFF2E7D32)),
                            size: 18,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            _isPerpusTutup
                                ? 'PERPUSTAKAAN SUDAH TUTUP'
                                : (_selectedJenis == 'Bawa Pulang' ? 'Maksimal Peminjaman: 7 HARI' : 'Peminjaman: BACA DI TEMPAT'),
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: _isPerpusTutup
                                  ? const Color(0xFFC62828)
                                  : (_selectedJenis == 'Bawa Pulang' ? const Color(0xFFE65100) : const Color(0xFF2E7D32)),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        _isPerpusTutup
                            ? '🔒 Jam sekarang sudah pukul $_jamSekarang. Perpustakaan beroperasi s/d pukul 16:30 WIB. Datang kembali besok ya!'
                            : (_selectedJenis == 'Bawa Pulang'
                                ? '⏰ Wajib dikembalikan sebelum: ${_formatTanggal(tglBatas)}, pukul 16:30 WIB.'
                                : '⚠️ Wajib dikembalikan hari ini sebelum pukul 16:30 WIB (sebelum perpustakaan tutup).'),
                        style: TextStyle(
                          fontSize: 11,
                          color: _isPerpusTutup
                              ? const Color(0xFFC62828)
                              : (_selectedJenis == 'Bawa Pulang' ? Colors.brown.shade800 : Colors.green.shade900),
                          height: 1.3,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: Padding(
        padding: const EdgeInsets.fromLTRB(14, 8, 14, 16),
        child: ElevatedButton.icon(
          onPressed: _isPerpusTutup ? null : _simpanData, // Nonaktif jika perpus tutup
          style: ElevatedButton.styleFrom(
            backgroundColor: _isPerpusTutup ? Colors.grey.shade400 : const Color(0xFF1565C0),
            foregroundColor: Colors.white,
            minimumSize: const Size(double.infinity, 52),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            elevation: _isPerpusTutup ? 0 : 4,
          ),
          icon: Icon(_isPerpusTutup ? Icons.lock_rounded : Icons.save_rounded),
          label: Text(
            _isPerpusTutup ? 'PERPUSTAKAAN TUTUP (Maks 16:30 WIB)' : 'SIMPAN DATA PEMINJAMAN',
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
          ),
        ),
      ),
    );
  }
}
