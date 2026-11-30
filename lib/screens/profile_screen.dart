import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:sqflite/sqflite.dart';
import '../db/database_helper.dart';
import 'login_screen.dart';

class ProfileScreen extends StatefulWidget {
  final String nim;
  final String nama;

  const ProfileScreen({
    super.key,
    this.nim = 'A22.2025.03094',
    this.nama = 'Oktavia Ramadhani',
  });

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  File? _imageFile;
  IconData _selectedAvatarIcon = Icons.face_3_rounded; // Default avatar mahasiswi

  // Variabel untuk mengatur skala (zoom) dan pergeseran posisi foto
  double _imageScale = 1.0;
  double _offsetX = 0.0;
  double _offsetY = 0.0;

  final ImagePicker _picker = ImagePicker();

  // ===== DATABASE AKADEMIK MAHASISWA RESMI KAMPUS UDINUS =====
  // Otomatis membaca Program Studi dan Fakultas berdasarkan NIM yang login
  Map<String, String> get _informasiAkademik {
    final cleanNim = widget.nim.trim().toUpperCase();

    // Data spesifik mahasiswa yang terdaftar
    final dataMahasiswa = {
      'A22.2025.03094': {
        'prodi': 'D3 Teknik Informatika', // Oktavia Ramadhani (okta125)
        'fakultas': 'Fakultas Teknologi Cerdas',
      },
      'E11.2025.03095': {
        'prodi': 'S1 Teknik Elektro', //Farhan Jijima (farhan2025)
        'fakultas': 'Fakultas Teknologi Cerdas',
      },
      'A11.2025.01234': {
        'prodi': 'S1 Teknik Informatika',
        'fakultas': 'Fakultas Teknologi Cerdas',
      },
      'A12.2025.05678': {
        'prodi': 'S1 Sistem Informasi',
        'fakultas': 'Fakultas Teknologi Cerdas',
      },
    };

    if (dataMahasiswa.containsKey(cleanNim)) {
      return dataMahasiswa[cleanNim]!;
    }

    // Fallback otomatis mendeteksi dari kode prefix NIM Kampus UDINUS
    if (cleanNim.startsWith('A11')) {
      return {'prodi': 'S1 Teknik Informatika', 'fakultas': 'Fakultas Teknologi Cerdas'};
    } else if (cleanNim.startsWith('A12')) {
      return {'prodi': 'S1 Sistem Informasi', 'fakultas': 'Fakultas Teknologi Cerdas'};
    } else if (cleanNim.startsWith('A22')) {
      return {'prodi': 'D3 Teknik Informatika', 'fakultas': 'Fakultas Teknologi Cerdas'};
    } else if (cleanNim.startsWith('E11')) {
      return {'prodi': 'S1 Teknik Elektro', 'fakultas': 'Fakultas Teknologi Cerdas'};
    } else {
      return {'prodi': 'Teknik Informatika', 'fakultas': 'Fakultas Teknologi Cerdas'};
    }
  }

  // Daftar pilihan avatar karakter bawaan
  final List<Map<String, dynamic>> _presetAvatars = [
    {'name': 'Mahasiswi Hijab', 'icon': Icons.face_3_rounded, 'color': Color(0xFFE91E63)},
    {'name': 'Mahasiswi Casual', 'icon': Icons.face_4_rounded, 'color': Color(0xFF9C27B0)},
    {'name': 'Mahasiswi Kacamata', 'icon': Icons.face_6_rounded, 'color': Color(0xFF2196F3)},
    {'name': 'Mahasiswa Jaket', 'icon': Icons.face_rounded, 'color': Color(0xFF4CAF50)},
    {'name': 'Mahasiswa Santai', 'icon': Icons.face_2_rounded, 'color': Color(0xFFFF9800)},
    {'name': 'Mahasiswa Formal', 'icon': Icons.face_5_rounded, 'color': Color(0xFF009688)},
  ];

