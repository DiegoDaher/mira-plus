import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/shake.dart';

/// Estado visual de un [AuthField]. Nunca depende solo del color:
/// cada estado tiene además un ícono o un texto.
enum AuthFieldStatus { idle, focused, valid, warning, invalid }

/// Campo del login y el registro que cambia de color según su estado:
/// reposo (borde), foco (acento con brillo), válido (éxito con ✓),
/// advertencia (ámbar, p. ej. Bloq Mayús) e inválido (error, mensaje y sacudida).
///
/// La validación en vivo empieza después del primer blur o del primer
/// `Form.validate()`, para no marcar errores mientras se escribe por primera vez.
class AuthField extends StatefulWidget {
  const AuthField({
    super.key,
    required this.controller,
    required this.label,
    required this.icon,
    this.validator,
    this.serverError,
    this.helperText,
    this.obscurable = false,
    this.detectCapsLock = false,
    this.keyboardType,
    this.textInputAction,
    this.textCapitalization = TextCapitalization.none,
    this.autofillHints,
    this.onSubmitted,
    this.extraValidationListenable,
    this.maxLines = 1,
    this.inputFormatters,
  });

  final TextEditingController controller;
  final String label;
  final IconData icon;
  final FormFieldValidator<String>? validator;

  /// Error que devolvió la API (422) para este campo.
  final String? serverError;
  final String? helperText;

  /// Contraseña: oculta el texto y muestra el botón ver/ocultar.
  final bool obscurable;

  /// Pasa a advertencia si Bloq Mayús está activo mientras tiene el foco.
  final bool detectCapsLock;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final TextCapitalization textCapitalization;
  final Iterable<String>? autofillHints;
  final ValueChanged<String>? onSubmitted;

  /// Otro valor del que depende la validación (p. ej. la contraseña para su confirmación).
  final Listenable? extraValidationListenable;

  /// Más de una línea (p. ej. la sinopsis en el panel de administración).
  final int maxLines;
  final List<TextInputFormatter>? inputFormatters;

  @override
  State<AuthField> createState() => _AuthFieldState();
}

class _AuthFieldState extends State<AuthField> {
  final _focus = FocusNode();
  bool _touched = false;
  bool _obscured = true;
  bool _capsLock = false;
  int _shakes = 0;
  AuthFieldStatus _lastStatus = AuthFieldStatus.idle;

  @override
  void initState() {
    super.initState();
    _focus.addListener(_onFocusChange);
    widget.controller.addListener(_refresh);
    widget.extraValidationListenable?.addListener(_refresh);
    if (widget.detectCapsLock) HardwareKeyboard.instance.addHandler(_onKey);
  }

  @override
  void didUpdateWidget(AuthField old) {
    super.didUpdateWidget(old);
    if (old.controller != widget.controller) {
      old.controller.removeListener(_refresh);
      widget.controller.addListener(_refresh);
    }
    if (old.extraValidationListenable != widget.extraValidationListenable) {
      old.extraValidationListenable?.removeListener(_refresh);
      widget.extraValidationListenable?.addListener(_refresh);
    }
  }

