import 'package:flutter/material.dart';
import '../services/database_service.dart';
import '../services/notification_service.dart';

class AddTurnScreen extends StatefulWidget {
  final Map<String, dynamic>? existingTurn;

  const AddTurnScreen({super.key, this.existingTurn});
  @override State<AddTurnScreen> createState() => _AddTurnScreenState();
}

class _AddTurnScreenState extends State<AddTurnScreen> {
  final _ownerCtrl = TextEditingController();
  final _falajCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  DateTime? _selectedDate;
  TimeOfDay? _selectedTime;
  int _duration = 60;
  int _reminder = 30;
  final _formKey = GlobalKey<FormState>();

  bool get _isEditing => widget.existingTurn != null;

  @override
  void initState() {
    super.initState();
    final turn = widget.existingTurn;
    if (turn == null) return;

    final start = DateTime.parse(turn['start_time']);
    _ownerCtrl.text = turn['owner_name'] ?? '';
    _falajCtrl.text = turn['falaj_name'] ?? '';
    _notesCtrl.text = turn['notes'] ?? '';
    _duration = turn['duration_minutes'] ?? 60;
    _reminder = turn['reminder_minutes'] ?? 30;
    _selectedDate = start;
    _selectedTime = TimeOfDay(hour: start.hour, minute: start.minute);
  }

  @override
  void dispose() {
    _ownerCtrl.dispose();
    _falajCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDateTime() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? DateTime.now(),
      firstDate: DateTime.now().subtract(const Duration(days: 1)),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(context: context, initialTime: _selectedTime ?? TimeOfDay.now());
    if (time == null) return;

    setState(() {
      _selectedDate = date;
      _selectedTime = time;
    });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate() || _selectedDate == null || _selectedTime == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('اختر التاريخ والوقت')));
      return;
    }

    final start = DateTime(
      _selectedDate!.year,
      _selectedDate!.month,
      _selectedDate!.day,
      _selectedTime!.hour,
      _selectedTime!.minute,
    );

    final turn = {
      'owner_name': _ownerCtrl.text.trim(),
      'falaj_name': _falajCtrl.text.trim().isEmpty ? 'فلج رئيسي' : _falajCtrl.text.trim(),
      'start_time': start.toIso8601String(),
      'duration_minutes': _duration,
      'reminder_minutes': _reminder,
      'notes': _notesCtrl.text.trim(),
    };

    final id = _isEditing
        ? widget.existingTurn!['id'] as int
        : await DatabaseService().insertTurn(turn);
    if (_isEditing) {
      await DatabaseService().updateTurn(id, turn);
    }

    await NotificationService().scheduleTurnNotifications(
      id: id,
      title: turn['falaj_name'] as String,
      owner: turn['owner_name'] as String,
      start: start,
      durationMinutes: _duration,
      reminderMinutes: _reminder,
    );

    if (!mounted) return;
    Navigator.pop(context, true);
  }

  @override Widget build(BuildContext context) {
    final dateText = _selectedDate == null
        ? 'اختر التاريخ والوقت'
        : '${_selectedDate!.toLocal().toString().split(' ')[0]} - ${_selectedTime!.format(context)}';

    return Scaffold(
      backgroundColor: const Color(0xFFF5F0E6),
      appBar: AppBar(
        title: Text(_isEditing ? 'تعديل الردة' : 'إضافة ردة جديدة'),
        centerTitle: true,
        backgroundColor: const Color(0xFF3A5F3A),
        foregroundColor: Colors.white,
      ),
      body: Form(
        key: _formKey,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: ListView(
            children: [
              TextFormField(
                controller: _ownerCtrl,
                decoration: const InputDecoration(labelText: 'اسم المالك', border: OutlineInputBorder()),
                validator: (value) => value == null || value.trim().isEmpty ? 'مطلوب' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _falajCtrl,
                decoration: const InputDecoration(labelText: 'اسم الفلج (اختياري)', border: OutlineInputBorder()),
              ),
              const SizedBox(height: 12),
              ListTile(
                leading: const Icon(Icons.calendar_today),
                title: Text(dateText),
                onTap: _pickDateTime,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                tileColor: Colors.white,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  const Expanded(child: Text('المدة بالدقائق', style: TextStyle(fontWeight: FontWeight.bold))),
                  Text('$_duration دقيقة', style: const TextStyle(color: Color(0xFF3A5F3A), fontWeight: FontWeight.bold)),
                ],
              ),
              Slider(
                value: _duration.toDouble(),
                min: 15,
                max: 480,
                divisions: 31,
                label: '$_duration دقيقة',
                onChanged: (value) => setState(() => _duration = value.round()),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  const Expanded(child: Text('التنبيه قبل الردة', style: TextStyle(fontWeight: FontWeight.bold))),
                  Text('$_reminder دقيقة', style: const TextStyle(color: Color(0xFF1D8A99), fontWeight: FontWeight.bold)),
                ],
              ),
              Slider(
                value: _reminder.toDouble(),
                min: 5,
                max: 120,
                divisions: 23,
                label: '$_reminder دقيقة',
                onChanged: (value) => setState(() => _reminder = value.round()),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _notesCtrl,
                minLines: 2,
                maxLines: 4,
                decoration: const InputDecoration(labelText: 'ملاحظات (اختياري)', border: OutlineInputBorder()),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _save,
                  icon: const Icon(Icons.notifications_active_outlined, color: Colors.white),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFC18A5A),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  label: Text(
                    _isEditing ? 'حفظ التعديل وجدولة التذكير' : 'حفظ وجدولة التذكير',
                    style: const TextStyle(color: Colors.white),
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
