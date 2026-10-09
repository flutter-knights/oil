import 'package:equatable/equatable.dart';

class ShopSettings extends Equatable {
  final String shopName;
  final String? shopPhone;
  final String? shopAddress;
  final int defaultMinSealed;

  const ShopSettings({
    required this.shopName,
    this.shopPhone,
    this.shopAddress,
    required this.defaultMinSealed,
  });

  @override
  List<Object?> get props => [
    shopName,
    shopPhone,
    shopAddress,
    defaultMinSealed,
  ];
}
