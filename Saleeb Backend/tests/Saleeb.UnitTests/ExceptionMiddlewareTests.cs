using Microsoft.AspNetCore.Http;
using Microsoft.Extensions.Logging.Abstractions;
using Saleeb.Api.Common;
using Xunit;

namespace Saleeb.UnitTests;

public class ExceptionMiddlewareTests
{
    [Fact]
    public async Task A_request_the_client_cancelled_ends_quietly_with_499_whatever_the_exception_type()
    {
        using var cts = new CancellationTokenSource();
        var ctx = new DefaultHttpContext { RequestAborted = cts.Token };
        ctx.Response.Body = new MemoryStream();
        // SqlClient reports a cancelled command as a SqlException, not an OperationCanceledException.
        var mw = new ExceptionMiddleware(_ => { cts.Cancel(); throw new InvalidOperationException("Operation cancelled by user."); }, NullLogger<ExceptionMiddleware>.Instance);

        await mw.Invoke(ctx);

        Assert.Equal(499, ctx.Response.StatusCode);
        Assert.Equal(0, ctx.Response.Body.Length);
    }

    [Fact]
    public async Task A_failure_while_the_client_is_still_connected_is_still_a_500()
    {
        var ctx = new DefaultHttpContext();
        ctx.Response.Body = new MemoryStream();
        var mw = new ExceptionMiddleware(_ => throw new InvalidOperationException("boom"), NullLogger<ExceptionMiddleware>.Instance);

        await mw.Invoke(ctx);

        Assert.Equal(500, ctx.Response.StatusCode);
    }
}
