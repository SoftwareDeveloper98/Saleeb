import 'package:flutter_test/flutter_test.dart';
import 'package:saleeb_app/app/route_guard.dart';
import 'package:saleeb_app/app/app_routes.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';
import 'package:saleeb_app/features/auth/presentation/bloc/auth_bloc.dart';

void main() {
  deepLinkAndRbacTests();
  const student = AppUser(
    id: 'STU-0001',
    role: UserRole.student,
    fullName: 'a b',
    displayName: 'a',
    phone: '1',
  );
  const servant = AppUser(
    id: 'SRV-0001',
    role: UserRole.servant,
    fullName: 'a b',
    displayName: 'a',
    phone: '1',
  );

  group('role based redirects', () {
    test('while the session is unknown everything goes to splash', () {
      // The wanted target is remembered so a cold-start deep link survives.
      expect(
        RouteGuard.redirect(const AuthState.unknown(), AppRoutes.studentHome),
        '${AppRoutes.splash}?from=${Uri.encodeComponent(AppRoutes.studentHome)}',
      );
      expect(
        RouteGuard.redirect(const AuthState.unknown(), AppRoutes.splash),
        isNull,
      );
    });

    test('signed-out users can only see public pages', () {
      const out = AuthState.unauthenticated();
      expect(
        RouteGuard.redirect(out, AppRoutes.studentHome),
        '${AppRoutes.login}?from=${Uri.encodeComponent(AppRoutes.studentHome)}',
      );
      expect(
        RouteGuard.redirect(out, AppRoutes.sessionDetail('x')),
        startsWith(AppRoutes.login),
      );
      expect(RouteGuard.redirect(out, AppRoutes.login), isNull);
      expect(RouteGuard.redirect(out, AppRoutes.register), isNull);
    });

    test('students cannot open servant pages', () {
      const s = AuthState.authenticated(student);
      expect(
        RouteGuard.redirect(s, AppRoutes.servantHome),
        AppRoutes.studentHome,
      );
      expect(
        RouteGuard.redirect(s, AppRoutes.sessionScan('SES-1')),
        AppRoutes.studentHome,
      );
      expect(RouteGuard.redirect(s, AppRoutes.studentQr), isNull);
    });

    test('servants cannot open student pages', () {
      const s = AuthState.authenticated(servant);
      expect(
        RouteGuard.redirect(s, AppRoutes.studentHome),
        AppRoutes.servantHome,
      );
      expect(
        RouteGuard.redirect(s, AppRoutes.studentQr),
        AppRoutes.servantHome,
      );
      expect(RouteGuard.redirect(s, AppRoutes.servantAttendance), isNull);
    });

    test('signed-in users skip login/onboarding', () {
      expect(
        RouteGuard.redirect(
          const AuthState.authenticated(student),
          AppRoutes.login,
        ),
        AppRoutes.studentHome,
      );
      expect(
        RouteGuard.redirect(
          const AuthState.authenticated(servant),
          AppRoutes.onboarding,
        ),
        AppRoutes.servantHome,
      );
    });
  });
}

void deepLinkAndRbacTests() {
  const student = AppUser(id: 'STU-0001', role: UserRole.student, fullName: 'a b', displayName: 'a', phone: '1');
  const servant = AppUser(id: 'SRV-0001', role: UserRole.servant, fullName: 'a b', displayName: 'a', phone: '1');
  const secretary = AppUser(id: 'SRV-0003', role: UserRole.secretary, fullName: 'a b', displayName: 'a', phone: '1');

  group('shared pages and deep links', () {
    test('shared pages are open to every signed-in role', () {
      for (final u in [student, servant, secretary]) {
        expect(RouteGuard.redirect(AuthState.authenticated(u), AppRoutes.event('EV-01')), isNull);
        expect(RouteGuard.redirect(AuthState.authenticated(u), AppRoutes.bibleChapter('JHN', 3)), isNull);
      }
    });

    test('signed-out deep link goes to login and resumes after sign-in', () {
      final login = RouteGuard.redirect(const AuthState.unauthenticated(), AppRoutes.event('EV-01'))!;
      expect(login, startsWith('${AppRoutes.login}?from='));
      expect(
        RouteGuard.redirect(const AuthState.authenticated(student), AppRoutes.login, from: AppRoutes.event('EV-01')),
        AppRoutes.event('EV-01'),
      );
    });

    test('a resumed link is validated against the role', () {
      expect(
        RouteGuard.redirect(const AuthState.authenticated(student), AppRoutes.login, from: AppRoutes.staffStudents),
        AppRoutes.studentHome,
      );
      expect(
        RouteGuard.redirect(const AuthState.authenticated(student), AppRoutes.login, from: '//evil.example'),
        AppRoutes.studentHome,
      );
    });

    test('staff pages follow the role permissions', () {
      expect(RouteGuard.redirect(const AuthState.authenticated(student), AppRoutes.staffStudents), AppRoutes.studentHome);
      expect(RouteGuard.redirect(const AuthState.authenticated(servant), AppRoutes.staffStudents), isNull);
      expect(RouteGuard.redirect(const AuthState.authenticated(servant), AppRoutes.staffFamilies), AppRoutes.servantHome);
      expect(RouteGuard.redirect(const AuthState.authenticated(secretary), AppRoutes.staffFamilies), isNull);
      expect(RouteGuard.redirect(const AuthState.authenticated(secretary), AppRoutes.staffEvents), isNull);
    });
  });
}
