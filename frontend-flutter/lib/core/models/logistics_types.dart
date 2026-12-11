import 'package:material_ui/material_ui.dart';

enum CargoType {
  general,
  refrigerated,
  flatbed,
  bulk,
  hazmat,
  liquid;

  static CargoType fromApi(String raw) {
    return switch (raw.toUpperCase()) {
      'GENERAL' => CargoType.general,
      'REFRIGERATED' => CargoType.refrigerated,
      'FLATBED' => CargoType.flatbed,
      'BULK' => CargoType.bulk,
      'HAZMAT' => CargoType.hazmat,
      'LIQUID' => CargoType.liquid,
      _ => CargoType.general,
    };
  }

  String toApi() => name.toUpperCase();

  String get label => switch (this) {
        CargoType.general => 'Carga General',
        CargoType.refrigerated => 'Refrigerado',
        CargoType.flatbed => 'Plataforma / Playa',
        CargoType.bulk => 'Granel',
        CargoType.hazmat => 'Peligrosa (HAZMAT)',
        CargoType.liquid => 'Líquidos / Cisterna',
      };

  IconData get icon => switch (this) {
        CargoType.general => Icons.inventory_2_outlined,
        CargoType.refrigerated => Icons.ac_unit_rounded,
        CargoType.flatbed => Icons.view_stream_outlined,
        CargoType.bulk => Icons.grain_rounded,
        CargoType.hazmat => Icons.warning_amber_rounded,
        CargoType.liquid => Icons.water_drop_outlined,
      };
}

class GeoCoordinates {
  const GeoCoordinates({
    required this.latitude,
    required this.longitude,
  });

  factory GeoCoordinates.fromJson(Map<String, dynamic> json) {
    return GeoCoordinates(
      latitude: (json['latitude'] as num).toDouble(),
      longitude: (json['longitude'] as num).toDouble(),
    );
  }

  final double latitude;
  final double longitude;

  Map<String, dynamic> toJson() => {
        'latitude': latitude,
        'longitude': longitude,
      };

  String formatShort() =>
      '${latitude.toStringAsFixed(4)}, ${longitude.toStringAsFixed(4)}';
}
