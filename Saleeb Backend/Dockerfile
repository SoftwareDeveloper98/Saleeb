# syntax=docker/dockerfile:1
FROM mcr.microsoft.com/dotnet/sdk:10.0 AS build
WORKDIR /src
COPY Saleeb.sln ./
COPY src/Saleeb.Domain/Saleeb.Domain.csproj src/Saleeb.Domain/
COPY src/Saleeb.Application/Saleeb.Application.csproj src/Saleeb.Application/
COPY src/Saleeb.Infrastructure/Saleeb.Infrastructure.csproj src/Saleeb.Infrastructure/
COPY src/Saleeb.Api/Saleeb.Api.csproj src/Saleeb.Api/
COPY tests/Saleeb.ArchitectureTests/Saleeb.ArchitectureTests.csproj tests/Saleeb.ArchitectureTests/
COPY tests/Saleeb.UnitTests/Saleeb.UnitTests.csproj tests/Saleeb.UnitTests/
COPY tests/Saleeb.IntegrationTests/Saleeb.IntegrationTests.csproj tests/Saleeb.IntegrationTests/
RUN dotnet restore
COPY . .
RUN dotnet publish src/Saleeb.Api/Saleeb.Api.csproj -c Release -o /app/publish --no-restore /p:UseAppHost=false

FROM mcr.microsoft.com/dotnet/aspnet:10.0 AS final
WORKDIR /app
# curl is used by the container health check
RUN apt-get update && apt-get install -y --no-install-recommends curl && rm -rf /var/lib/apt/lists/* \
 && mkdir -p /var/saleeb/storage /app/logs && useradd -r -u 10001 saleeb && chown -R saleeb /var/saleeb /app/logs
COPY --from=build /app/publish .
USER saleeb
ENV ASPNETCORE_URLS=http://+:8080 \
    ASPNETCORE_ENVIRONMENT=Production \
    DOTNET_gcServer=0 \
    Storage__Path=/var/saleeb/storage
EXPOSE 8080
VOLUME ["/var/saleeb/storage"]
HEALTHCHECK --interval=30s --timeout=5s --start-period=30s --retries=3 CMD curl -fsS http://localhost:8080/health/live || exit 1
ENTRYPOINT ["dotnet", "Saleeb.Api.dll"]
