import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/material.dart' as material show Text;
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'app_translations.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final preferences = SharedPreferencesAsync();
  try {
    AppState.instance.languageCode =
        await preferences.getString('farmmind_language') ?? 'en';
    AppState.instance.alertsEnabled =
        await preferences.getBool('farmmind_alerts') ?? true;
    AppState.instance.measurementSystem =
        await preferences.getString('farmmind_units') ?? 'Metric';
  } catch (_) {}
  runApp(const FarmMindApp());
}

const green = Color(0xFF237A48);
const ink = Color(0xFF20312A);
const muted = Color(0xFF77827B);
const canvas = Color(0xFFF4F6F1);
const apiBaseOverride = String.fromEnvironment('API_BASE_URL');
String get apiBase => apiBaseOverride.isNotEmpty
    ? apiBaseOverride
    : !kIsWeb && defaultTargetPlatform == TargetPlatform.android
    ? 'http://10.0.2.2:8080'
    : 'http://127.0.0.1:8080';
const aiServiceOverride = String.fromEnvironment('AI_SERVICE_URL');
String get aiServiceBase => aiServiceOverride.isNotEmpty
    ? aiServiceOverride
    : !kIsWeb && defaultTargetPlatform == TargetPlatform.android
    ? 'http://10.0.2.2:8000'
    : 'http://127.0.0.1:8000';
const chartGreen = Color(0xFF23814E);
const chartAmber = Color(0xFFD9A441);
const chartRed = Color(0xFFD9745F);

class FarmMindApp extends StatelessWidget {
  const FarmMindApp({super.key});
  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: AppState.instance,
    builder: (context, _) => MaterialApp(
      title: 'FarmMind',
      locale: Locale(AppState.instance.languageCode),
      supportedLocales: const [Locale('en'), Locale('ar')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      debugShowCheckedModeBanner: false,
      builder: (context, child) => DefaultTextStyle.merge(
        style: const TextStyle(decoration: TextDecoration.none),
        child: MediaQuery.withClampedTextScaling(
          minScaleFactor: 0.9,
          maxScaleFactor: 1.3,
          child: child!,
        ),
      ),
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: canvas,
        colorScheme: ColorScheme.fromSeed(
          seedColor: green,
          primary: green,
          surface: Colors.white,
        ),
        fontFamily: 'Roboto',
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            backgroundColor: green,
            foregroundColor: Colors.white,
            minimumSize: const Size(48, 50),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
            textStyle: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
        snackBarTheme: SnackBarThemeData(
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        navigationBarTheme: NavigationBarThemeData(
          backgroundColor: Colors.white,
          indicatorColor: const Color(0xFFE5F0E5),
          labelTextStyle: WidgetStateProperty.resolveWith(
            (states) => TextStyle(
              color: states.contains(WidgetState.selected) ? green : muted,
              fontWeight: states.contains(WidgetState.selected)
                  ? FontWeight.w700
                  : FontWeight.w500,
              fontSize: 11,
            ),
          ),
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.white,
          foregroundColor: ink,
          elevation: 0,
          shape: Border(bottom: BorderSide(color: Color(0xFFE8EDE8))),
        ),
      ),
      home: const LoginScreen(),
    ),
  );
}

class Text extends StatelessWidget {
  const Text(
    this.data, {
    super.key,
    this.style,
    this.textAlign,
    this.maxLines,
    this.overflow,
    this.softWrap,
    this.textDirection,
    this.semanticsLabel,
    this.textWidthBasis,
    this.textHeightBehavior,
  });
  final String data;
  final TextStyle? style;
  final TextAlign? textAlign;
  final int? maxLines;
  final TextOverflow? overflow;
  final bool? softWrap;
  final TextDirection? textDirection;
  final String? semanticsLabel;
  final TextWidthBasis? textWidthBasis;
  final TextHeightBehavior? textHeightBehavior;

  @override
  Widget build(BuildContext context) => material.Text(
    translateUiText(data, AppState.instance.languageCode == 'ar'),
    style: style,
    textAlign: textAlign,
    maxLines: maxLines,
    overflow: overflow,
    softWrap: softWrap,
    textDirection: textDirection,
    semanticsLabel: semanticsLabel,
    textWidthBasis: textWidthBasis,
    textHeightBehavior: textHeightBehavior,
  );
}

class Farm {
  Farm(
    this.name,
    this.location,
    this.area, {
    this.crops = 0,
    this.id,
    this.soilType = 'Unknown',
    this.latitude,
    this.longitude,
  });
  String name, location;
  String soilType;
  double? latitude, longitude;
  double area;
  int crops;
  int? id;
}

class Crop {
  Crop(
    this.name,
    this.farm,
    this.date,
    this.moisture,
    this.status, {
    this.id,
    this.growthStage = 'Seedling',
  });
  String name, farm, date, status;
  String growthStage;
  int moisture;
  int? id;
}

class SoilReading {
  const SoilReading(this.measuredAt, this.moisture);
  final DateTime measuredAt;
  final int moisture;
}

class AppState extends ChangeNotifier {
  static final AppState instance = AppState._();
  AppState._();
  String farmer = 'Farmer';
  String languageCode = 'en';
  bool alertsEnabled = true;
  String measurementSystem = 'Metric';
  String? token;
  final farms = <Farm>[];
  final crops = <Crop>[];
  final history = <String>[];
  final soilReadings = <SoilReading>[];
  Map<String, double>? get primaryFarmCoordinates {
    for (final farm in farms) {
      if (farm.latitude != null && farm.longitude != null) {
        return {'latitude': farm.latitude!, 'longitude': farm.longitude!};
      }
    }
    return null;
  }

  void clearSession() {
    token = null;
    farmer = 'Farmer';
    farms.clear();
    crops.clear();
    history.clear();
    soilReadings.clear();
    notifyListeners();
  }

  String weatherUri() {
    final farm = farms.isEmpty ? null : farms.first;
    final coordinates = primaryFarmCoordinates;
    final uri = Uri.parse('$apiBase/api/weather');
    if (coordinates != null) {
      return uri
          .replace(
            queryParameters: {
              'latitude': '${coordinates['latitude']}',
              'longitude': '${coordinates['longitude']}',
            },
          )
          .toString();
    }
    if (farm != null && farm.location.trim().isNotEmpty) {
      return uri
          .replace(queryParameters: {'location': farm.location})
          .toString();
    }
    return uri.toString();
  }

  Future<void> setAlerts(bool value) async {
    alertsEnabled = value;
    notifyListeners();
    try {
      await SharedPreferencesAsync().setBool('farmmind_alerts', value);
    } catch (_) {}
  }

  Future<void> setMeasurementSystem(String value) async {
    measurementSystem = value;
    notifyListeners();
    try {
      await SharedPreferencesAsync().setString('farmmind_units', value);
    } catch (_) {}
  }

  Future<void> setLanguage(String value) async {
    if (value != 'en' && value != 'ar') return;
    if (languageCode == value) return;
    languageCode = value;
    notifyListeners();
    try {
      await SharedPreferencesAsync().setString('farmmind_language', value);
    } catch (_) {}
  }

  Map<String, String> get headers => {
    'Authorization': 'Bearer ${token ?? ''}',
    'Content-Type': 'application/json',
  };
  Future<void> loadFromApi() async {
    if (token == null) return;
    final fr = await http
        .get(Uri.parse('$apiBase/api/farms'), headers: headers)
        .timeout(const Duration(seconds: 10));
    final cr = await http
        .get(Uri.parse('$apiBase/api/crops'), headers: headers)
        .timeout(const Duration(seconds: 10));
    if (fr.statusCode != 200 || cr.statusCode != 200) {
      throw Exception('Could not sync your farms and crops.');
    }
    farms
      ..clear()
      ..addAll(
        (jsonDecode(fr.body) as List).map(
          (x) => Farm(
            x['name'],
            x['location'],
            (x['area'] as num).toDouble(),
            id: x['id'],
            soilType: x['soilType'] ?? 'Unknown',
            latitude: (x['latitude'] as num?)?.toDouble(),
            longitude: (x['longitude'] as num?)?.toDouble(),
          ),
        ),
      );
    crops
      ..clear()
      ..addAll(
        (jsonDecode(cr.body) as List).map(
          (x) => Crop(
            x['cropType'],
            x['farmName'],
            x['plantingDate'],
            -1,
            x['status'],
            id: x['id'],
            growthStage: x['growthStage'] ?? 'Seedling',
          ),
        ),
      );
    soilReadings.clear();
    history.clear();
    for (final c in crops) {
      if (c.id == null) continue;
      c.moisture = -1;
      try {
        final sm = await http.get(
          Uri.parse('$apiBase/api/soil-measurements/${c.id}'),
          headers: headers,
        );
        if (sm.statusCode == 200) {
          final readings = jsonDecode(sm.body) as List;
          c.moisture = -1;
          if (readings.isNotEmpty) {
            c.moisture = readings.first['moisturePercentage'];
            for (final reading in readings) {
              final measuredAt = DateTime.tryParse(
                reading['measurementDate']?.toString() ?? '',
              );
              final moisture = reading['moisturePercentage'];
              if (measuredAt != null && moisture is num) {
                soilReadings.add(
                  SoilReading(measuredAt.toLocal(), moisture.round()),
                );
              }
            }
          }
        }
        final scans = await http.get(
          Uri.parse('$apiBase/api/scans/${c.id}'),
          headers: headers,
        );
        if (scans.statusCode == 200) {
          for (final x in jsonDecode(scans.body) as List) {
            history.add('Plant scan · ${c.name} · ${x['predictedDisease']}');
          }
        }
        final irrigations = await http.get(
          Uri.parse('$apiBase/api/irrigation/${c.id}'),
          headers: headers,
        );
        if (irrigations.statusCode == 200) {
          final watering = jsonDecode(irrigations.body) as List;
          for (final x in watering) {
            history.add(
              'Irrigation recorded · ${c.name} · ${x['waterAmount']} L',
            );
          }
          if (watering.isNotEmpty) {
            final mostRecent = watering.first['irrigationDate'];
            if (mostRecent != null) {
              history.add('Last irrigation · ${c.name} · $mostRecent');
            }
          }
        }
      } catch (_) {
        c.moisture = -1;
      }
    }
    for (final f in farms) {
      f.crops = crops.where((c) => c.farm == f.name).length;
    }
    notifyListeners();
  }

  Future<void> addFarm(Farm f) async {
    if (token != null) {
      try {
        final r = await http.post(
          Uri.parse('$apiBase/api/farms'),
          headers: headers,
          body: jsonEncode({
            'name': f.name,
            'location': f.location,
            'area': f.area,
            'soilType': f.soilType,
            'latitude': f.latitude,
            'longitude': f.longitude,
          }),
        );
        if (r.statusCode == 201) f.id = jsonDecode(r.body)['id'];
      } catch (_) {}
    }
    farms.add(f);
    notifyListeners();
  }

  Future<void> updateFarm(Farm f) async {
    if (token != null && f.id != null) {
      try {
        await http.put(
          Uri.parse('$apiBase/api/farms/${f.id}'),
          headers: headers,
          body: jsonEncode({
            'name': f.name,
            'location': f.location,
            'area': f.area,
            'soilType': f.soilType,
            'latitude': f.latitude,
            'longitude': f.longitude,
          }),
        );
      } catch (_) {}
    }
    notifyListeners();
  }

  Future<void> deleteFarm(Farm f) async {
    if (token != null && f.id != null) {
      try {
        await http.delete(
          Uri.parse('$apiBase/api/farms/${f.id}'),
          headers: headers,
        );
      } catch (_) {}
    }
    farms.remove(f);
    crops.removeWhere((c) => c.farm == f.name);
    notifyListeners();
  }

  Future<void> recordSoil(Crop c, int moisture) async {
    if (token == null || c.id == null) {
      throw Exception('Sign in to save a soil reading.');
    }
    final response = await http
        .post(
          Uri.parse('$apiBase/api/soil-measurements'),
          headers: headers,
          body: jsonEncode({'cropId': c.id, 'moisturePercentage': moisture}),
        )
        .timeout(const Duration(seconds: 10));
    if (response.statusCode != 201) {
      throw Exception('The soil reading could not be saved.');
    }
    c.moisture = moisture;
    soilReadings.add(SoilReading(DateTime.now(), moisture));
    history.insert(0, 'Soil moisture updated · ${c.name} · Today');
    notifyListeners();
  }

  Future<void> deleteCrop(Crop c) async {
    if (token != null && c.id != null) {
      try {
        await http.delete(
          Uri.parse('$apiBase/api/crops/${c.id}'),
          headers: headers,
        );
      } catch (_) {}
    }
    crops.remove(c);
    final farm = farms.where((f) => f.name == c.farm);
    if (farm.isNotEmpty) farm.first.crops--;
    notifyListeners();
  }

  Future<void> updateCrop(Crop c) async {
    final farm = farms.where((f) => f.name == c.farm);
    if (token != null &&
        c.id != null &&
        farm.isNotEmpty &&
        farm.first.id != null) {
      try {
        await http.put(
          Uri.parse('$apiBase/api/crops/${c.id}'),
          headers: headers,
          body: jsonEncode({
            'farmId': farm.first.id,
            'cropType': c.name,
            'plantingDate':
                DateTime.tryParse(c.date)?.toIso8601String().substring(0, 10) ??
                DateTime.now().toIso8601String().substring(0, 10),
            'growthStage': c.growthStage,
            'status': c.status,
          }),
        );
      } catch (_) {}
    }
    if (token != null && c.id != null && c.moisture >= 0) {
      try {
        await http.post(
          Uri.parse('$apiBase/api/soil-measurements'),
          headers: headers,
          body: jsonEncode({'cropId': c.id, 'moisturePercentage': c.moisture}),
        );
      } catch (_) {}
    }
    notifyListeners();
  }

  Future<void> addCrop(Crop c) async {
    final found = farms.where((x) => x.name == c.farm);
    final farm = found.isEmpty ? null : found.first;
    if (token != null && farm?.id != null) {
      try {
        final r = await http.post(
          Uri.parse('$apiBase/api/crops'),
          headers: headers,
          body: jsonEncode({
            'farmId': farm!.id,
            'cropType': c.name,
            'plantingDate': DateTime.now().toIso8601String().substring(0, 10),
            'growthStage': c.growthStage,
            'status': c.status,
          }),
        );
        if (r.statusCode == 201) {
          c.id = jsonDecode(r.body)['id'];
          if (c.moisture >= 0) {
            await http.post(
              Uri.parse('$apiBase/api/soil-measurements'),
              headers: headers,
              body: jsonEncode({
                'cropId': c.id,
                'moisturePercentage': c.moisture,
              }),
            );
          }
        }
      } catch (_) {}
    }
    crops.add(c);
    if (farm != null) farm.crops++;
    history.insert(0, 'Crop added · ${c.name} · Today');
    notifyListeners();
  }

  Future<void> recordIrrigation(Crop c, double amount) async {
    if (token == null || c.id == null) {
      throw Exception('Sign in to save an irrigation record.');
    }
    final response = await http
        .post(
          Uri.parse('$apiBase/api/irrigation'),
          headers: headers,
          body: jsonEncode({
            'cropId': c.id,
            'waterAmount': amount,
            'soilMoisture': c.moisture < 0 ? null : c.moisture,
            'notes': c.moisture < 0
                ? 'Irrigation recorded without a soil sensor reading.'
                : 'Irrigation recorded with a manually entered soil reading.',
          }),
        )
        .timeout(const Duration(seconds: 10));
    if (response.statusCode != 201) {
      throw Exception('The irrigation record could not be saved.');
    }
    addEvent('Irrigation recorded · ${c.name} · Today');
  }

