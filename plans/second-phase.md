# Phase 2 Implementation Brief: Authentication

> ส่งต่อจาก Phase 1 (ต้องทำ Phase 1 เสร็จก่อน — มี `AppDatabase` พร้อมใช้แล้ว) — ครอบคลุมเฉพาะ Phase 2 เท่านั้น

## บริบท

Firebase Authentication + Email/Password (ตัดสินใจแล้ว ไม่ใช้ Google/Apple Sign-In) — Firebase session จะ persist ค้างไว้เอง ไม่ต้อง login ใหม่ทุกครั้งที่เปิดแอพ

## ขอบเขตของ Phase 2 (ทำแค่นี้ ห้ามเกิน)
✅ ทำ: หน้า Login/Register/ลืมรหัสผ่าน, AuthGate routing ตาม auth state, หน้า Home placeholder ชั่วคราวไว้ทดสอบ login/logout loop ครบวงจร
❌ ไม่ทำใน Phase นี้:
- **Biometric lock** — อยู่ Phase 9 ไม่ใช่ Phase นี้
- **Sync engine / startAllListeners()** — อยู่ Phase 7
- **Onboarding จริง (ตั้งค่า accounts/categories)** — อยู่ Phase 3
- Home screen จริง — ทำแค่ placeholder ให้พอเทสต์ logout ได้

## ตัดสินใจเพิ่มสำหรับ Phase นี้
**ใช้ Riverpod เป็น state management** ตั้งแต่ Phase นี้เลย (ตามที่แนะนำไว้ในเอกสารก่อนหน้า) — auth state เป็น use case ที่เหมาะกับ provider pattern พอดี และจะใช้ต่อเนื่องกับ Drift `.watch()` ใน Phase ถัดๆ ไปด้วย

---

## Task 1: เพิ่ม Dependencies

```bash
flutter pub add firebase_auth
flutter pub add flutter_riverpod
```

---

## Task 2: โครงสร้างโฟลเดอร์ที่เพิ่มเข้ามา

```
lib/
  data/
    local/                          # (มีอยู่แล้วจาก Phase 1)
    auth/
      auth_repository.dart
      auth_error_mapper.dart
  providers/
    auth_provider.dart
  widgets/
    auth_gate.dart
  screens/
    splash_screen.dart
    home_placeholder_screen.dart
    auth/
      login_screen.dart
      register_screen.dart
      forgot_password_screen.dart
```

---

## Task 3: `auth_repository.dart`

```dart
import 'package:firebase_auth/firebase_auth.dart';

class AuthRepository {
  final FirebaseAuth _auth = FirebaseAuth.instance;

  Stream<User?> get authStateChanges => _auth.authStateChanges();

  String get currentUid {
    final user = _auth.currentUser;
    if (user == null) throw StateError('No authenticated user');
    return user.uid;
  }

  Future<void> signIn(String email, String password) {
    return _auth.signInWithEmailAndPassword(email: email, password: password);
  }

  Future<void> signUp(String email, String password) {
    return _auth.createUserWithEmailAndPassword(email: email, password: password);
  }

  Future<void> sendPasswordResetEmail(String email) {
    return _auth.sendPasswordResetEmail(email: email);
  }

  Future<void> signOut() {
    return _auth.signOut();
    // หมายเหตุ: Phase 7 จะเพิ่ม stopAllListeners() ก่อนบรรทัดนี้ตอนมี sync engine แล้ว
    // ห้ามลืมกลับมาแก้ตอนนั้น ไม่งั้นจะเจอ permission-denied error รัวๆ จาก security rules
  }
}
```

## Task 4: `auth_error_mapper.dart` — แปล error code เป็นข้อความไทย

```dart
import 'package:firebase_auth/firebase_auth.dart';

String mapFirebaseAuthError(FirebaseAuthException e) {
  switch (e.code) {
    case 'user-not-found':
    case 'wrong-password':
    case 'invalid-credential':
      return 'อีเมลหรือรหัสผ่านไม่ถูกต้อง';
    case 'email-already-in-use':
      return 'อีเมลนี้มีผู้ใช้งานแล้ว ลองเข้าสู่ระบบแทน';
    case 'weak-password':
      return 'รหัสผ่านต้องมีอย่างน้อย 8 ตัวอักษร';
    case 'invalid-email':
      return 'รูปแบบอีเมลไม่ถูกต้อง';
    case 'network-request-failed':
      return 'ไม่สามารถเชื่อมต่อได้ ลองใหม่อีกครั้ง';
    default:
      return 'เกิดข้อผิดพลาด ลองใหม่อีกครั้ง (${e.code})';
  }
}
```

