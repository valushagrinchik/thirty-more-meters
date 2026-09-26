import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:thirty_more_meters/l10n/app_strings.dart';
import 'package:thirty_more_meters/services/core/log_service.dart';

class LogViewerPage extends StatefulWidget {
  const LogViewerPage({super.key});

  @override
  State<LogViewerPage> createState() => _LogViewerPageState();
}

class _LogViewerPageState extends State<LogViewerPage> {
  String _logs = '';
  bool _loading = true;
  String? _filePath;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final logs = await LogService.readLogs();
    final path = await LogService.filePath();
    if (!mounted) return;
    setState(() {
      _logs = logs;
      _filePath = path;
      _loading = false;
    });
  }

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: _logs));
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(S.tr('logsCopied'))));
  }

  Future<void> _clear() async {
    await LogService.clear();
    await _load();
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(S.tr('logsCleared'))));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(S.tr('logs')),
        actions: [
          IconButton(icon: const Icon(Icons.copy), onPressed: _copy),
          IconButton(icon: const Icon(Icons.delete_outline), onPressed: _clear),
          IconButton(icon: const Icon(Icons.refresh), onPressed: _load),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (_filePath != null)
                  Padding(
                    padding: const EdgeInsets.all(8.0),
                    child: Text(
                      _filePath!,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(8.0),
                    child: SelectableText(
                      _logs.isEmpty ? S.tr('noLogs') : _logs,
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 12,
                      ),
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}
