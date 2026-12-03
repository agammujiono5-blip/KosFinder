/// Data contoh kos di sekitar kampus UNY (Yogyakarta).
///
/// Nama, alamat, koordinat, nomor kontak, dan tautan Maps di bawah dibaca
/// dari profil tempat publik di **Google Maps** (pencarian "kos karangmalang /
/// pogung / sagan yogyakarta", diambil 2 Desember 2026). Setiap kos cocok
/// dengan akun "(Pemilik)" miliknya di Maps; link `maps_url` memakai
/// `place_id` sehingga selalu membuka tempat yang sama.
///
/// Harga dan fasilitas TIDAK tersedia di Google Maps, jadi dua kolom itu
/// tetap contoh untuk demo dan perlu diganti data asli sebelum dipakai.
///
/// Foto sengaja TIDAK memakai foto Google Maps karena foto unggulan Google
/// dilindungi hak cipta pemiliknya; foto tetap dari Unsplash (lisensi gratis).
/// Nomor HP juga sebaiknya dikonfirmasi ke pemilik kos sebelum aplikasi
/// dipresentasikan.
///
/// Kos tanpa nomor publik di Maps (B20, C30) dibiarkan kosong; tombol
/// Telepon/WhatsApp otomatis menampilkan "Nomor belum tersedia".
class KosContoh {
  KosContoh._();

