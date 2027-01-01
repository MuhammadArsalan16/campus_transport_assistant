import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/auth_service.dart';
import '../services/reminders.dart';
import "package:flutter/foundation.dart";
import '../models/bus_route.dart';
import '../models/travel_advisory.dart';
import '../services/api_service.dart';
import '../services/database_helper.dart';

enum LoadStatus { initial, loading, success, error }

class TransportProvider extends ChangeNotifier {
  final DatabaseHelper _db = DatabaseHelper.instance;
  final ApiService _api = ApiService();

  List<BusRoute> _routes = [];
  List<TravelAdvisory> _savedAdvisories = [];

  TravelAdvisory? _liveAdvisory;
  LoadStatus _apiStatus = LoadStatus.initial;
  String? _apiErrorMessage;
  DateTime? _lastWeather;
  bool _isInitialized = false;

  final String? uid;
  bool _admin = false;
  bool get isAdmin => _admin && uid == AuthService.uid;
  StreamSubscription<String>? _role;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _feed;
  bool _disposed = false;
  String? routeError;

  TransportProvider({this.uid}) {
    if (uid != null) {
      _role = AuthService.roleStream(uid!).distinct().listen((role) {
        _admin = role == 'admin';
        notifyListeners();
      });
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _role?.cancel();
    _feed?.cancel();
    super.dispose();
  }

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  CollectionReference<Map<String, dynamic>> get _cloud =>
      FirebaseFirestore.instance.collection('routes');

  Future<void> _watchRoutes() async {
    final first = Completer<void>();
    _feed = _cloud
        .orderBy('routeNumber')
        .snapshots()
        .listen(
          (snapshot) {
            final favourites = favouriteRoutes.map((r) => r.id).toSet();
            _routes = snapshot.docs
                .map(
                  (doc) => BusRoute.fromDbMap({
                    ...doc.data(),
                    'id': doc.id,
                    'isFavourite': favourites.contains(doc.id) ? 1 : 0,
                  }),
                )
                .toList();
            routeError = null;
            notifyListeners();
            if (!first.isCompleted) first.complete();
          },
          onError: (Object error) {
            routeError =
                'Cannot load routes. Check your connection and access.';
            notifyListeners();
            if (!first.isCompleted) first.complete();
          },
        );
    await first.future;
  }

  List<BusRoute> get routes => List.unmodifiable(_routes);
  List<BusRoute> get favouriteRoutes =>
      _routes.where((r) => r.isFavourite).toList();
  List<TravelAdvisory> get savedAdvisories =>
      List.unmodifiable(_savedAdvisories);

  TravelAdvisory? get liveAdvisory => _liveAdvisory;
  LoadStatus get apiStatus => _apiStatus;
  String? get apiErrorMessage => _apiErrorMessage;

  Future<void> initializeApp() async {
    if (_isInitialized) return;
    _isInitialized = true;

    await (uid == null ? loadRoutesFromDb() : _watchRoutes());
    if (_disposed) return;
    await loadSavedAdvisories();
    await fetchLiveAdvisory();
  }

  Future<void> loadRoutesFromDb() async {
    var dbRoutes = await _db.getAllRoutes();
    if (kIsWeb) {
      _routes = _defaultSeedRoutes();
      notifyListeners();
      return;
    }
    if (dbRoutes.isEmpty) {
      for (final route in _defaultSeedRoutes()) {
        await _db.insertRoute(route);
      }
      dbRoutes = await _db.getAllRoutes();
    }
    _routes = dbRoutes;
    notifyListeners();
  }

  Future<bool> _write(Future<void> Function() action) async {
    if (!isAdmin || _disposed) return false;
    try {
      await action();
      return true;
    } on FirebaseException {
      return false;
    }
  }

  Map<String, dynamic> _shared(BusRoute route) => route.toDbMap()
    ..remove('isFavourite')
    ..remove('id');

  Future<bool> addRoute(BusRoute route) =>
      _write(() => _cloud.doc(route.id).set(_shared(route)));

  Future<bool> updateRoute(BusRoute route) =>
      _write(() => _cloud.doc(route.id).update(_shared(route)));

  Future<bool> deleteRoute(String routeId) async {
    if (!await _write(() => _cloud.doc(routeId).delete())) return false;
    try {
      await Reminders.cancel(routeId);
    } catch (_) {
      debugPrint('Unable to clear deleted route reminder.');
    }
    notifyListeners();
    return true;
  }

  Future<void> toggleFavourite(String routeId) async {
    final index = _routes.indexWhere((r) => r.id == routeId);
    if (index != -1) {
      _routes[index].isFavourite = !_routes[index].isFavourite;
      if (uid == null) await _db.updateRoute(_routes[index]);
      notifyListeners();
    }
  }

  Future<void> fetchLiveAdvisory({bool forceRefresh = false}) async {
    if (_apiStatus == LoadStatus.loading) return;
    if (!forceRefresh &&
        _apiStatus == LoadStatus.success &&
        _liveAdvisory != null &&
        _lastWeather != null &&
        DateTime.now().difference(_lastWeather!) <
            const Duration(minutes: 10)) {
      return;
    }

    _apiStatus = LoadStatus.loading;
    _apiErrorMessage = null;
    notifyListeners();

    try {
      final advisory = await _api.fetchCampusRoadAdvisory();
      _lastWeather = DateTime.now();
      _liveAdvisory = advisory;
      _apiStatus = LoadStatus.success;
    } on ApiException catch (e) {
      _apiStatus = LoadStatus.error;
      _apiErrorMessage = e.toString();
    } catch (e) {
      _apiStatus = LoadStatus.error;
      _apiErrorMessage = 'Unexpected error retrieving campus weather advisory.';
    }
    notifyListeners();
  }

  Future<void> loadSavedAdvisories() async {
    _savedAdvisories = await _db.getSavedAdvisories();
    notifyListeners();
  }

  Future<bool> saveCurrentAdvisoryOffline() async {
    if (_liveAdvisory == null) return false;
    final inserted = await _db.saveAdvisory(_liveAdvisory!);
    if (inserted) {
      await loadSavedAdvisories();
    }
    return inserted;
  }

  Future<void> deleteSavedAdvisory(String id) async {
    await _db.deleteAdvisory(id);
    await loadSavedAdvisories();
  }

  List<BusRoute> _defaultSeedRoutes() {
    return [
      BusRoute(
        id: '1',
        routeNumber: 'R-01',
        routeName: 'Mianwali City - Ballo Khel Road',
        busPlateNumber: 'MWI-4021',
        driverName: 'Muhammad Tariq',
        driverPhone: '0300-5541290',
        shift: 'Morning',
        status: 'On Time',
        isFavourite: true,
        stops: [
          BusStop(
            name: 'Ballo Khel Road Terminal',
            arrivalTime: '07:10 AM',
            distanceFromCampusKm: 34.0,
          ),
          BusStop(
            name: 'Jahaz Chowk',
            arrivalTime: '07:20 AM',
            distanceFromCampusKm: 31.5,
          ),
          BusStop(
            name: 'Zaka Center / GTS Chowk',
            arrivalTime: '07:30 AM',
            distanceFromCampusKm: 28.0,
          ),
          BusStop(
            name: 'Mianwali Bypass',
            arrivalTime: '07:40 AM',
            distanceFromCampusKm: 24.5,
          ),
          BusStop(
            name: 'Namal University Main Gate',
            arrivalTime: '08:15 AM',
            distanceFromCampusKm: 0.0,
          ),
        ],
      ),
      BusRoute(
        id: '2',
        routeNumber: 'R-02',
        routeName: 'Kamar Mushani & Isakhel Express',
        busPlateNumber: 'MWI-8814',
        driverName: 'Asif Khan',
        driverPhone: '0301-7789123',
        shift: 'Morning',
        status: 'Delayed',
        delayMinutes: 10,
        isFavourite: false,
        stops: [
          BusStop(
            name: 'Isakhel Bus Stand',
            arrivalTime: '06:45 AM',
            distanceFromCampusKm: 55.0,
          ),
          BusStop(
            name: 'Kamar Mushani Bazar',
            arrivalTime: '07:05 AM',
            distanceFromCampusKm: 44.0,
          ),
          BusStop(
            name: 'Kalabagh Mor',
            arrivalTime: '07:25 AM',
            distanceFromCampusKm: 33.0,
          ),
          BusStop(
            name: 'Namal University Main Gate',
            arrivalTime: '08:25 AM',
            distanceFromCampusKm: 0.0,
          ),
        ],
      ),
      BusRoute(
        id: '3',
        routeNumber: 'R-03',
        routeName: 'Kundian & Chashma Colony',
        busPlateNumber: 'MWI-1190',
        driverName: 'Zafar Iqbal',
        driverPhone: '0333-4120987',
        shift: 'Evening',
        status: 'On Time',
        isFavourite: false,
        stops: [
          BusStop(
            name: 'Namal University Main Gate',
            arrivalTime: '04:30 PM',
            distanceFromCampusKm: 0.0,
          ),
          BusStop(
            name: 'Mianwali Bypass',
            arrivalTime: '05:05 PM',
            distanceFromCampusKm: 24.5,
          ),
          BusStop(
            name: 'Kundian Railway Phatak',
            arrivalTime: '05:30 PM',
            distanceFromCampusKm: 41.0,
          ),
          BusStop(
            name: 'Chashma Barrage Colony',
            arrivalTime: '05:50 PM',
            distanceFromCampusKm: 52.0,
          ),
        ],
      ),
    ];
  }
}
