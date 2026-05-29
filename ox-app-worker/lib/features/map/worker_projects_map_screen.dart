import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:lucide_flutter/lucide_flutter.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../core/map/address_geocoding.dart';
import '../../core/map/project_map_marker_bitmap.dart';
import '../../core/theme/app_colors.dart';
import '../../l10n/app_localizations.dart';
import '../jobs/jobs_provider.dart';

/// Full-screen map of [JobModel.location] for projects returned by [activeJobsProvider].
class WorkerProjectsMapScreen extends ConsumerWidget {
  const WorkerProjectsMapScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context)!;
    final async = ref.watch(activeJobsProvider);

    return async.when(
      loading: () => Scaffold(
        appBar: AppBar(
          title: Text(
            t.workerMapTitle,
            style: const TextStyle(fontFamily: 'Inter', fontWeight: FontWeight.w700),
          ),
        ),
        body: const Center(child: CircularProgressIndicator(color: AppColors.primary)),
      ),
      error: (_, __) => Scaffold(
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(LucideIcons.arrowLeft),
            onPressed: () => context.pop(),
          ),
          title: Text(
            t.workerMapTitle,
            style: const TextStyle(fontFamily: 'Inter', fontWeight: FontWeight.w700),
          ),
        ),
        body: Center(child: Text(t.errorTryAgain)),
      ),
      data: (jobs) => _WorkerProjectsMapBody(jobs: jobs),
    );
  }
}

class _WorkerProjectsMapBody extends StatefulWidget {
  const _WorkerProjectsMapBody({required this.jobs});

  final List<JobModel> jobs;

  @override
  State<_WorkerProjectsMapBody> createState() => _WorkerProjectsMapBodyState();
}

class _WorkerProjectsMapBodyState extends State<_WorkerProjectsMapBody> {
  static const _defaultCenter = LatLng(-23.5505, -46.6333);

  // Standard Google Maps dark style
  static const _darkMapStyle = '''[
    {"elementType":"geometry","stylers":[{"color":"#212121"}]},
    {"elementType":"labels.text.fill","stylers":[{"color":"#757575"}]},
    {"elementType":"labels.text.stroke","stylers":[{"color":"#212121"}]},
    {"featureType":"administrative","elementType":"geometry","stylers":[{"color":"#757575"}]},
    {"featureType":"administrative.country","elementType":"labels.text.fill","stylers":[{"color":"#9e9e9e"}]},
    {"featureType":"administrative.locality","elementType":"labels.text.fill","stylers":[{"color":"#bdbdbd"}]},
    {"featureType":"poi","elementType":"labels.text.fill","stylers":[{"color":"#757575"}]},
    {"featureType":"poi.park","elementType":"geometry","stylers":[{"color":"#181818"}]},
    {"featureType":"poi.park","elementType":"labels.text.fill","stylers":[{"color":"#616161"}]},
    {"featureType":"poi.park","elementType":"labels.text.stroke","stylers":[{"color":"#1b1b1b"}]},
    {"featureType":"road","elementType":"geometry.fill","stylers":[{"color":"#2c2c2c"}]},
    {"featureType":"road","elementType":"labels.text.fill","stylers":[{"color":"#8a8a8a"}]},
    {"featureType":"road.arterial","elementType":"geometry","stylers":[{"color":"#373737"}]},
    {"featureType":"road.highway","elementType":"geometry","stylers":[{"color":"#3c3c3c"}]},
    {"featureType":"road.highway.controlled_access","elementType":"geometry","stylers":[{"color":"#4e4e4e"}]},
    {"featureType":"road.local","elementType":"labels.text.fill","stylers":[{"color":"#616161"}]},
    {"featureType":"transit","elementType":"labels.text.fill","stylers":[{"color":"#757575"}]},
    {"featureType":"water","elementType":"geometry","stylers":[{"color":"#000000"}]},
    {"featureType":"water","elementType":"labels.text.fill","stylers":[{"color":"#3d3d3d"}]}
  ]''';

