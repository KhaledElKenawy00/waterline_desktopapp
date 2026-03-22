import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../db/database_helper.dart';
import '../../widgets/app_table.dart';

// ASSETS SCREEN
class AssetsScreen extends StatefulWidget {
  const AssetsScreen({super.key});

  @override
  State<AssetsScreen> createState() => _AssetsScreenState();
}

class _AssetsScreenState extends State<AssetsScreen> {
  List<Map<String, dynamic>> _assets = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final a = await DB.getAllAssets();
    setState(() => _assets = a);
  }

  Future<void> _add() async {
    final data = await AppDialog.form(
      context,
      title: '🏭 إضافة أصل',
      fields: [
        (key: 'desc', label: 'البيان', type: TextInputType.text),
        (key: 'unit', label: 'الوحدة', type: TextInputType.text),
        (key: 'size', label: 'المقاس', type: TextInputType.text),
        (key: 'main', label: 'الكمية الرئيسية', type: TextInputType.number),
        (key: 'purch', label: 'مشتريات', type: TextInputType.number),
        (key: 'pdate', label: 'تاريخ المشتريات', type: TextInputType.datetime),
        (key: 'wmain', label: 'مخزن رئيسي', type: TextInputType.number),
        (key: 'wsite', label: 'مخزن موقع', type: TextInputType.number),
        (key: 'hdate', label: 'تاريخ الحصر', type: TextInputType.datetime),
      ],
    );

    if (data == null) return;

    // ✅ تحويل القيم
    final main = double.tryParse(data['main'] ?? '') ?? 0;
    final purch = double.tryParse(data['purch'] ?? '') ?? 0;
    final whMain = double.tryParse(data['wmain'] ?? '') ?? 0;
    final whSite = double.tryParse(data['wsite'] ?? '') ?? 0;

    // ✅ الحسابات
    final total = main + purch;
    final missing = (total - (whMain + whSite)).clamp(0, double.infinity);

    await DB.insert('assets', {
      'description': data['desc'],
      'unit': data['unit'],
      'size_desc': data['size'],
      'qty_main': main,
      'qty_purch': purch,
      'purch_date': data['pdate'],
      'wh_main': whMain,
      'wh_site': whSite,
      'missing': missing, // ✅ محسوب تلقائي
      'hasr_date': data['hdate'],
    });

    _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('🏭 أصول الشركة والمخازن')),
      body: ListView(
        padding: EdgeInsets.all(16.w),
        children: [
          AppTable(
            title: 'حصر أصول الشركة والمخازن',
            color: const Color(0xFF1D5C3A),
            lightColor: const Color(0xFFE8F4ED),

            columns: const [
              'م',
              'البيان',
              'الوحدة',
              'المقاس',
              'الرئيسية',
              'مشتريات',
              'الإجمالي',
              'مخزن رئيسي',
              'مخزن موقع',
              'مفقود',
              'تاريخ الحصر',
            ],

            fieldKeys: const [
              'description',
              'unit',
              'size_desc',
              'qty_main',
              'qty_purch',
              '_total',
              'wh_main',
              'wh_site',
              'missing',
              'hasr_date',
            ],

            rows: _assets.map((a) {
              final main = (a['qty_main'] as num? ?? 0).toDouble();
              final purch = (a['qty_purch'] as num? ?? 0).toDouble();
              final whMain = (a['wh_main'] as num? ?? 0).toDouble();
              final whSite = (a['wh_site'] as num? ?? 0).toDouble();

              final total = main + purch;

              // ✅ حساب المفقود تلقائي
              final missing = (total - (whMain + whSite)).clamp(
                0,
                double.infinity,
              );

              return {
                ...a,
                '_total': total.toStringAsFixed(2),
                'missing': missing.toStringAsFixed(2),
              };
            }).toList(),

            onAdd: _add,
            onDelete: (id) async {
              await DB.deleteRow('assets', id);
              _load();
            },
          ),
        ],
      ),
    );
  }
}