  void addEvent(String event) {
    history.insert(0, event);
    notifyListeners();
  }
}

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final email = TextEditingController(), pass = TextEditingController();
  bool loading = false;
  Future<void> login() async {
    setState(() => loading = true);
    AppState.instance.clearSession();
    try {
      final r = await http
          .post(
            Uri.parse('$apiBase/api/auth/login'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({'email': email.text, 'password': pass.text}),
          )
          .timeout(const Duration(seconds: 10));
      if (r.statusCode >= 400) {
        AppState.instance.clearSession();
        if (mounted) {
          setState(() => loading = false);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                r.statusCode < 500
                    ? 'Email or password is incorrect.'
                    : 'The server could not sign you in. Try again.',
              ),
            ),
          );
        }
        return;
      }
      final data = jsonDecode(r.body);
      AppState.instance.token = data['token'];
      AppState.instance.farmer = data['user']['fullName'];
      await AppState.instance.loadFromApi();
    } catch (_) {
      AppState.instance.clearSession();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('The server could not sign you in. Try again.'),
          ),
        );
      }
    }
    if (!mounted) return;
    setState(() => loading = false);
    if (AppState.instance.token != null) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const MainShell()),
      );
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(26),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Align(
                alignment: AlignmentDirectional.centerEnd,
                child: _LanguagePicker(),
              ),
              const SizedBox(height: 8),
              const BrandMark(),
              const SizedBox(height: 22),
              ClipRRect(
                borderRadius: BorderRadius.circular(24),
                child: SizedBox(
                  height: 170,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Image.asset(
                        'assets/images/farm_hero.jpg',
                        fit: BoxFit.cover,
                      ),
                      DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.transparent,
                              Colors.black.withValues(alpha: .62),
                            ],
                          ),
                        ),
                      ),
                      const Positioned(
                        left: 18,
                        bottom: 17,
                        right: 18,
                        child: Text(
                          'A healthier farm starts with a smarter plan.',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 19,
                            height: 1.2,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Text(
                'Welcome back',
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: ink,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Sign in to continue caring for your farm.',
                style: TextStyle(color: muted),
              ),
              const SizedBox(height: 28),
              Field(
                controller: email,
                label: 'Email address',
                icon: Icons.mail_outline,
              ),
              const SizedBox(height: 14),
              Field(
                controller: pass,
                label: 'Password',
                icon: Icons.lock_outline,
                obscure: true,
              ),
              const SizedBox(height: 22),
              FilledButton(
                onPressed: loading ? null : login,
                style: primaryButton,
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Text(
                    loading ? 'Connecting…' : 'Sign in',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              TextButton(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const RegisterScreen()),
                ),
                child: const Text('New to FarmMind?  Create account'),
              ),
              const SizedBox(height: 20),
              const Center(
                child: Text(
                  'Connect to the FarmMind server to sign in and sync your farm data.',
                  style: TextStyle(color: muted, fontSize: 12),
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});
  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final name = TextEditingController(),
      email = TextEditingController(),
      pass = TextEditingController();
  bool busy = false;
  Future<void> register() async {
    setState(() => busy = true);
    try {
      final r = await http
          .post(
            Uri.parse('$apiBase/api/auth/register'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'fullName': name.text,
              'email': email.text,
              'password': pass.text,
            }),
          )
          .timeout(const Duration(seconds: 6));
      if (r.statusCode >= 400) {
        throw Exception(
          (jsonDecode(r.body)['error'] ?? 'Could not create account')
              .toString(),
        );
      }
      final data = jsonDecode(r.body);
      AppState.instance.token = data['token'];
      AppState.instance.farmer = data['user']['fullName'];
      await AppState.instance.loadFromApi();
      if (!mounted) return;
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const MainShell()),
        (_) => false,
      );
    } catch (e) {
      AppState.instance.clearSession();
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Registration failed: $e')));
      }
    }
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Create account')),
    body: SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Align(
              alignment: AlignmentDirectional.centerEnd,
              child: _LanguagePicker(),
            ),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: Image.asset(
                'assets/images/seedling.jpg',
                height: 145,
                fit: BoxFit.cover,
              ),
            ),
            const SizedBox(height: 18),
            const Text(
              'Grow something great.',
              style: TextStyle(
                color: ink,
                fontWeight: FontWeight.w800,
                fontSize: 22,
              ),
            ),
            const SizedBox(height: 5),
            const Text(
              'Create your account and bring your farm into focus.',
              style: TextStyle(color: muted),
            ),
            const SizedBox(height: 20),
            Field(
              controller: name,
              label: 'Full name',
              icon: Icons.person_outline,
            ),
            const SizedBox(height: 14),
            Field(
              controller: email,
              label: 'Email address',
              icon: Icons.mail_outline,
            ),
            const SizedBox(height: 14),
            Field(
              controller: pass,
              label: 'Password · at least 8 characters',
              icon: Icons.lock_outline,
              obscure: true,
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                style: primaryButton,
                onPressed: busy ? null : register,
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Text(busy ? 'Creating account…' : 'Create account'),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class MainShell extends StatefulWidget {
  const MainShell({super.key});
  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int tab = 0;
  final pages = const [
    DashboardScreen(),
    FarmsScreen(),
    CropsScreen(),
    HistoryScreen(),
    ProfileScreen(),
  ];

  void _openMenuItem(String item) {
    Navigator.pop(context);
    switch (item) {
      case 'overview':
        setState(() => tab = 0);
        return;
      case 'farms':
        setState(() => tab = 1);
        return;
      case 'crops':
        setState(() => tab = 2);
        return;
      case 'history':
        setState(() => tab = 3);
        return;
      case 'settings':
        setState(() => tab = 4);
        return;
      case 'scanner':
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const ScanScreen()),
        );
        return;
      case 'irrigation':
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const IrrigationPlannerPage()),
        );
        return;
      case 'weather':
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const WeatherScreen()),
        );
        return;
    }
  }

  Future<void> _openSearch(BuildContext context) async {
    var query = '';
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) {
          final term = query.trim().toLowerCase();
          final state = AppState.instance;
          final farms = state.farms
              .where(
                (farm) => '${farm.name} ${farm.location}'
                    .toLowerCase()
                    .contains(term),
              )
              .toList();
          final crops = state.crops
              .where(
                (crop) =>
                    '${crop.name} ${crop.farm}'.toLowerCase().contains(term),
              )
              .toList();
          return AlertDialog(
            title: const Text('Search farms and crops'),
            content: SizedBox(
              width: 440,
              height: 360,
              child: Column(
                children: [
                  TextField(
                    autofocus: true,
                    onChanged: (value) => setDialogState(() => query = value),
                    decoration: inputDecoration(
                      Icons.search_rounded,
                    ).copyWith(hintText: 'Search farms and crops'),
                  ),
                  const SizedBox(height: 10),
                  Expanded(
                    child: term.isEmpty
                        ? const Center(child: Text('Type a farm or crop name'))
                        : ListView(
                            children: [
                              ...farms.map(
                                (farm) => ListTile(
                                  leading: const Icon(
                                    Icons.landscape_outlined,
                                    color: green,
                                  ),
                                  title: Text(farm.name),
                                  subtitle: Text(farm.location),
                                  onTap: () {
                                    Navigator.pop(dialogContext);
                                    setState(() => tab = 1);
                                  },
                                ),
                              ),
                              ...crops.map(
                                (crop) => ListTile(
                                  leading: const Icon(
                                    Icons.spa_outlined,
                                    color: green,
                                  ),
                                  title: Text(crop.name),
                                  subtitle: Text(crop.farm),
                                  onTap: () {
                                    Navigator.pop(dialogContext);
                                    setState(() => tab = 2);
                                  },
                                ),
                              ),
                              if (farms.isEmpty && crops.isEmpty)
                                const Padding(
                                  padding: EdgeInsets.all(12),
                                  child: Text('No matching farms or crops'),
                                ),
                            ],
                          ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _topBar(BuildContext context) {
    final state = AppState.instance;
    final arabic = state.languageCode == 'ar';
    return Container(
      height: 58,
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: Color(0xFFE8EDE8))),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1280),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Row(
              children: [
                Builder(
                  builder: (scaffoldContext) => IconButton(
                    tooltip: translateUiText('Open menu', arabic),
                    onPressed: () => Scaffold.of(scaffoldContext).openDrawer(),
                    icon: const Icon(Icons.menu_rounded),
                  ),
                ),
                Expanded(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: () => _openSearch(context),
                    child: Container(
                      height: 38,
                      padding: const EdgeInsets.symmetric(horizontal: 11),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEDF4EE),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.search_rounded,
                            size: 18,
                            color: muted,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              arabic
                                  ? 'ابحث عن مزرعة أو محصول'
                                  : 'Search farms and crops',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: muted,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                PopupMenuButton<String>(
                  tooltip: translateUiText('Choose your language', arabic),
                  initialValue: state.languageCode,
                  onSelected: state.setLanguage,
                  itemBuilder: (_) => const [
                    PopupMenuItem(value: 'en', child: Text('English')),
                    PopupMenuItem(value: 'ar', child: Text('Arabic')),
                  ],
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.language_rounded,
                          size: 19,
                          color: ink,
                        ),
                        const SizedBox(width: 3),
                        Text(
                          arabic ? 'عربي' : 'EN',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                IconButton(
                  tooltip: translateUiText('Notifications', arabic),
                  onPressed: () => setState(() => tab = 3),
                  icon: const Icon(Icons.notifications_none_rounded),
                ),
                IconButton(
                  tooltip: translateUiText('Profile', arabic),
                  onPressed: () => setState(() => tab = 4),
                  icon: CircleAvatar(
                    radius: 17,
                    backgroundColor: const Color(0xFFE3EFE6),
                    child: Text(
                      state.farmer.isEmpty
                          ? 'F'
                          : state.farmer[0].toUpperCase(),
                      style: const TextStyle(
                        color: green,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    drawer: Drawer(
      backgroundColor: const Color(0xFFFBFCFA),
      child: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 12, 16),
              child: Row(
                children: [
                  const Expanded(child: BrandMark(small: true)),
                  IconButton(
                    tooltip: translateUiText(
                      'Close menu',
                      AppState.instance.languageCode == 'ar',
                    ),
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(12, 14, 12, 12),
                children: [
                  _drawerHeading('Workspace'),
                  _drawerItem(
                    'Overview',
                    Icons.grid_view_rounded,
                    'overview',
                    selected: tab == 0,
                  ),
                  _drawerItem(
                    'My farms',
                    Icons.eco_outlined,
                    'farms',
                    selected: tab == 1,
                  ),
                  _drawerItem(
                    'Crop monitoring',
                    Icons.spa_outlined,
                    'crops',
                    selected: tab == 2,
                  ),
                  _drawerItem(
                    'Plant scanner',
                    Icons.center_focus_strong_rounded,
                    'scanner',
                  ),
                  const SizedBox(height: 14),
                  _drawerHeading('Manage'),
                  _drawerItem(
                    'Smart irrigation',
                    Icons.water_drop_outlined,
                    'irrigation',
                  ),
                  _drawerItem(
                    'Crop history',
                    Icons.history_rounded,
                    'history',
                    selected: tab == 3,
                  ),
                  _drawerItem('Weather', Icons.wb_sunny_outlined, 'weather'),
                  _drawerItem(
                    'Settings',
                    Icons.tune_rounded,
                    'settings',
                    selected: tab == 4,
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  const Icon(Icons.eco_outlined, color: green, size: 18),
                  const SizedBox(width: 8),
                  Text(
                    'FIELD INTELLIGENCE',
                    style: TextStyle(
                      color: muted,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      letterSpacing: .7,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
    body: SafeArea(
      child: Column(
        children: [
          AnimatedBuilder(
            animation: AppState.instance,
            builder: (context, _) => _topBar(context),
          ),
          Expanded(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1280),
                child: Navigator(
                  key: ValueKey(tab),
                  onGenerateRoute: (_) =>
                      MaterialPageRoute<void>(builder: (_) => pages[tab]),
                ),
              ),
            ),
          ),
        ],
      ),
    ),
    bottomNavigationBar: MediaQuery.sizeOf(context).width > 700
        ? null
        : SafeArea(
            top: false,
            child: Container(
              margin: const EdgeInsets.fromLTRB(12, 0, 12, 10),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: const Color(0xFFE8EDE6)),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x120D2416),
                    blurRadius: 20,
                    offset: Offset(0, 6),
                  ),
                ],
              ),
              clipBehavior: Clip.antiAlias,
              child: NavigationBar(
                height: 68,
                elevation: 0,
                backgroundColor: Colors.transparent,
                selectedIndex: tab,
                onDestinationSelected: (i) => setState(() => tab = i),
                destinations: [
                  NavigationDestination(
                    icon: Icon(Icons.grid_view_rounded),
                    label: translateUiText(
                      'Home',
                      AppState.instance.languageCode == 'ar',
                    ),
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.landscape_outlined),
                    label: translateUiText(
                      'Farms',
                      AppState.instance.languageCode == 'ar',
                    ),
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.spa_outlined),
                    label: translateUiText(
                      'Crops',
                      AppState.instance.languageCode == 'ar',
                    ),
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.timeline_rounded),
                    label: translateUiText(
                      'History',
                      AppState.instance.languageCode == 'ar',
                    ),
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.person_outline_rounded),
                    label: translateUiText(
                      'Profile',
                      AppState.instance.languageCode == 'ar',
                    ),
                  ),
                ],
              ),
            ),
          ),
  );

  Widget _drawerHeading(String title) => Padding(
    padding: const EdgeInsets.fromLTRB(12, 6, 12, 8),
    child: Text(
      translateUiText(
        title,
        AppState.instance.languageCode == 'ar',
      ).toUpperCase(),
      style: const TextStyle(
        color: muted,
        fontSize: 10,
        fontWeight: FontWeight.w800,
        letterSpacing: .8,
      ),
    ),
  );

  Widget _drawerItem(
    String label,
    IconData icon,
    String item, {
    bool selected = false,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 3),
    child: ListTile(
      dense: true,
      visualDensity: const VisualDensity(vertical: -1),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      selected: selected,
      selectedTileColor: const Color(0xFFDDF0DE),
      selectedColor: green,
      leading: Icon(icon, size: 19),
      title: Text(
        translateUiText(label, AppState.instance.languageCode == 'ar'),
        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
      ),
      trailing: item == 'scanner'
          ? const Icon(Icons.circle, size: 7, color: green)
          : null,
      onTap: () => _openMenuItem(item),
    ),
  );
}

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});
  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: AppState.instance,
    builder: (context, _) {
      final s = AppState.instance;
      return ListView(
        padding: EdgeInsets.fromLTRB(
          20,
          18,
          20,
          MediaQuery.sizeOf(context).width > 700 ? 24 : 100,
        ),
        children: [
          const PageTitle('Overview', 'Your fields, at a glance'),
          const SizedBox(height: 16),
          DashboardHero(
            farmer: s.farmer,
            onOpenCrops: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const CropListPage()),
            ),
          ),
          const SizedBox(height: 16),
          LayoutBuilder(
            builder: (context, constraints) {
              final wide = constraints.maxWidth > 960;
              final totalArea = s.farms.fold<double>(
                0,
                (sum, farm) => sum + farm.area,
              );
              final healthy = s.crops
                  .where((c) => c.status == 'Healthy')
                  .length;
              final metricWidth = wide
                  ? (constraints.maxWidth - 36) / 4
                  : (constraints.maxWidth - 12) / 2;
              return Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  SizedBox(
                    width: metricWidth,
                    child: MetricCard(
                      title: 'Total farms',
                      value: '${s.farms.length}',
                      note:
                          '${totalArea.toStringAsFixed(totalArea % 1 == 0 ? 0 : 1)} ha managed',
                      icon: Icons.agriculture_rounded,
                      color: green,
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const FarmsScreen()),
                      ),
                    ),
                  ),
                  SizedBox(
                    width: metricWidth,
                    child: MetricCard(
                      title: 'Active crops',
                      value: '${s.crops.length}',
                      note: 'Across all fields',
                      icon: Icons.spa_rounded,
                      color: const Color(0xFF39865B),
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const CropsScreen()),
                      ),
                    ),
                  ),
                  SizedBox(
                    width: metricWidth,
                    child: MetricCard(
                      title: 'Healthy crops',
                      value: '$healthy',
                      note:
                          '${s.crops.isEmpty ? 0 : (healthy * 100 / s.crops.length).round()}% of crops',
                      icon: Icons.verified_rounded,
                      color: chartGreen,
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const CropListPage()),
                      ),
                    ),
                  ),
                  SizedBox(
                    width: metricWidth,
                    child: MetricCard(
                      title: 'Need attention',
                      value: '${s.crops.length - healthy}',
                      note: 'Review recommended',
                      icon: Icons.warning_amber_rounded,
                      color: chartAmber,
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const CropListPage()),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 24),
          LayoutBuilder(
            builder: (context, constraints) {
              final wide = constraints.maxWidth > 980;
              final chartWidth = wide
                  ? (constraints.maxWidth - 16) * .64
                  : constraints.maxWidth;
              final sideWidth = wide
                  ? constraints.maxWidth - chartWidth - 16
                  : constraints.maxWidth;
              return Wrap(
                spacing: 16,
                runSpacing: 16,
                children: [
                  SizedBox(
                    width: chartWidth,
                    child: CropHealthPanel(
                      crops: s.crops,
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const CropListPage()),
                      ),
                    ),
                  ),
                  SizedBox(
                    width: sideWidth,
                    child: WeatherCard(
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const WeatherScreen(),
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 16),
          LayoutBuilder(
            builder: (context, constraints) {
              final wide = constraints.maxWidth > 980;
              final firstWidth = wide
                  ? (constraints.maxWidth - 16) * .56
                  : constraints.maxWidth;
              final secondWidth = wide
                  ? constraints.maxWidth - firstWidth - 16
                  : constraints.maxWidth;
              return Wrap(
                spacing: 16,
                runSpacing: 16,
                children: [
                  SizedBox(
                    width: firstWidth,
                    child: SoilMoisturePanel(
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const IrrigationPlannerPage(),
                        ),
                      ),
                    ),
                  ),
                  SizedBox(
                    width: secondWidth,
                    child: RecentActivityPanel(
                      history: s.history,
                      crops: s.crops,
                      onActivityTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const HistoryScreen(),
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 16),
          QuickActionsPanel(
            onScan: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const ScanScreen()),
            ),
            onFarm: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const AddFarmScreen()),
            ),
            onCrop: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const AddCropScreen()),
            ),
            onIrrigation: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const IrrigationPlannerPage()),
            ),
          ),
        ],
      );
    },
  );
}

