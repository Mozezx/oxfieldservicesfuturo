import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:lucide_flutter/lucide_flutter.dart';
import '../../core/theme/app_colors.dart';
import '../../l10n/app_localizations.dart';
import '../reviews/reviews_provider.dart';

class InspectorMapScreen extends ConsumerStatefulWidget {
  const InspectorMapScreen({super.key});

  @override
  ConsumerState<InspectorMapScreen> createState() => _InspectorMapScreenState();
}

class _InspectorMapScreenState extends ConsumerState<InspectorMapScreen> {
  GoogleMapController? _mapController;
  PendingReviewPhase? _selectedPhase;

  @override
  Widget build(BuildContext context) {
    final reviewsAsync = ref.watch(pendingReviewsProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(AppLocalizations.of(context).mapTitle),
        actions: [
          IconButton(
            icon: const Icon(LucideIcons.refreshCw),
            onPressed: () => ref.invalidate(pendingReviewsProvider),
          ),
        ],
      ),
      body: reviewsAsync.when(
        loading: () => const Center(
            child: CircularProgressIndicator(color: AppColors.primary)),
        error: (e, _) => Center(
          child: Text(e.toString(),
              style: const TextStyle(color: AppColors.error)),
        ),
        data: (phases) {
          final phasesWithGps =
              phases.where((p) => p.latitude != null && p.longitude != null).toList();

          if (phases.isNotEmpty && phasesWithGps.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(LucideIcons.mapPinOff,
                      size: 56, color: AppColors.textDisabled),
                  const SizedBox(height: 12),
                  Text(
                    AppLocalizations.of(context).noPhaseGps,
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 15,
                      fontFamily: 'Inter',
                    ),
                  ),
                ],
              ),
            );
          }

          final markers = <Marker>{};
          for (final phase in phasesWithGps) {
            markers.add(
              Marker(
                markerId: MarkerId(phase.id),
                position: LatLng(phase.latitude!, phase.longitude!),
                infoWindow: InfoWindow(
                  title: phase.project.title,
                  snippet: 'Fase ${phase.order}: ${phase.name}',
                ),
                icon: BitmapDescriptor.defaultMarkerWithHue(
                    BitmapDescriptor.hueOrange),
                onTap: () {
                  setState(() => _selectedPhase = phase);
                },
              ),
            );
          }

          final initialCamera = phasesWithGps.isNotEmpty
              ? CameraPosition(
                  target: LatLng(
                    phasesWithGps.first.latitude!,
                    phasesWithGps.first.longitude!,
                  ),
                  zoom: 12,
                )
              : const CameraPosition(
                  target: LatLng(-23.5489, -46.6388), // São Paulo fallback
                  zoom: 10,
                );

          return Stack(
            children: [
              GoogleMap(
                initialCameraPosition: initialCamera,
                markers: markers,
                onMapCreated: (c) => _mapController = c,
                onTap: (_) => setState(() => _selectedPhase = null),
                myLocationButtonEnabled: true,
                myLocationEnabled: true,
              ),
              // Contador de pendentes
              Positioned(
                top: 12,
                left: 12,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.12),
                        blurRadius: 8,
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      const Icon(LucideIcons.alertCircle,
                          size: 14, color: AppColors.warning),
                      const SizedBox(width: 6),
                      Text(
                        AppLocalizations.of(context).seeAll(phasesWithGps.length),
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          fontFamily: 'Inter',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              // Bottom sheet da fase selecionada
              if (_selectedPhase != null)
                Positioned(
                  bottom: 0,
                  left: 0,
                  right: 0,
                  child: _PhaseBottomCard(
                    phase: _selectedPhase!,
                    onReview: () =>
                        context.go('/reviews/${_selectedPhase!.id}'),
                    onClose: () => setState(() => _selectedPhase = null),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _PhaseBottomCard extends StatelessWidget {
  const _PhaseBottomCard({
    required this.phase,
    required this.onReview,
    required this.onClose,
  });

  final PendingReviewPhase phase;
  final VoidCallback onReview;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        boxShadow: [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 20,
            offset: Offset(0, -4),
          ),
        ],
      ),
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  phase.project.title,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    fontFamily: 'Inter',
                  ),
                ),
              ),
              IconButton(
                icon: const Icon(LucideIcons.x, size: 18),
                onPressed: onClose,
              ),
            ],
          ),
          Text(
            'Fase ${phase.order}: ${phase.name}',
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 13,
              fontFamily: 'Inter',
            ),
          ),
          if (phase.project.address != null) ...[
            const SizedBox(height: 4),
            Row(
              children: [
                const Icon(LucideIcons.mapPin,
                    size: 13, color: AppColors.textTertiary),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    phase.project.address!,
                    style: const TextStyle(
                      color: AppColors.textTertiary,
                      fontSize: 12,
                      fontFamily: 'Inter',
                    ),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: onReview,
              icon: const Icon(LucideIcons.clipboardCheck, size: 18),
              label: Text(AppLocalizations.of(context).inspectPhase),
            ),
          ),
        ],
      ),
    );
  }
}
