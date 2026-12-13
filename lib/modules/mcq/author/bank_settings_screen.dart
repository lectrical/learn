import 'package:bank_format/bank_format.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/app_theme.dart';
import '../../../core/palette.dart';
import '../../../core/widgets/area_box.dart';
import '../../../core/layout.dart';
import '../../../core/widgets/app_page.dart';
import '../learn/mcq_providers.dart';
import 'author_controller.dart';
import 'book_settings.dart';
import 'shares_settings.dart';
import 'tags_settings.dart';

const _swatches = ['#F5A623', '#E53935', '#8E24AA', '#3949AB', '#1E88E5', '#00897B', '#43A047', '#6D4C41', '#546E7A'];

/// The icon names a bank can use (stored in bank.yaml; the names come from
/// Material icons, so existing banks keep working) and the icon shown for each.
const _icons = {
  'quiz': FLucideIcons.listChecks, 'bolt': FLucideIcons.zap, 'menu_book': FLucideIcons.bookOpen,
  'electrical_services': FLucideIcons.plug, 'power': FLucideIcons.power, 'cable': FLucideIcons.cable,
  'build': FLucideIcons.wrench, 'construction': FLucideIcons.construction, 'science': FLucideIcons.flaskConical,
  'calculate': FLucideIcons.calculator, 'school': FLucideIcons.graduationCap, 'fact_check': FLucideIcons.clipboardCheck,
  'checklist': FLucideIcons.listTodo, 'rule': FLucideIcons.ruler, 'warning': FLucideIcons.triangleAlert,
  'shield': FLucideIcons.shield, 'home': FLucideIcons.house, 'factory': FLucideIcons.factory,
  'solar_power': FLucideIcons.sun, 'ev_station': FLucideIcons.plugZap, 'lightbulb': FLucideIcons.lightbulb,
  'speed': FLucideIcons.gauge, 'timer': FLucideIcons.timer, 'description': FLucideIcons.fileText,
  'gavel': FLucideIcons.gavel, 'engineering': FLucideIcons.hardHat, 'handyman': FLucideIcons.hammer,
  'settings_input_component': FLucideIcons.cpu, 'sensors': FLucideIcons.radio,
  'battery_charging_full': FLucideIcons.batteryCharging,
};

/// The icon shown for a bank's `icon` name.
IconData bankIcon(String name) => _icons[name] ?? FLucideIcons.listChecks;

/// Edits a bank's title, description, colour, icon and licence, and its topics
/// and skills.
class BankSettingsScreen extends ConsumerStatefulWidget {
  const BankSettingsScreen({super.key, required this.folderName});

  final String folderName;

  @override
  ConsumerState<BankSettingsScreen> createState() => _BankSettingsScreenState();
}

class _BankSettingsScreenState extends ConsumerState<BankSettingsScreen> {
  BankMeta? _meta;
  final _title = TextEditingController();
  final _description = TextEditingController();
  final _licence = TextEditingController();
  final _hex = TextEditingController();

  @override
  void dispose() {
    for (final c in [_title, _description, _licence, _hex]) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bank = ref.watch(authorControllerProvider).banks.where((b) => b.folder == 'banks/${widget.folderName}').firstOrNull?.bank;
    if (bank == null) return const LoadingPage();
    if (_meta == null) {
      _meta = bank.meta;
      _title.text = bank.meta.title;
      _description.text = bank.meta.description ?? '';
      _licence.text = bank.meta.licence ?? '';
      _hex.text = bank.meta.colour;
    }
    final meta = _meta!;
    final c = context.colours;
    final label = context.theme.typography.body.sm.copyWith(fontWeight: FontWeight.w600, color: c.text);
    String? opt(String v) => v.trim().isEmpty ? null : v.trim();
    void setColour(String hex) => setState(() {
          _meta = meta.copyWith(colour: hex);
          _hex.text = hex;
        });

    return AppPage(
      title: 'Bank settings — ${bank.meta.title}',
      actions: [
        FButton(
          size: .sm,
          mainAxisSize: MainAxisSize.min,
          onPress: () async {
            await ref.read(authorControllerProvider.notifier).apply((e) => e.saveMeta(bank.folder, meta));
            if (context.mounted) showToast(context, 'Saved');
          },
          child: const Text('Save'),
        ),
      ],
      body: ListView(
        padding: pagePadding(context, maxWidth: formWidth),
        children: [
          AreaBox(area: Area.violet, title: 'Bank details', children: [
            Text('Id: ${meta.id} (never changes)', style: TextStyle(color: c.mutedText)),
            const SizedBox(height: 12),
            FTextField(
              label: const Text('Title'),
              control: .managed(controller: _title, onChange: (v) => setState(() => _meta = _meta!.copyWith(title: v.text))),
            ),
            const SizedBox(height: 12),
            FTextField(
              label: const Text('Description'),
              control: .managed(
                controller: _description,
                onChange: (v) => setState(() => _meta = _meta!.copyWith(description: () => opt(v.text))),
              ),
            ),
            const SizedBox(height: 12),
            FTextField(
              label: const Text('Licence (e.g. CC-BY-4.0)'),
              control: .managed(
                controller: _licence,
                onChange: (v) => setState(() => _meta = _meta!.copyWith(licence: () => opt(v.text))),
              ),
            ),
            const SizedBox(height: 16),
            Text('Colour', style: label),
            const SizedBox(height: 8),
            Wrap(spacing: 8, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
              for (final hex in _swatches)
                FTappable(
                  semanticsLabel: 'Colour $hex',
                  selected: meta.colour.toUpperCase() == hex,
                  onPress: () => setColour(hex),
                  child: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(color: bankColour(hex), shape: BoxShape.circle),
                    child: meta.colour.toUpperCase() == hex ? const Icon(FLucideIcons.check, color: Color(0xFFFFFFFF)) : null,
                  ),
                ),
              SizedBox(
                width: 140,
                child: FTextField(
                  hint: 'Hex',
                  control: .managed(controller: _hex),
                  onSubmit: (v) {
                    if (RegExp(r'^#[0-9A-Fa-f]{6}$').hasMatch(v.trim())) setColour(v.trim().toUpperCase());
                  },
                ),
              ),
          ]),
          const SizedBox(height: 16),
          Text('Icon', style: label),
          const SizedBox(height: 8),
          Wrap(spacing: 4, runSpacing: 4, children: [
            for (final e in _icons.entries)
              FButton.icon(
                variant: meta.icon == e.key ? .primary : .ghost,
                semanticsLabel: e.key,
                selected: meta.icon == e.key,
                onPress: () => setState(() => _meta = meta.copyWith(icon: e.key)),
                child: Icon(e.value),
              ),
          ]),
          ]),
          SharesSettings(bank: bank),
          TagsSettings(bank: bank),
          BookSettings(bank: bank),
          GuideSettings(bank: bank),
        ],
      ),
    );
  }
}