---

## Task 5: `auth_provider.dart` (Riverpod)

```dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../data/auth/auth_repository.dart';

final authRepositoryProvider = Provider<AuthRepository>((ref) => AuthRepository());

final authStateProvider = StreamProvider<User?>((ref) {
  return ref.watch(authRepositoryProvider).authStateChanges;
});
```

---

## Task 6: `auth_gate.dart`

```dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/auth_provider.dart';
import '../screens/splash_screen.dart';
import '../screens/auth/login_screen.dart';
import '../screens/home_placeholder_screen.dart';

class AuthGate extends ConsumerWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authStateProvider);

    return authState.when(
      data: (user) =>
          user == null ? const LoginScreen() : const HomePlaceholderScreen(),
      loading: () => const SplashScreen(),
      error: (err, stack) =>
          Scaffold(body: Center(child: Text('เกิดข้อผิดพลาด: $err'))),
    );
  }
}
```

⚠️ **สังเกต**: ยังไม่มีการเช็ค biometric setting หรือเรียก `startAllListeners()` ตรงนี้ — Phase 9 กับ Phase 7 จะกลับมาแก้ widget นี้เพิ่ม logic สองอย่างนี้ทีหลัง ตอนนี้แค่ user == null ก็พอ

---

## Task 7: หน้าจอ Login/Register/Forgot Password

### `login_screen.dart`
```dart
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/auth_provider.dart';
import '../../data/auth/auth_error_mapper.dart';
import 'register_screen.dart';
import 'forgot_password_screen.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});
  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isLoading = false;
  String? _errorText;

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _isLoading = true;
      _errorText = null;
    });
    try {
      await ref.read(authRepositoryProvider).signIn(
            _emailController.text.trim(),
            _passwordController.text,
          );
      // สำเร็จ: AuthGate จะ rebuild ไปหน้า Home เองผ่าน stream
    } on FirebaseAuthException catch (e) {
      setState(() => _errorText = mapFirebaseAuthError(e));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Icon(Icons.account_balance_wallet, size: 56),
                const SizedBox(height: 12),
                const Text('บันทึกรายรับรายจ่าย',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w500)),
                const SizedBox(height: 32),
                TextFormField(
                  controller: _emailController,
                  decoration: const InputDecoration(labelText: 'อีเมล'),
                  keyboardType: TextInputType.emailAddress,
                  validator: (v) =>
                      (v == null || !v.contains('@')) ? 'กรอกอีเมลให้ถูกต้อง' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _passwordController,
                  decoration: const InputDecoration(labelText: 'รหัสผ่าน'),
                  obscureText: true,
                  validator: (v) =>
                      (v == null || v.isEmpty) ? 'กรอกรหัสผ่าน' : null,
                ),
                if (_errorText != null) ...[
                  const SizedBox(height: 8),
                  Text(_errorText!, style: const TextStyle(color: Colors.red, fontSize: 13)),
                ],
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const ForgotPasswordScreen())),
                    child: const Text('ลืมรหัสผ่าน?'),
                  ),
                ),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: _isLoading ? null : _submit,
                  child: _isLoading
                      ? const SizedBox(
                          height: 18, width: 18,
                          child: CircularProgressIndicator(strokeWidth: 2))
                      : const Text('เข้าสู่ระบบ'),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text('ยังไม่มีบัญชี?'),
                    TextButton(
                      onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => const RegisterScreen())),
                      child: const Text('สมัครสมาชิก'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
```

### `register_screen.dart`
โครงเดียวกับ `login_screen.dart` แต่:
- เพิ่มช่อง "ยืนยันรหัสผ่าน" พร้อม validator เช็คตรงกับช่องรหัสผ่านแรก (`v != _passwordController.text ? 'รหัสผ่านไม่ตรงกัน' : null`)
- validator ช่องรหัสผ่านหลัก เช็ค `v.length < 8 ? 'รหัสผ่านต้องมีอย่างน้อย 8 ตัวอักษร' : null` (เช็คฝั่ง client ก่อนยิง Firebase เลย ไม่ต้องรอ error กลับมา)
- ปุ่มเรียก `authRepository.signUp(...)` แทน `signIn(...)`
- ข้อความปุ่มเป็น "สมัครสมาชิก" และลิงก์ล่างเป็น "มีบัญชีอยู่แล้ว? เข้าสู่ระบบ" → `Navigator.pop(context)` กลับไปหน้า login

