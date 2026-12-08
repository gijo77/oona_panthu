import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Optional short code for a team (e.g. "KA"), shown on match and fixture cards.
class TeamShortCodeField extends StatelessWidget {
  const TeamShortCodeField({super.key, required this.controller});

  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      maxLength: 4,
      textCapitalization: TextCapitalization.characters,
      inputFormatters: [
        FilteringTextInputFormatter.allow(RegExp(r'[A-Za-z0-9]')),
        TextInputFormatter.withFunction(
            (o, n) => n.copyWith(text: n.text.toUpperCase())),
      ],
      decoration: const InputDecoration(
        labelText: 'Short code (optional)',
        hintText: 'e.g. KA',
        prefixIcon: Icon(Icons.tag_rounded),
        counterText: '',
      ),
    );
  }
}
