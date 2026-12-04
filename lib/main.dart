import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'theme/app_theme.dart';
import 'screens/login_page.dart';
import 'screens/home_page.dart';
import 'screens/patients_page.dart';
import 'screens/new_patient_page.dart';
import 'screens/patient_file_page.dart';
import 'screens/session_form_page.dart';
import 'screens/calendar_page.dart';
import 'screens/payments_page.dart';
import 'screens/reports_page.dart';
import 'screens/expenses_page.dart';

void main() => runApp(const ConsultasApp());

class ConsultasApp extends StatelessWidget {
  const ConsultasApp({super.key});

  Route<dynamic> _route(RouteSettings settings) {
    Widget page;
    switch (settings.name) {
      case '/inicio':
        page = const HomePage();
        break;
      case '/pacientes':
        page = const PatientsPage();
        break;
      case '/pacientes/nuevo':
        page = const NewPatientPage();
        break;
      case '/expediente':
        page = PatientFilePage(patientId: settings.arguments as String);
        break;
      case '/sesion/nueva':
        page = SessionFormPage(patientId: settings.arguments as String);
        break;
      case '/calendario':
        page = const CalendarPage();
        break;
      case '/pagos':
        page = const PaymentsPage();
        break;
      case '/reportes':
        page = const ReportsPage();
        break;
      case '/egresos':
        page = const ExpensesPage();
        break;
      default:
        page = const LoginPage();
    }
    return PageRouteBuilder<void>(
      settings: settings,
      pageBuilder: (context, animation, secondary) => page,
      transitionDuration: Duration.zero,
      reverseTransitionDuration: Duration.zero,
    );
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Consultas terapéuticas',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      locale: const Locale('es', 'MX'),
      supportedLocales: const [Locale('es', 'MX'), Locale('es')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      initialRoute: '/',
      onGenerateRoute: _route,
    );
  }
}