import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../providers/domain_cache_invalidation.dart';

class RealtimeSyncListener extends ConsumerStatefulWidget {
  const RealtimeSyncListener({super.key, required this.child});
  final Widget child;

  @override
  ConsumerState<RealtimeSyncListener> createState() => _RealtimeSyncListenerState();
}

class _RealtimeSyncListenerState extends ConsumerState<RealtimeSyncListener> {
  RealtimeChannel? _channel;
  StreamSubscription<AuthState>? _authSub;

  @override
  void initState() {
    super.initState();
    _authSub = Supabase.instance.client.auth.onAuthStateChange.listen((event) {
      _bindChannel(event.session?.user.id);
    });
    _bindChannel(Supabase.instance.client.auth.currentSession?.user.id);
  }

  Future<void> _bindChannel(String? userId) async {
    await _detach();
    if (userId == null) return;
    final channel = Supabase.instance.client.channel('app-sync-$userId');
    channel.onBroadcast(
      event: 'invalidate',
      callback: (payload) {
        final scopes = _parseScopes(payload);
        if (scopes.isNotEmpty) applyAdminRealtimeScopes(ref, scopes);
      },
    );
    channel.subscribe();
    _channel = channel;
  }

  Future<void> _detach() async {
    final current = _channel;
    _channel = null;
    if (current != null) {
      await Supabase.instance.client.removeChannel(current);
    }
  }

  Set<String> _parseScopes(Map<String, dynamic> payload) {
    final out = <String>{};
    final scope = payload['scope'];
    if (scope is String) out.add(scope);
    final scopes = payload['scopes'];
    if (scopes is List) {
      for (final value in scopes) {
        if (value is String) out.add(value);
      }
    }
    return out;
  }

  @override
  void dispose() {
    _detach();
    _authSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