### `forgot_password_screen.dart`
- ช่องเดียว: email
- ปุ่ม "ส่งลิงก์รีเซ็ตรหัสผ่าน" → เรียก `authRepository.sendPasswordResetEmail(email)`
- สำเร็จ → เปลี่ยน UI เป็นข้อความ "ส่งอีเมลแล้ว ตรวจสอบกล่องจดหมายของคุณ" พร้อมปุ่ม "กลับไปเข้าสู่ระบบ" (`Navigator.pop`)
- error → ใช้ `mapFirebaseAuthError` เหมือนหน้าอื่น

### `splash_screen.dart`
```dart
import 'package:flutter/material.dart';

class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});
  @override
  Widget build(BuildContext context) {
    return const Scaffold(body: Center(child: CircularProgressIndicator()));
  }
}
```

### `home_placeholder_screen.dart` (ชั่วคราว ไว้ทดสอบ loop เท่านั้น)
```dart
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/auth_provider.dart';

class HomePlaceholderScreen extends ConsumerWidget {
  const HomePlaceholderScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final email = FirebaseAuth.instance.currentUser?.email ?? '-';
    return Scaffold(
      appBar: AppBar(title: const Text('Phase 2: Home Placeholder')),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('Login สำเร็จ: $email'),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () => ref.read(authRepositoryProvider).signOut(),
              child: const Text('ออกจากระบบ'),
            ),
          ],
        ),
      ),
    );
  }
}
```

---

## Task 8: ต่อเข้า `main.dart`

```dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart'; // ไฟล์ที่ flutterfire configure สร้างให้
import 'widgets/auth_gate.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(const ProviderScope(child: MyApp()));
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});
  @override
  Widget build(BuildContext context) {
    return const MaterialApp(home: AuthGate());
  }
}
```

⚠️ **หมายเหตุ**: `firebase_options.dart` ควรถูกสร้างไว้แล้วตั้งแต่รัน `flutterfire configure` ใน Phase 0 — ถ้ายังไม่มีไฟล์นี้ ให้กลับไปรันคำสั่งนั้นก่อน อย่าสร้างไฟล์นี้เอง

---

## Acceptance Criteria (Phase 2 เสร็จเมื่อ...)

- [ ] สมัครสมาชิกด้วย email+password ใหม่ → เข้า Home placeholder สำเร็จ
- [ ] กด "ออกจากระบบ" จาก Home placeholder → กลับมาหน้า Login
- [ ] Login กลับด้วย account เดิม → เข้า Home placeholder สำเร็จอีกครั้ง
- [ ] กรอกรหัสผ่านผิด → ขึ้นข้อความ "อีเมลหรือรหัสผ่านไม่ถูกต้อง" ไม่ crash
- [ ] สมัครด้วย email ที่มีอยู่แล้ว → ขึ้นข้อความ "อีเมลนี้มีผู้ใช้งานแล้ว ลองเข้าสู่ระบบแทน"
- [ ] กรอกรหัสผ่าน/ยืนยันรหัสผ่านไม่ตรงกันตอนสมัคร → ขึ้น error ทันทีที่ระดับ form validation (ไม่ต้องยิง Firebase เลย)
- [ ] กด "ลืมรหัสผ่าน?" → กรอกอีเมล → กด "ส่งลิงก์" → เห็นข้อความยืนยันว่าส่งแล้ว (เช็ค Firebase console หรืออีเมลจริงว่าได้รับ)
- [ ] **ปิดแอพแล้วเปิดใหม่ตอนยัง login ค้างอยู่** → ต้องข้ามหน้า Login ไปที่ Home placeholder ตรงๆ (ยืนยันว่า Firebase session persist ทำงานถูกต้อง)

## Out of Scope (อย่าทำใน Phase นี้)
- Biometric lock screen (Phase 9)
- Sync engine, `startAllListeners()`/`stopAllListeners()` จริง (Phase 7) — คอมเมนต์ placeholder ไว้ในโค้ดพอ
- Onboarding จริง (ตั้งค่า accounts/categories/fixed cost) — Phase 3
- Home screen ของจริง — placeholder พอสำหรับ Phase นี้
- Visual polish ให้ตรงมอคอัพเป๊ะๆ — เน้นให้ flow ทำงานถูกต้องก่อน ค่อยขัดผิวทีหลังได้

---
*เอกสารอ้างอิงเพิ่มเติม: `ux-ui-design.md` ข้อ 3 (auth flow เต็ม), `sync-engine-and-rules-design.md` ข้อ 2 (auth integration ฉบับเต็มที่จะกลับมาทำใน Phase 7/9)*