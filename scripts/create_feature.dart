import 'dart:io';

/// Run: dart run scripts/create_feature.dart maintenance_requests
void main(List<String> args) {
  if (args.length != 1 ||
      !RegExp(r'^[a-z][a-z0-9]*(?:_[a-z0-9]+)*$').hasMatch(args.first)) {
    stderr.writeln(
      'Usage: dart run scripts/create_feature.dart <snake_case_name>',
    );
    exitCode = 64;
    return;
  }
  final name = args.single;
  final root = File.fromUri(Platform.script).parent.parent;
  final directory = Directory('${root.path}/lib/features/$name');
  if (directory.existsSync()) {
    stderr.writeln('Feature already exists: $name. No files were changed.');
    exitCode = 73;
    return;
  }
  for (final path in [
    'data/models',
    'data/datasources/remote',
    'data/datasources/local',
    'data/repositories',
    'domain/entities',
    'domain/repositories',
    'presentation/blocs',
    'presentation/screens',
    'presentation/ui-models',
    'presentation/widgets',
  ]) {
    final folder = Directory('${directory.path}/$path')
      ..createSync(recursive: true);
    File('${folder.path}/.gitkeep').writeAsStringSync('');
  }
  stdout.writeln('Created $name using the One11 feature layers.');
  stdout.writeln(
    'Follow docs/feature_implementation_guide.md, then run ./scripts/generate.sh.',
  );
}