  @override
  void initState() {
    super.initState();
    _loadSavedProfile();
  }

  // ===== MUAT FOTO TERSIMPAN BERDASARKAN NIM MAHASISWA =====
  Future<void> _loadSavedProfile() async {
    final cleanNim = widget.nim.trim();
    final profileData = await DatabaseHelper.instance.getProfile(cleanNim);
    if (profileData != null && mounted) {
      setState(() {
        final path = profileData['foto_path'] as String?;
        if (path != null && File(path).existsSync()) {
          _imageFile = File(path);
        } else {
          _imageFile = null;
        }

        _imageScale = (profileData['scale'] as num?)?.toDouble() ?? 1.0;
        _offsetX = (profileData['offset_x'] as num?)?.toDouble() ?? 0.0;
        _offsetY = (profileData['offset_y'] as num?)?.toDouble() ?? 0.0;

        final avatarCode = profileData['avatar_code'] as int?;
        if (avatarCode != null) {
          _selectedAvatarIcon = IconData(avatarCode, fontFamily: 'MaterialIcons');
        }
      });
    }
  }

  // ===== SIMPAN / UPDATE FOTO KE DATABASE SESUAI NIM =====
  Future<void> _saveProfileToDB() async {
    final cleanNim = widget.nim.trim();
    final data = {
      'nim': cleanNim,
      'foto_path': _imageFile?.path,
      'scale': _imageScale,
      'offset_x': _offsetX,
      'offset_y': _offsetY,
      'avatar_code': _imageFile == null ? _selectedAvatarIcon.codePoint : null,
    };
    await DatabaseHelper.instance.saveProfile(data);
  }

