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
