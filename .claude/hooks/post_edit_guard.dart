// PostToolUse (Edit|Write) guard for .dart files.
//
// 1. HARD layer boundaries (exit 2 -> Claude must fix immediately):
//    - lib/core + lib/config: import allowlist (pure Dart, core/config only).
//    - lib/ui/presenters: no widgets/Material/Flame, no game/overlays imports.
//    - lib/game + lib/ui: no lib/infrastructure imports (only lib/app wires it).
// 2. SOFT per-file `dart analyze` (errors only, as additionalContext, exit 0).
//    Full `dart analyze --fatal-infos` runs in the Stop hook
//    (stop_analyze_guard.dart), so a multi-file chunk needs no stub files.
import 'dart:convert';
import 'dart:io';

const _pureLayers = {'core', 'config'};
const _pureAllowedSdk = {
  'dart:async',
  'dart:collection',
  'dart:convert',
  'dart:core',
  'dart:math',
  'dart:typed_data',
};
// External packages allowed in the pure layer (extend deliberately + DECISIONS entry).
const _pureAllowedPackages = {'meta', 'collection'};

const _presenterForbiddenPrefixes = [
  'package:flutter/material.dart',
  'package:material_ui/',
  'package:flutter/cupertino.dart',
  'package:flutter/widgets.dart',
  'package:flutter/rendering.dart',
  'package:flame/',
  'package:flame_forge2d/',
  'package:forge2d/',
];

final _directive = RegExp(r'''^\s*(import|export)\s+['"]([^'"]+)['"]''');

Future<void> main() async {
  final raw = await stdin.transform(utf8.decoder).join();
  final filePath = _extractFilePath(raw);
  if (filePath == null || !filePath.endsWith('.dart')) exit(0);

  final file = File(filePath);
  if (!file.existsSync()) exit(0);

  final path = _normalize(file.absolute.path);
  final pkgRoot = _findPackageRoot(file.absolute.parent);
  final libRoot = pkgRoot != null
      ? '${_normalize(pkgRoot.path)}/lib'
      : _libRootFromPath(path);
  if (libRoot == null || !_startsWith(path, '$libRoot/')) {
    _softAnalyze(filePath);
  }
  final selfPackage = pkgRoot != null ? _packageName(pkgRoot) : null;
  final rel = path.substring(libRoot!.length + 1); // e.g. core/sim/heat_field.dart
  final layer = rel.split('/').first;
  final isPure = _pureLayers.contains(layer);
  final isPresenter = rel.startsWith('ui/presenters/');
  final isGameOrUi = layer == 'game' || layer == 'ui';

  final violations = <String>[];
  final lines = file.readAsLinesSync();
  for (var i = 0; i < lines.length; i++) {
    final match = _directive.firstMatch(lines[i]);
    if (match == null) continue;
    final uri = match.group(2)!;
    final target = _internalTarget(uri, path, libRoot, selfPackage);
    final where = 'Line ${i + 1}: ${lines[i].trim()}';

    if (isPure) {
      final ok = target != null
          ? _pureLayers.contains(target.split('/').first)
          : _isAllowedExternalInPure(uri);
      if (!ok) {
        violations.add('$where -> lib/$layer is pure Dart: only '
            '${_pureAllowedSdk.join(', ')}, packages $_pureAllowedPackages '
            'and imports from lib/core and lib/config are allowed.');
      }
    }
    if (isPresenter) {
      final badExternal =
          _presenterForbiddenPrefixes.any((p) => uri.startsWith(p));
      final badInternal = target != null &&
          (target.startsWith('game/') ||
              target.startsWith('ui/overlays/') ||
              target.startsWith('infrastructure/'));
      if (badExternal || badInternal) {
        violations.add('$where -> Presenter: no widgets/Material/Flame and no '
            'imports from game/, ui/overlays/, infrastructure/ '
            '(package:flutter/foundation.dart etc. is allowed).');
      }
    } else if (isGameOrUi &&
        target != null &&
        target.startsWith('infrastructure/')) {
      violations.add('$where -> lib/$layer must not import lib/infrastructure; '
          'depend on an interface from lib/core, inject the implementation in lib/app.');
    }
  }

  if (violations.isNotEmpty) {
    stderr.writeln('ARCHITECTURE BOUNDARY VIOLATION in lib/$rel:');
    for (final v in violations) {
      stderr.writeln(' - $v');
    }
    exit(2);
  }

  _softAnalyze(filePath);
}