class CropInspirationRail extends StatelessWidget {
  const CropInspirationRail({super.key});
  @override
  Widget build(BuildContext context) => SizedBox(
    height: 154,
    child: ListView(
      scrollDirection: Axis.horizontal,
      children: [
        _InspirationCard(
          title: 'Tomatoes',
          subtitle: 'Greenhouse favorite',
          image: 'tomatoes.jpg',
          crop: 'Tomato',
        ),
        _InspirationCard(
          title: 'Sweet corn',
          subtitle: 'Field essential',
          image: 'corn.jpg',
          crop: 'Corn',
        ),
        _InspirationCard(
          title: 'Wheat',
          subtitle: 'A staple crop',
          image: 'wheat.jpg',
          crop: 'Wheat',
        ),
        _InspirationCard(
          title: 'New growth',
          subtitle: 'Start a seedling',
          image: 'seedling.jpg',
          crop: 'Potato',
        ),
      ],
    ),
  );
}

class _InspirationCard extends StatelessWidget {
  const _InspirationCard({
    required this.title,
    required this.subtitle,
    required this.image,
    required this.crop,
  });
  final String title, subtitle, image, crop;
  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: () => Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => AddCropScreen(initialType: crop)),
    ),
    child: Container(
      width: 148,
      margin: const EdgeInsets.only(right: 11),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: const Color(0xFFE9EEE7)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
            child: Image.asset(
              'assets/images/$image',
              height: 91,
              width: double.infinity,
              fit: BoxFit.cover,
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 7, 8, 0),
            child: Text(
              title,
              style: const TextStyle(
                color: ink,
                fontSize: 13,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 1, 8, 0),
            child: Text(
              subtitle,
              style: const TextStyle(color: muted, fontSize: 10),
            ),
          ),
        ],
      ),
    ),
  );
}

class FieldHeroCard extends StatelessWidget {
  const FieldHeroCard({super.key});
  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(24),
    child: SizedBox(
      height: 190,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset('assets/images/farm_hero.jpg', fit: BoxFit.cover),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.centerRight,
                end: Alignment.centerLeft,
                colors: [
                  Colors.black.withValues(alpha: .02),
                  const Color(0xDD173A28),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(19),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: .18),
                    borderRadius: BorderRadius.circular(30),
                  ),
                  child: const Text(
                    'FARMMIND FIELD NOTES',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      letterSpacing: 1,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(height: 9),
                const Text(
                  'Grow with confidence.',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 23,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 3),
                const Text(
                  'Keep every crop healthy, season after season.',
                  style: TextStyle(color: Color(0xFFE6F0E8), fontSize: 12),
                ),
                const SizedBox(height: 11),
                SizedBox(
                  height: 34,
                  child: FilledButton.tonalIcon(
                    style: FilledButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: green,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                    ),
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const ScanScreen()),
                    ),
                    icon: const Icon(Icons.center_focus_strong, size: 16),
                    label: const Text(
                      'Check a plant',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class DashboardHero extends StatelessWidget {
  const DashboardHero({super.key, required this.farmer, this.onOpenCrops});
  final String farmer;
  final VoidCallback? onOpenCrops;
  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(15),
    child: SizedBox(
      height: MediaQuery.sizeOf(context).width > 700 ? 236 : 204,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset('assets/images/dashboard_fields.jpg', fit: BoxFit.cover),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
                colors: [
                  const Color(0xDD13261B),
                  const Color(0x66303A2C),
                  Colors.transparent,
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                const Text(
                  'FIELD REPORT · TODAY',
                  style: TextStyle(
                    color: Color(0xFFA6E3BA),
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1,
                  ),
                ),
                const SizedBox(height: 7),
                Text(
                  'Good morning, ${farmer.split(' ').first}!',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 25,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 5),
                const Text(
                  "Here is your farm's health overview.",
                  style: TextStyle(color: Colors.white, fontSize: 12),
                ),
                const SizedBox(height: 13),
                Wrap(
                  spacing: 9,
                  children: [
                    SizedBox(
                      height: 38,
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFF91E8B2),
                          foregroundColor: const Color(0xFF173826),
                        ),
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const ScanScreen()),
                        ),
                        icon: const Icon(Icons.center_focus_strong, size: 17),
                        label: const Text(
                          'Scan a plant',
                          style: TextStyle(fontSize: 12),
                        ),
                      ),
                    ),
                    SizedBox(
                      height: 38,
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: const BorderSide(color: Color(0xAAFFFFFF)),
                        ),
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const CropListPage(),
                          ),
                        ),
                        icon: const Icon(Icons.arrow_forward_rounded, size: 16),
                        label: const Text(
                          'View crops',
                          style: TextStyle(fontSize: 12),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class CropHealthPanel extends StatelessWidget {
  const CropHealthPanel({super.key, required this.crops, this.onTap});
  final List<Crop> crops;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) {
    final critical = crops
        .where((c) => c.moisture >= 0 && c.moisture < 20)
        .length;
    final attention = crops
        .where(
          (c) => c.status != 'Healthy' && !(c.moisture >= 0 && c.moisture < 20),
        )
        .length;
    final healthy = crops.length - attention - critical;
    return CardShell(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionHeading(
            'Crop health overview',
            detail: 'Share of crops by status · sample trend',
          ),
          const SizedBox(height: 14),
          if (crops.isEmpty)
            const _DashboardEmpty(
              message: 'Add crops to see their health overview.',
            )
          else ...[
            const SizedBox(height: 4),
            _CropHealthTrendChart(
              currentHealthy: healthy,
              currentAttention: attention,
              currentCritical: critical,
            ),
          ],
        ],
      ),
    );
  }
}

class _CropHealthTrendChart extends StatefulWidget {
  const _CropHealthTrendChart({
    required this.currentHealthy,
    required this.currentAttention,
    required this.currentCritical,
  });

  final int currentHealthy;
  final int currentAttention;
  final int currentCritical;

  @override
  State<_CropHealthTrendChart> createState() => _CropHealthTrendChartState();
}

class _CropHealthTrendChartState extends State<_CropHealthTrendChart> {
  int selectedMonth = 3;

  static const months = ['Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov'];
  static const healthyTrend = [74.0, 78.0, 72.0, 81.0, 86.0, 83.0];
  static const attentionTrend = [18.0, 15.0, 20.0, 14.0, 11.0, 13.0];
  static const criticalTrend = [8.0, 7.0, 8.0, 5.0, 3.0, 4.0];

