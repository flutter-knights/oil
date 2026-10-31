import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/l10n/gen/app_localizations.dart';

void main() {
  final ar = lookupAppLocalizations(const Locale('ar'));
  final en = lookupAppLocalizations(const Locale('en'));

  test('the card reads as 09 draws it, with its undrawn lines', () {
    expect(ar.backupTitle, 'النسخ الاحتياطي · Google Drive');
    expect(ar.backupLast('النهارده 2:14 م'), 'آخر نسخة: النهارده 2:14 م');
    expect(ar.backupDayTime('النهارده', '2:14 م'), 'النهارده 2:14 م');
    expect(ar.backupNever, 'لسه ما اتعملتش نسخة');
    expect(ar.backupRunning, 'بيتنسخ دلوقتي…');
    expect(ar.backupRestoring, 'بيسترجع النسخة…');
    expect(ar.backupWaiting, 'هيتنسخ أول ما النت يرجع');
    expect(ar.backupFailedLine, 'آخر محاولة نسخ ما نجحتش');
    expect(ar.backupNote, 'بيحتفظ بآخر 3 نسخ · بيكمل لوحده أول ما النت يرجع');
    expect(ar.backupNow, 'نسخ دلوقتي');
    expect(ar.backupRestore, 'استرجاع نسخة');
  });

  test('the outcomes, the sheets and the pill read in Arabic', () {
    expect(ar.backupDone, 'اتعملت نسخة احتياطية');
    expect(ar.backupRestored, 'اترجعت النسخة');
    expect(ar.backupChoose, 'اختار نسخة');
    expect(ar.backupNoCopies, 'مفيش نسخ على حساب جوجل ده');
    expect(ar.restoreConfirmTitle, 'ترجّع النسخة دي؟');
    expect(
      ar.restoreConfirmBody,
      'كل بيانات المحل اللي على الموبايل ده هتتمسح وتتبدّل ببيانات النسخة دي.',
    );
    expect(
      ar.restorePendingWarning,
      'في تغييرات على الموبايل ده لسه ما اتنسختش وهتضيع.',
    );
    expect(ar.backupFoundTitle, 'في نسخ على الحساب ده');
    expect(
      ar.backupFoundBody('امبارح 9:30 م'),
      'آخر نسخة: امبارح 9:30 م. لو نسخت الموبايل ده، نسخه هتاخد مكان القديمة.',
    );
    expect(ar.backupThisPhone, 'نسخ الموبايل ده');
    expect(ar.backupPill('2:14 م'), 'آخر نسخة 2:14 م');
    expect(ar.backupPillOff, 'فعّل النسخ');
    expect(ar.backupPillFailed, 'النسخ واقف');
  });

  test('the failures read in Arabic', () {
    expect(ar.networkError, 'مفيش نت، اتأكد من الاتصال وحاول تاني');
    expect(ar.googleAccountError, 'ما قدرناش نوصل لحساب جوجل، حاول تاني');
    expect(ar.backupIncompatible, 'النسخة دي معمولة بإصدار تاني من البرنامج');
    expect(ar.backupInvalid, 'الملف ده مش نسخة سليمة');
  });

  test('every backup string has English', () {
    expect(en.backupTitle, 'Backup · Google Drive');
    expect(en.backupLast('Today 2:14 PM'), 'Last backup: Today 2:14 PM');
    expect(en.backupDayTime('Today', '2:14 PM'), 'Today 2:14 PM');
    expect(en.backupNever, 'No backup yet');
    expect(en.backupRunning, 'Backing up…');
    expect(en.backupRestoring, 'Restoring…');
    expect(en.backupWaiting, 'Backs up when the internet is back');
    expect(en.backupFailedLine, "The last backup didn't go through");
    expect(
      en.backupNote,
      'Keeps the last 3 copies · resumes on its own when the internet is back',
    );
    expect(en.backupNow, 'Back up now');
    expect(en.backupRestore, 'Restore a copy');
    expect(en.backupDone, 'Backed up');
    expect(en.backupRestored, 'Copy restored');
    expect(en.backupChoose, 'Choose a copy');
    expect(en.backupNoCopies, 'No copies on this Google account');
    expect(en.restoreConfirmTitle, 'Restore this copy?');
    expect(
      en.restoreConfirmBody,
      "All the shop's data on this phone will be replaced with this copy's.",
    );
    expect(
      en.restorePendingWarning,
      "This phone has changes that aren't backed up yet; they will be lost.",
    );
    expect(en.backupFoundTitle, 'This account already has copies');
    expect(
      en.backupFoundBody('Yesterday 9:30 PM'),
      'Last copy: Yesterday 9:30 PM. Backing up this phone replaces the old '
      'copies.',
    );
    expect(en.backupThisPhone, 'Back up this phone');
    expect(en.backupPill('2:14 PM'), 'Last backup 2:14 PM');
    expect(en.backupPillOff, 'Turn on backup');
    expect(en.backupPillFailed, 'Backup stopped');
    expect(en.networkError, 'No internet. Check the connection and try again.');
    expect(
      en.googleAccountError,
      "Couldn't reach the Google account. Try again.",
    );
    expect(
      en.backupIncompatible,
      'This copy was made by another version of the app.',
    );
    expect(en.backupInvalid, "This file isn't a valid copy.");
  });
}