  // ===== HAPUS / RESET FOTO PROFIL =====
  Future<void> _deleteProfilePhoto() async {
    final cleanNim = widget.nim.trim();
    await DatabaseHelper.instance.deleteProfilePhoto(cleanNim);

    if (_imageFile != null && _imageFile!.existsSync()) {
      try {
        _imageFile!.deleteSync();
      } catch (_) {}
    }

    setState(() {
      _imageFile = null;
      _imageScale = 1.0;
      _offsetX = 0.0;
      _offsetY = 0.0;
      _selectedAvatarIcon = Icons.face_3_rounded;
    });

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Foto profil berhasil dihapus.'),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  // ===== GANTI / EDIT FOTO DARI GALERI ATAU KAMERA =====
  Future<void> _pickImage(ImageSource source) async {
    Navigator.pop(context);
    try {
      final pickedFile = await _picker.pickImage(
        source: source,
        maxWidth: 1000,
        maxHeight: 1000,
        imageQuality: 90,
      );
      if (pickedFile != null) {
        // Hapus cache image lama dari Flutter engine agar foto baru langsung muncul
        PaintingBinding.instance.imageCache.clear();
        PaintingBinding.instance.imageCache.clearLiveImages();

        final dbDir = await getDatabasesPath();
        final safeNim = widget.nim.trim().replaceAll(RegExp(r'[^a-zA-Z0-9]'), '_');
        final timestamp = DateTime.now().millisecondsSinceEpoch;
        final newPath = '$dbDir/profile_${safeNim}_$timestamp.jpg';

        // Hapus file lama jika ada
        if (_imageFile != null && _imageFile!.existsSync()) {
          try {
            _imageFile!.deleteSync();
          } catch (_) {}
        }

        final permanentFile = await File(pickedFile.path).copy(newPath);

        setState(() {
          _imageFile = permanentFile;
          _imageScale = 1.0;
          _offsetX = 0.0;
          _offsetY = 0.0;
        });

        // Simpan path foto baru ke SQLite
        await _saveProfileToDB();

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Foto profil berhasil diganti!'),
              backgroundColor: Colors.green,
              duration: Duration(seconds: 2),
              behavior: SnackBarBehavior.floating,
            ),
          );
        }

        // Buka dialog atur ukuran & posisi foto yang baru dipilih
        _showAdjustPhotoDialog();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal memilih foto: $e'),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  // ===== DIALOG PENGATUR UKURAN & POSISI FOTO =====
  void _showAdjustPhotoDialog() {
    if (_imageFile == null) return;

    double tempScale = _imageScale;
    double tempX = _offsetX;
    double tempY = _offsetY;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              title: Row(
                children: const [
                  Icon(Icons.crop_rotate_rounded, color: Color(0xFF1565C0)),
                  SizedBox(width: 8),
                  Text('Atur Ukuran & Posisi Foto', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                ],
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                  const Text(
                    'Geser foto dengan jari untuk memindahkan posisi, dan gunakan slider untuk memperbesar/memperkecil.',
                    style: TextStyle(fontSize: 12, color: Colors.grey),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),

                  // Lingkaran Preview dengan gesture drag
                  GestureDetector(
                    onPanUpdate: (details) {
                      setDialogState(() {
                        tempX += details.delta.dx;
                        tempY += details.delta.dy;
                      });
                    },
                    child: Container(
                      width: 140,
                      height: 140,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: const Color(0xFF1565C0), width: 3),
                        color: Colors.black12,
                      ),
                      child: ClipOval(
                        child: Transform.translate(
                          offset: Offset(tempX, tempY),
                          child: Transform.scale(
                            scale: tempScale,
                            child: Image.file(
                              _imageFile!,
                              key: ValueKey('${_imageFile!.path}_dialog'),
                              fit: BoxFit.cover,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Slider Ukuran (Zoom)
                  Row(
                    children: [
                      const Icon(Icons.zoom_out_rounded, size: 18, color: Colors.grey),
                      Expanded(
                        child: Slider(
                          value: tempScale,
                          min: 0.8,
                          max: 3.0,
                          activeColor: const Color(0xFF1565C0),
                          onChanged: (val) {
                            setDialogState(() => tempScale = val);
                          },
                        ),
                      ),
                      const Icon(Icons.zoom_in_rounded, size: 18, color: Colors.grey),
                    ],
                  ),
                  Text(
                    'Ukuran: ${tempScale.toStringAsFixed(1)}x',
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF1565C0)),
                  ),

                  // Tombol Reset Posisi
                  TextButton.icon(
                    onPressed: () {
                      setDialogState(() {
                        tempScale = 1.0;
                        tempX = 0.0;
                        tempY = 0.0;
                      });
                    },
                    icon: const Icon(Icons.refresh_rounded, size: 16),
                    label: const Text('Reset ke Posisi Awal', style: TextStyle(fontSize: 12)),
                  ),
                ],
              ),
            ),
            actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Batal', style: TextStyle(color: Colors.grey)),
                ),
                ElevatedButton(
                  onPressed: () async {
                    setState(() {
                      _imageScale = tempScale;
                      _offsetX = tempX;
                      _offsetY = tempY;
                    });
                    await _saveProfileToDB();
                    Navigator.pop(ctx);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF1565C0),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  child: const Text('Terapkan Ukuran'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // ===== BOTTOM SHEET EDIT FOTO PROFIL =====
  void _showEditPhotoDialog() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) { // ctx adalah mengakses konteks dialog dari bottom sheet, berbeda dengan context utama
        return SafeArea( // SafeArea untuk menjaga agar konten tidak tertutup oleh notch atau status bar
          child: Padding( 
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Ganti Foto Profil',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF0A1628),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Tombol Pilih dari Galeri (Foto Baru)
                InkWell(
                  onTap: () => _pickImage(ImageSource.gallery),
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFF90CAF9)),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: const Color(0xFFE3F2FD),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(Icons.photo_library_rounded, color: Color(0xFF1565C0)),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: const [
                              Text('Ganti Foto dari Galeri', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF1565C0))),
                              Text('Pilih foto lain kapan pun kamu mau', style: TextStyle(fontSize: 12, color: Colors.grey)),
                            ],
                          ),
                        ),
                        const Icon(Icons.arrow_forward_ios_rounded, size: 14, color: Colors.grey),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 10),