  @override
  Widget build(BuildContext context) {
    final arabic = AppState.instance.languageCode == 'ar';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: 238,
          width: double.infinity,
          child: LayoutBuilder(
            builder: (context, constraints) {
              void selectAt(double dx) {
                const left = 38.0;
                const right = 12.0;
                final plotWidth = constraints.maxWidth - left - right;
                final index = ((dx - left) / plotWidth * (months.length - 1))
                    .round()
                    .clamp(0, months.length - 1);
                if (index != selectedMonth) {
                  setState(() => selectedMonth = index);
                }
              }

              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapDown: (details) => selectAt(details.localPosition.dx),
                onHorizontalDragUpdate: (details) =>
                    selectAt(details.localPosition.dx),
                child: MouseRegion(
                  onHover: (event) => selectAt(event.localPosition.dx),
                  child: CustomPaint(
                    size: Size(constraints.maxWidth, 238),
                    painter: _CropHealthTrendPainter(
                      selectedMonth: selectedMonth,
                      isArabic: arabic,
                      months: [
                        'Jun',
                        'Jul',
                        'Aug',
                        'Sep',
                        'Oct',
                        'Nov',
                      ].map((month) => translateUiText(month, arabic)).toList(),
                      healthy: healthyTrend,
                      attention: attentionTrend,
                      critical: criticalTrend,
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 14,
          runSpacing: 8,
          children: [
            _LegendDot(
              color: chartGreen,
              label: 'Healthy',
              value: widget.currentHealthy,
            ),
            _LegendDot(
              color: chartAmber,
              label: 'Needs attention',
              value: widget.currentAttention,
            ),
            _LegendDot(
              color: chartRed,
              label: 'Low moisture',
              value: widget.currentCritical,
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          'Example 6-month trend; monthly health history is not recorded yet.',
          style: const TextStyle(color: muted, fontSize: 10),
        ),
      ],
    );
  }
}

class _CropHealthTrendPainter extends CustomPainter {
  const _CropHealthTrendPainter({
    required this.selectedMonth,
    required this.isArabic,
    required this.months,
    required this.healthy,
    required this.attention,
    required this.critical,
  });

  final int selectedMonth;
  final bool isArabic;
  final List<String> months;
  final List<double> healthy;
  final List<double> attention;
  final List<double> critical;

  static const _left = 38.0;
  static const _right = 10.0;
  static const _top = 10.0;
  static const _bottom = 28.0;

  @override
  void paint(Canvas canvas, Size size) {
    final chart = Rect.fromLTRB(
      _left,
      _top,
      size.width - _right,
      size.height - _bottom,
    );
    final gridPaint = Paint()
      ..color = const Color(0xFFE7ECE8)
      ..strokeWidth = 1;

    for (var i = 0; i <= 4; i++) {
      final value = 100 - i * 25;
      final y = chart.top + chart.height * i / 4;
      for (var x = chart.left; x < chart.right; x += 8) {
        canvas.drawLine(
          Offset(x, y),
          Offset((x + 4).clamp(x, chart.right), y),
          gridPaint,
        );
      }
      _drawText(
        canvas,
        '$value%',
        Offset(0, y - 6),
        const TextStyle(color: muted, fontSize: 10),
        width: _left - 5,
        align: TextAlign.left,
      );
    }

    final healthyPoints = _points(healthy, chart);
    final healthyPath = _smoothPath(healthyPoints);
    final fillPath = Path.from(healthyPath)
      ..lineTo(healthyPoints.last.dx, chart.bottom)
      ..lineTo(healthyPoints.first.dx, chart.bottom)
      ..close();
    canvas.drawPath(
      fillPath,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            chartGreen.withValues(alpha: .22),
            chartGreen.withValues(alpha: .015),
          ],
        ).createShader(chart),
    );

    _drawSeries(canvas, chart, healthy, chartGreen, 2.6);
    _drawSeries(canvas, chart, attention, chartAmber, 2.0);
    _drawSeries(canvas, chart, critical, chartRed, 2.0);

    for (var i = 0; i < months.length; i++) {
      final x = chart.left + chart.width * i / (months.length - 1);
      _drawText(
        canvas,
        months[i],
        Offset(x - 18, chart.bottom + 9),
        const TextStyle(color: muted, fontSize: 10),
        width: 36,
        align: TextAlign.center,
      );
    }

    final selectedX =
        chart.left + chart.width * selectedMonth / (months.length - 1);
    final selectedValues = [
      healthy[selectedMonth],
      attention[selectedMonth],
      critical[selectedMonth],
    ];
    final selectedColors = [chartGreen, chartAmber, chartRed];
    for (var i = 0; i < selectedValues.length; i++) {
      final y = chart.bottom - chart.height * selectedValues[i] / 100;
      canvas.drawCircle(
        Offset(selectedX, y),
        4.4,
        Paint()..color = Colors.white,
      );
      canvas.drawCircle(
        Offset(selectedX, y),
        3.1,
        Paint()..color = selectedColors[i],
      );
    }
    _drawTooltip(canvas, chart, selectedX, selectedValues, selectedColors);
  }

  List<Offset> _points(List<double> values, Rect chart) => List.generate(
    values.length,
    (i) => Offset(
      chart.left + chart.width * i / (values.length - 1),
      chart.bottom - chart.height * values[i] / 100,
    ),
  );

  Path _smoothPath(List<Offset> points) {
    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (var i = 1; i < points.length; i++) {
      final previous = points[i - 1];
      final current = points[i];
      final middle = (previous.dx + current.dx) / 2;
      path.cubicTo(
        middle,
        previous.dy,
        middle,
        current.dy,
        current.dx,
        current.dy,
      );
    }
    return path;
  }

  void _drawSeries(
    Canvas canvas,
    Rect chart,
    List<double> values,
    Color color,
    double width,
  ) {
    canvas.drawPath(
      _smoothPath(_points(values, chart)),
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  void _drawTooltip(
    Canvas canvas,
    Rect chart,
    double pointX,
    List<double> values,
    List<Color> colors,
  ) {
    const width = 122.0;
    const height = 88.0;
    final left = pointX + width + 16 > chart.right
        ? pointX - width - 12
        : pointX + 12;
    final top = (chart.top + 28).clamp(chart.top, chart.bottom - height);
    final rect = Rect.fromLTWH(left, top, width, height);
    canvas.drawShadow(
      Path()..addRRect(RRect.fromRectAndRadius(rect, const Radius.circular(9))),
      Colors.black26,
      5,
      true,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, const Radius.circular(9)),
      Paint()..color = Colors.white,
    );
    _drawText(
      canvas,
      months[selectedMonth],
      Offset(left + 10, top + 8),
      const TextStyle(color: ink, fontSize: 10, fontWeight: FontWeight.w700),
      width: width - 20,
    );
    final labels = ['Healthy', 'Needs attention', 'Critical'];
    for (var i = 0; i < labels.length; i++) {
      final label = translateUiText(labels[i], isArabic);
      _drawText(
        canvas,
        '$label · ${values[i].round()}%',
        Offset(left + 10, top + 30 + i * 17),
        TextStyle(color: colors[i], fontSize: 10),
        width: width - 20,
      );
    }
  }

  void _drawText(
    Canvas canvas,
    String value,
    Offset offset,
    TextStyle style, {
    required double width,
    TextAlign align = TextAlign.left,
  }) {
    final painter = TextPainter(
      text: TextSpan(text: value, style: style),
      textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
      textAlign: align,
      maxLines: 1,
      ellipsis: '…',
    )..layout(maxWidth: width);
    painter.paint(canvas, offset);
  }

  @override
  bool shouldRepaint(covariant _CropHealthTrendPainter old) =>
      selectedMonth != old.selectedMonth || isArabic != old.isArabic;
}

class SoilMoisturePanel extends StatelessWidget {
  const SoilMoisturePanel({super.key, this.onTap});
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) {
    final today = DateUtils.dateOnly(DateTime.now());
    final weekStart = today.subtract(Duration(days: today.weekday - 1));
    final daily = List<List<int>>.generate(7, (_) => <int>[]);
    for (final reading in AppState.instance.soilReadings) {
      final day = DateUtils.dateOnly(reading.measuredAt);
      final index = day.difference(weekStart).inDays;
      if (index >= 0 && index < 7) daily[index].add(reading.moisture);
    }
    final weeklyReadings = daily
        .map<int?>(
          (values) => values.isEmpty
              ? null
              : (values.reduce((a, b) => a + b) / values.length).round(),
        )
        .toList();
    return CardShell(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionHeading(
            'Soil moisture',
            detail: 'This week vs 60% target',
          ),
          const SizedBox(height: 12),
          if (!weeklyReadings.any((reading) => reading != null))
            const _DashboardEmpty(
              message:
                  'Record a soil reading to see this week’s moisture trend.',
            )
          else ...[
            SizedBox(
              height: 245,
              child: _WeeklySoilMoistureChart(
                readings: weeklyReadings,
                isArabic: AppState.instance.languageCode == 'ar',
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _WeeklySoilMoistureChart extends StatefulWidget {
  const _WeeklySoilMoistureChart({
    required this.readings,
    required this.isArabic,
  });
  final List<int?> readings;
  final bool isArabic;

  @override
  State<_WeeklySoilMoistureChart> createState() =>
      _WeeklySoilMoistureChartState();
}

class _WeeklySoilMoistureChartState extends State<_WeeklySoilMoistureChart> {
  int? selectedDay;

  int _indexAt(double x, double width) {
    const left = 42.0, right = 8.0;
    final chartWidth = width - left - right;
    if (chartWidth <= 0) return 0;
    return ((x - left) / chartWidth * 6).round().clamp(0, 6).toInt();
  }

  void _selectAt(double x, double width) {
    final index = _indexAt(x, width);
    if (widget.readings[index] != null && selectedDay != index) {
      setState(() => selectedDay = index);
    }
  }

  @override
  Widget build(BuildContext context) {
    selectedDay ??= widget.readings.lastIndexWhere((value) => value != null);
    if (selectedDay! < 0 || widget.readings[selectedDay!] == null) {
      selectedDay = widget.readings.indexWhere((value) => value != null);
    }
    return LayoutBuilder(
      builder: (context, constraints) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (details) =>
            _selectAt(details.localPosition.dx, constraints.maxWidth),
        onHorizontalDragUpdate: (details) =>
            _selectAt(details.localPosition.dx, constraints.maxWidth),
        child: CustomPaint(
          size: Size(constraints.maxWidth, 245),
          painter: _WeeklySoilMoisturePainter(
            widget.readings,
            selectedDay: selectedDay,
            isArabic: widget.isArabic,
          ),
        ),
      ),
    );
  }
}

class RecentActivityPanel extends StatelessWidget {
  const RecentActivityPanel({
    super.key,
    required this.history,
    required this.crops,
    this.onActivityTap,
  });
  final List<String> history;
  final List<Crop> crops;
  final VoidCallback? onActivityTap;
  @override
  Widget build(BuildContext context) => CardShell(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeading(
          'Recent activity',
          action: 'View all',
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const HistoryScreen()),
          ),
        ),
        const SizedBox(height: 8),
        if (history.isEmpty)
          const _DashboardEmpty(
            message: 'Your crop checks and irrigation notes will appear here.',
          )
        else
          ...history
              .take(4)
              .map((event) => ActivityTile(text: event, onTap: onActivityTap)),
        if (history.isEmpty && crops.isNotEmpty)
          ...crops
              .take(2)
              .map(
                (crop) => ActivityTile(
                  text: '${crop.name} · ${crop.status}',
                  onTap: onActivityTap,
                ),
              ),
      ],
    ),
  );
}

class QuickActionsPanel extends StatelessWidget {
  const QuickActionsPanel({
    super.key,
    required this.onScan,
    required this.onFarm,
    required this.onCrop,
    required this.onIrrigation,
  });
  final VoidCallback onScan, onFarm, onCrop, onIrrigation;
  @override
  Widget build(BuildContext context) {
    final actions = [
      ('Scan a plant', Icons.center_focus_strong_rounded, onScan),
      ('Add a farm', Icons.agriculture_rounded, onFarm),
      ('Add a crop', Icons.add_rounded, onCrop),
      ('Check irrigation', Icons.water_drop_rounded, onIrrigation),
    ];
    return CardShell(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionHeading('Quick actions'),
          const SizedBox(height: 11),
          LayoutBuilder(
            builder: (context, constraints) {
              final width = (constraints.maxWidth - 10) / 2;
              return Wrap(
                spacing: 10,
                runSpacing: 10,
                children: actions
                    .map(
                      (action) => SizedBox(
                        width: width,
                        child: InkWell(
                          onTap: action.$3,
                          borderRadius: BorderRadius.circular(14),
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              border: Border.all(
                                color: const Color(0xFFE6EBE4),
                              ),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  width: 38,
                                  height: 38,
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFE5F0E5),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Icon(
                                    action.$2,
                                    color: green,
                                    size: 19,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  action.$1,
                                  style: const TextStyle(
                                    color: ink,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    )
                    .toList(),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _DashboardEmpty extends StatelessWidget {
  const _DashboardEmpty({required this.message});
  final String message;
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 24),
    decoration: BoxDecoration(
      color: const Color(0xFFF5F7F4),
      borderRadius: BorderRadius.circular(14),
    ),
    child: Column(
      children: [
        const Icon(Icons.eco_outlined, color: green, size: 28),
        const SizedBox(height: 7),
        Text(
          message,
          textAlign: TextAlign.center,
          style: const TextStyle(color: muted, fontSize: 12, height: 1.4),
        ),
      ],
    ),
  );
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({
    required this.color,
    required this.label,
    required this.value,
  });
  final Color color;
  final String label;
  final int value;
  @override
  Widget build(BuildContext context) => Row(
    children: [
      Container(
        width: 9,
        height: 9,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      ),
      const SizedBox(width: 8),
      Expanded(
        child: Text(label, style: const TextStyle(color: muted, fontSize: 11)),
      ),
      Text(
        '$value',
        style: const TextStyle(
          color: ink,
          fontSize: 12,
          fontWeight: FontWeight.w800,
        ),
      ),
    ],
  );
}

class _WeeklySoilMoisturePainter extends CustomPainter {
  const _WeeklySoilMoisturePainter(
    this.readings, {
    required this.selectedDay,
    required this.isArabic,
  });
  final List<int?> readings;
  final int? selectedDay;
  final bool isArabic;

  static const _days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  static const _shortArabicDays = [
    'إثن',
    'ثلا',
    'أرب',
    'خمي',
    'جمع',
    'سبت',
    'أحد',
  ];
  static const _lineColor = Color(0xFF27AFC4);

  TextPainter _text(
    String value,
    TextStyle style, {
    TextAlign align = TextAlign.left,
  }) {
    final painter = TextPainter(
      text: TextSpan(text: value, style: style),
      textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
      textAlign: align,
      maxLines: 1,
    )..layout();
    return painter;
  }

  Offset _pointFor(int index, int moisture, Rect chart) {
    final x = chart.left + chart.width * index / 6;
    final y =
        chart.bottom -
        chart.height * ((moisture - 30) / 50).clamp(0.0, 1.0).toDouble();
    return Offset(x, y);
  }

  @override
  void paint(Canvas canvas, Size size) {
    const left = 42.0, right = 8.0, top = 10.0, bottom = 36.0;
    final chart = Rect.fromLTRB(
      left,
      top,
      size.width - right,
      size.height - bottom,
    );
    if (chart.width <= 0 || chart.height <= 0) return;

    for (final value in const [80, 60, 45, 30]) {
      final y = chart.bottom - chart.height * ((value - 30) / 50);
      final isTarget = value == 60;
      final paint = Paint()
        ..color = isTarget ? const Color(0xFF64756D) : const Color(0xFFE3E9E4)
        ..strokeWidth = isTarget ? 1.2 : 1;
      final dash = isTarget ? 7.0 : 3.0;
      for (var x = chart.left; x < chart.right; x += dash + 4) {
        canvas.drawLine(
          Offset(x, y),
          Offset((x + dash).clamp(chart.left, chart.right), y),
          paint,
        );
      }
      final tick = _text('$value', const TextStyle(fontSize: 11, color: muted));
      tick.paint(
        canvas,
        Offset(chart.left - tick.width - 8, y - tick.height / 2),
      );
    }

    for (var i = 0; i < _days.length; i++) {
      final day = isArabic ? _shortArabicDays[i] : _days[i];
      final dayPainter = _text(
        day,
        const TextStyle(fontSize: 10, color: muted),
      );
      dayPainter.paint(
        canvas,
        Offset(
          chart.left + chart.width * i / 6 - dayPainter.width / 2,
          chart.bottom + 8,
        ),
      );
    }

    final valid = <int>[];
    for (var i = 0; i < readings.length && i < 7; i++) {
      if (readings[i] != null) valid.add(i);
    }
    if (valid.isEmpty) return;

    final path = Path();
    for (var i = 0; i < valid.length; i++) {
      final index = valid[i];
      final point = _pointFor(index, readings[index]!, chart);
      if (i == 0) {
        path.moveTo(point.dx, point.dy);
      } else {
        final prevIndex = valid[i - 1];
        final previous = _pointFor(prevIndex, readings[prevIndex]!, chart);
        final midpoint = (previous.dx + point.dx) / 2;
        path.cubicTo(
          midpoint,
          previous.dy,
          midpoint,
          point.dy,
          point.dx,
          point.dy,
        );
      }
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = _lineColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );

    for (final index in valid) {
      final point = _pointFor(index, readings[index]!, chart);
      canvas.drawCircle(point, 4.2, Paint()..color = _lineColor);
      canvas.drawCircle(point, 2.2, Paint()..color = Colors.white);
    }

    final selected = selectedDay;
    if (selected == null ||
        selected < 0 ||
        selected >= readings.length ||
        readings[selected] == null) {
      return;
    }
    final point = _pointFor(selected, readings[selected]!, chart);
    final cursorPaint = Paint()
      ..color = const Color(0xFFC9D0CB)
      ..strokeWidth = 1;
    canvas.drawLine(
      Offset(point.dx, chart.top),
      Offset(point.dx, chart.bottom),
      cursorPaint,
    );
    final targetPoint = _pointFor(selected, 60, chart);
    canvas.drawCircle(
      targetPoint,
      3.2,
      Paint()..color = const Color(0xFF65766E),
    );
    canvas.drawCircle(point, 5.2, Paint()..color = Colors.white);
    canvas.drawCircle(point, 3.6, Paint()..color = _lineColor);

    const tipWidth = 112.0, tipHeight = 92.0;
    final tipX = point.dx + tipWidth + 10 > chart.right
        ? point.dx - tipWidth - 9
        : point.dx + 9;
    final tipY = (point.dy - tipHeight / 2)
        .clamp(chart.top, chart.bottom - tipHeight)
        .toDouble();
    final tip = Rect.fromLTWH(tipX, tipY, tipWidth, tipHeight);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        tip.shift(const Offset(0, 2)),
        const Radius.circular(9),
      ),
      Paint()..color = const Color(0x12000000),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(tip, const Radius.circular(9)),
      Paint()..color = Colors.white,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(tip, const Radius.circular(9)),
      Paint()
        ..color = const Color(0xFFE2E9E3)
        ..style = PaintingStyle.stroke,
    );
    final dayText = _text(
      translateUiText(_days[selected], isArabic),
      const TextStyle(fontSize: 11, color: ink, fontWeight: FontWeight.w600),
    );
    dayText.paint(canvas, Offset(tip.left + 10, tip.top + 10));
    final targetText = _text(
      '${translateUiText('Target', isArabic)}: 60',
      const TextStyle(fontSize: 10, color: muted),
    );
    targetText.paint(canvas, Offset(tip.left + 10, tip.top + 35));
    final moistureText = _text(
      '${translateUiText('Moisture', isArabic)}: ${readings[selected]}',
      const TextStyle(
        fontSize: 10,
        color: _lineColor,
        fontWeight: FontWeight.w600,
      ),
    );
    moistureText.paint(canvas, Offset(tip.left + 10, tip.top + 60));
  }

  @override
  bool shouldRepaint(covariant _WeeklySoilMoisturePainter old) =>
      readings.toString() != old.readings.toString() ||
      selectedDay != old.selectedDay ||
      isArabic != old.isArabic;
}

class WeatherCard extends StatefulWidget {
  const WeatherCard({super.key, this.onTap});
  final VoidCallback? onTap;
  @override
  State<WeatherCard> createState() => _WeatherCardState();
}

class _WeatherDetail extends StatelessWidget {
  const _WeatherDetail({
    required this.icon,
    required this.label,
    required this.value,
  });
  final IconData icon;
  final String label, value;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
    decoration: BoxDecoration(
      color: const Color(0xFFF3F6F2),
      borderRadius: BorderRadius.circular(10),
    ),
    child: Column(
      children: [
        Icon(icon, color: green, size: 17),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            color: ink,
            fontSize: 12,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 2),
        Text(label, style: const TextStyle(color: muted, fontSize: 9)),
      ],
    ),
  );
}

class IrrigationPlannerPage extends StatelessWidget {
  const IrrigationPlannerPage({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Irrigation planner')),
    body: AnimatedBuilder(
      animation: AppState.instance,
      builder: (context, _) {
        final crops = AppState.instance.crops;
        final readings = crops.where((c) => c.moisture >= 0).toList();
        final average = readings.isEmpty
            ? 0
            : (readings.map((c) => c.moisture).reduce((a, b) => a + b) /
                      readings.length)
                  .round();
        final low = crops
            .where((c) => c.moisture >= 0 && c.moisture < 35)
            .length;
        final healthy = crops
            .where((c) => c.status.toLowerCase() == 'healthy')
            .length;
        return ListView(
          padding: const EdgeInsets.all(24),
          children: [
            const PageTitle('Irrigation planner', 'Make every watering count'),
            const SizedBox(height: 20),
            LayoutBuilder(
              builder: (context, constraints) {
                final columns = constraints.maxWidth > 900
                    ? 4
                    : constraints.maxWidth > 560
                    ? 2
                    : 2;
                final cards = [
                  MetricCard(
                    title: 'Average soil moisture',
                    value: readings.isEmpty ? '--' : '$average%',
                    note: 'Across measured crops',
                    icon: Icons.water_drop_outlined,
                    color: const Color(0xFF2D9CB2),
                  ),
                  MetricCard(
                    title: 'Below target',
                    value: '$low',
                    note: 'Crops to check today',
                    icon: Icons.warning_amber_rounded,
                    color: chartAmber,
                  ),
                  MetricCard(
                    title: 'Crops monitored',
                    value: '${crops.length}',
                    note: 'Across your farms',
                    icon: Icons.spa_outlined,
                    color: green,
                  ),
                  MetricCard(
                    title: 'Healthy crops',
                    value: '$healthy',
                    note: 'Current crop status',
                    icon: Icons.eco_outlined,
                    color: chartGreen,
                  ),
                ];
                return GridView.count(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisCount: columns,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: constraints.maxWidth < 560 ? 1.55 : 1.8,
                  children: cards,
                );
              },
            ),
            const SizedBox(height: 18),
            SoilMoisturePanel(
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const HistoryScreen()),
              ),
            ),
            const SizedBox(height: 14),
            CardShell(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: const Color(0xFFE8F4EA),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.auto_awesome_rounded, color: green),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Today’s recommendation',
                          style: TextStyle(
                            color: ink,
                            fontWeight: FontWeight.w800,
                            fontSize: 16,
                          ),
                        ),
                        SizedBox(height: 5),
                        Text(
                          'Use the latest soil reading and local weather before scheduling irrigation. Update a crop reading below to get crop-specific guidance.',
                          style: TextStyle(color: muted, height: 1.45),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            const SectionHeading(
              'Crop irrigation',
              detail: 'Recommendations based on soil readings and crop needs',
            ),
            const SizedBox(height: 10),
            if (crops.isEmpty)
              const _DashboardEmpty(
                message:
                    'Add a crop and record soil moisture to receive irrigation guidance.',
              ),
            ...crops.map((crop) => IrrigationCard(crop: crop)),
            const SizedBox(height: 18),
            const SectionHeading(
              'Recent activity',
              detail: 'Your latest crop care updates',
            ),
            const SizedBox(height: 8),
            ...AppState.instance.history
                .take(4)
                .map((item) => ActivityTile(text: item)),
          ],
        );
      },
    ),
  );
}

class _WeatherCardState extends State<WeatherCard> {
  Future<Map<String, dynamic>> weather() async {
    final r = await http
        .get(Uri.parse(AppState.instance.weatherUri()))
        .timeout(const Duration(seconds: 5));
    if (r.statusCode != 200) throw Exception('Weather unavailable');
    return jsonDecode(r.body);
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<Map<String, dynamic>>(
    future: weather(),
    builder: (context, s) {
      final data = s.data;
      return Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: widget.onTap,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFE9EEE7)),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x080D2416),
                  blurRadius: 16,
                  offset: Offset(0, 5),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SectionHeading(
                  'Weather today',
                  detail: data?['location'] ?? 'Giza, Egypt',
                  action: null,
                ),
                const SizedBox(height: 15),
                Row(
                  children: [
                    Icon(
                      s.hasError
                          ? Icons.cloud_off_outlined
                          : Icons.wb_sunny_rounded,
                      color: const Color(0xFFD8A23C),
                      size: 38,
                    ),
                    const SizedBox(width: 11),
                    Text(
                      data == null ? '--°' : '${data['temperature']}°',
                      style: const TextStyle(
                        color: ink,
                        fontSize: 39,
                        height: 1,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        s.hasError
                            ? 'Weather unavailable'
                            : data?['condition'] ?? 'Loading forecast…',
                        maxLines: 2,
                        style: const TextStyle(
                          color: ink,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 17),
                Row(
                  children: [
                    Expanded(
                      child: _WeatherDetail(
                        icon: Icons.thermostat_rounded,
                        label: 'Feels',
                        value: data == null ? '--' : '${data['temperature']}°',
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _WeatherDetail(
                        icon: Icons.water_drop_outlined,
                        label: 'Humidity',
                        value: data == null ? '--' : '${data['humidity']}%',
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _WeatherDetail(
                        icon: Icons.umbrella_outlined,
                        label: 'Rain',
                        value: data == null
                            ? '--'
                            : '${data['rainProbability']}%',
                      ),
                    ),
                  ],
                ),
                if (s.hasError)
                  const Padding(
                    padding: EdgeInsets.only(top: 9),
                    child: Text(
                      'Check connection; irrigation can use manual soil readings.',
                      style: TextStyle(color: muted, fontSize: 10),
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

class WeatherScreen extends StatefulWidget {
  const WeatherScreen({super.key});
  @override
  State<WeatherScreen> createState() => _WeatherScreenState();
}

class _WeatherScreenState extends State<WeatherScreen> {
  late Future<Map<String, dynamic>> request;
  Future<Map<String, dynamic>> loadWeather() async {
    final r = await http
        .get(Uri.parse(AppState.instance.weatherUri()))
        .timeout(const Duration(seconds: 8));
    if (r.statusCode != 200) throw Exception('Weather service unavailable');
    return jsonDecode(r.body) as Map<String, dynamic>;
  }

  @override
  void initState() {
    super.initState();
    request = loadWeather();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Weather')),
    body: FutureBuilder<Map<String, dynamic>>(
      future: request,
      builder: (context, snapshot) {
        final data = snapshot.data;
        final days = (data?['forecast'] as List? ?? const [])
            .whereType<Map>()
            .toList();
        return ListView(
          padding: const EdgeInsets.all(24),
          children: [
            const PageTitle('Weather', 'Local conditions for your farm'),
            const SizedBox(height: 18),
            if (snapshot.hasError)
              CardShell(
                child: Row(
                  children: [
                    const Icon(Icons.cloud_off_outlined, color: chartAmber),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Text(
                        'Could not load local weather. Check that the API is running, then refresh.',
                        style: TextStyle(color: muted),
                      ),
                    ),
                    TextButton(
                      onPressed: () => setState(() => request = loadWeather()),
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            if (data != null)
              CardShell(
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: green,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        data['location']?.toString() ?? 'Farm location',
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          const Icon(
                            Icons.wb_sunny_rounded,
                            color: Color(0xFFFFD36A),
                            size: 46,
                          ),
                          const SizedBox(width: 12),
                          Text(
                            '${data['temperature'] ?? '--'}°',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 42,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              data['condition']?.toString() ??
                                  'Current conditions',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 17,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          _weatherStat(
                            'Humidity',
                            '${data['humidity'] ?? '--'}%',
                            Icons.water_drop_outlined,
                          ),
                          _weatherStat(
                            'Rain chance',
                            '${data['rainProbability'] ?? '--'}%',
                            Icons.umbrella_outlined,
                          ),
                          _weatherStat(
                            'Wind',
                            '${data['windSpeed'] ?? '--'} km/h',
                            Icons.air_rounded,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 16),
            const SectionHeading(
              '5-day forecast',
              detail: 'Plan field work around upcoming weather',
            ),
            const SizedBox(height: 8),
            if (snapshot.connectionState == ConnectionState.waiting)
              const CardShell(
                child: Center(
                  child: Padding(
                    padding: EdgeInsets.all(18),
                    child: CircularProgressIndicator(),
                  ),
                ),
              ),
            if (days.isNotEmpty)
              CardShell(
                child: Column(
                  children: [
                    for (var i = 0; i < days.length; i++) ...[
                      if (i > 0) const Divider(height: 1),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(
                          _weatherIcon(days[i]['condition']?.toString() ?? ''),
                          color: green,
                        ),
                        title: Text(
                          _forecastDay(days[i], i),
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(
                          'Rain ${days[i]['rainProbability'] ?? 0}%',
                        ),
                        trailing: Text(
                          '${days[i]['high'] ?? '--'}°  /  ${days[i]['low'] ?? '--'}°',
                          style: const TextStyle(
                            color: ink,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            const SizedBox(height: 14),
            CardShell(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.tips_and_updates_outlined, color: green),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Plan around local conditions',
                          style: TextStyle(
                            color: ink,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        SizedBox(height: 5),
                        Text(
                          'Check soil moisture and expected rain before watering. Recent rain may change how much water your crops need.',
                          style: TextStyle(color: muted, height: 1.4),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const IrrigationPlannerPage(),
                ),
              ),
              icon: const Icon(Icons.water_drop_outlined),
              label: const Text('Open irrigation planner'),
            ),
          ],
        );
      },
    ),
  );
}

String _forecastDay(Map day, int index) {
  final date = DateTime.tryParse(day['date']?.toString() ?? '');
  if (date == null) return 'Day ${index + 1}';
  const names = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  return '${names[date.weekday - 1]}  ${date.month}/${date.day}';
}

Widget _weatherStat(String label, String value, IconData icon) => Expanded(
  child: Row(
    children: [
      Icon(icon, color: Colors.white70, size: 17),
      const SizedBox(width: 5),
      Flexible(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              value,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
                fontSize: 12,
              ),
            ),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: Colors.white70, fontSize: 10),
            ),
          ],
        ),
      ),
    ],
  ),
);
IconData _weatherIcon(String condition) {
  final text = condition.toLowerCase();
  if (text.contains('rain')) return Icons.water_drop_outlined;
  if (text.contains('cloud')) return Icons.cloud_outlined;
  return Icons.wb_sunny_outlined;
}

class MetricCard extends StatelessWidget {
  const MetricCard({
    super.key,
    required this.title,
    required this.value,
    this.note,
    required this.icon,
    required this.color,
    this.onTap,
  });
  final String title, value;
  final String? note;
  final IconData icon;
  final Color color;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white,
    borderRadius: BorderRadius.circular(12),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFE9EEE7)),
          boxShadow: const [
            BoxShadow(
              color: Color(0x080D2416),
              blurRadius: 16,
              offset: Offset(0, 5),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: muted,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: .11),
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Icon(icon, color: color, size: 19),
                ),
              ],
            ),
            const SizedBox(height: 9),
            Text(
              value,
              style: const TextStyle(
                fontSize: 25,
                height: 1,
                fontWeight: FontWeight.w800,
                color: ink,
              ),
            ),
            if (note != null) ...[
              const SizedBox(height: 5),
              Text(
                note!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: muted, fontSize: 10),
              ),
            ],
          ],
        ),
      ),
    ),
  );
}

class FarmsScreen extends StatefulWidget {
  const FarmsScreen({super.key});
  @override
  State<FarmsScreen> createState() => _FarmsScreenState();
}

class _FarmsScreenState extends State<FarmsScreen> {
  final search = TextEditingController();
  String health = 'All farms';
  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: AppState.instance,
    builder: (context, _) {
      final state = AppState.instance;
      final farms = state.farms.where((farm) {
        final matches = '${farm.name} ${farm.location}'.toLowerCase().contains(
          search.text.toLowerCase(),
        );
        final healthy = state.crops
            .where((crop) => crop.farm == farm.name)
            .every((crop) => crop.status.toLowerCase() == 'healthy');
        return matches && (health == 'All farms' || healthy);
      }).toList();
      return ListView(
        padding: const EdgeInsets.all(24),
        children: [
          PageTitle(
            'My farms',
            'Manage your growing spaces',
            action: 'Add a farm',
            onAction: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const AddFarmScreen()),
            ),
          ),
          const SizedBox(height: 22),
          Wrap(
            spacing: 12,
            runSpacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SizedBox(
                width: 340,
                child: TextField(
                  controller: search,
                  onChanged: (_) => setState(() {}),
                  decoration: inputDecoration(
                    Icons.search_rounded,
                  ).copyWith(hintText: 'Search farms or location'),
                ),
              ),
              SizedBox(
                width: 180,
                child: DropdownButtonFormField<String>(
                  initialValue: health,
                  decoration: inputDecoration(Icons.tune_rounded),
                  items: const [
                    DropdownMenuItem(
                      value: 'All farms',
                      child: Text('All farms'),
                    ),
                    DropdownMenuItem(value: 'Healthy', child: Text('Healthy')),
                  ],
                  onChanged: (v) => setState(() => health = v ?? 'All farms'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          if (farms.isEmpty)
            CardShell(
              child: Column(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: Image.asset(
                      'assets/images/farm_hero.jpg',
                      height: 150,
                      width: double.infinity,
                      fit: BoxFit.cover,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    state.farms.isEmpty
                        ? 'Make room for something green'
                        : 'No farms match these filters',
                    style: const TextStyle(
                      color: ink,
                      fontWeight: FontWeight.w800,
                      fontSize: 17,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    state.farms.isEmpty
                        ? 'Add your first farm to organize fields, crops, and care.'
                        : 'Try another name or filter.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: muted),
                  ),
                ],
              ),
            ),
          if (farms.isNotEmpty)
            LayoutBuilder(
              builder: (context, constraints) {
                final columns = constraints.maxWidth > 950
                    ? 3
                    : constraints.maxWidth > 580
                    ? 2
                    : 1;
                return GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: farms.length,
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: columns,
                    crossAxisSpacing: 14,
                    mainAxisSpacing: 14,
                    mainAxisExtent: 382,
                  ),
                  itemBuilder: (context, index) {
                    final farm = farms[index];
                    final crops = state.crops
                        .where((crop) => crop.farm == farm.name)
                        .toList();
                    final healthy =
                        crops.isNotEmpty &&
                        crops.every(
                          (crop) => crop.status.toLowerCase() == 'healthy',
                        );
                    return CardShell(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: Image.asset(
                              _imageForFarm(state, farm),
                              height: 135,
                              width: double.infinity,
                              fit: BoxFit.cover,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  farm.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: ink,
                                    fontSize: 17,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 9,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: healthy
                                      ? const Color(0xFFE8F4EA)
                                      : const Color(0xFFFFF1E8),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  healthy ? 'Healthy' : 'Attention',
                                  style: TextStyle(
                                    color: healthy ? green : chartAmber,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 7),
                          Row(
                            children: [
                              const Icon(
                                Icons.location_on_outlined,
                                size: 16,
                                color: muted,
                              ),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Text(
                                  farm.location,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: muted,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 5),
                          Text(
                            '${farm.area.toStringAsFixed(1)} ha  ·  ${crops.length} crops',
                            style: const TextStyle(color: muted, fontSize: 12),
                          ),
                          const Spacer(),
                          SizedBox(
                            width: double.infinity,
                            child: OutlinedButton(
                              onPressed: () => showDialog<void>(
                                context: context,
                                builder: (ctx) => AlertDialog(
                                  title: Text(farm.name),
                                  content: Text(
                                    '${farm.location}\n${farm.area} ha\n${crops.length} crops',
                                  ),
                                  actions: [
                                    TextButton(
                                      onPressed: () => Navigator.pop(ctx),
                                      child: const Text('Close'),
                                    ),
                                  ],
                                ),
                              ),
                              child: const Text('View farm'),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
        ],
      );
    },
  );
}

class AddFarmScreen extends StatefulWidget {
  const AddFarmScreen({super.key, this.farm});
  final Farm? farm;
  @override
  State<AddFarmScreen> createState() => _AddFarmScreenState();
}

class _AddFarmScreenState extends State<AddFarmScreen> {
  final n = TextEditingController(),
      l = TextEditingController(),
      a = TextEditingController();
  bool gettingLocation = false;
  String? coordinateLocationLabel;
  double? latitude, longitude;
  String soilType = 'Unknown';
  final soilTypes = const ['Unknown', 'Sandy', 'Loam', 'Silt', 'Clay'];

  Future<void> _useCurrentLocation() async {
    setState(() => gettingLocation = true);
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        throw Exception('Turn on location services, then try again.');
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied) {
        throw Exception('Location permission was not granted.');
      }
      if (permission == LocationPermission.deniedForever) {
        throw Exception(
          'Allow location access for FarmMind in device settings.',
        );
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 15),
        ),
      );
      var place =
          '${position.latitude.toStringAsFixed(5)}, '
          '${position.longitude.toStringAsFixed(5)}';
      latitude = position.latitude;
      longitude = position.longitude;
      try {
        final response = await http
            .get(
              Uri.https('nominatim.openstreetmap.org', '/reverse', {
                'format': 'jsonv2',
                'lat': position.latitude.toString(),
                'lon': position.longitude.toString(),
                'zoom': '10',
                'addressdetails': '1',
              }),
              headers: const {'User-Agent': 'FarmMind/1.0'},
            )
            .timeout(const Duration(seconds: 10));
        if (response.statusCode == 200) {
          final result = jsonDecode(response.body) as Map<String, dynamic>;
          final address = result['address'] as Map<String, dynamic>? ?? {};
          final city =
              address['city'] ??
              address['town'] ??
              address['village'] ??
              address['county'] ??
              address['state_district'];
          final region = address['state'] ?? address['country'];
          final label = [city, region, address['country']]
              .whereType<String>()
              .where((part) => part.isNotEmpty)
              .toSet()
              .join(', ');
          if (label.isNotEmpty) place = label;
        }
      } catch (_) {
        // Coordinates still provide a useful location when address lookup fails.
      }
      if (mounted) {
        l.text = place;
        coordinateLocationLabel = place;
      }
    } catch (error) {
      if (mounted) {
        final message = error.toString().replaceFirst('Exception: ', '');
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(message)));
      }
    } finally {
      if (mounted) setState(() => gettingLocation = false);
    }
  }

  Future<void> _saveFarm() async {
    final area = double.tryParse(a.text);
    if (n.text.trim().isEmpty ||
        l.text.trim().isEmpty ||
        area == null ||
        area <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Enter a name, location and positive farm area.'),
        ),
      );
      return;
    }
    final existing = widget.farm;
    if (existing == null) {
      await AppState.instance.addFarm(
        Farm(
          n.text.trim(),
          l.text.trim(),
          area,
          soilType: soilType,
          latitude: coordinateLocationLabel == l.text.trim() ? latitude : null,
          longitude: coordinateLocationLabel == l.text.trim()
              ? longitude
              : null,
        ),
      );
    } else {
      final oldName = existing.name;
      if (coordinateLocationLabel != l.text.trim()) {
        existing.latitude = null;
        existing.longitude = null;
      } else {
        existing.latitude = latitude ?? existing.latitude;
        existing.longitude = longitude ?? existing.longitude;
      }
      existing.name = n.text.trim();
      existing.location = l.text.trim();
      existing.area = area;
      existing.soilType = soilType;
      for (final crop in AppState.instance.crops.where(
        (c) => c.farm == oldName,
      )) {
        crop.farm = existing.name;
      }
      await AppState.instance.updateFarm(existing);
    }
    if (mounted) Navigator.pop(context);
  }

  @override
  void initState() {
    super.initState();
    final f = widget.farm;
    if (f != null) {
      n.text = f.name;
      l.text = f.location;
      a.text = f.area.toString();
      soilType = f.soilType;
      latitude = f.latitude;
      longitude = f.longitude;
      if (f.latitude != null && f.longitude != null) {
        coordinateLocationLabel = f.location;
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(widget.farm == null ? 'Add a farm' : 'Edit farm'),
    ),
    body: ListView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.fromLTRB(22, 4, 22, 112),
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: Image.asset(
            'assets/images/farm_hero.jpg',
            height: 128,
            fit: BoxFit.cover,
          ),
        ),
        const SizedBox(height: 14),
        const PageTitle(
          'Set up your growing space',
          'A few details help organize your farm.',
        ),
        const SizedBox(height: 16),
        Field(controller: n, label: 'Farm name', icon: Icons.landscape),
        const SizedBox(height: 11),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Field(
                controller: l,
                label: 'Location',
                icon: Icons.location_on_outlined,
              ),
            ),
            const SizedBox(width: 8),
            SizedBox(
              height: 56,
              width: 56,
              child: IconButton.filledTonal(
                tooltip: 'Use current location',
                onPressed: gettingLocation ? null : _useCurrentLocation,
                icon: gettingLocation
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.my_location_rounded),
              ),
            ),
          ],
        ),
        const SizedBox(height: 11),
        Field(
          controller: a,
          label: 'Area (hectares)',
          icon: Icons.square_foot,
          keyboard: TextInputType.number,
        ),
        const SizedBox(height: 11),
        DropdownButtonFormField<String>(
          initialValue: soilTypes.contains(soilType) ? soilType : 'Unknown',
          decoration: inputDecoration(
            Icons.grass_outlined,
          ).copyWith(labelText: 'Soil type'),
          items: soilTypes
              .map((type) => DropdownMenuItem(value: type, child: Text(type)))
              .toList(),
          onChanged: (value) {
            if (value != null) setState(() => soilType = value);
          },
        ),
      ],
    ),
    bottomNavigationBar: SafeArea(
      minimum: const EdgeInsets.fromLTRB(22, 8, 22, 14),
      child: FilledButton.icon(
        style: primaryButton,
        onPressed: _saveFarm,
        icon: const Icon(Icons.check_rounded),
        label: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14),
          child: Text(widget.farm == null ? 'Save farm' : 'Update farm'),
        ),
      ),
    ),
  );
}

class CropsScreen extends StatefulWidget {
  const CropsScreen({super.key});
  @override
  State<CropsScreen> createState() => _CropsScreenState();
}

class _CropsScreenState extends State<CropsScreen> {
  final search = TextEditingController();
  String health = 'All crops', farm = 'All farms';
  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: AppState.instance,
    builder: (context, _) {
      final state = AppState.instance;
      final farms = ['All farms', ...state.farms.map((f) => f.name)];
      final crops = state.crops.where((crop) {
        final matches = '${crop.name} ${crop.farm}'.toLowerCase().contains(
          search.text.toLowerCase(),
        );
        return matches &&
            (health == 'All crops' || crop.status.toLowerCase() == 'healthy') &&
            (farm == 'All farms' || crop.farm == farm);
      }).toList();
      return ListView(
        padding: const EdgeInsets.all(24),
        children: [
          PageTitle(
            'My crops',
            'Monitor growth and crop health',
            action: 'Add crop',
            onAction: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const AddCropScreen()),
            ),
          ),
          const SizedBox(height: 22),
          Wrap(
            spacing: 12,
            runSpacing: 10,
            children: [
              SizedBox(
                width: 340,
                child: TextField(
                  controller: search,
                  onChanged: (_) => setState(() {}),
                  decoration: inputDecoration(
                    Icons.search_rounded,
                  ).copyWith(hintText: 'Search crops'),
                ),
              ),
              SizedBox(
                width: 180,
                child: DropdownButtonFormField<String>(
                  initialValue: health,
                  decoration: inputDecoration(Icons.favorite_border_rounded),
                  items: const [
                    DropdownMenuItem(
                      value: 'All crops',
                      child: Text('All health'),
                    ),
                    DropdownMenuItem(value: 'Healthy', child: Text('Healthy')),
                  ],
                  onChanged: (v) => setState(() => health = v ?? 'All crops'),
                ),
              ),
              SizedBox(
                width: 200,
                child: DropdownButtonFormField<String>(
                  key: ValueKey(farms.join('|')),
                  initialValue: farms.contains(farm) ? farm : 'All farms',
                  decoration: inputDecoration(Icons.landscape_outlined),
                  items: farms
                      .map(
                        (name) => DropdownMenuItem(
                          value: name,
                          child: Text(name, overflow: TextOverflow.ellipsis),
                        ),
                      )
                      .toList(),
                  onChanged: (v) => setState(() => farm = v ?? 'All farms'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          if (crops.isEmpty)
            CardShell(
              child: Column(
                children: [
                  const CropPhoto(name: 'seedling', height: 150),
                  const SizedBox(height: 14),
                  Text(
                    state.crops.isEmpty
                        ? 'Your next great harvest starts here'
                        : 'No crops match these filters',
                    style: const TextStyle(
                      color: ink,
                      fontWeight: FontWeight.w800,
                      fontSize: 17,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    state.crops.isEmpty
                        ? 'Add a crop to start tracking its health and growth.'
                        : 'Try a different search or filter.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: muted),
                  ),
                ],
              ),
            ),
          if (crops.isNotEmpty)
            LayoutBuilder(
              builder: (context, constraints) {
                final columns = constraints.maxWidth > 950
                    ? 3
                    : constraints.maxWidth > 580
                    ? 2
                    : 1;
                return GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: crops.length,
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: columns,
                    crossAxisSpacing: 14,
                    mainAxisSpacing: 14,
                    mainAxisExtent: 330,
                  ),
                  itemBuilder: (context, index) {
                    final crop = crops[index];
                    final healthy = crop.status.toLowerCase() == 'healthy';
                    return CardShell(
                      onTap: () => _showCropDetails(context, crop),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Stack(
                            children: [
                              CropPhoto(name: crop.name, height: 132),
                              Positioned(
                                top: 10,
                                right: 10,
                                child: _CropStatusBadge(healthy: healthy),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  crop.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: ink,
                                    fontSize: 17,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                              Container(
                                width: 36,
                                height: 36,
                                decoration: BoxDecoration(
                                  color: const Color(0xFFE1F1E2),
                                  borderRadius: BorderRadius.circular(9),
                                ),
                                child: const Icon(
                                  Icons.eco_outlined,
                                  color: ink,
                                  size: 19,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            crop.farm,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: muted, fontSize: 12),
                          ),
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              Expanded(
                                child: _CropMeta(
                                  label: 'Growth stage',
                                  value: crop.growthStage,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: _CropMeta(
                                  label: 'Planted',
                                  value: crop.date.replaceFirst('Planted ', ''),
                                  icon: Icons.calendar_today_outlined,
                                ),
                              ),
                            ],
                          ),
                          const Spacer(),
                          Row(
                            children: [
                              const Icon(
                                Icons.water_drop_outlined,
                                size: 16,
                                color: Color(0xFF19A9BD),
                              ),
                              const SizedBox(width: 6),
                              const Expanded(child: Text('Soil moisture')),
                              Text(
                                crop.moisture < 0 ? '—' : '${crop.moisture}%',
                                style: const TextStyle(
                                  color: ink,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: LinearProgressIndicator(
                              value: crop.moisture < 0
                                  ? 0
                                  : (crop.moisture / 100).clamp(0.0, 1.0),
                              minHeight: 6,
                              backgroundColor: const Color(0xFFE7EFE8),
                              color: const Color(0xFF2AA9BC),
                            ),
                          ),
                          const SizedBox(height: 12),
                          SizedBox(
                            width: double.infinity,
                            height: 38,
                            child: OutlinedButton(
                              onPressed: () => _showCropDetails(context, crop),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: ink,
                                backgroundColor: const Color(0xFFF8FAF8),
                                side: const BorderSide(
                                  color: Color(0xFFDCE5DC),
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(9),
                                ),
                              ),
                              child: const Text('View details'),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
        ],
      );
    },
  );
}

class CropListPage extends StatelessWidget {
  const CropListPage({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Crop health')),
    body: const CropsScreen(),
  );
}

class _CropStatusBadge extends StatelessWidget {
  const _CropStatusBadge({required this.healthy});
  final bool healthy;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
    decoration: BoxDecoration(
      color: healthy ? const Color(0xFFE1F5E5) : const Color(0xFFFFE6B3),
      borderRadius: BorderRadius.circular(22),
      boxShadow: const [
        BoxShadow(
          color: Color(0x18000000),
          blurRadius: 8,
          offset: Offset(0, 2),
        ),
      ],
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.circle, size: 7, color: healthy ? green : chartAmber),
        const SizedBox(width: 6),
        Text(healthy ? 'Healthy' : 'Attention'),
      ],
    ),
  );
}

class _CropMeta extends StatelessWidget {
  const _CropMeta({required this.label, required this.value, this.icon});
  final String label;
  final String value;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: const TextStyle(color: muted, fontSize: 11)),
      const SizedBox(height: 4),
      Row(
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: ink),
            const SizedBox(width: 4),
          ],
          Expanded(
            child: Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: ink,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    ],
  );
}

void _showCropDetails(BuildContext context, Crop crop) {
  final healthy = crop.status.toLowerCase() == 'healthy';
  showDialog<void>(
    context: context,
    builder: (dialogContext) => Dialog(
      insetPadding: const EdgeInsets.all(20),
      backgroundColor: const Color(0xFFFAFCFA),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          crop.name,
                          style: const TextStyle(
                            color: ink,
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          '${crop.farm} · ${crop.date.replaceFirst('Planted ', '')}',
                          style: const TextStyle(color: muted, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Close',
                    onPressed: () => Navigator.pop(dialogContext),
                    icon: const Icon(Icons.close),
                    style: IconButton.styleFrom(
                      side: const BorderSide(color: green),
                      foregroundColor: green,
                      visualDensity: VisualDensity.compact,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              CropPhoto(name: crop.name, height: 176),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: _CropDetailTile(
                      label: 'Growth stage',
                      value: crop.growthStage,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _CropDetailTile(
                      label: 'Soil moisture',
                      value: crop.moisture < 0
                          ? 'No reading'
                          : '${crop.moisture}%',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(13),
                decoration: BoxDecoration(
                  color: const Color(0xFFEAF3EB),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Row(
                  children: [
                    const Expanded(child: Text('Crop health')),
                    _CropStatusBadge(healthy: healthy),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _CropDetailTile extends StatelessWidget {
  const _CropDetailTile({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(13),
    decoration: BoxDecoration(
      color: const Color(0xFFEAF3EB),
      borderRadius: BorderRadius.circular(11),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(color: muted, fontSize: 11)),
        const SizedBox(height: 5),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: ink,
            fontWeight: FontWeight.w700,
            fontSize: 14,
          ),
        ),
      ],
    ),
  );
}

class AddCropScreen extends StatefulWidget {
  const AddCropScreen({super.key, this.crop, this.initialType});
  final Crop? crop;
  final String? initialType;
  @override
  State<AddCropScreen> createState() => _AddCropScreenState();
}

class _AddCropScreenState extends State<AddCropScreen> {
  String type = 'Tomato', farm = '', growthStage = 'Seedling';
  final moisture = TextEditingController();
  final types = ['Tomato', 'Potato', 'Corn', 'Wheat', 'Pepper'];
  final growthStages = [
    'Seedling',
    'Vegetative',
    'Flowering',
    'Fruiting',
    'Mature',
  ];
  @override
  void initState() {
    super.initState();
    final fs = AppState.instance.farms;
    if (fs.isNotEmpty) farm = fs.first.name;
    if (widget.initialType != null) type = widget.initialType!;
    if (widget.crop != null) {
      type = widget.crop!.name;
      farm = widget.crop!.farm;
      growthStage = widget.crop!.growthStage;
      moisture.text = widget.crop!.moisture < 0
          ? ''
          : widget.crop!.moisture.toString();
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(widget.crop == null ? 'Add a crop' : 'Edit crop'),
    ),
    body: ListView(
      padding: const EdgeInsets.fromLTRB(22, 8, 22, 24),
      children: [
        CropPhoto(name: type, height: 150),
        const SizedBox(height: 18),
        const PageTitle(
          'A little about this crop',
          'Track its health as it grows.',
        ),
        const SizedBox(height: 18),
        const Text('Crop type', style: TextStyle(fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          initialValue: type,
          items: types
              .map((t) => DropdownMenuItem(value: t, child: Text(t)))
              .toList(),
          onChanged: (v) => setState(() => type = v!),
          decoration: inputDecoration(Icons.spa_outlined),
        ),
        const SizedBox(height: 16),
        const Text('Farm', style: TextStyle(fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        if (AppState.instance.farms.isEmpty)
          CardShell(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'No farm added yet',
                  style: TextStyle(fontWeight: FontWeight.w700, color: ink),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Add a farm first, then you can attach this crop to it.',
                  style: TextStyle(color: muted),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: () async {
                    await Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const AddFarmScreen()),
                    );
                    if (!mounted) return;
                    final farms = AppState.instance.farms;
                    setState(() {
                      farm = farms.isEmpty ? '' : farms.last.name;
                    });
                  },
                  icon: const Icon(Icons.add),
                  label: const Text('Add farm'),
                ),
              ],
            ),
          )
        else
          DropdownButtonFormField<String>(
            key: ValueKey('${AppState.instance.farms.length}:$farm'),
            initialValue: AppState.instance.farms.any((f) => f.name == farm)
                ? farm
                : AppState.instance.farms.first.name,
            items: AppState.instance.farms
                .map(
                  (f) => DropdownMenuItem(value: f.name, child: Text(f.name)),
                )
                .toList(),
            onChanged: (v) => setState(() => farm = v ?? ''),
            decoration: inputDecoration(Icons.landscape),
          ),
        const SizedBox(height: 16),
        const Text(
          'Growth stage',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          initialValue: growthStage,
          items: growthStages
              .map(
                (stage) => DropdownMenuItem(value: stage, child: Text(stage)),
              )
              .toList(),
          onChanged: (value) {
            if (value != null) setState(() => growthStage = value);
          },
          decoration: inputDecoration(Icons.spa_outlined),
        ),
        const SizedBox(height: 16),
        Field(
          controller: moisture,
          label: 'Current soil moisture (%) (optional)',
          icon: Icons.water_drop_outlined,
          keyboard: TextInputType.number,
        ),
        const SizedBox(height: 18),
        FilledButton(
          style: primaryButton,
          onPressed: () async {
            if (farm.isEmpty) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Add a farm first to continue.')),
              );
              return;
            }
            final rawMoisture = moisture.text.trim();
            final parsedMoisture = rawMoisture.isEmpty
                ? null
                : int.tryParse(rawMoisture);
            if (rawMoisture.isNotEmpty &&
                (parsedMoisture == null ||
                    parsedMoisture < 0 ||
                    parsedMoisture > 100)) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Enter soil moisture from 0 to 100.'),
                ),
              );
              return;
            }
            final currentMoisture = parsedMoisture ?? -1;
            final existing = widget.crop;
            if (existing == null) {
              await AppState.instance.addCrop(
                Crop(
                  type,
                  farm,
                  'Planted today',
                  currentMoisture,
                  currentMoisture >= 0 && currentMoisture < 30
                      ? 'Needs attention'
                      : 'Healthy',
                  growthStage: growthStage,
                ),
              );
            } else {
              final previousFarm = existing.farm;
              existing.name = type;
              existing.farm = farm;
              existing.growthStage = growthStage;
              existing.moisture = currentMoisture;
              existing.status = currentMoisture >= 0 && currentMoisture < 30
                  ? 'Needs attention'
                  : 'Healthy';
              if (previousFarm != farm) {
                final oldFarm = AppState.instance.farms.where(
                  (f) => f.name == previousFarm,
                );
                final newFarm = AppState.instance.farms.where(
                  (f) => f.name == farm,
                );
                if (oldFarm.isNotEmpty) oldFarm.first.crops--;
                if (newFarm.isNotEmpty) newFarm.first.crops++;
              }
              await AppState.instance.updateCrop(existing);
            }
            if (!context.mounted) return;
            Navigator.pop(context);
          },
          child: Padding(
            padding: EdgeInsets.all(14),
            child: Text(widget.crop == null ? 'Add crop' : 'Update crop'),
          ),
        ),
      ],
    ),
  );
}

class ScanScreen extends StatefulWidget {
  const ScanScreen({super.key});
  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen> {
  XFile? image;
  Uint8List? imageBytes;
  int? selectedCropId;
  bool busy = false;
  String? result;
  Future<void> pick(ImageSource source) async {
    final f = await ImagePicker().pickImage(source: source, imageQuality: 85);
    if (f == null) return;
    final bytes = await f.readAsBytes();
    setState(() {
      image = f;
      imageBytes = bytes;
    });
    await analyze();
  }

  Future<void> analyze() async {
    if (image == null) return;
    setState(() => busy = true);
    try {
      final authenticated = AppState.instance.token != null;
      final uri = authenticated
          ? Uri.parse('$apiBase/api/scans').replace(
              queryParameters: selectedCropId == null
                  ? null
                  : {'cropId': '$selectedCropId'},
            )
          : Uri.parse('$aiServiceBase/predict');
      final req = http.MultipartRequest('POST', uri);
      req.fields['language'] = AppState.instance.languageCode;
      for (final crop in AppState.instance.crops) {
        if (crop.id == selectedCropId) {
          req.fields['crop_name'] = crop.name;
          break;
        }
      }
      if (authenticated) {
        req.headers['Authorization'] = 'Bearer ${AppState.instance.token}';
      }
      req.files.add(
        http.MultipartFile.fromBytes(
          authenticated ? 'image' : 'file',
          imageBytes!,
          filename: image!.name,
          contentType: http.MediaType.parse(image!.mimeType ?? 'image/jpeg'),
        ),
      );
      final res = await req.send().timeout(const Duration(seconds: 90));
      final body = jsonDecode(await res.stream.bytesToString());
      if (res.statusCode >= 200 && res.statusCode < 300) {
        if (body['supported'] == false) {
          final review = body['vision_review']?.toString().trim();
          final heading = AppState.instance.languageCode == 'ar'
              ? 'مراجعة الصورة من Gemini:'
              : 'Gemini image review:';
          setState(() {
            result = [
              body['message']?.toString() ??
                  'The image could not be classified. Try a clearer leaf photo.',
              if (review != null && review.isNotEmpty) '$heading\n$review',
            ].join('\n\n');
          });
        } else {
          final symptoms = (body['symptoms'] as List? ?? const []).join(' · ');
          final actions = (body['preventive_actions'] as List? ?? const [])
              .join('\n• ');
          setState(
            () => result =
                'Possible ${body['plant'] ?? 'plant'} · ${body['predicted_disease'] ?? 'classification'}\nConfidence ${((body['confidence'] ?? 0) * 100).toStringAsFixed(0)}%\n\nPossible symptoms: $symptoms\n\nPreventive actions:\n• $actions\n\n${body['disclaimer'] ?? 'Possible classification only, not a confirmed diagnosis.'}\nAnalyzed ${DateTime.now().toLocal()}',
          );
        }
      } else {
        dynamic detail = body is Map
            ? (body['error'] ??
                  body['detail'] ??
                  'Analysis service unavailable')
            : 'Analysis service unavailable';
        if (detail is List) {
          detail =
              'The image was not attached correctly. Choose the photo again and retry.';
        } else if (detail is Map) {
          detail = detail['error'] ?? detail['message'] ?? detail;
        }
        setState(() => result = detail.toString());
      }
    } catch (_) {
      setState(
        () => result =
            'Could not reach the analysis service. Check your connection and try again.',
      );
    }
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Scan a plant')),
    body: ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      children: [
        const PageTitle(
          'Plant health check',
          'Get a quick AI-assisted look at a leaf.',
        ),
        const SizedBox(height: 18),
        Container(
          height: 260,
          decoration: BoxDecoration(
            color: const Color(0xFFE6EFE8),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: const Color(0xFFD8E5D9)),
          ),
          clipBehavior: Clip.antiAlias,
          child: imageBytes == null
              ? Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.asset(
                      'assets/images/tomatoes.jpg',
                      fit: BoxFit.cover,
                    ),
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: .34),
                      ),
                    ),
                    const Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.center_focus_strong_rounded,
                          color: Colors.white,
                          size: 48,
                        ),
                        SizedBox(height: 12),
                        Text(
                          'Focus on one clear leaf',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            fontSize: 16,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'Good light helps us inspect the plant.',
                          style: TextStyle(color: Colors.white70, fontSize: 12),
                        ),
                      ],
                    ),
                  ],
                )
              : Image.memory(
                  imageBytes!,
                  fit: BoxFit.contain,
                  width: double.infinity,
                  height: double.infinity,
                ),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFFEAF2E9),
            borderRadius: BorderRadius.circular(16),
          ),
          child: const Row(
            children: [
              Icon(Icons.lightbulb_outline_rounded, color: green),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Photograph a single leaf in natural light. Avoid shadows and blurry images.',
                  style: TextStyle(color: ink, fontSize: 12, height: 1.4),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: FilledButton.icon(
                onPressed: busy ? null : () => pick(ImageSource.camera),
                icon: const Icon(Icons.camera_alt_outlined),
                label: const Text('Camera'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: busy ? null : () => pick(ImageSource.gallery),
                icon: const Icon(Icons.photo_library_outlined),
                label: const Text('Gallery'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        DropdownButtonFormField<int>(
          initialValue: selectedCropId,
          decoration: inputDecoration(
            Icons.spa_outlined,
          ).copyWith(labelText: 'Link to a crop (optional)'),
          items: AppState.instance.crops
              .where((c) => c.id != null)
              .map((c) => DropdownMenuItem(value: c.id, child: Text(c.name)))
              .toList(),
          onChanged: busy ? null : (v) => setState(() => selectedCropId = v),
        ),
        if (busy)
          const Padding(
            padding: EdgeInsets.all(22),
            child: Center(child: CircularProgressIndicator()),
          ),
        if (result != null) ...[
          const SizedBox(height: 16),
          CardShell(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.eco_outlined, color: green),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        'Scan result',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: ink,
                        ),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: busy || imageBytes == null ? null : analyze,
                      icon: const Icon(Icons.refresh_rounded, size: 17),
                      label: const Text('Retry'),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(result!, style: const TextStyle(height: 1.5, color: ink)),
              ],
            ),
          ),
        ],
        const SizedBox(height: 8),
        const Text(
          'AI results are possible classifications, not a confirmed diagnosis.',
          style: TextStyle(color: muted, fontSize: 11),
          textAlign: TextAlign.center,
        ),
      ],
    ),
  );
}

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});
  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  String farm = 'All farms';
  String type = 'All activity';
  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: AppState.instance,
    builder: (context, _) {
      final state = AppState.instance;
      final farms = ['All farms', ...state.farms.map((f) => f.name)];
      final events = state.history.where((item) {
        final matchFarm =
            farm == 'All farms' ||
            item.toLowerCase().contains(farm.toLowerCase());
        final lower = item.toLowerCase();
        final matchType =
            type == 'All activity' ||
            (type == 'Scans' && lower.contains('scan')) ||
            (type == 'Irrigation' && lower.contains('irrigat')) ||
            (type == 'Soil readings' && lower.contains('soil'));
        return matchFarm && matchType;
      }).toList();
      return ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const PageTitle('Crop history', 'Your farm activity over time'),
          const SizedBox(height: 18),
          Wrap(
            spacing: 12,
            runSpacing: 10,
            children: [
              SizedBox(
                width: 220,
                child: DropdownButtonFormField<String>(
                  key: ValueKey(farms.join('|')),
                  initialValue: farms.contains(farm) ? farm : 'All farms',
                  decoration: inputDecoration(Icons.landscape_outlined),
                  items: farms
                      .map(
                        (item) => DropdownMenuItem(
                          value: item,
                          child: Text(item, overflow: TextOverflow.ellipsis),
                        ),
                      )
                      .toList(),
                  onChanged: (v) => setState(() => farm = v ?? 'All farms'),
                ),
              ),
              SizedBox(
                width: 200,
                child: DropdownButtonFormField<String>(
                  initialValue: type,
                  decoration: inputDecoration(Icons.filter_list_rounded),
                  items: const [
                    DropdownMenuItem(
                      value: 'All activity',
                      child: Text('All activity'),
                    ),
                    DropdownMenuItem(value: 'Scans', child: Text('Scans')),
                    DropdownMenuItem(
                      value: 'Irrigation',
                      child: Text('Irrigation'),
                    ),
                    DropdownMenuItem(
                      value: 'Soil readings',
                      child: Text('Soil readings'),
                    ),
                  ],
                  onChanged: (v) => setState(() => type = v ?? 'All activity'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          CardShell(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SectionHeading(
                  'Activity timeline',
                  detail: 'Recent checks and care across your crops',
                ),
                const SizedBox(height: 10),
                if (events.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 28),
                    child: Column(
                      children: [
                        Icon(
                          state.history.isEmpty
                              ? Icons.history_rounded
                              : Icons.filter_alt_off_outlined,
                          size: 34,
                          color: muted,
                        ),
                        const SizedBox(height: 10),
                        Text(
                          state.history.isEmpty
                              ? 'Your growing story starts here'
                              : 'No activity matches these filters',
                          style: const TextStyle(
                            color: ink,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          state.history.isEmpty
                              ? 'Crop checks and irrigation notes will show up here.'
                              : 'Change the farm or activity filter to see more.',
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: muted),
                        ),
                      ],
                    ),
                  ),
                for (var i = 0; i < events.length; i++)
                  ActivityTile(text: events[i]),
              ],
            ),
          ),
        ],
      );
    },
  );
}

