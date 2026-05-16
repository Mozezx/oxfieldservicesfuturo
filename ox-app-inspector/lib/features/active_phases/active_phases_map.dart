import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:lucide_flutter/lucide_flutter.dart';
import '../../core/widgets/ox_empty_state.dart';
import '../../l10n/app_localizations.dart';
import 'active_phase.dart';
import 'active_phase_card.dart';

class ActivePhasesMap extends StatefulWidget {
  const ActivePhasesMap({super.key, required this.phases});

  final List<ActivePhase> phases;

  @override
  State<ActivePhasesMap> createState() => _ActivePhasesMapState();
}

class _ActivePhasesMapState extends State<ActivePhasesMap> {
  GoogleMapController? _mapController;

  Set<Marker> get _markers {
    return {
      for (final phase in widget.phases.where((p) => p.hasLocation))
        Marker(
          markerId: MarkerId(phase.id),
          position: LatLng(phase.latitude!, phase.longitude!),
          infoWindow: InfoWindow(
            title: phase.phaseName,
            snippet: phase.projectName,
          ),
          onTap: () => _showPhaseSheet(phase),
        ),
    };
  }

  LatLng get _initialCenter {
    final withLocation = widget.phases.where((p) => p.hasLocation).toList();
    if (withLocation.isEmpty) return const LatLng(-23.5505, -46.6333);
    final lat =
        withLocation.map((p) => p.latitude!).reduce((a, b) => a + b) /
            withLocation.length;
    final lng =
        withLocation.map((p) => p.longitude!).reduce((a, b) => a + b) /
            withLocation.length;
    return LatLng(lat, lng);
  }

  void _showPhaseSheet(ActivePhase phase) {
    showModalBottomSheet(
      context: context,
      useRootNavigator: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 16),
            ActivePhaseCard(phase: phase),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final phasesWithLocation =
        widget.phases.where((p) => p.hasLocation).toList();

    if (phasesWithLocation.isEmpty) {
      return OxEmptyState(
        icon: LucideIcons.mapPin,
        message: t.emptyStateNoMapData,
      );
    }

    return GoogleMap(
      initialCameraPosition: CameraPosition(
        target: _initialCenter,
        zoom: 13,
      ),
      markers: _markers,
      onMapCreated: (ctrl) => _mapController = ctrl,
      myLocationButtonEnabled: false,
      zoomControlsEnabled: false,
      mapToolbarEnabled: false,
      padding: const EdgeInsets.only(bottom: 80),
    );
  }

  @override
  void dispose() {
    _mapController?.dispose();
    super.dispose();
  }
}
