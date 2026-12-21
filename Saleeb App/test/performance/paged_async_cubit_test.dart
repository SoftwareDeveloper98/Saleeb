import 'package:flutter_test/flutter_test.dart';
import 'package:saleeb_app/core/async/paged_async_cubit.dart';
import 'package:saleeb_app/core/performance/paging.dart';
import 'package:saleeb_app/core/result/result.dart';

class _C extends PagedAsyncCubit<int> {
  _C(this.all) : super(pageSize: 10);
  List<int> all;
  int calls = 0;
  @override
  Future<Result<PageResult<int>>> fetchPage(PageRequest r) =>
      MockPager.fetch<int>(all, r).then((x) {
        calls++;
        return x;
      });
  @override
  String idOf(int i) => '$i';
}

void main() {
  test('first page then load more appends without duplicates', () async {
    final c = _C(List.generate(35, (i) => i));
    await c.load();
    expect(c.state.data!.length, 10);
    expect(c.hasMore, true);
    await Future.wait([c.loadMore(), c.loadMore()]);
    expect(c.state.data!.length, 20);
    await c.loadMore();
    await c.loadMore();
    expect(c.state.data!.length, 35);
    expect(c.hasMore, false);
    expect(c.state.data!.toSet().length, 35);
    await c.close();
  });

  test('mutate-style refetch keeps scrolled depth', () async {
    final c = _C(List.generate(35, (i) => i));
    await c.load();
    await c.loadMore();
    final r = await c.fetch();
    expect(r.valueOrNull!.length, 20);
    await c.close();
  });
}