  @override
  void dispose() {
    if (widget.detectCapsLock) HardwareKeyboard.instance.removeHandler(_onKey);
    widget.controller.removeListener(_refresh);
    widget.extraValidationListenable?.removeListener(_refresh);
    _focus.dispose();
    super.dispose();
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  void _onFocusChange() {
    if (!_focus.hasFocus && widget.controller.text.isNotEmpty) _touched = true;
    _readCapsLock();
    _refresh();
  }

  bool _onKey(KeyEvent event) {
    if (_focus.hasFocus) {
      final before = _capsLock;
      _readCapsLock();
      if (before != _capsLock) _refresh();
    }
    return false;
  }

  void _readCapsLock() {
    _capsLock =
        widget.detectCapsLock &&
        _focus.hasFocus &&
        HardwareKeyboard.instance.lockModesEnabled.contains(KeyboardLockMode.capsLock);
  }

  /// Envuelve el validador: un `Form.validate()` marca el campo como tocado.
  String? _validate(String? value) {
    final result = widget.validator?.call(value);
    if (!_touched) {
      _touched = true;
      WidgetsBinding.instance.addPostFrameCallback((_) => _refresh());
    }
    return result;
  }

  String? get _error {
    if (widget.serverError != null) return widget.serverError;
    if (!_touched) return null;
    return widget.validator?.call(widget.controller.text);
  }

  AuthFieldStatus _statusFor(String? error) {
    if (error != null) return AuthFieldStatus.invalid;
    if (_capsLock) return AuthFieldStatus.warning;
    if (_focus.hasFocus) return AuthFieldStatus.focused;
    final hasText = widget.controller.text.isNotEmpty;
    if (hasText && widget.validator != null && widget.validator!(widget.controller.text) == null) {
      return AuthFieldStatus.valid;
    }
    return AuthFieldStatus.idle;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final brand = BrandTheme.of(context);
    final error = _error;
    final status = _statusFor(error);

    if (status == AuthFieldStatus.invalid && _lastStatus != AuthFieldStatus.invalid) _shakes++;
    _lastStatus = status;

    final color = switch (status) {
      AuthFieldStatus.idle => scheme.outline,
      AuthFieldStatus.focused => scheme.secondary,
      AuthFieldStatus.valid => scheme.tertiary,
      AuthFieldStatus.warning => brand.warning,
      AuthFieldStatus.invalid => scheme.error,
    };
    final iconColor = status == AuthFieldStatus.idle ? scheme.onSurfaceVariant : color;
    final glows = switch (status) {
      AuthFieldStatus.focused => BrandTheme.glow(color),
      AuthFieldStatus.warning || AuthFieldStatus.invalid => BrandTheme.glow(color, alpha: 0.2),
      _ => const <BoxShadow>[],
    };
    final duration = AppMotion.of(context);

    return Shake(
      trigger: _shakes,
      child: TweenAnimationBuilder<Color?>(
        tween: ColorTween(end: color),
        duration: duration,
        curve: AppMotion.curve,
        builder: (context, animated, _) {
          final c = animated ?? color;
          final ic = status == AuthFieldStatus.idle ? iconColor : c;
          OutlineInputBorder border(double width) => OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppRadius.md),
            borderSide: BorderSide(color: c, width: width),
          );
          return Stack(
            children: [
              // Brillo detrás del campo (solo cubre la caja, no el texto de ayuda).
              Positioned(
                left: 0,
                right: 0,
                top: 0,
                height: widget.maxLines == 1 ? 48 : 24.0 * widget.maxLines + 24,
                child: AnimatedContainer(
                  duration: duration,
                  curve: AppMotion.curve,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    boxShadow: glows,
                  ),
                ),
              ),
              TextFormField(
                controller: widget.controller,
                focusNode: _focus,
                obscureText: widget.obscurable && _obscured,
                keyboardType: widget.keyboardType,
                textInputAction: widget.textInputAction,
                textCapitalization: widget.textCapitalization,
                autofillHints: widget.autofillHints,
                onFieldSubmitted: widget.onSubmitted,
                maxLines: widget.maxLines,
                inputFormatters: widget.inputFormatters,
                autovalidateMode: _touched ? AutovalidateMode.always : AutovalidateMode.disabled,
                validator: _validate,
                decoration: InputDecoration(
                  labelText: widget.label,
                  floatingLabelStyle: TextStyle(color: status == AuthFieldStatus.idle ? null : c),
                  prefixIcon: Icon(widget.icon, color: ic),
                  suffixIcon: _suffix(status, c, scheme),
                  errorText: widget.serverError,
                  helperText: status == AuthFieldStatus.warning
                      ? 'Bloq Mayús está activado'
                      : widget.helperText,
                  helperStyle: status == AuthFieldStatus.warning
                      ? theme.textTheme.bodySmall?.copyWith(color: brand.warning)
                      : null,
                  enabledBorder: border(status == AuthFieldStatus.idle ? 1 : 1.2),
                  focusedBorder: border(1.6),
                  errorBorder: border(1.2),
                  focusedErrorBorder: border(1.6),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget? _suffix(AuthFieldStatus status, Color color, ColorScheme scheme) {
    final marker = switch (status) {
      AuthFieldStatus.valid => Icon(Icons.check_circle, key: const ValueKey('valid'), color: color),
      AuthFieldStatus.warning => Icon(
        Icons.keyboard_capslock,
        key: const ValueKey('caps'),
        color: color,
      ),
      AuthFieldStatus.invalid => Icon(
        Icons.error_outline,
        key: const ValueKey('invalid'),
        color: color,
      ),
      _ => const SizedBox.shrink(key: ValueKey('none')),
    };
    final animatedMarker = AnimatedSwitcher(
      duration: AppMotion.of(context, AppMotion.fast),
      transitionBuilder: (child, animation) => ScaleTransition(scale: animation, child: child),
      child: marker,
    );
    if (!widget.obscurable) {
      return Padding(padding: const EdgeInsets.only(right: 4), child: animatedMarker);
    }
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        animatedMarker,
        IconButton(
          tooltip: _obscured ? 'Mostrar' : 'Ocultar',
          onPressed: () => setState(() => _obscured = !_obscured),
          icon: Icon(
            _obscured ? Icons.visibility_outlined : Icons.visibility_off_outlined,
            color: scheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}
