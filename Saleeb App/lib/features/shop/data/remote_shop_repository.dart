import 'package:dio/dio.dart';
import 'package:saleeb_app/core/error/failures.dart';
import 'package:saleeb_app/core/network/api_error.dart';
import 'package:saleeb_app/core/performance/paging.dart';
import 'package:saleeb_app/core/result/result.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';
import 'package:saleeb_app/features/shop/domain/shop_core.dart';
import 'package:saleeb_app/features/shop/domain/shop_repository.dart';

/// Shop + wallet against `api/v1/families/{familyId}/shop/*`.
///
/// Pricing, balance, stock and idempotency are decided by the SERVER; the
/// client never recomputes a price it will be charged. What the API does not
/// model (banners, per-family currency/branding config, reversals, audit log,
/// unlimited stock, order states approved/ready, editing a category or offer)
/// returns [ApiUnsupportedFailure]; it is never answered with local data.
class RemoteShopRepository implements ShopRepository {
  RemoteShopRepository(this._dio, {DateTime Function()? now}) : _now = now ?? DateTime.now;

  final Dio _dio;
  final DateTime Function() _now;

  String _base(String familyId) => 'families/$familyId/shop';

  Failure _fail(Object e) => apiFailure(
    e,
    business: (api) => switch (api.code) {
      'out_of_stock' => const ValidationFailure('shop.err.stock'),
      'insufficient_balance' => const ValidationFailure('shop.err.balance'),
      'idempotency_mismatch' || 'idempotency_key_required' => const ValidationFailure('shop.err.key'),
      'category_in_use' => const ValidationFailure('shop.err.categoryInUse'),
      'invalid_transition' => const ValidationFailure('shop.err.badTransition'),
      _ => null,
    },
  );

  Future<Result<T>> _run<T>(Future<T> Function() body) async {
    try {
      return Result.ok(await body());
    } on _Local catch (e) {
      return Result.err(e.failure);
    } on Object catch (e) {
      return Result.err(_fail(e));
    }
  }


  // ------------------------------------------------------------------ http
  Future<List<Map<String, dynamic>>> _pagedAll(String path, {Map<String, dynamic>? query}) async {
    final out = <Map<String, dynamic>>[];
    for (var page = 1; page <= 50; page++) {
      final res = await _dio.get<Map<String, dynamic>>(path, queryParameters: {...?query, 'page': page, 'pageSize': 100});
      final d = res.data!;
      out.addAll(((d['items'] as List?) ?? const []).map((e) => (e as Map).cast<String, dynamic>()));
      if (d['hasNext'] != true) break;
    }
    return out;
  }

