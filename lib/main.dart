import 'package:flutter/material.dart';
import 'db.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Gujarat Tourist Guide',
      theme: ThemeData(colorScheme: ColorScheme.fromSeed(seedColor: Colors.green)),
      routes: {
        '/': (_) => const LoginScreen(),
        '/register': (_) => const RegisterScreen(),
        '/home': (ctx) {
          final email = ModalRoute.of(ctx)!.settings.arguments as String?;
          return HomeScreen(userEmail: email ?? '');
        },
        '/place': (ctx) {
          final args = ModalRoute.of(ctx)!.settings.arguments as Map<String, Object?>?;
          return PlaceScreen(place: args ?? {});
        },
        '/tickets': (ctx) {
          final email = ModalRoute.of(ctx)!.settings.arguments as String?;
          return TicketsScreen(userEmail: email ?? '');
        },
      },
    );
  }
}

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final emailC = TextEditingController();
  final passC = TextEditingController();
  bool loading = false;

  void goRegister() {
    Navigator.pushNamed(context, '/register');
  }

  Future<void> doLogin() async {
    setState(() => loading = true);
    final user = await AppDatabase.instance.login(emailC.text.trim(), passC.text);
    setState(() => loading = false);
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Invalid credentials')));
      return;
    }
    Navigator.pushReplacementNamed(context, '/home', arguments: user['email'] as String? ?? '');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Gujarat Tourist Guide')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 12),
            TextField(controller: emailC, decoration: const InputDecoration(labelText: 'Email')),
            const SizedBox(height: 12),
            TextField(controller: passC, obscureText: true, decoration: const InputDecoration(labelText: 'Password')),
            const SizedBox(height: 20),
            ElevatedButton(onPressed: loading ? null : doLogin, child: Text(loading ? '...' : 'Login')),
            TextButton(onPressed: goRegister, child: const Text('New user? Register')),
          ],
        ),
      ),
    );
  }
}

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});
  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final nameC = TextEditingController();
  final emailC = TextEditingController();
  final passC = TextEditingController();
  bool loading = false;

  Future<void> doRegister() async {
    setState(() => loading = true);
    try {
      await AppDatabase.instance.registerUser(nameC.text.trim(), emailC.text.trim(), passC.text);
      if (!mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Registered. Login now.')));
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Email already used')));
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Register')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(controller: nameC, decoration: const InputDecoration(labelText: 'Name')),
            const SizedBox(height: 12),
            TextField(controller: emailC, decoration: const InputDecoration(labelText: 'Email')),
            const SizedBox(height: 12),
            TextField(controller: passC, obscureText: true, decoration: const InputDecoration(labelText: 'Password')),
            const SizedBox(height: 20),
            ElevatedButton(onPressed: loading ? null : doRegister, child: Text(loading ? '...' : 'Create Account')),
          ],
        ),
      ),
    );
  }
}

class HomeScreen extends StatefulWidget {
  final String userEmail;
  const HomeScreen({super.key, required this.userEmail});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<Map<String, Object?>> places = [];
  bool loading = true;

  String imgForTitle(String title) {
    final key = title.trim().toLowerCase();
    if (key.contains('statue of unity')) return 'assets/images/statue_of_unity.png';
    if (key.contains('somnath')) return 'assets/images/somanath_temple.png';
    if (key.contains('gir')) return 'assets/images/gir_national_park.png';
    if (key.contains('rann')) return 'assets/images/rann_of_kutch.png';
    if (key.contains('sabarmati')) return 'assets/images/sabrmati_ashram.png';
    return 'assets/images/statue_of_unity.png';
  }

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    final data = await AppDatabase.instance.getPlaces();
    setState(() {
      places = data;
      loading = false;
    });
  }

  void openTickets() {
    Navigator.pushNamed(context, '/tickets', arguments: widget.userEmail);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Tourist Places'), actions: [
        IconButton(onPressed: openTickets, icon: const Icon(Icons.confirmation_number))
      ]),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : ListView.separated(
              itemCount: places.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (ctx, i) {
                final p = places[i];
                final title = (p['title'] ?? '') as String;
                return ListTile(
                  leading: Image.asset(imgForTitle(title), width: 56, height: 56, fit: BoxFit.cover),
                  title: Text(title),
                  subtitle: Text(((p['city'] ?? '') as String) + ' • ' + ((p['desc'] ?? '') as String)),
                  onTap: () => Navigator.pushNamed(context, '/place', arguments: {'place': p, 'email': widget.userEmail}),
                );
              },
            ),
    );
  }
}

