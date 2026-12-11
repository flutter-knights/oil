import 'package:equatable/equatable.dart';

enum BalanceLineError { empty, missingAmount }

class MessageSettings extends Equatable {
  static const amountTag = '{owed}';
  static const maxLineLength = 80;

  final bool onCash;
  final bool onDebt;
  final String? balanceLine;

  const MessageSettings({
    this.onCash = true,
    this.onDebt = true,
    this.balanceLine,
  });

  bool showsFor({required bool isDebt}) => isDebt ? onDebt : onCash;

  static BalanceLineError? lineError(String line) {
    final text = line.trim();
    if (text.isEmpty) return BalanceLineError.empty;
    if (!text.contains(amountTag)) return BalanceLineError.missingAmount;
    return null;
  }

  MessageSettings copyWith({
    bool? onCash,
    bool? onDebt,
    String? Function()? balanceLine,
  }) => MessageSettings(
    onCash: onCash ?? this.onCash,
    onDebt: onDebt ?? this.onDebt,
    balanceLine: balanceLine == null ? this.balanceLine : balanceLine(),
  );

  Map<String, dynamic> toJson() => {
    'onCash': onCash,
    'onDebt': onDebt,
    'balanceLine': balanceLine,
  };

  factory MessageSettings.fromJson(Map<String, dynamic> json) {
    final cash = json['onCash'];
    final debt = json['onDebt'];
    final line = json['balanceLine'];
    return MessageSettings(
      onCash: cash is bool ? cash : true,
      onDebt: debt is bool ? debt : true,
      balanceLine: line is String && lineError(line) == null ? line : null,
    );
  }

  @override
  List<Object?> get props => [onCash, onDebt, balanceLine];
}
