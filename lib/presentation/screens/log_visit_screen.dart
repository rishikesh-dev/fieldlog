import 'package:fieldlog/application/log_visit.dart';
import 'package:fieldlog/domain/entities/visit.dart';
import 'package:fieldlog/presentation/visit_labels.dart';
import 'package:material_ui/material_ui.dart';

const _ink = Color(0xff163c39);
const _muted = Color(0xff536b64);
const _teal = Color(0xff126b60);

class LogVisitScreen extends StatefulWidget {
  const LogVisitScreen({super.key, required this.onSave});

  final Future<void> Function(LogVisitRequest) onSave;

  @override
  State<LogVisitScreen> createState() => _LogVisitScreenState();
}

class _LogVisitScreenState extends State<LogVisitScreen> {
  final _formKey = GlobalKey<FormState>();
  String _shopName = '';
  String _note = '';
  VisitOutcome? _outcome;
  bool _showOutcomeError = false;
  bool _saving = false;
  String? _saveError;

  Future<void> _save() async {
    if (_saving) return;
    final valid = _formKey.currentState!.validate();
    setState(() => _showOutcomeError = _outcome == null);
    if (!valid || _outcome == null) return;
    _formKey.currentState!.save();
    FocusScope.of(context).unfocus();
    setState(() {
      _saving = true;
      _saveError = null;
    });
    try {
      await widget.onSave(
        LogVisitRequest(
          shopName: _shopName.trim(),
          outcome: _outcome!,
          note: _note.trim(),
        ),
      );
      if (mounted) Navigator.of(context).pop();
    } catch (_) {
      if (mounted) {
        setState(() {
          _saving = false;
          _saveError =
              'Could not save this visit on your device. Please try again.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xfff6f7f2),
        foregroundColor: _ink,
        title: const Text(
          'Log a visit',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: Form(
              key: _formKey,
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 16, 24, 28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Visit details',
                      style: Theme.of(context).textTheme.headlineMedium
                          ?.copyWith(
                            color: _ink,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -1,
                          ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Save the visit on this device. Sync will happen automatically.',
                      style: TextStyle(
                        color: _muted,
                        fontSize: 15,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 26),
                    const _FieldLabel('Shop name'),
                    const SizedBox(height: 8),
                    TextFormField(
                      key: const ValueKey('shopName'),
                      onSaved: (value) => _shopName = value ?? '',
                      textCapitalization: TextCapitalization.words,
                      maxLength: 120,
                      decoration: const InputDecoration(
                        hintText: 'e.g. Corner Market',
                        counterText: '',
                        prefixIcon: Icon(Icons.storefront_outlined),
                      ),
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                          ? 'Enter a shop name'
                          : null,
                    ),
                    const SizedBox(height: 24),
                    const _FieldLabel('Outcome'),
                    const SizedBox(height: 10),
                    for (final outcome in VisitOutcome.values) ...[
                      _OutcomeOption(
                        outcome: outcome,
                        selected: _outcome == outcome,
                        onTap: () => setState(() {
                          _outcome = outcome;
                          _showOutcomeError = false;
                        }),
                      ),
                      const SizedBox(height: 8),
                    ],
                    if (_showOutcomeError)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Text(
                          'Select an outcome',
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                          ),
                        ),
                      ),
                    const SizedBox(height: 16),
                    const _FieldLabel('Note', detail: 'Optional'),
                    const SizedBox(height: 8),
                    TextFormField(
                      key: const ValueKey('visitNote'),
                      onSaved: (value) => _note = value ?? '',
                      minLines: 3,
                      maxLines: 6,
                      maxLength: 1000,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: const InputDecoration(
                        hintText: 'Add a brief note about the visit',
                        alignLabelWithHint: true,
                      ),
                    ),
                    if (_saveError != null) ...[
                      Text(
                        _saveError!,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                    const SizedBox(height: 8),
                    FilledButton.icon(
                      onPressed: _saving ? null : _save,
                      icon: _saving
                          ? const SizedBox.square(
                              dimension: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.check_rounded),
                      label: Text(_saving ? 'Saving…' : 'Save visit'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.label, {this.detail});

  final String label;
  final String? detail;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          label,
          style: const TextStyle(
            color: _ink,
            fontSize: 17,
            fontWeight: FontWeight.w800,
          ),
        ),
        if (detail != null) ...[
          const SizedBox(width: 8),
          Text(detail!, style: const TextStyle(color: _muted, fontSize: 13)),
        ],
      ],
    );
  }
}

class _OutcomeOption extends StatelessWidget {
  const _OutcomeOption({
    required this.outcome,
    required this.selected,
    required this.onTap,
  });

  final VisitOutcome outcome;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final icon = switch (outcome) {
      VisitOutcome.completed => Icons.check_circle_outline_rounded,
      VisitOutcome.shopClosed => Icons.lock_outline_rounded,
      VisitOutcome.followUpNeeded => Icons.event_repeat_outlined,
    };
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: selected ? const Color(0xffe4f2e9) : Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(
            color: selected ? _teal : const Color(0xffd7e1d9),
            width: selected ? 1.5 : 1,
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: [
                Icon(icon, color: _teal),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    outcome.label,
                    style: const TextStyle(
                      color: _ink,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Icon(
                  selected
                      ? Icons.radio_button_checked_rounded
                      : Icons.radio_button_unchecked_rounded,
                  color: selected ? _teal : const Color(0xff70867c),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
