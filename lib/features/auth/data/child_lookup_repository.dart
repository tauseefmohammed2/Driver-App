import '../domain/parent_signup_data.dart';

/// Fetches child/student details from school (or district) database by parent identifier.
/// In production this would call a real API keyed by parent phone or guardian ID.
abstract class ChildLookupRepository {
  /// Returns children linked to this parent (e.g. by father's or primary guardian's phone).
  Future<List<ChildInfo>> getChildrenByParentPhone(String parentPhone);
}
