import 'package:flutter/material.dart';

void main() {
  runApp(const SolarProApp());
}

class SolarProApp extends StatelessWidget {
  const SolarProApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'ဆိုလာစနစ် တွက်ချက်စက်',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.amber.shade700,
          brightness: Brightness.light,
        ),
        useMaterial3: true,
      ),
      home: const MainHomeScreen(),
    );
  }
}

class Appliance {
  String name;
  double watts;
  int quantity;
  double hoursPerDay;
  double startingFactor; // For inductive loads (e.g., Air-con = 4x, Fridge = 5x)

  Appliance({
    required this.name,
    required this.watts,
    required this.quantity,
    required this.hoursPerDay,
    this.startingFactor = 1.0,
  });

  double get totalWatts => watts * quantity;
  double get dailyWh => watts * quantity * hoursPerDay;
  double get startingWatts => watts * quantity * startingFactor;
}

class MainHomeScreen extends StatefulWidget {
  const MainHomeScreen({super.key});

  @override
  State<MainHomeScreen> createState() => _MainHomeScreenState();
}

class _MainHomeScreenState extends State<MainHomeScreen> {
  int _currentIndex = 0;

  // Shared Appliance List (Default from Book Page 14 / 22)
  final List<Appliance> _appliances = [
    Appliance(name: 'မီးသီး', watts: 20, quantity: 3, hoursPerDay: 4),
    Appliance(name: 'မီးချောင်း', watts: 40, quantity: 1, hoursPerDay: 3),
    Appliance(name: 'ပန်ကာ (Fan)', watts: 40, quantity: 2, hoursPerDay: 6),
    Appliance(name: 'ရေနွေးအိုး', watts: 1500, quantity: 1, hoursPerDay: 0.5),
    Appliance(name: 'ထမင်းပေါင်းအိုး', watts: 1000, quantity: 1, hoursPerDay: 1),
    Appliance(
        name: 'ရေခဲသေတ္တာ',
        watts: 60,
        quantity: 1,
        hoursPerDay: 12,
        startingFactor: 5.0),
    Appliance(
        name: 'ရေတင်ပန့် (Pump)',
        watts: 560,
        quantity: 1,
        hoursPerDay: 0.5,
        startingFactor: 3.0),
    Appliance(name: 'Socket outlets', watts: 10, quantity: 2, hoursPerDay: 2),
  ];

  // System Parameters
  int _systemVoltage = 24;
  String _batteryType = 'Lithium (80% DoD)';
  double _backupDays = 1.0;
  double _peakSunHours = 4.0;
  double _panelWattSize = 550;
  String _inverterCalcMode = 'Basic (+20% Rule)'; // or 'Advanced (65% Rule)'

  // Meter Bill Controller
  final TextEditingController _monthlyUnitCtrl =
      TextEditingController(text: '49');

  @override
  void dispose() {
    _monthlyUnitCtrl.dispose();
    super.dispose();
  }

  // --- Calculations ---
  double get _totalDailyWh =>
      _appliances.fold(0.0, (sum, item) => sum + item.dailyWh);

  double get _peakLoadWatts =>
      _appliances.fold(0.0, (sum, item) => sum + item.totalWatts);

  double get _totalStartingLoadWatts =>
      _appliances.fold(0.0, (sum, item) => sum + item.startingWatts);

  // Inverter Size Calculation
  double get _recommendedInverterWatts {
    if (_inverterCalcMode.contains('Basic')) {
      return _peakLoadWatts * 1.2; // Book Page 20: +20%
    } else {
      // Book Page 214: 65% Rule
      return _peakLoadWatts / 0.65;
    }
  }

  double get _suggestedInverterKw {
    final kw = _recommendedInverterWatts / 1000.0;
    const standardSizes = [1.0, 2.0, 3.0, 5.0, 8.0, 10.0, 11.0, 12.0, 15.0, 20.0];
    for (final size in standardSizes) {
      if (kw <= size) return size;
    }
    return kw.ceilToDouble();
  }

  // Battery Calculation (Book Page 23: DOD * 0.93 inverter efficiency)
  double get _batteryDod => _batteryType.contains('Lithium') ? 0.8 : 0.5;
  double get _requiredBatteryWh =>
      (_totalDailyWh * _backupDays) / (_batteryDod * 0.93);
  double get _requiredBatteryAh => _requiredBatteryWh / _systemVoltage;
  // Solar Panel Calculation (Book Page 25: 0.7 loss factor)
  double get _baseSolarWattsNeeded =>
      _peakSunHours > 0 ? (_requiredBatteryWh / _peakSunHours) : 0;
  double get _installedSolarWattsNeeded => _baseSolarWattsNeeded / 0.7;
  int get _panelCount => (_installedSolarWattsNeeded / _panelWattSize).ceil();

