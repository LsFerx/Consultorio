import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../utils/format.dart';

InputDecoration inputDeco([String? hint]) {
  const radius = BorderRadius.all(Radius.circular(6));
  return InputDecoration(
    hintText: hint,
    isDense: true,
    filled: true,
    fillColor: Colors.white,
    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
    border: const OutlineInputBorder(
      borderRadius: radius,
      borderSide: BorderSide(color: AppColors.line),
    ),
    enabledBorder: const OutlineInputBorder(
      borderRadius: radius,
      borderSide: BorderSide(color: AppColors.line),
    ),
    focusedBorder: const OutlineInputBorder(
      borderRadius: radius,
      borderSide: BorderSide(color: AppColors.teal, width: 1.6),
    ),
  );
}

/// Encabezado de página: título, subtítulo opcional y acción a la derecha.
class PageHeader extends StatelessWidget {
  const PageHeader({super.key, required this.title, this.subtitle, this.trailing});
  final String title;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                        color: AppColors.text)),
                if (subtitle != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(subtitle!,
                        style: const TextStyle(color: AppColors.muted, fontSize: 14)),
                  ),
              ],
            ),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

/// Franja de color con el título de una sección (estilo del formato de la clienta).
class SectionBar extends StatelessWidget {
  const SectionBar(this.title, {super.key});
  final String title;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: AppColors.teal,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        title.toUpperCase(),
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w700,
          fontSize: 12.5,
          letterSpacing: 0.6,
        ),
      ),
    );
  }
}

/// Tarjeta blanca con franja de título.
class SectionCard extends StatelessWidget {
  const SectionCard({super.key, required this.title, required this.child, this.hint});
  final String title;
  final String? hint;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionBar(title),
          if (hint != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(2, 8, 2, 0),
              child: Text(hint!,
                  style: const TextStyle(
                      fontStyle: FontStyle.italic,
                      color: AppColors.muted,
                      fontSize: 12.5)),
            ),
          const SizedBox(height: 10),
          child,
        ],
      ),
    );
  }
}

/// Panel blanco con título en negrita (para formularios e historiales).
class Panel extends StatelessWidget {
  const Panel({super.key, required this.title, required this.child, this.trailing});
  final String title;
  final Widget child;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(title,
                    style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppColors.text)),
              ),
              if (trailing != null) trailing!,
            ],
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }
}

class LabeledField extends StatelessWidget {
  const LabeledField({super.key, required this.label, required this.child});
  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 13.5,
                  color: AppColors.text)),
          const SizedBox(height: 6),
          child,
        ],
      ),
    );
  }
}

/// Dos columnas en pantallas anchas; una sobre otra en pantallas angostas.
class TwoCols extends StatelessWidget {
  const TwoCols({
    super.key,
    required this.left,
    required this.right,
    this.leftFlex = 1,
    this.rightFlex = 1,
    this.gap = 16,
    this.breakpoint = 860,
  });
  final Widget left;
  final Widget right;
  final int leftFlex;
  final int rightFlex;
  final double gap;
  final double breakpoint;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      if (c.maxWidth >= breakpoint) {
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(flex: leftFlex, child: left),
            SizedBox(width: gap),
            Expanded(flex: rightFlex, child: right),
          ],
        );
      }
      return Column(children: [left, SizedBox(height: gap), right]);
    });
  }
}

