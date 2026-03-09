/// Data collected during the parent sign-up flow.

class ParentSignupData {
  const ParentSignupData({
    this.motherName,
    this.motherPhone,
    this.motherEmail,
    this.fatherName,
    this.fatherPhone,
    this.fatherEmail,
    this.motherOtp,
    this.fatherOtp,
    this.children = const [],
    this.pickupLat,
    this.pickupLng,
    this.pickupAddressLabel,
    this.selectedBusId,
    this.notifyMinutesBefore = 10,
  });

  final String? motherName;
  final String? motherPhone;
  final String? motherEmail;
  final String? fatherName;
  final String? fatherPhone;
  final String? fatherEmail;
  final String? motherOtp;
  final String? fatherOtp;
  final List<ChildInfo> children;
  final double? pickupLat;
  final double? pickupLng;
  final String? pickupAddressLabel;
  final String? selectedBusId;
  final int notifyMinutesBefore;

  ParentSignupData copyWith({
    String? motherName,
    String? motherPhone,
    String? motherEmail,
    String? fatherName,
    String? fatherPhone,
    String? fatherEmail,
    String? motherOtp,
    String? fatherOtp,
    List<ChildInfo>? children,
    double? pickupLat,
    double? pickupLng,
    String? pickupAddressLabel,
    String? selectedBusId,
    int? notifyMinutesBefore,
  }) {
    return ParentSignupData(
      motherName: motherName ?? this.motherName,
      motherPhone: motherPhone ?? this.motherPhone,
      motherEmail: motherEmail ?? this.motherEmail,
      fatherName: fatherName ?? this.fatherName,
      fatherPhone: fatherPhone ?? this.fatherPhone,
      fatherEmail: fatherEmail ?? this.fatherEmail,
      motherOtp: motherOtp ?? this.motherOtp,
      fatherOtp: fatherOtp ?? this.fatherOtp,
      children: children ?? this.children,
      pickupLat: pickupLat ?? this.pickupLat,
      pickupLng: pickupLng ?? this.pickupLng,
      pickupAddressLabel: pickupAddressLabel ?? this.pickupAddressLabel,
      selectedBusId: selectedBusId ?? this.selectedBusId,
      notifyMinutesBefore: notifyMinutesBefore ?? this.notifyMinutesBefore,
    );
  }
}

class ChildInfo {
  const ChildInfo({
    required this.name,
    required this.grade,
    required this.studentId,
  });

  final String name;
  final String grade;
  final String studentId;
}