class IrrigationCard extends StatelessWidget {
  const IrrigationCard({super.key, required this.crop});
  final Crop crop;
  Future<Map<String, dynamic>?> _recommendation() async {
    final state = AppState.instance;
    if (state.token == null || crop.id == null) return null;
    try {
      final baseUri = Uri.parse(
        '$apiBase/api/irrigation/recommendation/${crop.id}',
      );
      final uri = crop.moisture >= 0
          ? baseUri.replace(
              queryParameters: {'soilMoisture': '${crop.moisture}'},
            )
          : baseUri;
      final r = await http
          .get(uri, headers: state.headers)
          .timeout(const Duration(seconds: 15));
      if (r.statusCode == 200) return jsonDecode(r.body);
    } catch (_) {}
    return null;
  }

  Future<int?> _enterMoisture(BuildContext context) async {
    final field = TextEditingController(
      text: crop.moisture < 0 ? '' : crop.moisture.toString(),
    );
    return showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Soil moisture'),
        content: TextField(
          controller: field,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            labelText: 'Moisture percentage (0–100)',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, int.tryParse(field.text)),
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  Future<double?> _enterWater(BuildContext context) async {
    final field = TextEditingController(text: '10');
    return showDialog<double>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Record ${crop.name} irrigation'),
        content: TextField(
          controller: field,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(labelText: 'Water amount (litres)'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, double.tryParse(field.text)),
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cutoffs = {
      'Tomato': 35,
      'Potato': 30,
      'Corn': 33,
      'Wheat': 28,
      'Pepper': 32,
    };
    final cutoff = cutoffs[crop.name] ?? 33;
    final fallback = crop.moisture < 0
        ? 'Record irrigation and select the farm soil type to start an estimate.'
        : crop.moisture < cutoff
        ? 'Moisture is below the crop-specific guide. Check irrigation today and consider current weather conditions.'
        : 'Moisture is at or above the crop-specific guide. Recheck the soil tomorrow and check the local forecast.';
    return CardShell(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FutureBuilder<Map<String, dynamic>?>(
            future: _recommendation(),
            builder: (context, s) {
              final data = s.data;
              final source = data?['moistureSource'];
              final moistureLabel = source == 'measured'
                  ? '${data?['soilMoisture'] ?? crop.moisture}% · measured'
                  : source == 'estimated'
                  ? '${data?['moistureEstimate'] ?? 'Estimate unavailable'} · estimate only'
                  : crop.moisture >= 0
                  ? '${crop.moisture}% · measured'
                  : 'No reading';
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.water_drop, color: green),
                      const SizedBox(width: 8),
                      Text(
                        crop.name,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const Spacer(),
                      Flexible(
                        child: Text(
                          moistureLabel,
                          textAlign: TextAlign.end,
                          style: const TextStyle(color: muted, fontSize: 12),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    data?['recommendation'] ?? fallback,
                    style: const TextStyle(
                      color: ink,
                      height: 1.4,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (data != null)
                    Text(
                      '${data['explanation']} Next check: ${data['nextCheck']}.',
                      style: const TextStyle(
                        color: muted,
                        fontSize: 12,
                        height: 1.4,
                      ),
                    ),
                  if (source == 'estimated')
                    Container(
                      margin: const EdgeInsets.only(top: 8),
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF6DF),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        data?['estimateExplanation'] ??
                            'This is an estimate, not a sensor reading.',
                        style: const TextStyle(
                          color: ink,
                          fontSize: 12,
                          height: 1.4,
                        ),
                      ),
                    ),
                  if (source == 'unavailable' &&
                      data?['estimateExplanation'] != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(
                        data!['estimateExplanation'],
                        style: const TextStyle(
                          color: muted,
                          fontSize: 12,
                          height: 1.4,
                        ),
                      ),
                    ),
                  if (s.hasError || s.data == null)
                    const Text(
                      'Could not load the recommendation. Check the API connection and try again.',
                      style: TextStyle(color: muted, fontSize: 12),
                    ),
                ],
              );
            },
          ),
          Wrap(
            children: [
              TextButton(
                onPressed: () async {
                  final reading = await _enterMoisture(context);
                  if (reading != null && reading >= 0 && reading <= 100) {
                    try {
                      await AppState.instance.recordSoil(crop, reading);
                    } catch (error) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              error.toString().replaceFirst('Exception: ', ''),
                            ),
                          ),
                        );
                      }
                    }
                  }
                },
                child: const Text('Update soil reading'),
              ),
              TextButton(
                onPressed: () async {
                  final amount = await _enterWater(context);
                  if (amount != null && amount >= 0) {
                    try {
                      await AppState.instance.recordIrrigation(crop, amount);
                    } catch (error) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              error.toString().replaceFirst('Exception: ', ''),
                            ),
                          ),
                        );
                      }
                    }
                  }
                },
                child: const Text('Record irrigation'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});
  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(20),
    children: [
      const PageTitle('Settings', 'Manage your account and preferences'),
      const SizedBox(height: 18),
      ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: SizedBox(
          height: 174,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.asset('assets/images/farm_hero.jpg', fit: BoxFit.cover),
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Colors.transparent, const Color(0xE6173424)],
                  ),
                ),
              ),
              Positioned(
                left: 16,
                right: 16,
                bottom: 16,
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 26,
                      backgroundColor: Colors.white,
                      child: Text(
                        AppState.instance.farmer.isEmpty
                            ? 'F'
                            : AppState.instance.farmer[0].toUpperCase(),
                        style: const TextStyle(
                          color: green,
                          fontSize: 21,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            AppState.instance.farmer,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            AppState.instance.token == null
                                ? 'Local preview'
                                : 'FarmMind grower',
                            style: const TextStyle(
                              color: Color(0xFFDCE9DF),
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(
                      Icons.verified_rounded,
                      color: Color(0xFFB9D99D),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      const SizedBox(height: 18),
      CardShell(
        child: Column(
          children: [
            ListTile(
              leading: const Icon(Icons.language, color: green),
              title: const Text('Language'),
              subtitle: const Text('Choose your language'),
              trailing: DropdownButton<String>(
                value: AppState.instance.languageCode,
                underline: const SizedBox.shrink(),
                items: const [
                  DropdownMenuItem(value: 'en', child: Text('English')),
                  DropdownMenuItem(value: 'ar', child: Text('العربية')),
                ],
                onChanged: (value) {
                  if (value != null) AppState.instance.setLanguage(value);
                },
              ),
            ),
            Divider(height: 1),
            ListTile(
              leading: Icon(Icons.cloud_outlined, color: green),
              title: Text('Weather location'),
              subtitle: Text('Giza, Egypt'),
            ),
            Divider(height: 1),
            ListTile(
              leading: Icon(Icons.photo_library_outlined, color: green),
              title: Text('Farm photography'),
              subtitle: Text('Images by Unsplash contributors'),
            ),
          ],
        ),
      ),
      const SizedBox(height: 18),
      const SectionHeading(
        'Preferences',
        detail: 'Set how FarmMind works for you',
      ),
      const SizedBox(height: 8),
      CardShell(
        child: Column(
          children: [
            ListTile(
              leading: const Icon(Icons.language_rounded, color: green),
              title: const Text('Language'),
              subtitle: const Text('Choose your app language'),
              trailing: DropdownButton<String>(
                value: AppState.instance.languageCode,
                underline: const SizedBox.shrink(),
                items: const [
                  DropdownMenuItem(value: 'en', child: Text('English')),
                  DropdownMenuItem(value: 'ar', child: Text('العربية')),
                ],
                onChanged: (value) {
                  if (value != null) AppState.instance.setLanguage(value);
                },
              ),
            ),
            const Divider(height: 1),
            ListTile(
              leading: const Icon(Icons.straighten_rounded, color: green),
              title: const Text('Measurement units'),
              subtitle: const Text('Area and weather measurements'),
              trailing: DropdownButton<String>(
                value: AppState.instance.measurementSystem,
                underline: const SizedBox.shrink(),
                items: const [
                  DropdownMenuItem(value: 'Metric', child: Text('Metric')),
                  DropdownMenuItem(value: 'Imperial', child: Text('Imperial')),
                ],
                onChanged: (value) {
                  if (value != null) {
                    AppState.instance.setMeasurementSystem(value);
                  }
                },
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 16),
      const SectionHeading(
        'Notifications',
        detail: 'Choose which care reminders you receive',
      ),
      const SizedBox(height: 8),
      CardShell(
        child: SwitchListTile(
          contentPadding: EdgeInsets.zero,
          value: AppState.instance.alertsEnabled,
          activeThumbColor: green,
          secondary: const Icon(
            Icons.notifications_active_outlined,
            color: green,
          ),
          title: const Text('Crop care reminders'),
          subtitle: const Text('Alerts for irrigation and crop checks'),
          onChanged: AppState.instance.setAlerts,
        ),
      ),
      const SizedBox(height: 16),
      const SectionHeading(
        'Appearance',
        detail: 'FarmMind uses a calm, light field dashboard',
      ),
      const SizedBox(height: 8),
      CardShell(
        child: const ListTile(
          contentPadding: EdgeInsets.zero,
          leading: Icon(Icons.light_mode_outlined, color: green),
          title: Text('Light theme'),
          subtitle: Text('Designed for clear field use'),
          trailing: Icon(Icons.check_circle, color: green),
        ),
      ),
      const SizedBox(height: 20),
      OutlinedButton.icon(
        style: OutlinedButton.styleFrom(
          foregroundColor: const Color(0xFFB34335),
          side: const BorderSide(color: Color(0xFFE7C8C3)),
        ),
        onPressed: () async {
          final state = AppState.instance;
          if (state.token != null) {
            try {
              await http
                  .post(
                    Uri.parse('$apiBase/api/auth/logout'),
                    headers: state.headers,
                  )
                  .timeout(const Duration(seconds: 5));
            } catch (_) {}
          }
          state.clearSession();
          if (!context.mounted) return;
          Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(builder: (_) => const LoginScreen()),
            (_) => false,
          );
        },
        icon: const Icon(Icons.logout),
        label: const Text('Sign out'),
      ),
    ],
  );
}

class CropTile extends StatelessWidget {
  const CropTile({super.key, required this.crop, this.large = false});
  final Crop crop;
  final bool large;
  @override
  Widget build(BuildContext context) {
    final ok = crop.status == 'Healthy';
    return CardShell(
      child: Column(
        children: [
          if (large) ...[
            CropPhoto(name: crop.name, height: 128),
            const SizedBox(height: 14),
          ],
          Row(
            children: [
              CropPhoto(name: crop.name, height: 54, width: 58),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      crop.name,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: ink,
                      ),
                    ),
                    Text(
                      '${crop.farm} · ${crop.date}',
                      style: const TextStyle(color: muted, fontSize: 12),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                decoration: BoxDecoration(
                  color: ok ? const Color(0xFFE6F2E8) : const Color(0xFFFFEFE4),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  crop.status,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: ok ? green : const Color(0xFFB85A32),
                  ),
                ),
              ),
            ],
          ),
          if (large) ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton.icon(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => AddCropScreen(crop: crop),
                    ),
                  ),
                  icon: const Icon(Icons.edit_outlined),
                  label: const Text('Edit'),
                ),
                TextButton.icon(
                  onPressed: () async {
                    final ok = await showDialog<bool>(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        title: const Text('Delete crop?'),
                        content: Text('Delete ${crop.name} and its history?'),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(ctx, false),
                            child: const Text('Cancel'),
                          ),
                          FilledButton(
                            onPressed: () => Navigator.pop(ctx, true),
                            child: const Text('Delete'),
                          ),
                        ],
                      ),
                    );
                    if (ok == true) await AppState.instance.deleteCrop(crop);
                  },
                  icon: const Icon(Icons.delete_outline),
                  label: const Text('Delete'),
                ),
              ],
            ),
            const SizedBox(height: 15),
            Row(
              children: [
                const Text(
                  'Soil moisture',
                  style: TextStyle(color: muted, fontSize: 12),
                ),
                const Spacer(),
                Text(
                  '${crop.moisture}%',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 7),
            ClipRRect(
              borderRadius: BorderRadius.circular(5),
              child: LinearProgressIndicator(
                value: crop.moisture < 0 ? 0 : crop.moisture / 100,
                minHeight: 7,
                color: crop.moisture < 35 ? Colors.orange : green,
                backgroundColor: const Color(0xFFE8ECE8),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class ActivityTile extends StatelessWidget {
  const ActivityTile({super.key, required this.text, this.onTap});
  final String text;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) {
    final lower = text.toLowerCase();
    final icon = lower.contains('irrigation')
        ? Icons.water_drop_rounded
        : lower.contains('scan')
        ? Icons.center_focus_strong_rounded
        : lower.contains('soil')
        ? Icons.grass_rounded
        : Icons.check_circle_rounded;
    final color = lower.contains('irrigation')
        ? const Color(0xFF4789B7)
        : lower.contains('scan')
        ? const Color(0xFFAC7440)
        : green;
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: CardShell(
        onTap: onTap,
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: color.withValues(alpha: .11),
                borderRadius: BorderRadius.circular(13),
              ),
              child: Icon(icon, color: color, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                text,
                style: const TextStyle(fontSize: 13, color: ink, height: 1.35),
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: Color(0xFFABB5AD)),
          ],
        ),
      ),
    );
  }
}

