import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/widgets/async_view.dart';
import '../../../core/widgets/mono_label.dart';
import '../models/cinema_event.dart';
import '../view_models/events_view_model.dart';
import '../widgets/event_card.dart';

/// "Eventos": festivals, premieres, marathons and special screenings (GET /events).
class EventsScreen extends StatelessWidget {
  const EventsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<EventsViewModel>();
    final theme = Theme.of(context);
    return RefreshIndicator(
      onRefresh: vm.load,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const MonoLabel('Agenda'),
            const SizedBox(height: 6),
            Text('Eventos', style: theme.textTheme.headlineMedium),
            const SizedBox(height: 4),
            Text(
              'Festivales, premieres, maratones y funciones especiales en nuestros cines.',
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: 16),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _TypeChip(label: 'Todos', selected: vm.type == null, onTap: () => vm.setType(null)),
                  for (final type in EventType.values)
                    _TypeChip(
                      label: type.label,
                      icon: type.icon,
                      selected: vm.type == type,
                      onTap: () => vm.setType(type),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            AsyncView(
              status: vm.status,
              errorMessage: vm.errorMessage,
              emptyMessage: vm.type == null
                  ? 'No hay eventos programados por ahora.'
                  : 'No hay eventos de tipo "${vm.type!.label}" por ahora.',
              onRetry: vm.load,
              builder: (context) => LayoutBuilder(
                builder: (context, constraints) {
                  const gap = 14.0;
                  final columns = constraints.maxWidth >= 980 ? 2 : 1;
                  final width = (constraints.maxWidth - gap * (columns - 1)) / columns;
                  return Wrap(
                    spacing: gap,
                    runSpacing: gap,
                    children: [
                      for (final event in vm.events)
                        SizedBox(
                          width: width,
                          child: EventCard(
                            event: event,
                            onTap: () => context.go('/eventos/${event.id}'),
                          ),
                        ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TypeChip extends StatelessWidget {
  const _TypeChip({required this.label, required this.selected, required this.onTap, this.icon});

  final String label;
  final IconData? icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final chipTheme = Theme.of(context).chipTheme;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        avatar: icon == null ? null : Icon(icon, size: 16),
        label: Text(label),
        selected: selected,
        labelStyle: selected ? chipTheme.secondaryLabelStyle : chipTheme.labelStyle,
        onSelected: (_) => onTap(),
      ),
    );
  }
}
