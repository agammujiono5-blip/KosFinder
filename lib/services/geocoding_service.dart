import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../config/app_config.dart';
import '../models/geo_result.dart';

/// REST API Job 11: geocoding alamat memakai Nominatim (OpenStreetMap).
///
/// Rincian endpoint yang dipakai (terlihat di log dan README):
///   GET https://nominatim.openstreetmap.org/search
///       ?q={alamat}&format=json&limit=5&addressdetails=0
///   Header: User-Agent (wajib), Accept, Accept-Language
///
/// Aturan yang dipatuhi:
/// - header User-Agent wajib (lihat [AppConfig.userAgent]);
/// - paling banyak satu permintaan per detik, dihitung global per proses;
/// - pencarian hanya dipicu tombol (tanpa autocomplete).
///
/// [client] dan [baseUrl] bisa diganti saat pengujian (mis. `MockClient`
/// atau baseUrl salah untuk menampilkan kondisi error).
class GeocodingService {
  GeocodingService({http.Client? client, String? baseUrl})
    : _client = client ?? http.Client(),
      _baseUrl = baseUrl ?? AppConfig.nominatimBaseUrl;

  final http.Client _client;
  final String _baseUrl;

  /// Waktu permintaan terakhir yang benar-benar dikirim (global).
  static DateTime? _terakhirMinta;

  /// Benar selama ada permintaan yang belum selesai, sehingga permintaan
  /// lain harus menunggu (maksimal 1 request berjalan pada satu waktu).
  static bool _sedangMeminta = false;

  /// Mencari alamat dan mengembalikan maksimal [limit] hasil.
  ///
  /// Melempar [GeocodingException] dengan pesan siap tampil di UI bila:
  /// alamat terlalu pendek, timeout, koneksi gagal, status != 200, atau
  /// JSON rusak.
  Future<List<GeoResult>> cariAlamat(String alamat, {int limit = 5}) async {
    final String query = alamat.trim();
    if (query.length < 3) {
      throw const GeocodingException(
        'Alamat terlalu pendek. Tulis nama jalan dan daerah, '
        'misalnya "Karangmalang, Yogyakarta".',
      );
    }

    final Uri uri = Uri.parse('$_baseUrl/search').replace(
      queryParameters: <String, String>{
        'q': query,
        'format': 'json',
        'limit': '$limit',
        'addressdetails': '0',
      },
    );

    // Syarat keamanan: jangan pernah kirim alamat lewat HTTP biasa.
    if (uri.scheme != 'https') {
      throw const GeocodingException(
        'Endpoint geocoding harus memakai HTTPS. Periksa '
        'nominatimBaseUrl di app_config.dart.',
      );
    }

    await _tungguSlot();

    final http.Response response;
    try {
      response = await _kirim(uri);
    } finally {
      _terakhirMinta = DateTime.now();
      _sedangMeminta = false;
    }

    // Job 11a: status selain 200 dianggap gagal, pesannya memuat status.
    if (response.statusCode != 200) {
      throw GeocodingException(
        'Server mengembalikan status ${response.statusCode}. '
        'Coba lagi beberapa saat.',
        statusCode: response.statusCode,
      );
    }

    final dynamic data;
    try {
      data = jsonDecode(response.body);
    } catch (_) {
      throw const GeocodingException('Respons server bukan JSON yang valid.');
    }

    if (data is! List) {
      throw const GeocodingException('Format respons tidak dikenali.');
    }

    final List<GeoResult> hasil = <GeoResult>[];
    for (final dynamic item in data) {
      if (item is! Map<String, dynamic>) continue;
      try {
        hasil.add(GeoResult.fromJson(item));
      } on FormatException catch (error) {
        // Satu item rusak tidak boleh menggagalkan seluruh pencarian.
        debugPrint('Lewati hasil geocoding rusak: ${error.message}');
      }
    }

    return hasil;
  }

  /// Mengirim request dengan header wajib dan batas waktu.
  Future<http.Response> _kirim(Uri uri) async {
    try {
      final http.Response response = await _client
          .get(
            uri,
            headers: <String, String>{
              'User-Agent': AppConfig.userAgent,
              'Accept': 'application/json',
              'Accept-Language': 'id',
            },
          )
          .timeout(AppConfig.networkTimeout);

      debugPrint('[Geocoding] GET $uri -> ${response.statusCode}');
      return response;
    } on TimeoutException {
      throw GeocodingException(
        'Pencarian melebihi ${AppConfig.networkTimeout.inSeconds} detik. '
        'Periksa koneksi lalu coba lagi.',
      );
    } on http.ClientException catch (error) {
      throw GeocodingException(
        'Tidak dapat menghubungi server: ${error.message}',
      );
    }
  }

  /// Antrean sederhana: tunggu sampai permintaan lain selesai DAN sudah
  /// lewat minimal 1 detik sejak permintaan terakhir.
  Future<void> _tungguSlot() async {
    while (_sedangMeminta) {
      await Future<void>.delayed(const Duration(milliseconds: 50));
    }
    _sedangMeminta = true;

    final DateTime? terakhir = _terakhirMinta;
    if (terakhir != null) {
      final Duration sisa =
          AppConfig.geocodingMinInterval - DateTime.now().difference(terakhir);
      if (sisa > Duration.zero) {
        await Future<void>.delayed(sisa);
      }
    }
  }

  void dispose() => _client.close();
}

/// Error geocoding dengan pesan yang sudah ramah pengguna.
class GeocodingException implements Exception {
  const GeocodingException(this.pesan, {this.statusCode});

  final String pesan;
  final int? statusCode;

  @override
  String toString() => pesan;
}