class CardShell extends StatelessWidget {
  const CardShell({super.key, required this.child, this.onTap});
  final Widget child;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white,
    borderRadius: BorderRadius.circular(12),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFE3E9E3)),
          boxShadow: const [
            BoxShadow(
              color: Color(0x080D2416),
              blurRadius: 10,
              offset: Offset(0, 3),
            ),
          ],
        ),
        child: child,
      ),
    ),
  );
}

class CropPhoto extends StatelessWidget {
  const CropPhoto({
    super.key,
    required this.name,
    this.height = 116,
    this.width = double.infinity,
  });
  final String name;
  final double height, width;
  @override
  Widget build(BuildContext context) {
    final lower = name.toLowerCase();
    final asset = lower.contains('tomato') || lower.contains('pepper')
        ? 'tomatoes.jpg'
        : lower.contains('corn') || lower.contains('maize')
        ? 'corn.jpg'
        : lower.contains('wheat')
        ? 'wheat.jpg'
        : 'seedling.jpg';
    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: SizedBox(
        height: height,
        width: width,
        child: Image.asset(
          'assets/images/$asset',
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) => Container(
            color: const Color(0xFFE5F1E8),
            child: const Icon(Icons.eco, color: green),
          ),
        ),
      ),
    );
  }
}

String _imageForFarm(AppState state, Farm farm) {
  final crops = state.crops.where((crop) => crop.farm == farm.name);
  if (crops.isNotEmpty) {
    final name = crops.first.name.toLowerCase();
    if (name.contains('tomato') || name.contains('pepper')) {
      return 'assets/images/tomatoes.jpg';
    }
    if (name.contains('corn') || name.contains('maize')) {
      return 'assets/images/corn.jpg';
    }
    if (name.contains('wheat')) {
      return 'assets/images/wheat.jpg';
    }
  }
  return 'assets/images/farm_hero.jpg';
}

