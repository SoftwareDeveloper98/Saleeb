using Microsoft.EntityFrameworkCore;
using System.ComponentModel.DataAnnotations;
using System.Data;

namespace Saleeb.Application.Features;


public sealed record ShopCategoryDto(Guid Id, string NameAr, string NameEn, int Order);

public sealed record ShopCategoryWrite([Required, StringLength(200)] string NameAr, [Required, StringLength(200)] string NameEn, int Order = 0);

public sealed record ProductDto(Guid Id, Guid FamilyId, Guid? CategoryId, string NameAr, string NameEn, string? Description, string? Image, int Price, int? OriginalPrice, int Stock, string Status, string? RowVersion = null, string? DescriptionEn = null);

public sealed record ProductWrite([Required, StringLength(200)] string NameAr, [Required, StringLength(200)] string NameEn, [StringLength(2000)] string? Description, [StringLength(500)] string? Image, [Range(0, 10000000)] int Price, [Range(0, 1000000)] int Stock, Guid? CategoryId, string Status = "active", string? RowVersion = null, [StringLength(2000)] string? DescriptionEn = null);

public sealed record OfferDto(Guid Id, Guid? ProductId, int DiscountPercent, DateTime StartsAt, DateTime EndsAt, bool Published, bool Active,
    Guid? CategoryId = null, int? DiscountedPrice = null, string Status = "active", string TitleAr = "", string TitleEn = "", string? DescAr = null, string? DescEn = null, string? Image = null,
    List<string>? GradeIds = null, int? MaxPerUser = null, int? Limit = null, int Sold = 0, bool ShowOnDashboard = true);

public sealed record OfferWrite(Guid? ProductId, [Range(0, 99)] int DiscountPercent, [Required] DateTime StartsAt, [Required] DateTime EndsAt, bool Published = true,
    Guid? CategoryId = null, [Range(1, 100000000)] int? DiscountedPrice = null, string? Status = null, [StringLength(200)] string? TitleAr = null, [StringLength(200)] string? TitleEn = null,
    [StringLength(1000)] string? DescAr = null, [StringLength(1000)] string? DescEn = null, [StringLength(500)] string? Image = null, List<string>? GradeIds = null,
    [Range(1, 100000)] int? MaxPerUser = null, [Range(1, 100000000)] int? Limit = null, bool ShowOnDashboard = true);
public sealed record OfferStateRequest([Required] string Status);

public sealed record PurchaseRequest([Required] Guid ProductId, [Range(1, 10)] int Qty = 1);

public sealed record OrderDto(Guid Id, Guid ProductId, string ProductName, Guid StudentId, string StudentName, int Qty, int UnitPrice, int Total, string Status, DateTime CreatedAt, string? Note = null, string? NoteEn = null);

public sealed record ReceiptDto(OrderDto Order, int NewBalance);

public sealed record WalletDto(int Balance, int Earned, int Spent);

public sealed record WalletTxDto(Guid Id, int Amount, string Type, string? Note, DateTime CreatedAt, string? NoteEn = null);

public sealed record DistributeRequest([Required] Guid StudentId, [Range(1, 100000)] int Amount, [StringLength(300)] string? Note, [StringLength(300)] string? NoteEn = null);

public sealed record OrderStatusRequest([Required] string Status, [StringLength(300)] string? Note, [StringLength(300)] string? NoteEn = null);

public sealed record ShopStatsDto(int TotalProducts, int ActiveProducts, int OutOfStock, int ActiveOffers, int TotalOrders, int PendingOrders, int CompletedOrders, int Distributed, int Spent, int Participants, List<NameCount> TopProducts, List<NameCount> TopCategories);

public sealed record NameCount(string Name, int Count);

public sealed record LedgerTxDto(Guid Id, Guid StudentId, string StudentName, int Amount, string Type, string? Note, Guid? RefId, Guid? IssuerId, string? IssuerRole, DateTime CreatedAt, string? NoteEn = null);
public sealed record ReverseRequest([Required, StringLength(300, MinimumLength = 1)] string Reason, [StringLength(300)] string? ReasonEn = null);
