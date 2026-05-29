import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_flutter/lucide_flutter.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme_colors.dart';
import '../../core/router/main_shell.dart' show kMainShellBottomChrome;
import 'tool_requisitions_provider.dart';

// ═══════════════════════════════════════════════════════════════════════════
//  MODELS
// ═══════════════════════════════════════════════════════════════════════════

enum _ProductStatus { available, promo, team }

class _Product {
  const _Product({
    required this.id,
    required this.name,
    required this.brand,
    required this.category,
    required this.subcategory,
    required this.description,
    required this.unitPrice,
    required this.status,
    this.imageUrl,
    this.code,
    this.ean,
  });

  final int id;
  final String name;
  final String brand;
  final String category;
  final String subcategory;
  final String description;
  final double unitPrice;
  final _ProductStatus status;
  final String? imageUrl;
  final String? code;
  final String? ean;

  bool get isPromo => unitPrice == 0.0;

  String get displayPrice {
    if (isPromo) return 'PROMO';
    return '€${unitPrice.toStringAsFixed(2).replaceAll('.', ',')}';
  }
}

class _CartItem {
  const _CartItem({required this.product, required this.qty});
  final _Product product;
  final int qty;
  double get lineTotal => product.unitPrice * qty;
  _CartItem copyWith({int? qty}) => _CartItem(product: product, qty: qty ?? this.qty);
}

// ═══════════════════════════════════════════════════════════════════════════
//  CATALOG DATA
// ═══════════════════════════════════════════════════════════════════════════