class PageTitle extends StatelessWidget {
  const PageTitle(
    this.title,
    this.subtitle, {
    super.key,
    this.action,
    this.onAction,
  });
  final String title, subtitle;
  final String? action;
  final VoidCallback? onAction;
  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.center,
    children: [
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title.toUpperCase(),
              style: const TextStyle(
                color: green,
                fontSize: 10,
                letterSpacing: 1.1,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              title,
              style: const TextStyle(
                fontSize: 25,
                height: 1.15,
                fontWeight: FontWeight.w800,
                color: ink,
              ),
            ),
            const SizedBox(height: 5),
            Text(subtitle, style: const TextStyle(color: muted, fontSize: 13)),
          ],
        ),
      ),
      if (action != null) ...[
        const SizedBox(width: 10),
        FilledButton.icon(
          onPressed: onAction,
          style: primaryButton,
          icon: const Icon(Icons.add_rounded, size: 18),
          label: Text(action!),
        ),
      ],
    ],
  );
}

class SectionHeading extends StatelessWidget {
  const SectionHeading(
    this.title, {
    super.key,
    this.detail,
    this.action,
    this.onTap,
  });
  final String title;
  final String? detail;
  final String? action;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 15,
                color: ink,
              ),
            ),
            if (detail != null) ...[
              const SizedBox(height: 3),
              Text(detail!, style: const TextStyle(color: muted, fontSize: 11)),
            ],
          ],
        ),
      ),
      if (action != null) TextButton(onPressed: onTap, child: Text(action!)),
    ],
  );
}

