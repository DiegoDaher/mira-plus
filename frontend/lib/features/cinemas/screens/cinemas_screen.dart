import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/widgets/async_view.dart';
import '../../../core/widgets/mono_label.dart';
import '../../../core/widgets/select_chip.dart';
import '../view_models/cinemas_view_model.dart';
import '../widgets/cinema_card.dart';

/// "Cines" (requirement 13): our cinemas (sucursales) and their rooms (GET /cinemas).
class CinemasScreen extends StatelessWidget {
  const CinemasScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<CinemasViewModel>();
    final theme = Theme.of(context);
    final cities = vm.cities;
    return RefreshIndicator(
      onRefresh: vm.load,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const MonoLabel('Sucursales'),
            const SizedBox(height: 6),
            Text('Cines', style: theme.textTheme.headlineMedium),
            const SizedBox(height: 4),
            Text(
              'Elige un cine para ver sus salas y las funciones de cada día.',
              style: theme.textTheme.bodyMedium,
            ),
            if (cities.length > 1) ...[
              const SizedBox(height: 16),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    SelectChip(
                      label: 'Todas',
                      selected: vm.city == null,
                      onTap: () => vm.setCity(null),
                    ),
                    for (final city in cities)
                      SelectChip(
                        label: city,
                        icon: Icons.place_outlined,
                        selected: vm.city == city,
                        onTap: () => vm.setCity(city),
                      ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 18),
            AsyncView(
              status: vm.status,
              errorMessage: vm.errorMessage,
              emptyMessage: 'Todavía no hay cines registrados.',
              onRetry: vm.load,
              builder: (context) => LayoutBuilder(
                builder: (context, constraints) {
                  const gap = 14.0;
                  final columns = constraints.maxWidth >= 1100
                      ? 3
                      : constraints.maxWidth >= 680
                      ? 2
                      : 1;
                  final width = (constraints.maxWidth - gap * (columns - 1)) / columns;
                  return Wrap(
                    spacing: gap,
                    runSpacing: gap,
                    children: [
                      for (final cinema in vm.cinemas)
                        SizedBox(
                          width: width,
                          child: CinemaCard(
                            cinema: cinema,
                            onTap: () => context.go('/cines/${cinema.id}'),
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
