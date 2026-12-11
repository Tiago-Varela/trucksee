import 'package:truck_see/core/models/logistics_types.dart';

class DriverOffer {
  const DriverOffer({
    required this.loadId,
    this.tripId,
    required this.offerType,
    required this.title,
    this.description,
    required this.requiredCargoType,
    required this.weightKg,
    this.volumeM3,
    required this.originAddress,
    required this.originLocation,
    required this.destinationAddress,
    required this.destinationLocation,
    required this.pickupWindowStart,
    required this.pickupWindowEnd,
    required this.offeredPrice,
    required this.currency,
    this.distanceToPickupKm,
    this.offerExpiresAt,
  });

  factory DriverOffer.fromJson(Map<String, dynamic> json) {
    return DriverOffer(
      loadId: json['loadId'].toString(),
      tripId: json['tripId']?.toString(),
      offerType: json['offerType']?.toString() ?? 'OPEN_TOP_N',
      title: json['title']?.toString() ?? '',
      description: json['description']?.toString(),
      requiredCargoType: CargoType.fromApi(
        json['requiredCargoType']?.toString() ?? 'GENERAL',
      ),
      weightKg: (json['weightKg'] as num).toDouble(),
      volumeM3: (json['volumeM3'] as num?)?.toDouble(),
      originAddress: json['originAddress']?.toString() ?? '',
      originLocation: GeoCoordinates.fromJson(
        json['originLocation'] as Map<String, dynamic>,
      ),
      destinationAddress: json['destinationAddress']?.toString() ?? '',
      destinationLocation: GeoCoordinates.fromJson(
        json['destinationLocation'] as Map<String, dynamic>,
      ),
      pickupWindowStart: DateTime.parse(json['pickupWindowStart'].toString()),
      pickupWindowEnd: DateTime.parse(json['pickupWindowEnd'].toString()),
      offeredPrice: (json['offeredPrice'] as num).toDouble(),
      currency: json['currency']?.toString() ?? 'ARS',
      distanceToPickupKm: (json['distanceToPickupKm'] as num?)?.toDouble(),
      offerExpiresAt: json['offerExpiresAt'] != null
          ? DateTime.tryParse(json['offerExpiresAt'].toString())
          : null,
    );
  }

  final String loadId;
  final String? tripId;
  final String offerType;
  final String title;
  final String? description;
  final CargoType requiredCargoType;
  final double weightKg;
  final double? volumeM3;
  final String originAddress;
  final GeoCoordinates originLocation;
  final String destinationAddress;
  final GeoCoordinates destinationLocation;
  final DateTime pickupWindowStart;
  final DateTime pickupWindowEnd;
  final double offeredPrice;
  final String currency;
  final double? distanceToPickupKm;
  final DateTime? offerExpiresAt;

  bool get isDirected => offerType == 'DIRECTED';
}

class AcceptedTrip {
  const AcceptedTrip({
    required this.id,
    required this.loadId,
    required this.loadTitle,
    required this.truckPlate,
    required this.agreedPrice,
    required this.currency,
    required this.status,
  });

  factory AcceptedTrip.fromJson(Map<String, dynamic> json) {
    return AcceptedTrip(
      id: json['id'].toString(),
      loadId: json['loadId'].toString(),
      loadTitle: json['loadTitle']?.toString() ?? '',
      truckPlate: json['truckPlate']?.toString() ?? '',
      agreedPrice: (json['agreedPrice'] as num).toDouble(),
      currency: json['currency']?.toString() ?? 'ARS',
      status: json['status']?.toString() ?? 'ACCEPTED',
    );
  }

  final String id;
  final String loadId;
  final String loadTitle;
  final String truckPlate;
  final double agreedPrice;
  final String currency;
  final String status;
}
