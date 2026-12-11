import 'package:material_ui/material_ui.dart';
import 'package:truck_see/core/models/logistics_types.dart';

enum TripStatus {
  offered,
  accepted,
  enRouteToPickup,
  atPickup,
  inTransit,
  atDropoff,
  completed,
  rejected,
  cancelled;

  static TripStatus fromApi(String raw) {
    return switch (raw.toUpperCase()) {
      'OFFERED' => TripStatus.offered,
      'ACCEPTED' => TripStatus.accepted,
      'EN_ROUTE_TO_PICKUP' => TripStatus.enRouteToPickup,
      'AT_PICKUP' => TripStatus.atPickup,
      'IN_TRANSIT' => TripStatus.inTransit,
      'AT_DROPOFF' => TripStatus.atDropoff,
      'COMPLETED' => TripStatus.completed,
      'REJECTED' => TripStatus.rejected,
      'CANCELLED' => TripStatus.cancelled,
      _ => TripStatus.accepted,
    };
  }

  String toApi() {
    return switch (this) {
      TripStatus.offered => 'OFFERED',
      TripStatus.accepted => 'ACCEPTED',
      TripStatus.enRouteToPickup => 'EN_ROUTE_TO_PICKUP',
      TripStatus.atPickup => 'AT_PICKUP',
      TripStatus.inTransit => 'IN_TRANSIT',
      TripStatus.atDropoff => 'AT_DROPOFF',
      TripStatus.completed => 'COMPLETED',
      TripStatus.rejected => 'REJECTED',
      TripStatus.cancelled => 'CANCELLED',
    };
  }

  String get label => switch (this) {
        TripStatus.offered => 'Ofertado',
        TripStatus.accepted => 'Aceptado',
        TripStatus.enRouteToPickup => 'En camino al retiro',
        TripStatus.atPickup => 'En origen (Retiro)',
        TripStatus.inTransit => 'En tránsito con carga',
        TripStatus.atDropoff => 'En destino (Descarga)',
        TripStatus.completed => 'Entrega finalizada',
        TripStatus.rejected => 'Rechazado',
        TripStatus.cancelled => 'Cancelado',
      };

  Color get color => switch (this) {
        TripStatus.offered => Colors.orange.shade700,
        TripStatus.accepted => Colors.indigo.shade700,
        TripStatus.enRouteToPickup => Colors.blue.shade700,
        TripStatus.atPickup => Colors.amber.shade800,
        TripStatus.inTransit => Colors.teal.shade700,
        TripStatus.atDropoff => Colors.deepPurple.shade700,
        TripStatus.completed => Colors.green.shade700,
        TripStatus.rejected => Colors.red.shade700,
        TripStatus.cancelled => Colors.grey.shade700,
      };

  TripStatus? get nextStatus => switch (this) {
        TripStatus.accepted => TripStatus.enRouteToPickup,
        TripStatus.enRouteToPickup => TripStatus.atPickup,
        TripStatus.atPickup => TripStatus.inTransit,
        TripStatus.inTransit => TripStatus.atDropoff,
        TripStatus.atDropoff => TripStatus.completed,
        _ => null,
      };

  String? get nextActionLabel => switch (this) {
        TripStatus.accepted => 'Salir a retirar',
        TripStatus.enRouteToPickup => 'Llegué al origen',
        TripStatus.atPickup => 'Iniciar viaje con carga',
        TripStatus.inTransit => 'Llegué a destino',
        TripStatus.atDropoff => 'Finalizar entrega',
        _ => null,
      };

  bool get isHeadingToPickup =>
      this == TripStatus.accepted ||
      this == TripStatus.enRouteToPickup ||
      this == TripStatus.atPickup;

  int get stepIndex => switch (this) {
        TripStatus.accepted => 0,
        TripStatus.enRouteToPickup => 1,
        TripStatus.atPickup => 2,
        TripStatus.inTransit => 3,
        TripStatus.atDropoff => 4,
        TripStatus.completed => 5,
        _ => 0,
      };
}

class TripDetail {
  const TripDetail({
    required this.id,
    required this.loadId,
    required this.loadTitle,
    required this.cargoType,
    required this.weightKg,
    required this.companyName,
    required this.driverId,
    required this.driverName,
    required this.truckId,
    required this.truckPlate,
    required this.truckBrand,
    required this.truckModel,
    required this.originAddress,
    required this.originLocation,
    required this.destinationAddress,
    required this.destinationLocation,
    this.driverLocation,
    required this.agreedPrice,
    required this.currency,
    required this.status,
    required this.loadStatus,
    this.acceptedAt,
    this.startedAt,
    this.completedAt,
  });