/// Reports errors only (no warnings/infos) as context for Claude; never blocks.
Never _softAnalyze(String filePath) {
  final result = Process.runSync(
    'dart',
    ['analyze', '--no-fatal-warnings', filePath],
    runInShell: Platform.isWindows,
  );
  if (result.exitCode != 0) {
    final out = '${result.stdout}\n${result.stderr}'
        .split('\n')
        .where((l) => l.trim().isNotEmpty)
        .take(30)
        .join('\n');
    stdout.writeln(jsonEncode({
      'hookSpecificOutput': {
        'hookEventName': 'PostToolUse',
        'additionalContext': 'dart analyze (errors only) for $filePath:\n$out\n'
            'If this is a missing file from the current chunk, finish it; '
            'the Stop hook runs the full --fatal-infos check.',
      },
    }));
  }
  exit(0);
}

String? _extractFilePath(String raw) {
  if (raw.trim().isEmpty) return null;
  try {
    final decoded = jsonDecode(raw);
    if (decoded is! Map<String, dynamic>) return null;
    final toolInput = decoded['tool_input'];
    if (toolInput is! Map<String, dynamic>) return null;
    final path = toolInput['file_path'];
    return path is String ? path : null;
  } on FormatException {
    return null;
  }
}

/// Target path relative to lib/ (e.g. `core/x.dart`) for own-package and
/// relative imports; null for dart: and external packages.
String? _internalTarget(
    String uri, String path, String libRoot, String? selfPackage) {
  if (uri.startsWith('dart:')) return null;
  if (uri.startsWith('package:')) {
    final rest = uri.substring('package:'.length);
    final slash = rest.indexOf('/');
    if (slash < 0) return null;
    return rest.substring(0, slash) == selfPackage
        ? rest.substring(slash + 1)
        : null;
  }
  final resolved = _normalize(Uri.file(path, windows: Platform.isWindows)
      .resolve(uri)
      .toFilePath(windows: Platform.isWindows));
  return _startsWith(resolved, '$libRoot/')
      ? resolved.substring(libRoot.length + 1)
      : '../${resolved.split('/').last}'; // outside lib/ -> never core/config
}

bool _isAllowedExternalInPure(String uri) {
  if (uri.startsWith('dart:')) return _pureAllowedSdk.contains(uri);
  if (uri.startsWith('package:')) {
    final name = uri.substring('package:'.length).split('/').first;
    return _pureAllowedPackages.contains(name);
  }
  return false;
}

Directory? _findPackageRoot(Directory start) {
  Directory? dir = start;
  while (dir != null) {
    if (File('${dir.path}/pubspec.yaml').existsSync()) return dir;
    final parent = dir.parent;
    dir = parent.path == dir.path ? null : parent;
  }
  return null;
}

String? _packageName(Directory pkgRoot) {
  final line = File('${pkgRoot.path}/pubspec.yaml')
      .readAsLinesSync()
      .firstWhere((l) => l.startsWith('name:'), orElse: () => '');
  final name = line.replaceFirst('name:', '').trim();
  return name.isEmpty ? null : name;
}

String? _libRootFromPath(String path) {
  final idx = path.lastIndexOf('/lib/');
  return idx < 0 ? null : path.substring(0, idx + 4);
}

String _normalize(String p) => p.replaceAll('\\', '/');

bool _startsWith(String path, String prefix) => Platform.isWindows
    ? path.toLowerCase().startsWith(prefix.toLowerCase())
    : path.startsWith(prefix);
