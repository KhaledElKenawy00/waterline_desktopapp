import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../db/database_helper.dart';
import '../../widgets/app_table.dart';

class EmployeesScreen extends StatefulWidget {
  final int siteId;
  const EmployeesScreen({super.key, required this.siteId});
  @override
  State<EmployeesScreen> createState() => _EmployeesScreenState();
}

class _EmployeesScreenState extends State<EmployeesScreen> {
  List<Map<String, dynamic>> _emps = [];

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    final e = await DB.getEmployees(widget.siteId);
    setState(() => _emps = e);
  }

  Future<void> _addEmp() async {
    final data = await AppDialog.form(context,
      title: '👷 إضافة موظف',
      fields: [
        (key: 'name', label: 'الاسم الكامل *', type: TextInputType.text),
        (key: 'job',  label: 'المهنة',          type: TextInputType.text),
        (key: 'base', label: 'الراتب الأساسي',  type: TextInputType.number),
      ],
    );
    if (data == null || (data['name'] ?? '').isEmpty) return;
    await DB.insert('employees', {
      'site_id': widget.siteId,
      'name': data['name'], 'job': data['job'],
      'base_salary': double.tryParse(data['base'] ?? '') ?? 0,
    });
    _load();
  }

  double _calcNet(Map<String, dynamic> emp, List<List<Map<String, dynamic>>> txs) {
    final base  = (emp['base_salary'] as num).toDouble();
    final bonus  = txs[2].fold(0.0, (s, r) => s + (r['amount'] as num).toDouble());
    final deduct = txs[0].fold(0.0, (s, r) => s + (r['amount'] as num).toDouble())
                 + txs[1].fold(0.0, (s, r) => s + (r['amount'] as num).toDouble());
    return base + bonus - deduct;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0EDE8),
      body: _emps.isEmpty
          ? Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Text('👷', style: TextStyle(fontSize: 60.sp)),
              SizedBox(height: 12.h),
              Text('لا يوجد موظفون', style: TextStyle(fontSize: 16.sp, color: Colors.grey)),
              SizedBox(height: 16.h),
              ElevatedButton.icon(onPressed: _addEmp,
                  icon: const Icon(Icons.person_add), label: const Text('إضافة موظف')),
            ]))
          : GridView.builder(
              padding: EdgeInsets.all(16.w),
              gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: 300.w, mainAxisExtent: 160.h,
                crossAxisSpacing: 12.w, mainAxisSpacing: 12.h,
              ),
              itemCount: _emps.length + 1,
              itemBuilder: (_, i) {
                if (i == _emps.length) {
                  return InkWell(
                    onTap: _addEmp,
                    child: Card(
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12.r),
                          side: BorderSide(color: Colors.grey.withOpacity(0.3), width: 1.5,
                              style: BorderStyle.solid)),
                      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                        Icon(Icons.add, size: 32.sp, color: Colors.grey),
                        SizedBox(height: 8.h),
                        Text('إضافة موظف', style: TextStyle(fontFamily: 'Cairo',
                            color: Colors.grey, fontSize: 13.sp)),
                      ]),
                    ),
                  );
                }
                final emp = _emps[i];
                return InkWell(
                  onTap: () => Navigator.push(context,
                    MaterialPageRoute(builder: (_) => EmpDetailScreen(employee: emp)))
                    .then((_) => _load()),
                  child: Card(
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.r)),
                    child: Padding(
                      padding: EdgeInsets.all(14.w),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Row(children: [
                          CircleAvatar(
                            backgroundColor: const Color(0xFFF3EDFB),
                            radius: 20.r,
                            child: Text(
                              (emp['name'] as String).length >= 2
                                  ? (emp['name'] as String).substring(0, 2)
                                  : (emp['name'] as String),
                              style: TextStyle(color: const Color(0xFF5B2D8E),
                                  fontWeight: FontWeight.w800, fontFamily: 'Cairo',
                                  fontSize: 13.sp),
                            ),
                          ),
                          SizedBox(width: 10.w),
                          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(emp['name'] as String, style: TextStyle(
                                fontFamily: 'Cairo', fontWeight: FontWeight.w700, fontSize: 13.sp),
                                overflow: TextOverflow.ellipsis),
                            Text(emp['job'] as String? ?? '', style: TextStyle(
                                fontFamily: 'Cairo', color: Colors.grey, fontSize: 11.sp)),
                          ])),
                          PopupMenuButton<String>(
                            iconSize: 18.sp,
                            onSelected: (v) async {
                              if (v == 'delete') {
                                final ok = await AppDialog.confirm(context, 'حذف الموظف',
                                    'هل تريد حذف "${emp['name']}"؟');
                                if (ok == true) { await DB.deleteRow('employees', emp['id'] as int); _load(); }
                              }
                            },
                            itemBuilder: (_) => [const PopupMenuItem(value: 'delete', child: Text('🗑 حذف'))],
                          ),
                        ]),
                        const Divider(height: 16),
                        _empStat('الأساسي', '${emp['base_salary']} ج', const Color(0xFF5B2D8E)),
                        SizedBox(height: 4.h),
                        const Text('اضغط للتفاصيل', style: TextStyle(fontSize: 10, color: Colors.grey)),
                      ]),
                    ),
                  ),
                );
              },
            ),
    );
  }

  Widget _empStat(String label, String value, Color color) => Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      Text(label, style: TextStyle(fontFamily: 'Cairo', fontSize: 11.sp, color: Colors.grey)),
      Text(value,  style: TextStyle(fontFamily: 'Cairo', fontSize: 13.sp,
          fontWeight: FontWeight.w700, color: color)),
    ],
  );
}

