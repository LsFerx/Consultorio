import 'package:flutter/material.dart';

import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/app_shell.dart';
import '../widgets/common.dart';

class NewPatientPage extends StatefulWidget {
  const NewPatientPage({super.key});

  @override
  State<NewPatientPage> createState() => _NewPatientPageState();
}

class _NewPatientPageState extends State<NewPatientPage> {
  final _formKey = GlobalKey<FormState>();
  final _nombre = TextEditingController();
  final _contacto = TextEditingController();
  String _estatus = 'Activo';
  bool _termsDelivered = false;
  bool _termsAccepted = false;

  @override
  void dispose() {
    _nombre.dispose();
    _contacto.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    try {
      final p = await appState.addPatient(
        nombre: _nombre.text.trim(),
        contacto: _contacto.text.trim(),
        estatus: _estatus,
        terms: _termsDelivered,
        termsAccepted: _termsAccepted,
      );
      if (!mounted) return;
      showSnack(
        context,
        _termsDelivered &&
                (!p.termsDelivered || (_termsAccepted && !p.termsAccepted))
            ? 'Paciente registrado; no se confirmó el estado de los términos.'
            : 'Paciente registrado',
      );
      final nav = Navigator.of(context);
      nav.pushNamedAndRemoveUntil('/pacientes', (r) => false);
      nav.pushNamed('/expediente', arguments: p.id);
    } catch (error) {
      if (mounted) showSnack(context, 'No se pudo registrar: $error');
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppShell(
      section: NavSection.pacientes,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const PageHeader(title: 'Nuevo paciente'),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: Panel(
              title: 'Datos de alta',
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    LabeledField(
                      label: 'Nombre del consultante',
                      child: TextFormField(
                        controller: _nombre,
                        decoration: inputDeco('Nombre completo'),
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Escribe el nombre'
                            : null,
                      ),
                    ),
                    LabeledField(
                      label: 'Contacto (teléfono o correo)',
                      child: TextFormField(
                        controller: _contacto,
                        decoration: inputDeco('Teléfono o correo electrónico'),
                        validator: (value) {
                          final contact = (value ?? '').trim();
                          if (contact.isEmpty) return null;
                          final isEmail = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                              .hasMatch(contact);
                          final digits = contact.replaceAll(RegExp(r'\D'), '');
                          final isPhone = RegExp(r'^\+?[0-9\s().-]+$')
                                  .hasMatch(contact) &&
                              digits.length >= 7 &&
                              digits.length <= 15;
                          return isEmail || isPhone
                              ? null
                              : 'Escribe un teléfono válido o un correo electrónico';
                        },
                      ),
                    ),
                    LabeledField(
                      label: 'Estatus',
                      child: DropdownButtonFormField<String>(
                        initialValue: _estatus,
                        decoration: inputDeco(),
                        items: const ['Activo', 'En pausa', 'Concluido']
                            .map(
                              (e) => DropdownMenuItem(value: e, child: Text(e)),
                            )
                            .toList(),
                        onChanged: (v) =>
                            setState(() => _estatus = v ?? 'Activo'),
                      ),
                    ),
                    const Divider(height: 28),
                    Row(
                      children: [
                        const Icon(
                          Icons.picture_as_pdf_outlined,
                          color: AppColors.teal,
                        ),
                        const SizedBox(width: 10),
                        const Expanded(
                          child: Text(
                            'Términos y condiciones · PDF',
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                        const Text(
                          'Disponible desde el expediente después de guardar el alta.',
                          style: TextStyle(
                            color: AppColors.muted,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      controlAffinity: ListTileControlAffinity.leading,
                      value: _termsDelivered,
                      onChanged: (v) => setState(() {
                        _termsDelivered = v ?? false;
                        if (!_termsDelivered) _termsAccepted = false;
                      }),
                      title: const Text(
                        'Se entregó el PDF de términos y condiciones',
                      ),
                    ),
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      controlAffinity: ListTileControlAffinity.leading,
                      value: _termsAccepted,
                      onChanged: (v) => setState(() {
                        _termsAccepted = v ?? false;
                        if (_termsAccepted) _termsDelivered = true;
                      }),
                      title: const Text(
                        'El paciente aceptó los términos y condiciones',
                      ),
                    ),
                    const SizedBox(height: 12),
                    FormButtons(
                      onCancel: () => Navigator.of(context).pop(),
                      onSave: _save,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
