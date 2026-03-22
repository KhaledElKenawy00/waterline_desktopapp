import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../db/database_helper.dart';
import '../../models/trade_config.dart';
import '../../widgets/app_table.dart';

class TradeScreen extends StatefulWidget {
  final int siteId;
  final TradeConfig trade;
  const TradeScreen({super.key, required this.siteId, required this.trade});
  @override
  State<TradeScreen> createState() => _TradeScreenState();
}

class _TradeScreenState extends State<TradeScreen> {
  List<Map<String, dynamic>> _wasil = [], _hasr = [], _tasf = [];
  List<String> _itemNames = [];
  bool _loading = true;

  @override
  void initState() { super.initState(); _load(); }

  String get _code => widget.trade.code;
  Color  get _color => widget.trade.color;
  Color  get _light => widget.trade.lightColor;

  Future<void> _load() async {
    setState(() => _loading = true);
    final wasil = await DB.getRows('wasil_rows',  widget.siteId, tradeCode: _code);
    final hasr  = await DB.getRows('hasr_rows',   widget.siteId, tradeCode: _code);
    var   tasf  = await DB.getRows('tasfiya_rows', widget.siteId, tradeCode: _code);
    final names = await DB.getItemNames(widget.siteId, _code);

    // Auto-create base rows if first time
    if (tasf.isEmpty) {
      for (int i = 0; i < names.length; i++) {
        await DB.insert('tasfiya_rows', {
          'site_id': widget.siteId, 'trade_code': _code,
          'is_base': 1, 'item_index': i,
          'description': names[i],
          'unit': ['م3','م2','م.ط','ك','مقط'][i < 5 ? i : 0],
          'price': 0, 'qty': 0, 'discount_pct': 0, 'sort_order': i,
        });
      }
      tasf = await DB.getRows('tasfiya_rows', widget.siteId, tradeCode: _code);
    }

    setState(() {
      _wasil = wasil; _hasr = hasr; _tasf = tasf;
      _itemNames = names; _loading = false;
    });
  }

  // ── Calculations ───────────────────────────────────────────
  double get _wasilTotal => _wasil.fold(0, (s, r) => s + (r['amount'] as num).toDouble());

  double get _grandTotal => _tasf.fold(0, (s, r) {
    final qty   = (r['qty']   as num).toDouble();
    final price = (r['price'] as num).toDouble();
    return s + qty * price;
  });

  double get _grandAfter => _tasf.fold(0, (s, r) {
    final qty   = (r['qty']   as num).toDouble();
    final price = (r['price'] as num).toDouble();
    final disc  = (r['discount_pct'] as num).toDouble();
    return s + qty * price * (1 - disc / 100);
  });

  double get _mustahaq => _grandAfter - _wasilTotal;

  String _fmt(double v) {
    if (v == v.truncateToDouble()) return v.toInt().toString();
    return v.toStringAsFixed(2);
  }

  // ── Dialogs ────────────────────────────────────────────────
  Future<void> _addWasil({Map<String, dynamic>? existing}) async {
    final data = await AppDialog.form(context,
      title: existing != null ? 'تعديل الواصل' : '➕ إضافة واصل',
      initial: existing != null ? {
        'date': existing['row_date'], 'desc': existing['description'],
        'amt': existing['amount'].toString(),
      } : null,
      fields: [
        (key: 'date',  label: 'التاريخ',        type: TextInputType.datetime),
        (key: 'desc',  label: 'البيان',          type: TextInputType.text),
        (key: 'amt',   label: 'المبلغ (جنيه)',   type: TextInputType.number),
      ],
    );
    if (data == null) return;
    final row = {
      'site_id': widget.siteId, 'trade_code': _code,
      'row_date': data['date'], 'description': data['desc'],
      'amount': double.tryParse(data['amt'] ?? '') ?? 0,
    };
    if (existing != null) {
      await DB.updateRow('wasil_rows', existing['id'] as int, row);
    } else {
      await DB.insert('wasil_rows', row);
    }
    _load();
  }

  Future<void> _addHasr({Map<String, dynamic>? existing}) async {
    final fields = [
      (key: 'desc', label: 'البيان', type: TextInputType.text),
      for (int i = 0; i < _itemNames.length; i++) ...[
        (key: 'qty$i',  label: 'كمية — ${_itemNames[i]}', type: TextInputType.number),
        (key: 'date$i', label: 'تاريخ — ${_itemNames[i]}', type: TextInputType.datetime),
      ],
    ];
    final init = existing != null ? {
      'desc': existing['description'] as String,
      for (int i = 0; i < 5; i++) ...{
        'qty$i':  existing['qty$i'].toString(),
        'date$i': existing['date$i'].toString(),
      },
    } : null;

    final data = await AppDialog.form(context,
        title: existing != null ? 'تعديل حصر' : '➕ إضافة حصر', fields: fields, initial: init);
    if (data == null) return;
    final row = {
      'site_id': widget.siteId, 'trade_code': _code,
      'description': data['desc'],
      for (int i = 0; i < 5; i++) ...{
        'qty$i':  double.tryParse(data['qty$i'] ?? '') ?? 0,
        'date$i': data['date$i'],
      },
    };
    if (existing != null) {
      await DB.updateRow('hasr_rows', existing['id'] as int, row);
    } else {
      await DB.insert('hasr_rows', row);
    }
    _load();
  }

