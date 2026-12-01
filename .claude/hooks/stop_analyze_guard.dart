// Stop hook: pełne `dart analyze --fatal-infos` przed oddaniem tury, ale tylko gdy
// zmieniły się (niezacommitowane) pliki .dart / pubspec / analysis_options od
// ostatniego udanego sprawdzenia. Exit 2 = Claude musi naprawić przed końcem tury.
// `stop_hook_active` zapobiega pętli: blokujemy maksymalnie raz z rzędu.
import 'dart:convert';
import 'dart:io';

Future<void> main() async {
  final raw = await stdin.transform(utf8.decoder).join();
  if (_stopHookActive(raw)) exit(0);

  final root = Platform.environment['CLAUDE_PROJECT_DIR'] ?? Directory.current.path;
  if (!File('$root/pubspec.yaml').existsSync()) exit(0); // brak projektu Flutter

  final changed = _changedFiles(root);
  if (changed.isEmpty) exit(0);

  final stamp = File('$root/.claude/.cache/analyze_ok.stamp');
  final newest = changed
      .map((p) => File('$root/$p'))
      .where((f) => f.existsSync())
      .map((f) => f.lastModifiedSync())
      .fold<DateTime?>(null, (a, b) => a == null || b.isAfter(a) ? b : a);
  if (newest == null) exit(0); // tylko usunięcia
  if (stamp.existsSync() && !newest.isAfter(stamp.lastModifiedSync())) exit(0);

  final result = Process.runSync(
    'dart',
    ['analyze', '--fatal-infos'],
    workingDirectory: root,
    runInShell: Platform.isWindows,
  );
  if (result.exitCode == 0) {
    stamp.parent.createSync(recursive: true);
    stamp.writeAsStringSync(DateTime.now().toIso8601String());
    exit(0);
  }

  final out = '${result.stdout}\n${result.stderr}'
      .split('\n')
      .where((l) => l.trim().isNotEmpty)
      .take(40)
      .join('\n');
  stderr.writeln('dart analyze --fatal-infos FAILED — napraw przed zakończeniem tury '
      '(nie wyciszaj lintów bez zgody użytkownika):\n$out');
  exit(2);
}

bool _stopHookActive(String raw) {
  try {
    final decoded = jsonDecode(raw);
    return decoded is Map && decoded['stop_hook_active'] == true;
  } on FormatException {
    return false;
  }
}

List<String> _changedFiles(String root) {
  final ProcessResult git;
  try {
    git = Process.runSync(
      'git',
      ['status', '--porcelain', '--untracked-files=all'],
      workingDirectory: root,
      runInShell: Platform.isWindows,
    );
  } on ProcessException {
    return const [];
  }
  if (git.exitCode != 0) return const [];
  return (git.stdout as String)
      .split('\n')
      .where((l) => l.length > 3)
      .map((l) {
        var p = l.substring(3).trim();
        final arrow = p.indexOf(' -> ');
        if (arrow >= 0) p = p.substring(arrow + 4);
        if (p.startsWith('"') && p.endsWith('"')) p = p.substring(1, p.length - 1);
        return p;
      })
      .where((p) =>
          p.endsWith('.dart') ||
          p.endsWith('pubspec.yaml') ||
          p.endsWith('analysis_options.yaml'))
      .where((p) => !p.startsWith('.claude/'))
      .toList();
}
