using System.Globalization;
using System.IO.Compression;
using System.Text;
using System.Xml;
using System.Xml.Linq;
using Saleeb.Application.Features;

namespace Saleeb.Api.Features;

/// <summary>Strict, bounded CSV/XLSX handling for account import and audited exports.</summary>
internal static class AccountImportFiles
{
    internal const long MaxUploadBytes = 5 * 1024 * 1024;
    internal const int MaxDataRows = 1000;
    internal const string CsvMime = "text/csv; charset=utf-8";
    internal const string XlsxMime = "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet";

    internal static readonly string[] Columns =
    [
        "role", "fullName", "phone", "email", "accountId", "password", "familyId", "groupIds", "active",
        "guardianName", "guardianPhone", "birthDate", "whatsAppPhone", "isDeacon", "outsideArea",
        "registrationNotes", "serviceClass", "serviceClassYear", "stageIds", "fatherPhone", "motherPhone"
    ];

    private static readonly string[][] SampleRows =
    [
        Columns,
        ["student", "Example Student", "0000000000", "example.student@example.invalid", "example-student", "DemoPass!123",
         "00000000-0000-0000-0000-000000000000", "00000000-0000-0000-0000-000000000000", "true", "Example Guardian",
         "0000000000", "2012-04-20", "", "false", "false", "Dummy sample row — replace every value", "", "", "", "0000000000", "0000000000"]
    ];

    internal static byte[] Template(string format) => format switch
    {
        "csv" => Csv(SampleRows),
        "xlsx" => Xlsx(SampleRows),
        _ => throw new ArgumentException("Format must be csv or xlsx.", nameof(format))
    };

    internal static List<UserImportRowInput> Parse(Stream stream, string fileName)
    {
        var extension = Path.GetExtension(fileName).ToLowerInvariant();
        if (extension == ".csv") return RowsToInputs(ParseCsv(stream));
        if (extension == ".xlsx") return RowsToInputs(ParseXlsx(stream));
        throw new InvalidDataException("Choose a CSV or XLSX file.");
    }

    internal static byte[] ExportCsv(IReadOnlyList<string> fields, IReadOnlyList<UserDataExportRow> rows)
    {
        var records = new List<string[]> { fields.ToArray() };
        records.AddRange(rows.Select(row => fields.Select(field => row.Values.GetValueOrDefault(field) ?? "").ToArray()));
        return Csv(records, protectFormulas: true);
    }

    internal static byte[] ExportXlsx(IReadOnlyList<string> fields, IReadOnlyList<UserDataExportRow> rows)
    {
        var records = new List<string[]> { fields.ToArray() };
        records.AddRange(rows.Select(row => fields.Select(field => row.Values.GetValueOrDefault(field) ?? "").ToArray()));
        return Xlsx(records);
    }

    private static List<UserImportRowInput> RowsToInputs(List<List<string>> rows)
    {
        if (rows.Count < 2) throw new InvalidDataException("The file needs a header row and at least one user row.");
        if (rows.Count - 1 > MaxDataRows) throw new InvalidDataException($"Files may contain at most {MaxDataRows} user rows.");
        var header = rows[0].Select(x => x.Trim()).ToArray();
        var indexes = new Dictionary<string, int>(StringComparer.OrdinalIgnoreCase);
        for (var i = 0; i < header.Length; i++)
        {
            if (header[i].Length == 0) continue;
            if (!Columns.Contains(header[i], StringComparer.OrdinalIgnoreCase))
                throw new InvalidDataException($"Unknown column '{header[i]}'. Download a fresh template and keep its column names.");
            if (!indexes.TryAdd(header[i], i)) throw new InvalidDataException($"Column '{header[i]}' appears more than once.");
        }
        foreach (var required in new[] { "role", "fullName", "phone", "password", "familyId" })
            if (!indexes.ContainsKey(required)) throw new InvalidDataException($"Required column '{required}' is missing.");

        var output = new List<UserImportRowInput>();
        for (var r = 1; r < rows.Count; r++)
        {
            var cells = rows[r];
            if (cells.All(string.IsNullOrWhiteSpace)) continue;
            if (cells.Count > header.Length) throw new InvalidDataException($"Row {r + 1} has more cells than the header.");
            string? Value(string name)
            {
                if (!indexes.TryGetValue(name, out var index) || index >= cells.Count) return null;
                var value = cells[index].Trim();
                return value.Length == 0 ? null : value;
            }
            output.Add(new UserImportRowInput(
                r + 1, Value("role"), Value("fullName"), Value("phone"), Value("email"), Value("accountId"),
                Value("password"), Value("familyId"), Value("groupIds"), Value("active"), Value("guardianName"),
                Value("guardianPhone"), Value("birthDate"), Value("whatsAppPhone"), Value("isDeacon"),
                Value("outsideArea"), Value("registrationNotes"), Value("serviceClass"), Value("serviceClassYear"), Value("stageIds"),
                Value("fatherPhone"), Value("motherPhone")));
        }
        if (output.Count == 0) throw new InvalidDataException("The file contains no user rows.");
        return output;
    }

