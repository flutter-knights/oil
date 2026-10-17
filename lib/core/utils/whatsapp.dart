final _nonDigits = RegExp(r'\D');

String? whatsappNumber(String? phone) {
  if (phone == null) return null;
  var digits = phone.replaceAll(_nonDigits, '');
  if (digits.startsWith('00')) digits = digits.substring(2);
  if (digits.length == 11 && digits.startsWith('01')) {
    return '20${digits.substring(1)}';
  }
  return digits.isEmpty ? null : digits;
}

Uri whatsappUri(String number, String text) =>
    Uri.parse('https://wa.me/$number?text=${Uri.encodeComponent(text)}');
