namespace Saleeb.Domain;

public class ShopCategory : BaseEntity { public Guid FamilyId { get; set; } public string NameAr { get; set; } = ""; public string NameEn { get; set; } = ""; public int Order { get; set; } }

public class ShopProduct : BaseEntity
{
    public Guid FamilyId { get; set; }
    public Guid? CategoryId { get; set; }
    public string NameAr { get; set; } = "";
    public string NameEn { get; set; } = "";
    public string? Description { get; set; }
    public string? DescriptionEn { get; set; }
    public string? Image { get; set; }
    public int Price { get; set; }
    public int Stock { get; set; }
    public string Status { get; set; } = "active"; // active | hidden | archived
    /// <summary>Optimistic-concurrency token (SQL Server rowversion): an edit based on a stale read of the stock/price fails with 409 instead of overwriting a purchase.</summary>
    public byte[] RowVersion { get; set; } = Array.Empty<byte>();
}

public class ShopOffer : BaseEntity
{
    public Guid FamilyId { get; set; }
    /// <summary>The product of a product offer (null for a category offer).</summary>
    public Guid? ProductId { get; set; }
    /// <summary>The category of a category offer.</summary>
    public Guid? CategoryId { get; set; }
    /// <summary>Percent off (1-99); 0 when the offer sets a fixed price instead.</summary>
    public int DiscountPercent { get; set; }
    /// <summary>Fixed price for a product offer (instead of a percent).</summary>
    public int? DiscountedPrice { get; set; }
    public DateTime StartsAt { get; set; }
    public DateTime EndsAt { get; set; }
    /// <summary>True while the offer is live or scheduled (stored status active/scheduled).</summary>
    public bool Published { get; set; } = true;
    /// <summary>draft | scheduled | active | disabled | archived (expired is derived from the dates/limit).</summary>
    public string Stored { get; set; } = "active";
    public string TitleAr { get; set; } = "";
    public string TitleEn { get; set; } = "";
    public string? DescAr { get; set; }
    public string? DescEn { get; set; }
    public string? Image { get; set; }
    /// <summary>JSON array of stage (grade) ids the offer is limited to; null/empty = everybody.</summary>
    public string? GradeIdsJson { get; set; }
    public int? MaxPerUser { get; set; }
    /// <summary>Total units the offer may sell; once <see cref="Sold"/> reaches it the offer ends.</summary>
    public int? Limit { get; set; }
    public int Sold { get; set; }
    public bool ShowOnDashboard { get; set; } = true;
}

public class ShopOrder : BaseEntity
{
    public Guid FamilyId { get; set; }
    public Guid StudentId { get; set; }
    public Guid ProductId { get; set; }
    public int Qty { get; set; }
    public int UnitPrice { get; set; }
    public int Total { get; set; }
    public string Status { get; set; } = "pending"; // pending | completed | refunded | cancelled
    public string IdempotencyKey { get; set; } = "";
    public string? Note { get; set; }
    public string? NoteEn { get; set; }
    /// <summary>The offer that priced this order (for per-user caps and the sold counter).</summary>
    public Guid? OfferId { get; set; }
}

public class CurrencyTransaction : BaseEntity
{
    public Guid FamilyId { get; set; }
    public Guid StudentId { get; set; }
    public int Amount { get; set; }           // + earn / - spend
    public string Type { get; set; } = "distribution"; // distribution | purchase | refund | adjustment
    public Guid? RefId { get; set; }
    public Guid? IssuerId { get; set; }
    public string? Note { get; set; }
    public string? NoteEn { get; set; }
}