const _kProducts = [
  _Product(
    id: 1, name: 'Rothenberger Romax 4000 18V Li-ion TH16-20-26',
    brand: 'Rothenberger', category: 'Máquinas', subcategory: 'Press Tools',
    description: 'Máquina de prensar tubos 18V, bateria 4.0Ah, mala de transporte.',
    unitPrice: 1530.00, status: _ProductStatus.available, code: '1000001925', ean: '4004625427286',
    imageUrl: 'https://www.toolnation.com/media/catalog/product//r/o/rothenberger_4004625427286_image_1.jpg',
  ),
  _Product(
    id: 2, name: 'Rothenberger RO AG8000 Rebarbadora 18V',
    brand: 'Rothenberger', category: 'Máquinas', subcategory: 'Rebarbadora',
    description: 'Rebarbadora angular 18V, sem bateria.',
    unitPrice: 0, status: _ProductStatus.promo, code: '1000002037',
    imageUrl: 'https://www.toolnation.com/media/catalog/product//r/o/rothenberger_1000002037_image_1.jpg',
  ),
  _Product(
    id: 3, name: 'Makita SG1251J Sleuvenfrees 1400W 125mm',
    brand: 'Makita', category: 'Máquinas', subcategory: 'Corte de roços',
    description: 'Máquina de abrir roços 1400W, disco 125mm, Mbox.',
    unitPrice: 395.00, status: _ProductStatus.team, code: 'SG1251J', ean: '0088381682060',
    imageUrl: 'https://www.toolnation.nl/media/catalog/product//m/a/makita_0088381682060_image_1_2.jpg',
  ),
  _Product(
    id: 4, name: 'HiKOKI DH40MCWSZ SDS-MAX Boor-Breekhamer',
    brand: 'HiKOKI', category: 'Máquinas', subcategory: 'Martelo SDS Max',
    description: 'Martelo perfurador SDS-MAX 1.100W, mala plástica.',
    unitPrice: 269.00, status: _ProductStatus.available, code: 'DH40MCWSZ', ean: '4966376284658',
    imageUrl: 'https://www.toolnation.com/media/catalog/product//import/DH40MCWSZ.jpg',
  ),
  _Product(
    id: 5, name: 'Makita B-45733 Disco INOX 125×0,8mm',
    brand: 'Makita', category: 'Consumíveis', subcategory: 'Discos de corte',
    description: 'Disco de corte inox 125 × 0,8mm.',
    unitPrice: 0, status: _ProductStatus.promo, code: 'B-45733', ean: '088381451000',
    imageUrl: 'https://www.toolnation.nl/media/catalog/product//m/a/makita_088381451000_image_1.jpg',
  ),
  _Product(
    id: 6, name: 'Bosch PRO SDS max-4C Spadebeitel 400×50mm',
    brand: 'Bosch', category: 'SDS Max', subcategory: 'Cinzéis',
    description: 'Cinzel pá SDS Max, 50 × 400mm.',
    unitPrice: 33.99, status: _ProductStatus.available, code: '2608690143', ean: '3165140506465',
    imageUrl: 'https://www.toolnation.com/media/catalog/product//b/o/bosch_blauw_accessoires_3165140506465_image_1_4.jpg',
  ),
  _Product(
    id: 7, name: 'Bosch PRO SDS max-5C Puntbeitel 400mm',
    brand: 'Bosch', category: 'SDS Max', subcategory: 'Cinzéis',
    description: 'Cinzel ponteiro SDS Max RTec Speed, 400mm.',
    unitPrice: 24.37, status: _ProductStatus.available, code: '2608690167', ean: '3165140533621',
    imageUrl: 'https://www.toolnation.com/media/catalog/product//b/o/bosch_blauw_accessoires_3165140533621_image_1_1_3.jpg',
  ),
  _Product(
    id: 8, name: 'PIP PIP250-13 Safety Glasses EN166',
    brand: 'PIP', category: 'EPI', subcategory: 'Óculos de proteção',
    description: 'Óculos de proteção envolventes, 16g, anti-risco.',
    unitPrice: 1.79, status: _ProductStatus.available, code: 'PIP250-13-0000-EN',
  ),
  _Product(
    id: 9, name: 'BRENNUS Capacete Polietileno EN397 Branco',
    brand: 'BRENNUS', category: 'EPI', subcategory: 'Capacete',
    description: 'Capacete branco polietileno, EN397, ventilação.',
    unitPrice: 15.00, status: _ProductStatus.team, code: 'BRENNUS-EN397-WH',
  ),
  _Product(
    id: 10, name: 'Stanley 1-54-051 Vuist 1000g',
    brand: 'Stanley', category: 'Ferramentas Manuais', subcategory: 'Martelo',
    description: 'Marreta / martelo de 1000g.',
    unitPrice: 13.50, status: _ProductStatus.available, code: '1-54-051', ean: '3253561540516',
    imageUrl: 'https://www.toolnation.com/media/catalog/product//s/t/stanley_3253561540516_image_1.jpg',
  ),
  _Product(
    id: 11, name: 'Blåkläder Werkbroek 1750 Stretch Azul C50',
    brand: 'Blåkläder', category: 'Roupa de trabalho', subcategory: 'Calças',
    description: 'Calça 2-way stretch azul-marinho, tamanho C50.',
    unitPrice: 101.40, status: _ProductStatus.available, code: '1750-1845-8600-C50', ean: '7330509911891',
    imageUrl: 'https://www.blaklader.com/globalassets/products/17501845/17501845_8600_f.jpg',
  ),
  _Product(
    id: 12, name: 'Blåkläder Werkbroek 1750 Stretch Azul C46',
    brand: 'Blåkläder', category: 'Roupa de trabalho', subcategory: 'Calças',
    description: 'Calça 2-way stretch azul-marinho, tamanho C46.',
    unitPrice: 101.40, status: _ProductStatus.available, code: '1750-1845-8600-C46', ean: '7330509911877',
    imageUrl: 'https://www.blaklader.com/globalassets/products/17501845/17501845_8600_f.jpg',
  ),
  _Product(
    id: 13, name: 'Blåkläder T-shirt HiVis Geel Tamanho L',
    brand: 'Blåkläder', category: 'Roupa de trabalho', subcategory: 'T-shirt',
    description: 'T-shirt bicolor preta/amarelo HiVis, tamanho L.',
    unitPrice: 15.90, status: _ProductStatus.available, code: '3379-1042-9933-L', ean: '7330509604564',
    imageUrl: 'https://www.blaklader.com/globalassets/products/33791042/33791042_9933_f.jpg',
  ),
  _Product(
    id: 14, name: 'Blåkläder T-shirt HiVis Geel Tamanho S',
    brand: 'Blåkläder', category: 'Roupa de trabalho', subcategory: 'T-shirt',
    description: 'T-shirt bicolor preta/amarelo HiVis, tamanho S.',
    unitPrice: 15.90, status: _ProductStatus.available, code: '3379-1042-9933-S', ean: '7330509604588',
    imageUrl: 'https://www.blaklader.com/globalassets/products/33791042/33791042_9933_f.jpg',
  ),
  _Product(
    id: 15, name: 'Blåkläder T-shirt HiVis Geel Tamanho M',
    brand: 'Blåkläder', category: 'Roupa de trabalho', subcategory: 'T-shirt',
    description: 'T-shirt bicolor preta/amarelo HiVis, tamanho M.',
    unitPrice: 0, status: _ProductStatus.promo, code: '3379-1042-9933-M', ean: '7330509604571',
    imageUrl: 'https://www.blaklader.com/globalassets/products/33791042/33791042_9933_f.jpg',
  ),
];

const _kCategories = [
  'Todos', 'Máquinas', 'Consumíveis', 'SDS Max',
  'EPI', 'Ferramentas Manuais', 'Roupa de trabalho',
];

// ═══════════════════════════════════════════════════════════════════════════
//  RIVERPOD STATE
// ═══════════════════════════════════════════════════════════════════════════

class _ShopState {
  const _ShopState({
    this.cart = const [],
    this.quantities = const {},
    this.activeCategory = 'Todos',
    this.search = '',
  });

  final List<_CartItem> cart;
  final Map<int, int> quantities;
  final String activeCategory;
  final String search;

  int get cartCount => cart.fold(0, (s, i) => s + i.qty);
  double get cartTotal => cart.fold(0.0, (s, i) => s + i.lineTotal);

