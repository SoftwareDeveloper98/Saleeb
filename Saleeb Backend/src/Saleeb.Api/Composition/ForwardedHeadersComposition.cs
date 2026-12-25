using System.Net;
using Microsoft.AspNetCore.HttpOverrides;

namespace Saleeb.Api.Composition;

/// <summary>Trusts forwarded headers only from explicitly configured proxies and networks.</summary>
public static class ForwardedHeadersComposition
{
    public static WebApplicationBuilder AddSaleebForwardedHeaders(this WebApplicationBuilder builder)
    {
        var reverseProxy = builder.Configuration.GetSection("ReverseProxy");
        builder.Services.Configure<ForwardedHeadersOptions>(o =>
        {
            o.ForwardedHeaders = ForwardedHeaders.XForwardedFor | ForwardedHeaders.XForwardedProto;
            o.ForwardLimit = Math.Clamp(reverseProxy.GetValue("ForwardLimit", 1), 1, 5);
            foreach (var raw in reverseProxy.GetSection("KnownProxies").Get<string[]>() ?? Array.Empty<string>())
                if (IPAddress.TryParse(raw.Trim(), out var ip)) o.KnownProxies.Add(ip);
            foreach (var raw in reverseProxy.GetSection("KnownNetworks").Get<string[]>() ?? Array.Empty<string>())
                if (TryParseCidr(raw.Trim(), out var net)) o.KnownIPNetworks.Add(net);
        });
        return builder;
    }

    // Accepts both a bare address and CIDR notation for trusted reverse-proxy networks.
    private static bool TryParseCidr(string raw, out System.Net.IPNetwork network)
    {
        network = default;
        if (string.IsNullOrWhiteSpace(raw)) return false;
        var slash = raw.IndexOf('/');
        var addressPart = slash < 0 ? raw : raw[..slash];
        if (!IPAddress.TryParse(addressPart, out var addr)) return false;
        var maxPrefix = addr.AddressFamily == System.Net.Sockets.AddressFamily.InterNetworkV6 ? 128 : 32;
        var prefix = maxPrefix;
        if (slash == raw.Length - 1) return false;
        if (slash >= 0 && (!int.TryParse(raw[(slash + 1)..], out prefix) || prefix < 0 || prefix > maxPrefix)) return false;
        network = new System.Net.IPNetwork(addr, prefix);
        return true;
    }
}
