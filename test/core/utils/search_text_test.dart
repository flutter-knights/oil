import 'package:flutter_test/flutter_test.dart';
import 'package:oil/core/utils/search_text.dart';

void main() {
  test('Latin letters fold to lower case', () {
    expect(SearchText.fold('Castrol'), 'castrol');
  });

  test('spaces and dashes are dropped', () {
    expect(SearchText.fold(' عبد الله '), 'عبدالله');
    expect(SearchText.fold('20W-50'), SearchText.fold('20w 50'));
    expect(SearchText.fold('Mobil — 4 لتر'), 'mobil4لتر');
  });

  test('every alef with a hamza or madda folds to a bare alef', () {
    expect(SearchText.fold('أحمد'), 'احمد');
    expect(SearchText.fold('إيمان'), 'ايمان');
    expect(SearchText.fold('آمال'), 'امال');
    expect(SearchText.fold('ٱلزيت'), 'الزيت');
  });

  test('hamza on waw or yaa folds to the bare letter', () {
    expect(SearchText.fold('فؤاد'), 'فواد');
    expect(SearchText.fold('وائل'), 'وايل');
  });

  test('taa marbuta folds to haa', () {
    expect(SearchText.fold('وطنية'), 'وطنيه');
  });

  test('alef maqsura folds to yaa', () {
    expect(SearchText.fold('مصطفى'), 'مصطفي');
  });

  test('tashkeel and tatweel are dropped', () {
    expect(SearchText.fold('زَيْتُ'), 'زيت');
    expect(SearchText.fold('مـوبيل'), 'موبيل');
  });

  test('Arabic-Indic digits fold to ASCII', () {
    expect(SearchText.fold('١٠W-٤٠'), '10w40');
  });
}
