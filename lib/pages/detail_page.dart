import 'package:flutter/material.dart';
import '../models/goods.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import '../widgets/ui_blocks.dart';
import 'order_result_page.dart';

class DetailPage extends StatefulWidget {
  const DetailPage({super.key, required this.goods, required this.themeController});
  final Goods goods;
  final ThemeController themeController;

  @override
  State<DetailPage> createState() => _DetailPageState();
}

class _DetailPageState extends State<DetailPage> {
  final api = GoodMallApiService();
  bool loading = true;
  bool buying = false;
  String error = '';
  Map<String, dynamic> detail = <String, dynamic>{};
  List<Map<String, dynamic>> pics = <Map<String, dynamic>>[];
  List<Map<String, dynamic>> skus = <Map<String, dynamic>>[];
  String selectedSkuId = '';

  Map<String, dynamic> get goodsMap {
    final g = detail['goods'];
    if (g is Map) return Map<String, dynamic>.from(g);
    return <String, dynamic>{
      'id': widget.goods.id,
      'goods_id': widget.goods.id,
      'title': widget.goods.title,
      'goods_name': widget.goods.title,
      'pic_url': widget.goods.picUrl,
      'image': widget.goods.picUrl,
      'price': widget.goods.priceUsd,
      'final_price_usd': widget.goods.priceUsd,
      'source': widget.goods.source,
    };
  }

  String get goodsId => '${goodsMap['id'] ?? goodsMap['goods_id'] ?? widget.goods.id}';
  String get title => '${goodsMap['title'] ?? goodsMap['goods_name'] ?? widget.goods.title}';
  double get price => double.tryParse('${goodsMap['final_price_usd'] ?? goodsMap['price_usd'] ?? goodsMap['price'] ?? widget.goods.priceUsd}') ?? widget.goods.priceUsd;
  String get source => '${goodsMap['debug_source'] ?? goodsMap['source'] ?? detail['debug_source'] ?? widget.goods.source}';

  String _imgFrom(dynamic v) {
    if (v is String && v.startsWith('http')) return v;
    if (v is Map) {
      for (final key in ['url', 'pic_url', 'img_url', 'image', 'cover', 'thumb_url']) {
        final value = v[key];
        if (value is String && value.startsWith('http')) return value;
      }
    }
    return '';
  }

  String get mainImage {
    for (final v in [goodsMap['pic_url'], goodsMap['image'], goodsMap['cover'], goodsMap['thumb_url']]) {
      final s = _imgFrom(v);
      if (s.isNotEmpty) return s;
    }
    for (final p in pics) {
      final s = _imgFrom(p);
      if (s.isNotEmpty) return s;
    }
    return widget.goods.picUrl;
  }

  List<Map<String, dynamic>> _readMapList(dynamic value) {
    if (value is List) {
      return value.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
    }
    return <Map<String, dynamic>>[];
  }

  Future<void> loadDetail() async {
    setState(() {
      loading = true;
      error = '';
    });
    final r = await api.goodsDetail(widget.goods.id);
    if (!mounted) return;
    final data = r.data;
    final mergedPics = <Map<String, dynamic>>[];
    mergedPics.addAll(_readMapList(data['pics']));
    mergedPics.addAll(_readMapList(data['images']));
    final loadedSkus = _readMapList(data['skus']);
    setState(() {
      detail = data;
      pics = mergedPics;
      skus = loadedSkus;
      selectedSkuId = loadedSkus.isNotEmpty ? '${loadedSkus.first['sku_id'] ?? loadedSkus.first['id'] ?? 'default'}' : 'default';
      loading = false;
      error = r.ok ? '' : (r.message.isEmpty ? '详情接口异常' : r.message);
    });
  }

  @override
  void initState() {
    super.initState();
    loadDetail();
  }

