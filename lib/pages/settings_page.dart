import 'package:flutter/material.dart';
import 'package:thirty_more_meters/l10n/app_strings.dart';
import 'package:thirty_more_meters/pages/log_viewer_page.dart';
import 'package:thirty_more_meters/services/auth/auth_service.dart';
import 'package:thirty_more_meters/services/storage/profile_service.dart';
import 'package:thirty_more_meters/services/storage/settings_service.dart';

class SettingsPage extends StatelessWidget {
  final VoidCallback? onBack;

  const SettingsPage({super.key, this.onBack});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(S.tr('settingsTitle')),
        leading: onBack == null
            ? null
            : IconButton(
                icon: const Icon(Icons.arrow_back),
                tooltip: S.tr('back'),
                onPressed: onBack,
              ),
      ),
      body: ListView(
        children: [
          ValueListenableBuilder<bool>(
            valueListenable: SettingsService(),
            builder: (context, snapToRoads, _) {
              return SwitchListTile(
                secondary: const Icon(Icons.directions_walk),
                title: Text(S.tr('snapToRoads')),
                subtitle: Text(S.tr('snapToRoadsSub')),
                value: snapToRoads,
                onChanged: (value) => SettingsService().setSnapToRoads(value),
              );
            },
          ),
          ValueListenableBuilder<int>(
            valueListenable: SettingsService().dailyGoalMinutes,
            builder: (context, goalMinutes, _) {
              return ListTile(
                leading: const Icon(Icons.flag),
                title: Text(S.tr('dailyGoal')),
                subtitle: Text(S.formatGoal(goalMinutes)),
                onTap: () => _editDailyGoal(context),
              );
            },
          ),
          ListTile(
            leading: const Icon(Icons.pets),
            title: Text(S.tr('personalInfo')),
            subtitle: _profileSubtitle(),
            onTap: () => _editProfile(context),
          ),
          ValueListenableBuilder<String>(
            valueListenable: SettingsService().languageCode,
            builder: (context, lang, _) {
              return ListTile(
                leading: const Icon(Icons.language),
                title: Text(S.tr('language')),
                subtitle: Text(lang == 'ru' ? 'Русский' : 'English'),
                onTap: () => _pickLanguage(context),
              );
            },
          ),
          ListTile(
            leading: const Icon(Icons.article),
            title: Text(S.tr('logs')),
            onTap: () {
              Navigator.of(
                context,
              ).push(MaterialPageRoute(builder: (_) => const LogViewerPage()));
            },
          ),
          ListTile(
            leading: const Icon(Icons.logout),
            title: Text(S.tr('signOut')),
            onTap: () async {
              await AuthService().signOut();
            },
          ),
        ],
      ),
    );
  }

  Widget _profileSubtitle() {
    return ValueListenableBuilder<String>(
      valueListenable: ProfileService().petName,
      builder: (context, name, _) {
        return Text(name.isEmpty ? S.tr('notSet') : name);
      },
    );
  }

  String _formatDate(DateTime dt) {
    return '${dt.day.toString().padLeft(2, '0')}.'
        '${dt.month.toString().padLeft(2, '0')}.${dt.year}';
  }

  Future<void> _editProfile(BuildContext context) async {
    final profile = ProfileService();
    final result = await showDialog<({String name, DateTime? birthDate})>(
      context: context,
      builder: (_) => _ProfileDialog(
        initialName: profile.petName.value,
        initialBirthDate: profile.birthDate.value,
        formatDate: _formatDate,
      ),
    );

    if (result != null) {
      await profile.setPetName(result.name);
      await profile.setBirthDate(result.birthDate);
    }
  }

  Future<void> _pickLanguage(BuildContext context) async {
    final service = SettingsService();
    final current = service.languageCode.value;
    final result = await showDialog<String>(
      context: context,
      builder: (context) {
        return SimpleDialog(
          title: Text(S.tr('language')),
          children: [
            for (final code in ['en', 'ru'])
              ListTile(
                title: Text(code == 'ru' ? 'Русский' : 'English'),
                trailing: code == current ? const Icon(Icons.check) : null,
                onTap: () => Navigator.pop(context, code),
              ),
          ],
        );
      },
    );
    if (result != null) {
      await service.setLanguage(result);
    }
  }

  Future<void> _editDailyGoal(BuildContext context) async {
    final service = SettingsService();
    final result = await showDialog<int>(
      context: context,
      builder: (_) =>
          _DailyGoalDialog(initialMinutes: service.dailyGoalMinutes.value),
    );

    if (result != null) {
      await service.setDailyGoalMinutes(result);
    }
  }
}

class _DailyGoalDialog extends StatefulWidget {
  final int initialMinutes;

  const _DailyGoalDialog({required this.initialMinutes});

  @override
  State<_DailyGoalDialog> createState() => _DailyGoalDialogState();
}

class _DailyGoalDialogState extends State<_DailyGoalDialog> {
  late final TextEditingController _hoursController;
  late final TextEditingController _minutesController;

  @override
  void initState() {
    super.initState();
    _hoursController = TextEditingController(
      text: '${widget.initialMinutes ~/ 60}',
    );
    _minutesController = TextEditingController(
      text: '${widget.initialMinutes % 60}',
    );
  }

  @override
  void dispose() {
    _hoursController.dispose();
    _minutesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(S.tr('dailyGoalDialog')),
      content: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _hoursController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: S.tr('hours')),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: TextField(
              controller: _minutesController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: S.tr('minutes')),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(S.tr('cancel')),
        ),
        TextButton(
          onPressed: () {
            final h = int.tryParse(_hoursController.text) ?? 0;
            final m = int.tryParse(_minutesController.text) ?? 0;
            Navigator.pop(context, h * 60 + m);
          },
          child: Text(S.tr('save')),
        ),
      ],
    );
  }
}

class _ProfileDialog extends StatefulWidget {
  final String initialName;
  final DateTime? initialBirthDate;
  final String Function(DateTime) formatDate;

  const _ProfileDialog({
    required this.initialName,
    required this.initialBirthDate,
    required this.formatDate,
  });

  @override
  State<_ProfileDialog> createState() => _ProfileDialogState();
}

class _ProfileDialogState extends State<_ProfileDialog> {
  late final TextEditingController _nameController;
  DateTime? _birthDate;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.initialName);
    _birthDate = widget.initialBirthDate;
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _birthDate ?? now,
      firstDate: DateTime(1990),
      lastDate: now,
    );
    if (picked != null) {
      setState(() => _birthDate = picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(S.tr('personalInfo')),
      scrollable: true,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _nameController,
            textCapitalization: TextCapitalization.words,
            decoration: InputDecoration(labelText: S.tr('petName')),
          ),
          const SizedBox(height: 8),
          InkWell(
            onTap: _pickDate,
            child: InputDecorator(
              decoration: InputDecoration(labelText: S.tr('birthDate')),
              child: Text(
                _birthDate == null
                    ? S.tr('notSet')
                    : widget.formatDate(_birthDate!),
              ),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(S.tr('cancel')),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, (
            name: _nameController.text.trim(),
            birthDate: _birthDate,
          )),
          child: Text(S.tr('save')),
        ),
      ],
    );
  }
}
