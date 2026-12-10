import 'package:cached_network_image/cached_network_image.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/date_format.dart';
import '../../../core/widgets/shake.dart';
import '../../auth/widgets/auth_field.dart';
import '../../auth/widgets/brand_submit_button.dart';
import '../view_models/admin_view_models.dart';
import 'admin_layout.dart';

export '../../auth/widgets/auth_field.dart' show AuthField;

/// Requirement 17: the card that holds a create/edit form. Shakes on a failed save,
/// shows the API's reason above the actions and ends with Guardar (brand gradient)
/// and, when editing, Eliminar.
class AdminFormCard extends StatelessWidget {
  const AdminFormCard({
    super.key,
    required this.children,
    required this.onSave,
    required this.saving,
    required this.shakes,
    this.title,
    this.errorMessage,
    this.saveLabel = 'Guardar cambios',
    this.onDelete,
    this.deleting = false,
    this.deleteLabel = 'Eliminar',
  });

  final String? title;
  final List<Widget> children;
  final VoidCallback onSave;
  final bool saving;
  final int shakes;
  final String? errorMessage;
  final String saveLabel;
  final VoidCallback? onDelete;
  final bool deleting;
  final String deleteLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Shake(
        trigger: shakes,
        distance: 8,
        child: Material(
          color: scheme.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.xl),
            side: BorderSide(color: scheme.outline),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 22, 24, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (title != null) ...[
                  Text(title!, style: theme.textTheme.titleMedium),
                  const SizedBox(height: 18),
                ],
                for (final child in children) ...[child, const SizedBox(height: 16)],
                AnimatedSize(
                  duration: AppMotion.of(context),
                  curve: AppMotion.curve,
                  child: errorMessage == null
                      ? const SizedBox(width: double.infinity)
                      : Padding(
                          padding: const EdgeInsets.only(bottom: 16),
                          child: _ErrorBanner(message: errorMessage!),
                        ),
                ),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    if (onDelete != null)
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: scheme.error,
                          side: BorderSide(color: scheme.error.withValues(alpha: 0.6)),
                        ),
                        onPressed: deleting || saving ? null : onDelete,
                        icon: deleting
                            ? const SizedBox.square(
                                dimension: 16,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.delete_outline, size: 18),
                        label: Text(deleteLabel),
                      ),
                    ConstrainedBox(
                      constraints: const BoxConstraints(minWidth: 200, maxWidth: 260),
                      child: BrandSubmitButton(
                        label: saveLabel,
                        ready: true,
                        loading: saving,
                        onPressed: onSave,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final error = theme.colorScheme.error;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: error.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: error.withValues(alpha: 0.5)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.error_outline, color: error, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(message, style: theme.textTheme.bodyMedium?.copyWith(color: error)),
          ),
        ],
      ),
    );
  }
}

/// Two fields side by side on wide screens, stacked on phones.
class AdminFieldRow extends StatelessWidget {
  const AdminFieldRow({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 560) {
          return Column(
            children: [
              for (var i = 0; i < children.length; i++) ...[
                if (i > 0) const SizedBox(height: 16),
                children[i],
              ],
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var i = 0; i < children.length; i++) ...[
              if (i > 0) const SizedBox(width: 16),
              Expanded(child: children[i]),
            ],
          ],
        );
      },
    );
  }
}

/// A select with the panel's input style; [error] comes from the API (422).
class AdminDropdown<T> extends StatelessWidget {
  const AdminDropdown({
    super.key,
    required this.label,
    required this.icon,
    required this.value,
    required this.items,
    required this.onChanged,
    this.error,
    this.validator,
  });

  final String label;
  final IconData icon;
  final T? value;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?>? onChanged;
  final String? error;
  final FormFieldValidator<T>? validator;

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<T>(
      initialValue: value,
      items: items,
      onChanged: onChanged,
      validator: validator,
      isExpanded: true,
      dropdownColor: Theme.of(context).colorScheme.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(AppRadius.md),
      decoration: InputDecoration(labelText: label, prefixIcon: Icon(icon), errorText: error),
    );
  }
}

/// Date (and optionally time) picker field in local time.
class AdminDateTimeField extends StatelessWidget {
  const AdminDateTimeField({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.withTime = true,
    this.error,
    this.clearable = false,
    this.icon = Icons.event_outlined,
  });

  final String label;
  final DateTime? value;
  final ValueChanged<DateTime?> onChanged;
  final bool withTime;
  final String? error;
  final bool clearable;
  final IconData icon;

  Future<void> _pick(BuildContext context) async {
    final now = DateTime.now();
    final initial = value ?? now;
    final day = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(now.year - 5),
      lastDate: DateTime(now.year + 5),
    );
    if (day == null || !context.mounted) return;
    if (!withTime) return onChanged(DateTime(day.year, day.month, day.day));
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initial),
    );
    if (time == null) return;
    onChanged(DateTime(day.year, day.month, day.day, time.hour, time.minute));
  }

  @override
  Widget build(BuildContext context) {
    final text = value == null
        ? 'Sin definir'
        : withTime
        ? '${DateFormatEs.weekdayDay(value!)} · ${DateFormatEs.time(value!)}'
        : DateFormatEs.long(value!);
    return InkWell(
      borderRadius: BorderRadius.circular(AppRadius.md),
      onTap: () => _pick(context),
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon),
          errorText: error,
          suffixIcon: clearable && value != null
              ? IconButton(
                  tooltip: 'Quitar',
                  icon: const Icon(Icons.close, size: 18),
                  onPressed: () => onChanged(null),
                )
              : const Icon(Icons.edit_calendar_outlined, size: 18),
        ),
        child: Text(text, style: Theme.of(context).textTheme.bodyLarge),
      ),
    );
  }
}

