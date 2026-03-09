/// Data collected during the driver sign-up flow.

class DriverSignupData {
  const DriverSignupData({
    this.phone,
    this.otp,
    this.name,
    this.email,
    this.photoPath,
    this.yearsOfExperience,
    this.vehicleModel,
    this.vehicleColor,
    this.licensePlate,
    this.selectedRouteId,
  });

  final String? phone;
  final String? otp;
  final String? name;
  final String? email;
  final String? photoPath;
  final int? yearsOfExperience;
  final String? vehicleModel;
  final String? vehicleColor;
  final String? licensePlate;
  final String? selectedRouteId;

  DriverSignupData copyWith({
    String? phone,
    String? otp,
    String? name,
    String? email,
    String? photoPath,
    int? yearsOfExperience,
    String? vehicleModel,
    String? vehicleColor,
    String? licensePlate,
    String? selectedRouteId,
  }) {
    return DriverSignupData(
      phone: phone ?? this.phone,
      otp: otp ?? this.otp,
      name: name ?? this.name,
      email: email ?? this.email,
      photoPath: photoPath ?? this.photoPath,
      yearsOfExperience: yearsOfExperience ?? this.yearsOfExperience,
      vehicleModel: vehicleModel ?? this.vehicleModel,
      vehicleColor: vehicleColor ?? this.vehicleColor,
      licensePlate: licensePlate ?? this.licensePlate,
      selectedRouteId: selectedRouteId ?? this.selectedRouteId,
    );
  }
}
