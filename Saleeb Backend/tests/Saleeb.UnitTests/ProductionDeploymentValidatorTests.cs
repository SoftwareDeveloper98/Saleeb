using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.FileProviders;
using Microsoft.Extensions.Hosting;
using Saleeb.Api;

namespace Saleeb.UnitTests;

public sealed class ProductionDeploymentValidatorTests
{
    private static readonly Dictionary<string, string?> SafeValues = new()
    {
        ["Database:Provider"] = "SqlServer",
        ["Database:ApplyMigrationsOnStartup"] = "false",
        ["Seed:DemoData"] = "false",
        ["Swagger:Enabled"] = "false",
        ["Deployment:ReplicaCount"] = "1",
        ["Storage:PublicBaseUrl"] = "https://media.saleeb.org",
        ["Cors:AllowedOrigins:0"] = "https://app.saleeb.org"
    };

    [Fact]
    public void Safe_single_instance_production_configuration_passes()
    {
        var configuration = new ConfigurationBuilder().AddInMemoryCollection(SafeValues).Build();
        ProductionDeploymentValidator.Validate(configuration, new TestHostEnvironment(Environments.Production));
    }

    [Theory]
    [InlineData("Database:Provider", "Sqlite")]
    [InlineData("Database:ApplyMigrationsOnStartup", "true")]
    [InlineData("Seed:DemoData", "true")]
    [InlineData("Swagger:Enabled", "true")]
    [InlineData("Deployment:ReplicaCount", "2")]
    [InlineData("Storage:PublicBaseUrl", "https://api.example.com")]
    [InlineData("Cors:AllowedOrigins:0", "http://app.saleeb.org")]
    [InlineData("Cors:AllowedOrigins:0", "https://localhost")]
    public void Unsafe_production_setting_fails_closed(string key, string value)
    {
        var settings = new Dictionary<string, string?>(SafeValues) { [key] = value };
        var configuration = new ConfigurationBuilder().AddInMemoryCollection(settings).Build();
        Assert.Throws<InvalidOperationException>(() =>
            ProductionDeploymentValidator.Validate(configuration, new TestHostEnvironment(Environments.Production)));
    }

    [Fact]
    public void Non_production_environment_is_not_restricted_by_production_preflight()
    {
        var configuration = new ConfigurationBuilder().AddInMemoryCollection().Build();
        ProductionDeploymentValidator.Validate(configuration, new TestHostEnvironment(Environments.Development));
    }

    private sealed class TestHostEnvironment(string environmentName) : IHostEnvironment
    {
        public string EnvironmentName { get; set; } = environmentName;
        public string ApplicationName { get; set; } = "Saleeb.UnitTests";
        public string ContentRootPath { get; set; } = Directory.GetCurrentDirectory();
        public IFileProvider ContentRootFileProvider { get; set; } = new NullFileProvider();
    }
}