                // Tombol Ambil dari Kamera
                InkWell(
                  onTap: () => _pickImage(ImageSource.camera),
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: const Color(0xFFE8F5E9),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(Icons.camera_alt_rounded, color: Color(0xFF2E7D32)),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: const [
                              Text('Ambil dari Kamera', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                              Text('Foto langsung dengan kamera HP', style: TextStyle(fontSize: 12, color: Colors.grey)),
                            ],
                          ),
                        ),
                        const Icon(Icons.arrow_forward_ios_rounded, size: 14, color: Colors.grey),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 10),

                // Opsi Atur Ukuran Foto jika sudah ada foto terpasang
                if (_imageFile != null) ...[
                  InkWell(
                    onTap: () {
                      Navigator.pop(ctx);
                      _showAdjustPhotoDialog();
                    },
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF8E1),
                        border: Border.all(color: const Color(0xFFFFE082)),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFECB3),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(Icons.crop_rotate_rounded, color: Color(0xFFF57F17)),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: const [
                                Text('Atur Ukuran & Posisi Foto Saat Ini', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFFF57F17))),
                                Text('Perbesar, perkecil, atau geser foto', style: TextStyle(fontSize: 12, color: Colors.grey)),
                              ],
                            ),
                          ),
                          const Icon(Icons.arrow_forward_ios_rounded, size: 14, color: Colors.grey),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                ],

                // Tombol Hapus Foto Profil (Jika ada foto yang terpasang)
                if (_imageFile != null) ...[
                  const SizedBox(height: 10),
                  InkWell(
                    onTap: () {
                      Navigator.pop(ctx);
                      _deleteProfilePhoto();
                    },
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFEBEE),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFCDD2),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(Icons.delete_outline_rounded, color: Color(0xFFC62828)),
                          ),
                          const SizedBox(width: 14),
                          const Expanded(
                            child: Text(
                              'Hapus Foto Profil Saat Ini',
                              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFFC62828)),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],

                const Divider(height: 24),

                // Pilihan Avatar Karakter
                const Text(
                  'Atau Pilih Karakter Avatar Kampus:',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.grey),
                ),
                const SizedBox(height: 12),

                SizedBox(
                  height: 64,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: _presetAvatars.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 12),
                    itemBuilder: (context, index) {
                      final item = _presetAvatars[index];
                      return GestureDetector(
                        onTap: () async {
                          setState(() {
                            _selectedAvatarIcon = item['icon'];
                            _imageFile = null;
                          });
                          await _saveProfileToDB();
                          Navigator.pop(ctx);
                        },
                        child: CircleAvatar(
                          radius: 28,
                          backgroundColor: (item['color'] as Color).withOpacity(0.15),
                          child: Icon(item['icon'], size: 32, color: item['color']),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFEFF3FB),
      body: Column(
        children: [
          // ===== HEADER =====
          Container(
            width: double.infinity,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFF0A1628), Color(0xFF1565C0)],
              ),
            ),
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.only(bottom: 28),
                child: Column(
                  children: [
                    const SizedBox(height: 10),
                    const Text('Profil Mahasiswa',
                        style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 20),

                    // ===== AVATAR DENGAN TRANSFORMASI UKURAN & POSISI =====
                    Stack(
                      alignment: Alignment.bottomRight,
                      children: [
                        GestureDetector(
                          onTap: _showEditPhotoDialog,
                          child: Container(
                            width: 96,
                            height: 96,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white, width: 3),
                              color: const Color(0xFF1E3A5F),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.2),
                                  blurRadius: 10,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: ClipOval(
                              child: _imageFile != null
                                  ? Transform.translate(
                                      offset: Offset(_offsetX, _offsetY),
                                      child: Transform.scale(
                                        scale: _imageScale,
                                        child: Image.file(
                                          _imageFile!,
                                          key: ValueKey(_imageFile!.path),
                                          fit: BoxFit.cover,
                                          width: 96,
                                          height: 96,
                                        ),
                                      ),
                                    )
                                  : Icon(
                                      _selectedAvatarIcon,
                                      color: Colors.white,
                                      size: 58,
                                    ),
                            ),
                          ),
                        ),
                        // Badge tombol pensil / kamera
                        GestureDetector(
                          onTap: _showEditPhotoDialog,
                          child: Container(
                            padding: const EdgeInsets.all(7),
                            decoration: BoxDecoration(
                              color: const Color(0xFF00C853),
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white, width: 2),
                            ),
                            child: const Icon(
                              Icons.camera_alt_rounded,
                              color: Colors.white,
                              size: 16,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    // ===== NAMA & NIM DINAMIS DARI LOGIN =====
                    Text(
                      widget.nama,
                      style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      widget.nim,
                      style: const TextStyle(color: Color(0xFF90CAF9), fontSize: 13),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Text('Mahasiswa Aktif',
                          style: TextStyle(color: Colors.white, fontSize: 11)),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // ===== BODY =====
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  _buildCard(
                    title: 'Informasi Akademik',
                    icon: Icons.school_rounded,
                    children: [
                      _infoRow(Icons.computer, 'Program Studi', _informasiAkademik['prodi']!),
                      _infoRow(Icons.account_balance, 'Fakultas', _informasiAkademik['fakultas']!),
                      _infoRow(Icons.location_city, 'Universitas', 'Universitas Dian Nuswantoro'),
                      _infoRow(Icons.location_on, 'Kota', 'Semarang, Jawa Tengah'),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _buildCard(
                    title: 'Informasi Aplikasi',
                    icon: Icons.info_outline_rounded,
                    children: [
                      _infoRow(Icons.phone_android, 'Nama Aplikasi', 'LibarySystem'),
                      _infoRow(Icons.storage, 'Database', 'SQLite (sqflite)'),
                      _infoRow(Icons.tag, 'Versi', 'v1.0.0'),
                      _infoRow(Icons.book, 'Mata Kuliah', 'Proyek Aplikasi Mobile 1'),
                      _infoRow(Icons.person_pin, 'Dosen', 'Edi Sugiarto, M.Kom'),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _buildCard(
                    title: 'Tentang Pembuat Aplikasi',
                    icon: Icons.code_rounded,
                    children: [
                      _infoRow(Icons.person_rounded, 'Nama', 'Oktavia Ramadhani'),
                      _infoRow(Icons.badge_outlined, 'NIM', 'A22.2025.03094'),
                      _infoRow(Icons.computer, 'Jurusan', 'D3 Teknik Informatika'),
                    ],
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: OutlinedButton.icon(
                      onPressed: () => Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(builder: (_) => const LoginScreen()),
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFFC62828),
                        side: const BorderSide(color: Color(0xFFC62828), width: 1.5),
                        backgroundColor: const Color(0xFFFFF5F5),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      icon: const Icon(Icons.logout_rounded),
                      label: const Text('KELUAR DARI AKUN',
                          style: TextStyle(fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  static Widget _buildCard({required String title, required IconData icon, required List<Widget> children}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.06),
            blurRadius: 8, offset: const Offset(0, 3))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Icon(icon, color: const Color(0xFF1565C0), size: 20),
            const SizedBox(width: 8),
            Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF1565C0))),
          ]),
          const Divider(height: 16),
          ...children,
        ],
      ),
    );
  }

  static Widget _infoRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Icon(icon, size: 18, color: const Color(0xFF1565C0)),
          const SizedBox(width: 10),
          Expanded(child: Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey))),
          Text(value, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}
