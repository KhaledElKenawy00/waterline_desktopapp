import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../../db/database_helper.dart';
import '../../models/trade_config.dart';
import 'package:flutter/material.dart' as m;

// ══════════════════════════════════════════════════════════════
// PRINT PREVIEW WRAPPER
// ══════════════════════════════════════════════════════════════
class PrintPreviewScreen extends StatefulWidget {
  final String title;
  final Widget content;
  const PrintPreviewScreen({
    super.key,
    required this.title,
    required this.content,
  });

  @override
  State<PrintPreviewScreen> createState() => _PrintPreviewScreenState();
}

class _PrintPreviewScreenState extends State<PrintPreviewScreen> {
  final _repaintKey = GlobalKey();
  bool _printing = false;

  Future<void> _doPrint() async {
    setState(() => _printing = true);
    try {
      await Future.delayed(const Duration(milliseconds: 300));
      final boundary =
          _repaintKey.currentContext!.findRenderObject()
              as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 3.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      final pngBytes = byteData!.buffer.asUint8List();

      final pdf = pw.Document();
      final pdfImage = pw.MemoryImage(pngBytes);
      pdf.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(8),
          build: (_) =>
              pw.Center(child: pw.Image(pdfImage, fit: pw.BoxFit.contain)),
        ),
      );

      await Printing.layoutPdf(
        name: widget.title,
        onLayout: (_) async => pdf.save(),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('خطأ في الطباعة: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _printing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title),
        actions: [
          _printing
              ? const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16),
                  child: Center(
                    child: SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    ),
                  ),
                )
              : TextButton.icon(
                  onPressed: _doPrint,
                  icon: const Icon(Icons.print, color: Colors.white),
                  label: const Text(
                    'طباعة',
                    style: TextStyle(color: Colors.white),
                  ),
                ),
          SizedBox(width: 8.w),
        ],
      ),
      backgroundColor: Colors.grey[300],
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(2),
          child: RepaintBoundary(
            key: _repaintKey,
            child: Container(
              width: 794,
              padding: const EdgeInsets.all(2),
              color: Colors.white,
              child: widget.content,
            ),
          ),
        ),
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════
// SHARED HEADER — لوجو + اسم الشركة + بيانات المستند
// ══════════════════════════════════════════════════════════════
Widget _buildDocHeader({
  required String docTitle,
  required String siteName,
  String? contractorName,
  String? extractDate,
  String? extractNum,
  String? tradeLabel,
}) {
  return Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      // صف الهيدر
      Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // يسار — بيانات المشروع
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _metaLine('المشروع', siteName),
                if (contractorName != null && contractorName.isNotEmpty)
                  _metaLine('المقاول', contractorName),
                if (extractNum != null && extractNum.isNotEmpty)
                  _metaLine('رقم المستخلص', extractNum),
                _metaLine(
                  'التاريخ',
                  DateFormat('yyyy-MM-dd').format(DateTime.now()),
                ),
                if (extractDate != null && extractDate.isNotEmpty)
                  _metaLine('المدة المنتهية في', extractDate),
              ],
            ),
          ),
          // وسط — لوجو + اسم الشركة
          Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Image.asset(
                'assets/waterline_logo.jpg',
                height: 200,
                errorBuilder: (_, __, ___) => Container(
                  height: 72,
                  width: 72,
                  decoration: BoxDecoration(
                    border: Border.all(
                      color: const Color(0xFF1D5C3A),
                      width: 2,
                    ),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Center(
                    child: Text('🏗️', style: TextStyle(fontSize: 36)),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'شركة خط الماء للمقاولات العامة والتوريدات',
                style: TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF1D5C3A),
                ),
                textAlign: TextAlign.center,
              ),
              const Text(
                'إنشاء متكامل — محطات وشبكات مياه شرب وصرف صحي',
                style: TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 11,
                  color: Colors.black,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
          // يمين — فراغ متوازن
          const Expanded(child: SizedBox()),
        ],
      ),
      const SizedBox(height: 14),
      // عنوان المستند
      Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: const BoxDecoration(
          color: Color(0xFFE8F4ED),
          border: Border(
            top: BorderSide(color: Color(0xFF1D5C3A), width: 2.5),
            bottom: BorderSide(color: Color(0xFF1D5C3A), width: 2.5),
          ),
        ),
        child: Text(
          tradeLabel != null ? '$docTitle — $tradeLabel' : docTitle,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontFamily: 'Cairo',
            fontSize: 17,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      const SizedBox(height: 18),
    ],
  );
}

Widget _metaLine(String label, String value) => Padding(
  padding: const EdgeInsets.only(bottom: 15),
  child: RichText(
    text: TextSpan(
      style: const TextStyle(
        fontFamily: 'Cairo',
        fontSize: 18,
        color: Colors.black87,
      ),
      children: [
        TextSpan(
          text: '$label: ',
          style: const TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.w500,
          ),
        ),
        TextSpan(
          text: value,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ],
    ),
  ),
);

