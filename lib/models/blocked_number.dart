import 'package:hive/hive.dart';

part 'blocked_number.g.dart';

@HiveType(typeId: 0)
class BlockedNumber extends HiveObject {
  @HiveField(0)
  String number;

  @HiveField(1)
  bool isPermanent;

  @HiveField(2)
  DateTime blockedDate;

  @HiveField(3)
  DateTime? expiryDate;

  BlockedNumber({
    required this.number,
    required this.isPermanent,
    required this.blockedDate,
    this.expiryDate,
  });
}