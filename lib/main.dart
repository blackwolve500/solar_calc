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

enum UsageType { home, office, factory }

class Appliance {
  String name;
  double watts;
  int quantity;
  double hoursPerDay;
  double startingFactor;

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

  // အသုံးပြုမည့်နေရာ (အိမ်သုံး / ရုံးသုံး / စက်ရုံသုံး)
  UsageType _usageType = UsageType.home;

  // နမူနာမပါဘဲ အလွတ်ဖြင့် စတင်မည့် စာရင်း
  final List<Appliance> _appliances = [];

  // System Parameters
  int _systemVoltage = 24;
  String _batteryType = 'Lithium (80% DoD)';
  double _backupDays = 1.0;
  double _peakSunHours = 4.5;
  double _panelWattSize = 550;
  String _inverterCalcMode = 'Basic (+20% Rule)';

  // Meter Bill Controller
  final TextEditingController _monthlyUnitCtrl = TextEditingController();

  // Placement Tab (Myanmar Cities & Latitude)
  final Map<String, double> _cityLatitudes = const {
    'ရန်ကုန် (Yangon)': 16.87,
    'မန္တလေး (Mandalay)': 21.96,
    'နေပြည်တော် (Naypyidaw)': 19.76,
    'တောင်ကြီး (Taunggyi)': 20.79,
    'ပုသိမ် (Pathein)': 16.78,
    'မော်လမြိုင် (Mawlamyine)': 16.49,
    'မြစ်ကြီးနား (Myitkyina)': 25.38,
    'မကွေး (Magway)': 20.15,
    'စစ်တွေ (Sittwe)': 20.15,
    'ထားဝယ် (Dawei)': 14.08,
  };
  String _selectedCity = 'ရန်ကုန် (Yangon)';
  double _latitude = 16.87;

  @override
  void dispose() {
    _monthlyUnitCtrl.dispose();
    super.dispose();
  }

  void _onUsageTypeChanged(UsageType type) {
    setState(() {
      _usageType = type;
      if (type == UsageType.home) {
        _systemVoltage = 24;
        _panelWattSize = 550;
        _inverterCalcMode = 'Basic (+20% Rule)';
      } else if (type == UsageType.office) {
        _systemVoltage = 48;
        _panelWattSize = 580;
        _inverterCalcMode = 'Advanced (65% Rule)';
      } else {
        _systemVoltage = 48;
        _panelWattSize = 650;
        _inverterCalcMode = 'Advanced (65% Rule)';
      }
    });
  }

  String _usageLabel(UsageType type) {
    switch (type) {
      case UsageType.home:
        return 'အိမ်သုံး (Home)';
      case UsageType.office:
        return 'ရုံးသုံး (Office)';
      case UsageType.factory:
        return 'စက်ရုံသုံး (Factory)';
    }
  }

  // --- Calculations ---
  double get _totalDailyWh =>
      _appliances.fold(0.0, (sum, item) => sum + item.dailyWh);

  double get _peakLoadWatts =>
      _appliances.fold(0.0, (sum, item) => sum + item.totalWatts);

  double get _totalStartingLoadWatts =>
      _appliances.fold(0.0, (sum, item) => sum + item.startingWatts);

  double get _recommendedInverterWatts {
    if (_usageType == UsageType.factory) {
      final byRule = _peakLoadWatts / 0.65;
      final bySurge = _totalStartingLoadWatts / 2.0;
      return byRule > bySurge ? byRule : bySurge;
    }
    if (_inverterCalcMode.contains('Basic')) {
      return _peakLoadWatts * 1.2;
    }
    return _peakLoadWatts / 0.65;
  }

  double get _suggestedInverterKw {
    if (_recommendedInverterWatts <= 0) return 0;
    final kw = _recommendedInverterWatts / 1000.0;
    const standardSizes = [
      1.0,
      2.0,
      3.0,
      5.0,
      8.0,
      10.0,
      12.0,
      15.0,
      20.0,
      30.0,
      50.0,
      100.0,
    ];
    for (final size in standardSizes) {
      if (kw <= size) return size;
    }
    return kw.ceilToDouble();
  }

