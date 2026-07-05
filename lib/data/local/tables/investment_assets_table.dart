import 'package:drift/drift.dart';

enum AssetType { thaiStock, usStock, gold, mutualFund, fcd }

class InvestmentAssets extends Table {
  TextColumn get id => text()();
  TextColumn get assetType => textEnum<AssetType>()();
  TextColumn get symbol => text()();
  TextColumn get name => text().nullable()();
  TextColumn get currency => text()();
  RealColumn get currentPricePerUnit => real().withDefault(const Constant(0))();
  RealColumn get currentExchangeRate => real().withDefault(const Constant(1))();
  DateTimeColumn get priceUpdatedAt => dateTime().nullable()();
  IntColumn get updatedAt => integer()();
  BoolColumn get isDeleted => boolean().withDefault(const Constant(false))();
  @override
  Set<Column> get primaryKey => {id};
}