// ══════════════════════════════════════════════════════════════
// SHARED TABLE BUILDER — خلايا واضحة + خط أكبر
// ══════════════════════════════════════════════════════════════
Widget _buildTable({
  required List<String> headers,
  required List<List<dynamic>> rows,
  List<String>? footer,
  required Color color,
}) {
  final headerStyle = TextStyle(
    fontFamily: 'Cairo',
    fontSize: 12, // ← أكبر
    fontWeight: FontWeight.w700,
    color: color,
  );
  const cellStyle = TextStyle(
    fontFamily: 'Cairo',
    fontSize: 12, // ← أكبر
  );
  final border = TableBorder.all(color: Colors.black, width: 0.8);

  return Table(
    border: border,
    defaultVerticalAlignment: TableCellVerticalAlignment.middle,
    children: [
      // Header row
      TableRow(
        decoration: BoxDecoration(
          color: color.withOpacity(0.15),
          border: Border.all(color: Colors.black, width: 0.8),
        ),
        children: headers
            .map(
              (h) => Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 9,
                ), // ← padding أكبر
                child: Text(h, style: headerStyle, textAlign: TextAlign.center),
              ),
            )
            .toList(),
      ),
      // Data rows — ألوان متبادلة
      ...rows.asMap().entries.map(
        (entry) => TableRow(
          decoration: BoxDecoration(
            color: entry.key.isEven ? Colors.white : color.withOpacity(0.04),
          ),
          children: entry.value
              .map(
                (cell) => Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 8,
                  ),
                  child: Text(
                    cell?.toString() ?? '',
                    style: cellStyle,
                    textAlign: TextAlign.center,
                  ),
                ),
              )
              .toList(),
        ),
      ),
      // Footer row
      if (footer != null)
        TableRow(
          decoration: BoxDecoration(
            color: color.withOpacity(0.18),
            border: Border.all(color: Colors.black, width: 0.8),
          ),
          children: footer
              .map(
                (cell) => Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 9,
                  ),
                  child: Text(
                    cell,
                    style: headerStyle,
                    textAlign: TextAlign.center,
                  ),
                ),
              )
              .toList(),
        ),
    ],
  );
}

// ══════════════════════════════════════════════════════════════
// COMPANY EXTRACT — مستخلص الشركة
// ══════════════════════════════════════════════════════════════
class CompanyExtractScreen extends StatefulWidget {
  final int siteId;
  final String siteName;
  const CompanyExtractScreen({
    super.key,
    required this.siteId,
    required this.siteName,
  });
  @override
  State<CompanyExtractScreen> createState() => _CompanyExtractScreenState();
}

class _CompanyExtractScreenState extends State<CompanyExtractScreen> {
  TradeConfig? _selectedTrade;
  String _printType = 'trade';
  List<Map<String, dynamic>> _wasil = [], _tasf = [], _emps = [], _daily = [];
  List<String> _itemNames = [];
  bool _loading = false;

  String _fmt(double v) =>
      v == v.truncateToDouble() ? v.toInt().toString() : v.toStringAsFixed(2);

  Future<void> _loadTrade(TradeConfig t) async {
    setState(() {
      _loading = true;
      _selectedTrade = t;
      _printType = 'trade';
    });
    final wasil = await DB.getRows(
      'wasil_rows',
      widget.siteId,
      tradeCode: t.code,
    );
    final tasf = await DB.getRows(
      'tasfiya_rows',
      widget.siteId,
      tradeCode: t.code,
    );
    final names = await DB.getItemNames(widget.siteId, t.code);
    setState(() {
      _wasil = wasil;
      _tasf = tasf;
      _itemNames = names;
      _loading = false;
    });
  }

  Future<void> _loadEmps() async {
    setState(() {
      _loading = true;
      _printType = 'emp';
    });
    final e = await DB.getEmployees(widget.siteId);
    setState(() {
      _emps = e;
      _loading = false;
    });
  }

