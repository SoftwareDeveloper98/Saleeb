using System.Reflection;
using Microsoft.AspNetCore.Mvc;
using NetArchTest.Rules;
using Saleeb.Domain;
using Xunit;

namespace Saleeb.ArchitectureTests;

/// <summary>
/// Mechanically enforces the dependency rules this solution is designed around.
/// Once these pass, CI fails the build if any future change reintroduces a
/// boundary violation — the architecture becomes self-enforcing rather than
/// something a code review has to catch by memory every time.
///
/// This project mirrors the clean-architecture reference template's
/// Architecture.Tests: no Docker, no database, just the compiled assemblies.
/// The rules are deliberately honest about Saleeb's chosen architecture:
/// Application talks to EF Core through <c>IAppDbContext</c> (so EF Core is an
/// allowed Application dependency) and use cases live in per-module services
/// rather than MediatR handlers (so the template's Command/Query rules are
/// intentionally omitted).
/// </summary>
public sealed class SaleebArchitectureTests
{
    private static readonly Assembly DomainAssembly = typeof(BaseEntity).Assembly;
    private static readonly Assembly ApplicationAssembly = typeof(Saleeb.Application.DependencyInjection).Assembly;
    private static readonly Assembly InfrastructureAssembly = typeof(Saleeb.Infrastructure.DependencyInjection).Assembly;
    private static readonly Assembly ApiAssembly = typeof(Program).Assembly;

    [Fact]
    public void Domain_Should_Not_HaveDependencyOnOtherProjects()
    {
        var result = Types.InAssembly(DomainAssembly)
            .Should().NotHaveDependencyOnAny(
                "Saleeb.Application", "Saleeb.Infrastructure", "Saleeb.Api")
            .GetResult();

        Assert.True(result.IsSuccessful, FailureMessage(result));
    }

    [Fact]
    public void Domain_Should_Not_HaveDependencyOnAspNetCoreOrEfCore()
    {
        var result = Types.InAssembly(DomainAssembly)
            .Should().NotHaveDependencyOnAny("Microsoft.AspNetCore", "Microsoft.EntityFrameworkCore")
            .GetResult();

        Assert.True(result.IsSuccessful,
            "Domain must have zero framework dependencies. " + FailureMessage(result));
    }

    [Fact]
    public void Application_Should_Not_HaveDependencyOnInfrastructureOrApi()
    {
        var result = Types.InAssembly(ApplicationAssembly)
            .Should().NotHaveDependencyOnAny("Saleeb.Infrastructure", "Saleeb.Api")
            .GetResult();

        Assert.True(result.IsSuccessful, FailureMessage(result));
    }

    [Fact]
    public void Application_Should_Not_HaveDependencyOnAspNetCore()
    {
        // Application returns transport-neutral DTOs / ApiResult and throws ApiException;
        // only the API layer knows about HTTP (ControllerBase, IActionResult, HttpContext).
        var result = Types.InAssembly(ApplicationAssembly)
            .Should().NotHaveDependencyOn("Microsoft.AspNetCore")
            .GetResult();

        Assert.True(result.IsSuccessful, FailureMessage(result));
    }

    [Fact]
    public void Infrastructure_Should_Not_HaveDependencyOnApi()
    {
        var result = Types.InAssembly(InfrastructureAssembly)
            .Should().NotHaveDependencyOn("Saleeb.Api")
            .GetResult();

        Assert.True(result.IsSuccessful, FailureMessage(result));
    }

    [Fact]
    public void Controllers_Should_OnlyExistInApiProject()
    {
        var types = Types.InAssemblies([DomainAssembly, ApplicationAssembly, InfrastructureAssembly])
            .That().HaveNameEndingWith("Controller")
            .GetTypes()
            .ToList();

        Assert.True(types.Count == 0,
            "Controllers should only exist in the Saleeb.Api project. Found: " + string.Join(", ", types.Select(t => t.FullName)));
    }

    [Fact]
    public void Controllers_Should_InheritControllerBase_AndBeNamedWithControllerSuffix()
    {
        var controllerTypes = Types.InAssembly(ApiAssembly)
            .That().Inherit(typeof(ControllerBase))
            .GetTypes();

        var violations = controllerTypes
            .Where(t => !t.Name.EndsWith("Controller", StringComparison.Ordinal))
            .Select(t => t.FullName)
            .ToList();

        Assert.True(violations.Count == 0,
            "Every API controller should end with 'Controller'. Failing types: " + string.Join(", ", violations));
    }

    [Fact]
    public void Controllers_Should_BeSealed()
    {
        var result = Types.InAssembly(ApiAssembly)
            .That().Inherit(typeof(ControllerBase))
            .Should().BeSealed()
            .GetResult();

        Assert.True(result.IsSuccessful, FailureMessage(result));
    }

    [Fact]
    public void ApplicationServices_Should_BeSealed()
    {
        // Same consistency check as the template's "CommandsAndQueries_Should_BeSealed":
        // concrete services in this solution are `sealed` so no hidden inheritance
        // hierarchy can grow underneath a use case. Abstract base classes (ServiceBase,
        // ChurchManagementService) are excluded by AreNotAbstract().
        var result = Types.InAssembly(ApplicationAssembly)
            .That().AreClasses()
            .And().AreNotAbstract()
            .And().HaveNameEndingWith("Service")
            .Should().BeSealed()
            .GetResult();

        Assert.True(result.IsSuccessful, FailureMessage(result));
    }

    [Fact]
    public void Interfaces_Should_StartWithI()
    {
        var result = Types.InAssemblies([DomainAssembly, ApplicationAssembly, InfrastructureAssembly, ApiAssembly])
            .That().AreInterfaces()
            .Should().HaveNameStartingWith("I")
            .GetResult();

        Assert.True(result.IsSuccessful, FailureMessage(result));
    }

    [Fact]
    public void Controllers_Should_LiveInFeaturesNamespace()
    {
        var violations = Types.InAssembly(ApiAssembly)
            .That().Inherit(typeof(ControllerBase))
            .GetTypes()
            .Where(t => t.Namespace != "Saleeb.Api.Features")
            .Select(t => t.FullName)
            .ToList();

        Assert.True(violations.Count == 0,
            "API controllers live in Saleeb.Api.Features (one file per route area). Failing types: " + string.Join(", ", violations));
    }

    private static string FailureMessage(TestResult result) =>
        result.IsSuccessful ? string.Empty : $"Failing types: {string.Join(", ", result.FailingTypeNames ?? [])}";
}
