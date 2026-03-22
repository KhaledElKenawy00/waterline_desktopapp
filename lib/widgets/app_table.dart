import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:intl/intl.dart';

/// Generic desktop-optimized data table with add/delete/edit
class AppTable extends StatelessWidget {
  final String title;
  final Color color;
  final Color lightColor;
  final List<String> columns;
  final List<Map<String, dynamic>> rows;
  final List<String> fieldKeys;
  final VoidCallback onAdd;
  final Function(int id) onDelete;
  final Function(Map<String, dynamic> row)? onEdit;
  final String? footerLabel;
  final String? footerValue;
  final Widget? extraActions;

  const AppTable({
    super.key,
    required this.title,
    required this.color,
    required this.lightColor,
    required this.columns,
    required this.rows,
    required this.fieldKeys,
    required this.onAdd,
    required this.onDelete,
    this.onEdit,
    this.footerLabel,
    this.footerValue,
    this.extraActions,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header
          Container(
            padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 10.h),
            decoration: BoxDecoration(
              color: lightColor,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(10),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(
                      fontFamily: 'Cairo',
                      fontWeight: FontWeight.w700,
                      fontSize: 14.sp,
                      color: color,
                    ),
                  ),
                ),
                if (extraActions != null) ...[
                  extraActions!,
                  SizedBox(width: 8.w),
                ],
                ElevatedButton.icon(
                  onPressed: onAdd,
                  icon: const Icon(Icons.add, size: 16),
                  label: const Text('إضافة'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: color,
                    foregroundColor: Colors.white,
                    padding: EdgeInsets.symmetric(
                      horizontal: 14.w,
                      vertical: 6.h,
                    ),
                    textStyle: TextStyle(fontFamily: 'Cairo', fontSize: 12.sp),
                    minimumSize: Size(80.w, 32.h),
                  ),
                ),
              ],
            ),
          ),

          // Table
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: DataTable(
              headingRowColor: WidgetStateProperty.all(lightColor),
              dataRowMinHeight: 36.h,
              dataRowMaxHeight: 44.h,
              columnSpacing: 14.w,
              headingTextStyle: TextStyle(
                fontFamily: 'Cairo',
                fontWeight: FontWeight.w700,
                fontSize: 11.sp,
                color: color,
              ),
              dataTextStyle: TextStyle(fontFamily: 'Cairo', fontSize: 12.sp),
              columns: [
                ...columns.map((c) => DataColumn(label: Text(c))),
                const DataColumn(label: Text('إجراء')),
              ],
              rows: rows.asMap().entries.map((entry) {
                final idx = entry.key;
                final row = entry.value;
                return DataRow(
                  cells: [
                    DataCell(
                      Text(
                        '${idx + 1}',
                        style: TextStyle(
                          fontFamily: 'Cairo',
                          color: color,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    ...fieldKeys.map(
                      (k) => DataCell(
                        Text(
                          row[k]?.toString() ?? '',
                          style: TextStyle(
                            fontFamily: 'Cairo',
                            fontSize: 12.sp,
                          ),
                        ),
                      ),
                    ),
                    DataCell(
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (onEdit != null)
                            IconButton(
                              icon: Icon(
                                Icons.edit_outlined,
                                size: 16.sp,
                                color: Colors.blue,
                              ),
                              onPressed: () => onEdit!(row),
                              padding: EdgeInsets.zero,
                              constraints: BoxConstraints(
                                minWidth: 28.w,
                                minHeight: 28.h,
                              ),
                              tooltip: 'تعديل',
                            ),
                          IconButton(
                            icon: Icon(
                              Icons.delete_outline,
                              size: 16.sp,
                              color: Colors.red,
                            ),
                            onPressed: () => onDelete(row['id'] as int),
                            padding: EdgeInsets.zero,
                            constraints: BoxConstraints(
                              minWidth: 28.w,
                              minHeight: 28.h,
                            ),
                            tooltip: 'حذف',
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              }).toList(),
            ),
          ),

          // Footer
          if (footerLabel != null)
            Container(
              padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
              decoration: BoxDecoration(
                color: lightColor,
                borderRadius: const BorderRadius.vertical(
                  bottom: Radius.circular(10),
                ),
                border: Border(top: BorderSide(color: color, width: 1.5)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    footerLabel!,
                    style: TextStyle(
                      fontFamily: 'Cairo',
                      fontWeight: FontWeight.w700,
                      color: color,
                      fontSize: 13.sp,
                    ),
                  ),
                  Text(
                    footerValue ?? '0',
                    style: TextStyle(
                      fontFamily: 'Cairo',
                      fontWeight: FontWeight.w800,
                      color: color,
                      fontSize: 15.sp,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════
// AppDialog — form with DatePicker + confirm
// ══════════════════════════════════════════════════════════════
enum FieldType { text, number, date, dropdown }

class FormField2 {
  final String key, label;
  final FieldType type;
  final List<String>? options; // for dropdown
  const FormField2({
    required this.key,
    required this.label,
    this.type = FieldType.text,
    this.options,
  });
}

class AppDialog {
  static Future<bool?> confirm(BuildContext ctx, String title, String msg) {
    return showDialog<bool>(
      context: ctx,
      builder: (c) => AlertDialog(
        title: Text(title),
        content: Text(msg),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('إلغاء'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(c, true),
            child: const Text('تأكيد', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  // ── old API kept for backward compat ──────────────────────
  static Future<Map<String, String>?> form(
    BuildContext ctx, {
    required String title,
    required List<({String key, String label, TextInputType type})> fields,
    Map<String, String>? initial,
  }) {
    // Convert to new FormField2 list
    final fields2 = fields
        .map(
          (f) => FormField2(
            key: f.key,
            label: f.label,
            type: f.type == TextInputType.datetime
                ? FieldType.date
                : f.type == TextInputType.number
                ? FieldType.number
                : FieldType.text,
          ),
        )
        .toList();
    return form2(ctx, title: title, fields: fields2, initial: initial);
  }

  // ── new API with DatePicker ───────────────────────────────
  static Future<Map<String, String>?> form2(
    BuildContext ctx, {
    required String title,
    required List<FormField2> fields,
    Map<String, String>? initial,
  }) {
    return showDialog<Map<String, String>>(
      context: ctx,
      builder: (c) =>
          _FormDialog(title: title, fields: fields, initial: initial),
    );
  }
}

class _FormDialog extends StatefulWidget {
  final String title;
  final List<FormField2> fields;
  final Map<String, String>? initial;
  const _FormDialog({required this.title, required this.fields, this.initial});
  @override
  State<_FormDialog> createState() => _FormDialogState();
}

class _FormDialogState extends State<_FormDialog> {
  late Map<String, TextEditingController> _ctrl;
  final _fmt = DateFormat('yyyy-MM-dd');

  @override
  void initState() {
    super.initState();
    _ctrl = {
      for (final f in widget.fields)
        f.key: TextEditingController(text: widget.initial?[f.key] ?? ''),
    };
  }

  @override
  void dispose() {
    for (final c in _ctrl.values) c.dispose();
    super.dispose();
  }

  Future<void> _pickDate(String key) async {
    DateTime initial = DateTime.now();
    try {
      final existing = _ctrl[key]!.text;
      if (existing.isNotEmpty) initial = DateTime.parse(existing);
    } catch (_) {}

    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      locale: const Locale('ar'),
      helpText: 'اختر التاريخ',
      cancelText: 'إلغاء',
      confirmText: 'تأكيد',
      fieldLabelText: 'التاريخ',
    );
    if (picked != null) {
      setState(() => _ctrl[key]!.text = _fmt.format(picked));
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        widget.title,
        style: const TextStyle(
          fontWeight: FontWeight.w700,
          fontFamily: 'Cairo',
        ),
        textAlign: TextAlign.right,
      ),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: widget.fields.map((f) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: _buildField(f),
              );
            }).toList(),
          ),
        ),
      ),
      actionsAlignment: MainAxisAlignment.spaceBetween,
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('إلغاء'),
        ),
        ElevatedButton(
          onPressed: () {
            Navigator.pop(context, {
              for (final f in widget.fields) f.key: _ctrl[f.key]!.text.trim(),
            });
          },
          child: const Text('حفظ'),
        ),
      ],
    );
  }

  Widget _buildField(FormField2 f) {
    /// 📅 Date
    if (f.type == FieldType.date) {
      return TextField(
        controller: _ctrl[f.key],
        readOnly: true,
        onTap: () => _pickDate(f.key),
        textAlign: TextAlign.right,
        decoration: InputDecoration(
          labelText: f.label,
          border: const OutlineInputBorder(),
          suffixIcon: const Icon(Icons.calendar_today, size: 18),
        ),
      );
    }

    /// 🔽 Dropdown
    if (f.type == FieldType.dropdown && f.options != null) {
      return DropdownButtonFormField<String>(
        value: _ctrl[f.key]!.text.isEmpty ? null : _ctrl[f.key]!.text,
        decoration: InputDecoration(
          labelText: f.label,
          border: const OutlineInputBorder(),
        ),
        items: f.options!
            .map((o) => DropdownMenuItem(value: o, child: Text(o)))
            .toList(),
        onChanged: (v) => setState(() => _ctrl[f.key]!.text = v ?? ''),
      );
    }

    /// 🔤 Text / Number
    return TextField(
      controller: _ctrl[f.key],
      keyboardType: f.type == FieldType.number
          ? TextInputType.number
          : TextInputType.text,
      textAlign: TextAlign.right,
      autofocus: widget.fields.first == f,
      decoration: InputDecoration(
        labelText: f.label,
        border: const OutlineInputBorder(),
      ),
    );
  }
}