  // --------------------------------------------------------------- mapping
  static DateTime _dt(Object? v) => DateTime.tryParse('$v')?.toUtc() ?? DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);

  static ProductStatus _productStatus(String? s) => switch (s) {
    'active' => ProductStatus.active,
    'hidden' => ProductStatus.hidden,
    'archived' => ProductStatus.archived,
    'out_of_stock' => ProductStatus.outOfStock,
    _ => ProductStatus.draft,
  };

  static String _productStatusOut(ProductStatus s) => switch (s) {
    ProductStatus.active || ProductStatus.outOfStock => 'active',
    ProductStatus.hidden => 'hidden',
    ProductStatus.archived => 'archived',
    ProductStatus.draft => 'hidden',
  };

  /// The API's `price` is what a student pays now; `originalPrice` is set only
  /// while an offer discounts it.
  static ShopProduct productFrom(Map<String, dynamic> j, String familyId) => ShopProduct(
    id: '${j['id']}',
    familyId: familyId,
    nameAr: '${j['nameAr'] ?? ''}',
    nameEn: '${j['nameEn'] ?? ''}',
    descAr: '${j['description'] ?? ''}',
    descEn: '${j['descriptionEn'] ?? j['description'] ?? ''}',
    images: [if ((j['image'] as String?)?.isNotEmpty ?? false) j['image'] as String],
    categoryId: '${j['categoryId'] ?? ''}',
    price: ((j['originalPrice'] ?? j['price']) as num).toInt(),
    quantity: (j['stock'] as num).toInt(),
    status: _productStatus(j['status'] as String?),
  );

  static PriceQuote quoteFrom(Map<String, dynamic> j, ShopProduct p, List<ShopOffer> offers, DateTime now) {
    final unit = (j['price'] as num).toInt();
    final regular = p.price;
    final offer = unit < regular ? offers.where((o) => o.appliesTo(p) && o.activeAt(now)).firstOrNull : null;
    return PriceQuote(unit: unit, regular: regular, offer: offer);
  }

  static ShopOffer offerFrom(Map<String, dynamic> j, String familyId, {String productName = ''}) {
    final pct = (j['discountPercent'] as num?)?.toInt() ?? 0;
    final fixed = (j['discountedPrice'] as num?)?.toInt();
    final isCat = j['productId'] == null;
    final label = fixed != null ? '$fixed' : '$pct%';
    final titleAr = '${j['titleAr'] ?? ''}';
    final titleEn = '${j['titleEn'] ?? ''}';
    final status = '${j['status'] ?? (j['published'] == true ? 'active' : 'draft')}';
    return ShopOffer(
      id: '${j['id']}',
      familyId: familyId,
      titleAr: titleAr.isNotEmpty ? titleAr : (productName.isEmpty ? 'خصم $label' : '$productName: خصم $label'),
      titleEn: titleEn.isNotEmpty ? titleEn : (productName.isEmpty ? '$label off' : '$productName: $label off'),
      descAr: '${j['descAr'] ?? ''}',
      descEn: '${j['descEn'] ?? ''}',
      target: isCat ? OfferTarget.category : OfferTarget.product,
      targetId: '${isCat ? j['categoryId'] : j['productId']}',
      image: j['image'] as String?,
      discountPercent: fixed != null ? null : pct,
      discountedPrice: fixed,
      start: _dt(j['startsAt']),
      end: _dt(j['endsAt']),
      gradeIds: [for (final g in (j['gradeIds'] as List? ?? const [])) '$g'],
      // The API reports the derived status; the stored half is what the manager chose.
      stored: switch (status) {
        'draft' => OfferStatus.draft,
        'disabled' => OfferStatus.disabled,
        'archived' => OfferStatus.archived,
        _ => OfferStatus.active,
      },
      maxPerUser: (j['maxPerUser'] as num?)?.toInt(),
      limit: (j['limit'] as num?)?.toInt(),
      sold: (j['sold'] as num?)?.toInt() ?? 0,
      showOnDashboard: j['showOnDashboard'] != false,
    );
  }

  static OrderStatus _orderStatus(String? s) => switch (s) {
    'approved' => OrderStatus.approved,
    'ready' => OrderStatus.ready,
    'completed' => OrderStatus.completed,
    'cancelled' => OrderStatus.cancelled,
    'rejected' || 'refunded' => OrderStatus.rejected,
    'expired' => OrderStatus.expired,
    _ => OrderStatus.pending,
  };

  static ShopOrder orderFrom(Map<String, dynamic> j, String familyId) => ShopOrder(
    id: '${j['id']}',
    familyId: familyId,
    studentId: '${j['studentId']}',
    productId: '${j['productId']}',
    productNameAr: '${j['productName'] ?? ''}',
    productNameEn: '${j['productName'] ?? ''}',
    qty: (j['qty'] as num).toInt(),
    unitPrice: (j['unitPrice'] as num).toInt(),
    total: (j['total'] as num).toInt(),
    createdAt: _dt(j['createdAt']),
    status: _orderStatus(j['status'] as String?),
    note: '${j['note'] ?? ''}',
    noteEn: '${j['noteEn'] ?? ''}',
  );

  static TxType _txType(String? t) => switch (t) {
    'distribution' => TxType.distribution,
    'purchase' => TxType.purchase,
    'refund' => TxType.refund,
    'reversal' => TxType.reversal,
    _ => TxType.adjustment,
  };

  Future<FamilyShopConfig> _cfg(String fam) async => FamilyShopConfig.fromJson({'familyId': fam, ...(await _dio.get<Map<String, dynamic>>('${_base(fam)}/config')).data!});

  String _family(AppUser u) => u.familyId ?? '';

  Result<String> _studentFamily(AppUser u) {
    if (!u.isStudent) return const Result.err(UnauthorizedFailure());
    final f = _family(u);
    return f.isEmpty ? const Result.err(NotFoundFailure('family')) : Result.ok(f);
  }

  // ----------------------------------------------------------- student side
  Future<List<ShopOffer>> _offers(String fam, Map<String, String> names) async {
    final rows = await _pagedAll('${_base(fam)}/offers');
    return [for (final o in rows) offerFrom(o, fam, productName: o['productId'] == null ? '' : (names['${o['productId']}'] ?? ''))];
  }

  Future<int> _balance(String fam) async => ((await _dio.get<Map<String, dynamic>>('${_base(fam)}/me/wallet')).data!['balance'] as num).toInt();

  @override
  Future<Result<ShopHome>> home(AppUser user) async {
    final f = _studentFamily(user);
    if (f.isErr) return Result.err(f.failureOrNull!);
    final fam = f.valueOrNull!;
    return _run(() async {
      final cats = (await _dio.get<List<dynamic>>('${_base(fam)}/categories')).data!;
      final rows = await _pagedAll('${_base(fam)}/products');
      final products = [for (final r in rows) productFrom(r, fam)];
      final offers = await _offers(fam, {for (final p in products) p.id: p.nameAr});
      final now = _now().toUtc();
      final quotes = {for (var i = 0; i < rows.length; i++) products[i].id: quoteFrom(rows[i], products[i], offers, now)};
      return ShopHome(
        config: await _cfg(fam),
        categories: [for (final c in cats) _category(c as Map, fam)],
        products: products,
        quotes: quotes,
        balance: await _balance(fam),
        offers: [for (final o in offers) if (o.activeAt(now)) o],
        banners: BannerResolver.views(
          [for (final b in (await _dio.get<List<dynamic>>('${_base(fam)}/banners/live')).data!) CategoryBanner.fromJson({...(b as Map).cast<String, dynamic>(), 'familyId': fam})],
          products,
          quotes,
          now,
          fam,
        ),
      );
    });
  }

  static ShopCategory _category(Map c, String fam) => ShopCategory(id: '${c['id']}', familyId: fam, nameAr: '${c['nameAr']}', nameEn: '${c['nameEn']}', order: (c['order'] as num?)?.toInt() ?? 0);

  @override
  Future<Result<ShopProductView>> product(AppUser user, String productId) async {
    final f = _studentFamily(user);
    if (f.isErr) return Result.err(f.failureOrNull!);
    final fam = f.valueOrNull!;
    return _run(() async {
      final rows = await _pagedAll('${_base(fam)}/products');
      final row = rows.where((r) => '${r['id']}' == productId).firstOrNull;
      if (row == null) throw DioException(requestOptions: RequestOptions(path: 'product'), response: Response(requestOptions: RequestOptions(path: 'product'), statusCode: 404));
      final p = productFrom(row, fam);
      final cats = (await _dio.get<List<dynamic>>('${_base(fam)}/categories')).data!;
      final offers = await _offers(fam, {p.id: p.nameAr});
      return ShopProductView(
        config: await _cfg(fam),
        product: p,
        quote: quoteFrom(row, p, offers, _now().toUtc()),
        balance: await _balance(fam),
        category: [for (final c in cats) _category(c as Map, fam)].where((c) => c.id == p.categoryId).firstOrNull,
      );
    });
  }

  @override
  Future<Result<PurchaseReceipt>> purchase(AppUser user, {required String productId, required int qty, required String key}) async {
    final f = _studentFamily(user);
    if (f.isErr) return Result.err(f.failureOrNull!);
    if (qty < 1 || qty > maxShopQuantity) return const Result.err(ValidationFailure('shop.err.qty'));
    if (key.isEmpty || key.length > 64) return const Result.err(ValidationFailure('shop.err.key'));
    final fam = f.valueOrNull!;
    return _run(() async {
      final res = await _dio.post<Map<String, dynamic>>(
        '${_base(fam)}/me/orders',
        data: {'productId': productId, 'qty': qty},
        options: Options(headers: {'Idempotency-Key': key}),
      );
      final d = res.data!;
      return PurchaseReceipt(order: orderFrom((d['order'] as Map).cast(), fam), newBalance: (d['newBalance'] as num).toInt(), config: await _cfg(fam));
    });
  }

  @override
  Future<Result<WalletView>> wallet(AppUser user, {String? studentId}) async {
    final f = _studentFamily(user);
    if (f.isErr) return Result.err(f.failureOrNull!);
    final fam = f.valueOrNull!;
    return _run(() async {
      final w = (await _dio.get<Map<String, dynamic>>('${_base(fam)}/me/wallet')).data!;
      final rows = await _pagedAll('${_base(fam)}/me/wallet/transactions');
      var running = (w['balance'] as num).toInt(); // rows are newest first
      final txs = <CurrencyTransaction>[];
      for (final r in rows) {
        final amount = (r['amount'] as num).toInt();
        txs.add(
          CurrencyTransaction(
            id: '${r['id']}',
            familyId: fam,
            studentId: user.id,
            amount: amount,
            type: _txType(r['type'] as String?),
            reason: '${r['note'] ?? ''}',
            reasonEn: '${r['noteEn'] ?? ''}',
            issuerId: '',
            issuerRole: '',
            at: _dt(r['createdAt']),
            previousBalance: running - amount,
            newBalance: running,
          ),
        );
        running -= amount;
      }
      return WalletView(config: await _cfg(fam), balance: (w['balance'] as num).toInt(), earned: (w['earned'] as num).toInt(), spent: (w['spent'] as num).toInt(), transactions: txs);
    });
  }

  @override
  Future<Result<List<ShopOrder>>> myOrders(AppUser user) async {
    final f = _studentFamily(user);
    if (f.isErr) return Result.err(f.failureOrNull!);
    final fam = f.valueOrNull!;
    return _run(() async => [for (final o in await _pagedAll('${_base(fam)}/orders')) orderFrom(o, fam)]);
  }

  @override
  Future<Result<PageResult<ShopOrder>>> myOrdersPage(AppUser user, PageRequest request) async {
    final f = _studentFamily(user);
    if (f.isErr) return Result.err(f.failureOrNull!);
    final fam = f.valueOrNull!;
    return _run(() async {
      final d = (await _dio.get<Map<String, dynamic>>('${_base(fam)}/orders', queryParameters: {'page': request.page, 'pageSize': request.size})).data!;
      return PageResult<ShopOrder>(
        [for (final o in (d['items'] as List)) orderFrom((o as Map).cast(), fam)],
        hasMore: d['hasNext'] == true,
        nextCursor: d['hasNext'] == true ? '${request.page + 1}' : null,
        total: (d['totalCount'] as num?)?.toInt(),
      );
    });
  }

  // The server refunds the currency and puts the stock back; only a pending order of the caller can be cancelled.
  @override
  Future<Result<List<ShopOrder>>> cancelMyOrder(AppUser user, String orderId) async {
    final f = _studentFamily(user);
    if (f.isErr) return Result.err(f.failureOrNull!);
    final fam = f.valueOrNull!;
    return _run(() async {
      await _dio.post<void>('${_base(fam)}/me/orders/$orderId/cancel');
      return [for (final o in await _pagedAll('${_base(fam)}/orders')) orderFrom(o, fam)];
    });
  }

  @override
  Future<Result<List<DashOffer>>> dashboardOffers(AppUser user) async {
    final f = _studentFamily(user);
    if (f.isErr) return Result.err(f.failureOrNull!);
    final fam = f.valueOrNull!;
    return _run(() async {
      final rows = await _pagedAll('${_base(fam)}/products');
      final products = [for (final r in rows) productFrom(r, fam)];
      final offers = await _offers(fam, {for (final p in products) p.id: p.nameAr});
      final now = _now().toUtc();
      final out = <DashOffer>[];
      final cfgNow = await _cfg(fam);
      for (final o in offers.where((o) => o.activeAt(now))) {
        final i = products.indexWhere((p) => p.id == o.targetId);
        if (i < 0) continue;
        out.add(DashOffer(offer: o, product: products[i], quote: quoteFrom(rows[i], products[i], offers, now), config: cfgNow));
      }
      return out;
    });
  }

  // -------------------------------------------------------------- management
  @override
  Future<Result<FamilyShopConfig>> config(AppUser actor, String familyId) => _run(() => _cfg(familyId));

  @override
  Future<Result<void>> saveConfig(AppUser actor, FamilyShopConfig config) => _run<void>(() async {
    final bad = config.validate();
    if (bad != null) throw _Local(ValidationFailure(bad));
    await _dio.put<void>('${_base(config.familyId)}/config', data: config.toJson());
  });

  @override
  Future<Result<List<ShopCategory>>> categories(AppUser actor, String familyId) => _run(() async {
    final d = (await _dio.get<List<dynamic>>('${_base(familyId)}/categories')).data!;
    return [for (final c in d) _category(c as Map, familyId)];
  });

  @override
  Future<Result<void>> saveCategory(AppUser actor, ShopCategory c) => _run<void>(() async {
    final body = {'nameAr': c.nameAr, 'nameEn': c.nameEn, 'order': c.order};
    if (c.id.isEmpty) {
      await _dio.post<void>('${_base(c.familyId)}/categories', data: body);
    } else {
      await _dio.put<void>('${_base(c.familyId)}/categories/${c.id}', data: body);
    }
  });

  @override
  Future<Result<void>> deleteCategory(AppUser actor, String familyId, String id) => _run(() async {
    await _dio.delete<void>('${_base(familyId)}/categories/$id');
  });

  @override
  Future<Result<List<ShopProduct>>> products(AppUser actor, String familyId) => _run(() async {
    return [for (final r in await _pagedAll('${_base(familyId)}/products')) productFrom(r, familyId)];
  });

  Map<String, dynamic> _productBody(ShopProduct p, {int? stock}) => {
    'nameAr': p.nameAr,
    'nameEn': p.nameEn.isEmpty ? p.nameAr : p.nameEn,
    'description': p.descAr.isNotEmpty ? p.descAr : p.descEn,
    if (p.descAr.isNotEmpty && p.descEn.isNotEmpty) 'descriptionEn': p.descEn,
    'image': p.images.isEmpty ? null : p.images.first,
    'price': p.price,
    'stock': stock ?? p.quantity ?? 0,
    'categoryId': p.categoryId.isEmpty ? null : p.categoryId,
    'status': _productStatusOut(p.status),
  };

  @override
  Future<Result<void>> saveProduct(AppUser actor, ShopProduct p) async {
    if (p.unlimited) return const Result.err(ValidationFailure('shop.err.unlimited'));
    return _run(() async {
      if (p.id.isEmpty) {
        await _dio.post<void>('${_base(p.familyId)}/products', data: _productBody(p));
      } else {
        await _dio.put<void>('${_base(p.familyId)}/products/${p.id}', data: _productBody(p));
      }
    });
  }

  @override
  Future<Result<void>> deleteProduct(AppUser actor, String familyId, String id) => _run(() async {
    await _dio.delete<void>('${_base(familyId)}/products/$id');
  });

  @override
  Future<Result<void>> adjustStock(AppUser actor, String familyId, String productId, int delta, {String note = ''}) => _run(() async {
    final rows = await _pagedAll('${_base(familyId)}/products');
    final row = rows.where((r) => '${r['id']}' == productId).firstOrNull;
    if (row == null) throw DioException(requestOptions: RequestOptions(path: 'product'), response: Response(requestOptions: RequestOptions(path: 'product'), statusCode: 404));
    final p = productFrom(row, familyId);
    final next = (p.quantity ?? 0) + delta;
    if (next < 0) throw const _Local(ValidationFailure('shop.err.stockBelowZero'));
    await _dio.put<void>('${_base(familyId)}/products/$productId', data: _productBody(p, stock: next)..['rowVersion'] = row['rowVersion']);
  });

  @override
  Future<Result<List<ShopOffer>>> offers(AppUser actor, String familyId) => _run(() async {
    final names = {for (final p in await _pagedAll('${_base(familyId)}/products')) '${p['id']}': '${p['nameAr']}'};
    return _offers(familyId, names);
  });

  @override
  Future<Result<List<CategoryBanner>>> banners(AppUser actor, String familyId) => _run(() async {
    final d = (await _dio.get<List<dynamic>>('${_base(familyId)}/banners')).data!;
    return [for (final b in d) CategoryBanner.fromJson({...(b as Map).cast<String, dynamic>(), 'familyId': familyId})];
  });

  Map<String, dynamic> _bannerBody(CategoryBanner b) => {
    ...b.toJson(),
    'start': b.start?.toUtc().toIso8601String(),
    'end': b.end?.toUtc().toIso8601String(),
  };

  @override
  Future<Result<void>> saveBanner(AppUser actor, CategoryBanner banner) => _run<void>(() async {
    final bad = banner.validate();
    if (bad != null) throw _Local(ValidationFailure(bad));
    if (banner.id.isEmpty) {
      await _dio.post<void>('${_base(banner.familyId)}/banners', data: _bannerBody(banner));
    } else {
      await _dio.put<void>('${_base(banner.familyId)}/banners/${banner.id}', data: _bannerBody(banner));
    }
  });

  @override
  Future<Result<void>> setBannerStatus(AppUser actor, String familyId, String id, BannerStatus status) => _run<void>(() async {
    await _dio.post<void>('${_base(familyId)}/banners/$id/status', data: {'status': status.name});
  });

  @override
  Future<Result<void>> deleteBanner(AppUser actor, String familyId, String id) => _run<void>(() async {
    await _dio.delete<void>('${_base(familyId)}/banners/$id');
  });

  @override
  Future<Result<void>> reorderBanners(AppUser actor, String familyId, List<String> ids) => _run<void>(() async {
    await _dio.put<void>('${_base(familyId)}/banners/order', data: ids);
  });

  /// The products a banner would show, resolved by the same rules the student home uses, from live catalog data.
  @override
  Future<Result<List<BannerItem>>> previewBanner(AppUser actor, CategoryBanner banner) => _run(() async {
    final fam = banner.familyId;
    final rows = await _pagedAll('${_base(fam)}/products');
    final products = [for (final r in rows) productFrom(r, fam)];
    final offers = await _offers(fam, {for (final p in products) p.id: p.nameAr});
    final now = _now().toUtc();
    final quotes = {for (var i = 0; i < rows.length; i++) products[i].id: quoteFrom(rows[i], products[i], offers, now)};
    return BannerResolver.items(banner, products, quotes);
  });

  static String _offerStored(OfferStatus s) => switch (s) {
    OfferStatus.draft => 'draft',
    OfferStatus.disabled => 'disabled',
    OfferStatus.archived => 'archived',
    _ => 'active',
  };

  @override
  Future<Result<void>> saveOffer(AppUser actor, ShopOffer o) => _run<void>(() async {
    final bad = o.validate();
    if (bad != null) throw _Local(ValidationFailure(bad));
    final body = {
      if (o.target == OfferTarget.product) 'productId': o.targetId else 'categoryId': o.targetId,
      'discountPercent': o.discountedPrice != null ? 0 : (o.discountPercent ?? 0),
      if (o.discountedPrice != null) 'discountedPrice': o.discountedPrice,
      'startsAt': o.start!.toUtc().toIso8601String(),
      'endsAt': o.end!.toUtc().toIso8601String(),
      'status': _offerStored(o.stored),
      'titleAr': o.titleAr,
      'titleEn': o.titleEn,
      'descAr': o.descAr,
      'descEn': o.descEn,
      'image': o.image,
      'gradeIds': o.gradeIds,
      'maxPerUser': o.maxPerUser,
      'limit': o.limit,
      'showOnDashboard': o.showOnDashboard,
    };
    if (o.id.isEmpty) {
      await _dio.post<void>('${_base(o.familyId)}/offers', data: body);
    } else {
      await _dio.put<void>('${_base(o.familyId)}/offers/${o.id}', data: body);
    }
  });

  @override
  Future<Result<void>> setOfferState(AppUser actor, String familyId, String offerId, OfferStatus stored) => _run<void>(() async {
    await _dio.post<void>('${_base(familyId)}/offers/$offerId/state', data: {'status': _offerStored(stored)});
  });

  @override
  Future<Result<void>> deleteOffer(AppUser actor, String familyId, String id) => _run(() async {
    await _dio.delete<void>('${_base(familyId)}/offers/$id');
  });

  @override
  Future<Result<List<ShopStudent>>> students(AppUser actor, String familyId) => _run(() async {
    final rows = await _pagedAll('students', query: {'familyId': familyId});
    return [
      for (final r in rows)
        ShopStudent(id: '${r['id']}', name: '${r['name']}', familyId: familyId, balance: (r['balance'] as num?)?.toInt() ?? 0, avatar: r['avatar'] as String?, className: '${r['className'] ?? ''}'),
    ];
  });

  @override
  Future<Result<CurrencyTransaction>> distribute(AppUser actor, {required String familyId, required String studentId, required int amount, required String reason, required String key}) async {
    final bad = WalletRules.validateDistribution(amount, reason);
    if (bad != null) return Result.err(ValidationFailure(bad));
    return _run(() async {
      final r = (await _dio.post<Map<String, dynamic>>('${_base(familyId)}/currency/distribute', data: {'studentId': studentId, 'amount': amount, 'note': reason})).data!;
      return CurrencyTransaction(
        id: '${r['id']}',
        familyId: familyId,
        studentId: studentId,
        amount: (r['amount'] as num).toInt(),
        type: _txType(r['type'] as String?),
        reason: '${r['note'] ?? reason}',
        reasonEn: '${r['noteEn'] ?? ''}',
        issuerId: actor.id,
        issuerRole: actor.role.id,
        at: _dt(r['createdAt']),
        previousBalance: 0,
        newBalance: 0,
      );
    });
  }

  @override
  Future<Result<CurrencyTransaction>> reverse(AppUser actor, {required String familyId, required String txId, required String reason}) => _run(() async {
    final d = (await _dio.post<Map<String, dynamic>>('${_base(familyId)}/currency/transactions/$txId/reverse', data: {'reason': reason})).data!;
    return _ledgerLine(d, familyId);
  });

  CurrencyTransaction _ledgerLine(Map<String, dynamic> r, String familyId) => CurrencyTransaction(
    id: '${r['id']}',
    familyId: familyId,
    studentId: '${r['studentId']}',
    amount: (r['amount'] as num).toInt(),
    type: _txType(r['type'] as String?),
    reason: '${r['note'] ?? ''}',
    reasonEn: '${r['noteEn'] ?? ''}',
    issuerId: '${r['issuerId'] ?? ''}',
    issuerRole: '${r['issuerRole'] ?? ''}',
    at: _dt(r['createdAt']),
    previousBalance: 0,
    newBalance: 0,
    refId: r['refId'] == null ? null : '${r['refId']}',
  );

  @override
  Future<Result<List<CurrencyTransaction>>> ledger(AppUser actor, String familyId, {LedgerFilter filter = const LedgerFilter()}) => _run(() async {
    final d = (await _dio.get<List<dynamic>>('${_base(familyId)}/currency/ledger', queryParameters: {
      if (filter.studentId != null) 'studentId': filter.studentId,
      if (filter.issuerId != null) 'issuerId': filter.issuerId,
      if (filter.type != null) 'type': filter.type!.name,
      if (filter.from != null) 'from': filter.from!.toUtc().toIso8601String(),
      if (filter.to != null) 'to': filter.to!.toUtc().toIso8601String(),
    })).data!;
    return [for (final r in d) _ledgerLine((r as Map).cast(), familyId)];
  });

  @override
  Future<Result<List<ShopOrder>>> orders(AppUser actor, String familyId, {OrderStatus? status}) => _run(() async {
    final apiStatus = switch (status) {
      null => null,
      OrderStatus.rejected => 'rejected',
      _ => status.name,
    };
    return [for (final o in await _pagedAll('${_base(familyId)}/orders', query: {'status': ?apiStatus})) orderFrom(o, familyId)];
  });

  @override
  Future<Result<void>> setOrderStatus(AppUser actor, String familyId, String orderId, OrderStatus status, {String note = ''}) async {
    final api = status.name;
    if (status == OrderStatus.pending) return Result.err(const ValidationFailure('shop.err.status'));
    return _run(() async {
      await _dio.post<void>('${_base(familyId)}/orders/$orderId/status', data: {'status': api, if (note.isNotEmpty) 'note': note});
    });
  }

  @override
  Future<Result<ShopStats>> stats(AppUser actor, String familyId) => _run(() async {
    final d = (await _dio.get<Map<String, dynamic>>('${_base(familyId)}/stats')).data!;
    List<(String, int)> top(Object? v) => [for (final e in (v as List? ?? const [])) ('${(e as Map)['name']}', (e['count'] as num).toInt())];
    int i(String k) => (d[k] as num).toInt();
    return ShopStats(
      totalProducts: i('totalProducts'),
      activeProducts: i('activeProducts'),
      outOfStock: i('outOfStock'),
      activeOffers: i('activeOffers'),
      totalOrders: i('totalOrders'),
      pendingOrders: i('pendingOrders'),
      completedOrders: i('completedOrders'),
      distributed: i('distributed'),
      spent: i('spent'),
      participants: i('participants'),
      topProducts: top(d['topProducts']),
      topCategories: top(d['topCategories']),
    );
  });

  @override
  Future<Result<List<ShopAuditLine>>> audit(AppUser actor, String familyId) => _run(() async {
    final d = (await _dio.get<List<dynamic>>('${_base(familyId)}/audit')).data!;
    return [for (final e in d) ShopAuditLine(at: _dt((e as Map)['at']), actor: '${e['actor']}', action: '${e['action']}', target: '${e['target']}', detail: '${e['detail']}')];
  });

  @override
  Future<Result<List<(String, String)>>> grades(AppUser actor, String familyId) => _run(() async {
    final d = (await _dio.get<List<dynamic>>('auth/grades')).data!;
    return [for (final g in d) ('${(g as Map)['id']}', '${g['name']}')];
  });
}

class _Local implements Exception {
  const _Local(this.failure);
  final Failure failure;
}