  List<_Product> get filtered {
    final q = search.toLowerCase().trim();
    return _kProducts.where((p) {
      final catOk = activeCategory == 'Todos' || p.category == activeCategory;
      final srchOk = q.isEmpty ||
          [p.name, p.brand, p.code ?? '', p.ean ?? '', p.description]
              .join(' ')
              .toLowerCase()
              .contains(q);
      return catOk && srchOk;
    }).toList();
  }

  _ShopState copyWith({
    List<_CartItem>? cart,
    Map<int, int>? quantities,
    String? activeCategory,
    String? search,
  }) =>
      _ShopState(
        cart: cart ?? this.cart,
        quantities: quantities ?? this.quantities,
        activeCategory: activeCategory ?? this.activeCategory,
        search: search ?? this.search,
      );
}

class _ShopNotifier extends StateNotifier<_ShopState> {
  _ShopNotifier()
      : super(_ShopState(quantities: {for (final p in _kProducts) p.id: 1}));

  void setCategory(String cat) => state = state.copyWith(activeCategory: cat);
  void setSearch(String q) => state = state.copyWith(search: q);

  void increment(int id) {
    final cur = state.quantities[id] ?? 1;
    state = state.copyWith(quantities: {...state.quantities, id: cur + 1});
  }

  void decrement(int id) {
    final cur = state.quantities[id] ?? 1;
    if (cur <= 1) return;
    state = state.copyWith(quantities: {...state.quantities, id: cur - 1});
  }

  void addToCart(_Product p) {
    final qty = state.quantities[p.id] ?? 1;
    final idx = state.cart.indexWhere((i) => i.product.id == p.id);
    final newCart = [...state.cart];
    if (idx >= 0) {
      newCart[idx] = newCart[idx].copyWith(qty: newCart[idx].qty + qty);
    } else {
      newCart.add(_CartItem(product: p, qty: qty));
    }
    state = state.copyWith(cart: newCart);
  }

  void removeFromCart(int id) =>
      state = state.copyWith(cart: state.cart.where((i) => i.product.id != id).toList());

  void clearCart() {
    state = state.copyWith(
      cart: [],
      quantities: {for (final p in _kProducts) p.id: 1},
    );
  }
}

final _shopProvider = StateNotifierProvider.autoDispose<_ShopNotifier, _ShopState>(
  (_) => _ShopNotifier(),
);

// ═══════════════════════════════════════════════════════════════════════════
//  MAIN SCREEN
// ═══════════════════════════════════════════════════════════════════════════

class WorkersShoppingScreen extends ConsumerStatefulWidget {
  const WorkersShoppingScreen({super.key});

  @override
  ConsumerState<WorkersShoppingScreen> createState() => _WorkersShoppingScreenState();
}

