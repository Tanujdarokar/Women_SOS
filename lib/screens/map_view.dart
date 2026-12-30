import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:share_plus/share_plus.dart';
import 'package:women_sos/services/history_service.dart';
import 'package:women_sos/models/history_model.dart';
import 'package:url_launcher/url_launcher.dart';

class MapView extends StatefulWidget {
  const MapView({super.key});

  @override
  State<MapView> createState() => _MapViewState();
}

class _MapViewState extends State<MapView> {
  static const String _overpassEndpoint =
      'https://overpass-api.de/api/interpreter';
  static const String _osrmBaseUrl =
      'https://router.project-osrm.org/route/v1/driving';

  GoogleMapController? _mapController;
  Position? _currentPosition;
  final Set<Marker> _markers = {};
  final Set<Polyline> _polylines = {};
  StreamSubscription<Position>? _positionStream;

  LatLng? _destination;
  String _destinationLabel = "Destination";
  bool _isSearchingNearby = false;
  bool _isLoadingLocation = true;
  String? _locationError;
  String _activeType = "";
  double _distanceToDestination = 0.0;
  int? _estimatedMinutes;

  @override
  void initState() {
    super.initState();
    _initLocationTracking();
  }

  @override
  void dispose() {
    _positionStream?.cancel();
    _mapController?.dispose();
    super.dispose();
  }

