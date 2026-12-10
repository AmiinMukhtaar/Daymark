import 'package:flutter/material.dart';

import '../../services/app_lock_service.dart';
import 'lock_screen.dart';

/// Covers the whole app with the lock screen while the app lock is on and
/// the app is locked. It locks again when you come back after being away.
class AppLockGate extends StatefulWidget {
  const AppLockGate({super.key, required this.child});

  final Widget child;

  @override
  State<AppLockGate> createState() => _AppLockGateState();
}

class _AppLockGateState extends State<AppLockGate> with WidgetsBindingObserver {
  static const Duration _grace = Duration(seconds: 30);

  DateTime? _leftAt;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      _leftAt = DateTime.now();
    } else if (state == AppLifecycleState.resumed) {
      final left = _leftAt;
      _leftAt = null;

      if (left != null && DateTime.now().difference(left) > _grace) {
        appLock.lock();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appLock,
      builder: (context, _) => Stack(
        children: [
          widget.child,
          if (appLock.locked)
            const Positioned.fill(child: LockScreen(mode: LockMode.unlock)),
        ],
      ),
    );
  }
}