class Field extends StatelessWidget {
  const Field({
    super.key,
    required this.controller,
    required this.label,
    required this.icon,
    this.obscure = false,
    this.keyboard,
  });
  final TextEditingController controller;
  final String label;
  final IconData icon;
  final bool obscure;
  final TextInputType? keyboard;
  @override
  Widget build(BuildContext context) => TextField(
    controller: controller,
    obscureText: obscure,
    keyboardType: keyboard,
    decoration: inputDecoration(icon).copyWith(
      labelText: translateUiText(label, AppState.instance.languageCode == 'ar'),
    ),
  );
}

InputDecoration inputDecoration(IconData icon) => InputDecoration(
  prefixIcon: Icon(icon, color: muted, size: 20),
  filled: true,
  fillColor: Colors.white,
  border: OutlineInputBorder(
    borderRadius: BorderRadius.circular(10),
    borderSide: BorderSide.none,
  ),
  enabledBorder: OutlineInputBorder(
    borderRadius: BorderRadius.circular(10),
    borderSide: const BorderSide(color: Color(0xFFE5EAE5)),
  ),
  focusedBorder: OutlineInputBorder(
    borderRadius: BorderRadius.circular(10),
    borderSide: const BorderSide(color: green, width: 1.5),
  ),
  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
);
const primaryButton = ButtonStyle(
  backgroundColor: WidgetStatePropertyAll(green),
  foregroundColor: WidgetStatePropertyAll(Colors.white),
  shape: WidgetStatePropertyAll(
    RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(10))),
  ),
);

class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.small = false});
  final bool small;
  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: small
        ? MainAxisAlignment.start
        : MainAxisAlignment.center,
    children: [
      Container(
        width: small ? 34 : 48,
        height: small ? 34 : 48,
        decoration: BoxDecoration(
          color: green,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Icon(Icons.eco, color: Colors.white, size: small ? 20 : 29),
      ),
      const SizedBox(width: 10),
      Text(
        'FarmMind',
        style: TextStyle(
          color: ink,
          fontSize: small ? 19 : 26,
          fontWeight: FontWeight.w800,
          letterSpacing: -.5,
        ),
      ),
    ],
  );
}

class _LanguagePicker extends StatelessWidget {
  const _LanguagePicker();

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12),
    decoration: BoxDecoration(
      color: Colors.white,
      border: Border.all(color: const Color(0xFFE5EAE5)),
      borderRadius: BorderRadius.circular(14),
    ),
    child: DropdownButtonHideUnderline(
      child: DropdownButton<String>(
        value: AppState.instance.languageCode,
        icon: const Icon(Icons.language_rounded, color: green),
        items: const [
          DropdownMenuItem(value: 'en', child: Text('English')),
          DropdownMenuItem(value: 'ar', child: Text('العربية')),
        ],
        onChanged: (value) {
          if (value != null) AppState.instance.setLanguage(value);
        },
      ),
    ),
  );
}