  bool get _hasStartingLoadWarning =>
      _suggestedInverterKw > 0 &&
      _totalStartingLoadWatts > (_suggestedInverterKw * 1000 * 2.0);

  double get _batteryDod => _batteryType.contains('Lithium') ? 0.8 : 0.5;
  double get _requiredBatteryWh =>
      (_totalDailyWh * _backupDays) / (_batteryDod * 0.93);
  double get _requiredBatteryAh =>
      _systemVoltage > 0 ? _requiredBatteryWh / _systemVoltage : 0;

  double get _baseSolarWattsNeeded =>
      _peakSunHours > 0 ? (_requiredBatteryWh / _peakSunHours) : 0;
  double get _installedSolarWattsNeeded => _baseSolarWattsNeeded / 0.7;
  int get _panelCount => _installedSolarWattsNeeded > 0
      ? (_installedSolarWattsNeeded / _panelWattSize).ceil()
      : 0;

  double get _dcToAcRatio => _suggestedInverterKw > 0
      ? ((_panelCount * _panelWattSize) / 1000.0) / _suggestedInverterKw
      : 0;

  String get _phaseNote {
    switch (_usageType) {
      case UsageType.home:
        return 'Single Phase (220V) • Battery Backup အဓိက';
      case UsageType.office:
        return 'Single / 3-Phase • နေ့လယ်သုံး DC/AC Ratio (1.2–1.4)';
      case UsageType.factory:
        return '3-Phase (380V/400V) • မော်တာ Surge ကို ထည့်တွက်ထားသည်';
    }
  }

