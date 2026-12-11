import 'package:truck_see/core/models/logistics_types.dart';

class Truck {
  const Truck({
    required this.id,
    required this.driverId,
    required this.plateNumber,
    required this.brand,
    required this.model,
    required this.year,
    required this.cargoType,
    required this.maxWeightKg,
    this.maxVolumeM3,
    required this.active,
    required this.verified,
  });

  factory Truck.fromJson(Map<String, dynamic> json) {
    return Truck(
      id: json['id'].toString(),
      driverId: json['driverId'].toString(),
      plateNumber: json['plateNumber']?.toString() ?? '',
      brand: json['brand']?.toString() ?? '',
      model: json['model']?.toString() ?? '',
      year: (json['year'] as num).toInt(),
      cargoType: CargoType.fromApi(json['cargoType']?.toString() ?? 'GENERAL'),
      maxWeightKg: (json['maxWeightKg'] as num).toDouble(),
      maxVolumeM3: (json['maxVolumeM3'] as num?)?.toDouble(),
      active: json['active'] == true,
      verified: json['verified'] == true,
    );
  }

  final String id;
  final String driverId;
  final String plateNumber;
  final String brand;
  final String model;
  final int year;
  final CargoType cargoType;
  final double maxWeightKg;
  final double? maxVolumeM3;
  final bool active;
  final bool verified;
}

class CreateTruckPayload {
  const CreateTruckPayload({
    required this.plateNumber,
    required this.brand,
    required this.model,
    required this.year,
    required this.cargoType,
    required this.maxWeightKg,
    this.maxVolumeM3,
    this.activate = true,
  });

  final String plateNumber;
  final String brand;
  final String model;
  final int year;
  final CargoType cargoType;
  final double maxWeightKg;
  final double? maxVolumeM3;
  final bool activate;

  Map<String, dynamic> toJson() => {
        'plateNumber': plateNumber.trim().toUpperCase(),
        'brand': brand.trim(),
        'model': model.trim(),
        'year': year,
        'cargoType': cargoType.toApi(),
        'maxWeightKg': maxWeightKg,
        if (maxVolumeM3 != null) 'maxVolumeM3': maxVolumeM3,
        'activate': activate,
      };
}
