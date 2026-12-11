import 'package:truck_see/core/models/logistics_types.dart';

class CandidateDriver {
  const CandidateDriver({
    required this.driverId,
    required this.driverName,
    required this.ratingAvg,
    required this.ratingCount,
    required this.bayesianRating,
    required this.distanceKm,
    required this.proximityScore,
    required this.ratingScore,
    required this.matchScore,
    required this.truckId,
    required this.plateNumber,
    required this.truckBrand,
    required this.truckModel,
    required this.cargoType,
    required this.maxWeightKg,
    required this.driverLocation,
  });

  factory CandidateDriver.fromJson(Map<String, dynamic> json) {
    return CandidateDriver(
      driverId: json['driverId'].toString(),
      driverName: json['driverName']?.toString() ?? '',
      ratingAvg: (json['ratingAvg'] as num?)?.toDouble() ?? 0.0,
      ratingCount: (json['ratingCount'] as num?)?.toInt() ?? 0,
      bayesianRating: (json['bayesianRating'] as num?)?.toDouble() ?? 4.0,
      distanceKm: (json['distanceKm'] as num?)?.toDouble() ?? 0.0,
      proximityScore: (json['proximityScore'] as num?)?.toDouble() ?? 0.0,
      ratingScore: (json['ratingScore'] as num?)?.toDouble() ?? 0.0,
      matchScore: (json['matchScore'] as num?)?.toDouble() ?? 0.0,
      truckId: json['truckId'].toString(),
      plateNumber: json['plateNumber']?.toString() ?? '',
      truckBrand: json['truckBrand']?.toString() ?? '',
      truckModel: json['truckModel']?.toString() ?? '',
      cargoType: CargoType.fromApi(json['cargoType']?.toString() ?? 'GENERAL'),
      maxWeightKg: (json['maxWeightKg'] as num?)?.toDouble() ?? 0.0,
      driverLocation: GeoCoordinates.fromJson(
        json['driverLocation'] as Map<String, dynamic>,
      ),
    );
  }

  final String driverId;
  final String driverName;
  final double ratingAvg;
  final int ratingCount;
  final double bayesianRating;
  final double distanceKm;
  final double proximityScore;
  final double ratingScore;
  final double matchScore;
  final String truckId;
  final String plateNumber;
  final String truckBrand;
  final String truckModel;
  final CargoType cargoType;
  final double maxWeightKg;
  final GeoCoordinates driverLocation;

  int get matchPercent => (matchScore * 100).round().clamp(0, 100);
}

class MatchingCandidatesResult {
  const MatchingCandidatesResult({
    required this.loadId,
    required this.searchRadiusKm,
    required this.totalCandidates,
    required this.candidates,
  });

  factory MatchingCandidatesResult.fromJson(Map<String, dynamic> json) {
    final rawList = json['candidates'] as List<dynamic>? ?? const [];
    return MatchingCandidatesResult(
      loadId: json['loadId'].toString(),
      searchRadiusKm: (json['searchRadiusKm'] as num?)?.toDouble() ?? 50.0,
      totalCandidates: (json['totalCandidates'] as num?)?.toInt() ?? 0,
      candidates: rawList
          .whereType<Map<String, dynamic>>()
          .map(CandidateDriver.fromJson)
          .toList(),
    );
  }

  final String loadId;
  final double searchRadiusKm;
  final int totalCandidates;
  final List<CandidateDriver> candidates;
}

class OfferResult {
  const OfferResult({
    required this.mode,
    required this.loadStatus,
    required this.eligibleDriversCount,
  });

  factory OfferResult.fromJson(Map<String, dynamic> json) {
    return OfferResult(
      mode: json['mode']?.toString() ?? '',
      loadStatus: json['loadStatus']?.toString() ?? '',
      eligibleDriversCount:
          (json['eligibleDriversCount'] as num?)?.toInt() ?? 0,
    );
  }

  final String mode;
  final String loadStatus;
  final int eligibleDriversCount;
}