  Future<void> _showAddApplianceDialog() async {
    final nameCtrl = TextEditingController();
    final wattCtrl = TextEditingController();
    final qtyCtrl = TextEditingController(text: '1');
    final hourCtrl = TextEditingController(text: '4');
    final startCtrl = TextEditingController(
      text: _usageType == UsageType.factory ? '3.0' : '1.0',
    );

    await showDialog(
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
                  labelText: 'ပစ္စည်းအမည် (ဥပမာ - Air-Con)',
                ),
              ),
              TextField(
                controller: wattCtrl,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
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
                decoration: const InputDecoration(
                  labelText: 'တစ်နေ့သုံးချိန် (နာရီ)',
                ),
              ),
              TextField(
                controller: startCtrl,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: 'Starting Factor (မော်တာပါလျှင် 3–5)',
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('ပယ်ဖျက်'),
          ),
          FilledButton(
            onPressed: () {
              final name = nameCtrl.text.trim();
              final watts = double.tryParse(wattCtrl.text) ?? 0;
              final qty = int.tryParse(qtyCtrl.text) ?? 1;
              final hours = double.tryParse(hourCtrl.text) ?? 0;
              final factor = double.tryParse(startCtrl.text) ?? 1.0;

              if (name.isNotEmpty && watts > 0 && qty > 0 && hours > 0) {
                setState(() {
                  _appliances.add(
                    Appliance(
                      name: name,
                      watts: watts,
                      quantity: qty,
                      hoursPerDay: hours,
                      startingFactor: factor < 1.0 ? 1.0 : factor,
                    ),
                  );
                });
                Navigator.pop(context);
              }
            },
            child: const Text('ထည့်မည်'),
          ),
        ],
      ),
    );

    nameCtrl.dispose();
    wattCtrl.dispose();
    qtyCtrl.dispose();
    hourCtrl.dispose();
    startCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      _buildCalculatorTab(),
      _buildBillCalculatorTab(),
      _buildPlacementTab(),
      _buildDiagramTab(),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('ဆိုလာစနစ် တွက်ချက်စက်'),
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
            icon: Icon(Icons.calculate),
            label: 'တွက်ချက်စက်',
          ),
          NavigationDestination(
            icon: Icon(Icons.receipt_long),
            label: 'မီတာဘေလ်',
          ),
          NavigationDestination(
            icon: Icon(Icons.wb_sunny),
            label: 'တပ်ဆင်မှု',
          ),
          NavigationDestination(
            icon: Icon(Icons.account_tree),
            label: 'Diagram',
          ),
        ],
      ),
    );
  }

  // --- TAB 1: CALCULATOR ---
  Widget _buildCalculatorTab() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SegmentedButton<UsageType>(
          segments: const [
            ButtonSegment(
              value: UsageType.home,
              icon: Icon(Icons.home),
              label: Text('အိမ်'),
            ),
            ButtonSegment(
              value: UsageType.office,
              icon: Icon(Icons.business),
              label: Text('ရုံး'),
            ),
            ButtonSegment(
              value: UsageType.factory,
              icon: Icon(Icons.factory),
              label: Text('စက်ရုံ'),
            ),
          ],
          selected: {_usageType},
          onSelectionChanged: (set) => _onUsageTypeChanged(set.first),
        ),
        const SizedBox(height: 6),
        Text(
          _phaseNote,
          style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
          textAlign: TextAlign.center,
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
                Text(
                  'တွက်ချက်မှု ရလဒ်များ (${_usageLabel(_usageType)})',
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Divider(),
                _resRow(
                  'တစ်နေ့တာ သုံးစွဲအား',
                  '${(_totalDailyWh / 1000).toStringAsFixed(2)} kWh (${_totalDailyWh.toStringAsFixed(0)} Wh)',
                ),
                _resRow(
                  'တစ်ပြိုင်နက် အများဆုံးဝန်',
                  '${_peakLoadWatts.toStringAsFixed(0)} W (${(_peakLoadWatts / 1000).toStringAsFixed(2)} kW)',
                ),
                _resRow(
                  'Starting Load (မော်တာပါ)',
                  '${_totalStartingLoadWatts.toStringAsFixed(0)} W',
                ),
                const Divider(height: 16),
                _resRow(
                  'အကြံပြု Inverter Size',
                  '${_suggestedInverterKw.toStringAsFixed(0)} kW (${(_recommendedInverterWatts / 1000).toStringAsFixed(2)} kW)',
                ),
                _resRow(
                  'Battery Capacity ($_systemVoltage V)',
                  '${(_requiredBatteryWh / 1000).toStringAsFixed(2)} kWh (${_requiredBatteryAh.toStringAsFixed(0)} Ah)',
                ),
                _resRow(
                  'လိုအပ်သော Solar Panel',
                  '${_installedSolarWattsNeeded.toStringAsFixed(0)} W (≈ $_panelCount ချပ် x ${_panelWattSize.toInt()}W)',
                ),
                _resRow('DC to AC Ratio', _dcToAcRatio.toStringAsFixed(2)),
                if (_hasStartingLoadWarning) ...[
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.red.shade50,
                      border: Border.all(color: Colors.red.shade300),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.warning_amber_rounded,
                          color: Colors.red.shade700,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'သတိပြုရန်: Starting Load (${_totalStartingLoadWatts.toStringAsFixed(0)}W) သည် Inverter Surge (${(_suggestedInverterKw * 2000).toStringAsFixed(0)}W) ထက် ကျော်လွန်နေပါသည်။',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.red.shade900,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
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
                const Text(
                  'စနစ် သတ်မှတ်ချက်များ',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<int>(
                        key: ValueKey('voltage_$_systemVoltage'),
                        initialValue: _systemVoltage,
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
                        key: ValueKey('bat_$_batteryType'),
                        initialValue: _batteryType,
                        decoration:
                            const InputDecoration(labelText: 'ဘက်ထရီအမျိုးအစား'),
                        items: const [
                          DropdownMenuItem(
                            value: 'Lithium (80% DoD)',
                            child: Text('Lithium (80%)'),
                          ),
                          DropdownMenuItem(
                            value: 'Lead-Acid (50% DoD)',
                            child: Text('Lead-Acid (50%)'),
                          ),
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
                        key: ValueKey('inv_$_inverterCalcMode'),
                        initialValue: _inverterCalcMode,
                        decoration:
                            const InputDecoration(labelText: 'Inverter တွက်နည်း'),
                        items: const [
                          DropdownMenuItem(
                            value: 'Basic (+20% Rule)',
                            child: Text('+20% Rule'),
                          ),
                          DropdownMenuItem(
                            value: 'Advanced (65% Rule)',
                            child: Text('65% Rule'),
                          ),
                        ],
                        onChanged: (v) {
                          if (v != null) setState(() => _inverterCalcMode = v);
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: DropdownButtonFormField<double>(
                        key: ValueKey('backup_$_backupDays'),
                        initialValue: _backupDays,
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
                        key: ValueKey('panel_$_panelWattSize'),
                        initialValue: _panelWattSize,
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
                            'နေရောင်ခြည်: ${_peakSunHours.toStringAsFixed(1)} hr',
                          ),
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

        const Text(
          'အသုံးပြုပစ္စည်း စာရင်း',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),

        if (_appliances.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  Icon(
                    Icons.playlist_add,
                    size: 40,
                    color: Colors.grey.shade400,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'ပစ္စည်းစာရင်း မရှိသေးပါ။ အောက်ခြေရှိ "ပစ္စည်းထည့်ရန်" ခလုတ်ကို နှိပ်၍ စတင်ထည့်သွင်းပါ။',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.grey.shade600),
                  ),
                ],
              ),
            ),
          )
        else
          ..._appliances.asMap().entries.map((entry) {
            final i = entry.key;
            final item = entry.value;
            return Card(
              child: ListTile(
                leading: const CircleAvatar(child: Icon(Icons.bolt)),
                title: Text('${item.name} (x${item.quantity})'),
                subtitle: Text(
                  '${item.watts.toInt()}W × ${item.hoursPerDay} hr = ${item.dailyWh.toStringAsFixed(0)} Wh/နေ့'
                  '${item.startingFactor > 1 ? " | Start: ${item.startingFactor}x" : ""}',
                ),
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

    final reqBatWh = (dailyWh * _backupDays) / (_batteryDod * 0.93);
    final reqBatAh = _systemVoltage > 0 ? reqBatWh / _systemVoltage : 0.0;
    final baseSolarW = _peakSunHours > 0 ? reqBatWh / _peakSunHours : 0.0;
    final instSolarW = baseSolarW / 0.7;
    final panelCount =
        instSolarW > 0 ? (instSolarW / _panelWattSize).ceil() : 0;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'အိမ်သုံးယူနစ် (မီတာဘေလ်) မှ တွက်ချက်ခြင်း',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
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
                      _resRow(
                        'တစ်လတာ စုစုပေါင်းစွမ်းအင်',
                        '${(monthlyUnits * 1000).toStringAsFixed(0)} Wh (${monthlyUnits.toStringAsFixed(1)} kWh)',
                      ),
                      _resRow(
                        'တစ်နေ့ အသုံးပြု ယူနစ်',
                        '${dailyUnits.toStringAsFixed(2)} ယူနစ်',
                      ),
                      _resRow(
                        'တစ်နေ့ အသုံးပြု စွမ်းအင်',
                        '${dailyWh.toStringAsFixed(0)} Wh',
                      ),
                      const Divider(height: 16),
                      _resRow(
                        'ခန့်မှန်း Battery ($_systemVoltage V)',
                        '${(reqBatWh / 1000).toStringAsFixed(2)} kWh (${reqBatAh.toStringAsFixed(0)} Ah)',
                      ),
                      _resRow(
                        'ခန့်မှန်း Solar Panel',
                        '${instSolarW.toStringAsFixed(0)} W (≈ $panelCount ချပ် x ${_panelWattSize.toInt()}W)',
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'မှတ်ချက်: တွက်ချက်စက် Tab မှ Voltage ($_systemVoltage V)၊ Panel (${_panelWattSize.toInt()}W) နှင့် နေရောင်ခြည်ရချိန် (${_peakSunHours.toStringAsFixed(1)} hr) ကို အလိုအလျောက် ချိတ်ဆက်တွက်ချက်ထားပါသည်။',
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // --- TAB 3: PANEL PLACEMENT & SUN ANGLE ---
  Widget _buildPlacementTab() {
    final optimalTilt = _latitude.round();
    final summerTilt = (_latitude - 10).clamp(5, 45).round();
    final winterTilt = (_latitude + 10).clamp(10, 60).round();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'ဆိုလာချပ် တပ်ဆင်မည့်နေရာ ရွေးချယ်ရန်',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  key: ValueKey('city_$_selectedCity'),
                  initialValue: _selectedCity,
                  decoration: const InputDecoration(
                    labelText: 'မြို့ / ဒေသ ရွေးချယ်ပါ',
                    border: OutlineInputBorder(),
                  ),
                  items: _cityLatitudes.keys
                      .map(
                        (city) => DropdownMenuItem(
                          value: city,
                          child: Text(city),
                        ),
                      )
                      .toList(),
                  onChanged: (city) {
                    if (city != null) {
                      setState(() {
                        _selectedCity = city;
                        _latitude = _cityLatitudes[city]!;
                      });
                    }
                  },
                ),
                const SizedBox(height: 12),
                Text(
                  'လတ္တီကျု (Latitude): ${_latitude.toStringAsFixed(2)}° N',
                ),
                Slider(
                  value: _latitude,
                  min: 9.0,
                  max: 29.0,
                  divisions: 40,
                  label: '${_latitude.toStringAsFixed(1)}° N',
                  onChanged: (val) => setState(() => _latitude = val),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          color: Colors.amber.shade50,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'နေရောင်ခြည်အကောင်းဆုံး ရရှိမည့် တပ်ဆင်မှု',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const Divider(),
                _resRow('မျက်နှာမူရမည့် အရပ်', 'တောင်ဘက် (True South - 180°)'),
                _resRow('တစ်နှစ်တာ စံစောင်းထောင့်', '$optimalTilt°'),
                _resRow('နွေရာသီ အကြံပြုထောင့်', '$summerTilt°'),
                _resRow('ဆောင်းရာသီ အကြံပြုထောင့်', '$winterTilt°'),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.amber.shade200),
                  ),
                  child: const Text(
                    '• အရိပ်လွတ်အကွာအဝေး: သစ်ပင် သို့မဟုတ် အဆောက်အဦးအရိပ် မကျစေရန် အတားအဆီးအမြင့်၏ ၂ ဆခန့် ခွာ၍ တပ်ဆင်ပါ။\n'
                    '• လေဝင်လေထွက်: အပူကြောင့် ပါဝါမကျစေရန် ခေါင်မိုးနှင့် ဆိုလာပြားကြား အနည်းဆုံး 4–6 လက်မ ခွာထားပါ။\n'
                    '• အချိန်ပိုင်း နေရောင်ခြည်: မနက် 9:00 မှ ညနေ 3:00 အတွင်း အရိပ်လုံးဝမကျသည့် နေရာကို ရွေးချယ်ပါ။',
                    style: TextStyle(fontSize: 13, height: 1.5),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // --- TAB 4: SYSTEM DIAGRAM (HOME / OFFICE / FACTORY) ---
  Widget _buildDiagramTab() {
    late final List steps;
    final String title;

    if (_usageType == UsageType.home) {
      title = 'အိမ်သုံး ဆိုလာစနစ် ချိတ်ဆက်မှုပုံစံ (Home)';
      steps = const [
        {'title': 'Solar Panels', 'sub': 'ခေါင်မိုးပေါ် တပ်ဆင်ခြင်း (South)'},
        {'title': 'DC Breaker & SPD', 'sub': 'DC ဘေးအန္တရာယ် ကာကွယ်ခလုတ်'},
        {'title': 'Hybrid Inverter', 'sub': 'Single Phase 220V + MPPT'},
        {'title': 'Battery Bank', 'sub': '24V / 48V Lithium သို့ Lead-Acid'},
        {'title': 'AC Breaker / DB Box', 'sub': 'EPC မီးလိုင်းနှင့် တွဲဆက်ရန်'},
        {'title': 'အိမ်သုံးပစ္စည်းများ', 'sub': 'မီးသီး၊ ပန်ကာ၊ ရေခဲသေတ္တာ၊ TV'},
      ];
    } else if (_usageType == UsageType.office) {
      title = 'ရုံးသုံး ဆိုလာစနစ် ချိတ်ဆက်မှုပုံစံ (Office)';
      steps = const [
        {'title': 'Solar Arrays', 'sub': 'DC/AC Ratio 1.2–1.4'},
        {'title': 'String Combiner Box', 'sub': 'Fuse + DC Breaker + SPD'},
        {'title': 'Hybrid / On-Grid Inverter', 'sub': 'Single / 3-Phase စနစ်'},
        {'title': 'Backup Battery Bank', 'sub': '48V LiFePO4 (UPS Backup)'},
        {'title': 'Main Distribution Board', 'sub': 'ATS / Changeover Switch'},
        {'title': 'ရုံးသုံးပစ္စည်းများ', 'sub': 'ကွန်ပျူတာ၊ Air-Con၊ Printer'},
      ];
    } else {
      title = 'စက်ရုံသုံး ဆိုလာစနစ် ချိတ်ဆက်မှုပုံစံ (Factory)';
      steps = const [
        {'title': '3-Phase Solar Arrays', 'sub': 'Multiple Roof / Ground Strings'},
        {'title': 'DC Combiner & Surge Box', 'sub': 'Heavy-duty Fuse / Isolator'},
        {'title': '3-Phase String / Hybrid Inverter', 'sub': '380V/400V Industrial Grade'},
        {'title': 'HV Battery / Grid Sync', 'sub': 'Surge & Peak Shaving'},
        {'title': 'MDB & Transformer', 'sub': 'ACB / MCCB Protection Panel'},
        {'title': 'စက်ပစ္စည်းနှင့် မော်တာများ', 'sub': '3-Phase Motors, Heavy Machinery'},
      ];
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SegmentedButton<UsageType>(
          segments: const [
            ButtonSegment(
              value: UsageType.home,
              icon: Icon(Icons.home),
              label: Text('အိမ်'),
            ),
            ButtonSegment(
              value: UsageType.office,
              icon: Icon(Icons.business),
              label: Text('ရုံး'),
            ),
            ButtonSegment(
              value: UsageType.factory,
              icon: Icon(Icons.factory),
              label: Text('စက်ရုံ'),
            ),
          ],
          selected: {_usageType},
          onSelectionChanged: (set) => _onUsageTypeChanged(set.first),
        ),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                for (int i = 0; i < steps.length; i++) ...[
                  _diagramNode(
                    steps[i]['title'].toString(),
                    steps[i]['sub'].toString(),
                  ),
                  if (i < steps.length - 1)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 4),
                      child: Icon(Icons.arrow_downward, color: Colors.amber),
                    ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _diagramNode(String title, String subtitle) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.amber.shade50,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.amber.shade700, width: 1.5),
      ),
      child: Column(
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            style: TextStyle(fontSize: 12, color: Colors.grey.shade800),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _resRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 2,
            child: Text(label, style: const TextStyle(fontSize: 14)),
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: 3,
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }
}
