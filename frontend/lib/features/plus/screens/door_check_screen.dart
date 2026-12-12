import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/date_format.dart';
import '../../../core/widgets/brand_loader.dart';
import '../../../core/widgets/mono_label.dart';
import '../models/door_check.dart';
import '../view_models/door_check_view_model.dart';
import '../widgets/door_scanner.dart';

/// PLUS · «Validar entrada» (admins): the camera reads the QR (or the code is typed),
/// the API says whose ticket it is and whether it can enter, and the admin records it.
class DoorCheckScreen extends StatefulWidget {
  const DoorCheckScreen({super.key});

  @override
  State<DoorCheckScreen> createState() => _DoorCheckScreenState();
}

class _DoorCheckScreenState extends State<DoorCheckScreen> {
  final _code = TextEditingController();

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  void _submitCode(DoorCheckViewModel vm) {
    FocusScope.of(context).unfocus();
    vm.submitCode(_code.text);
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<DoorCheckViewModel>();
    final scanner = context.read<DoorScanner>();
    final theme = Theme.of(context);

    final reader = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.xl),
          child: AspectRatio(aspectRatio: 1, child: scanner.build(context, vm.onScanned)),
        ),
        const SizedBox(height: 14),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: TextField(
                key: const Key('door-code'),
                controller: _code,
                textCapitalization: TextCapitalization.characters,
                decoration: const InputDecoration(
                  labelText: 'Código del boleto',
                  hintText: 'MP-XXXXX',
                  prefixIcon: Icon(Icons.keyboard_outlined),
                ),
                onSubmitted: (_) => _submitCode(vm),
              ),
            ),
            const SizedBox(width: 10),
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: FilledButton(
                key: const Key('door-code-submit'),
                onPressed: vm.busy ? null : () => _submitCode(vm),
                child: const Text('Validar'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Material(
          color: Colors.transparent,
          child: SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: vm.autoCheckIn,
            onChanged: vm.setAutoCheckIn,
            title: const Text('Registrar al escanear'),
            subtitle: const Text('Para filas largas: el QR válido entra sin confirmar.'),
          ),
        ),
      ],
    );

    final result = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _ResultPanel(
          vm: vm,
          onNext: () {
            _code.clear();
            vm.reset();
          },
        ),
        const SizedBox(height: 14),
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          runSpacing: 8,
          children: [
            Text(
              '${vm.enteredCount} ${vm.enteredCount == 1 ? 'entrada registrada' : 'entradas registradas'} '
              'desde aquí',
              style: theme.textTheme.bodySmall,
            ),
            TextButton.icon(
              onPressed: () => context.go('/admin/accesos'),
              icon: const Icon(Icons.fact_check_outlined, size: 18),
              label: const Text('Ver accesos del día'),
            ),
          ],
        ),
      ],
    );

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth >= 860) {
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(width: 380, child: reader),
                const SizedBox(width: 24),
                Expanded(child: result),
              ],
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [result, const SizedBox(height: 18), reader],
          );
        },
      ),
    );
  }
}

class _ResultPanel extends StatelessWidget {
  const _ResultPanel({required this.vm, required this.onNext});

  final DoorCheckViewModel vm;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    switch (vm.state) {
      case DoorState.idle:
        return _Panel(
          color: scheme.outline,
          icon: Icons.qr_code_scanner,
          title: 'Listo para escanear',
          message: 'Apunta la cámara al QR del boleto o escribe su código.',
        );
      case DoorState.checking:
        return _Panel(
          color: scheme.secondary,
          leading: const BrandLoader(size: 40),
          title: 'Revisando el boleto…',
        );
      case DoorState.ready:
        return _Panel(
          key: const Key('door-ready'),
          color: AppColors.success,
          icon: Icons.check_circle_outline,
          title: 'Boleto válido',
          check: vm.check,
          actions: [
            FilledButton.icon(
              key: const Key('door-confirm'),
              onPressed: vm.confirm,
              icon: const Icon(Icons.login, size: 18),
              label: const Text('Registrar entrada'),
            ),
            TextButton(onPressed: onNext, child: const Text('Cancelar')),
          ],
        );
      case DoorState.entered:
        return _Panel(
          key: const Key('door-entered'),
          color: AppColors.success,
          icon: Icons.verified,
          title: 'Entrada registrada',
          message: '¡Que disfrute la función!',
          check: vm.check,
          actions: [
            FilledButton.icon(
              key: const Key('door-next'),
              onPressed: onNext,
              icon: const Icon(Icons.qr_code_scanner, size: 18),
              label: const Text('Escanear siguiente'),
            ),
          ],
        );
      case DoorState.rejected:
        final rejection = vm.rejection!;
        final soft =
            rejection.result == ScanResult.alreadyUsed || rejection.result == ScanResult.tooEarly;
        return _Panel(
          key: const Key('door-rejected'),
          color: soft ? AppColors.warning : scheme.error,
          icon: soft ? Icons.warning_amber_rounded : Icons.block,
          title: 'No puede entrar · ${rejection.result.label}',
          message: rejection.message,
          check: vm.check,
          actions: [
            FilledButton.icon(
              key: const Key('door-next'),
              onPressed: onNext,
              icon: const Icon(Icons.qr_code_scanner, size: 18),
              label: const Text('Escanear siguiente'),
            ),
          ],
        );
    }
  }
}

/// The colored card of the result, with the ticket's data when there is one.
class _Panel extends StatelessWidget {
  const _Panel({
    super.key,
    required this.color,
    required this.title,
    this.icon,
    this.leading,
    this.message,
    this.check,
    this.actions = const [],
  });

  final Color color;
  final String title;
  final IconData? icon;
  final Widget? leading;
  final String? message;
  final DoorCheck? check;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final r = check?.reservation;
    final s = r?.showtime;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: color.withValues(alpha: 0.6), width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              leading ?? Icon(icon, size: 36, color: color),
              const SizedBox(width: 14),
              Expanded(
                child: Text(title, style: theme.textTheme.headlineSmall?.copyWith(color: color)),
              ),
            ],
          ),
          if (message != null) ...[
            const SizedBox(height: 8),
            Text(message!, style: theme.textTheme.bodyLarge),
          ],
          if (r != null && s != null) ...[
            const SizedBox(height: 16),
            Wrap(
              spacing: 24,
              runSpacing: 12,
              children: [
                _Info('Boleto', r.code),
                if (check!.buyerName != null) _Info('A nombre de', check!.buyerName!),
                _Info('Película', s.movie.title),
                _Info(
                  'Función',
                  '${DateFormatEs.weekdayDay(s.startsAt)} · ${DateFormatEs.time(s.startsAt)}',
                ),
                _Info('Sala', '${s.cinema.name} · ${s.room.name}'),
                _Info('Asientos', '${r.seats.join(', ')} (${r.ticketsLabel})'),
              ],
            ),
          ],
          if (actions.isNotEmpty) ...[
            const SizedBox(height: 18),
            Wrap(spacing: 10, runSpacing: 10, children: actions),
          ],
        ],
      ),
    );
  }
}

class _Info extends StatelessWidget {
  const _Info(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        MonoLabel(label),
        const SizedBox(height: 4),
        Text(value, style: Theme.of(context).textTheme.titleSmall),
      ],
    );
  }
}
