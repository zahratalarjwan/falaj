import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../services/database_service.dart';
import 'add_turn_screen.dart';

enum TurnFilter { all, active, upcoming, done }

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const _adminPassword = 'Asdf@#\$1234';
  List<Map<String, dynamic>> _turns = [];
  TurnFilter _filter = TurnFilter.all;
  final _db = DatabaseService();
  final _searchCtrl = TextEditingController();
  bool _adminUnlocked = false;

  @override
  void initState() {
    super.initState();
    _searchCtrl.addListener(() => setState(() {}));
    _loadTurns();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadTurns() async {
    final data = await _db.getAllTurns();
    if (!mounted) return;
    setState(() => _turns = data);
  }

  DateTime _startOf(Map<String, dynamic> turn) => DateTime.parse(turn['start_time']);

  DateTime _endOf(Map<String, dynamic> turn) {
    return _startOf(turn).add(Duration(minutes: turn['duration_minutes']));
  }

  String _formatTime(DateTime dt) {
    return DateFormat('hh:mm a', 'ar_OM').format(dt).replaceAll('AM', 'ص').replaceAll('PM', 'م');
  }

  String _statusOf(Map<String, dynamic> turn) {
    final now = DateTime.now();
    final start = _startOf(turn);
    final end = _endOf(turn);
    if (now.isAfter(start) && now.isBefore(end)) return 'active';
    if (now.isBefore(start)) return 'upcoming';
    return 'done';
  }

  List<Map<String, dynamic>> get _visibleTurns {
    final query = _searchCtrl.text.trim();
    return _turns.where((turn) {
      final status = _statusOf(turn);
      final matchesFilter = switch (_filter) {
        TurnFilter.all => true,
        TurnFilter.active => status == 'active',
        TurnFilter.upcoming => status == 'upcoming',
        TurnFilter.done => status == 'done',
      };
      final searchable = '${turn['owner_name']} ${turn['falaj_name']} ${turn['notes']}';
      return matchesFilter && (query.isEmpty || searchable.contains(query));
    }).toList();
  }

  Map<String, dynamic>? get _featuredTurn {
    final active = _turns.where((turn) => _statusOf(turn) == 'active');
    if (active.isNotEmpty) return active.first;
    final upcoming = _turns.where((turn) => _statusOf(turn) == 'upcoming').toList()
      ..sort((a, b) => _startOf(a).compareTo(_startOf(b)));
    return upcoming.isEmpty ? null : upcoming.first;
  }

  Future<void> _openTurnForm([Map<String, dynamic>? turn]) async {
    if (!await _ensureAdmin()) return;
    final result = await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => AddTurnScreen(existingTurn: turn)),
    );
    if (result == true) _loadTurns();
  }

  Future<bool> _ensureAdmin() async {
    if (_adminUnlocked) return true;
    final passwordCtrl = TextEditingController();
    final allowed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('دخول الإدارة'),
        content: TextField(
          controller: passwordCtrl,
          obscureText: true,
          decoration: const InputDecoration(
            labelText: 'الرقم السري',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء')),
          FilledButton(onPressed: () => Navigator.pop(context, passwordCtrl.text == _adminPassword), child: const Text('دخول')),
        ],
      ),
    );
    passwordCtrl.dispose();
    if (allowed == true) {
      setState(() => _adminUnlocked = true);
      return true;
    }
    if (allowed == false && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('الرقم السري غير صحيح')));
    }
    return false;
  }

  Widget _buildMetric(String value, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE0D4C2)),
      ),
      child: Column(
        children: [
          Text(value, style: const TextStyle(color: Color(0xFF3A5F3A), fontWeight: FontWeight.bold, fontSize: 18)),
          const SizedBox(height: 2),
          Text(label, style: const TextStyle(color: Colors.black54, fontSize: 12)),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    final turn = _featuredTurn;
    final totalHours = _turns.fold<int>(0, (sum, turn) => sum + turn['duration_minutes']) / 60;
    final falajCount = _turns.map((turn) => turn['falaj_name']).toSet().length;
    final title = turn == null
        ? 'لا توجد ردة قادمة'
        : '${turn['owner_name']} - ${_formatTime(_startOf(turn))}';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 18),
      decoration: const BoxDecoration(
        color: Color(0xFF3A5F3A),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(20)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('🌴 فلجي', style: TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.bold)),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () {
                if (_adminUnlocked) {
                  setState(() => _adminUnlocked = false);
                  return;
                }
                _ensureAdmin();
              },
              icon: Icon(_adminUnlocked ? Icons.lock_open : Icons.lock, color: Colors.white),
              label: Text(_adminUnlocked ? 'الإدارة مفعلة' : 'دخول الإدارة', style: const TextStyle(color: Colors.white)),
            ),
          ),
          const SizedBox(height: 6),
          const Text('إدارة ردة الفلج وتنظيم حصص المياه', style: TextStyle(color: Colors.white70)),
          const SizedBox(height: 14),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.12),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.white24),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(turn == null ? 'انتهت ردات اليوم' : (_statusOf(turn) == 'active' ? 'الدور الحالي' : 'الدور القادم'),
                    style: const TextStyle(color: Colors.white70, fontSize: 12)),
                const SizedBox(height: 4),
                Text(title, style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.bold)),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: _buildMetric('${_turns.length}', 'ردات')),
              const SizedBox(width: 8),
              Expanded(child: _buildMetric(totalHours.toStringAsFixed(1), 'ساعات')),
              const SizedBox(width: 8),
              Expanded(child: _buildMetric('$falajCount', 'أفلاج')),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFilters() {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        children: [
          TextField(
            controller: _searchCtrl,
            decoration: InputDecoration(
              hintText: 'ابحث باسم المالك أو الفلج',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _searchCtrl.text.isEmpty
                  ? null
                  : IconButton(icon: const Icon(Icons.close), onPressed: _searchCtrl.clear),
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
            ),
          ),
          const SizedBox(height: 10),
          SegmentedButton<TurnFilter>(
            segments: const [
              ButtonSegment(value: TurnFilter.all, label: Text('الكل')),
              ButtonSegment(value: TurnFilter.active, label: Text('الآن')),
              ButtonSegment(value: TurnFilter.upcoming, label: Text('القادمة')),
              ButtonSegment(value: TurnFilter.done, label: Text('منتهية')),
            ],
            selected: {_filter},
            onSelectionChanged: (value) => setState(() => _filter = value.first),
          ),
        ],
      ),
    );
  }

  @override Widget build(BuildContext context) {
    final visibleTurns = _visibleTurns;
    return Scaffold(
      backgroundColor: const Color(0xFFF5F0E6),
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            _buildFilters(),
            Expanded(
              child: visibleTurns.isEmpty
                  ? const Center(
                      child: Text('🌾\nلا توجد نتائج مطابقة', textAlign: TextAlign.center, style: TextStyle(fontSize: 18)),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(12, 0, 12, 90),
                      itemCount: visibleTurns.length,
                      itemBuilder: (context, index) {
                        final turn = visibleTurns[index];
                        final start = _startOf(turn);
                        final end = _endOf(turn);
                        final status = _statusOf(turn);
                        final statusLabel = status == 'active' ? 'الدور الآن' : status == 'upcoming' ? 'قادم' : 'منتهي';
                        final statusColor = status == 'active'
                            ? const Color(0xFF1D8A99)
                            : status == 'upcoming'
                                ? const Color(0xFFC18A5A)
                                : Colors.grey;

                        return Card(
                          margin: const EdgeInsets.only(bottom: 10),
                          elevation: 2,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          child: ListTile(
                            leading: CircleAvatar(
                              backgroundColor: const Color(0xFFC18A5A),
                              child: Text(turn['owner_name'][0], style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                            ),
                            title: Text(turn['owner_name'], style: const TextStyle(fontWeight: FontWeight.bold)),
                            subtitle: Text(
                              '📍 ${turn['falaj_name'] ?? 'غير محدد'}\n'
                              '⏱ ${_formatTime(start)} - ${_formatTime(end)}\n'
                              '🔔 قبل ${turn['reminder_minutes'] ?? 30} دقيقة • بدء • انتهاء\n'
                              '$statusLabel • 📝 ${turn['notes'] ?? '-'}',
                            ),
                            isThreeLine: true,
                            trailing: PopupMenuButton<String>(
                              iconColor: statusColor,
                              onSelected: (value) async {
                                if (!await _ensureAdmin()) return;
                                if (value == 'edit') {
                                  _openTurnForm(turn);
                                  return;
                                }
                                await _db.deleteTurn(turn['id']);
                                _loadTurns();
                                if (!context.mounted) return;
                                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم حذف الردة')));
                              },
                              itemBuilder: (_) => const [
                                PopupMenuItem(value: 'edit', child: Text('تعديل')),
                                PopupMenuItem(value: 'delete', child: Text('حذف')),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: const Color(0xFF3A5F3A),
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('إضافة ردة'),
        onPressed: () => _openTurnForm(),
      ),
    );
  }
}
