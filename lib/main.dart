import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:math';

void main() {
  runApp(const SkipBeerApp());
}

class SkipBeerApp extends StatelessWidget {
  const SkipBeerApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SkipBeer',
      theme: ThemeData(
        primarySwatch: Colors.amber,
        fontFamily: 'SF Pro Display',
        useMaterial3: true,
      ),
      home: const MainScreen(),
      debugShowCheckedModeBanner: false,
    );
  }
}

class MainScreen extends StatefulWidget {
  const MainScreen({Key? key}) : super(key: key);

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _currentIndex = 0;
  final List<Widget> _pages = [
    const HomePage(),
    const InsightsPage(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _pages[_currentIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.sports_bar),
            label: 'Skip',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.insights),
            label: 'Insights',
          ),
        ],
      ),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({Key? key}) : super(key: key);

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage>
    with SingleTickerProviderStateMixin {
  int _beersSkipped = 0;
  double _beerPrice = 6.0;
  DateTime? _lastSkipDate;
  int _currentStreak = 0;
  List<Map<String, dynamic>> _skipHistory = [];
  late AnimationController _animationController;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _loadData();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 200),
      vsync: this,
    );
    _scaleAnimation = Tween<double>(
      begin: 1.0,
      end: 0.95,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeInOut,
    ));
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _beersSkipped = prefs.getInt('beersSkipped') ?? 0;
      _beerPrice = prefs.getDouble('beerPrice') ?? 6.0;
      _currentStreak = prefs.getInt('currentStreak') ?? 0;
      String? lastSkip = prefs.getString('lastSkipDate');
      if (lastSkip != null) {
        _lastSkipDate = DateTime.parse(lastSkip);
        _updateStreak();
      }

      // Load skip history
      String? historyJson = prefs.getString('skipHistory');
      if (historyJson != null) {
        _skipHistory =
            List<Map<String, dynamic>>.from(json.decode(historyJson));
      }
    });
  }

  Future<void> _saveData() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('beersSkipped', _beersSkipped);
    await prefs.setDouble('beerPrice', _beerPrice);
    await prefs.setInt('currentStreak', _currentStreak);
    if (_lastSkipDate != null) {
      await prefs.setString('lastSkipDate', _lastSkipDate!.toIso8601String());
    }
    await prefs.setString('skipHistory', json.encode(_skipHistory));
  }

  void _updateStreak() {
    if (_lastSkipDate == null) {
      _currentStreak = 1;
    } else {
      final now = DateTime.now();
      final difference = now.difference(_lastSkipDate!).inDays;

      if (difference == 0) {
        // Same day, don't change streak
      } else if (difference == 1) {
        // Consecutive day
        _currentStreak++;
      } else {
        // Streak broken
        _currentStreak = 1;
      }
    }
  }

  void _skipBeer() {
    _animationController.forward().then((_) {
      _animationController.reverse();
    });

    setState(() {
      _beersSkipped++;
      final now = DateTime.now();

      // Add to history
      _skipHistory.add({
        'date': now.toIso8601String(),
        'timestamp': now.millisecondsSinceEpoch,
      });

      // Update streak logic
      if (_lastSkipDate == null || now.difference(_lastSkipDate!).inDays >= 1) {
        _updateStreak();
      }

      _lastSkipDate = now;
    });

    _saveData();

    // Show a fun confirmation
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(_getRandomMessage()),
        duration: const Duration(seconds: 2),
        backgroundColor: Colors.green,
      ),
    );
  }

  String _getRandomMessage() {
    final messages = [
      '🎉 Nice skip!',
      '💪 Staying strong!',
      '⭐ Another one dodged!',
      '🎯 Right choice!',
      '✨ Keep it up!',
      '🚀 You\'re on fire!',
      '💯 Excellent decision!',
      '🏆 Champion move!',
    ];
    return messages[DateTime.now().millisecond % messages.length];
  }

  String _getBottlesText() {
    if (_beersSkipped == 0) {
      return "No bottles of beer skipped on the wall";
    } else if (_beersSkipped == 1) {
      return "1 bottle of beer skipped on the wall!";
    } else if (_beersSkipped <= 99) {
      return "$_beersSkipped bottles of beer skipped on the wall!";
    } else {
      return "$_beersSkipped bottles of beer skipped on the wall! (That's more than the song!)";
    }
  }

  void _showSettings() {
    showModalBottomSheet(
      context: context,
      builder: (BuildContext context) {
        double tempPrice = _beerPrice;
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setModalState) {
            return Container(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Settings',
                    style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Average beer price:'),
                      Row(
                        children: [
                          Text('\$${tempPrice.toStringAsFixed(2)}',
                              style:
                                  const TextStyle(fontWeight: FontWeight.bold)),
                          Slider(
                            value: tempPrice,
                            min: 1,
                            max: 20,
                            divisions: 38,
                            onChanged: (value) {
                              setModalState(() {
                                tempPrice = value;
                              });
                            },
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('Cancel'),
                      ),
                      ElevatedButton(
                        onPressed: () {
                          setState(() {
                            _beerPrice = tempPrice;
                          });
                          _saveData();
                          Navigator.pop(context);
                        },
                        child: const Text('Save'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    double moneySaved = _beersSkipped * _beerPrice;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      appBar: AppBar(
        title: const Text(
          '🍺 SkipBeer',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        backgroundColor: Colors.amber,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: _showSettings,
          ),
        ],
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Streak indicator
              if (_currentStreak > 0)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                  decoration: BoxDecoration(
                    color: Colors.orange.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.local_fire_department,
                          color: Colors.orange),
                      const SizedBox(width: 8),
                      Text(
                        '$_currentStreak day streak!',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.orange,
                        ),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 30),

              // "Bottles on the wall" display
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.brown.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(
                      color: Colors.brown.withValues(alpha: 0.3), width: 2),
                ),
                child: Column(
                  children: [
                    Text(
                      '🎵',
                      style: TextStyle(fontSize: 40),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      _getBottlesText(),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w600,
                        color: Colors.brown,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 30),

              // Main counter
              Text(
                '$_beersSkipped',
                style: const TextStyle(
                  fontSize: 84,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
              const Text(
                'beers skipped',
                style: TextStyle(
                  fontSize: 24,
                  color: Colors.black54,
                ),
              ),
              const SizedBox(height: 30),

              // Money saved
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.green.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Column(
                  children: [
                    const Text(
                      'Money Saved',
                      style: TextStyle(
                        fontSize: 16,
                        color: Colors.black54,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '\$${moneySaved.toStringAsFixed(2)}',
                      style: const TextStyle(
                        fontSize: 36,
                        fontWeight: FontWeight.bold,
                        color: Colors.green,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 40),

              // Skip button
              ScaleTransition(
                scale: _scaleAnimation,
                child: Material(
                  elevation: 8,
                  borderRadius: BorderRadius.circular(30),
                  child: InkWell(
                    onTap: _skipBeer,
                    borderRadius: BorderRadius.circular(30),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 50, vertical: 20),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Colors.amber, Colors.orange],
                        ),
                        borderRadius: BorderRadius.circular(30),
                      ),
                      child: const Text(
                        'I Skipped a Beer!',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class InsightsPage extends StatefulWidget {
  const InsightsPage({Key? key}) : super(key: key);

  @override
  State<InsightsPage> createState() => _InsightsPageState();
}

class _InsightsPageState extends State<InsightsPage> {
  List<Map<String, dynamic>> _skipHistory = [];
  int _totalSkipped = 0;
  double _beerPrice = 6.0;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _totalSkipped = prefs.getInt('beersSkipped') ?? 0;
      _beerPrice = prefs.getDouble('beerPrice') ?? 6.0;

      String? historyJson = prefs.getString('skipHistory');
      if (historyJson != null) {
        _skipHistory =
            List<Map<String, dynamic>>.from(json.decode(historyJson));
      }
    });
  }

  Map<String, int> _getWeekdayStats() {
    Map<String, int> weekdayCount = {
      'Mon': 0,
      'Tue': 0,
      'Wed': 0,
      'Thu': 0,
      'Fri': 0,
      'Sat': 0,
      'Sun': 0
    };

    for (var skip in _skipHistory) {
      DateTime date = DateTime.parse(skip['date']);
      String weekday =
          ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'][date.weekday - 1];
      weekdayCount[weekday] = (weekdayCount[weekday] ?? 0) + 1;
    }

    return weekdayCount;
  }

  int _getThisWeekCount() {
    DateTime now = DateTime.now();
    DateTime weekStart = now.subtract(Duration(days: now.weekday - 1));
    weekStart = DateTime(weekStart.year, weekStart.month, weekStart.day);

    return _skipHistory.where((skip) {
      DateTime skipDate = DateTime.parse(skip['date']);
      return skipDate.isAfter(weekStart);
    }).length;
  }

  int _getThisMonthCount() {
    DateTime now = DateTime.now();
    DateTime monthStart = DateTime(now.year, now.month, 1);

    return _skipHistory.where((skip) {
      DateTime skipDate = DateTime.parse(skip['date']);
      return skipDate.isAfter(monthStart);
    }).length;
  }

  String _getMostSuccessfulDay() {
    var weekdayStats = _getWeekdayStats();
    int maxCount = 0;
    String bestDay = 'None yet';

    weekdayStats.forEach((day, count) {
      if (count > maxCount) {
        maxCount = count;
        bestDay = day;
      }
    });

    return maxCount > 0 ? bestDay : 'None yet';
  }

  @override
  Widget build(BuildContext context) {
    var weekdayStats = _getWeekdayStats();
    int maxDayCount =
        weekdayStats.values.isEmpty ? 1 : weekdayStats.values.reduce(max);
    if (maxDayCount == 0) maxDayCount = 1;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      appBar: AppBar(
        title: const Text(
          '📊 Insights',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        backgroundColor: Colors.amber,
        elevation: 0,
      ),
      body: _totalSkipped == 0
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(40.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.insights, size: 80, color: Colors.grey),
                    const SizedBox(height: 20),
                    const Text(
                      'No data yet!',
                      style:
                          TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Start skipping beers to see your patterns',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.grey),
                    ),
                  ],
                ),
              ),
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Quick Stats Grid
                  Row(
                    children: [
                      Expanded(
                        child: _StatCard(
                          title: 'This Week',
                          value: '${_getThisWeekCount()}',
                          subtitle: 'beers skipped',
                          color: Colors.blue,
                        ),
                      ),
                      const SizedBox(width: 15),
                      Expanded(
                        child: _StatCard(
                          title: 'This Month',
                          value: '${_getThisMonthCount()}',
                          subtitle: 'beers skipped',
                          color: Colors.purple,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 15),
                  Row(
                    children: [
                      Expanded(
                        child: _StatCard(
                          title: 'Best Day',
                          value: _getMostSuccessfulDay(),
                          subtitle: 'most skips',
                          color: Colors.orange,
                        ),
                      ),
                      const SizedBox(width: 15),
                      Expanded(
                        child: _StatCard(
                          title: 'Total Saved',
                          value:
                              '\$${(_totalSkipped * _beerPrice).toStringAsFixed(0)}',
                          subtitle: 'dollars',
                          color: Colors.green,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 30),

                  // Weekday Chart
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(15),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.grey.withValues(alpha: 0.1),
                          spreadRadius: 1,
                          blurRadius: 5,
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          '📅 Weekly Pattern',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 20),
                        ...weekdayStats.entries.map((entry) {
                          double percentage = entry.value / maxDayCount;
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            child: Row(
                              children: [
                                SizedBox(
                                  width: 40,
                                  child: Text(
                                    entry.key,
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w600),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Stack(
                                    children: [
                                      Container(
                                        height: 30,
                                        decoration: BoxDecoration(
                                          color: Colors.grey
                                              .withValues(alpha: 0.2),
                                          borderRadius:
                                              BorderRadius.circular(15),
                                        ),
                                      ),
                                      FractionallySizedBox(
                                        widthFactor: percentage,
                                        child: Container(
                                          height: 30,
                                          decoration: BoxDecoration(
                                            gradient: LinearGradient(
                                              colors: [
                                                Colors.amber,
                                                Colors.orange
                                              ],
                                            ),
                                            borderRadius:
                                                BorderRadius.circular(15),
                                          ),
                                          alignment: Alignment.centerRight,
                                          padding:
                                              const EdgeInsets.only(right: 8),
                                          child: Text(
                                            entry.value.toString(),
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          );
                        }).toList(),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  // Fun Facts
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.amber.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          '🎉 Fun Facts',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 15),
                        Text(
                            '• You\'ve saved enough for ${(_totalSkipped * _beerPrice / 15).floor()} movie tickets!'),
                        const SizedBox(height: 8),
                        Text(
                            '• That\'s ${(_totalSkipped * 150).toString()} calories avoided!'),
                        const SizedBox(height: 8),
                        Text(
                            '• You could buy ${(_totalSkipped * _beerPrice / 5).floor()} coffees instead!'),
                      ],
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String title;
  final String value;
  final String subtitle;
  final Color color;

  const _StatCard({
    required this.title,
    required this.value,
    required this.subtitle,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 12,
              color: color.withValues(alpha: 0.7),
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            value,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          Text(
            subtitle,
            style: TextStyle(
              fontSize: 11,
              color: Colors.grey.shade600,
            ),
          ),
        ],
      ),
    );
  }
}