class _WorkersShoppingScreenState extends ConsumerState<WorkersShoppingScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs;
  final _searchCtrl = TextEditingController();
  bool _cartOpen = false;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabs.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  void _openCart() => setState(() => _cartOpen = true);
  void _closeCart() => setState(() => _cartOpen = false);

  void _toast(String msg, {bool error = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          msg,
          style: const TextStyle(fontFamily: 'Inter', fontWeight: FontWeight.w600, fontSize: 13),
        ),
        backgroundColor: error ? AppColors.error : AppColors.primary,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        duration: const Duration(seconds: 2),
        elevation: 8,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(_shopProvider);
    final ox = context.ox;

    return Scaffold(
      backgroundColor: ox.scaffold,
      body: Stack(
        children: [
          // ── Main column ──────────────────────────────────────────────
          Column(
            children: [
              _Header(cartCount: state.cartCount, onCartTap: _openCart),
              // Tab bar
              Container(
                color: ox.scaffold,
                child: TabBar(
                  controller: _tabs,
                  dividerColor: ox.divider,
                  labelColor: AppColors.primary,
                  unselectedLabelColor: ox.textMuted,
                  indicatorColor: AppColors.primary,
                  indicatorWeight: 2.5,
                  indicatorSize: TabBarIndicatorSize.label,
                  labelStyle: const TextStyle(
                    fontFamily: 'Inter', fontWeight: FontWeight.w700, fontSize: 14,
                  ),
                  unselectedLabelStyle: const TextStyle(
                    fontFamily: 'Inter', fontWeight: FontWeight.w500, fontSize: 14,
                  ),
                  tabs: [
                    const Tab(text: 'Catálogo'),
                    Tab(
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text('Meus Pedidos'),
                          Consumer(
                            builder: (_, ref, __) {
                              final count = ref
                                  .watch(toolRequisitionsProvider)
                                  .valueOrNull
                                  ?.length ?? 0;
                              if (count == 0) return const SizedBox.shrink();
                              return Row(
                                children: [
                                  const SizedBox(width: 6),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                                    decoration: BoxDecoration(
                                      color: AppColors.primary.withValues(alpha: 0.15),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      '$count',
                                      style: const TextStyle(
                                        fontFamily: 'Inter', fontSize: 11,
                                        fontWeight: FontWeight.w700, color: AppColors.primary,
                                      ),
                                    ),
                                  ),
                                ],
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: TabBarView(
                  controller: _tabs,
                  children: [
                    _CatalogTab(
                      searchCtrl: _searchCtrl,
                      onAdd: (p) {
                        ref.read(_shopProvider.notifier).addToCart(p);
                        _toast('✓ ${p.name.split(' ').take(3).join(' ')} adicionado');
                      },
                    ),
                    const _OrdersTab(),
                  ],
                ),
              ),
            ],
          ),
          // ── Cart overlay ─────────────────────────────────────────────
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 220),
            child: _cartOpen
                ? GestureDetector(
                    key: const ValueKey('overlay'),
                    onTap: () => WidgetsBinding.instance
                        .addPostFrameCallback((_) => _closeCart()),
                    child: Container(color: Colors.black.withValues(alpha: 0.52)),
                  )
                : const SizedBox.shrink(key: ValueKey('empty')),
          ),
          AnimatedSlide(
            duration: const Duration(milliseconds: 280),
            curve: Curves.easeOutCubic,
            offset: _cartOpen ? Offset.zero : const Offset(0, 1),
            child: Align(
              alignment: Alignment.bottomCenter,
              child: _CartSheet(
                onClose: _closeCart,
                onOrder: () async {
                  final cart = ref.read(_shopProvider).cart;
                  if (cart.isEmpty) return;
                  _closeCart();
                  try {
                    await ref.read(toolRequisitionsProvider.notifier).placeOrder(
                      items: cart.map((i) => {
                        'productCode': i.product.code,
                        'productName': i.product.name,
                        'quantity': i.qty,
                        'unitPrice': i.product.unitPrice,
                      }).toList(),
                    );
                    ref.read(_shopProvider.notifier).clearCart();
                    if (mounted) {
                      Future.delayed(const Duration(milliseconds: 150), () {
                        _tabs.animateTo(1);
                        _toast('✉ Pedido enviado para aprovação!');
                      });
                    }
                  } catch (_) {
                    if (mounted) _toast('Erro ao enviar pedido. Tenta de novo.', error: true);
                  }
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
//  HEADER
// ═══════════════════════════════════════════════════════════════════════════

class _Header extends ConsumerWidget {
  const _Header({required this.cartCount, required this.onCartTap});
  final int cartCount;
  final VoidCallback onCartTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ox = context.ox;
    return Container(
      color: ox.scaffold,
      padding: EdgeInsets.only(
        top: MediaQuery.of(context).padding.top + 14,
        left: 20, right: 20, bottom: 14,
      ),
      child: Row(
        children: [
          // Brand badge
          Container(
            width: 38, height: 38,
            decoration: BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.circular(9),
            ),
            child: const Center(
              child: Text(
                'OX',
                style: TextStyle(
                  fontFamily: 'Inter', fontWeight: FontWeight.w800,
                  fontSize: 14, color: Colors.white, letterSpacing: -0.5,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          // Title block
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Workers Shopping',
                  style: TextStyle(
                    fontFamily: 'Inter', fontWeight: FontWeight.w800,
                    fontSize: 17, color: ox.textStrong, letterSpacing: -0.3,
                  ),
                ),
                Text(
                  'OX Field Services',
                  style: TextStyle(
                    fontFamily: 'Inter', fontWeight: FontWeight.w500,
                    fontSize: 10, color: AppColors.primary, letterSpacing: 0.8,
                  ),
                ),
              ],
            ),
          ),
          // Cart button
          Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(11),
              onTap: onCartTap,
              child: Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: cartCount > 0 ? AppColors.primary : ox.surface2,
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Icon(
                    LucideIcons.shoppingCart,
                    size: 20,
                    color: cartCount > 0 ? Colors.white : ox.textMuted,
                  ),
                ),
                if (cartCount > 0)
                  Positioned(
                    top: -5, right: -5,
                    child: Container(
                      width: 20, height: 20,
                      decoration: BoxDecoration(
                        color: const Color(0xFFFDD835),
                        shape: BoxShape.circle,
                        border: Border.all(color: ox.scaffold, width: 2),
                      ),
                      child: Center(
                        child: Text(
                          '$cartCount',
                          style: const TextStyle(
                            fontSize: 10, fontWeight: FontWeight.w800,
                            color: Color(0xFF111111),
                            fontFamily: 'Inter',
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
//  CATALOG TAB
// ═══════════════════════════════════════════════════════════════════════════

class _CatalogTab extends ConsumerStatefulWidget {
  const _CatalogTab({required this.searchCtrl, required this.onAdd});
  final TextEditingController searchCtrl;
  final void Function(_Product) onAdd;

  @override
  ConsumerState<_CatalogTab> createState() => _CatalogTabState();
}

class _CatalogTabState extends ConsumerState<_CatalogTab> {
  @override
  Widget build(BuildContext context) {
    final state = ref.watch(_shopProvider);
    final ox = context.ox;
    final filtered = state.filtered;

    return Column(
      children: [
        // ── Search + category chips ──────────────────────────────
        Container(
          color: ox.scaffold,
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
          child: Column(
            children: [
              // Search bar
              TextField(
                controller: widget.searchCtrl,
                textInputAction: TextInputAction.search,
                style: TextStyle(fontFamily: 'Inter', fontSize: 14, color: ox.textStrong),
                decoration: InputDecoration(
                  hintText: 'Pesquisar nome, marca, EAN ou ref…',
                  hintStyle: TextStyle(fontFamily: 'Inter', fontSize: 13, color: ox.textMuted),
                  prefixIcon: Icon(LucideIcons.search, size: 17, color: ox.textMuted),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                  filled: true,
                  fillColor: ox.surface2,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide.none,
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide(color: AppColors.primary, width: 1.5),
                  ),
                ),
                onChanged: (q) => ref.read(_shopProvider.notifier).setSearch(q),
              ),
              const SizedBox(height: 10),
              // Category chips
              SizedBox(
                height: 34,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: EdgeInsets.zero,
                  itemCount: _kCategories.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 6),
                  itemBuilder: (ctx, i) {
                    final cat = _kCategories[i];
                    final active = state.activeCategory == cat;
                    return Material(
                      color: active ? AppColors.primary : ox.surface2,
                      borderRadius: BorderRadius.circular(17),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(17),
                        onTap: () => ref.read(_shopProvider.notifier).setCategory(cat),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          decoration: active
                              ? null
                              : BoxDecoration(
                                  border: Border.all(color: ox.divider, width: 1),
                                  borderRadius: BorderRadius.circular(17),
                                ),
                          child: Center(
                            child: Text(
                              cat,
                              style: TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 12,
                                fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                                color: active ? Colors.white : ox.textMuted,
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 10),
            ],
          ),
        ),
        // ── Results bar ──────────────────────────────────────────
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 2, 16, 8),
          child: Row(
            children: [
              Text(
                '${filtered.length} produto${filtered.length != 1 ? 's' : ''}',
                style: TextStyle(
                  fontFamily: 'Inter', fontSize: 11, fontWeight: FontWeight.w600,
                  color: ox.textMuted, letterSpacing: 0.3,
                ),
              ),
            ],
          ),
        ),
        // ── Grid ─────────────────────────────────────────────────
        Expanded(
          child: filtered.isEmpty
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(LucideIcons.packageSearch, size: 48, color: ox.textMuted),
                      const SizedBox(height: 12),
                      Text(
                        'Nenhum produto encontrado',
                        style: TextStyle(fontFamily: 'Inter', color: ox.textMuted, fontSize: 14),
                      ),
                    ],
                  ),
                )
              : GridView.builder(
                  padding: EdgeInsets.fromLTRB(12, 0, 12, kMainShellBottomChrome + 12),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    childAspectRatio: 0.60,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                  ),
                  itemCount: filtered.length,
                  itemBuilder: (_, i) => _ProductCard(
                    product: filtered[i],
                    onAdd: () => widget.onAdd(filtered[i]),
                  ),
                ),
        ),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
//  PRODUCT CARD
// ═══════════════════════════════════════════════════════════════════════════

class _ProductCard extends ConsumerWidget {
  const _ProductCard({required this.product, required this.onAdd});
  final _Product product;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(_shopProvider);
    final qty = state.quantities[product.id] ?? 1;
    final ox = context.ox;

    final (badgeLabel, badgeBg, badgeFg) = switch (product.status) {
      _ProductStatus.available => ('Disponível', AppColors.success, Colors.white),
      _ProductStatus.promo => ('PROMO', const Color(0xFFFF6F00), Colors.white),
      _ProductStatus.team => ('Equipa', const Color(0xFFFDD835), const Color(0xFF111111)),
    };

    return Material(
      color: ox.surface,
      borderRadius: BorderRadius.circular(14),
      clipBehavior: Clip.antiAlias,
      elevation: 0,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ── Image area ──────────────────────────────────────────
          SizedBox(
            height: 130,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Container(color: Colors.white),
                if (product.imageUrl != null)
                  CachedNetworkImage(
                    imageUrl: product.imageUrl!,
                    fit: BoxFit.contain,
                    placeholder: (_, __) => Container(
                      color: const Color(0xFFF0F0F0),
                      child: const Center(
                        child: SizedBox(
                          width: 22, height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    ),
                    errorWidget: (_, __, ___) => Container(
                      color: const Color(0xFFF5F5F5),
                      child: Icon(LucideIcons.wrench, size: 36, color: Colors.grey[400]),
                    ),
                  )
                else
                  Container(
                    color: const Color(0xFFF5F5F5),
                    child: Icon(LucideIcons.wrench, size: 36, color: Colors.grey[400]),
                  ),
                // Status badge
                Positioned(
                  top: 8, left: 8,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                    decoration: BoxDecoration(
                      color: badgeBg.withValues(alpha: 0.92),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      badgeLabel,
                      style: TextStyle(
                        fontSize: 9, fontWeight: FontWeight.w700,
                        color: badgeFg, fontFamily: 'Inter', letterSpacing: 0.5,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          // ── Body ────────────────────────────────────────────────
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Category pill
                  Text(
                    '${product.category} · ${product.subcategory}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: 'Inter', fontSize: 9.5, fontWeight: FontWeight.w600,
                      color: AppColors.primary, letterSpacing: 0.3,
                    ),
                  ),
                  const SizedBox(height: 3),
                  // Name
                  Text(
                    product.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: 'Inter', fontSize: 12.5, fontWeight: FontWeight.w700,
                      color: ox.textStrong, height: 1.25,
                    ),
                  ),
                  const Spacer(),
                  // Price row
                  Row(
                    children: [
                      Text(
                        product.displayPrice,
                        style: TextStyle(
                          fontFamily: 'Inter', fontSize: 16, fontWeight: FontWeight.w800,
                          color: product.isPromo ? const Color(0xFFFF6F00) : ox.textStrong,
                          letterSpacing: -0.3,
                        ),
                      ),
                      if (!product.isPromo) ...[
                        const SizedBox(width: 4),
                        Text(
                          'unit',
                          style: TextStyle(fontFamily: 'Inter', fontSize: 9, color: ox.textMuted),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 6),
                  // Qty stepper
                  Row(
                    children: [
                      Text(
                        'Qtd:',
                        style: TextStyle(fontFamily: 'Inter', fontSize: 11, color: ox.textMuted),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: _QtyStepper(
                          qty: qty,
                          onDecrement: () => ref.read(_shopProvider.notifier).decrement(product.id),
                          onIncrement: () => ref.read(_shopProvider.notifier).increment(product.id),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 7),
                  // Add to cart button
                  SizedBox(
                    width: double.infinity,
                    height: 34,
                    child: ElevatedButton.icon(
                      onPressed: onAdd,
                      icon: const Icon(LucideIcons.shoppingCart, size: 13),
                      label: const Text(
                        'Adicionar',
                        style: TextStyle(
                          fontFamily: 'Inter', fontWeight: FontWeight.w700, fontSize: 12,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Qty stepper ─────────────────────────────────────────────────────────

class _QtyStepper extends StatelessWidget {
  const _QtyStepper({required this.qty, required this.onDecrement, required this.onIncrement});
  final int qty;
  final VoidCallback onDecrement;
  final VoidCallback onIncrement;

  @override
  Widget build(BuildContext context) {
    final ox = context.ox;
    return Container(
      height: 28,
      decoration: BoxDecoration(
        color: ox.surface2,
        borderRadius: BorderRadius.circular(7),
        border: Border.all(color: ox.divider, width: 1),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _StepBtn(icon: LucideIcons.minus, onTap: onDecrement),
          Text(
            '$qty',
            style: TextStyle(
              fontFamily: 'Inter', fontWeight: FontWeight.w700,
              fontSize: 13, color: ox.textStrong,
            ),
          ),
          _StepBtn(icon: LucideIcons.plus, onTap: onIncrement),
        ],
      ),
    );
  }
}

class _StepBtn extends StatelessWidget {
  const _StepBtn({required this.icon, required this.onTap});
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(6),
        onTap: () {
          HapticFeedback.lightImpact();
          onTap();
        },
        child: SizedBox(
          width: 28, height: 28,
          child: Icon(icon, size: 13, color: context.ox.textMuted),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
//  ORDERS TAB
// ═══════════════════════════════════════════════════════════════════════════

class _OrdersTab extends ConsumerWidget {
  const _OrdersTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(toolRequisitionsProvider);
    final ox = context.ox;

    return async.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(
        child: Text(
          'Erro ao carregar pedidos',
          style: TextStyle(fontFamily: 'Inter', color: ox.textMuted),
        ),
      ),
      data: (orders) {
        if (orders.isEmpty) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(LucideIcons.packageOpen, size: 52, color: ox.textMuted.withValues(alpha: 0.5)),
                const SizedBox(height: 14),
                Text(
                  'Nenhum pedido ainda',
                  style: TextStyle(
                    fontFamily: 'Inter', fontWeight: FontWeight.w700,
                    fontSize: 16, color: ox.textStrong,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Adicione produtos ao carrinho\ne envie para aprovação.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontFamily: 'Inter', fontSize: 13, color: ox.textMuted, height: 1.5),
                ),
              ],
            ),
          );
        }
        return RefreshIndicator(
          onRefresh: () => ref.read(toolRequisitionsProvider.notifier).refresh(),
          color: AppColors.primary,
          child: ListView.separated(
            padding: EdgeInsets.fromLTRB(16, 16, 16, kMainShellBottomChrome + 16),
            itemCount: orders.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (_, i) => _OrderCard(order: orders[i]),
          ),
        );
      },
    );
  }
}

class _OrderCard extends StatelessWidget {
  const _OrderCard({required this.order});
  final ToolRequisitionModel order;

  Color _statusColor(String status) {
    switch (status) {
      case 'APPROVED': return AppColors.success;
      case 'REJECTED': return AppColors.error;
      case 'DELIVERED': return AppColors.primary;
      default: return const Color(0xFFF59E0B);
    }
  }

  String _statusLabel(String status) {
    switch (status) {
      case 'PENDING_APPROVAL': return 'Aguardando';
      case 'APPROVED': return 'Aprovado';
      case 'REJECTED': return 'Rejeitado';
      case 'DELIVERED': return 'Entregue';
      default: return status;
    }
  }

  IconData _statusIcon(String status) {
    switch (status) {
      case 'APPROVED': return LucideIcons.checkCircle;
      case 'REJECTED': return LucideIcons.xCircle;
      case 'DELIVERED': return LucideIcons.packageCheck;
      default: return LucideIcons.clock;
    }
  }

  @override
  Widget build(BuildContext context) {
    final ox = context.ox;
    final d = order.createdAt;
    final dateStr =
        '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}  ${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
    final shortId = order.id.length > 8 ? order.id.substring(0, 8).toUpperCase() : order.id.toUpperCase();
    final statusColor = _statusColor(order.status);

    return Container(
      decoration: BoxDecoration(
        color: ox.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: statusColor.withValues(alpha: 0.25),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(7),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(_statusIcon(order.status), size: 16, color: statusColor),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'PED-$shortId',
                        style: TextStyle(
                          fontFamily: 'Inter', fontWeight: FontWeight.w700,
                          fontSize: 13, color: ox.textStrong,
                        ),
                      ),
                      Text(
                        dateStr,
                        style: TextStyle(fontFamily: 'Inter', fontSize: 11, color: ox.textMuted),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    _statusLabel(order.status),
                    style: TextStyle(
                      fontFamily: 'Inter', fontSize: 11, fontWeight: FontWeight.w700,
                      color: statusColor,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Divider(height: 1, color: ox.divider),
          // Items
          ...order.items.map((item) {
            final catalogProduct = _kProducts.where((p) => p.code == item.productCode).firstOrNull;
            return Padding(
              padding: const EdgeInsets.fromLTRB(14, 9, 14, 0),
              child: Row(
                children: [
                  Container(
                    width: 38, height: 38,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(7),
                      border: Border.all(color: const Color(0xFFE5E5E5)),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: catalogProduct?.imageUrl != null
                        ? CachedNetworkImage(
                            imageUrl: catalogProduct!.imageUrl!,
                            fit: BoxFit.contain,
                            errorWidget: (_, __, ___) =>
                                Icon(LucideIcons.wrench, size: 18, color: Colors.grey[400]),
                          )
                        : Icon(LucideIcons.wrench, size: 18, color: Colors.grey[400]),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      item.productName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'Inter', fontSize: 12, fontWeight: FontWeight.w500,
                        color: ox.textStrong,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${item.quantity}×',
                    style: TextStyle(fontFamily: 'Inter', fontSize: 11, color: ox.textMuted),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    item.unitPrice == 0
                        ? 'PROMO'
                        : '€${item.lineTotal.toStringAsFixed(2).replaceAll('.', ',')}',
                    style: TextStyle(
                      fontFamily: 'Inter', fontSize: 12, fontWeight: FontWeight.w700,
                      color: item.unitPrice == 0 ? const Color(0xFFFF6F00) : AppColors.primary,
                    ),
                  ),
                ],
              ),
            );
          }),
          // Total
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
            child: Row(
              children: [
                Text('Total:', style: TextStyle(fontFamily: 'Inter', fontSize: 12, color: ox.textMuted)),
                const SizedBox(width: 6),
                Text(
                  '€${order.total.toStringAsFixed(2).replaceAll('.', ',')}',
                  style: TextStyle(
                    fontFamily: 'Inter', fontSize: 15, fontWeight: FontWeight.w800,
                    color: ox.textStrong,
                  ),
                ),
                if (order.notes != null) ...[
                  const Spacer(),
                  Icon(LucideIcons.messageSquare, size: 13, color: ox.textMuted),
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      order.notes!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontFamily: 'Inter', fontSize: 11, color: ox.textMuted),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
//  CART SHEET
// ═══════════════════════════════════════════════════════════════════════════

class _CartSheet extends ConsumerWidget {
  const _CartSheet({required this.onClose, required this.onOrder});
  final VoidCallback onClose;
  final Future<void> Function() onOrder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(_shopProvider);
    final ox = context.ox;
    final bottomPadding = MediaQuery.of(context).padding.bottom;

    return Container(
      height: MediaQuery.of(context).size.height * 0.72,
      decoration: BoxDecoration(
        color: ox.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.25),
            blurRadius: 32,
            offset: const Offset(0, -8),
          ),
        ],
      ),
      child: Column(
        children: [
          // Handle
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Container(
              width: 36, height: 4,
              decoration: BoxDecoration(
                color: ox.surface3,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          // Header
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 16, 12),
            child: Row(
              children: [
                Icon(LucideIcons.shoppingCart, size: 20, color: AppColors.primary),
                const SizedBox(width: 10),
                Text(
                  'Carrinho',
                  style: TextStyle(
                    fontFamily: 'Inter', fontWeight: FontWeight.w800,
                    fontSize: 18, color: ox.textStrong,
                  ),
                ),
                if (state.cart.isNotEmpty) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '${state.cartCount} item${state.cartCount != 1 ? 's' : ''}',
                      style: const TextStyle(
                        fontFamily: 'Inter', fontSize: 11,
                        fontWeight: FontWeight.w700, color: AppColors.primary,
                      ),
                    ),
                  ),
                ],
                const Spacer(),
                IconButton(
                  onPressed: onClose,
                  icon: Icon(LucideIcons.x, size: 20, color: ox.textMuted),
                  style: IconButton.styleFrom(
                    backgroundColor: ox.surface2,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    padding: const EdgeInsets.all(6),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                ),
              ],
            ),
          ),
          Divider(height: 1, color: ox.divider),
          // Items
          Expanded(
            child: state.cart.isEmpty
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          LucideIcons.shoppingCart,
                          size: 48, color: ox.textMuted.withValues(alpha: 0.4),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'O carrinho está vazio',
                          style: TextStyle(
                            fontFamily: 'Inter', fontSize: 14,
                            fontWeight: FontWeight.w500, color: ox.textMuted,
                          ),
                        ),
                      ],
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                    itemCount: state.cart.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (_, i) {
                      final item = state.cart[i];
                      return _CartItemTile(
                        item: item,
                        onRemove: () =>
                            ref.read(_shopProvider.notifier).removeFromCart(item.product.id),
                      );
                    },
                  ),
          ),
          // Footer
          if (state.cart.isNotEmpty) ...[
            Divider(height: 1, color: ox.divider),
            Padding(
              padding: EdgeInsets.fromLTRB(20, 14, 20, 14 + bottomPadding + kMainShellBottomChrome),
              child: Column(
                children: [
                  // Total row
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'TOTAL ESTIMADO',
                        style: TextStyle(
                          fontFamily: 'Inter', fontSize: 11, fontWeight: FontWeight.w600,
                          color: ox.textMuted, letterSpacing: 1,
                        ),
                      ),
                      Text(
                        '€${state.cartTotal.toStringAsFixed(2).replaceAll('.', ',')}',
                        style: TextStyle(
                          fontFamily: 'Inter', fontSize: 24, fontWeight: FontWeight.w800,
                          color: ox.textStrong, letterSpacing: -0.5,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  // CTA button
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton.icon(
                      onPressed: onOrder,
                      icon: const Icon(LucideIcons.send, size: 16),
                      label: const Text(
                        'Enviar para aprovação',
                        style: TextStyle(
                          fontFamily: 'Inter', fontWeight: FontWeight.w700, fontSize: 15,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _CartItemTile extends StatelessWidget {
  const _CartItemTile({required this.item, required this.onRemove});
  final _CartItem item;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final ox = context.ox;
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: ox.surface2,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          // Thumbnail
          Container(
            width: 44, height: 44,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFFE5E5E5)),
            ),
            clipBehavior: Clip.antiAlias,
            child: item.product.imageUrl != null
                ? CachedNetworkImage(
                    imageUrl: item.product.imageUrl!,
                    fit: BoxFit.contain,
                    errorWidget: (_, __, ___) =>
                        Icon(LucideIcons.wrench, size: 20, color: Colors.grey[400]),
                  )
                : Icon(LucideIcons.wrench, size: 20, color: Colors.grey[400]),
          ),
          const SizedBox(width: 10),
          // Name + qty
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.product.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: 'Inter', fontSize: 12, fontWeight: FontWeight.w600,
                    color: ox.textStrong, height: 1.3,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${item.qty}× ${item.product.isPromo ? 'PROMO' : item.product.displayPrice}',
                  style: TextStyle(fontFamily: 'Inter', fontSize: 11, color: ox.textMuted),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          // Price
          Text(
            item.product.isPromo
                ? 'PROMO'
                : '€${item.lineTotal.toStringAsFixed(2).replaceAll('.', ',')}',
            style: TextStyle(
              fontFamily: 'Inter', fontSize: 13, fontWeight: FontWeight.w800,
              color: item.product.isPromo ? const Color(0xFFFF6F00) : AppColors.primary,
            ),
          ),
          const SizedBox(width: 8),
          // Remove
          Material(
            color: AppColors.error.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(6),
            child: InkWell(
              borderRadius: BorderRadius.circular(6),
              onTap: onRemove,
              child: const SizedBox(
                width: 26, height: 26,
                child: Icon(LucideIcons.x, size: 13, color: AppColors.error),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
