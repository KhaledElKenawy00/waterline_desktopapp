import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../db/database_helper.dart';
import '../../widgets/app_table.dart';

// PURCHASES SCREEN
class PurchasesScreen extends StatefulWidget {
  final int siteId;
  const PurchasesScreen({super.key, required this.siteId});

  @override
  State<PurchasesScreen> createState() => _PurchasesScreenState();
}

class _PurchasesScreenState extends State<PurchasesScreen> {
  List<Map<String, dynamic>> _purch = [], _equip = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final p = await DB.getRows('purchases', widget.siteId);
    final e = await DB.getRows('equipment', widget.siteId);
    setState(() {
      _purch = p;
      _equip = e;
    });
  }

  Future<void> _addPurch() async {
    final data = await AppDialog.form(
      context,
      title: '🛒 إضافة مشتريات',
      fields: [
        (key: 'date', label: 'التاريخ', type: TextInputType.datetime),
        (key: 'item', label: 'الصنف', type: TextInputType.text),
        (key: 'unit', label: 'الوحدة', type: TextInputType.text),
        (key: 'qty', label: 'الكمية', type: TextInputType.number),
        (key: 'price', label: 'السعر', type: TextInputType.number),
      ],
    );
    if (data == null) return;

    await DB.insert('purchases', {
      'site_id': widget.siteId,
      'purch_date': data['date'],
      'item_name': data['item'],
      'unit': data['unit'],
      'qty': double.tryParse(data['qty'] ?? '') ?? 0,
      'price': double.tryParse(data['price'] ?? '') ?? 0,
    });

    _load();
  }

  Future<void> _addEquip() async {
    final data = await AppDialog.form(
      context,
      title: '⚙️ إضافة معدة',
      fields: [
        (key: 'name', label: 'اسم المعدة', type: TextInputType.text),
        (key: 'gaz', label: 'جاز', type: TextInputType.number),
        (key: 'oil', label: 'زيت', type: TextInputType.number),
        (key: 'mnt', label: 'صيانة', type: TextInputType.number),
        (key: 'lic', label: 'ترخيص', type: TextInputType.number),
      ],
    );
    if (data == null) return;

    await DB.insert('equipment', {
      'site_id': widget.siteId,
      'equip_name': data['name'],
      'gaz': double.tryParse(data['gaz'] ?? '') ?? 0,
      'oil': double.tryParse(data['oil'] ?? '') ?? 0,
      'maintenance': double.tryParse(data['mnt'] ?? '') ?? 0,
      'license_fee': double.tryParse(data['lic'] ?? '') ?? 0,
    });

    _load();
  }

  @override
  Widget build(BuildContext context) {
    // ✅ إجمالي المشتريات
    final totalPurch = _purch.fold(
      0.0,
      (s, r) =>
          s + (r['qty'] as num).toDouble() * (r['price'] as num).toDouble(),
    );

    // ✅ إجمالي المعدات
    final totalEquip = _equip.fold(
      0.0,
      (s, r) =>
          s +
          (r['gaz'] as num? ?? 0).toDouble() +
          (r['oil'] as num? ?? 0).toDouble() +
          (r['maintenance'] as num? ?? 0).toDouble() +
          (r['license_fee'] as num? ?? 0).toDouble(),
    );

    return ListView(
      padding: EdgeInsets.all(16.w),
      children: [
        // 🛒 جدول المشتريات
        AppTable(
          title: '🛒 مشتريات الموقع',
          color: const Color(0xFF1D5C3A),
          lightColor: const Color(0xFFE8F4ED),
          columns: const [
            'م',
            'التاريخ',
            'الصنف',
            'الوحدة',
            'الكمية',
            'السعر',
            'الإجمالي',
          ],
          fieldKeys: const [
            'purch_date',
            'item_name',
            'unit',
            'qty',
            'price',
            '_total',
          ],
          rows: _purch.map((r) {
            final t =
                (r['qty'] as num).toDouble() * (r['price'] as num).toDouble();
            return {...r, '_total': t.toStringAsFixed(2)};
          }).toList(),
          onAdd: _addPurch,
          onDelete: (id) async {
            await DB.deleteRow('purchases', id);
            _load();
          },
          footerLabel: 'إجمالي المشتريات',
          footerValue: totalPurch.toStringAsFixed(2),
        ),

        SizedBox(height: 16.h),

        // ⚙️ جدول المعدات
        AppTable(
          title: '⚙️ سجل المعدات',
          color: const Color(0xFF2C3E50),
          lightColor: const Color(0xFFEAF0F6),
          columns: const [
            'م',
            'اسم المعدة',
            'جاز',
            'زيت',
            'صيانة',
            'ترخيص',
            'الإجمالي',
          ],
          fieldKeys: const [
            'equip_name',
            'gaz',
            'oil',
            'maintenance',
            'license_fee',
            '_total',
          ],
          rows: _equip.map((r) {
            final total =
                (r['gaz'] as num? ?? 0).toDouble() +
                (r['oil'] as num? ?? 0).toDouble() +
                (r['maintenance'] as num? ?? 0).toDouble() +
                (r['license_fee'] as num? ?? 0).toDouble();

            return {...r, '_total': total.toStringAsFixed(2)};
          }).toList(),
          onAdd: _addEquip,
          onDelete: (id) async {
            await DB.deleteRow('equipment', id);
            _load();
          },
          footerLabel: 'إجمالي المعدات',
          footerValue: totalEquip.toStringAsFixed(2),
        ),
      ],
    );
  }
}
