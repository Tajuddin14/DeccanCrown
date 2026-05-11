import 'package:auth_test/Models/delivery_models.dart';
import 'package:auth_test/theme/premium_theme.dart';
import 'package:flutter/material.dart';
import 'package:geocoding/geocoding.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

class MapLocationPickerScreen extends StatefulWidget {
  const MapLocationPickerScreen({Key? key}) : super(key: key);

  @override
  State<MapLocationPickerScreen> createState() =>
      _MapLocationPickerScreenState();
}

class _MapLocationPickerScreenState extends State<MapLocationPickerScreen> {
  static const LatLng _gunturCenter = LatLng(16.3067, 80.4365);

  LatLng _selected = _gunturCenter;
  String _title = 'Tap to select your delivery point';
  String _subtitle = 'Pick an address on the map';
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _resolveLocation(_selected);
  }

  Future<void> _resolveLocation(LatLng latLng) async {
    setState(() => _loading = true);
    try {
      final placemarks = await placemarkFromCoordinates(
        latLng.latitude,
        latLng.longitude,
      );
      if (placemarks.isEmpty) {
        setState(() {
          _title = 'Selected location';
          _subtitle = 'We could not resolve the exact locality yet.';
        });
        return;
      }
      final place = placemarks.first;
      setState(() {
        _title =
            (place.subLocality ?? place.locality ?? 'Selected location').trim();
        _subtitle = [
          if ((place.street ?? '').trim().isNotEmpty) place.street!.trim(),
          if ((place.locality ?? '').trim().isNotEmpty) place.locality!.trim(),
          if ((place.postalCode ?? '').trim().isNotEmpty)
            place.postalCode!.trim(),
        ].join(', ');
      });
    } catch (_) {
      setState(() {
        _title = 'Selected location';
        _subtitle = 'Unable to resolve address. You can still confirm.';
      });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _confirmSelection() async {
    final placemarks = await placemarkFromCoordinates(
      _selected.latitude,
      _selected.longitude,
    );
    final place = placemarks.isNotEmpty ? placemarks.first : null;
    if (!mounted) return;
    Navigator.of(context).pop(
      ManualLocationSelection(
        city: (place?.locality ?? place?.subAdministrativeArea ?? '').trim(),
        locality:
            (place?.subLocality ?? place?.locality ?? 'Pinned location').trim(),
        latitude: _selected.latitude,
        longitude: _selected.longitude,
        pincode: (place?.postalCode ?? '').trim().isEmpty
            ? null
            : place!.postalCode!.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: PremiumTheme.bg,
      appBar: AppBar(
        backgroundColor: PremiumTheme.surface,
        foregroundColor: Colors.white,
        title: const Text('Pick delivery location'),
      ),
      body: Column(
        children: [
          Expanded(
            child: GoogleMap(
              initialCameraPosition: const CameraPosition(
                target: _gunturCenter,
                zoom: 14,
              ),
              myLocationButtonEnabled: false,
              zoomControlsEnabled: false,
              onTap: (latLng) {
                setState(() => _selected = latLng);
                _resolveLocation(latLng);
              },
              markers: {
                Marker(
                  markerId: const MarkerId('selected'),
                  position: _selected,
                ),
              },
            ),
          ),
          Container(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
            decoration: BoxDecoration(
              color: PremiumTheme.surface,
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(28)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _title,
                  style: PremiumTheme.titleStyle(size: 20),
                ),
                const SizedBox(height: 8),
                Text(
                  _subtitle,
                  style: PremiumTheme.bodyStyle(size: 13),
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _loading ? null : _confirmSelection,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: PremiumTheme.accent,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 15),
                    ),
                    child: Text(_loading ? 'Resolving...' : 'Confirm location'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
