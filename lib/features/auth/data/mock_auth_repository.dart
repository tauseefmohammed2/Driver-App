import 'dart:async';

import '../domain/app_user.dart';
import 'auth_repository.dart';

class MockAuthRepository implements AuthRepository {
  MockAuthRepository() {
    // Seed a couple of demo accounts.
    _createInitialUsers();
  }

  final _controller = StreamController<AppUser?>.broadcast();
  final Map<String, _MockUserRecord> _users = {};

  AppUser? _currentUser;

  @override
  Stream<AppUser?> authStateChanges() => _controller.stream;

  @override
  Future<AppUser?> signIn({
    required String email,
    required String password,
    required UserRole role,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 400));

    final key = _userKey(email, role);
    final record = _users[key];

    // Phone + OTP: email is phone@parent.tracker or phone@driver.tracker
    final isPhoneLogin = (email.endsWith('@parent.tracker') && role == UserRole.parent) ||
        (email.endsWith('@driver.tracker') && role == UserRole.driver);
    final isOtp = password.length == 6 && RegExp(r'^\d+$').hasMatch(password);

    if (record != null) {
      // Existing user (signed up or demo): accept password or any 6-digit OTP for phone logins
      if (record.password != password && !(isPhoneLogin && isOtp)) {
        return null;
      }
      _currentUser = record.user;
      _controller.add(_currentUser);
      return _currentUser;
    }

    // New phone login: accept any 6-digit OTP and return a synthetic user
    if (isPhoneLogin && isOtp) {
      final phone = email.replaceFirst(RegExp(r'@(parent|driver)\.tracker$'), '');
      final name = role == UserRole.parent ? 'Parent' : 'Driver';
      final user = AppUser(id: key, name: name, email: email, role: role);
      _currentUser = user;
      _controller.add(_currentUser);
      return user;
    }

    return null;
  }

  @override
  Future<AppUser> signUp({
    required String name,
    required String email,
    required String password,
    required UserRole role,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 400));

    final key = _userKey(email, role);
    if (_users.containsKey(key)) {
      throw StateError('User already exists for this role and email.');
    }

    final user = AppUser(
      id: key,
      name: name,
      email: email,
      role: role,
    );

    _users[key] = _MockUserRecord(user: user, password: password);
    _currentUser = user;
    _controller.add(_currentUser);
    return user;
  }

  @override
  Future<void> signOut() async {
    await Future<void>.delayed(const Duration(milliseconds: 200));
    _currentUser = null;
    _controller.add(null);
  }

  String _userKey(String email, UserRole role) => '${role.name}::$email';

  void _createInitialUsers() {
    final parent = AppUser(
      id: _userKey('parent@example.com', UserRole.parent),
      name: 'Demo Parent',
      email: 'parent@example.com',
      role: UserRole.parent,
    );

    final driver = AppUser(
      id: _userKey('driver@example.com', UserRole.driver),
      name: 'Demo Driver',
      email: 'driver@example.com',
      role: UserRole.driver,
    );

    _users[parent.id] = _MockUserRecord(user: parent, password: 'password123');
    _users[driver.id] = _MockUserRecord(user: driver, password: 'password123');
  }
}

class _MockUserRecord {
  _MockUserRecord({required this.user, required this.password});

  final AppUser user;
  final String password;
}

