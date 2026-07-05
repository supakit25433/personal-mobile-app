# Phase 1 Implementation Brief: โครงโปรเจกต์ + Local Database

> เอกสารนี้เขียนขึ้นเพื่อส่งให้ Claude Code ทำงานต่อโดยเฉพาะ — ครอบคลุมเฉพาะ Phase 1 เท่านั้น (ดูภาพรวมทั้งหมดที่ `expense-tracker-app-notes.md`)

## บริบท

แอพบันทึกรายรับ-รายจ่ายส่วนตัว Flutter (iOS/Android) — local-first architecture, Drift (SQLite) เป็น local source of truth, sync ผ่าน Firestore (ยังไม่ทำใน Phase นี้), เข้ารหัส local DB ด้วย sqlcipher

## Prerequisite (ควรทำเสร็จแล้วก่อนเริ่ม Phase นี้)
- รัน `flutter create` สร้างโปรเจกต์แล้ว
- รัน `flutterfire configure` เชื่อม Firebase แล้ว (ไฟล์ config มีอยู่ในโปรเจกต์)

## ขอบเขตของ Phase 1 (ทำแค่นี้ ห้ามเกิน)
✅ ทำ: Drift schema ครบทุกตาราง, เข้ารหัส local DB, seed default categories, สร้างโปรเจกต์ให้ compile ผ่านและรันได้
❌ ไม่ทำใน Phase นี้: หน้าจอ UI จริง, Firebase Auth, Firestore sync, business logic ของแต่ละ feature — ทำ Phase ถัดๆ ไป

---

## Task 1: เพิ่ม Dependencies

รันทีละคำสั่ง (ห้าม copy เลขเวอร์ชันจากที่ไหน ปล่อยให้ pub resolve เอง):

```bash
flutter pub add drift
flutter pub add sqlcipher_flutter_libs
flutter pub add flutter_secure_storage
flutter pub add path_provider
flutter pub add path
flutter pub add uuid

flutter pub add --dev drift_dev
flutter pub add --dev build_runner
```

(Dependencies สำหรับ Firebase/Auth/state management จะเพิ่มใน Phase หลังจากนี้ ไม่ต้องเพิ่มตอนนี้)

---

## Task 2: โครงสร้างโฟลเดอร์

```
lib/
  data/
    local/
      database.dart                 # Drift database class หลัก
      db_encryption.dart             # จัดการ sqlcipher key
      tables/
        accounts_table.dart
        categories_table.dart
        fixed_costs_table.dart
        monthly_periods_table.dart
        transactions_table.dart
        budgets_table.dart
        investment_assets_table.dart
        investment_transactions_table.dart
        sync_queue_table.dart
      seed/
        default_categories_seed.dart
  main.dart
```

---

## Task 3: เขียน Table Definitions

สร้างไฟล์แยกตามตารางด้านล่าง ทุกไฟล์ `import 'package:drift/drift.dart';`

### `accounts_table.dart`
```dart
enum AccountType { bank, eWallet, cash, other }

class Accounts extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get type => textEnum<AccountType>()();
  IntColumn get updatedAt => integer()();
  BoolColumn get isDeleted => boolean().withDefault(const Constant(false))();
  @override
  Set<Column> get primaryKey => {id};
}
```

### `categories_table.dart`
```dart
enum EntryType { income, expense, transfer }

class Categories extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get type => textEnum<EntryType>()();
  TextColumn get icon => text().nullable()();
  IntColumn get updatedAt => integer()();
  BoolColumn get isDeleted => boolean().withDefault(const Constant(false))();
  @override
  Set<Column> get primaryKey => {id};
}
```

### `fixed_costs_table.dart`
```dart
class FixedCosts extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  IntColumn get amountMinor => integer()();
  TextColumn get categoryId => text()();
  TextColumn get accountId => text().nullable()();
  IntColumn get dayOfMonth => integer().nullable()();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
  IntColumn get updatedAt => integer()();
  BoolColumn get isDeleted => boolean().withDefault(const Constant(false))();
  @override
  Set<Column> get primaryKey => {id};
}
```

### `monthly_periods_table.dart`
```dart
class MonthlyPeriods extends Table {
  TextColumn get id => text()(); // deterministic: 'period_{year}_{month:02d}'
  IntColumn get year => integer()();
  IntColumn get month => integer()();
  DateTimeColumn get generatedAt => dateTime()();
  IntColumn get updatedAt => integer()();
  BoolColumn get isDeleted => boolean().withDefault(const Constant(false))();
  @override
  Set<Column> get primaryKey => {id};
}
```

