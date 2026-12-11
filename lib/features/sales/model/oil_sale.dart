import 'package:equatable/equatable.dart';

class OilSale extends Equatable {
  final int customerId;
  final String customerName;
  final String? phone;
  final String? plate;
  final DateTime at;
  final String grade;

  const OilSale({
    required this.customerId,
    required this.customerName,
    this.phone,
    this.plate,
    required this.at,
    required this.grade,
  });

  @override
  List<Object?> get props => [
    customerId,
    customerName,
    phone,
    plate,
    at,
    grade,
  ];
}
