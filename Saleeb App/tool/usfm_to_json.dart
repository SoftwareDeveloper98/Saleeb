// Converts a folder of USFM files (for example the public-domain Van Dyck
// package from https://ebible.org/Scriptures/arb-vd_usfm.zip) into the JSON
// format the app reads:
//
//   assets/content/bible/<CODE>.json  ->  {"book":"GEN","chapters":[[verse,...],...]}
//
// Usage:  dart run tool/usfm_to_json.dart <usfm_dir> [out_dir]
//
// The converter never invents text: it only reshapes what the USFM files hold.
import 'dart:convert';
import 'dart:io';

Map<String, Object> parseUsfm(String source) {
  var book = '';
  final chapters = <List<String>>[];
  List<String>? current;
  final verseRe = RegExp(r'^\\v\s+(\d+)(?:-\d+)?\s*(.*)$');
  for (final raw in const LineSplitter().convert(source)) {
    final line = raw.trim();
    if (line.startsWith(r'\id ')) {
      book = line.substring(4).trim().split(RegExp(r'\s+')).first.toUpperCase();
    } else if (line.startsWith(r'\c ')) {
      current = <String>[];
      chapters.add(current);
    } else if (line.startsWith(r'\v ') && current != null) {
      final m = verseRe.firstMatch(line);
      if (m != null) {
        final number = int.parse(m.group(1)!);
        while (current.length < number - 1) {
          current.add('');
        }
        current.add(_clean(m.group(2)!));
      }
    } else if (current != null && current.isNotEmpty && line.isNotEmpty && !line.startsWith(r'\')) {
      current[current.length - 1] = '${current.last} ${_clean(line)}'.trim();
    } else if (current != null && current.isNotEmpty && RegExp(r'^\\(q\d?|p|m|li\d?)\s+\S').hasMatch(line)) {
      final text = _clean(line.replaceFirst(RegExp(r'^\\\w+\s+'), ''));
      current[current.length - 1] = '${current.last} $text'.trim();
    }
  }
  return {'book': book, 'chapters': chapters};
}

String _clean(String s) => s
    .replaceAll(RegExp(r'\\f .*?\\f\*'), '')
    .replaceAll(RegExp(r'\\x .*?\\x\*'), '')
    .replaceAll(RegExp(r'\\\+?\w+\*?'), '')
    .replaceAll(RegExp(r'\s+'), ' ')
    .trim();

void main(List<String> args) {
  if (args.isEmpty) {
    stderr.writeln('Usage: dart run tool/usfm_to_json.dart <usfm_dir> [out_dir]');
    exit(64);
  }
  final out = Directory(args.length > 1 ? args[1] : 'assets/content/bible')..createSync(recursive: true);
  var count = 0;
  for (final f in Directory(args[0]).listSync().whereType<File>()) {
    final name = f.path.toLowerCase();
    if (!(name.endsWith('.usfm') || name.endsWith('.sfm'))) continue;
    final data = parseUsfm(f.readAsStringSync());
    final code = data['book']! as String;
    if (code.isEmpty || (data['chapters']! as List).isEmpty) continue;
    File('${out.path}/$code.json').writeAsStringSync(jsonEncode(data));
    count++;
  }
  stdout.writeln('Converted $count books into ${out.path}');
}