  // DC to AC Ratio
  double get _dcToAcRatio => _suggestedInverterKw > 0
      ? ((_panelCount * _panelWattSize) / 1000.0) / _suggestedInverterKw
      : 0;

  void _loadPreset(String preset) {
    setState(() {
      _appliances.clear();
      if (preset == 'basic') {
        _appliances.addAll([
          Appliance(name: 'မီးသီး', watts: 20, quantity: 3, hoursPerDay: 4),
          Appliance(name: 'မီးချောင်း', watts: 40, quantity: 1, hoursPerDay: 3),
          Appliance(name: 'ပန်ကာ (Fan)', watts: 40, quantity: 2, hoursPerDay: 6),
          Appliance(
              name: 'ရေနွေးအိုး', watts: 1500, quantity: 1, hoursPerDay: 0.5),
          Appliance(
              name: 'ထမင်းပေါင်းအိုး',
              watts: 1000,
              quantity: 1,
              hoursPerDay: 1),
          Appliance(
              name: 'ရေခဲသေတ္တာ',
              watts: 60,
              quantity: 1,
              hoursPerDay: 12,
              startingFactor: 5.0),
          Appliance(
              name: 'ရေတင်ပန့် (Pump)',
              watts: 560,
              quantity: 1,
              hoursPerDay: 0.5,
              startingFactor: 3.0),
          Appliance(
              name: 'Socket outlets', watts: 10, quantity: 2, hoursPerDay: 2),
        ]);
        _systemVoltage = 24;
        _panelWattSize = 550;
        _inverterCalcMode = 'Basic (+20% Rule)';
      } else {
        // Air-con 1.5HP x2 Preset (Book Page 209)
        _appliances.addAll([
          Appliance(name: 'မီးသီး', watts: 20, quantity: 3, hoursPerDay: 4),
          Appliance(name: 'မီးချောင်း', watts: 40, quantity: 1, hoursPerDay: 3),
          Appliance(name: 'ပန်ကာ (Fan)', watts: 40, quantity: 2, hoursPerDay: 6),
          Appliance(
              name: 'ရေနွေးအိုး', watts: 1500, quantity: 1, hoursPerDay: 0.5),
          Appliance(
              name: 'ထမင်းပေါင်းအိုး',
              watts: 1000,
              quantity: 1,
              hoursPerDay: 1),
          Appliance(
              name: 'ရေခဲသေတ္တာ',
              watts: 60,
              quantity: 1,
              hoursPerDay: 12,
              startingFactor: 5.0),
          Appliance(
              name: 'ရေတင်ပန့် (Pump)',
              watts: 560,
              quantity: 1,
              hoursPerDay: 0.5,
              startingFactor: 3.0),
          Appliance(
              name: 'Socket outlets', watts: 10, quantity: 2, hoursPerDay: 2),
          Appliance(
              name: 'Air-Con (1.5 HP)',
              watts: 1119,
              quantity: 2,
              hoursPerDay: 10,
              startingFactor: 4.0),
        ]);
        _systemVoltage = 48; // or 51.2V LiFePO4
        _panelWattSize = 650;
        _inverterCalcMode = 'Advanced (65% Rule)';
      }
    });
  }

