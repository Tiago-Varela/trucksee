import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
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
    final theme = Theme.of(context);

    return profileAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, _) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(err.toString(), textAlign: TextAlign.center),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: () =>
                    ref.read(driverProfileControllerProvider.notifier).refresh(),
                child: const Text('Reintentar'),
              ),
            ],
          ),
        ),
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
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Icon(
                            isOnTrip
                                ? Icons.local_shipping
                                : isAvailable
                                    ? Icons.radio_button_checked
                                    : Icons.radio_button_off,
                            color: isOnTrip
                                ? Colors.indigo
                                : isAvailable
                                    ? Colors.green.shade700
                                    : Colors.grey,
                          ),
                          const SizedBox(width: 10),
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
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                Text(
                                  'Tocá el mapa para mover tu pin o usá GPS real',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Switch(
                            value: isAvailable,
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
                          FilledButton.tonalIcon(
                            onPressed: _busy ? null : _useDeviceGps,
                            icon: const Icon(Icons.my_location, size: 18),
                            label: const Text('GPS real'),
                          ),
                          FilledButton.icon(
                            onPressed: _busy
                                ? null
                                : () => _sendLocation(_selectedPosition),
                            icon: const Icon(Icons.pin_drop, size: 18),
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
                  borderRadius: BorderRadius.circular(14),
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
                                color: theme.colorScheme.primary,
                                shape: BoxShape.circle,
                                border:
                                    Border.all(color: Colors.white, width: 3),
                              ),
                              child: const Icon(
                                Icons.local_shipping,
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
