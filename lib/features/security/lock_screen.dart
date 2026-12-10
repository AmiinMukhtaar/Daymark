import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/elements/design_kit.dart';
import '../../core/elements/glass_kit.dart';
import '../../core/elements/icons.dart';
import '../../core/utils/haptics.dart';
import '../../services/app_lock_service.dart';

enum LockMode {
  /// Covers the app until the right PIN (or fingerprint) is given.
  unlock,

  /// Asks for the current PIN and closes with true when it is right.
  verify,

  /// Creates a new PIN (enter it twice) and closes with true.
  create,
}

class LockScreen extends StatefulWidget {
  const LockScreen({super.key, required this.mode, this.title});

  final LockMode mode;
  final String? title;

  @override
  State<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends State<LockScreen>
    with SingleTickerProviderStateMixin {
  static const int _length = 4;

  String _pin = '';
  String? _first; // the first entry while creating a PIN
  String? _message;

  late final AnimationController _shake = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
  );

  @override
  void initState() {
    super.initState();

    if (widget.mode != LockMode.create && appLock.biometric) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _biometric());
    }
  }

  @override
  void dispose() {
    _shake.dispose();
    super.dispose();
  }

  String get _title {
    if (widget.title != null && _first == null) return widget.title!;

    switch (widget.mode) {
      case LockMode.create:
        return _first == null ? 'Create a PIN' : 'Confirm your PIN';
      case LockMode.unlock:
      case LockMode.verify:
        return 'Enter your PIN';
    }
  }

  String get _subtitle {
    if (_message != null) return _message!;

    switch (widget.mode) {
      case LockMode.create:
        return _first == null
            ? 'Choose 4 digits you will remember.'
            : 'Enter the same 4 digits again.';
      case LockMode.unlock:
        return 'Daymark is locked.';
      case LockMode.verify:
        return 'Confirm it is you.';
    }
  }

  Future<void> _biometric() async {
    final ok = await appLock.authenticateBiometric('Unlock Daymark');
    if (ok && mounted) _success();
  }

  void _success() {
    Haptics.success();

    if (widget.mode == LockMode.unlock) {
      appLock.unlock();
    } else {
      Navigator.of(context).pop(true);
    }
  }

  void _wrong(String message) {
    Haptics.medium();
    _shake.forward(from: 0);

    setState(() {
      _message = message;
      _pin = '';
    });
  }

  Future<void> _submit() async {
    final pin = _pin;

    switch (widget.mode) {
      case LockMode.unlock:
      case LockMode.verify:
        if (appLock.verify(pin)) {
          _success();
        } else {
          _wrong('Wrong PIN. Try again.');
        }
        break;

      case LockMode.create:
        if (_first == null) {
          setState(() {
            _first = pin;
            _pin = '';
            _message = null;
          });
        } else if (_first == pin) {
          await appLock.setPin(pin);
          if (mounted) _success();
        } else {
          _first = null;
          _wrong('The PINs did not match. Start again.');
        }
        break;
    }
  }

  void _press(String digit) {
    if (_pin.length >= _length) return;
    Haptics.tap();

    setState(() {
      _pin += digit;
      _message = null;
    });

    if (_pin.length == _length) {
      Future<void>.delayed(const Duration(milliseconds: 140), _submit);
    }
  }

  void _delete() {
    if (_pin.isEmpty) return;
    Haptics.tap();
    setState(() => _pin = _pin.substring(0, _pin.length - 1));
  }

  @override
  Widget build(BuildContext context) {
    final p = GlassPalette.of(context);
    final canClose = widget.mode != LockMode.unlock;
    final showBio = widget.mode != LockMode.create && appLock.biometric;

    Widget key(String digit) => _Key(label: digit, onTap: () => _press(digit));

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: GlassBackground(
        child: SafeArea(
          child: Column(
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                  child: canClose
                      ? DzIconButton(
                          icon: DzI.close,
                          onTap: () => Navigator.of(context).pop(false),
                        )
                      : const SizedBox(height: 46),
                ),
              ),
              Expanded(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 360),
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 74,
                            height: 74,
                            decoration: BoxDecoration(
                              gradient: ChallengeColors.of(4).linear,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: ChallengeColors.of(4).end.withValues(alpha: 0.4),
                                  blurRadius: 24,
                                  offset: const Offset(0, 10),
                                ),
                              ],
                            ),
                            alignment: Alignment.center,
                            child: const DzIcon(
                              DzI.lock,
                              size: 32,
                              color: Colors.white,
                              stroke: 2,
                            ),
                          ),
                          const SizedBox(height: 22),
                          Text(
                            _title,
                            textAlign: TextAlign.center,
                            style: glassFont(
                              size: 26,
                              weight: FontWeight.w900,
                              color: p.textPrimary,
                              letterSpacing: -0.7,
                            ),
                          ),
                          const SizedBox(height: 6),
                          AnimatedSwitcher(
                            duration: Dz.base,
                            child: Text(
                              _subtitle,
                              key: ValueKey(_subtitle),
                              textAlign: TextAlign.center,
                              style: glassFont(
                                size: 14,
                                weight: FontWeight.w600,
                                color: _message != null ? p.danger : p.textSecondary,
                              ),
                            ),
                          ),
                          const SizedBox(height: 28),
                          AnimatedBuilder(
                            animation: _shake,
                            builder: (context, child) {
                              final t = _shake.value;
                              final dx = math.sin(t * math.pi * 6) * 14 * (1 - t);
                              return Transform.translate(
                                offset: Offset(dx, 0),
                                child: child,
                              );
                            },
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                for (var i = 0; i < _length; i++)
                                  AnimatedContainer(
                                    duration: Dz.base,
                                    curve: Dz.spring,
                                    margin: const EdgeInsets.symmetric(horizontal: 10),
                                    width: i < _pin.length ? 20 : 16,
                                    height: i < _pin.length ? 20 : 16,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: i < _pin.length
                                          ? p.textPrimary
                                          : Colors.transparent,
                                      border: Border.all(
                                        color: i < _pin.length
                                            ? p.textPrimary
                                            : p.textSecondary.withValues(alpha: 0.5),
                                        width: 2,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 34),
                          for (final row in const [
                            ['1', '2', '3'],
                            ['4', '5', '6'],
                            ['7', '8', '9'],
                          ]) ...[
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [for (final d in row) key(d)],
                            ),
                            const SizedBox(height: 14),
                          ],
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              showBio
                                  ? _Key(
                                      icon: DzI.sparkle,
                                      onTap: _biometric,
                                    )
                                  : const SizedBox(width: 78, height: 78),
                              key('0'),
                              _Key(icon: DzI.back, onTap: _delete),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Key extends StatelessWidget {
  const _Key({this.label, this.icon, required this.onTap});

  final String? label;
  final DzI? icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = GlassPalette.of(context);

    return TapScale(
      onTap: onTap,
      hoverScale: 1.05,
      pressScale: 0.9,
      borderRadius: BorderRadius.circular(39),
      child: Container(
        width: 78,
        height: 78,
        decoration: BoxDecoration(
          color: p.chipFill,
          shape: BoxShape.circle,
          border: Border.all(color: p.chipBorder),
        ),
        alignment: Alignment.center,
        child: label != null
            ? Text(
                label!,
                style: glassFont(
                  size: 30,
                  weight: FontWeight.w800,
                  color: p.textPrimary,
                ),
              )
            : DzIcon(icon!, size: 26, color: p.textPrimary, stroke: 2),
      ),
    );
  }
}
