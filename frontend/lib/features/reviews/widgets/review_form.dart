import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../models/review.dart';
import 'rating_stars.dart';

/// "Tu reseña": stars + comment. Used to publish and to edit.
class ReviewForm extends StatefulWidget {
  const ReviewForm({
    super.key,
    required this.onSubmit,
    this.initial,
    this.submitting = false,
    this.fieldErrors = const {},
    this.formError,
    this.onCancel,
  });

  final Review? initial;
  final bool submitting;
  final Map<String, String> fieldErrors;
  final String? formError;
  final Future<bool> Function(int rating, String comment) onSubmit;
  final VoidCallback? onCancel;

  @override
  State<ReviewForm> createState() => _ReviewFormState();
}

class _ReviewFormState extends State<ReviewForm> {
  late int _rating = widget.initial?.rating ?? 0;
  late final TextEditingController _comment = TextEditingController(text: widget.initial?.comment);

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final ok = await widget.onSubmit(_rating, _comment.text);
    if (ok && mounted && widget.initial == null) {
      _comment.clear();
      setState(() => _rating = 0);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final editing = widget.initial != null;
    final ratingError = widget.fieldErrors['rating'];

    return Material(
      key: const Key('review-form'),
      color: theme.colorScheme.surface,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(editing ? 'Editar tu reseña' : 'Tu reseña', style: theme.textTheme.titleSmall),
            const SizedBox(height: 6),
            RatingStars(
              value: _rating.toDouble(),
              size: 28,
              onChanged: widget.submitting ? null : (value) => setState(() => _rating = value),
            ),
            if (ratingError != null)
              Text(ratingError, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.error)),
            const SizedBox(height: 10),
            TextField(
              key: const Key('review-comment'),
              controller: _comment,
              enabled: !widget.submitting,
              minLines: 3,
              maxLines: 6,
              maxLength: Review.maxComment,
              decoration: InputDecoration(
                hintText: '¿Qué te pareció?',
                errorText: widget.fieldErrors['comment'],
              ),
            ),
            if (widget.formError != null) ...[
              Text(widget.formError!, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.error)),
              const SizedBox(height: 8),
            ],
            Wrap(
              spacing: 10,
              runSpacing: 8,
              children: [
                FilledButton(
                  onPressed: widget.submitting ? null : _submit,
                  child: Text(editing ? 'Guardar cambios' : 'Publicar reseña'),
                ),
                if (widget.onCancel != null)
                  TextButton(onPressed: widget.submitting ? null : widget.onCancel, child: const Text('Cancelar')),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