### `transactions_table.dart`
```dart
class Transactions extends Table {
  TextColumn get id => text()();
  TextColumn get monthlyPeriodId => text()();
  TextColumn get type => textEnum<EntryType>()();

  TextColumn get categoryId => text().nullable()();
  TextColumn get accountId => text().nullable()();
  TextColumn get fromAccountId => text().nullable()(); // ใช้กับ transfer
  TextColumn get toAccountId => text().nullable()();   // ใช้กับ transfer

  TextColumn get currency => text().withDefault(const Constant('THB'))();
  IntColumn get amountMinor => integer()();
  IntColumn get amountBaseMinor => integer()(); // แปลงเป็นสตางค์ THB แล้ว ใช้ summary เสมอ
  RealColumn get exchangeRate => real().nullable()();

  TextColumn get description => text().nullable()();
  DateTimeColumn get transactionDate => dateTime()();
  TextColumn get sourceFixedCostId => text().nullable()();

  IntColumn get updatedAt => integer()();
  BoolColumn get isDeleted => boolean().withDefault(const Constant(false))();
  @override
  Set<Column> get primaryKey => {id};
}
```

### `budgets_table.dart`
```dart
class Budgets extends Table {
  TextColumn get id => text()(); // deterministic: 'budget_{monthlyPeriodId}_{categoryId}'
  TextColumn get monthlyPeriodId => text()();
  TextColumn get categoryId => text()();
  IntColumn get limitAmountMinor => integer()();
  IntColumn get updatedAt => integer()();
  BoolColumn get isDeleted => boolean().withDefault(const Constant(false))();
  @override
  Set<Column> get primaryKey => {id};
}
```

### `investment_assets_table.dart`
```dart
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
```

### `investment_transactions_table.dart`
```dart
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
```

### `sync_queue_table.dart`
```dart
class SyncQueue extends Table {
  TextColumn get id => text()();
  TextColumn get entityType => text()(); // 'transaction' | 'category' | 'account' | 'budget' | 'fixed_cost' | 'monthly_period' | 'investment_asset' | 'investment_transaction'
  TextColumn get entityId => text()();
  TextColumn get payload => text()(); // JSON snapshot
  DateTimeColumn get createdAt => dateTime()();
  IntColumn get retryCount => integer().withDefault(const Constant(0))();
  @override
  Set<Column> get primaryKey => {id};
}
```

---

## Task 4: Database Encryption Key (`db_encryption.dart`)

```dart
import 'dart:math';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

const _keyStorageKey = 'db_encryption_key';

Future<String> getOrCreateDbEncryptionKey() async {
  const storage = FlutterSecureStorage();
  String? key = await storage.read(key: _keyStorageKey);
  if (key == null) {
    key = _generateRandomHexKey(32);
    await storage.write(key: _keyStorageKey, value: key);
  }
  return key;
}

String _generateRandomHexKey(int byteLength) {
  final random = Random.secure();
  final bytes = List<int>.generate(byteLength, (_) => random.nextInt(256));
  return bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
}
```

⚠️ **สำคัญ**: key นี้สุ่มต่อเครื่อง เก็บใน iOS Keychain / Android Keystore ผ่าน `flutter_secure_storage` — **ไม่ผูกกับรหัสผ่าน Firebase** (ดูเหตุผลใน `sync-engine-and-rules-design.md` ข้อ 2.2 ถ้าอยากเข้าใจที่มา)

---

## Task 5: Database Class (`database.dart`)

```dart
import 'dart:io';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqlcipher_flutter_libs/sqlcipher_flutter_libs.dart';

import 'db_encryption.dart';
import 'tables/accounts_table.dart';
import 'tables/categories_table.dart';
import 'tables/fixed_costs_table.dart';
import 'tables/monthly_periods_table.dart';
import 'tables/transactions_table.dart';
import 'tables/budgets_table.dart';
import 'tables/investment_assets_table.dart';
import 'tables/investment_transactions_table.dart';
import 'tables/sync_queue_table.dart';

part 'database.g.dart';

@DriftDatabase(tables: [
  Accounts,
  Categories,
  FixedCosts,
  MonthlyPeriods,
  Transactions,
  Budgets,
  InvestmentAssets,
  InvestmentTransactions,
  SyncQueue,
])
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  @override
  int get schemaVersion => 1;
}

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final dbFolder = await getApplicationDocumentsDirectory();
    final file = File(p.join(dbFolder.path, 'expense_tracker.sqlite'));
    final key = await getOrCreateDbEncryptionKey();

    return NativeDatabase.createInBackground(
      file,
      setup: (rawDb) {
        rawDb.execute("PRAGMA key = '$key';");
      },
    );
  });
}
```

