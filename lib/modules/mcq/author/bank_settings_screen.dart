import 'package:bank_format/bank_format.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/layout.dart';
import '../learn/mcq_providers.dart';
import 'author_controller.dart';

const _swatches = ['#F5A623', '#E53935', '#8E24AA', '#3949AB', '#1E88E5', '#00897B', '#43A047', '#6D4C41', '#546E7A'];
const _icons = {
  'quiz': Icons.quiz, 'bolt': Icons.bolt, 'menu_book': Icons.menu_book, 'electrical_services': Icons.electrical_services,
  'power': Icons.power, 'cable': Icons.cable, 'build': Icons.build, 'construction': Icons.construction, 'science': Icons.science,
  'calculate': Icons.calculate, 'school': Icons.school, 'fact_check': Icons.fact_check, 'checklist': Icons.checklist,
  'rule': Icons.rule, 'warning': Icons.warning_amber, 'shield': Icons.shield_outlined, 'home': Icons.home_outlined,
  'factory': Icons.factory_outlined, 'solar_power': Icons.solar_power, 'ev_station': Icons.ev_station,
  'lightbulb': Icons.lightbulb_outline, 'speed': Icons.speed, 'timer': Icons.timer_outlined, 'description': Icons.description_outlined,
  'gavel': Icons.gavel, 'engineering': Icons.engineering, 'handyman': Icons.handyman, 'settings_input_component': Icons.settings_input_component,
  'sensors': Icons.sensors, 'battery_charging_full': Icons.battery_charging_full,
};

/// The Material icon for a bank's `icon` name.
IconData bankIcon(String name) => _icons[name] ?? Icons.quiz;

/// Edits a bank's title, description, colour, icon and licence.
class BankSettingsScreen extends ConsumerStatefulWidget {
  const BankSettingsScreen({super.key, required this.folderName});

  final String folderName;

  @override
  ConsumerState<BankSettingsScreen> createState() => _BankSettingsScreenState();
}

class _BankSettingsScreenState extends ConsumerState<BankSettingsScreen> {
  BankMeta? _meta;

  @override
  Widget build(BuildContext context) {
    final bank = ref.watch(authorControllerProvider).banks.where((b) => b.folder == 'banks/${widget.folderName}').firstOrNull?.bank;
    if (bank == null) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    final meta = _meta ??= bank.meta;
    String? opt(String v) => v.trim().isEmpty ? null : v.trim();

    return Scaffold(
      appBar: AppBar(
        title: Text('Bank settings — ${bank.meta.title}'),
        actions: [
          FilledButton(
            onPressed: () async {
              await ref.read(authorControllerProvider.notifier).apply((e) => e.saveMeta(bank.folder, meta));
              if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Saved')));
            },
            child: const Text('Save'),
          ),
          const SizedBox(width: 12),
        ],
      ),
      body: ListView(
        padding: pagePadding(context, maxWidth: formWidth),
        children: [
          Text('Id: ${meta.id} (never changes)'),
          const SizedBox(height: 12),
          TextFormField(
            initialValue: meta.title,
            decoration: const InputDecoration(labelText: 'Title', border: OutlineInputBorder()),
            onChanged: (v) => setState(() => _meta = meta.copyWith(title: v)),
          ),
          const SizedBox(height: 12),
          TextFormField(
            initialValue: meta.description ?? '',
            decoration: const InputDecoration(labelText: 'Description', border: OutlineInputBorder()),
            onChanged: (v) => setState(() => _meta = meta.copyWith(description: () => opt(v))),
          ),
          const SizedBox(height: 12),
          TextFormField(
            initialValue: meta.licence ?? '',
            decoration: const InputDecoration(labelText: 'Licence (e.g. CC-BY-4.0)', border: OutlineInputBorder()),
            onChanged: (v) => setState(() => _meta = meta.copyWith(licence: () => opt(v))),
          ),
          const SizedBox(height: 16),
          const Text('Colour'),
          const SizedBox(height: 8),
          Wrap(spacing: 8, children: [
            for (final hex in _swatches)
              InkWell(
                onTap: () => setState(() => _meta = meta.copyWith(colour: hex)),
                child: CircleAvatar(
                  backgroundColor: bankColour(hex),
                  child: meta.colour.toUpperCase() == hex ? const Icon(Icons.check, color: Colors.white) : null,
                ),
              ),
            SizedBox(
              width: 120,
              child: TextFormField(
                key: ValueKey(meta.colour),
                initialValue: meta.colour,
                decoration: const InputDecoration(labelText: 'Hex', isDense: true),
                onFieldSubmitted: (v) {
                  if (RegExp(r'^#[0-9A-Fa-f]{6}$').hasMatch(v.trim())) setState(() => _meta = meta.copyWith(colour: v.trim().toUpperCase()));
                },
              ),
            ),
          ]),
          const SizedBox(height: 16),
          const Text('Icon'),
          const SizedBox(height: 8),
          Wrap(spacing: 4, runSpacing: 4, children: [
            for (final e in _icons.entries)
              IconButton(
                tooltip: e.key,
                isSelected: meta.icon == e.key,
                icon: Icon(e.value),
                onPressed: () => setState(() => _meta = meta.copyWith(icon: e.key)),
              ),
          ]),
        ],
      ),
    );
  }
}
