import 'dart:async';

import 'package:auth_test/services/auth_session.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

class TrackingLatLng {
  final double latitude;
  final double longitude;

  const TrackingLatLng({
    required this.latitude,
    required this.longitude,
  });
}

class FoodTrackingState {
  final bool isLoading;
  final String? error;
  final DateTime now;
  final Map<String, dynamic>? orderData;
  final String? flashMessage;
  final bool hasResolvedInitialLoad;

  const FoodTrackingState({
    required this.isLoading,
    required this.now,
    this.error,
    this.orderData,
    this.flashMessage,
    this.hasResolvedInitialLoad = false,
  });

  factory FoodTrackingState.initial() {
    return FoodTrackingState(
      isLoading: true,
      now: DateTime.now(),
    );
  }

  FoodTrackingState copyWith({
    bool? isLoading,
    String? error,
    bool clearError = false,
    DateTime? now,
    Map<String, dynamic>? orderData,
    bool clearOrder = false,
    String? flashMessage,
    bool clearFlash = false,
    bool? hasResolvedInitialLoad,
  }) {
    return FoodTrackingState(
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : (error ?? this.error),
      now: now ?? this.now,
      orderData: clearOrder ? null : (orderData ?? this.orderData),
      flashMessage: clearFlash ? null : (flashMessage ?? this.flashMessage),
      hasResolvedInitialLoad: hasResolvedInitialLoad ?? this.hasResolvedInitialLoad,
    );
  }
}

class FoodTrackingController extends ChangeNotifier {
  FoodTrackingController({
    required this.orderId,
    FirebaseFirestore? firestore,
  }) : _firestore = firestore ?? FirebaseFirestore.instance;

  final String orderId;
  final FirebaseFirestore _firestore;
  final List<StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>> _subscriptions = [];

  FoodTrackingState _state = FoodTrackingState.initial();
  Timer? _clockTimer;
  Timer? _fallbackTimer;
  String _previousStatus = '';

  FoodTrackingState get state => _state;

  static const List<String> orderedStatuses = [
    'confirmed',
    'preparing',
    'out_for_delivery',
    'delivered',
  ];

