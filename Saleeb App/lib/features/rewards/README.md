> The shop pages of this feature were superseded by `lib/features/shop` (see `SHOP_FAMILY.md`).

# Rewards / Shop (student side + product admin)

> **Status (2026-12-24): remote API backed.** `RemoteRewardsRepository` (`data/remote_rewards_repository.dart`) calls the authenticated API; rewards views are backed by shop products, wallet and gamification endpoints. Sections below mentioning mock seed files, local storage or **PROPOSED** endpoints are historical. See `Saleeb App/docs/API_INTEGRATION_STATUS.md`, `Saleeb App/docs/QA_TEST_PLAN.md` and `docs/RELEASE_SCALE_PLAN.md`.

> **Status legend** — ✅ implemented in this repository · 🟡 mock only (works, but data lives on the device) · 🧭 PROPOSED (not implemented anywhere; a contract suggestion for the future backend). No backend exists yet; every endpoint below is **PROPOSED**.

## 1. Overview

Points shop: list rewards, redeem with points and receive a QR coupon. Product and category admin lives in `shop_admin_page.dart` (also embedded in the dashboard). Orders approve/reject, stock and history are in `management/`.

**Implemented:** list (only enabled, non-archived), redeem (creates a pending order and debits points), confirm page, categories CRUD, product CRUD with granular guards `store.*`.  
**Planned / not implemented:** images upload, shipping/pickup workflow, stock reservation (🧭).

## 2. User flow

Shop → reward → Redeem → confirm page with coupon. Staff: Tools → Shop → items/categories/orders/history.

## 3. Architecture

Clean-architecture slice: `domain/` (entities + repository interface) → `data/` (mock implementation) → `presentation/` (cubits/pages). Dependencies are wired in `lib/app/injection_container.dart`.

```
lib/features/rewards/
  data/mock_rewards_repository.dart
  domain/entities/reward.dart
  domain/failures/reward_failures.dart
  domain/repositories/rewards_repository.dart
  domain/usecases/rewards_usecases.dart
  presentation/cubit/points_cubit.dart
  presentation/cubit/redeem_cubit.dart
  presentation/cubit/shop_cubit.dart
  presentation/pages/reward_confirm_page.dart
  presentation/pages/shop_admin_page.dart
  presentation/pages/shop_page.dart
```

## 4. Data models

`Reward` (adds `enabled`, `archived`, `visibleToStudents`), `ShopCategory`, `RedeemReceipt` (`domain/entities`).

## 5. JSON examples

Real seed record from `assets/mock/shop/rewards.json`:

```json
[
  {
    "id": "RW-01",
    "title": "باور بانك",
    "price": 100,
    "oldPrice": 130,
    "category": "devices",
    "image": "assets/images/saleeb/prod_powerbank.jpg",
    "stock": 12,
    "featured": true,
    "subtitle": "10000 mAh"
  }
]
```

Real seed record from `assets/mock/shop/shop_categories.json`:

```json
[
  {
    "id": "devices",
    "name": "أجهزة"
  }
]
```

## 6. Backend API contract (all PROPOSED)

Base path `/api/v1`, JSON bodies, `Authorization: Bearer <jwt>`, errors as `{ "error": { "code": "…", "messageKey": "…" } }` (the `messageKey` maps to an existing translation key).

| Method | Path | Purpose | Auth / permission |
|---|---|---|---|
| GET | `/shop/rewards` | visible rewards | signed-in |
| GET | `/shop/categories` | categories | signed-in |
| POST | `/shop/rewards/{id}/redeem` | redeem | student |
| GET | `/points/balance` | balance | student |
| GET | `/admin/shop/rewards` | all rewards | `store.view` |
| POST/PUT/DELETE | `/admin/shop/rewards[/{id}]` | product CRUD | `store.create/edit/delete` |
| POST/PUT/DELETE | `/admin/shop/categories[/{id}]` | categories | `store.manage_categories` |

## 7. Backend implementation guide

Redeem in one transaction: check enabled/stock/balance → insert order(pending) → insert negative ledger row → decrement stock. Never trust client prices.

## 8. Current mock implementation

Repository contract (from source):

```dart
abstract interface class PointsRepository {
  Future<Result<int>> getBalance(String studentId);
}

abstract interface class RewardsRepository {
  Future<Result<List<Reward>>> getRewards();
  Future<Result<List<Reward>>> allRewards(AppUser actor);
  Future<Result<List<ShopCategory>>> getCategories();
  Future<Result<void>> saveReward(AppUser actor, Reward reward);
  Future<Result<void>> deleteReward(AppUser actor, String rewardId);
  Future<Result<void>> saveCategory(AppUser actor, ShopCategory category);
  Future<Result<void>> deleteCategory(AppUser actor, String categoryId);
  Future<Result<RedeemReceipt>> redeem({
    required String studentId,
    required String rewardId,
  });
}
```

`MockRewardsRepository` (admin edits persisted under `shop_admin_rewards_v1`, `shop_admin_categories_v1`; orders in memory).

Local-storage keys used: `shop_admin_categories_v1`, `shop_admin_rewards_v1`.

## 9. Production integration guide

1. Add `data/remote_<name>_repository.dart` implementing the same interface (`Result<T>` in, `Result<T>` out; map HTTP 401→`UnauthorizedFailure`, 404→`NotFoundFailure`, 422→`ValidationFailure(messageKey)`, others→`UnexpectedFailure`).
2. In `injection_container.dart` register the remote class instead of the mock one (keep the mock behind `AppFlavor.testing` if demo data is still wanted).
3. Keep the checks that exist in the mock as UI hints only; the server must enforce them (see `lib/core/permissions/README.md`).

## 10. Testing

No dedicated test yet; recommended: redeem with insufficient balance / hidden item.