  GoogleMapController? _controller;
  MapType _mapType = MapType.satellite;
  Set<Marker> _markers = {};
  bool _resolving = true;
  int _failedGeocode = 0;


  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _resolveMarkers());
  }

  @override
  void didUpdateWidget(covariant _WorkerProjectsMapBody oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_jobListSig(oldWidget.jobs) != _jobListSig(widget.jobs)) {
      _resolveMarkers();
    }
  }

  String _jobListSig(List<JobModel> jobs) {
    final ids = jobs.map((e) => e.id).toList()..sort();
    return ids.join('\u0001');
  }

  Future<void> _resolveMarkers() async {
    setState(() {
      _resolving = true;
      _markers = {};
      _failedGeocode = 0;
    });

    final withAddress =
        widget.jobs.where((j) => j.location.trim().isNotEmpty).toList();
    final t = AppLocalizations.of(context)!;

    if (withAddress.isEmpty) {
      if (mounted) {
        setState(() => _resolving = false);
      }
      return;
    }

    final dpr = MediaQuery.devicePixelRatioOf(context);
    final resolved = <({JobModel job, LatLng position})>[];
    final collisionCounts = <String, int>{};

    for (var i = 0; i < withAddress.length; i++) {
      if (i > 0) {
        await Future<void>.delayed(const Duration(milliseconds: 1100));
      }
      if (!mounted) return;
      final job = withAddress[i];
      final ll = await AddressGeocoding.geocode(job.location);
      if (ll == null) {
        _failedGeocode++;
        continue;
      }
      final key =
          '${ll.latitude.toStringAsFixed(4)}_${ll.longitude.toStringAsFixed(4)}';
      final idx = collisionCounts[key] ?? 0;
      collisionCounts[key] = idx + 1;
      final nudged = _nudge(ll, idx);
      resolved.add((job: job, position: nudged));
    }

    if (!mounted) return;

    final next = <Marker>{};
    for (var i = 0; i < resolved.length; i++) {
      final item = resolved[i];
      try {
        final icon = await buildProjectLabelMarker(
          title: item.job.title,
          devicePixelRatio: dpr,
        );
        if (!mounted) return;
        next.add(
          Marker(
            markerId: MarkerId(item.job.id),
            position: item.position,
            icon: icon,
            anchor: const Offset(0.5, 1.0),
            onTap: () => context.push('/jobs/${item.job.id}'),
          ),
        );
      } catch (_) {
        _failedGeocode++;
      }
    }

    setState(() {
      _markers = next;
      _resolving = false;
    });

    if (_failedGeocode > 0 && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(t.workerMapGeocodeWarning(_failedGeocode)),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }

    await _fitCamera(resolved.map((e) => e.position).toSet());
  }

  LatLng _nudge(LatLng base, int index) {
    if (index == 0) return base;
    final n = index * 1.2e-5;
    return LatLng(base.latitude + n, base.longitude + n);
  }

  Future<void> _fitCamera(Set<LatLng> points) async {
    final c = _controller;
    if (c == null || points.isEmpty) return;
    if (points.length == 1) {
      await c.animateCamera(CameraUpdate.newLatLngZoom(points.first, 14));
      return;
    }
    var minLat = 90.0;
    var maxLat = -90.0;
    var minLng = 180.0;
    var maxLng = -180.0;
    for (final p in points) {
      minLat = math.min(minLat, p.latitude);
      maxLat = math.max(maxLat, p.latitude);
      minLng = math.min(minLng, p.longitude);
      maxLng = math.max(maxLng, p.longitude);
    }
    if ((maxLat - minLat).abs() < 1e-5 && (maxLng - minLng).abs() < 1e-5) {
      await c.animateCamera(CameraUpdate.newLatLngZoom(points.first, 14));
      return;
    }
    final bounds = LatLngBounds(
      southwest: LatLng(minLat, minLng),
      northeast: LatLng(maxLat, maxLng),
    );
    try {
      await c.animateCamera(CameraUpdate.newLatLngBounds(bounds, 80));
    } catch (_) {
      await c.animateCamera(
        CameraUpdate.newLatLngZoom(
          LatLng((minLat + maxLat) / 2, (minLng + maxLng) / 2),
          12,
        ),
      );
    }
  }

  Future<void> _goToMyLocation() async {
    final t = AppLocalizations.of(context)!;
    if (!await Geolocator.isLocationServiceEnabled()) return;

    var status = await Permission.locationWhenInUse.status;
    if (!status.isGranted) {
      if (status.isPermanentlyDenied || status.isRestricted) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(t.workerMapLocationPermissionDenied),
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
        return;
      }
      status = await Permission.locationWhenInUse.request();
      if (!status.isGranted) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(t.workerMapLocationPermissionDenied),
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
        return;
      }
    }

    try {
      final pos = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );
      final target = LatLng(pos.latitude, pos.longitude);
      await _controller?.animateCamera(
        CameraUpdate.newLatLngZoom(target, 15),
      );
    } catch (_) {}
  }

  void _toggleMapType() {
    setState(() {
      _mapType = _mapType == MapType.satellite ? MapType.normal : MapType.satellite;
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final withAddress =
        widget.jobs.where((j) => j.location.trim().isNotEmpty).toList();

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final mapStyle = (_mapType == MapType.normal && isDark) ? _darkMapStyle : null;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(LucideIcons.arrowLeft),
          onPressed: () => context.pop(),
        ),
        title: Text(
          t.workerMapTitle,
          style: const TextStyle(fontFamily: 'Inter', fontWeight: FontWeight.w700),
        ),
      ),
      body: Stack(
        children: [
          if (withAddress.isEmpty && !_resolving)
            Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  t.workerMapEmpty,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 15,
                    fontFamily: 'Inter',
                  ),
                ),
              ),
            )
          else
            GoogleMap(
              initialCameraPosition: const CameraPosition(
                target: _defaultCenter,
                zoom: 11,
              ),
              mapType: _mapType,
              style: mapStyle,
              markers: _markers,
              myLocationButtonEnabled: false,
              zoomControlsEnabled: false,
              compassEnabled: true,
              onMapCreated: (c) {
                _controller = c;
                if (_markers.isNotEmpty) {
                  _fitCamera(_markers.map((m) => m.position).toSet());
                }
              },
            ),
          if (_resolving)
            const Positioned.fill(
              child: IgnorePointer(
                child: Center(
                  child: Card(
                    child: Padding(
                      padding: EdgeInsets.all(20),
                      child: CircularProgressIndicator(color: AppColors.primary),
                    ),
                  ),
                ),
              ),
            ),
          Positioned(
            left: 16,
            bottom: 16 + MediaQuery.of(context).padding.bottom,
            child: _RoundFab(
              onPressed: _goToMyLocation,
              icon: LucideIcons.navigation,
            ),
          ),
          Positioned(
            right: 16,
            bottom: 16 + MediaQuery.of(context).padding.bottom,
            child: _RoundFab(
              onPressed: _toggleMapType,
              icon: LucideIcons.layers,
            ),
          ),
        ],
      ),
    );
  }
}

class _RoundFab extends StatelessWidget {
  const _RoundFab({required this.onPressed, required this.icon});

  final VoidCallback onPressed;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? const Color(0xFF1A2235) : Colors.white;
    final fg = isDark ? const Color(0xFFF3F4F6) : AppColors.textPrimary;
    return Material(
      elevation: 4,
      shape: const CircleBorder(),
      color: bg,
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onPressed,
        child: SizedBox(
          width: 48,
          height: 48,
          child: Icon(icon, size: 22, color: fg),
        ),
      ),
    );
  }
}