  void _showAddApplianceDialog() {
    final nameCtrl = TextEditingController();
    final wattCtrl = TextEditingController();
    final qtyCtrl = TextEditingController(text: '1');
    final hourCtrl = TextEditingController(text: '4');
    final startCtrl = TextEditingController(text: '1.0');

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('ပစ္စည်းအသစ်ထည့်ရန်'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(
                    labelText: 'ပစ္စည်းအမည် (ဥပမာ - Air-Con)'),
                ),
              TextField(
                controller: wattCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'မီးအား (Watt)'),
              ),
              TextField(
                controller: qtyCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'အရေအတွက်'),
              ),
              TextField(
                controller: hourCtrl,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration:
                    const InputDecoration(labelText: 'တစ်နေ့သုံးချိန် (နာရီ)'),
              ),
              TextField(
                controller: startCtrl,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                    labelText: 'Starting Factor (မော်တာပါလျှင် 3–5)'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('ပယ်ဖျက်')),
          FilledButton(
            onPressed: () {
              final name = nameCtrl.text.trim();
              final watts = double.tryParse(wattCtrl.text) ?? 0;
              final qty = int.tryParse(qtyCtrl.text) ?? 1;
              final hours = double.tryParse(hourCtrl.text) ?? 0;
              final factor = double.tryParse(startCtrl.text) ?? 1.0;

              if (name.isNotEmpty && watts > 0 && qty > 0 && hours > 0) {
                setState(() {
                  _appliances.add(Appliance(
                    name: name,
                    watts: watts,
                    quantity: qty,
                    hoursPerDay: hours,
                    startingFactor: factor < 1.0 ? 1.0 : factor,
                  ));
                });
                Navigator.pop(context);
              }
            },
            child: const Text('ထည့်မည်'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      _buildCalculatorTab(),
      _buildBillCalculatorTab(),
      _buildSystemGuideTab(),
      _buildWiringGuideTab(),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('ဆိုလာစနစ် တွက်ချက်စက် & လမ်းညွှန်'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: pages[_currentIndex],
      floatingActionButton: _currentIndex == 0
          ? FloatingActionButton.extended(
              onPressed: _showAddApplianceDialog,
              icon: const Icon(Icons.add),
              label: const Text('ပစ္စည်းထည့်ရန်'),
            )
          : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (idx) => setState(() => _currentIndex = idx),
        destinations: const [
          NavigationDestination(
              icon: Icon(Icons.calculate), label: 'တွက်ချက်စက်'),
          NavigationDestination(
              icon: Icon(Icons.receipt_long), label: 'မီတာဘေလ်'),
          NavigationDestination(
              icon: Icon(Icons.solar_power), label: 'ဆိုလာစနစ်'),
          NavigationDestination(
              icon: Icon(Icons.cable), label: 'ချိတ်ဆက်မှု'),
        ],
      ),
    );
  }

  // --- TAB 1: CALCULATOR ---
  Widget _buildCalculatorTab() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Preset Buttons
        Wrap(
          spacing: 8,
          children: [
            ActionChip(
              avatar: const Icon(Icons.home, size: 18),
              label: const Text('အခြေခံအိမ်သုံး (3.63 kWh)'),
              onPressed: () => _loadPreset('basic'),
              ),
            ActionChip(
              avatar: const Icon(Icons.ac_unit, size: 18),
              label: const Text('Air-Con ၂ လုံးပါ (26.01 kWh)'),
              onPressed: () => _loadPreset('aircon'),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // Results Summary Card
        Card(
          color: Colors.amber.shade50,
          elevation: 2,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'တွက်ချက်မှု ရလဒ်များ (အနှစ်ချုပ်)',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const Divider(),
                _resRow('တစ်နေ့တာ သုံးစွဲအား',
                    '${(_totalDailyWh / 1000).toStringAsFixed(2)} kWh (${_totalDailyWh.toStringAsFixed(0)} Wh)'),
                _resRow('တစ်ပြိုင်နက် အများဆုံးဝန်',
                    '${_peakLoadWatts.toStringAsFixed(0)} W (${(_peakLoadWatts / 1000).toStringAsFixed(2)} kW)'),
                _resRow('Starting Load (မော်တာပါ)',
                    '${_totalStartingLoadWatts.toStringAsFixed(0)} W'),
                const Divider(height: 16),
                _resRow('အကြံပြု Inverter Size',
                    '${_suggestedInverterKw.toStringAsFixed(0)} kW (တွက်ချက်မှု: ${(_recommendedInverterWatts / 1000).toStringAsFixed(2)} kW)'),
                _resRow('Battery Capacity ($_systemVoltage V)',
                    '${(_requiredBatteryWh / 1000).toStringAsFixed(2)} kWh (${_requiredBatteryAh.toStringAsFixed(0)} Ah)'),
                _resRow('လိုအပ်သော Solar Panel',
                    '${_installedSolarWattsNeeded.toStringAsFixed(0)} W (≈ $_panelCount ချပ် x ${_panelWattSize.toInt()}W)'),
                _resRow('DC to AC Ratio', _dcToAcRatio.toStringAsFixed(2)),
                const SizedBox(height: 8),
                Text(
                  'မှတ်ချက်: Battery တွက်ချက်မှုတွင် Inverter Efficiency 93% နှင့် Solar Loss Factor 0.7 (70%) ကို အသုံးပြုထားပါသည်။',
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),

        // Settings Card
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('စနစ် သတ်မှတ်ချက်များ',
                    style:
                        TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<int>(
                        value: _systemVoltage,
                        decoration:
                            const InputDecoration(labelText: 'System Voltage'),
                        items: const [
                          DropdownMenuItem(value: 12, child: Text('12 V')),
                          DropdownMenuItem(value: 24, child: Text('24 V')),
                          DropdownMenuItem(value: 48, child: Text('48 V')),
                        ],
                        onChanged: (v) {
                          if (v != null) setState(() => _systemVoltage = v);
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        value: _batteryType,
                        decoration:
                            const InputDecoration(labelText: 'ဘက်ထရီအမျိုးအစား'),
                        items: const [
                          DropdownMenuItem(
                              value: 'Lithium (80% DoD)',
                              child: Text('Lithium (80%)')),
                          DropdownMenuItem(
                              value: 'Lead-Acid (50% DoD)',
                              child: Text('Lead-Acid (50%)')),
                        ],
                        onChanged: (v) {
                          if (v != null) setState(() => _batteryType = v);
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        value: _inverterCalcMode,
                        decoration:
                            const InputDecoration(labelText: 'Inverter တွက်နည်း'),
                        items: const [
                          DropdownMenuItem(
                              value: 'Basic (+20% Rule)',
                              child: Text('+20% Rule')),
                          DropdownMenuItem(
                              value: 'Advanced (65% Rule)',
                              child: Text('65% Rule')),
                        ],
                        onChanged: (v) {
                          if (v != null) setState(() => _inverterCalcMode = v);
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: DropdownButtonFormField<double>(
                        value: _backupDays,
                        decoration:
                            const InputDecoration(labelText: 'Backup Days'),
                        items: const [
                          DropdownMenuItem(value: 1.0, child: Text('1 Day')),
                          DropdownMenuItem(value: 1.5, child: Text('1.5 Days')),
                          DropdownMenuItem(value: 2.0, child: Text('2 Days')),
                        ],
                        onChanged: (v) {
                          if (v != null) setState(() => _backupDays = v);
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<double>(
                        value: _panelWattSize,
                        decoration:
                            const InputDecoration(labelText: 'Solar Panel (W)'),
                        items: const [
                          DropdownMenuItem(value: 450, child: Text('450 W')),
                          DropdownMenuItem(value: 550, child: Text('550 W')),
                          DropdownMenuItem(value: 580, child: Text('580 W')),
                          DropdownMenuItem(value: 650, child: Text('650 W')),
                        ],
                        onChanged: (v) {
                          if (v != null) setState(() => _panelWattSize = v);
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                              'နေရောင်ခြည်ရချိန်: ${_peakSunHours.toStringAsFixed(1)} hr'),
                          Slider(
                            value: _peakSunHours,
                            min: 3.0,
                            max: 7.0,
                            divisions: 8,
                            onChanged: (v) => setState(() => _peakSunHours = v),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),

        const Text('အိမ်သုံးပစ္စည်း စာရင်း',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),

        ..._appliances.asMap().entries.map((entry) {
          final i = entry.key;
          final item = entry.value;
          return Card(
            child: ListTile(
              leading: const CircleAvatar(child: Icon(Icons.bolt)),
              title: Text('${item.name} (x${item.quantity})'),
              subtitle: Text(
                '${item.watts.toInt()}W × ${item.hoursPerDay} hr = ${item.dailyWh.toStringAsFixed(0)} Wh/နေ့' 
                  '${item.startingFactor > 1 ? " | Start: ${item.startingFactor}x" : ""}'), 
              trailing: IconButton( 
                icon: const Icon(Icons.delete_outline, color: Colors.red), 
                onPressed: () => setState(() => _appliances.removeAt(i)), 
              ), 
            ), 
          ); 
        }), 
        const SizedBox(height: 80), 
      ], 
    ); 
  } 
 
  // --- TAB 2: METER BILL CALCULATOR --- 
  Widget _buildBillCalculatorTab() { 
    final monthlyUnits = double.tryParse(_monthlyUnitCtrl.text) ?? 0; 
    final dailyUnits = monthlyUnits / 30.0; 
    final dailyWh = dailyUnits * 1000.0; 
 
    return ListView( 
      padding: const EdgeInsets.all(16), 
      children: [ 
        Card( 
          child: Padding( 
            padding: const EdgeInsets.all(16), 
            child: Column( 
              crossAxisAlignment: CrossAxisAlignment.start, 
              children: [ 
                const Text('အိမ်သုံးယူနစ် (မီတာဘေလ်) မှ တွက်ချက်ခြင်း', 
                    style: 
                        TextStyle(fontSize: 18, fontWeight: FontWeight.bold)), 
                const SizedBox(height: 12), 
                TextField( 
                  controller: _monthlyUnitCtrl, 
                  keyboardType: 
                      const TextInputType.numberWithOptions(decimal: true), 
                  decoration: const InputDecoration( 
                    labelText: 'တစ်လတာ သုံးစွဲယူနစ် (kWh / Units)', 
                    border: OutlineInputBorder(), 
                    suffixText: 'Units', 
                  ), 
                  onChanged: (_) => setState(() {}), 
                ), 
                const SizedBox(height: 16), 
                Container( 
                  padding: const EdgeInsets.all(16), 
                  decoration: BoxDecoration( 
                    color: Colors.amber.shade50, 
                    borderRadius: BorderRadius.circular(12), 
                  ), 
                  child: Column( 
                    children: [ 
                      _resRow('တစ်လတာ စုစုပေါင်းစွမ်းအင်', 
                          '${(monthlyUnits * 1000).toStringAsFixed(0)} Wh (${monthlyUnits.toStringAsFixed(1)} kWh)'), 
                      const Divider(), 
                      _resRow('တစ်နေ့ အသုံးပြု ယူနစ်', 
                          '${dailyUnits.toStringAsFixed(3)} ယူနစ်'), 
                      _resRow('တစ်နေ့ အသုံးပြု စွမ်းအင်', 
                          '${dailyWh.toStringAsFixed(0)} Wh'), 
                    ], 
                  ), 
                ), 
              ], 
            ), 
          ), 
        ), 
      ], 
    ); 
  } 
 
  // --- TAB 3: SOLAR SYSTEMS & PANEL GUIDE --- 
  Widget _buildSystemGuideTab() { 
    return ListView( 
      padding: const EdgeInsets.all(16), 
      children: [ 
        _infoCard( 
          'ဆိုလာစနစ် (၄) မျိုး', 
          '• 1. On-grid (Grid-tied): EPC မီးအမြဲမှန်သောနေရာများတွင် သုံးရန်\n' 
              '• 2. Off-grid (Stand-alone): EPC မီးမရသောနေရာများတွင် အဓိကသုံးရန်\n' 
              '• 3. Grid-tied with Battery Backup: On-grid ကို backup ဘက်ထရီတွဲသုံးရန်\n' 
              '• 4. Hybrid Solar System: ဆိုလာ၊ EPC မီး နှင့် ဘက်ထရီ သုံးမျိုးလုံးပေါင်းစပ်သုံးရန်', 
        ), 
        _infoCard( 
          'ဆိုလာအမျိုးအစား (၃) မျိုး နှိုင်းယှဉ်ချက်', 
          '• Monocrystalline: စွမ်းဆောင်ရည် 18%–24% | သက်တမ်း 25–40 နှစ် | အနက်ရောင် | ဈေးမြင့်\n' 
              '• Polycrystalline: စွမ်းဆောင်ရည် 15%–18% | သက်တမ်း 20–35 နှစ် | အပြာရောင် | ဈေးအလယ်အလတ်\n' 
              '• Thin-Film: စွမ်းဆောင်ရည် 10%–12% | သက်တမ်း 10–20 နှစ် | ကွေးညွှတ်နိုင်/ပေါ့ပါး | ဈေးသက်သာ', 
        ), 
        _infoCard( 
          'Solar Efficiency ကျစေသည့် အချက် (၆) ချက်',
          '1. Temperature & Heat (စံအပူချိန် 25°C ထက်ပူလျှင် ပါဝါကျ)\n' 
              '2. Sunlight Intensity (နေရောင်ခြည်ပြင်းအား)\n' 
              '3. Shading (အရိပ်ကျခြင်း)\n' 
              '4. Dust & Dirt (ဖုန်နှင့် အညစ်အကြေး)\n' 
              '5. Installation Method (တပ်ဆင်ပုံနည်းလမ်း)\n' 
              '6. Panel Degradation (သက်တမ်းကြာ၍ ယိုယွင်းခြင်း)', 
        ), 
        _infoCard( 
          'DC to AC Ratio အကြံပြုချက်များ', 
          '• Day-use only (no battery): 1.0 – 1.2\n' 
              '• Off-grid (battery): 0.8 – 1.2\n' 
              '• Hybrid (battery): 1.2 – 1.4\n' 
              '• Large battery bank: 1.3 – 1.6', 
        ), 
      ], 
    ); 
  } 
 
  // --- TAB 4: WIRING & PARALLEL GUIDE --- 
  Widget _buildWiringGuideTab() { 
    return ListView( 
      padding: const EdgeInsets.all(16), 
      children: [ 
        _infoCard( 
          'ဆိုလာပြား Series & Parallel ချိတ်ဆက်ခြင်း', 
          '• Series (တန်းဆက်): Voltage ပေါင်း၊ Current တူ (V_total = V1 + V2, I_total = I1 = I2)\n' 
              '• Parallel (ပြိုင်ဆက်): Current ပေါင်း၊ Voltage တူ (I_total = I1 + I2, V_total = V1 = V2)\n' 
              '• မတူညီသည့်ပြားများ: Current တူလျှင် Series ချိတ်ပါ။ Voltage တူလျှင် Parallel ချိတ်ပါ။', 
        ), 
        _infoCard( 
          'ဘက်ထရီ Parallel ချိတ်ဆက်နည်း (၃) မျိုး', 
          '1. Daisy Chain: အစွန်တစ်ဖက်မှ (+) နှင့် (-) ထုတ်ယူ (Current မညီမျှနိုင်)\n' 
              '2. Diagonal / Cross-connect: (+) ကို ပထမဘက်ထရီ၊ (-) ကို နောက်ဆုံးဘက်ထရီမှ ထုတ်ယူ (ပိုမျှတ)\n' 
              '3. Bus Bar / Star Parallel: ဘက်ထရီတစ်လုံးချင်းစီကို ကြိုးအရှည်တူဖြင့် Bus Bar တွင် စုချိတ် (အကောင်းဆုံး)', 
        ), 
        _infoCard( 
          'အင်ဗာတာ Parallel ချိတ်ဆက်ခြင်း (၇ ချက်)', 
          '1. Installation Layout (ဘေး 20–30cm၊ အောက်ခြေ 50–60cm ခွာထားရန်)\n' 
              '2. Same Model & Same Rating (Version တူရမည်)\n' 
              '3. Parallel Communication Cable (Master-Slave sync)\n' 
              '4. Load Sharing Cable (Single Phase တွင်လိုအပ်)\n' 
              '5. Parallel Kits / Port\n' 
              '6. Same Battery Bank\n' 
              '7. AC Output Synchronization', 
        ), 
        _infoCard( 
          'PWM vs MPPT Controller & Conduit', 
          '• PWM: 1000W အောက် စနစ်ငယ်များအတွက် သင့်တော် (ဆိုလာဗို့နှင့် ဘက်ထရီဗို့ တူရမည်)\n' 
              '• MPPT: စနစ်ကြီးများနှင့် ဆုံးရှုံးမှု 30% အထက်ကာကွယ်ရန် အကောင်းဆုံး\n' 
              '• Surface Conduit: အသေးဆုံး OD 20mm၊ ပိုက်ကြားအကွာ 25mm၊ 10m တိုင်း Joint Box တပ်ဆင်ရန်', 
        ), 
      ], 
    ); 
  } 
 
  Widget _infoCard(String title, String body) { 
    return Card( 
      margin: const EdgeInsets.only(bottom: 12), 
      child: Padding( 
        padding: const EdgeInsets.all(16), 
        child: Column( 
          crossAxisAlignment: CrossAxisAlignment.start, 
          children: [ 
            Text(title, 
                style: 
                    const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)), 
            const Divider(), 
            Text(body, style: const TextStyle(fontSize: 14, height: 1.5)), 
          ], 
        ), 
      ), 
    ); 
  } 
 
  Widget _resRow(String label, String value) { 
    return Padding( 
      padding: const EdgeInsets.symmetric(vertical: 4), 
      child: Row( 
        mainAxisAlignment: MainAxisAlignment.spaceBetween, 
        children: [ 
          Flexible(child: Text(label, style: const TextStyle(fontSize: 14))), 
          Text(value, 
              style: 
                  const TextStyle(fontSize: 14, fontWeight: FontWeight.bold)), 
        ], 
      ), 
    ); 
  } 
}