  Future<void> _loadDaily() async {
    setState(() {
      _loading = true;
      _printType = 'daily';
    });
    final d = await DB.getRows('daily_rows', widget.siteId);
    setState(() {
      _daily = d;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('🖨 مستخلص الشركة')),
      body: Row(
        children: [
          Container(
            width: 240.w,
            color: const Color(0xFFF0EDE8),
            padding: EdgeInsets.all(16.w),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'اختر نوع المستخلص',
                  style: TextStyle(
                    fontFamily: 'Cairo',
                    fontWeight: FontWeight.w700,
                    fontSize: 13.sp,
                  ),
                ),
                SizedBox(height: 16.h),
                _section('الرواتب والموظفين'),
                _optBtn('👷 الرواتب', () => _loadEmps()),
                _optBtn('📋 اليوميات', () => _loadDaily()),
                SizedBox(height: 12.h),
                _section('مستخلص حرفة'),
                ...kTrades.map(
                  (t) => _optBtn('${t.icon} ${t.name}', () {
                    _printType = 'trade';
                    _loadTrade(t);
                  }, color: t.color),
                ),
              ],
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _buildPreview(),
          ),
        ],
      ),
    );
  }

  Widget _buildPreview() {
    if (_printType == 'trade' && _selectedTrade == null) {
      return Center(
        child: Text(
          'اختر حرفة من القائمة',
          style: TextStyle(
            fontFamily: 'Cairo',
            fontSize: 16.sp,
            color: Colors.grey,
          ),
        ),
      );
    }
    Widget content;
    String title;
    if (_printType == 'emp') {
      content = _empContent();
      title = 'كشف الرواتب';
    } else if (_printType == 'daily') {
      content = _dailyContent();
      title = 'يوميات الشركة';
    } else {
      content = _tradeContent();
      title = 'مستخلص ${_selectedTrade!.name}';
    }
    return PrintPreviewScreen(title: title, content: content);
  }

  Widget _tradeContent() {
    final t = _selectedTrade!;
    final wasilTotal = _wasil.fold(
      0.0,
      (s, r) => s + (r['amount'] as num).toDouble(),
    );
    double grandAfter = 0;
    final tasfRows = _tasf.map((r) {
      final qty = (r['qty'] as num).toDouble();
      final price = (r['price'] as num).toDouble();
      final disc = (r['discount_pct'] as num).toDouble();
      final total = qty * price;
      final after = total * (1 - disc / 100);
      grandAfter += after;
      return {...r, '_total': _fmt(total), '_after': _fmt(after)};
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildDocHeader(
          docTitle: 'مستخلص أعمال',
          siteName: widget.siteName,
          tradeLabel: '${t.icon} ${t.name}',
        ),
        _sectionTitle('أولاً: مصروفات الواصل'),
        _buildTable(
          headers: ['م', 'التاريخ', 'البيان', 'الواصل (جنيه)'],
          rows: _wasil
              .asMap()
              .entries
              .map(
                (e) => <dynamic>[
                  '${e.key + 1}',
                  e.value['row_date'] ?? '',
                  e.value['description'] ?? '',
                  _fmt((e.value['amount'] as num).toDouble()),
                ],
              )
              .toList(),
          footer: ['', '', 'الإجمالي', _fmt(wasilTotal)],
          color: t.color,
        ),
        const SizedBox(height: 16),
        _sectionTitle('ثانياً: تصفية الحسابات'),
        _buildTable(
          headers: [
            'م',
            'البيان',
            'الوحدة',
            'السعر',
            'الكمية',
            'الإجمالي',
            'خصم%',
            'بعد الخصم',
          ],
          rows: tasfRows
              .asMap()
              .entries
              .map(
                (e) => <dynamic>[
                  '${e.key + 1}',
                  e.value['description'] ?? '',
                  e.value['unit'] ?? '',
                  _fmt((e.value['price'] as num).toDouble()),
                  _fmt((e.value['qty'] as num).toDouble()),
                  e.value['_total'],
                  '${e.value['discount_pct']}%',
                  e.value['_after'],
                ],
              )
              .toList(),
          footer: [
            '',
            '',
            '',
            '',
            '',
            '',
            'إجمالي بعد الخصم',
            _fmt(grandAfter),
          ],
          color: t.color,
        ),
        const SizedBox(height: 20),
        _mustahaqBox(wasilTotal, grandAfter, t.color),
        const SizedBox(height: 32),
        _signatures(['محاسب', 'مدير مالي', 'رئيس قطاع مالي']),
      ],
    );
  }

  Widget _empContent() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildDocHeader(docTitle: 'كشف الرواتب', siteName: widget.siteName),
        _buildTable(
          headers: ['م', 'الاسم', 'المهنة', 'الراتب الأساسي'],
          rows: _emps
              .asMap()
              .entries
              .map(
                (e) => <dynamic>[
                  '${e.key + 1}',
                  e.value['name'] ?? '',
                  e.value['job'] ?? '',
                  _fmt((e.value['base_salary'] as num).toDouble()),
                ],
              )
              .toList(),
          footer: [
            '',
            '',
            'الإجمالي',
            _fmt(
              _emps.fold(
                0.0,
                (s, r) => s + (r['base_salary'] as num).toDouble(),
              ),
            ),
          ],
          color: const Color(0xFF5B2D8E),
        ),
        const SizedBox(height: 32),
        _signatures(['محاسب', 'مدير مالي', 'رئيس قطاع مالي']),
      ],
    );
  }

  Widget _dailyContent() {
    double ta = 0, te = 0, tw = 0;
    for (final r in _daily) {
      ta += (r['ajr'] as num).toDouble();
      te += (r['extra'] as num).toDouble();
      tw += (r['wasil'] as num).toDouble();
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildDocHeader(docTitle: 'يوميات الشركة', siteName: widget.siteName),
        _buildTable(
          headers: [
            'م',
            'التاريخ',
            'الإسم',
            'المهنة',
            'الأجر',
            'الإضافي',
            'المجموع',
            'الواصل',
            'الباقي',
          ],
          rows: _daily.asMap().entries.map((e) {
            final r = e.value;
            final a = (r['ajr'] as num).toDouble();
            final ex = (r['extra'] as num).toDouble();
            final w = (r['wasil'] as num).toDouble();
            return <dynamic>[
              '${e.key + 1}',
              r['row_date'] ?? '',
              r['name'] ?? '',
              r['job'] ?? '',
              _fmt(a),
              _fmt(ex),
              _fmt(a + ex),
              _fmt(w),
              _fmt(a + ex - w),
            ];
          }).toList(),
          footer: [
            '',
            '',
            '',
            'الإجمالي',
            _fmt(ta),
            _fmt(te),
            _fmt(ta + te),
            _fmt(tw),
            _fmt(ta + te - tw),
          ],
          color: const Color(0xFF1D5C3A),
        ),
        const SizedBox(height: 32),
        _signatures(['محاسب', 'مدير مالي', 'رئيس قطاع مالي']),
      ],
    );
  }

  Widget _sectionTitle(String t) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(
      t,
      style: const TextStyle(
        fontFamily: 'Cairo',
        fontSize: 13,
        fontWeight: FontWeight.w700,
        color: Color(0xFF1D5C3A),
      ),
    ),
  );

  Widget _mustahaqBox(double wasil, double afterDisc, Color color) {
    final mustahaq = afterDisc - wasil;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFFAF3E0),
        border: Border.all(color: const Color(0xFFA07010), width: 1.5),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _mItem('إجمالي بعد الخصم', afterDisc),
          const Text(
            '−',
            style: TextStyle(fontSize: 26, color: Color(0xFFA07010)),
          ),
          _mItem('إجمالي الواصل', wasil),
          const Text(
            '=',
            style: TextStyle(fontSize: 26, color: Color(0xFFA07010)),
          ),
          _mItem(
            'المستحق صرفه',
            mustahaq,
            color: mustahaq >= 0 ? const Color(0xFFA07010) : Colors.red,
          ),
        ],
      ),
    );
  }

  Widget _mItem(
    String label,
    double val, {
    Color color = const Color(0xFFA07010),
  }) => Column(
    children: [
      Text(
        label,
        style: const TextStyle(
          fontFamily: 'Cairo',
          fontSize: 12,
          color: Color(0xFFA07010),
        ),
      ),
      const SizedBox(height: 4),
      Text(
        _fmt(val),
        style: TextStyle(
          fontFamily: 'Cairo',
          fontSize: 22,
          fontWeight: FontWeight.w800,
          color: color,
        ),
      ),
      const Text('جنيه', style: TextStyle(fontFamily: 'Cairo', fontSize: 11)),
    ],
  );

  Widget _signatures(List<String> names) => Row(
    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
    children: names
        .map(
          (s) => Column(
            children: [
              const SizedBox(height: 44),
              Text(
                s,
                style: const TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Container(width: 130, height: 1, color: Colors.black54),
            ],
          ),
        )
        .toList(),
  );

  Widget _section(String t) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Text(
      t,
      style: TextStyle(
        fontFamily: 'Cairo',
        fontSize: 11.sp,
        color: Colors.grey,
        fontWeight: FontWeight.w600,
      ),
    ),
  );

  Widget _optBtn(
    String label,
    VoidCallback onTap, {
    Color color = const Color(0xFF1D5C3A),
  }) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(6.r),
    child: Padding(
      padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 8.h),
      child: Row(
        children: [
          Text(
            label,
            style: TextStyle(fontFamily: 'Cairo', fontSize: 12.sp),
          ),
          const Spacer(),
          Icon(Icons.chevron_right, size: 16.sp, color: Colors.grey),
        ],
      ),
    ),
  );
}