  Future<void> start() async {
    await disposeSubscriptions();
    _state = FoodTrackingState.initial();
    notifyListeners();

    _clockTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      _state = _state.copyWith(now: DateTime.now());
      notifyListeners();
    });

    final userPhone = AuthSession.currentUserDocId;
    final refs = <DocumentReference<Map<String, dynamic>>>[
      _firestore.collection('currentOrders').doc(orderId),
      if (userPhone != null && userPhone.isNotEmpty)
        _firestore.collection('users').doc(userPhone).collection('Orders').doc(orderId),
      _firestore.collection('guestOrders').doc(orderId),
    ];

    for (final ref in refs) {
      final sub = ref.snapshots().listen(
        (snapshot) {
          if (!snapshot.exists || snapshot.data() == null) return;

          final normalized = _normalizeOrderData(snapshot.data()!);
          final newStatus = currentStatus(normalized);
          final flash = _previousStatus.isNotEmpty && _previousStatus != newStatus
              ? 'Live update: ${statusLabelFromKey(newStatus)}'
              : null;
          _previousStatus = newStatus;

          _state = _state.copyWith(
            isLoading: false,
            clearError: true,
            orderData: normalized,
            flashMessage: flash,
            hasResolvedInitialLoad: true,
          );
          notifyListeners();
        },
        onError: (error) {
          _state = _state.copyWith(
            isLoading: false,
            error: 'Unable to load live order updates right now.',
            hasResolvedInitialLoad: true,
          );
          notifyListeners();
        },
      );
      _subscriptions.add(sub);
    }

    _fallbackTimer = Timer(const Duration(seconds: 2), () {
      if (_state.orderData == null) {
        _state = _state.copyWith(
          isLoading: false,
          hasResolvedInitialLoad: true,
          error: _state.error,
        );
        notifyListeners();
      }
    });
  }

  Future<void> refresh() async {
    await start();
  }

  void clearFlashMessage() {
    if (_state.flashMessage == null) return;
    _state = _state.copyWith(clearFlash: true);
    notifyListeners();
  }

  Future<void> disposeSubscriptions() async {
    _fallbackTimer?.cancel();
    _clockTimer?.cancel();
    for (final sub in _subscriptions) {
      await sub.cancel();
    }
    _subscriptions.clear();
  }

  @override
  void dispose() {
    disposeSubscriptions();
    super.dispose();
  }

  static Map<String, dynamic> _normalizeOrderData(Map<String, dynamic> raw) {
    return raw.map((key, value) => MapEntry(key.toString(), value));
  }

  static String currentStatus(Map<String, dynamic>? data) {
    return (data?['orderStatus'] ?? 'confirmed').toString().toLowerCase().trim();
  }

  static String statusLabelFromKey(String status) {
    switch (status) {
      case 'confirmed':
        return 'Order Confirmed';
      case 'preparing':
        return 'Preparing';
      case 'out_for_delivery':
        return 'Out for Delivery';
      case 'delivered':
        return 'Delivered';
      default:
        return 'Status updated';
    }
  }

  static int statusIndex(Map<String, dynamic>? data) {
    final status = currentStatus(data);
    final index = orderedStatuses.indexOf(status);
    return index < 0 ? 0 : index;
  }

  static TrackingLatLng? parseLocation(dynamic raw) {
    if (raw is GeoPoint) {
      return TrackingLatLng(latitude: raw.latitude, longitude: raw.longitude);
    }
    if (raw is Map) {
      final lat = _parseDouble(raw['lat'] ?? raw['latitude']);
      final lng = _parseDouble(raw['lng'] ?? raw['longitude'] ?? raw['lon']);
      if (lat != null && lng != null) {
        return TrackingLatLng(latitude: lat, longitude: lng);
      }
    }
    return null;
  }

  static double? _parseDouble(dynamic value) {
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value.trim());
    return null;
  }

  TrackingLatLng? get driverLocation {
    final data = _state.orderData;
    return parseLocation(data?['driverLocation'] ?? data?['riderLocation']);
  }

  TrackingLatLng? get destinationLocation {
    final data = _state.orderData;
    return parseLocation(
      data?['destinationLocation'] ?? data?['deliveryLocation'] ?? data?['userLocation'],
    );
  }

  bool get hasLiveLocation => driverLocation != null && destinationLocation != null;

  int get etaMinutes {
    final data = _state.orderData;
    final rawEta = data?['etaMinutes'];
    if (rawEta is num) return rawEta.toInt();

    final createdAt = data?['createdAt'];
    if (createdAt is Timestamp) {
      final defaultTargets = [28, 18, 8, 0];
      final elapsed = _state.now.difference(createdAt.toDate()).inMinutes;
      final target = defaultTargets[statusIndex(data)];
      return (target - elapsed).clamp(0, 60);
    }
    return [28, 18, 8, 0][statusIndex(data)];
  }

  String get updatedAtLabel {
    final updatedAt = _state.orderData?['updatedAt'];
    if (updatedAt is Timestamp) {
      final dt = updatedAt.toDate();
      final hour = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
      final minute = dt.minute.toString().padLeft(2, '0');
      final suffix = dt.hour >= 12 ? 'PM' : 'AM';
      return '$hour:$minute $suffix';
    }
    return 'just now';
  }

  List<Map<String, dynamic>> get statusHistory {
    final raw = _state.orderData?['statusHistory'];
    if (raw is List) {
      return raw.whereType<Map>().map((entry) {
        return entry.map((key, value) => MapEntry(key.toString(), value));
      }).toList();
    }

    return [
      {
        'status': currentStatus(_state.orderData),
        'timestamp': DateTime.now().toIso8601String(),
        'message': statusLabelFromKey(currentStatus(_state.orderData)),
      }
    ];
  }

  List<Map<String, dynamic>> get items {
    final raw = _state.orderData?['items'];
    if (raw is List) {
      return raw.whereType<Map>().map((entry) {
        return entry.map((key, value) => MapEntry(key.toString(), value));
      }).toList();
    }
    return const [];
  }

  String get riderName {
    final data = _state.orderData;
    return (data?['riderName'] ?? data?['driverName'] ?? 'Delivery partner').toString();
  }

  String get riderPhone {
    final data = _state.orderData;
    return (data?['riderPhone'] ?? data?['driverPhone'] ?? '').toString();
  }
}
