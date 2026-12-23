import 'package:dio/dio.dart';
import 'package:saleeb_app/core/media/media_ref.dart';

/// Whether [ref] points at a file on the current device that must be uploaded
/// through `POST api/v1/media` before it can be stored by the API. Server
/// relative paths (`/media/...`, `/img/...`), bundled assets and network URLs
/// are already usable as-is.
bool mediaNeedsUpload(String ref) {
  final s = MediaRef.source(ref).trim();
  if (s.isEmpty) return false;
  final lower = s.toLowerCase();
  if (lower.startsWith('http://') || lower.startsWith('https://') || s.startsWith('assets/') || s.startsWith('media://')) return false;
  if (lower.startsWith('blob:') || lower.startsWith('file://') || lower.startsWith('content://')) return true;
  if (RegExp(r'^(/data/|/storage/|/var/|/private/|/tmp/|/cache/|/users/|/home/|/mnt/|/sdcard/)').hasMatch(lower)) return true;
  if (RegExp(r'^[a-z]:[\\/]').hasMatch(lower)) return true;
  if (lower.contains('://') && !lower.startsWith('http://') && !lower.startsWith('https://')) return true;
  return false;
}

/// Returns the value that can be persisted by the API. Device files are
/// uploaded first and replaced with the returned media URL; everything else is
/// passed through unchanged (the `video:` marker is removed for server values).
Future<String> resolveMediaUrl(
  Dio dio,
  String ref, {
  String? familyId,
  void Function(int sent, int total)? onSendProgress,
}) async {
  if (!mediaNeedsUpload(ref)) {
    return ref.startsWith('video:') ? MediaRef.source(ref) : ref;
  }
  final source = MediaRef.source(ref);
  final video = MediaRef.isVideo(ref) || _looksLikeVideo(source);
  final filename = _filenameFor(source, video);
  MultipartFile part;
  if (source.startsWith('blob:')) {
    final bytes = (await dio.get<List<int>>(source, options: Options(responseType: ResponseType.bytes))).data ?? const <int>[];
    part = MultipartFile.fromBytes(bytes, filename: filename);
  } else if (source.startsWith('file://')) {
    part = await MultipartFile.fromFile(Uri.parse(source).toFilePath(), filename: filename);
  } else {
    part = await MultipartFile.fromFile(source, filename: filename);
  }
  final form = FormData.fromMap({
    'file': part,
    if (familyId != null && familyId.isNotEmpty) 'familyId': familyId,
  });
  final res = await dio.post<Map<String, dynamic>>('media', data: form, onSendProgress: onSendProgress);
  final url = res.data?['url'];
  if (url is! String || url.isEmpty) throw StateError('Media upload returned no URL.');
  return url;
}

bool _looksLikeVideo(String source) {
  final lower = source.toLowerCase().split('?').first;
  return lower.endsWith('.mp4') || lower.endsWith('.mov') || lower.endsWith('.m4v') || lower.endsWith('.webm') || lower.endsWith('.mkv') || lower.endsWith('.3gp');
}

String _filenameFor(String source, bool video) {
  var path = source;
  final q = path.indexOf('?');
  if (q >= 0) path = path.substring(0, q);
  final slash = path.lastIndexOf('/');
  if (slash >= 0) path = path.substring(slash + 1);
  if (path.isEmpty) return video ? 'upload.mp4' : 'upload.jpg';
  return path.contains('.') ? path : (video ? '$path.mp4' : '$path.jpg');
}
