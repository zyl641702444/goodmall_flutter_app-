import 'dart:convert';
import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import '../widgets/ui_blocks.dart';

class OrderResultPage extends StatefulWidget {
  const OrderResultPage({
    super.key,
    required this.orderRaw,
    required this.packageRaw,
    required this.packageId,
    required this.themeController,
  });

  final String orderRaw;
  final String packageRaw;
  final String packageId;
  final ThemeController themeController;

  @override
  State<OrderResultPage> createState() => _OrderResultPageState();
}

class _OrderResultPageState extends State<OrderResultPage> {
  final api = GoodMallApiService();
  bool loading = false;
  String shippingStatus = '待到仓称重';
  String pickupCode = '';
  String rawOutput = '';

  Map<String, dynamic> _decode(String raw) {
    try {
      final d = jsonDecode(raw);
      if (d is Map<String, dynamic>) {
        final data = d['data'];
        return data is Map<String, dynamic> ? data : d;
      }
    } catch (_) {}
    return <String, dynamic>{};
  }

  Future<void> setAndPayShipping() async {
    setState(() => loading = true);
    final setFee = await api.setInternationalFee(widget.packageId);
    final payFee = await api.payInternationalFee(widget.packageId);
    final pickup = await api.createPickupCode(widget.packageId);
    final pickupData = pickup.data;
    if (!mounted) return;
    setState(() {
      loading = false;
      shippingStatus = payFee.ok ? '国际运费已支付' : '国际运费处理失败';
      pickupCode = '${pickupData['pickup_code'] ?? pickupData['code'] ?? pickupData['verify_code'] ?? ''}';
      rawOutput = '${setFee.raw}\n\n${payFee.raw}\n\n${pickup.raw}';
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = widget.themeController.current;
    final order = _decode(widget.orderRaw);
    final pkg = _decode(widget.packageRaw);
    final orderSn = '${order['order_sn'] ?? order['order_no'] ?? order['order_id'] ?? '-'}';
    final packageId = '${pkg['package_id'] ?? pkg['id'] ?? widget.packageId}';

    return Scaffold(
      backgroundColor: theme.background,
      appBar: AppBar(title: const Text('订单/包裹')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(26), gradient: LinearGradient(colors: [theme.primary, theme.secondary])),
            child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Icon(Icons.check_circle_rounded, color: Colors.white, size: 46),
              SizedBox(height: 10),
              Text('订单已创建', style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w900)),
              SizedBox(height: 6),
              Text('商品款先支付；国际运费到金边仓称重后再支付。', style: TextStyle(color: Colors.white, height: 1.45)),
            ]),
          ),
          const SizedBox(height: 14),
          GlassCard(
            theme: theme,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('订单信息', style: TextStyle(color: theme.text, fontSize: 16, fontWeight: FontWeight.w900)),
              const SizedBox(height: 10),
              _row(theme, '订单号', orderSn),
              _row(theme, '包裹 ID', packageId),
              _row(theme, '商品款状态', '${order['pay_status'] ?? order['status'] ?? 'goods_payment_pending'}'),
              _row(theme, '国际运费状态', shippingStatus),
              if (pickupCode.isNotEmpty) _row(theme, '自提码', pickupCode),
            ]),
          ),
          const SizedBox(height: 14),
          FilledButton.icon(
            onPressed: loading ? null : setAndPayShipping,
            icon: const Icon(Icons.qr_code_2_rounded),
            label: Text(loading ? '处理中...' : '模拟到仓：支付国际运费 / 生成自提码'),
          ),
          const SizedBox(height: 14),
          if (rawOutput.isNotEmpty) ApiOutputCard(theme: theme, output: rawOutput),
        ],
      ),
    );
  }

  Widget _row(AppThemeData theme, String k, String v) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SizedBox(width: 96, child: Text(k, style: TextStyle(color: theme.muted, fontWeight: FontWeight.w700))),
        Expanded(child: Text(v, style: TextStyle(color: theme.text, fontWeight: FontWeight.w800))),
      ]),
    );
  }
}
