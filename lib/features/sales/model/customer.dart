import 'package:equatable/equatable.dart';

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