  Future<void> _initLocationTracking() async {
    if (mounted) {
      setState(() {
        _isLoadingLocation = true;
        _locationError = null;
      });
    }

    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      if (mounted) {
        setState(() {
          _isLoadingLocation = false;
          _locationError =
              "Location services are disabled. Please enable GPS to view the map.";
        });
      }
      return;
    }

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }

    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      if (mounted) {
        setState(() {
          _isLoadingLocation = false;
          _locationError = permission == LocationPermission.deniedForever
              ? "Location permission is permanently denied. Please enable it in app settings."
              : "Location permission is required to show your live safety map.";
        });
      }
      return;
    }

    await _getCurrentLocation();

    await _positionStream?.cancel();
    _positionStream = Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 10,
      ),
    ).listen((Position position) {
      if (!mounted) return;
      setState(() {
        _currentPosition = position;
        _isLoadingLocation = false;
        _locationError = null;
        _updateMarker(
          LatLng(position.latitude, position.longitude),
          "myLocation",
          "My Location",
          BitmapDescriptor.hueMagenta,
        );
        if (_destination != null) {
          _distanceToDestination = _computeStraightDistanceKm(
            position,
            _destination!,
          );
        }
      });
    });
  }

  Future<void> _getCurrentLocation() async {
    try {
      Position? position;
      try {
        position = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.high,
            timeLimit: Duration(seconds: 6),
          ),
        );
      } catch (_) {
        position = await Geolocator.getLastKnownPosition();
      }

      position ??= await Geolocator.getLastKnownPosition();

      if (position != null && mounted) {
        setState(() {
          _currentPosition = position;
          _isLoadingLocation = false;
          _locationError = null;
          _updateMarker(
            LatLng(position!.latitude, position.longitude),
            "myLocation",
            "My Location",
            BitmapDescriptor.hueMagenta,
          );
        });

        _mapController?.animateCamera(
          CameraUpdate.newLatLngZoom(
            LatLng(position.latitude, position.longitude),
            15.5,
          ),
        );
      } else if (mounted && _currentPosition == null) {
        setState(() {
          _isLoadingLocation = false;
          _locationError =
              "Unable to acquire GPS fix. Please move to an open area and retry.";
        });
      }
    } catch (e) {
      debugPrint("Location Error: $e");
      if (mounted && _currentPosition == null) {
        setState(() {
          _isLoadingLocation = false;
          _locationError = "Failed to fetch location. Please retry.";
        });
      }
    }
  }

  void _updateMarker(
    LatLng pos,
    String id,
    String title,
    double hue, {
    String? snippet,
    VoidCallback? onTap,
  }) {
    _markers.removeWhere((m) => m.markerId.value == id);
    _markers.add(
      Marker(
        markerId: MarkerId(id),
        position: pos,
        infoWindow: InfoWindow(title: title, snippet: snippet),
        icon: BitmapDescriptor.defaultMarkerWithHue(hue),
        onTap: onTap,
      ),
    );
  }

  double _computeStraightDistanceKm(Position start, LatLng dest) {
    final distanceInMeters = Geolocator.distanceBetween(
      start.latitude,
      start.longitude,
      dest.latitude,
      dest.longitude,
    );
    return distanceInMeters / 1000;
  }

  void _setStraightFallbackPath() {
    if (_currentPosition == null || _destination == null) return;
    _polylines.clear();
    _polylines.add(
      Polyline(
        polylineId: const PolylineId("route"),
        points: [
          LatLng(_currentPosition!.latitude, _currentPosition!.longitude),
          _destination!,
        ],
        color: const Color(0xFFE11D48),
        width: 6,
        jointType: JointType.round,
        startCap: Cap.roundCap,
        endCap: Cap.roundCap,
      ),
    );
    _distanceToDestination = _computeStraightDistanceKm(
      _currentPosition!,
      _destination!,
    );
    _estimatedMinutes = null;
  }

  /// Fetches a road-following route using the free public OSRM API (no key required).
  Future<void> _fetchOsrmRoute(LatLng dest) async {
    if (_currentPosition == null) return;
    final startLat = _currentPosition!.latitude;
    final startLng = _currentPosition!.longitude;

    setState(() {
      _setStraightFallbackPath();
    });

    final uri = Uri.parse(
      '$_osrmBaseUrl/$startLng,$startLat;${dest.longitude},${dest.latitude}'
      '?overview=full&geometries=geojson',
    );

    try {
      final response = await http.get(uri).timeout(const Duration(seconds: 8));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final routes = data['routes'] as List<dynamic>?;
        if (routes != null && routes.isNotEmpty) {
          final route = routes.first as Map<String, dynamic>;
          final geometry = route['geometry'] as Map<String, dynamic>?;
          final coords = geometry?['coordinates'] as List<dynamic>?;
          final distanceMeters = (route['distance'] as num?)?.toDouble();
          final durationSeconds = (route['duration'] as num?)?.toDouble();

          if (coords != null && coords.isNotEmpty && mounted) {
            final points = coords
                .map((c) => LatLng((c[1] as num).toDouble(), (c[0] as num).toDouble()))
                .toList();

            setState(() {
              _polylines.clear();
              _polylines.add(
                Polyline(
                  polylineId: const PolylineId("route"),
                  points: points,
                  color: const Color(0xFFE11D48),
                  width: 6,
                  jointType: JointType.round,
                  startCap: Cap.roundCap,
                  endCap: Cap.roundCap,
                ),
              );
              if (distanceMeters != null) {
                _distanceToDestination = distanceMeters / 1000;
              }
              if (durationSeconds != null) {
                _estimatedMinutes = (durationSeconds / 60).ceil();
              }
            });
          }
        }
      }
    } catch (e) {
      debugPrint("OSRM routing fallback to straight path: $e");
    }
  }

  void _shareLocation() {
    if (_currentPosition != null) {
      final String mapUrl =
          "https://www.google.com/maps/search/?api=1&query=${_currentPosition!.latitude},${_currentPosition!.longitude}";

      SharePlus.instance.share(
        ShareParams(
          text: "🚨 Emergency Live Tracking: View my location here: $mapUrl",
        ),
      );

      HistoryService.addHistoryItem(
        title: "Location Shared",
        description: "Your live location was shared with trusted contacts.",
        type: HistoryType.locationShare,
      );
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Unable to fetch current location")),
        );
      }
    }
  }

  String _amenityTagForType(String type) {
    switch (type) {
      case "Police":
        return "police";
      case "Hospital":
        return "hospital";
      case "Fire":
        return "fire_station";
      default:
        return "police";
    }
  }

  double _hueForType(String type) {
    switch (type) {
      case "Police":
        return BitmapDescriptor.hueAzure;
      case "Hospital":
        return BitmapDescriptor.hueGreen;
      case "Fire":
        return BitmapDescriptor.hueOrange;
      default:
        return BitmapDescriptor.hueAzure;
    }
  }

  /// Searches real nearby emergency facilities via the free OpenStreetMap Overpass API.
  Future<void> _searchNearby(String type, Color color) async {
    if (_currentPosition == null) {
      await _getCurrentLocation();
      if (_currentPosition == null) return;
    }

    setState(() {
      _isSearchingNearby = true;
      _activeType = type;
      _markers.removeWhere((m) => m.markerId.value.startsWith("nearby_"));
    });

    final double lat = _currentPosition!.latitude;
    final double lng = _currentPosition!.longitude;
    final String amenity = _amenityTagForType(type);
    final String query = '''
[out:json][timeout:10];
(
  node["amenity"="$amenity"](around:5000,$lat,$lng);
  way["amenity"="$amenity"](around:5000,$lat,$lng);
);
out center 15;
''';

    try {
      final response = await http
          .post(
            Uri.parse(_overpassEndpoint),
            headers: {
              'Content-Type': 'application/x-www-form-urlencoded',
              'User-Agent': 'WomenSOS/3.0.0 (Emergency Safety App)',
            },
            body: {'data': query},
          )
          .timeout(const Duration(seconds: 12));

      if (!mounted) return;

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final elements = (data['elements'] as List<dynamic>?) ?? [];

        final List<Map<String, dynamic>> places = [];
        for (final el in elements) {
          final mapEl = el as Map<String, dynamic>;
          final double? pLat = (mapEl['lat'] as num?)?.toDouble() ??
              (mapEl['center']?['lat'] as num?)?.toDouble();
          final double? pLng = (mapEl['lon'] as num?)?.toDouble() ??
              (mapEl['center']?['lon'] as num?)?.toDouble();
          if (pLat == null || pLng == null) continue;

          final tags = (mapEl['tags'] as Map<String, dynamic>?) ?? {};
          final name = (tags['name'] as String?)?.trim();
          final distMeters = Geolocator.distanceBetween(lat, lng, pLat, pLng);

          places.add({
            'id': mapEl['id'].toString(),
            'latLng': LatLng(pLat, pLng),
            'name': (name != null && name.isNotEmpty) ? name : "Nearby $type",
            'dist': distMeters,
          });
        }

        places.sort((a, b) => (a['dist'] as double).compareTo(b['dist'] as double));
        final topPlaces = places.take(10).toList();

        setState(() {
          for (int i = 0; i < topPlaces.length; i++) {
            final place = topPlaces[i];
            final LatLng pos = place['latLng'] as LatLng;
            final String name = place['name'] as String;
            final double distKm = (place['dist'] as double) / 1000;

            _updateMarker(
              pos,
              "nearby_${place['id']}",
              name,
              _hueForType(type),
              snippet: "${distKm.toStringAsFixed(2)} km • Tap to select route",
              onTap: () => _selectDestination(pos, name),
            );
          }
          _isSearchingNearby = false;
        });

        if (topPlaces.isNotEmpty) {
          final closest = topPlaces.first['latLng'] as LatLng;
          _mapController?.animateCamera(CameraUpdate.newLatLngZoom(closest, 14.2));
        }

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              topPlaces.isEmpty
                  ? "No $type locations found within 5 km"
                  : "Found ${topPlaces.length} nearby $type location(s)",
            ),
            backgroundColor: topPlaces.isEmpty ? Colors.orange : color,
            duration: const Duration(seconds: 2),
            behavior: SnackBarBehavior.floating,
          ),
        );
      } else {
        throw Exception("Overpass HTTP ${response.statusCode}");
      }
    } catch (e) {
      debugPrint("Overpass nearby search error: $e");
      if (!mounted) return;
      setState(() => _isSearchingNearby = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            "Could not load nearby $type locations. Check internet and try again.",
          ),
          backgroundColor: Colors.redAccent,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  void _selectDestination(LatLng position, String label) {
    setState(() {
      _destination = position;
      _destinationLabel = label;
      _updateMarker(position, "destination", label, BitmapDescriptor.hueRed);
    });
    _fetchOsrmRoute(position);
  }

  void _onMapTap(LatLng position) {
    _selectDestination(position, "Selected Destination");
  }

  void _clearRoute() {
    setState(() {
      _destination = null;
      _destinationLabel = "Destination";
      _markers.removeWhere((m) => m.markerId.value == "destination");
      _polylines.clear();
      _distanceToDestination = 0.0;
      _estimatedMinutes = null;
    });
  }

  Future<void> _startNavigation() async {
    if (_destination == null) return;

    final url =
        'https://www.google.com/maps/dir/?api=1&destination=${_destination!.latitude},${_destination!.longitude}&travelmode=driving';
    final Uri uri = Uri.parse(url);

    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Could not launch navigation app")),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (_currentPosition == null) {
      return Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: _isLoadingLocation
                ? Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CircularProgressIndicator(color: theme.colorScheme.primary),
                      const SizedBox(height: 16),
                      const Text(
                        "Locating satellite position...",
                        style: TextStyle(fontWeight: FontWeight.w500),
                      ),
                    ],
                  )
                : Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.location_off_rounded,
                        size: 64,
                        color: theme.colorScheme.primary,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        _locationError ?? "Location unavailable",
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 20),
                      ElevatedButton.icon(
                        onPressed: _initLocationTracking,
                        icon: const Icon(Icons.refresh_rounded),
                        label: const Text("RETRY LOCATION"),
                      ),
                      const SizedBox(height: 10),
                      TextButton(
                        onPressed: Geolocator.openAppSettings,
                        child: const Text("Open App Settings"),
                      ),
                    ],
                  ),
          ),
        ),
      );
    }

    return Scaffold(
      body: Stack(
        children: [
          GoogleMap(
            initialCameraPosition: CameraPosition(
              target: LatLng(
                _currentPosition!.latitude,
                _currentPosition!.longitude,
              ),
              zoom: 15.5,
            ),
            onMapCreated: (controller) => _mapController = controller,
            markers: _markers,
            polylines: _polylines,
            onTap: _onMapTap,
            myLocationEnabled: true,
            myLocationButtonEnabled: false,
            zoomControlsEnabled: false,
            compassEnabled: false,
            mapToolbarEnabled: false,
          ),

          // Top Search & Quick Chips Overlay
          Positioned(
            top: 50,
            left: 16,
            right: 16,
            child: Column(
              children: [
                _buildSearchBar(theme),
                const SizedBox(height: 12),
                _buildQuickSearchRow(),
              ],
            ),
          ),

          // Bottom Route Active Card
          if (_destination != null)
            Positioned(
              bottom: 230,
              left: 16,
              right: 16,
              child: Card(
                elevation: 8,
                shadowColor: theme.colorScheme.primary.withValues(alpha: 0.2),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(22),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.primary.withValues(alpha: 0.12),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.navigation_rounded,
                          color: theme.colorScheme.primary,
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              _destinationLabel,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              _estimatedMinutes != null
                                  ? "${_distanceToDestination.toStringAsFixed(2)} km • ~$_estimatedMinutes min"
                                  : "${_distanceToDestination.toStringAsFixed(2)} km away",
                              style: TextStyle(
                                color: theme.colorScheme.primary,
                                fontSize: 15,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ],
                        ),
                      ),
                      ElevatedButton(
                        onPressed: _startNavigation,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: theme.colorScheme.primary,
                          foregroundColor: Colors.white,
                          minimumSize: const Size(80, 44),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: const Text(
                          "NAVIGATE",
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

          // Map Control FABs
          Positioned(
            bottom: 90,
            right: 16,
            child: Column(
              children: [
                if (_destination != null) ...[
                  FloatingActionButton.small(
                    heroTag: "clearRoute",
                    backgroundColor: theme.cardColor,
                    onPressed: _clearRoute,
                    child: const Icon(
                      Icons.close_rounded,
                      color: Colors.redAccent,
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                FloatingActionButton.small(
                  heroTag: "myLocation",
                  backgroundColor: theme.cardColor,
                  onPressed: _getCurrentLocation,
                  child: Icon(
                    Icons.my_location_rounded,
                    color: theme.colorScheme.primary,
                  ),
                ),
                const SizedBox(height: 12),
                FloatingActionButton(
                  heroTag: "shareLoc",
                  backgroundColor: theme.colorScheme.primary,
                  onPressed: _shareLocation,
                  child: const Icon(
                    Icons.share_location_rounded,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),

          if (_isSearchingNearby)
            Center(
              child: CircularProgressIndicator(color: theme.colorScheme.primary),
            ),
        ],
      ),
    );
  }

  Widget _buildSearchBar(ThemeData theme) {
    return Container(
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(30),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 15,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        child: Row(
          children: [
            Icon(Icons.location_on_rounded, color: theme.colorScheme.primary),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                _destination == null
                    ? "Tap map or chip for safe route"
                    : "Safety Path Active",
                style: TextStyle(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                ),
              ),
            ),
            if (_destination != null)
              IconButton(
                onPressed: _clearRoute,
                icon: const Icon(
                  Icons.cancel_rounded,
                  color: Colors.grey,
                  size: 20,
                ),
              )
            else
              const Icon(Icons.touch_app_rounded, color: Colors.grey, size: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickSearchRow() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      child: Row(
        children: [
          _buildNearbyBtn(
            "Police",
            Icons.local_police_rounded,
            Colors.blueAccent,
          ),
          _buildNearbyBtn(
            "Hospital",
            Icons.local_hospital_rounded,
            Colors.teal,
          ),
          _buildNearbyBtn(
            "Fire",
            Icons.local_fire_department_rounded,
            Colors.orangeAccent,
          ),
        ],
      ),
    );
  }

  Widget _buildNearbyBtn(String label, IconData icon, Color color) {
    final bool isActive = _activeType == label;
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: FilterChip(
        selected: isActive,
        showCheckmark: false,
        avatar: Icon(icon, size: 16, color: isActive ? Colors.white : color),
        label: Text(
          label,
          style: TextStyle(
            color: isActive ? Colors.white : theme.colorScheme.onSurface,
            fontSize: 12,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: theme.cardColor,
        selectedColor: color,
        onSelected: (_) => _searchNearby(label, color),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: color.withValues(alpha: 0.25)),
        ),
        elevation: 2,
      ),
    );
  }
}