// ══════════════════════════════════════════════════════════════
// CONTRACTOR EXTRACT — مستخلص المقاول
// ══════════════════════════════════════════════════════════════
class ContractorExtractScreen extends StatefulWidget {
  final int siteId;
  final String siteName;
  const ContractorExtractScreen({
    super.key,
    required this.siteId,
    required this.siteName,
  });
  @override
  State<ContractorExtractScreen> createState() =>
      _ContractorExtractScreenState();
}

class _ContractorExtractScreenState extends State<ContractorExtractScreen> {
  TradeConfig _trade = kTrades.first;
  final _numCtrl = TextEditingController(text: '001');
  final _dateCtrl = TextEditingController();
  final _conCtrl = TextEditingController();
  final _insCtrl = TextEditingController(text: '0');
  final _istCtrl = TextEditingController(text: '0');
  List<String> _itemNames = [];
  late List<TextEditingController> _prevQty,
      _currQty,
      _unitCtrl,
      _priceCtrl,
      _pctCtrl,
      _prevPaidCtrl;
  bool _loading = false;
  bool _showPreview = false;

  // بنود إضافية
  final List<Map<String, TextEditingController>> _extraItems = [];

  String _fmt(double v) =>
      v == v.truncateToDouble() ? v.toInt().toString() : v.toStringAsFixed(2);
  final _dateFmt = DateFormat('yyyy-MM-dd');

  @override
  void initState() {
    super.initState();
    _initControllers(5);
    _loadTrade();
  }

  void _initControllers(int count) {
    _prevQty = List.generate(count, (_) => TextEditingController());
    _currQty = List.generate(count, (_) => TextEditingController());
    _unitCtrl = List.generate(count, (_) => TextEditingController());
    _priceCtrl = List.generate(count, (_) => TextEditingController());
    _pctCtrl = List.generate(count, (_) => TextEditingController());
    _prevPaidCtrl = List.generate(count, (_) => TextEditingController());
  }

  Future<void> _loadTrade() async {
    setState(() => _loading = true);
    final names = await DB.getItemNames(widget.siteId, _trade.code);
    final hasr = await DB.getRows(
      'hasr_rows',
      widget.siteId,
      tradeCode: _trade.code,
    );
    final tots = List<double>.filled(5, 0);
    for (final row in hasr) {
      for (int i = 0; i < 5; i++) {
        tots[i] += (row['qty$i'] as num?)?.toDouble() ?? 0;
      }
    }
    if (names.length != _itemNames.length) _initControllers(names.length);
    for (int i = 0; i < names.length; i++) {
      _currQty[i].text = tots[i] > 0 ? _fmt(tots[i]) : '';
    }
    setState(() {
      _itemNames = names;
      _loading = false;
    });
  }