// ── Employee Detail ─────────────────────────────────────────────
class EmpDetailScreen extends StatefulWidget {
  final Map<String, dynamic> employee;
  const EmpDetailScreen({super.key, required this.employee});
  @override
  State<EmpDetailScreen> createState() => _EmpDetailScreenState();
}

class _EmpDetailScreenState extends State<EmpDetailScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tab;
  List<Map<String, dynamic>> _discs = [], _loans = [], _bonuses = [];

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 3, vsync: this);
    _load();
  }

  Future<void> _load() async {
    final id = widget.employee['id'] as int;
    final d  = await DB.getEmpTransactions(id, 'disc');
    final l  = await DB.getEmpTransactions(id, 'loan');
    final b  = await DB.getEmpTransactions(id, 'bonus');
    setState(() { _discs = d; _loans = l; _bonuses = b; });
  }

  double _sum(List<Map<String, dynamic>> rows) =>
      rows.fold(0, (s, r) => s + (r['amount'] as num).toDouble());

  Future<void> _addTx(String type) async {
    final data = await AppDialog.form(context,
      title: type == 'disc' ? '✂️ إضافة خصم' : type == 'loan' ? '💸 إضافة سلفة' : '➕ إضافة إضافي',
      fields: [
        (key: 'date', label: 'التاريخ',  type: TextInputType.datetime),
        (key: 'desc', label: type == 'disc' ? 'سبب الخصم' : 'البيان', type: TextInputType.text),
        (key: 'amt',  label: 'المبلغ',   type: TextInputType.number),
      ],
    );
    if (data == null) return;
    await DB.insert('emp_transactions', {
      'employee_id': widget.employee['id'],
      'type': type,
      'trans_date': data['date'],
      'description': data['desc'],
      'amount': double.tryParse(data['amt'] ?? '') ?? 0,
    });
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final base    = (widget.employee['base_salary'] as num).toDouble();
    final bonus   = _sum(_bonuses);
    final deduct  = _sum(_discs) + _sum(_loans);
    final net     = base + bonus - deduct;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF5B2D8E),
        title: Text(widget.employee['name'] as String),
        actions: [
          TextButton.icon(
            onPressed: () async {
              final ok = await AppDialog.confirm(context, 'حذف الموظف',
                  'هل تريد حذف "${widget.employee['name']}" نهائياً؟');
              if (ok == true) {
                await DB.deleteRow('employees', widget.employee['id'] as int);
                if (context.mounted) Navigator.pop(context);
              }
            },
            icon: const Icon(Icons.delete, color: Colors.white70),
            label: const Text('حذف الموظف', style: TextStyle(color: Colors.white70)),
          ),
        ],
        bottom: TabBar(
          controller: _tab,
          tabs: const [
            Tab(text: '✂️ الخصومات'),
            Tab(text: '💸 السلف'),
            Tab(text: '➕ الإضافي'),
          ],
        ),
      ),
      body: Column(children: [
        // Summary
        Container(
          color: const Color(0xFF5B2D8E),
          padding: EdgeInsets.all(16.h),
          child: Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
            _s('الراتب الأساسي', base,    Colors.white),
            _s('الإضافي',        bonus,   Colors.greenAccent),
            _s('الخصومات+السلف', deduct,  Colors.redAccent),
            Container(width: 1, height: 40.h, color: Colors.white24),
            _s('المتبقي', net, net >= 0 ? Colors.yellow : Colors.red),
          ]),
        ),
        // Tabs
        Expanded(
          child: TabBarView(controller: _tab, children: [
            _txList(_discs, 'disc'),
            _txList(_loans, 'loan'),
            _txList(_bonuses, 'bonus'),
          ]),
        ),
      ]),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          final type = ['disc', 'loan', 'bonus'][_tab.index];
          _addTx(type);
        },
        backgroundColor: const Color(0xFF5B2D8E),
        icon: const Icon(Icons.add, color: Colors.white),
        label: Text(
          ['إضافة خصم', 'إضافة سلفة', 'إضافة إضافي'][_tab.index],
          style: const TextStyle(color: Colors.white, fontFamily: 'Cairo'),
        ),
      ),
    );
  }

  Widget _s(String label, double val, Color color) => Column(children: [
    Text(label, style: TextStyle(color: Colors.white60, fontSize: 11.sp, fontFamily: 'Cairo')),
    Text('${val.toStringAsFixed(0)} ج',
        style: TextStyle(color: color, fontWeight: FontWeight.w800,
            fontSize: 18.sp, fontFamily: 'Cairo')),
  ]);

  Widget _txList(List<Map<String, dynamic>> rows, String type) {
    final col = type == 'bonus' ? const Color(0xFF1D5C3A) : Colors.red;
    return AppTable(
      title: type == 'disc' ? 'الخصومات' : type == 'loan' ? 'السلف' : 'الإضافي',
      color: col, lightColor: col.withOpacity(0.08),
      columns: const ['م', 'التاريخ', 'البيان', 'المبلغ'],
      fieldKeys: const ['trans_date', 'description', 'amount'],
      rows: rows,
      onAdd: () => _addTx(type),
      onDelete: (id) async { await DB.deleteRow('emp_transactions', id); _load(); },
    );
  }
}
