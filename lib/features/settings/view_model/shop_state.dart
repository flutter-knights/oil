import 'package:equatable/equatable.dart';

import '../../../core/error/failures.dart';
import '../../../core/error/field_error.dart';

enum ShopStatus { editing, inProgress, saved, failed }

final class ShopState extends Equatable {
  final String name;
  final String phone;
  final String address;
  final FieldError? error;
  final ShopStatus status;
  final Failure? failure;

  const ShopState({
    this.name = '',
    this.phone = '',
    this.address = '',
    this.error,
    this.status = ShopStatus.editing,
    this.failure,
  });

  bool get isBusy => switch (status) {
    ShopStatus.inProgress || ShopStatus.saved => true,
    ShopStatus.editing || ShopStatus.failed => false,
  };

  ShopState copyWith({
    String? name,
    String? phone,
    String? address,
    FieldError? Function()? error,
    ShopStatus? status,
    Failure? Function()? failure,
  }) {
    return ShopState(
      name: name ?? this.name,
      phone: phone ?? this.phone,
      address: address ?? this.address,
      error: error == null ? this.error : error(),
      status: status ?? this.status,
      failure: failure == null ? this.failure : failure(),
    );
  }

  @override
  List<Object?> get props => [name, phone, address, error, status, failure];
}