class PlaceScreen extends StatefulWidget {
  final Map<String, Object?> place;
  const PlaceScreen({super.key, required this.place});
  @override
  State<PlaceScreen> createState() => _PlaceScreenState();
}

class _PlaceScreenState extends State<PlaceScreen> {
  DateTime date = DateTime.now();

  Future<void> pickDate() async {
    final d = await showDatePicker(context: context, initialDate: date, firstDate: DateTime.now(), lastDate: DateTime.now().add(const Duration(days: 365)));
    if (d != null) setState(() => date = d);
  }

  Future<void> book() async {
    final map = widget.place;
    final p = map['place'] as Map<String, Object?>? ?? {};
    final email = map['email'] as String? ?? '';
    final id = p['id'] as String?;
    if (id == null) return;
    final visitDate = '${date.year}-${date.month.toString().padLeft(2,'0')}-${date.day.toString().padLeft(2,'0')}';
    await AppDatabase.instance.createTicket(userEmail: email, placeId: id, visitDate: visitDate);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Ticket booked')));
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final map = widget.place;
    final p = map['place'] as Map<String, Object?>? ?? {};
    return Scaffold(
      appBar: AppBar(title: Text(((p['title'] ?? '') as String))),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Image.asset(
              ((p['title'] ?? '') as String).toLowerCase().contains('statue of unity')
                  ? 'assets/images/statue_of_unity.png'
                  : ((p['title'] ?? '') as String).toLowerCase().contains('somnath')
                      ? 'assets/images/somanath_temple.png'
                      : ((p['title'] ?? '') as String).toLowerCase().contains('gir')
                          ? 'assets/images/gir_national_park.png'
                          : ((p['title'] ?? '') as String).toLowerCase().contains('rann')
                              ? 'assets/images/rann_of_kutch.png'
                              : 'assets/images/sabrmati_ashram.png',
              height: 180,
              fit: BoxFit.cover,
            ),
            const SizedBox(height: 12),
            Text(((p['city'] ?? '') as String), style: const TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Text(((p['desc'] ?? '') as String)),
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Visit: ${date.year}-${date.month.toString().padLeft(2,'0')}-${date.day.toString().padLeft(2,'0')}'),
                TextButton(onPressed: pickDate, child: const Text('Pick Date')),
              ],
            ),
            const SizedBox(height: 16),
            ElevatedButton(onPressed: book, child: const Text('Book Ticket')),
          ],
        ),
      ),
    );
  }
}

class TicketsScreen extends StatefulWidget {
  final String userEmail;
  const TicketsScreen({super.key, required this.userEmail});
  @override
  State<TicketsScreen> createState() => _TicketsScreenState();
}

class _TicketsScreenState extends State<TicketsScreen> {
  List<Map<String, Object?>> tickets = [];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    final data = await AppDatabase.instance.getUserTickets(widget.userEmail);
    setState(() {
      tickets = data;
      loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('My Tickets')),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : ListView.separated(
              itemCount: tickets.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (ctx, i) {
                final t = tickets[i];
                final title = (t['title'] ?? '') as String;
                final city = (t['city'] ?? '') as String;
                final ticketNo = (t['ticketNo'] ?? '') as String;
                final date = (t['visitDate'] ?? '') as String;
                return ListTile(
                  leading: const Icon(Icons.confirmation_num_outlined),
                  title: Text(title + ' (' + city + ')'),
                  subtitle: Text('Ticket: ' + ticketNo + '\nDate: ' + date),
                  isThreeLine: true,
                );
              },
            ),
    );
  }
}