    private static List<List<string>> ParseCsv(Stream stream)
    {
        using var reader = new StreamReader(stream, new UTF8Encoding(false, true), detectEncodingFromByteOrderMarks: true, leaveOpen: true);
        var text = reader.ReadToEnd();
        if (text.Length == 0) throw new InvalidDataException("The CSV file is empty.");
        var rows = new List<List<string>>();
        var row = new List<string>();
        var cell = new StringBuilder();
        var quoted = false;
        for (var i = 0; i < text.Length; i++)
        {
            var ch = text[i];
            if (quoted)
            {
                if (ch == '"' && i + 1 < text.Length && text[i + 1] == '"') { cell.Append('"'); i++; }
                else if (ch == '"') quoted = false;
                else cell.Append(ch);
            }
            else if (ch == '"' && cell.Length == 0) quoted = true;
            else if (ch == ',') { row.Add(cell.ToString()); cell.Clear(); }
            else if (ch is '\r' or '\n')
            {
                if (ch == '\r' && i + 1 < text.Length && text[i + 1] == '\n') i++;
                row.Add(cell.ToString()); cell.Clear();
                if (!(row.Count == 1 && row[0].Length == 0)) rows.Add(row);
                row = new List<string>();
                if (rows.Count > MaxDataRows + 1) throw new InvalidDataException($"Files may contain at most {MaxDataRows} user rows.");
            }
            else cell.Append(ch);
            if (cell.Length > 32768) throw new InvalidDataException("A cell exceeds the 32 KB safety limit.");
        }
        if (quoted) throw new InvalidDataException("The CSV file contains an unclosed quoted cell.");
        if (cell.Length > 0 || row.Count > 0) { row.Add(cell.ToString()); rows.Add(row); }
        return rows;
    }

    private static List<List<string>> ParseXlsx(Stream stream)
    {
        using var archive = new ZipArchive(stream, ZipArchiveMode.Read, leaveOpen: true);
        if (archive.Entries.Count > 100 || archive.Entries.Sum(e => e.Length) > 20 * 1024 * 1024)
            throw new InvalidDataException("The workbook exceeds the safe size limits.");
        var sheet = archive.GetEntry("xl/worksheets/sheet1.xml") ?? throw new InvalidDataException("The workbook has no first worksheet.");
        var shared = archive.GetEntry("xl/sharedStrings.xml");
        var sharedStrings = shared == null ? new List<string>() : ReadXml(shared).Root?
            .Elements().Where(e => e.Name.LocalName == "si")
            .Select(si => string.Concat(si.Descendants().Where(x => x.Name.LocalName == "t").Select(x => x.Value))).ToList() ?? new List<string>();
        var document = ReadXml(sheet);
        var rows = new List<List<string>>();
        foreach (var element in document.Descendants().Where(e => e.Name.LocalName == "row"))
        {
            var cells = new Dictionary<int, string>();
            foreach (var cell in element.Elements().Where(e => e.Name.LocalName == "c"))
            {
                if (cell.Elements().Any(e => e.Name.LocalName == "f")) throw new InvalidDataException("Formula cells are not accepted in import files.");
                var column = ColumnIndex((string?)cell.Attribute("r") ?? "");
                var type = (string?)cell.Attribute("t");
                var value = cell.Elements().FirstOrDefault(e => e.Name.LocalName == (type == "inlineStr" ? "is" : "v"));
                var text = type == "inlineStr"
                    ? string.Concat(value?.Descendants().Where(e => e.Name.LocalName == "t").Select(e => e.Value) ?? Enumerable.Empty<string>())
                    : value?.Value ?? "";
                if (type == "s" && int.TryParse(text, NumberStyles.None, CultureInfo.InvariantCulture, out var index))
                    text = index >= 0 && index < sharedStrings.Count ? sharedStrings[index] : throw new InvalidDataException("The workbook has an invalid shared string reference.");
                if (type == "b") text = text == "1" ? "true" : "false";
                if (text.Length > 32768) throw new InvalidDataException("A cell exceeds the 32 KB safety limit.");
                cells[column] = text;
            }
            if (cells.Count == 0) continue;
            var max = cells.Keys.Max();
            var values = Enumerable.Repeat("", max + 1).ToList();
            foreach (var (index, value) in cells) values[index] = value;
            rows.Add(values);
            if (rows.Count > MaxDataRows + 1) throw new InvalidDataException($"Files may contain at most {MaxDataRows} user rows.");
        }
        return rows;
    }

    private static XDocument ReadXml(ZipArchiveEntry entry)
    {
        using var input = entry.Open();
        using var reader = XmlReader.Create(input, new XmlReaderSettings { DtdProcessing = DtdProcessing.Prohibit, XmlResolver = null, MaxCharactersInDocument = 20 * 1024 * 1024 });
        return XDocument.Load(reader, LoadOptions.None);
    }

