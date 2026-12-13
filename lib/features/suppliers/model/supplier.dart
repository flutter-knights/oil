import 'package:equatable/equatable.dart';

class Supplier extends Equatable {
  final int id;
  final String name;
  final String? phone;

  const Supplier({required this.id, required this.name, this.phone});

  @override
  List<Object?> get props => [id, name, phone];
}
