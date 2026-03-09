import '../domain/parent_signup_data.dart';
import 'child_lookup_repository.dart';

/// Mock implementation: returns sample children for any parent phone.
/// Replace with a real API call to your school/district database.
class MockChildLookupRepository implements ChildLookupRepository {
  @override
  Future<List<ChildInfo>> getChildrenByParentPhone(String parentPhone) async {
    await Future<void>.delayed(const Duration(milliseconds: 800));
    // Simulate lookup by phone: return 1–2 children. In production, call school API.
    if (parentPhone.endsWith('0') || parentPhone.endsWith('1')) {
      return [
        const ChildInfo(name: 'Alex Johnson', grade: '5', studentId: 'STU-2024-501'),
        const ChildInfo(name: 'Sam Johnson', grade: '3', studentId: 'STU-2024-302'),
      ];
    }
    return [
      const ChildInfo(name: 'Riley Smith', grade: '4', studentId: 'STU-2024-401'),
    ];
  }
}