/// Several choices as chips (genres of a movie, movies of an event).
class AdminChipSelector<T> extends StatelessWidget {
  const AdminChipSelector({
    super.key,
    required this.label,
    required this.options,
    required this.selected,
    required this.labelOf,
    required this.onChanged,
    this.error,
  });

  final String label;
  final List<T> options;
  final List<T> selected;
  final String Function(T) labelOf;
  final ValueChanged<List<T>> onChanged;
  final String? error;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: theme.textTheme.labelMedium),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final option in options)
              FilterChip(
                label: Text(labelOf(option)),
                selected: selected.contains(option),
                showCheckmark: false,
                selectedColor: theme.colorScheme.primary,
                onSelected: (on) => onChanged(
                  on ? [...selected, option] : selected.where((s) => s != option).toList(),
                ),
              ),
          ],
        ),
        if (error != null) ...[
          const SizedBox(height: 6),
          Text(error!, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.error)),
        ],
      ],
    );
  }
}

/// On/off row inside a form (e.g. "Próximo estreno").
class AdminSwitchRow extends StatelessWidget {
  const AdminSwitchRow({
    super.key,
    required this.title,
    required this.value,
    required this.onChanged,
    this.subtitle,
  });

  final String title;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return SwitchListTile.adaptive(
      contentPadding: EdgeInsets.zero,
      title: Text(title, style: Theme.of(context).textTheme.titleSmall),
      subtitle: subtitle == null ? null : Text(subtitle!),
      value: value,
      onChanged: onChanged,
    );
  }
}

/// URL field (http/https) with a live preview of the image next to it.
class ImageUrlField extends StatelessWidget {
  const ImageUrlField({
    super.key,
    required this.controller,
    required this.label,
    this.error,
    this.aspectRatio = 2 / 3,
  });

  final TextEditingController controller;
  final String label;
  final String? error;
  final double aspectRatio;

  static String? validate(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return null;
    final uri = Uri.tryParse(v);
    final ok =
        uri != null && (uri.scheme == 'http' || uri.scheme == 'https') && uri.host.isNotEmpty;
    return ok ? null : 'Escribe una URL que empiece con http:// o https://';
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: AuthField(
            controller: controller,
            label: label,
            icon: Icons.image_outlined,
            keyboardType: TextInputType.url,
            validator: validate,
            serverError: error,
            helperText: 'Opcional. La vista previa aparece al pegar la URL.',
          ),
        ),
        const SizedBox(width: 14),
        ValueListenableBuilder<TextEditingValue>(
          valueListenable: controller,
          builder: (context, value, _) {
            final url = value.text.trim();
            final valid = url.isNotEmpty && validate(url) == null;
            return AnimatedContainer(
              duration: AppMotion.of(context),
              curve: AppMotion.curve,
              width: 64,
              height: 64 / aspectRatio,
              decoration: BoxDecoration(
                color: scheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(AppRadius.sm),
                border: Border.all(color: valid ? scheme.secondary : scheme.outline),
              ),
              clipBehavior: Clip.antiAlias,
              child: valid
                  ? CachedNetworkImage(
                      imageUrl: url,
                      fit: BoxFit.cover,
                      errorWidget: (_, _, _) =>
                          Icon(Icons.broken_image_outlined, color: scheme.error),
                    )
                  : Icon(Icons.image_not_supported_outlined, color: scheme.onSurfaceVariant),
            );
          },
        ),
      ],
    );
  }
}

/// Base of the create/edit pages. Loads the editor's data after the first frame,
/// lets the page fill its controllers once ([fill]) and runs save/delete with the
/// usual feedback: snackbar and back to the list on success, shake + reason otherwise.
abstract class AdminEditorState<W extends StatefulWidget, T> extends State<W> {
  final formKey = GlobalKey<FormState>();

  AdminEditorViewModel<T> get vm => context.read<AdminEditorViewModel<T>>();

  /// Copies the loaded record into the form's controllers (called once).
  void fill(T data);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await vm.load();
      final data = vm.data;
      if (mounted && data != null) setState(() => fill(data));
    });
  }

  /// Validates locally, then saves. [backPath] is where to go afterwards.
  Future<void> submit(
    Future<Object?> Function() action, {
    required String success,
    required String backPath,
  }) async {
    if (!(formKey.currentState?.validate() ?? true)) return;
    final result = await vm.save(action);
    if (!mounted || result == null) return;
    showAdminSnack(context, success);
    context.go(backPath);
  }

  /// Confirms, deletes and goes back; a 409 stays on the page with its reason.
  Future<void> remove(
    Future<void> Function() action, {
    required String title,
    required String message,
    required String success,
    required String backPath,
  }) async {
    final ok = await confirmAdminAction(context, title: title, message: message);
    if (!ok || !mounted) return;
    if (await vm.delete(action)) {
      if (!mounted) return;
      showAdminSnack(context, success);
      context.go(backPath);
    }
  }
}

/// Number parsing for the forms ('' → null).
int? parseInt(String text) => int.tryParse(text.trim());
double? parseDecimal(String text) => double.tryParse(text.trim().replaceAll(',', '.'));
String? emptyToNull(String text) => text.trim().isEmpty ? null : text.trim();