class DateField extends StatelessWidget {
  const DateField({super.key, required this.value, required this.onChanged, this.clearable = false});
  final DateTime? value;
  final ValueChanged<DateTime?> onChanged;
  final bool clearable;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(6),
      onTap: () async {
        final candidate = value ?? DateTime.now();
        final initialDate = candidate.isBefore(minSupportedDate)
            ? minSupportedDate
            : candidate.isAfter(maxSupportedDate)
                ? maxSupportedDate
                : candidate;
        final picked = await showDatePicker(
          context: context,
          initialDate: initialDate,
          firstDate: minSupportedDate,
          lastDate: maxSupportedDate,
        );
        if (picked != null) onChanged(dateOnly(picked));
      },
      child: InputDecorator(
        decoration: inputDeco().copyWith(
          suffixIcon: (clearable && value != null)
              ? IconButton(
                  icon: const Icon(Icons.close, size: 18),
                  onPressed: () => onChanged(null),
                )
              : const Icon(Icons.calendar_today_outlined, size: 18),
        ),
        child: Text(
          value == null ? 'dd/mm/aaaa' : fmtDate(value!),
          style: TextStyle(color: value == null ? AppColors.muted : AppColors.text),
        ),
      ),
    );
  }
}

class TimeField extends StatelessWidget {
  const TimeField({super.key, required this.value, required this.onChanged});
  final TimeOfDay value;
  final ValueChanged<TimeOfDay> onChanged;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(6),
      onTap: () async {
        final picked = await showTimePicker(context: context, initialTime: value);
        if (picked != null) onChanged(picked);
      },
      child: InputDecorator(
        decoration: inputDeco().copyWith(
          suffixIcon: const Icon(Icons.access_time, size: 18),
        ),
        child: Text(fmtTime(value)),
      ),
    );
  }
}

class StatusChip extends StatelessWidget {
  const StatusChip(this.text, {super.key, this.color});
  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = color ?? AppColors.muted;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.bar,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: c, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(text,
              style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

/// Tabla sencilla con encabezado, filas, estado vacío y desplazamiento horizontal.
class SimpleTable extends StatelessWidget {
  const SimpleTable({
    super.key,
    required this.headers,
    required this.rows,
    required this.flex,
    this.emptyText = 'Sin registros',
    this.minWidth = 560,
    this.onRowTap,
  });
  final List<String> headers;
  final List<List<Widget>> rows;
  final List<int> flex;
  final String emptyText;
  final double minWidth;
  final void Function(int index)? onRowTap;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      final w = math.max(c.maxWidth, minWidth);
      final table = Container(
        decoration: BoxDecoration(
          border: Border.all(color: AppColors.line),
          borderRadius: BorderRadius.circular(8),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          children: [
            Container(
              color: AppColors.bar,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Row(
                children: [
                  for (var i = 0; i < headers.length; i++)
                    Expanded(
                      flex: flex[i],
                      child: Text(headers[i],
                          style: const TextStyle(
                              fontWeight: FontWeight.w700, fontSize: 13)),
                    ),
                ],
              ),
            ),
            if (rows.isEmpty)
              Container(
                width: double.infinity,
                color: Colors.white,
                padding: const EdgeInsets.all(18),
                child: Text(emptyText,
                    style: const TextStyle(color: AppColors.muted)),
              ),
            for (var r = 0; r < rows.length; r++)
              InkWell(
                onTap: onRowTap == null ? null : () => onRowTap!(r),
                child: Container(
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    border: Border(top: BorderSide(color: AppColors.line)),
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  child: Row(
                    children: [
                      for (var i = 0; i < rows[r].length; i++)
                        Expanded(flex: flex[i], child: rows[r][i]),
                    ],
                  ),
                ),
              ),
          ],
        ),
      );
      return SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: SizedBox(width: w, child: table),
      );
    });
  }
}

/// Botones Cancelar / Guardar alineados a la derecha.
class FormButtons extends StatelessWidget {
  const FormButtons({
    super.key,
    required this.onCancel,
    required this.onSave,
    this.saveLabel = 'Guardar',
  });
  final VoidCallback onCancel;
  final VoidCallback onSave;
  final String saveLabel;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        OutlinedButton(
            style: outlinedStyle, onPressed: onCancel, child: const Text('Cancelar')),
        const SizedBox(width: 10),
        FilledButton(style: filledStyle, onPressed: onSave, child: Text(saveLabel)),
      ],
    );
  }
}

void showSnack(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}