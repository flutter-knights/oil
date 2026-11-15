import 'package:equatable/equatable.dart';

import '../../../core/utils/search_text.dart';

class Customer extends Equatable {
  final int id;
  final String name;
  final String? phone;
  final List<String> plates;

  const Customer({
    required this.id,
    required this.name,
    this.phone,
    this.plates = const [],
  });

  @override
  List<Object?> get props => [id, name, phone, plates];
}

extension CustomerMatch on Iterable<Customer> {
  Customer? named(String name) {
    final folded = SearchText.fold(name.trim());
    if (folded.isEmpty) return null;
    for (final customer in this) {
      if (SearchText.fold(customer.name) == folded) return customer;
    }
    return null;
  }
}

({String phone, bool fromMatch}) phoneAfterMatch({
  required Customer? before,
  required Customer? after,
  required String phone,
  required bool fromMatch,
}) {
  if (after == before) return (phone: phone, fromMatch: fromMatch);
  final kept = fromMatch ? '' : phone;
  final matched = after?.phone ?? '';
  return matched.isNotEmpty && kept.trim().isEmpty
      ? (phone: matched, fromMatch: true)
      : (phone: kept, fromMatch: false);
}
