using Microsoft.Extensions.DependencyInjection;

namespace Saleeb.Application.Modules.Attendance;

public static class AttendanceRegistration
{
    /// <summary>Registers the shared Attendance module helper; handlers and validators are discovered by AddMessaging.</summary>
    public static IServiceCollection AddAttendanceModule(this IServiceCollection s)
    {
        s.AddScoped<AttendanceSupport>();
        return s;
    }
}
