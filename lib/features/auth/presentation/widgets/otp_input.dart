import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Single-digit OTP boxes (e.g. 6 digits). Calls [onComplete] when all digits are entered.
/// Supports paste: pasted code is split across boxes.
class OtpInput extends StatefulWidget {
  const OtpInput({
    super.key,
    this.length = 6,
    this.onComplete,
    this.onChanged,
    this.autofocus = true,
  });

  final int length;
  final ValueChanged<String>? onComplete;
  final ValueChanged<String>? onChanged;
  final bool autofocus;

  @override
  State<OtpInput> createState() => _OtpInputState();
}

class _OtpInputState extends State<OtpInput> {
  late List<TextEditingController> _controllers;
  late List<FocusNode> _focusNodes;

  @override
  void initState() {
    super.initState();
    _controllers = List.generate(
      widget.length,
      (_) => TextEditingController(),
    );
    _focusNodes = List.generate(widget.length, (_) => FocusNode());
  }

  @override
  void dispose() {
    for (final c in _controllers) c.dispose();
    for (final f in _focusNodes) f.dispose();
    super.dispose();
  }

  String get _currentCode => _controllers.map((c) => c.text).join().trim();

  void _onChanged(int index, String value) {
    if (value.length > 1) {
      final digits = value.replaceAll(RegExp(r'\D'), '').split('');
      for (var i = 0; i < digits.length && index + i < widget.length; i++) {
        _controllers[index + i].text = digits[i];
      }
      final last = (index + digits.length).clamp(0, widget.length - 1);
      _focusNodes[last].requestFocus();
      _checkComplete();
      return;
    }
    if (value.isEmpty) {
      if (index > 0) {
        _focusNodes[index - 1].requestFocus();
        _controllers[index - 1].clear();
      }
      return;
    }
    if (index < widget.length - 1) {
      _focusNodes[index + 1].requestFocus();
    }
    _checkComplete();
  }

  void _checkComplete() {
    final code = _currentCode;
    widget.onChanged?.call(code);
    if (code.length == widget.length) {
      widget.onComplete?.call(code);
    }
  }

  static const double _minBoxSize = 40;
  static const double _maxBoxSize = 52;
  static const double _gap = 8;
  /// Horizontal margin to subtract from screen width (matches typical screen padding).
  static const double _horizontalMargin = 48;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final screenWidth = MediaQuery.sizeOf(context).width;
    final maxWidth = screenWidth - _horizontalMargin;
    final totalGap = _gap * (widget.length - 1);
    final available = maxWidth - totalGap;
    final boxSize = (available / widget.length).clamp(_minBoxSize, _maxBoxSize);

    return Directionality(
      textDirection: TextDirection.ltr,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: List.generate(widget.length, (i) {
          return Padding(
            padding: EdgeInsets.only(
              left: i == 0 ? 0 : _gap / 2,
              right: i == widget.length - 1 ? 0 : _gap / 2,
            ),
            child: SizedBox(
              width: boxSize,
              height: boxSize,
              child: TextField(
                controller: _controllers[i],
                focusNode: _focusNodes[i],
                textAlign: TextAlign.center,
                keyboardType: TextInputType.number,
                maxLength: 1,
                autofocus: widget.autofocus && i == 0,
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1,
                ),
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                ],
                decoration: InputDecoration(
                  counterText: '',
                  contentPadding: EdgeInsets.symmetric(
                    vertical: (boxSize - 24) / 2,
                  ),
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(
                      color: colorScheme.outline.withOpacity(0.8),
                      width: 1.5,
                    ),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(
                      color: colorScheme.outline.withOpacity(0.8),
                      width: 1.5,
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(
                      color: colorScheme.primary,
                      width: 2,
                    ),
                  ),
                ),
                onChanged: (v) => _onChanged(i, v),
              ),
            ),
          );
        }),
      ),
    );
  }
}
