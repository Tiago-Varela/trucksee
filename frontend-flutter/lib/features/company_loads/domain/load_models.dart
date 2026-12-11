import 'package:material_ui/material_ui.dart';
import 'package:truck_see/core/models/logistics_types.dart';

enum LoadStatus {
  published,
  matching,
  assigned,
  inTransit,
  delivered,
  cancelled;

  static LoadStatus fromApi(String raw) {
    return switch (raw.toUpperCase()) {
      'PUBLISHED' => LoadStatus.published,
      'MATCHING' => LoadStatus.matching,
      'ASSIGNED' => LoadStatus.assigned,
      'IN_TRANSIT' => LoadStatus.inTransit,
      'DELIVERED' => LoadStatus.delivered,
      'CANCELLED' => LoadStatus.cancelled,
      _ => LoadStatus.published,
    };
  }

  String get label => switch (this) {
        LoadStatus.published => 'Publicada',
        LoadStatus.matching => 'Buscando chofer',
        LoadStatus.assigned => 'Asignada',
        LoadStatus.inTransit => 'En tránsito',
        LoadStatus.delivered => 'Entregada',
        LoadStatus.cancelled => 'Cancelada',
      };

  Color get color => switch (this) {
        LoadStatus.published => Colors.blue.shade700,
        LoadStatus.matching => Colors.orange.shade800,
        LoadStatus.assigned => Colors.indigo.shade700,
        LoadStatus.inTransit => Colors.teal.shade700,
        LoadStatus.delivered => Colors.green.shade700,
        LoadStatus.cancelled => Colors.red.shade700,
      };
}

class LoadItem {
  const LoadItem({
    required this.id,
    required this.companyId,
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
    required this.status,
    required this.createdAt,
  });

  factory LoadItem.fromJson(Map<String, dynamic> json) {
    return LoadItem(
      id: json['id'].toString(),
      companyId: json['companyId'].toString(),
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
      status: LoadStatus.fromApi(json['status']?.toString() ?? 'PUBLISHED'),
      createdAt: DateTime.parse(json['createdAt'].toString()),
    );
  }

  final String id;
  final String companyId;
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
  final LoadStatus status;
  final DateTime createdAt;
}

class CreateLoadPayload {
  const CreateLoadPayload({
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
    this.currency = 'ARS',
  });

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

  Map<String, dynamic> toJson() => {
        'title': title.trim(),
        if (description != null && description!.trim().isNotEmpty)
          'description': description!.trim(),
        'requiredCargoType': requiredCargoType.toApi(),
        'weightKg': weightKg,
        if (volumeM3 != null) 'volumeM3': volumeM3,
        'originAddress': originAddress.trim(),
        'originLocation': originLocation.toJson(),
        'destinationAddress': destinationAddress.trim(),
        'destinationLocation': destinationLocation.toJson(),
        'pickupWindowStart': pickupWindowStart.toUtc().toIso8601String(),
        'pickupWindowEnd': pickupWindowEnd.toUtc().toIso8601String(),
        'offeredPrice': offeredPrice,
        'currency': currency.toUpperCase(),
      };
}
