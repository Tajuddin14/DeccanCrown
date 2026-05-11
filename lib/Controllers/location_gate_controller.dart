import 'package:auth_test/Models/delivery_models.dart';
import 'package:auth_test/Services/location_service.dart';
import 'package:flutter/material.dart';

enum LocationGateState {
  idle,
  loading,
  ready,
  unsupported,
  permissionDenied,
  serviceDisabled,
  error,
}

class LocationGateController extends ChangeNotifier {
  LocationGateController({LocationService? service})
      : _service = service ?? LocationService();

  final LocationService _service;

  LocationGateState _state = LocationGateState.idle;
  DeliveryAvailability? _result;
  String _message = 'Checking your delivery area...';

  LocationGateState get state => _state;
  DeliveryAvailability? get result => _result;
  String get message => _message;

  Future<void> initialize() async {
    if (_state == LocationGateState.loading) {
      return;
    }
    _state = LocationGateState.loading;
    _message = 'Checking your delivery area...';
    notifyListeners();

    try {
      final result = await _service.detectAndValidate();
      _applyResult(result);
    } on LocationException catch (error) {
      _result = null;
      switch (error.status) {
        case LocationAccessStatus.denied:
        case LocationAccessStatus.deniedForever:
          _state = LocationGateState.permissionDenied;
          _message = 'Please enable location to continue';
          break;
        case LocationAccessStatus.serviceDisabled:
          _state = LocationGateState.serviceDisabled;
          _message = 'Please turn on location services to continue';
          break;
        case LocationAccessStatus.granted:
          _state = LocationGateState.error;
          _message = 'Unable to detect your location right now.';
          break;
      }
      notifyListeners();
    } catch (_) {
      _result = null;
      _state = LocationGateState.error;
      _message = 'Unable to detect your location right now.';
      notifyListeners();
    }
  }

  Future<void> retry() async {
    await _service.clearCache();
    await initialize();
  }

  Future<void> selectLocationManually(ManualLocationSelection selection) async {
    _state = LocationGateState.loading;
    _message = 'Validating service area...';
    notifyListeners();

    try {
      final result = await _service.validateManualSelection(selection);
      _applyResult(result);
    } catch (_) {
      _state = LocationGateState.error;
      _message = 'Unable to validate the selected location right now.';
      notifyListeners();
    }
  }

  void _applyResult(DeliveryAvailability result) {
    _result = result;
    _message = result.message;
    _state = result.isServiceable
        ? LocationGateState.ready
        : LocationGateState.unsupported;
    notifyListeners();
  }
}
