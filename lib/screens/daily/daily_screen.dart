import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../db/database_helper.dart';
import '../../widgets/app_table.dart';

// DAILY SCREEN
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../db/database_helper.dart';
import '../../widgets/app_table.dart';

class DailyScreen extends StatefulWidget {
  final int siteId;
  const DailyScreen({super.key, required this.siteId});
  @override
  State<DailyScreen> createState() => _DailyScreenState();
}

class _DailyScreenState extends State<DailyScreen> {
  List<Map<String, dynamic>> _rows = [];

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    final r = await DB.getRows('daily_rows', widget.siteId);
    setState(() => _rows = r);
  }

  Future<void> _add({Map<String, dynamic>? existing}) async {
    final data = await AppDialog.form(context,
      title: existing != null ? 'تعديل يومية' : '📋 إضافة يومية',
      initial: existing != null ? {
        'date': existing['row_date'], 'name': existing['name'],
        'job':  existing['job'],      'ajr':  existing['ajr'].toString(),
        'extra':existing['extra'].toString(), 'wasil': existing['wasil'].toString(),
        'daftar': existing['daftar'], 'page': existing['page_num'],
      } : null,
      fields: [
        (key: 'date',   label: 'التاريخ',   type: TextInputType.datetime),
        (key: 'name',   label: 'الإسم',     type: TextInputType.text),
        (key: 'job',    label: 'المهنة',    type: TextInputType.text),
        (key: 'ajr',    label: 'الأجر',     type: TextInputType.number),
        (key: 'extra',  label: 'الإضافي',   type: TextInputType.number),
        (key: 'wasil',  label: 'الواصل',    type: TextInputType.number),
        (key: 'daftar', label: 'دفتر',      type: TextInputType.text),
        (key: 'page',   label: 'صفحة',      type: TextInputType.text),
      ],
    );
    if (data == null) return;
    final row = {
      'site_id':  widget.siteId,
      'row_date': data['date'], 'name': data['name'], 'job': data['job'],
      'ajr':   double.tryParse(data['ajr']   ?? '') ?? 0,
      'extra': double.tryParse(data['extra'] ?? '') ?? 0,
      'wasil': double.tryParse(data['wasil'] ?? '') ?? 0,
      'daftar': data['daftar'], 'page_num': data['page'],
    };
    if (existing != null) {
      await DB.updateRow('daily_rows', existing['id'] as int, row);
    } else {
      await DB.insert('daily_rows', row);
    }
    _load();
  }

  @override
  Widget build(BuildContext context) {
    double ta=0, te=0, tw=0;
    for (final r in _rows) {
      ta += (r['ajr']   as num).toDouble();
      te += (r['extra'] as num).toDouble();
      tw += (r['wasil'] as num).toDouble();
    }
    final ts = ta + te, tb = ts - tw;

    return ListView(padding: EdgeInsets.all(16.w), children: [
      // Stats
      Card(child: Padding(padding: EdgeInsets.all(14.h),
        child: Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
          _s('الأجر',    ta, const Color(0xFF1D5C3A)),
          _s('الإضافي',  te, const Color(0xFFA07010)),
          _s('المجموع',  ts, Colors.black87),
          _s('الواصل',   tw, const Color(0xFF1D5C3A)),
          _s('الباقي',   tb, tb >= 0 ? const Color(0xFF5B2D8E) : Colors.red),
        ]),
      )),
      SizedBox(height: 12.h),
      AppTable(
        title: '📋 يوميات الشركة',
        color: const Color(0xFF1D5C3A), lightColor: const Color(0xFFE8F4ED),
        columns: const ['م','التاريخ','الإسم','المهنة','الأجر','الإضافي','المجموع','الواصل','الباقي','دفتر','صفحة'],
        fieldKeys: const ['row_date','name','job','ajr','extra','_sum','wasil','_baqi','daftar','page_num'],
        rows: _rows.map((r) {
          final a=(r['ajr'] as num).toDouble(), e=(r['extra'] as num).toDouble(), w=(r['wasil'] as num).toDouble();
          return {...r, '_sum': '${a+e}', '_baqi': '${a+e-w}'};
        }).toList(),
        onAdd: () => _add(),
        onEdit: (r) => _add(existing: _rows.firstWhere((x) => x['id'] == r['id'])),
        onDelete: (id) async { await DB.deleteRow('daily_rows', id); _load(); },
        footerLabel: 'الإجمالي: أجر ${ta.toStringAsFixed(0)} | مجموع ${ts.toStringAsFixed(0)} | باقي ${tb.toStringAsFixed(0)}',
        footerValue: '',
      ),
    ]);
  }

  Widget _s(String l, double v, Color c) => Column(children: [
    Text(l, style: TextStyle(fontFamily:'Cairo', fontSize:11.sp, color:Colors.grey)),
    Text('${v.toStringAsFixed(0)} ج', style: TextStyle(fontFamily:'Cairo',
        fontSize:15.sp, fontWeight:FontWeight.w700, color:c)),
  ]);
}