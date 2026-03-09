import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'auth_repository.dart';
import 'child_lookup_repository.dart';
import 'mock_auth_repository.dart';
import 'mock_child_lookup_repository.dart';

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return MockAuthRepository();
});

final driverAuthRepositoryProvider = Provider<AuthRepository>((ref) {
  return MockAuthRepository();
});

final childLookupRepositoryProvider = Provider<ChildLookupRepository>((ref) {
  return MockChildLookupRepository();
});