    private static int ColumnIndex(string reference)
    {
        var index = 0;
        foreach (var ch in reference.TakeWhile(char.IsLetter)) index = checked(index * 26 + char.ToUpperInvariant(ch) - 'A' + 1);
        if (index == 0 || index > 512) throw new InvalidDataException("The workbook contains an invalid column reference.");
        return index - 1;
    }

    private static byte[] Csv(IReadOnlyList<string[]> rows, bool protectFormulas = false)
    {
        var builder = new StringBuilder();
        foreach (var row in rows)
        {
            for (var i = 0; i < row.Length; i++)
            {
                if (i > 0) builder.Append(',');
                var value = row[i] ?? "";
                if (protectFormulas && value.TrimStart() is var trimmed && trimmed.Length > 0 && trimmed[0] is '=' or '+' or '-' or '@') value = "'" + value;
                builder.Append('"').Append(value.Replace("\"", "\"\"", StringComparison.Ordinal)).Append('"');
            }
            builder.Append("\r\n");
        }
        return Encoding.UTF8.GetPreamble().Concat(Encoding.UTF8.GetBytes(builder.ToString())).ToArray();
    }

    private static byte[] Xlsx(IReadOnlyList<string[]> rows)
    {
        using var output = new MemoryStream();
        using (var archive = new ZipArchive(output, ZipArchiveMode.Create, leaveOpen: true))
        {
            AddText(archive, "[Content_Types].xml", "<?xml version=\"1.0\" encoding=\"UTF-8\"?><Types xmlns=\"http://schemas.openxmlformats.org/package/2006/content-types\"><Default Extension=\"rels\" ContentType=\"application/vnd.openxmlformats-package.relationships+xml\"/><Default Extension=\"xml\" ContentType=\"application/xml\"/><Override PartName=\"/xl/workbook.xml\" ContentType=\"application/vnd.openxmlformats-officedocument.spreadsheetml.sheet.main+xml\"/><Override PartName=\"/xl/worksheets/sheet1.xml\" ContentType=\"application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml\"/></Types>");
            AddText(archive, "_rels/.rels", "<?xml version=\"1.0\" encoding=\"UTF-8\"?><Relationships xmlns=\"http://schemas.openxmlformats.org/package/2006/relationships\"><Relationship Id=\"rId1\" Type=\"http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument\" Target=\"xl/workbook.xml\"/></Relationships>");
            AddText(archive, "xl/workbook.xml", "<?xml version=\"1.0\" encoding=\"UTF-8\"?><workbook xmlns=\"http://schemas.openxmlformats.org/spreadsheetml/2006/main\" xmlns:r=\"http://schemas.openxmlformats.org/officeDocument/2006/relationships\"><sheets><sheet name=\"Users\" sheetId=\"1\" r:id=\"rId1\"/></sheets></workbook>");
            AddText(archive, "xl/_rels/workbook.xml.rels", "<?xml version=\"1.0\" encoding=\"UTF-8\"?><Relationships xmlns=\"http://schemas.openxmlformats.org/package/2006/relationships\"><Relationship Id=\"rId1\" Type=\"http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet\" Target=\"worksheets/sheet1.xml\"/></Relationships>");
            XNamespace ns = "http://schemas.openxmlformats.org/spreadsheetml/2006/main";
            var sheetData = new XElement(ns + "sheetData");
            for (var rowIndex = 0; rowIndex < rows.Count; rowIndex++)
            {
                var row = new XElement(ns + "row", new XAttribute("r", rowIndex + 1));
                for (var col = 0; col < rows[rowIndex].Length; col++)
                {
                    var text = rows[rowIndex][col] ?? "";
                    row.Add(new XElement(ns + "c", new XAttribute("r", ColumnName(col) + (rowIndex + 1)), new XAttribute("t", "inlineStr"),
                        new XElement(ns + "is", new XElement(ns + "t", new XAttribute(XNamespace.Xml + "space", "preserve"), text))));
                }
                sheetData.Add(row);
            }
            var doc = new XDocument(new XDeclaration("1.0", "UTF-8", "yes"), new XElement(ns + "worksheet", sheetData));
            using var writer = new StreamWriter(archive.CreateEntry("xl/worksheets/sheet1.xml", CompressionLevel.Optimal).Open(), new UTF8Encoding(false));
            doc.Save(writer);
        }
        return output.ToArray();
    }

    private static string ColumnName(int index)
    {
        var name = "";
        for (index++; index > 0; index = (index - 1) / 26) name = (char)('A' + (index - 1) % 26) + name;
        return name;
    }

    private static void AddText(ZipArchive archive, string path, string content)
    {
        using var writer = new StreamWriter(archive.CreateEntry(path, CompressionLevel.Optimal).Open(), new UTF8Encoding(false));
        writer.Write(content);
    }
}
