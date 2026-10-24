import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/l10n/gen/app_localizations.dart';

void main() {
  final ar = lookupAppLocalizations(const Locale('ar'));
  final en = lookupAppLocalizations(const Locale('en'));

  test('a piece reads as 05, 04 and 03b say it', () {
    expect(ar.byPiece, 'بيتباع بالقطعة');
    expect(ar.byPieceHint, 'زي الفلاتر: اسم عام بسعر وتكلفة متوسطين');
    expect(ar.pieceIdentity, 'سعر وتكلفة متوسطين');
    expect(ar.saleModePiece, 'بالقطعة');
    expect(ar.averageCost, 'متوسط التكلفة');
    expect(ar.averagePrice, 'متوسط السعر');
    expect(ar.pieceCount, 'العدد');
    expect(ar.piecePrice, 'سعر القطعة');
    expect(ar.saleLinePiece, 'قطعة');
    expect(ar.pricePiece('150'), 'القطعة 150');
    expect(ar.saleLineDiscountPiece('10'), 'خصم 10 على القطعة');
  });

  test('piece counts take the Arabic plural forms', () {
    expect(ar.stockPieces(0), '0 قطعة');
    expect(ar.stockPieces(1), 'قطعة واحدة');
    expect(ar.stockPieces(2), 'قطعتين');
    expect(ar.stockPieces(5), '5 قطع');
    expect(ar.stockPieces(11), '11 قطعة');
    expect(ar.saleLinePieces(1), '1 قطعة');
    expect(ar.saleLinePieces(2), '2 قطعة');
    expect(ar.saleLinePieces(5), '5 قطع');
    expect(ar.saleLinePieces(11), '11 قطعة');
  });

  test('a taken piece name reads as a field error', () {
    expect(ar.fieldDuplicateName, 'فيه صنف بنفس الاسم');
    expect(en.fieldDuplicateName, 'Another product has this name');
  });

  test('every piece string has English', () {
    expect(en.byPiece, 'Sold by the piece');
    expect(
      en.byPieceHint,
      'Like filters: one general name at an average price and cost',
    );
    expect(en.pieceIdentity, 'Average price and cost');
    expect(en.saleModePiece, 'By the piece');
    expect(en.averageCost, 'Average cost');
    expect(en.averagePrice, 'Average price');
    expect(en.pieceCount, 'Count');
    expect(en.piecePrice, 'Piece price');
    expect(en.saleLinePiece, 'Piece');
    expect(en.pricePiece('150'), 'piece 150');
    expect(en.saleLineDiscountPiece('10'), '10 off each piece');
    expect(en.stockPieces(1), '1 piece');
    expect(en.stockPieces(5), '5 pieces');
    expect(en.saleLinePieces(2), '2 pieces');
  });
}
