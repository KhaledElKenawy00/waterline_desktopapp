import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../models/trade_config.dart';
import '../trade/trade_screen.dart';
import '../employee/employees_screen.dart';
import '../daily/daily_screen.dart';
import '../purchases/purchases_screen.dart';
import '../print/print_screen.dart' hide kTrades;

class SiteScreen extends StatelessWidget {
  final Map<String, dynamic> site;
  const SiteScreen({super.key, required this.site});

  @override
  Widget build(BuildContext context) {
    final siteId = site['id'] as int;
    final name = site['name'] as String;

    final tabs = [
      ...kTrades.map((t) => Tab(text: '${t.icon} ${t.name}')),
      const Tab(text: '👷 الرواتب'),
      const Tab(text: '📋 اليوميات'),
      const Tab(text: '🛒 المشتريات'),
    ];

    final views = [
      ...kTrades.map((t) => TradeScreen(siteId: siteId, trade: t)),
      EmployeesScreen(siteId: siteId),
      DailyScreen(siteId: siteId),
      PurchasesScreen(siteId: siteId),
    ];

    return DefaultTabController(
      length: tabs.length,
      child: Scaffold(
        appBar: AppBar(
          title: Text(name),
          actions: [
            TextButton.icon(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) =>
                      ContractorExtractScreen(siteId: siteId, siteName: name),
                ),
              ),
              icon: const Icon(Icons.receipt_long, color: Colors.white),
              label: const Text(
                'مستخلص المقاول',
                style: TextStyle(color: Colors.white),
              ),
            ),
            TextButton.icon(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) =>
                      CompanyExtractScreen(siteId: siteId, siteName: name),
                ),
              ),
              icon: const Icon(Icons.print, color: Colors.white),
              label: const Text(
                'مستخلص الشركة',
                style: TextStyle(color: Colors.white),
              ),
            ),
            SizedBox(width: 8.w),
          ],
          bottom: TabBar(
            isScrollable: true,
            tabs: tabs,
            tabAlignment: TabAlignment.start,
            labelStyle: TextStyle(
              fontFamily: 'Cairo',
              fontWeight: FontWeight.w700,
              fontSize: 13.sp,
            ),
          ),
        ),
        body: TabBarView(children: views),
      ),
    );
  }
}
