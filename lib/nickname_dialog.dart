import 'package:flutter/material.dart';

import 'l10n/app_localizations.dart';

Future<void> showNicknameDialog(
    BuildContext context, Function(String) onSaved) async {
  TextEditingController controller = TextEditingController();
  final formKey = GlobalKey<FormState>();

  return showDialog(
    context: context,
    barrierDismissible: false,
    builder: (context) {
      final l10n = AppLocalizations.of(context)!;
      return AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          l10n.nicknameDialogTitle,
          textAlign: TextAlign.center,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        content: Form(
          key: formKey,
          child: TextFormField(
            controller: controller,
            maxLength: 15,
            decoration: InputDecoration(
              hintText: l10n.nicknameExample,
              border:
                  OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              prefixIcon: const Icon(Icons.person),
            ),
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return l10n.nicknameRequired;
              }
              if (value.trim().length < 3) {
                return l10n.nicknameMinLength(3);
              }
              return null;
            },
          ),
        ),
        actions: [
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              minimumSize: const Size.fromHeight(45),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8)),
            ),
            onPressed: () {
              if (formKey.currentState!.validate()) {
                String nickname = controller.text.trim();
                Navigator.of(context).pop();
                onSaved(nickname);
              }
            },
            child: Text(l10n.beginButton, style: const TextStyle(fontSize: 16)),
          ),
        ],
      );
    },
  );
}