  Future<void> addCart() async {
    final r = await api.cartAdd(goodsId, skuId: selectedSkuId, qty: '1');
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(r.ok ? '已加入购物车' : '加入购物车失败：${r.message}')),
    );
  }

  Future<void> buyNow() async {
    setState(() => buying = true);
    final order = await api.createOrder(
      goodsId: goodsId,
      skuId: selectedSkuId,
      qty: '1',
      amount: price.toStringAsFixed(2),
    );
    final orderId = '${order.data['order_id'] ?? order.data['id'] ?? '1'}';
    await api.payGoods(orderId);
    final pkg = await api.createPackage(orderId);
    if (!mounted) return;
    setState(() => buying = false);
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => OrderResultPage(
          orderRaw: order.raw,
          packageRaw: pkg.raw,
          packageId: '${pkg.data['package_id'] ?? pkg.data['id'] ?? '1'}',
          themeController: widget.themeController,
        ),
      ),
    );
  }

  Widget _image(String url, {double? height, BoxFit fit = BoxFit.cover}) {
    if (!url.startsWith('http')) {
      return Container(
        height: height,
        alignment: Alignment.center,
        child: const Icon(Icons.image_not_supported_outlined, size: 48),
      );
    }
    return Image.network(
      url,
      height: height,
      width: double.infinity,
      fit: fit,
      errorBuilder: (_, __, ___) => Container(
        height: height,
        alignment: Alignment.center,
        child: const Icon(Icons.broken_image_outlined, size: 48),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = widget.themeController.current;
    return Scaffold(
      backgroundColor: theme.background,
      appBar: AppBar(title: const Text('商品详情')),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: theme.surface, boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(.08), blurRadius: 22, offset: const Offset(0, -12)),
        ]),
        child: Row(children: [
          Expanded(
            child: OutlinedButton.icon(
              onPressed: loading || buying ? null : addCart,
              icon: const Icon(Icons.add_shopping_cart_rounded),
              label: const Text('加购物车'),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: theme.primary,
                padding: const EdgeInsets.symmetric(vertical: 15),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
              ),
              onPressed: loading || buying ? null : buyNow,
              icon: const Icon(Icons.shopping_bag_rounded),
              label: Text(buying ? '处理中...' : '立即购买'),
            ),
          ),
        ]),
      ),
      body: RefreshIndicator(
        onRefresh: loadDetail,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (loading) LinearProgressIndicator(color: theme.primary),
            if (error.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(error, style: const TextStyle(color: Colors.red, fontWeight: FontWeight.w700)),
              ),
            ClipRRect(
              borderRadius: BorderRadius.circular(28),
              child: Container(
                color: theme.surface,
                child: _image(mainImage, height: 340),
              ),
            ),
            const SizedBox(height: 18),
            Text(title, style: TextStyle(color: theme.text, fontSize: 22, fontWeight: FontWeight.w900, height: 1.15)),
            const SizedBox(height: 10),
            Row(children: [
              Text('\$${price.toStringAsFixed(2)}', style: TextStyle(color: theme.primary, fontSize: 34, fontWeight: FontWeight.w900)),
              const Spacer(),
              Text(source, style: TextStyle(color: theme.muted, fontSize: 12, fontWeight: FontWeight.w700)),
            ]),
            const SizedBox(height: 14),
            GlassCard(
              theme: theme,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('SKU / 规格', style: TextStyle(color: theme.text, fontSize: 16, fontWeight: FontWeight.w900)),
                const SizedBox(height: 10),
                if (skus.isEmpty)
                  Text('默认规格', style: TextStyle(color: theme.muted))
                else
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: skus.map((sku) {
                      final skuId = '${sku['sku_id'] ?? sku['id'] ?? 'default'}';
                      final label = '${sku['title'] ?? sku['name'] ?? sku['specs'] ?? '规格'}';
                      final selected = skuId == selectedSkuId;
                      return ChoiceChip(
                        selected: selected,
                        label: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
                        onSelected: (_) => setState(() => selectedSkuId = skuId),
                      );
                    }).toList(),
                  ),
              ]),
            ),
            const SizedBox(height: 12),
            GlassCard(
              theme: theme,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('跨境支付规则', style: TextStyle(color: theme.text, fontSize: 16, fontWeight: FontWeight.w900)),
                const SizedBox(height: 8),
                Text('商品款下单时支付；国际运费不是下单时付，而是货到金边/柬埔寨仓入库称重后再支付。',
                    style: TextStyle(color: theme.muted, height: 1.55)),
              ]),
            ),
            const SizedBox(height: 18),
            Text('详情图片', style: TextStyle(color: theme.text, fontSize: 18, fontWeight: FontWeight.w900)),
            const SizedBox(height: 10),
            ...pics.map((p) {
              final url = _imgFrom(p);
              if (url.isEmpty) return const SizedBox.shrink();
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: ClipRRect(borderRadius: BorderRadius.circular(18), child: _image(url, fit: BoxFit.fitWidth)),
              );
            }),
            if (pics.isEmpty) Text('暂无详情图', style: TextStyle(color: theme.muted)),
          ],
        ),
      ),
    );
  }
}
