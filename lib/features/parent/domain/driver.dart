/// Driver info shown on the map and in the driver detail sheet.
class DriverInfo {
  const DriverInfo({
    required this.id,
    required this.name,
    required this.photoUrl,
    required this.phoneNumber,
    required this.rating,
    required this.yearsExperience,
    required this.routeName,
    required this.vehicleInfo,
  });

  final String id;
  final String name;
  /// Network or asset URL for driver photo. Use placeholder if null/empty.
  final String? photoUrl;
  final String phoneNumber;
  final double rating;
  final int yearsExperience;
  final String routeName;
  final VehicleInfo vehicleInfo;
}

class VehicleInfo {
  const VehicleInfo({
    required this.make,
    required this.model,
    required this.color,
    required this.plateNumber,
  });

  final String make;
  final String model;
  final String color;
  final String plateNumber;
}
