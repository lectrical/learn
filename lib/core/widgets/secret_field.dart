import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';

/// The box for typing an access token. What's typed is hidden, can't be
/// copied out, and the keyboard never suggests, corrects, autofills or
/// learns it. The token itself is never shown again once saved.
class SecretField extends StatelessWidget {
  const SecretField({super.key, required this.controller, required this.label, this.description});

  final TextEditingController controller;
  final String label;
  final String? description;

  @override
  Widget build(BuildContext context) => FTextField(
        control: .managed(controller: controller),
        label: Text(label),
        description: description == null ? null : Text(description!),
        obscureText: true,
        autocorrect: false,
        enableSuggestions: false,
        enableIMEPersonalizedLearning: false,
        smartDashesType: SmartDashesType.disabled,
        smartQuotesType: SmartQuotesType.disabled,
        keyboardType: TextInputType.visiblePassword,
        autofillHints: const [],
        textCapitalization: TextCapitalization.none,
      );
}