  Future<void> _pickDate() async {
    DateTime init = DateTime.now();
    try {
      if (_dateCtrl.text.isNotEmpty) init = DateTime.parse(_dateCtrl.text);
    } catch (_) {}
    final p = await showDatePicker(
      context: context,
      initialDate: init,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      helpText: 'اختر التاريخ',
      cancelText: 'إلغاء',
      confirmText: 'تأكيد',
      builder: (context, child) =>
          Directionality(textDirection: m.TextDirection.ltr, child: child!),
    );
    if (p != null) setState(() => _dateCtrl.text = _dateFmt.format(p));
  }

  void _addExtraItem() {
    setState(() {
      _extraItems.add({
        'name': TextEditingController(),
        'unit': TextEditingController(),
        'price': TextEditingController(),
        'qty': TextEditingController(),
      });
    });
  }

  void _removeExtraItem(int idx) {
    final m = _extraItems[idx];
    for (final c in m.values) c.dispose();
    setState(() => _extraItems.removeAt(idx));
  }

  double _lineTotal(int i) {
    final prev = double.tryParse(_prevQty[i].text) ?? 0;
    final curr = double.tryParse(_currQty[i].text) ?? 0;
    final price = double.tryParse(_priceCtrl[i].text) ?? 0;
    return (prev + curr) * price;
  }

  double _lineSarf(int i) {
    final prevPaid = double.tryParse(_prevPaidCtrl[i].text) ?? 0;
    final pct = double.tryParse(_pctCtrl[i].text) ?? 0;
    return prevPaid + _lineTotal(i) * pct / 100;
  }

  double _lineMustahaq(int i) => _lineTotal(i) - _lineSarf(i);

  double get _grandTotal {
    final base = List.generate(
      _itemNames.length,
      _lineTotal,
    ).fold<double>(0, (a, b) => a + b);
    final extra = _extraItems.fold<double>(0.0, (s, m) {
      final qty = double.tryParse(m['qty']!.text) ?? 0;
      final price = double.tryParse(m['price']!.text) ?? 0;
      return s + qty * price;
    });
    return base + extra;
  }