  factory TripDetail.fromJson(Map<String, dynamic> json) {
    return TripDetail(
      id: json['id'].toString(),
      loadId: json['loadId'].toString(),
      loadTitle: json['loadTitle']?.toString() ?? '',
      cargoType: CargoType.fromApi(json['cargoType']?.toString() ?? 'GENERAL'),
      weightKg: (json['weightKg'] as num?)?.toDouble() ?? 0.0,
      companyName: json['companyName']?.toString() ?? '',
      driverId: json['driverId'].toString(),
      driverName: json['driverName']?.toString() ?? '',
      truckId: json['truckId'].toString(),
      truckPlate: json['truckPlate']?.toString() ?? '',
      truckBrand: json['truckBrand']?.toString() ?? '',
      truckModel: json['truckModel']?.toString() ?? '',
      originAddress: json['originAddress']?.toString() ?? '',
      originLocation: GeoCoordinates.fromJson(
        json['originLocation'] as Map<String, dynamic>,
      ),
      destinationAddress: json['destinationAddress']?.toString() ?? '',
      destinationLocation: GeoCoordinates.fromJson(
        json['destinationLocation'] as Map<String, dynamic>,
      ),
      driverLocation: json['driverLocation'] is Map<String, dynamic>
          ? GeoCoordinates.fromJson(
              json['driverLocation'] as Map<String, dynamic>,
            )
          : null,
      agreedPrice: (json['agreedPrice'] as num?)?.toDouble() ?? 0.0,
      currency: json['currency']?.toString() ?? 'ARS',
      status: TripStatus.fromApi(json['status']?.toString() ?? 'ACCEPTED'),
      loadStatus: json['loadStatus']?.toString() ?? 'ASSIGNED',
      acceptedAt: json['acceptedAt'] != null
          ? DateTime.tryParse(json['acceptedAt'].toString())
          : null,
      startedAt: json['startedAt'] != null
          ? DateTime.tryParse(json['startedAt'].toString())
          : null,
      completedAt: json['completedAt'] != null
          ? DateTime.tryParse(json['completedAt'].toString())
          : null,
    );
  }

  final String id;
  final String loadId;
  final String loadTitle;
  final CargoType cargoType;
  final double weightKg;
  final String companyName;
  final String driverId;
  final String driverName;
  final String truckId;
  final String truckPlate;
  final String truckBrand;
  final String truckModel;
  final String originAddress;
  final GeoCoordinates originLocation;
  final String destinationAddress;
  final GeoCoordinates destinationLocation;
  final GeoCoordinates? driverLocation;
  final double agreedPrice;
  final String currency;
  final TripStatus status;
  final String loadStatus;
  final DateTime? acceptedAt;
  final DateTime? startedAt;
  final DateTime? completedAt;

  TripDetail copyWith({
    TripStatus? status,
    String? loadStatus,
    GeoCoordinates? driverLocation,
  }) {
    return TripDetail(
      id: id,
      loadId: loadId,
      loadTitle: loadTitle,
      cargoType: cargoType,
      weightKg: weightKg,
      companyName: companyName,
      driverId: driverId,
      driverName: driverName,
      truckId: truckId,
      truckPlate: truckPlate,
      truckBrand: truckBrand,
      truckModel: truckModel,
      originAddress: originAddress,
      originLocation: originLocation,
      destinationAddress: destinationAddress,
      destinationLocation: destinationLocation,
      driverLocation: driverLocation ?? this.driverLocation,
      agreedPrice: agreedPrice,
      currency: currency,
      status: status ?? this.status,
      loadStatus: loadStatus ?? this.loadStatus,
      acceptedAt: acceptedAt,
      startedAt: startedAt,
      completedAt: completedAt,
    );
  }
}

class TripLocationPoint {
  const TripLocationPoint({
    required this.id,
    required this.tripId,
    required this.location,
    this.speedKmh,
    required this.recordedAt,
  });

  factory TripLocationPoint.fromJson(Map<String, dynamic> json) {
    return TripLocationPoint(
      id: (json['id'] as num).toInt(),
      tripId: json['tripId'].toString(),
      location: GeoCoordinates.fromJson(
        json['location'] as Map<String, dynamic>,
      ),
      speedKmh: (json['speedKmh'] as num?)?.toDouble(),
      recordedAt: DateTime.parse(json['recordedAt'].toString()),
    );
  }

  final int id;
  final String tripId;
  final GeoCoordinates location;
  final double? speedKmh;
  final DateTime recordedAt;
}

class TripTrackingEvent {
  const TripTrackingEvent({
    required this.eventType,
    required this.tripId,
    required this.status,
    required this.loadStatus,
    this.location,
    this.speedKmh,
    required this.recordedAt,
  });

  factory TripTrackingEvent.fromJson(Map<String, dynamic> json) {
    return TripTrackingEvent(
      eventType: json['eventType']?.toString() ?? 'LOCATION_UPDATE',
      tripId: json['tripId'].toString(),
      status: TripStatus.fromApi(json['status']?.toString() ?? 'ACCEPTED'),
      loadStatus: json['loadStatus']?.toString() ?? 'ASSIGNED',
      location: json['location'] is Map<String, dynamic>
          ? GeoCoordinates.fromJson(json['location'] as Map<String, dynamic>)
          : null,
      speedKmh: (json['speedKmh'] as num?)?.toDouble(),
      recordedAt: json['recordedAt'] != null
          ? DateTime.parse(json['recordedAt'].toString())
          : DateTime.now(),
    );
  }

  final String eventType;
  final String tripId;
  final TripStatus status;
  final String loadStatus;
  final GeoCoordinates? location;
  final double? speedKmh;
  final DateTime recordedAt;
}
