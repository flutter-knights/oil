import 'package:flutter_test/flutter_test.dart';
import 'package:oil/core/utils/search_text.dart';

void main() {
  test('Latin letters fold to lower case', () {
    expect(SearchText.fold('Mobil 1'), 'mobil 1');
  });

  test('every alef with a hamza or madda folds to a bare alef', () {
    expect(SearchText.fold('أحمد'), 'احمد');
    expect(SearchText.fold('إيمان'), 'ايمان');
    expect(SearchText.fold('آمال'), 'امال');
    expect(SearchText.fold('ٱلزيت'), 'الزيت');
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
    expect(SearchText.fold('١٠W-٤٠'), '10w-40');
  });
}
