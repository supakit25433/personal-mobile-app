import 'package:drift/drift.dart';

enum InvestmentTxnType { buy, sell }

class InvestmentTransactions extends Table {
  TextColumn get id => text()();
  TextColumn get assetId => text()();
  TextColumn get type => textEnum<InvestmentTxnType>()();
  DateTimeColumn get transactionDate => dateTime()();
  RealColumn get quantity => real()();
  RealColumn get pricePerUnit => real()();
  RealColumn get fees => real().withDefault(const Constant(0))();
  RealColumn get exchangeRateAtTime => real().withDefault(const Constant(1))();
  IntColumn get totalAmountBaseMinor => integer()();
  TextColumn get accountId => text().nullable()();
  TextColumn get note => text().nullable()();
  IntColumn get updatedAt => integer()();
  BoolColumn get isDeleted => boolean().withDefault(const Constant(false))();
  @override
  Set<Column> get primaryKey => {id};
}