  Future<void> _editTasf(Map<String, dynamic> row) async {
    final isBase = (row['is_base'] as int) == 1;
    final data = await AppDialog.form(context,
      title: 'تعديل ${row['description']}',
      initial: {
        if (!isBase) 'desc': row['description'] as String,
        'unit':  row['unit'] as String,
        'price': row['price'].toString(),
        'qty':   row['qty'].toString(),
        'disc':  row['discount_pct'].toString(),
      },
      fields: [
        if (!isBase) (key: 'desc',  label: 'البيان',       type: TextInputType.text),
        (key: 'unit',  label: 'الوحدة',       type: TextInputType.text),
        (key: 'price', label: 'السعر',         type: TextInputType.number),
        (key: 'qty',   label: 'الكمية',        type: TextInputType.number),
        (key: 'disc',  label: 'الخصم %',       type: TextInputType.number),
      ],
    );
    if (data == null) return;
    await DB.updateRow('tasfiya_rows', row['id'] as int, {
      if (!isBase) 'description': data['desc'],
      'unit':         data['unit'],
      'price':        double.tryParse(data['price'] ?? '') ?? 0,
      'qty':          double.tryParse(data['qty']   ?? '') ?? 0,
      'discount_pct': double.tryParse(data['disc']  ?? '') ?? 0,
    });
    _load();
  }

  Future<void> _addExtra() async {
    final data = await AppDialog.form(context,
      title: '➕ أعمال إضافية',
      fields: [
        (key: 'desc',  label: 'البيان',    type: TextInputType.text),
        (key: 'unit',  label: 'الوحدة',    type: TextInputType.text),
        (key: 'price', label: 'السعر',     type: TextInputType.number),
        (key: 'qty',   label: 'الكمية',    type: TextInputType.number),
        (key: 'disc',  label: 'الخصم %',   type: TextInputType.number),
      ],
    );
    if (data == null) return;
    await DB.insert('tasfiya_rows', {
      'site_id': widget.siteId, 'trade_code': _code,
      'is_base': 0, 'item_index': -1,
      'description':  data['desc'],
      'unit':         data['unit'],
      'price':        double.tryParse(data['price'] ?? '') ?? 0,
      'qty':          double.tryParse(data['qty']   ?? '') ?? 0,
      'discount_pct': double.tryParse(data['disc']  ?? '') ?? 0,
      'sort_order':   _tasf.length,
    });
    _load();
  }

  Future<void> _editItemNames() async {
    final controllers = _itemNames.asMap().map(
        (i, n) => MapEntry(i, TextEditingController(text: n)));
    await showDialog(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: Text('✏️ تعديل أسماء البنود — ${widget.trade.name}',
              style: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.w700)),
          content: SizedBox(
            width: 350.w,
            child: Column(mainAxisSize: MainAxisSize.min,
              children: controllers.entries.map((e) => Padding(
                padding: EdgeInsets.only(bottom: 10.h),
                child: TextField(
                  controller: e.value,
                  decoration: InputDecoration(labelText: 'البند ${e.key + 1}'),
                ),
              )).toList(),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
            ElevatedButton(
              onPressed: () async {
                final names = controllers.values.map((c) => c.text.trim()).toList();
                await DB.saveItemNames(widget.siteId, _code, names);
                if (ctx.mounted) Navigator.pop(ctx);
                _load();
              },
              child: const Text('حفظ'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());

    return ListView(
      padding: EdgeInsets.only(bottom: 40.h),
      children: [
        // Stats bar
        _statsBar(),
        // Wasil table
        AppTable(
          title: '${widget.trade.icon} مصروفات الواصل',
          color: _color, lightColor: _light,
          columns: const ['م', 'التاريخ', 'البيان', 'المبلغ'],
          fieldKeys: const ['row_date', 'description', 'amount'],
          rows: _wasil,
          onAdd: () => _addWasil(),
          onEdit: (r) => _addWasil(existing: r),
          onDelete: (id) async { await DB.deleteRow('wasil_rows', id); _load(); },
          footerLabel: 'إجمالي الواصل',
          footerValue: _fmt(_wasilTotal),
        ),
        SizedBox(height: 8.h),
        // Hasr table
        AppTable(
          title: '${widget.trade.icon} حصر الكميات',
          color: _color, lightColor: _light,
          columns: ['م', 'البيان', ..._itemNames.map((n) => n)],
          fieldKeys: ['description', for (int i = 0; i < _itemNames.length; i++) 'qty$i'],
          rows: _hasr,
          onAdd: () => _addHasr(),
          onEdit: (r) => _addHasr(existing: r),
          onDelete: (id) async { await DB.deleteRow('hasr_rows', id); _load(); },
          extraActions: TextButton.icon(
            onPressed: _editItemNames,
            icon: const Icon(Icons.edit, size: 14, color: Colors.white),
            label: const Text('تعديل الأسماء', style: TextStyle(color: Colors.white)),
            style: TextButton.styleFrom(
              backgroundColor: _color.withOpacity(0.3),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            ),
          ),
        ),
        SizedBox(height: 8.h),
        // Tasfiya table
        AppTable(
          title: '${widget.trade.icon} تصفية الحسابات',
          color: _color, lightColor: _light,
          columns: const ['م', 'البيان', 'الوحدة', 'السعر', 'الكمية', 'الإجمالي', 'خصم%', 'بعد الخصم'],
          fieldKeys: const ['description', 'unit', 'price', 'qty', '_total', 'discount_pct', '_after'],
          rows: _tasf.map((r) {
            final qty   = (r['qty']   as num).toDouble();
            final price = (r['price'] as num).toDouble();
            final disc  = (r['discount_pct'] as num).toDouble();
            final total = qty * price;
            final after = total * (1 - disc / 100);
            return {...r, '_total': _fmt(total), '_after': _fmt(after)};
          }).toList(),
          onAdd: _addExtra,
          onEdit: (r) => _editTasf(_tasf.firstWhere((t) => t['id'] == r['id'])),
          onDelete: (id) async {
            final row = _tasf.firstWhere((r) => r['id'] == id);
            if ((row['is_base'] as int) == 1) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('لا يمكن حذف البنود الأساسية')));
              return;
            }
            await DB.deleteRow('tasfiya_rows', id); _load();
          },
          footerLabel: 'الإجمالي الكلي بعد الخصم',
          footerValue: _fmt(_grandAfter),
        ),
        SizedBox(height: 16.h),
        // Mustahaq box
        _mustahaqBox(),
        SizedBox(height: 20.h),
      ],
    );
  }

