namespace Saleeb.Domain;

// ---------------------------------------------------------------- scripture (merged from Backend 2)
// The Scripture catalog is shared by every church/family; reading progress is per user.
// No Bible or Agpeya text is bundled with the source: approved editions are imported by an operator
// and Agpeya prayers are supplied through configuration (see docs/SCRIPTURE.md).

/// <summary>One book of one Bible edition (e.g. edition "SVD", code "JHN").</summary>
public class BibleBook : BaseEntity
{
    public string Edition { get; set; } = "";
    public string Code { get; set; } = "";
    public string Name { get; set; } = "";
}

/// <summary>One chapter of a book; the verses live in <see cref="BibleVerse"/>.</summary>
public class BibleChapter : BaseEntity
{
    public Guid BookId { get; set; }
    public BibleBook? Book { get; set; }
    public int Number { get; set; }
    public ICollection<BibleVerse> Verses { get; } = new List<BibleVerse>();
}

/// <summary>One verse of a chapter. <see cref="Number"/> is the verse number inside its chapter.</summary>
public class BibleVerse : BaseEntity
{
    public Guid ChapterId { get; set; }
    public int Number { get; set; }
    public string Text { get; set; } = "";
}

/// <summary>
/// A user's scripture progress in the active edition. <see cref="Verse"/> = 0 marks a completed chapter;
/// a positive number bookmarks that individual verse (chapter completion and verse bookmarks are independent).
/// </summary>
public class ReadingMark : BaseEntity
{
    public Guid UserId { get; set; }
    public Guid ChapterId { get; set; }
    public int Verse { get; set; }
    public DateTime MarkedAt { get; set; } = DateTime.UtcNow;
}