⚠️ **หมายเหตุสำหรับ Claude Code**: API ที่แน่นอนของ `sqlcipher_flutter_libs` (โดยเฉพาะการตั้ง `PRAGMA key`) อาจต่างจากนี้เล็กน้อยขึ้นกับเวอร์ชันที่ resolve มา — ให้เช็ค README/ตัวอย่างของ package เวอร์ชันที่ติดตั้งจริงประกอบด้วย ถ้า API ต่างไปให้ปรับตามเอกสารจริงของ package นั้น

หลังสร้างไฟล์นี้ รัน:
```bash
dart run build_runner build --delete-conflicting-outputs
```

---

## Task 6: Seed Default Categories (`default_categories_seed.dart`)

```dart
import 'package:uuid/uuid.dart';
import '../database.dart';
import '../tables/categories_table.dart';

const _expenseCategories = [
  'อาหารและเครื่องดื่ม',
  'เดินทาง/น้ำมัน',
  'ที่พัก/ผ่อนบ้าน',
  'ค่าน้ำค่าไฟค่าอินเทอร์เน็ต',
  'บันเทิง/สังสรรค์',
  'สุขภาพ/การแพทย์',
  'ช้อปปิ้ง/เสื้อผ้า',
  'การศึกษา',
  'ประกันภัย',
  'ของใช้ส่วนตัว/ในบ้าน',
  'ผ่อนรถ/ค่าน้ำมันรถ',
  'อื่นๆ',
];

const _incomeCategories = [
  'เงินเดือน',
  'รายได้เสริม/ฟรีแลนซ์',
  'โบนัส',
  'เงินปันผล/ดอกเบี้ย',
  'ของขวัญ/ได้รับจากผู้อื่น',
  'อื่นๆ',
];

Future<void> seedDefaultCategoriesIfEmpty(AppDatabase db) async {
  final existing = await db.select(db.categories).get();
  if (existing.isNotEmpty) return; // ทำครั้งเดียว ไม่ seed ซ้ำ

  const uuid = Uuid();
  final now = DateTime.now().millisecondsSinceEpoch;

  for (final name in _expenseCategories) {
    await db.into(db.categories).insert(CategoriesCompanion.insert(
          id: uuid.v4(),
          name: name,
          type: EntryType.expense,
          updatedAt: now,
        ));
  }
  for (final name in _incomeCategories) {
    await db.into(db.categories).insert(CategoriesCompanion.insert(
          id: uuid.v4(),
          name: name,
          type: EntryType.income,
          updatedAt: now,
        ));
  }
}
```

---

## Task 7: ต่อเข้า `main.dart` (แค่พอตรวจสอบว่าใช้งานได้ ยังไม่ต้องมี UI จริง)

```dart
import 'package:flutter/material.dart';
import 'data/local/database.dart';
import 'data/local/seed/default_categories_seed.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final db = AppDatabase();
  await seedDefaultCategoriesIfEmpty(db);

  final categories = await db.select(db.categories).get();
  debugPrint('Seeded categories count: ${categories.length}'); // ควรได้ 18 (12 expense + 6 income)

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});
  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      home: Scaffold(body: Center(child: Text('Phase 1: Local DB OK'))),
    );
  }
}
```

---

## Acceptance Criteria (Phase 1 เสร็จเมื่อ...)

- [ ] `flutter pub get` ผ่านไม่มี error
- [ ] `dart run build_runner build` สร้าง `database.g.dart` สำเร็จไม่มี error
- [ ] แอพรันได้จริงบน emulator/simulator อย่างน้อย 1 แพลตฟอร์ม โชว์ "Phase 1: Local DB OK"
- [ ] Debug log แสดง "Seeded categories count: 18" ตอนรันครั้งแรก
- [ ] ปิดแอพแล้วเปิดใหม่ → seed count ต้องยังเป็น 18 (ไม่ seed ซ้ำเป็น 36)
- [ ] ไฟล์ database จริงถูกสร้างในเครื่อง และเปิดด้วย SQLite browser ทั่วไปแบบไม่ใส่ key ไม่ได้ (ยืนยันว่าเข้ารหัสจริง)
- [ ] ลบแอพแล้วติดตั้งใหม่ → encryption key เดิมหายไป (เพราะ secure storage ผูกกับ app install) ได้ key ใหม่ ไม่ error ตอนสร้าง DB ใหม่

## Out of Scope (อย่าทำใน Phase นี้)
- หน้าจอ Login/Register/UI อื่นๆ
- Firebase Auth, Firestore, sync logic ใดๆ
- CRUD operations ของ business logic (add transaction ฯลฯ) — แค่ตาราง schema พอ
- State management (Riverpod ฯลฯ) — ยังไม่ต้องตั้ง

---
*เอกสารอ้างอิงเพิ่มเติม (ถ้า Claude Code ต้องการบริบทลึกกว่านี้): `schema-design.md`, `expense-tracker-app-notes.md`, `sync-engine-and-rules-design.md`*