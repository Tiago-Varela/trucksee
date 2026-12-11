import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:truck_see/core/theme/app_theme.dart';
import 'package:truck_see/core/widgets/brand_hero_header.dart';
import 'package:truck_see/core/widgets/state_views.dart';
import 'package:truck_see/core/widgets/status_pill.dart';
import 'package:truck_see/features/driver_home/data/driver_operations_repository.dart';
import 'package:truck_see/features/driver_home/presentation/driver_operations_controller.dart';

class DriverMapScreen extends ConsumerStatefulWidget {
  const DriverMapScreen({super.key});

  @override
  ConsumerState<DriverMapScreen> createState() => _DriverMapScreenState();
}

class _DriverMapScreenState extends ConsumerState<DriverMapScreen> {
  final MapController _mapController = MapController();
  LatLng _selectedPosition = const LatLng(-34.6037, -58.3816);
  bool _initializedFromProfile = false;
  bool _busy = false;

  Future<void> _toggleAvailability(bool available) async {
    setState(() => _busy = true);
    try {
      await ref
          .read(driverProfileControllerProvider.notifier)
          .setAvailability(available);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              available
                  ? 'Ahora estás EN LÍNEA y visible para ofertas'
                  : 'Pasaste a estado FUERA DE LÍNEA',
            ),
          ),
        );
      }
    } on DriverApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message)),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _sendLocation(LatLng point) async {
    setState(() => _busy = true);
    try {
      await ref.read(driverProfileControllerProvider.notifier).updateLocation(
            latitude: point.latitude,
            longitude: point.longitude,
          );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'GPS actualizado: ${point.latitude.toStringAsFixed(4)}, ${point.longitude.toStringAsFixed(4)}',
            ),
          ),
        );
      }
    } on DriverApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message)),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _useDeviceGps() async {
    setState(() => _busy = true);
    try {
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Permiso de GPS denegado. Podés tocar el mapa para simular tu ubicación.',
              ),
            ),
          );
        }
        return;
      }

      final pos = await Geolocator.getCurrentPosition();
      final latLng = LatLng(pos.latitude, pos.longitude);
      setState(() => _selectedPosition = latLng);
      _mapController.move(latLng, 12);
      await _sendLocation(latLng);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'GPS del dispositivo no disponible. Tocá el mapa y enviá el pin.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final profileAsync = ref.watch(driverProfileControllerProvider);

    return profileAsync.when(
      loading: () => const SafeArea(child: LoadingSkeletonList(itemCount: 2)),
      error: (err, _) => ErrorStateView(
        message: err.toString(),
        onRetry: () =>
            ref.read(driverProfileControllerProvider.notifier).refresh(),
      ),
      data: (profile) {
        if (!_initializedFromProfile && profile.currentLocation != null) {
          _selectedPosition = LatLng(
            profile.currentLocation!.latitude,
            profile.currentLocation!.longitude,
          );
          _initializedFromProfile = true;
        }

        final isAvailable = profile.availabilityStatus == 'AVAILABLE';
        final isOnTrip = profile.availabilityStatus == 'ON_TRIP';

        return Column(
          children: [
            BrandHeroHeader(
              showBrandBar: false,
              title: 'Mapa y disponibilidad GPS',
              subtitle:
                  'Mantené tu posición actualizada para aparecer primero en el ranking.',
              trailing: isOnTrip
                  ? StatusPill.warning('En viaje', showDot: true)
                  : isAvailable
                      ? StatusPill.success('En línea', showDot: true)
                      : StatusPill(
                          label: 'Fuera de línea',
                          foregroundColor: Colors.white,
                          backgroundColor: Colors.white.withValues(alpha: 0.16),
                        ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  isOnTrip
                                      ? 'Estado: EN VIAJE'
                                      : isAvailable
                                          ? 'En Línea (AVAILABLE)'
                                          : 'Fuera de Línea (OFFLINE)',
                                  style: const TextStyle(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w700,
                                    color: AppTheme.textPrimary,
                                  ),
                                ),
                                const Text(
                                  'Tocá cualquier punto del mapa para mover tu pin',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: AppTheme.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Switch(
                            value: isAvailable,
                            activeTrackColor: AppTheme.magentaAccent,
                            onChanged:
                                (_busy || isOnTrip) ? null : _toggleAvailability,
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          OutlinedButton.icon(
                            onPressed: _busy ? null : _useDeviceGps,
                            icon: const Icon(Icons.my_location_rounded, size: 17),
                            label: const Text('GPS real'),
                          ),
                          FilledButton.icon(
                            onPressed: _busy
                                ? null
                                : () => _sendLocation(_selectedPosition),
                            icon: const Icon(Icons.pin_drop_rounded, size: 17),
                            label: const Text('Actualizar posición GPS'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: FlutterMap(
                    mapController: _mapController,
                    options: MapOptions(
                      initialCenter: _selectedPosition,
                      initialZoom: 10.0,
                      onTap: (_, latLng) =>
                          setState(() => _selectedPosition = latLng),
                    ),
                    children: [
                      TileLayer(
                        urlTemplate:
                            'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                        userAgentPackageName: 'com.trucksee.app',
                      ),
                      MarkerLayer(
                        markers: [
                          Marker(
                            point: _selectedPosition,
                            width: 44,
                            height: 44,
                            child: Container(
                              decoration: BoxDecoration(
                                color: AppTheme.plumDark,
                                shape: BoxShape.circle,
                                border:
                                    Border.all(color: Colors.white, width: 3),
                              ),
                              child: const Icon(
                                Icons.local_shipping_rounded,
                                color: Colors.white,
                                size: 22,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
