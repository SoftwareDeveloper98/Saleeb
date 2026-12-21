import 'package:flutter_test/flutter_test.dart';
import 'package:saleeb_app/features/settings/domain/about_info.dart';

void main() {
  test('defaults are the five existing rows and valid', () {
    expect(defaultAboutEntries.map((e) => e.id).toList(), ['flavor', 'webBase', 'bibleSource', 'agpeyaSource', 'mockNotice']);
    expect(AboutRules.validate(defaultAboutEntries), isNull);
  });
  test('custom row needs a title; duplicate ids and long text are rejected', () {
    expect(AboutRules.validate([const AboutEntry(id: 'a')]), 'about.v.title');
    expect(AboutRules.validate([const AboutEntry(id: 'a', titleAr: 'x'), const AboutEntry(id: 'a', titleAr: 'y')]), 'about.v.id');
    expect(AboutRules.validate([AboutEntry(id: 'a', titleAr: 'x', valueAr: 'v' * 601)]), 'about.v.long');
  });
  test('typed text wins and falls back to the other language', () {
    const e = AboutEntry(id: 'a', titleAr: 'عنوان');
    expect(e.title(true), 'عنوان');
    expect(e.title(false), 'عنوان');
  });
  test('json round trip', () {
    final e = defaultAboutEntries.first.copyWith(valueEn: 'v1');
    final back = AboutEntry.fromJson(e.toJson());
    expect(back.live, AboutLive.flavor);
    expect(back.valueEn, 'v1');
  });
}
