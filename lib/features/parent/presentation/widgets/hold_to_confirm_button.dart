import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';

/// Clean press-and-hold confirmation for pickup/drop-off.
class HoldToConfirmButton extends StatefulWidget {
  const HoldToConfirmButton({
    super.key,
    required this.label,
    required this.onConfirmed,
    this.holdDuration = const Duration(seconds: 2),
    this.warningMessage = 'Only mark if 100% sure',
  });

  final String label;
  final VoidCallback onConfirmed;
  final Duration holdDuration;
  final String warningMessage;

  @override
  State<HoldToConfirmButton> createState() => _HoldToConfirmButtonState();
}

class _HoldToConfirmButtonState extends State<HoldToConfirmButton> {
  bool _isHolding = false;
  double _progress = 0;
  Timer? _timer;
  DateTime? _holdStart;

  void _startHold() {
    _timer?.cancel();
    _holdStart = DateTime.now();
    setState(() {
      _isHolding = true;
      _progress = 0;
    });
    _timer = Timer.periodic(const Duration(milliseconds: 50), (_) {
      if (!mounted || _holdStart == null) return;
      final elapsed = DateTime.now().difference(_holdStart!);
      final p = elapsed.inMilliseconds / widget.holdDuration.inMilliseconds;
      if (p >= 1) {
        _timer?.cancel();
        _timer = null;
        widget.onConfirmed();
        setState(() {
          _isHolding = false;
          _progress = 0;
          _holdStart = null;
        });
        return;
      }
      setState(() => _progress = p);
    });
  }

  void _cancelHold() {
    _timer?.cancel();
    _timer = null;
    _holdStart = null;
    setState(() {
      _isHolding = false;
      _progress = 0;
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final secondsLeft = _isHolding
        ? (widget.holdDuration.inSeconds - (widget.holdDuration.inSeconds * _progress).round())
        : widget.holdDuration.inSeconds;

    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.82),
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.06),
                blurRadius: 20,
                offset: const Offset(0, 6),
              ),
            ],
          ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            widget.label,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
              color: colorScheme.onSurface,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 6),
          Text(
            _isHolding
                ? 'Keep holding… $secondsLeft s'
                : 'Press and hold for ${widget.holdDuration.inSeconds} seconds',
            style: theme.textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            widget.warningMessage,
            style: theme.textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
              fontStyle: FontStyle.italic,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 20),
          GestureDetector(
            onLongPressStart: (_) => _startHold(),
            onLongPressEnd: (_) => _cancelHold(),
            onLongPressUp: _cancelHold,
            child: Listener(
                onPointerUp: (_) => _cancelHold(),
                onPointerCancel: (_) => _cancelHold(),
                child: Container(
                  height: 56,
                  decoration: BoxDecoration(
                    color: _isHolding
                        ? colorScheme.primary.withOpacity(0.9)
                        : colorScheme.primary,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final progress = _progress.clamp(0.0, 1.0);
                      final width = constraints.maxWidth.isFinite
                          ? constraints.maxWidth * progress
                          : 0.0;
                      return Stack(
                        children: [
                          if (_isHolding && width > 0)
                            Positioned(
                              left: 0,
                              top: 0,
                              bottom: 0,
                              width: width,
                              child: Container(
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.25),
                                  borderRadius: BorderRadius.circular(16),
                                ),
                              ),
                            ),
                          Center(
                            child: Text(
                              _isHolding ? 'Hold…' : 'Hold to confirm',
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      );
                    },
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