  static const List<Map<String, Object?>> daftar = <Map<String, Object?>>[
    <String, Object?>{
      'id': 'seed-01',
      'nama': 'Kos Karangmalang A38B',
      'harga': 850000,
      'alamat':
          'Jl. Karangmalang No.38B Blok A, RT.02/RW.01, Karang Malang, '
          'Caturtunggal, Kec. Depok, Kabupaten Sleman, '
          'Daerah Istimewa Yogyakarta 55281',
      'lat': -7.7725457,
      'lng': 110.3842708,
      'fasilitas': '["WiFi","Kamar mandi dalam","Parkir"]',
      'kategori': 'Putri',
      'foto_url':
          'https://images.unsplash.com/photo-1522708323590-d24dbb6b0267?w=900',
      'telepon': '0812-2998-612',
      'maps_url':
          'https://www.google.com/maps/place/?q=place_id:'
          'ChIJTRBOJUdZei4RdMN-fcZrQzU',
      'owner_id': 'demo-owner',
      'created_at': 1767225600000,
    },
    <String, Object?>{
      'id': 'seed-02',
      'nama': 'Kos B20 Karangmalang',
      'harga': 1200000,
      'alamat':
          'Jl. Karangmalang No.20 Blk B, Karang Gayam, Caturtunggal, '
          'Kec. Depok, Kabupaten Sleman, Daerah Istimewa Yogyakarta 55281',
      'lat': -7.7705792,
      'lng': 110.3851746,
      'fasilitas': '["WiFi","AC","Kamar mandi dalam","Parkir"]',
      'kategori': 'Campur',
      'foto_url':
          'https://images.unsplash.com/photo-1560448204-e02f11c3d0e2?w=900',
      // Tidak ada nomor publik di profil Google Maps.
      'telepon': '',
      'maps_url':
          'https://www.google.com/maps/place/?q=place_id:'
          'ChIJ-RsUWwBZei4RLhNf-s-_H_E',
      'owner_id': 'demo-owner',
      'created_at': 1767139200000,
    },
    <String, Object?>{
      'id': 'seed-03',
      'nama': "d'Green Griya Kost Exclusive",
      'harga': 600000,
      'alamat':
          'Jl. Karangmalang No.2 Blok E, Karang Gayam, Caturtunggal, '
          'Kec. Depok, Kabupaten Sleman, Daerah Istimewa Yogyakarta 55281',
      'lat': -7.7709306,
      'lng': 110.3838479,
      'fasilitas': '["WiFi","Kamar mandi dalam","Parkir"]',
      'kategori': 'Putra',
      'foto_url':
          'https://images.unsplash.com/photo-1502672260266-1c1ef2d93688?w=900',
      'telepon': '0838-5785-0349',
      'maps_url':
          'https://www.google.com/maps/place/?q=place_id:'
          'ChIJP8mOx6JZei4Rtr5VaK4P0yM',
      'owner_id': 'demo-owner',
      'created_at': 1767052800000,
    },
    <String, Object?>{
      'id': 'seed-04',
      'nama': 'KOS ICO Bu Danny',
      'harga': 1450000,
      'alamat':
          'Jl. Karangmalang, Karang Malang Blok A.40, Karang Malang, '
          'Caturtunggal, Kec. Depok, Kabupaten Sleman, '
          'Daerah Istimewa Yogyakarta 55281',
      'lat': -7.7727692,
      'lng': 110.3841063,
      'fasilitas': '["WiFi","AC","Kamar mandi dalam","Dapur"]',
      'kategori': 'Putri',
      'foto_url':
          'https://images.unsplash.com/photo-1493809842364-78817add7ffb?w=900',
      'telepon': '0857-4330-7033',
      'maps_url':
          'https://www.google.com/maps/place/?q=place_id:'
          'ChIJneJiTeJZei4Rgbq0I_fED8o',
      'owner_id': 'demo-owner',
      'created_at': 1766966400000,
    },
    <String, Object?>{
      'id': 'seed-05',
      'nama': 'Kos C14 Karangmalang',
      'harga': 950000,
      'alamat':
          'Jl. Amarta II No.1-21, Karang Malang, Caturtunggal, '
          'Kec. Depok, Kabupaten Sleman, Daerah Istimewa Yogyakarta 55281',
      'lat': -7.771579,
      'lng': 110.3850485,
      'fasilitas': '["WiFi","AC","Parkir","Dapur"]',
      'kategori': 'Campur',
      'foto_url':
          'https://images.unsplash.com/photo-1484154218962-a197022b5858?w=900',
      'telepon': '0814-1300-4020',
      'maps_url':
          'https://www.google.com/maps/place/?q=place_id:'
          'ChIJO6WgxLtZei4ROJPUvTvGsBE',
      'owner_id': 'demo-owner',
      'created_at': 1766880000000,
    },
    <String, Object?>{
      'id': 'seed-06',
      'nama': 'Kos Putri Karangmalang C30',
      'harga': 750000,
      'alamat':
          'Karangmalang C30 RT.4/RW.2, Karang Malang, Condongcatur, '
          'Kec. Depok, Kabupaten Sleman, Daerah Istimewa Yogyakarta 55281',
      'lat': -7.7722321,
      'lng': 110.385215,
      'fasilitas': '["WiFi","Kamar mandi dalam"]',
      'kategori': 'Putri',
      'foto_url':
          'https://images.unsplash.com/photo-1522771739844-6a9f6d5f14af?w=900',
      // Tidak ada nomor publik di profil Google Maps.
      'telepon': '',
      'maps_url':
          'https://www.google.com/maps/place/?q=place_id:'
          'ChIJi2A4MqZZei4Rtay4yDZkj1I',
      'owner_id': 'demo-owner',
      'created_at': 1766793600000,
    },
    <String, Object?>{
      'id': 'seed-07',
      'nama': 'Kos Putri Astuti Sagan',
      'harga': 1800000,
      'alamat':
          'Jl. Sagan GK. V, Terban, Kec. Gondokusuman, '
          'Kota Yogyakarta, Daerah Istimewa Yogyakarta 55223',
      'lat': -7.7782149,
      'lng': 110.3767191,
      'fasilitas': '["WiFi","AC","Kamar mandi dalam","Parkir","Dapur"]',
      'kategori': 'Putri',
      'foto_url':
          'https://images.unsplash.com/photo-1505691938895-1758d7feb511?w=900',
      'telepon': '0877-7556-0126',
      'maps_url':
          'https://www.google.com/maps/place/?q=place_id:'
          'ChIJM8UNYvhZei4RRQij9XbXf8M',
      'owner_id': 'demo-owner',
      'created_at': 1766707200000,
    },
    <String, Object?>{
      'id': 'seed-08',
      'nama': 'Kos Pogung Utami',
      'harga': 700000,
      'alamat':
          'Jl. Pogung Lor No.18, RT.10/RW.48, Pogung Lor, Sinduadi, '
          'Kec. Mlati, Kabupaten Sleman, Daerah Istimewa Yogyakarta 55284',
      'lat': -7.7527655,
      'lng': 110.3763486,
      'fasilitas': '["WiFi","Parkir","Dapur"]',
      'kategori': 'Putra',
      'foto_url':
          'https://images.unsplash.com/photo-1554995207-c18c203602cb?w=900',
      'telepon': '0858-1057-4090',
      'maps_url':
          'https://www.google.com/maps/place/?q=place_id:'
          'ChIJ2WMHR8NZei4RxoSfAcFloU8',
      'owner_id': 'demo-owner',
      'created_at': 1766620800000,
    },
  ];

  /// Mengkloning data contoh (baris sqflite) agar bisa disisipkan.
  static List<Map<String, Object?>> kloning() => daftar
      .map((Map<String, Object?> row) => Map<String, Object?>.from(row))
      .toList();
}
