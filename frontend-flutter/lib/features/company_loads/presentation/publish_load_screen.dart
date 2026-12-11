import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:truck_see/core/location/routing_service.dart';
import 'package:truck_see/core/models/logistics_types.dart';
import 'package:truck_see/features/company_loads/data/load_repository.dart';
import 'package:truck_see/features/company_loads/domain/load_models.dart';
import 'package:truck_see/features/company_loads/presentation/company_loads_controller.dart';

enum _MapSelectionTarget { origin, destination }

class PublishLoadScreen extends ConsumerStatefulWidget {
  const PublishLoadScreen({super.key});

  @override
  ConsumerState<PublishLoadScreen> createState() => _PublishLoadScreenState();
}

class _PublishLoadScreenState extends ConsumerState<PublishLoadScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _weightController = TextEditingController();
  final _volumeController = TextEditingController();
  final _originAddressController = TextEditingController();
  final _destinationAddressController = TextEditingController();
  final _priceController = TextEditingController();

  CargoType _cargoType = CargoType.general;
  String _currency = 'ARS';
  _MapSelectionTarget _selectionTarget = _MapSelectionTarget.origin;

  LatLng _originPoint = const LatLng(-34.6037, -58.3816); // CABA
  LatLng _destinationPoint = const LatLng(-32.9587, -60.6393); // Rosario

  late DateTime _pickupStart;
  late DateTime _pickupEnd;

  bool _submitting = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _pickupStart = now.add(const Duration(hours: 2));
    _pickupEnd = now.add(const Duration(hours: 6));
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _weightController.dispose();
    _volumeController.dispose();
    _originAddressController.dispose();
    _destinationAddressController.dispose();
    _priceController.dispose();
    super.dispose();
  }

  Future<void> _pickDateTime({required bool isStart}) async {
    final initial = isStart ? _pickupStart : _pickupEnd;
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime.now().subtract(const Duration(days: 1)),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (pickedDate == null || !mounted) return;

    final pickedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initial),
    );
    if (pickedTime == null || !mounted) return;

    final combined = DateTime(
      pickedDate.year,
      pickedDate.month,
      pickedDate.day,
      pickedTime.hour,
      pickedTime.minute,
    );

    setState(() {
      if (isStart) {
        _pickupStart = combined;
        if (!_pickupEnd.isAfter(_pickupStart)) {
          _pickupEnd = _pickupStart.add(const Duration(hours: 4));
        }
      } else {
        _pickupEnd = combined;
      }
    });
  }

  String _formatDateTime(DateTime dt) {
    final day = dt.day.toString().padLeft(2, '0');
    final month = dt.month.toString().padLeft(2, '0');
    final hour = dt.hour.toString().padLeft(2, '0');
    final min = dt.minute.toString().padLeft(2, '0');
    return '$day/$month/${dt.year} $hour:$min';
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (!_pickupEnd.isAfter(_pickupStart)) {
      setState(
        () => _error = 'La ventana de fin debe ser posterior a la de inicio',
      );
      return;
    }

    setState(() {
      _submitting = true;
      _error = null;
    });

    try {
      final volumeText = _volumeController.text.trim();
      await ref.read(companyLoadsControllerProvider.notifier).publishLoad(
            CreateLoadPayload(
              title: _titleController.text,
              description: _descriptionController.text,
              requiredCargoType: _cargoType,
              weightKg: double.parse(_weightController.text.trim()),
              volumeM3: volumeText.isEmpty ? null : double.parse(volumeText),
              originAddress: _originAddressController.text,
              originLocation: GeoCoordinates(
                latitude: _originPoint.latitude,
                longitude: _originPoint.longitude,
              ),
              destinationAddress: _destinationAddressController.text,
              destinationLocation: GeoCoordinates(
                latitude: _destinationPoint.latitude,
                longitude: _destinationPoint.longitude,
              ),
              pickupWindowStart: _pickupStart,
              pickupWindowEnd: _pickupEnd,
              offeredPrice: double.parse(_priceController.text.trim()),
              currency: _currency,
            ),
          );

      if (mounted) {
        _formKey.currentState!.reset();
        _titleController.clear();
        _descriptionController.clear();
        _weightController.clear();
        _volumeController.clear();
        _originAddressController.clear();
        _destinationAddressController.clear();
        _priceController.clear();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Carga publicada correctamente')),
        );
        context.go('/company/loads');
      }
    } on LoadApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Error inesperado al publicar la carga');
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final routeAsync = ref.watch(
      routePreviewProvider(RouteEndpoints(_originPoint, _destinationPoint)),
    );
    final routePoints =
        routeAsync.valueOrNull?.points ?? [_originPoint, _destinationPoint];

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Card(
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Seleccioná Origen y Destino en el Mapa (OSM)',
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 8),
                            SegmentedButton<_MapSelectionTarget>(
                              segments: const [
                                ButtonSegment(
                                  value: _MapSelectionTarget.origin,
                                  icon: Icon(Icons.trip_origin),
                                  label: Text('Marcar Origen'),
                                ),
                                ButtonSegment(
                                  value: _MapSelectionTarget.destination,
                                  icon: Icon(Icons.location_on),
                                  label: Text('Marcar Destino'),
                                ),
                              ],
                              selected: {_selectionTarget},
                              onSelectionChanged: (sel) =>
                                  setState(() => _selectionTarget = sel.first),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(
                        height: 250,
                        child: FlutterMap(
                          options: MapOptions(
                            initialCenter: _originPoint,
                            initialZoom: 6.0,
                            onTap: (_, point) {
                              setState(() {
                                if (_selectionTarget ==
                                    _MapSelectionTarget.origin) {
                                  _originPoint = point;
                                } else {
                                  _destinationPoint = point;
                                }
                              });
                            },
                          ),
                          children: [
                            TileLayer(
                              urlTemplate:
                                  'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                              userAgentPackageName: 'com.trucksee.app',
                            ),
                            PolylineLayer(
                              polylines: [
                                Polyline(
                                  points: routePoints,
                                  strokeWidth: 4.0,
                                  color: theme.colorScheme.primary,
                                ),
                              ],
                            ),
                            MarkerLayer(
                              markers: [
                                Marker(
                                  point: _originPoint,
                                  width: 40,
                                  height: 40,
                                  child: Icon(
                                    Icons.trip_origin,
                                    color: Colors.green.shade700,
                                    size: 32,
                                  ),
                                ),
                                Marker(
                                  point: _destinationPoint,
                                  width: 40,
                                  height: 40,
                                  child: Icon(
                                    Icons.location_on,
                                    color: Colors.red.shade700,
                                    size: 36,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            routeAsync.when(
                              loading: () => const Row(
                                children: [
                                  SizedBox(
                                    width: 14,
                                    height: 14,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  ),
                                  SizedBox(width: 8),
                                  Text('Calculando ruta vial (OSRM)...'),
                                ],
                              ),
                              error: (_, _) => const SizedBox.shrink(),
                              data: (info) => Wrap(
                                spacing: 10,
                                runSpacing: 6,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  Chip(
                                    avatar: const Icon(Icons.route, size: 16),
                                    label: Text(info.formattedDistance),
                                    visualDensity: VisualDensity.compact,
                                  ),
                                  Chip(
                                    avatar: const Icon(
                                      Icons.timer_outlined,
                                      size: 16,
                                    ),
                                    label: Text('ETA: ${info.formattedDuration}'),
                                    visualDensity: VisualDensity.compact,
                                  ),
                                  Text(
                                    info.isRoadRoute
                                        ? 'Ruta vial real (OSRM)'
                                        : 'Estimación directa',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: theme.colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 6),
                            Wrap(
                              spacing: 16,
                              runSpacing: 6,
                              children: [
                                Text(
                                  'Origen: ${_originPoint.latitude.toStringAsFixed(4)}, ${_originPoint.longitude.toStringAsFixed(4)}',
                                  style: theme.textTheme.bodySmall,
                                ),
                                Text(
                                  'Destino: ${_destinationPoint.latitude.toStringAsFixed(4)}, ${_destinationPoint.longitude.toStringAsFixed(4)}',
                                  style: theme.textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (_error != null) ...[
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.red.shade50,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: Colors.red.shade200),
                            ),
                            child: Text(
                              _error!,
                              style: TextStyle(color: Colors.red.shade800),
                            ),
                          ),
                          const SizedBox(height: 14),
                        ],
                        TextFormField(
                          controller: _titleController,
                          decoration: const InputDecoration(
                            labelText: 'Título de la carga',
                          ),
                          validator: (v) => (v == null || v.trim().isEmpty)
                              ? 'Ingresá un título'
                              : null,
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _descriptionController,
                          maxLines: 2,
                          decoration: const InputDecoration(
                            labelText: 'Descripción / instrucciones (opcional)',
                          ),
                        ),
                        const SizedBox(height: 12),
                        DropdownButtonFormField<CargoType>(
                          initialValue: _cargoType,
                          decoration: const InputDecoration(
                            labelText: 'Tipo de camión / carga requerido',
                          ),
                          items: [
                            for (final type in CargoType.values)
                              DropdownMenuItem(
                                value: type,
                                child: Text(type.label),
                              ),
                          ],
                          onChanged: (value) {
                            if (value != null) {
                              setState(() => _cargoType = value);
                            }
                          },
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: TextFormField(
                                controller: _weightController,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                  decimal: true,
                                ),
                                decoration: const InputDecoration(
                                  labelText: 'Peso (kg)',
                                ),
                                validator: (v) {
                                  final parsed =
                                      double.tryParse(v?.trim() ?? '');
                                  if (parsed == null || parsed <= 0) {
                                    return 'Peso > 0';
                                  }
                                  return null;
                                },
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: TextFormField(
                                controller: _volumeController,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                  decimal: true,
                                ),
                                decoration: const InputDecoration(
                                  labelText: 'Volumen m³ (opcional)',
                                ),
                                validator: (v) {
                                  if (v == null || v.trim().isEmpty) {
                                    return null;
                                  }
                                  final parsed = double.tryParse(v.trim());
                                  if (parsed == null || parsed <= 0) {
                                    return 'Volumen > 0';
                                  }
                                  return null;
                                },
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _originAddressController,
                          decoration: const InputDecoration(
                            labelText: 'Dirección de origen',
                            prefixIcon: Icon(Icons.trip_origin),
                          ),
                          validator: (v) => (v == null || v.trim().isEmpty)
                              ? 'Ingresá la dirección de origen'
                              : null,
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _destinationAddressController,
                          decoration: const InputDecoration(
                            labelText: 'Dirección de destino',
                            prefixIcon: Icon(Icons.location_on_outlined),
                          ),
                          validator: (v) => (v == null || v.trim().isEmpty)
                              ? 'Ingresá la dirección de destino'
                              : null,
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () => _pickDateTime(isStart: true),
                                icon: const Icon(Icons.schedule),
                                label: Text(
                                  'Inicio: ${_formatDateTime(_pickupStart)}',
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () => _pickDateTime(isStart: false),
                                icon: const Icon(Icons.schedule),
                                label: Text(
                                  'Fin: ${_formatDateTime(_pickupEnd)}',
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              flex: 2,
                              child: TextFormField(
                                controller: _priceController,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                  decimal: true,
                                ),
                                decoration: const InputDecoration(
                                  labelText: 'Tarifa ofrecida',
                                  prefixIcon: Icon(Icons.attach_money),
                                ),
                                validator: (v) {
                                  final parsed =
                                      double.tryParse(v?.trim() ?? '');
                                  if (parsed == null || parsed <= 0) {
                                    return 'Tarifa > 0';
                                  }
                                  return null;
                                },
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: DropdownButtonFormField<String>(
                                initialValue: _currency,
                                decoration: const InputDecoration(
                                  labelText: 'Moneda',
                                ),
                                items: const [
                                  DropdownMenuItem(
                                    value: 'ARS',
                                    child: Text('ARS'),
                                  ),
                                  DropdownMenuItem(
                                    value: 'USD',
                                    child: Text('USD'),
                                  ),
                                ],
                                onChanged: (val) {
                                  if (val != null) {
                                    setState(() => _currency = val);
                                  }
                                },
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),
                        FilledButton.icon(
                          onPressed: _submitting ? null : _submit,
                          icon: _submitting
                              ? const SizedBox(
                                  height: 18,
                                  width: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(Icons.publish),
                          label: const Padding(
                            padding: EdgeInsets.symmetric(vertical: 12),
                            child: Text('Publicar Carga'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
