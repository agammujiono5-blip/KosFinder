/// Hasil percobaan membuka implicit intent (Job 7).
///
/// [berhasil] false dipakai UI untuk menampilkan SnackBar dan mencatat log.
class IntentResult {
  const IntentResult(this.berhasil, this.pesan);

  final bool berhasil;
  final String pesan;

  static const IntentResult sukses = IntentResult(true, '');
}
