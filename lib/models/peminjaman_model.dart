class PeminjamanModel {
  final int? id;
  final String nimMahasiswa;
  final String namaMahasiswa;
  final String judulBuku;
  final String kategoriBuku;
  final String semester;
  final String jenisPinjam;
  final String tanggalPinjam;

  PeminjamanModel({
    this.id,
    required this.nimMahasiswa,
    required this.namaMahasiswa,
    required this.judulBuku,
    required this.kategoriBuku,
    required this.semester,
    required this.jenisPinjam,
    required this.tanggalPinjam,
  });

  Map<String, dynamic> toMap() {
    return {
      'id'             : id,
      'nim_mahasiswa'  : nimMahasiswa,
      'nama_mahasiswa' : namaMahasiswa,
      'judul_buku'     : judulBuku,
      'kategori_buku'  : kategoriBuku,
      'semester'       : semester,
      'jenis_pinjam'   : jenisPinjam,
      'tanggal_pinjam' : tanggalPinjam,
    };
  }

  factory PeminjamanModel.fromMap(Map<String, dynamic> map) {
    return PeminjamanModel(
      id             : map['id'],
      nimMahasiswa   : map['nim_mahasiswa'],
      namaMahasiswa  : map['nama_mahasiswa'],
      judulBuku      : map['judul_buku'],
      kategoriBuku   : map['kategori_buku'],
      semester       : map['semester'],
      jenisPinjam    : map['jenis_pinjam'],
      tanggalPinjam  : map['tanggal_pinjam'],
    );
  }
}
