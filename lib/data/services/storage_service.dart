import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

/// Subidas al bucket de imagenes.
///
/// Estaba repetido en cuatro sitios, dos de ellos dentro de pantallas y cada
/// uno con su propio nombre de archivo. Aqui vive una sola vez.
class StorageService {
  StorageService({SupabaseClient? client})
      : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  static const String bucket = 'pet-images';

  /// Sube [bytes] a [path] y devuelve la URL publica.
  ///
  /// La ruta es fija, asi que al volver a subir se reemplaza el archivo en
  /// lugar de dejar huerfanos: sirve para avatares, portadas y QR.
  Future<String> uploadTo(String path, Uint8List bytes, String ext) async {
    await _client.storage.from(bucket).uploadBinary(
          path,
          bytes,
          fileOptions: FileOptions(contentType: mimeFor(ext), upsert: true),
        );
    return _client.storage.from(bucket).getPublicUrl(path);
  }

  /// Sube con un nombre nuevo dentro de [folder], para galerias donde cada
  /// archivo convive con los anteriores.
  Future<String> uploadNew(String folder, Uint8List bytes, String ext) =>
      uploadTo('$folder/${const Uuid().v4()}.${normalizeExt(ext)}', bytes, ext);

  Future<String> uploadAvatar(String userId, Uint8List bytes, String ext) =>
      uploadTo(avatarPath(userId, ext), bytes, ext);

  Future<String> uploadShelterCover(
          String shelterId, Uint8List bytes, String ext) =>
      uploadTo(shelterCoverPath(shelterId, ext), bytes, ext);

  Future<String> uploadShelterQr(
          String shelterId, Uint8List bytes, String ext) =>
      uploadTo(shelterQrPath(shelterId, ext), bytes, ext);

  Future<String> uploadPetImage(Uint8List bytes, String ext) =>
      uploadNew('pets', bytes, ext);

  // Rutas: puras y publicas para poder comprobarlas sin tocar la red.

  static String avatarPath(String userId, String ext) =>
      'avatars/$userId/avatar.${normalizeExt(ext)}';

  static String shelterCoverPath(String shelterId, String ext) =>
      'shelters/$shelterId/cover.${normalizeExt(ext)}';

  static String shelterQrPath(String shelterId, String ext) =>
      'shelters/$shelterId/qr.${normalizeExt(ext)}';

  /// Extension en minusculas y sin el punto de delante.
  static String normalizeExt(String ext) {
    final e = ext.toLowerCase().trim();
    return e.startsWith('.') ? e.substring(1) : e;
  }

  /// `image/jpg` no es un tipo valido; los navegadores esperan `image/jpeg`.
  static String mimeFor(String ext) {
    final e = normalizeExt(ext);
    return 'image/${e == 'jpg' ? 'jpeg' : e}';
  }
}