  double get _grandSarf =>
      List.generate(_itemNames.length, _lineSarf).fold(0, (a, b) => a + b);
  double get _grandMustahaq =>
      List.generate(_itemNames.length, _lineMustahaq).fold(0, (a, b) => a + b);
  double get _insurance => double.tryParse(_insCtrl.text) ?? 0;
  double get _istiqtat => double.tryParse(_istCtrl.text) ?? 0;
  double get _finalNet => _grandMustahaq - _insurance - _istiqtat;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('📄 مستخلص المقاول'),
        actions: [
          ElevatedButton.icon(
            onPressed: () => setState(() => _showPreview = !_showPreview),
            icon: Icon(_showPreview ? Icons.edit : Icons.visibility),
            label: Text(_showPreview ? 'تعديل' : 'معاينة'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: const Color(0xFF1D5C3A),
            ),
          ),
          SizedBox(width: 8.w),
        ],
      ),
      body: _showPreview ? _buildPreview() : _buildForm(),
    );
  }

  Widget _buildForm() {
    return Row(
      children: [
        Container(
          width: 260.w,
          padding: EdgeInsets.all(16.w),
          color: const Color(0xFFF0EDE8),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'إعدادات المستخلص',
                  style: TextStyle(
                    fontFamily: 'Cairo',
                    fontWeight: FontWeight.w700,
                    fontSize: 14.sp,
                  ),
                ),
                SizedBox(height: 16.h),
                DropdownButtonFormField<TradeConfig>(
                  value: _trade,
                  decoration: const InputDecoration(labelText: 'الحرفة'),
                  items: kTrades
                      .map(
                        (t) => DropdownMenuItem(
                          value: t,
                          child: Text(
                            '${t.icon} ${t.name}',
                            style: const TextStyle(fontFamily: 'Cairo'),
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (t) {
                    if (t != null) {
                      _trade = t;
                      _loadTrade();
                    }
                  },
                ),
                SizedBox(height: 12.h),
                TextField(
                  controller: _numCtrl,
                  decoration: const InputDecoration(labelText: 'رقم المستخلص'),
                ),
                SizedBox(height: 12.h),
                TextField(
                  controller: _dateCtrl,
                  readOnly: true,
                  onTap: _pickDate,
                  decoration: const InputDecoration(
                    labelText: 'المدة المنتهية في',
                    suffixIcon: Icon(Icons.calendar_today, size: 18),
                  ),
                ),
                SizedBox(height: 12.h),
                TextField(
                  controller: _conCtrl,
                  decoration: const InputDecoration(labelText: 'اسم المقاول'),
                ),
                const Divider(height: 24),
                Text(
                  'التأمين والاستقطاعات',
                  style: TextStyle(
                    fontFamily: 'Cairo',
                    fontWeight: FontWeight.w700,
                    fontSize: 12.sp,
                  ),
                ),
                SizedBox(height: 8.h),
                TextField(
                  controller: _insCtrl,
                  keyboardType: TextInputType.number,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'التأمين (جنيه)',
                  ),
                ),
                SizedBox(height: 8.h),
                TextField(
                  controller: _istCtrl,
                  keyboardType: TextInputType.number,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'الاستقطاعات (جنيه)',
                  ),
                ),
                const Divider(height: 24),
                _summaryTile(
                  'إجمالي لتاريخه',
                  _grandTotal,
                  const Color(0xFF1D5C3A),
                ),
                _summaryTile('نسبة الخصم', _grandSarf, Colors.orange),
                _summaryTile(
                  'المستحق قبل الخصم',
                  _grandMustahaq,
                  const Color(0xFF1D5C3A),
                ),
                _summaryTile('التأمين', _insurance, Colors.red),
                _summaryTile('الاستقطاعات', _istiqtat, Colors.red),
                const Divider(),
                _summaryTile(
                  'الصافي المستحق',
                  _finalNet,
                  _finalNet >= 0 ? const Color(0xFFA07010) : Colors.red,
                  large: true,
                ),
              ],
            ),
          ),
        ),
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : ListView(
                  padding: EdgeInsets.all(16.w),
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'بنود الأعمال',
                          style: TextStyle(
                            fontFamily: 'Cairo',
                            fontWeight: FontWeight.w800,
                            fontSize: 15.sp,
                          ),
                        ),
                        TextButton.icon(
                          onPressed: _addExtraItem,
                          icon: const Icon(Icons.add),
                          label: const Text('إضافة بند'),
                          style: TextButton.styleFrom(
                            foregroundColor: const Color(0xFF1D5C3A),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 12.h),
                    ..._itemNames.asMap().entries.map(
                      (e) => _itemCard(e.key, e.value),
                    ),
                    ..._extraItems.asMap().entries.map(
                      (e) => _extraItemCard(e.key, e.value),
                    ),
                  ],
                ),
        ),
      ],
    );
  }

  Widget _itemCard(int i, String name) {
    final total = _lineTotal(i);
    final sarf = _lineSarf(i);
    final mustahaq = _lineMustahaq(i);
    return Card(
      margin: EdgeInsets.only(bottom: 12.h),
      child: Padding(
        padding: EdgeInsets.all(14.w),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${i + 1}. $name',
              style: TextStyle(
                fontFamily: 'Cairo',
                fontWeight: FontWeight.w700,
                fontSize: 14.sp,
                color: _trade.color,
              ),
            ),
            SizedBox(height: 12.h),
            Row(
              children: [
                _itemField(
                  'الكمية السابقة',
                  _prevQty[i],
                  onChange: () => setState(() {}),
                ),
                SizedBox(width: 8.w),
                _itemField(
                  'الكمية الحالية',
                  _currQty[i],
                  onChange: () => setState(() {}),
                ),
                SizedBox(width: 8.w),
                Expanded(
                  child: Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 12.w,
                      vertical: 10.h,
                    ),
                    decoration: BoxDecoration(
                      color: _trade.lightColor,
                      borderRadius: BorderRadius.circular(6.r),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Text(
                          'الكمية الإجمالية',
                          style: TextStyle(
                            fontFamily: 'Cairo',
                            fontSize: 10.sp,
                            color: Colors.grey,
                          ),
                        ),
                        Text(
                          _fmt(
                            (double.tryParse(_prevQty[i].text) ?? 0) +
                                (double.tryParse(_currQty[i].text) ?? 0),
                          ),
                          style: TextStyle(
                            fontFamily: 'Cairo',
                            fontWeight: FontWeight.w700,
                            fontSize: 14.sp,
                            color: _trade.color,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: 8.h),
            Row(
              children: [
                _itemField('الوحدة', _unitCtrl[i]),
                SizedBox(width: 8.w),
                _itemField(
                  'سعر الفئة',
                  _priceCtrl[i],
                  isNum: true,
                  onChange: () => setState(() {}),
                ),
                SizedBox(width: 8.w),
                _itemField(
                  'نسبة الصرف %',
                  _pctCtrl[i],
                  isNum: true,
                  onChange: () => setState(() {}),
                ),
              ],
            ),
            SizedBox(height: 8.h),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _prevPaidCtrl[i],
                    keyboardType: TextInputType.number,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      labelText: 'السابق صرفه (جنيه)',
                      labelStyle: TextStyle(
                        color: Colors.red.shade700,
                        fontSize: 11.sp,
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderSide: BorderSide(color: Colors.red.shade200),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderSide: BorderSide(color: Colors.red.shade500),
                      ),
                    ),
                  ),
                ),
                SizedBox(width: 12.w),
                Container(
                  padding: EdgeInsets.all(10.w),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFAF3E0),
                    borderRadius: BorderRadius.circular(8.r),
                    border: Border.all(
                      color: const Color(0xFFA07010).withOpacity(0.4),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _miniStat('الإجمالي', _fmt(total), Colors.black87),
                      _miniStat('إجمالي الخصم', _fmt(sarf), Colors.orange),
                      _miniStat(
                        'المستحق',
                        _fmt(mustahaq),
                        mustahaq >= 0 ? const Color(0xFFA07010) : Colors.red,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _extraItemCard(int idx, Map<String, TextEditingController> m) {
    final qty = double.tryParse(m['qty']!.text) ?? 0;
    final price = double.tryParse(m['price']!.text) ?? 0;
    final total = qty * price;
    return Card(
      margin: EdgeInsets.only(bottom: 12.h),
      color: const Color(0xFFFFF8E1),
      child: Padding(
        padding: EdgeInsets.all(14.w),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'بند إضافي ${idx + 1}',
                  style: TextStyle(
                    fontFamily: 'Cairo',
                    fontWeight: FontWeight.w700,
                    fontSize: 14.sp,
                    color: const Color(0xFFA07010),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.delete, color: Colors.red, size: 20),
                  onPressed: () => _removeExtraItem(idx),
                  padding: EdgeInsets.zero,
                ),
              ],
            ),
            SizedBox(height: 8.h),
            TextField(
              controller: m['name'],
              decoration: InputDecoration(
                labelText: 'اسم البند',
                labelStyle: TextStyle(fontSize: 11.sp),
              ),
              onChanged: (_) => setState(() {}),
            ),
            SizedBox(height: 8.h),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: m['unit'],
                    decoration: InputDecoration(
                      labelText: 'الوحدة',
                      labelStyle: TextStyle(fontSize: 11.sp),
                    ),
                  ),
                ),
                SizedBox(width: 8.w),
                Expanded(
                  child: TextField(
                    controller: m['price'],
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: 'السعر',
                      labelStyle: TextStyle(fontSize: 11.sp),
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                ),
                SizedBox(width: 8.w),
                Expanded(
                  child: TextField(
                    controller: m['qty'],
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: 'الكمية',
                      labelStyle: TextStyle(fontSize: 11.sp),
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                ),
                SizedBox(width: 8.w),
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 12.w,
                    vertical: 8.h,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFAF3E0),
                    borderRadius: BorderRadius.circular(6.r),
                    border: Border.all(
                      color: const Color(0xFFA07010).withOpacity(0.3),
                    ),
                  ),
                  child: Column(
                    children: [
                      Text(
                        'الإجمالي',
                        style: TextStyle(
                          fontFamily: 'Cairo',
                          fontSize: 10.sp,
                          color: Colors.grey,
                        ),
                      ),
                      Text(
                        _fmt(total),
                        style: TextStyle(
                          fontFamily: 'Cairo',
                          fontSize: 14.sp,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFFA07010),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _itemField(
    String label,
    TextEditingController ctrl, {
    bool isNum = false,
    VoidCallback? onChange,
  }) => Expanded(
    child: TextField(
      controller: ctrl,
      keyboardType: isNum ? TextInputType.number : TextInputType.text,
      onChanged: onChange != null ? (_) => onChange() : null,
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(fontSize: 11.sp),
      ),
    ),
  );

  Widget _miniStat(String l, String v, Color c) => Row(
    children: [
      Text(
        '$l: ',
        style: TextStyle(
          fontFamily: 'Cairo',
          fontSize: 10.sp,
          color: Colors.grey,
        ),
      ),
      Text(
        v,
        style: TextStyle(
          fontFamily: 'Cairo',
          fontSize: 11.sp,
          fontWeight: FontWeight.w700,
          color: c,
        ),
      ),
    ],
  );

  Widget _summaryTile(
    String label,
    double val,
    Color color, {
    bool large = false,
  }) => Padding(
    padding: EdgeInsets.symmetric(vertical: 4.h),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontFamily: 'Cairo',
            fontSize: large ? 13.sp : 11.sp,
            fontWeight: FontWeight.w600,
          ),
        ),
        Text(
          '${_fmt(val)} ج',
          style: TextStyle(
            fontFamily: 'Cairo',
            fontSize: large ? 15.sp : 12.sp,
            fontWeight: FontWeight.w800,
            color: color,
          ),
        ),
      ],
    ),
  );

  Widget _buildPreview() => PrintPreviewScreen(
    title: 'مستخلص المقاول',
    content: _contractorPrintContent(),
  );

  Widget _contractorPrintContent() {
    final headerStyle = TextStyle(
      fontFamily: 'Cairo',
      fontSize: 12,
      fontWeight: FontWeight.w700,
      color: _trade.color,
    );
    final border = TableBorder.all(
      color: _trade.color.withOpacity(0.4),
      width: 0.8,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // هيدر مع اللوجو
        _buildDocHeader(
          docTitle: 'مستخلص جاري',
          siteName: widget.siteName,
          contractorName: _conCtrl.text,
          extractNum: _numCtrl.text,
          extractDate: _dateCtrl.text,
          tradeLabel: '${_trade.icon} ${_trade.name}',
        ),
        // جدول البنود
        Table(
          border: border,
          defaultVerticalAlignment: TableCellVerticalAlignment.middle,
          children: [
            TableRow(
              decoration: BoxDecoration(color: _trade.lightColor),
              children:
                  [
                        'م',
                        'بنود الأعمال',
                        'الوحدة',
                        'الكمية السابقة',
                        'الكمية الحالية',
                        'الكمية الإجمالية',
                        'سعر الفئة',
                        'إجمالي لتاريخه',
                        'نسبة الصرف%',
                        'السابق صرفه',
                        'إجمالي الخصم',
                        'المستحق صرفه',
                      ]
                      .map(
                        (h) => Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 9,
                          ),
                          child: Text(
                            h,
                            style: headerStyle,
                            textAlign: TextAlign.center,
                          ),
                        ),
                      )
                      .toList(),
            ),
            ..._itemNames.asMap().entries.map((e) {
              final i = e.key;
              final prev = double.tryParse(_prevQty[i].text) ?? 0;
              final curr = double.tryParse(_currQty[i].text) ?? 0;
              final total = _lineTotal(i);
              final sarf = _lineSarf(i);
              final must = _lineMustahaq(i);
              return TableRow(
                decoration: BoxDecoration(
                  color: i.isEven
                      ? Colors.white
                      : _trade.lightColor.withOpacity(0.4),
                ),
                children:
                    [
                          '${i + 1}',
                          e.value,
                          _unitCtrl[i].text,
                          _fmt(prev),
                          _fmt(curr),
                          _fmt(prev + curr),
                          _priceCtrl[i].text,
                          _fmt(total),
                          '${_pctCtrl[i].text}%',
                          _fmt(double.tryParse(_prevPaidCtrl[i].text) ?? 0),
                          _fmt(sarf),
                          _fmt(must),
                        ]
                        .map(
                          (c) => Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 8,
                            ),
                            child: Text(
                              c,
                              style: const TextStyle(
                                fontFamily: 'Cairo',
                                fontSize: 12,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ),
                        )
                        .toList(),
              );
            }),
            // بنود إضافية في الجدول
            ..._extraItems.asMap().entries.map((e) {
              final idx = e.key;
              final m = e.value;
              final qty = double.tryParse(m['qty']!.text) ?? 0;
              final price = double.tryParse(m['price']!.text) ?? 0;
              final total = qty * price;
              return TableRow(
                decoration: BoxDecoration(
                  color: (_itemNames.length + idx).isEven
                      ? Colors.white
                      : const Color(0xFFFFF8E1),
                ),
                children:
                    [
                          '${_itemNames.length + idx + 1}',
                          m['name']!.text,
                          m['unit']!.text,
                          '',
                          '',
                          _fmt(qty),
                          _fmt(price),
                          _fmt(total),
                          '',
                          '',
                          '',
                          _fmt(total),
                        ]
                        .map(
                          (c) => Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 8,
                            ),
                            child: Text(
                              c,
                              style: const TextStyle(
                                fontFamily: 'Cairo',
                                fontSize: 12,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ),
                        )
                        .toList(),
              );
            }),
            TableRow(
              decoration: BoxDecoration(color: _trade.lightColor),
              children:
                  [
                        '',
                        'الإجمالي',
                        '',
                        '',
                        '',
                        '',
                        '',
                        _fmt(_grandTotal),
                        '',
                        '',
                        _fmt(_grandSarf),
                        _fmt(_grandMustahaq),
                      ]
                      .map(
                        (c) => Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 9,
                          ),
                          child: Text(
                            c,
                            style: headerStyle,
                            textAlign: TextAlign.center,
                          ),
                        ),
                      )
                      .toList(),
            ),
          ],
        ),
        const SizedBox(height: 16),
        // صندوق الملخص
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFFFAF3E0),
            border: Border.all(color: const Color(0xFFA07010), width: 1.5),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _pItem('إجمالي لتاريخه', _grandTotal),
              _pItem('إجمالي الخصم', _grandSarf),
              _pItem('المستحق قبل الخصم', _grandMustahaq),
              _pItem('التأمين', _insurance, color: Colors.red),
              _pItem('الاستقطاعات', _istiqtat, color: Colors.red),
              _pItem(
                'الصافي المستحق',
                _finalNet,
                color: _finalNet >= 0 ? const Color(0xFFA07010) : Colors.red,
              ),
            ],
          ),
        ),
        const SizedBox(height: 32),
        // التوقيعات
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children:
              [
                    'مهندس الموقع',
                    'المكتب الفني',
                    'مدير المشروع',
                    'الحسابات',
                    'المراجعة',
                    'المدير العام',
                  ]
                  .map(
                    (s) => Column(
                      children: [
                        const SizedBox(height: 40),
                        Text(
                          s,
                          style: const TextStyle(
                            fontFamily: 'Cairo',
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Container(width: 80, height: 1, color: Colors.black54),
                      ],
                    ),
                  )
                  .toList(),
        ),
      ],
    );
  }

  Widget _pItem(
    String label,
    double val, {
    Color color = const Color(0xFFA07010),
  }) => Column(
    children: [
      Text(
        label,
        style: const TextStyle(
          fontFamily: 'Cairo',
          fontWeight: FontWeight.bold,
          fontSize: 15,
          color: Color(0xFFA07010),
        ),
      ),
      const SizedBox(height: 4),
      Text(
        _fmt(val),
        style: TextStyle(
          fontFamily: 'Cairo',
          fontSize: 15,
          fontWeight: FontWeight.w800,
          color: color,
        ),
      ),
      const Text('ج', style: TextStyle(fontFamily: 'Cairo', fontSize: 10)),
    ],
  );
}