  Widget _statsBar() {
    final mustahaq = _mustahaq;
    return Container(
      margin: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 0),
      padding: EdgeInsets.all(14.h),
      decoration: BoxDecoration(
        color: _light, borderRadius: BorderRadius.circular(10.r),
        border: Border.all(color: _color.withOpacity(0.3)),
      ),
      child: Row(children: [
        _stat('إجمالي الواصل',       _fmt(_wasilTotal),  _color),
        _div(),
        _stat('الإجمالي الكلي',      _fmt(_grandTotal),  _color),
        _div(),
        _stat('بعد الخصم',           _fmt(_grandAfter),  _color),
        _div(),
        _stat('المستحق صرفه', _fmt(mustahaq),
            mustahaq >= 0 ? const Color(0xFFA07010) : Colors.red),
      ]),
    );
  }

  Widget _stat(String label, String value, Color color) => Expanded(
    child: Column(children: [
      Text(label, style: TextStyle(fontFamily: 'Cairo', fontSize: 11.sp, color: Colors.grey)),
      SizedBox(height: 4.h),
      Text(value, style: TextStyle(fontFamily: 'Cairo', fontSize: 16.sp,
          fontWeight: FontWeight.w800, color: color)),
    ]),
  );

  Widget _div() => Container(
      width: 1, height: 36.h, color: _color.withOpacity(0.2),
      margin: EdgeInsets.symmetric(horizontal: 8.w));

  Widget _mustahaqBox() {
    final mustahaq = _mustahaq;
    return Container(
      margin: EdgeInsets.symmetric(horizontal: 16.w),
      padding: EdgeInsets.all(20.h),
      decoration: BoxDecoration(
        color: const Color(0xFFFAF3E0),
        border: Border.all(color: const Color(0xFFA07010), width: 1.5),
        borderRadius: BorderRadius.circular(12.r),
      ),
      child: Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
        _mItem('الإجمالي الكلي',    _fmt(_grandTotal),  const Color(0xFFA07010)),
        const Icon(Icons.arrow_back, color: Color(0xFFA07010)),
        _mItem('إجمالي الواصل',    _fmt(_wasilTotal),  Colors.red),
        const Icon(Icons.arrow_back, color: Color(0xFFA07010)),
        _mItem('المستحق صرفه', _fmt(mustahaq),
            mustahaq >= 0 ? const Color(0xFFA07010) : Colors.red),
      ]),
    );
  }

  Widget _mItem(String label, String value, Color color) => Column(children: [
    Text(label, style: TextStyle(fontFamily: 'Cairo', fontSize: 12.sp,
        color: const Color(0xFFA07010))),
    SizedBox(height: 6.h),
    Text(value, style: TextStyle(fontFamily: 'Cairo', fontSize: 22.sp,
        fontWeight: FontWeight.w800, color: color)),
    Text('جنيه', style: TextStyle(fontFamily: 'Cairo', fontSize: 11.sp,
        color: const Color(0xFFA07010))),
  ]);
}
