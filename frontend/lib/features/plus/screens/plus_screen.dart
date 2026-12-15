import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/widgets/mono_label.dart';
import '../../../core/widgets/select_chip.dart';
import '../../auth/view_models/session_view_model.dart';
import 'digital_tickets_screen.dart';
import 'door_check_screen.dart';

/// PLUS (/plus). A user sees their digital tickets; an admin also gets
/// «Validar entrada», the door of the cinema, and starts there.
class PlusScreen extends StatefulWidget {
  const PlusScreen({super.key});

  @override
  State<PlusScreen> createState() => _PlusScreenState();
}

class _PlusScreenState extends State<PlusScreen> {
  bool _door = true;

  @override
  Widget build(BuildContext context) {
    final isAdmin = context.select<SessionViewModel, bool>((s) => s.user?.isAdmin ?? false);
    if (!isAdmin) return const DigitalTicketsScreen();

    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const MonoLabel('PLUS · Boleto digital con QR'),
              const SizedBox(height: 6),
              Text(
                _door ? 'Validar entrada' : 'Mis boletos digitales',
                style: theme.textTheme.headlineMedium,
              ),
              const SizedBox(height: 12),
              Wrap(
                children: [
                  SelectChip(
                    label: 'Validar entrada',
                    selected: _door,
                    onTap: () => setState(() => _door = true),
                  ),
                  SelectChip(
                    label: 'Mis boletos',
                    selected: !_door,
                    onTap: () => setState(() => _door = false),
                  ),
                ],
              ),
            ],
          ),
        ),
        Expanded(
          child: _door ? const DoorCheckScreen() : const DigitalTicketsScreen(showHeader: false),
        ),
      ],
    );
  }
}
