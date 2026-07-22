import 'dart:convert';
import 'dart:io';

import 'package:bili_novel_packer/novel_packer.dart';
import 'package:bili_novel_packer/pack_argument.dart';

const String machineEventPrefix = '@@BILINOVEL@@';

class DownloadOptions {
  final String bookId;
  final int volumeNumber;
  final String outputDirectory;
  final bool addChapterTitle;

  const DownloadOptions({
    required this.bookId,
    required this.volumeNumber,
    required this.outputDirectory,
    required this.addChapterTitle,
  });
}

DownloadOptions parseDownloadOptions(List<String> args) {
  if (args.isEmpty || args.first != 'download') {
    throw ArgumentError('Expected the command: download');
  }
  String? bookId;
  int? volumeNumber;
  String? outputDirectory;
  bool addChapterTitle = false;
  for (int index = 1; index < args.length; index++) {
    String argument = args[index];
    if (argument == '--add-chapter-title') {
      addChapterTitle = true;
      continue;
    }
    if (index + 1 >= args.length) {
      throw ArgumentError('Missing value for $argument');
    }
    String value = args[++index];
    switch (argument) {
      case '--book-id':
        bookId = value;
        break;
      case '--volume':
        volumeNumber = int.tryParse(value);
        break;
      case '--output-dir':
        outputDirectory = value;
        break;
      default:
        throw ArgumentError('Unknown argument: $argument');
    }
  }
  if (bookId == null || !RegExp(r'^\d+$').hasMatch(bookId)) {
    throw ArgumentError('--book-id must be a numeric Linovelib book ID');
  }
  if (volumeNumber == null || volumeNumber < 1) {
    throw ArgumentError('--volume must be a positive, 1-based volume number');
  }
  if (outputDirectory == null || outputDirectory.trim().isEmpty) {
    throw ArgumentError('--output-dir is required');
  }
  return DownloadOptions(
    bookId: bookId,
    volumeNumber: volumeNumber,
    outputDirectory: outputDirectory,
    addChapterTitle: addChapterTitle,
  );
}

void emitMachineEvent(String event, Map<String, Object?> fields) {
  stdout.writeln(
    '$machineEventPrefix${jsonEncode({'event': event, ...fields})}',
  );
}

Future<int> runCli(List<String> args) async {
  try {
    DownloadOptions options = parseDownloadOptions(args);
    String url = 'https://www.linovelib.com/novel/${options.bookId}.html';
    emitMachineEvent('started', {
      'bookId': options.bookId,
      'volume': options.volumeNumber,
      'outputDir': Directory(options.outputDirectory).absolute.path,
    });
    NovelPacker packer = NovelPacker.fromUrl(url);
    await packer.init();
    if (options.volumeNumber > packer.catalog.volumes.length) {
      throw ArgumentError(
        'Volume ${options.volumeNumber} does not exist; '
        'the catalog has ${packer.catalog.volumes.length} volumes.',
      );
    }
    emitMachineEvent('packing', {
      'title': packer.novel.title,
      'volumeName': packer.catalog.volumes[options.volumeNumber - 1].volumeName,
    });
    List<String> epubPaths = await packer.pack(
      PackArgument.all(
        addChapterTitle: options.addChapterTitle,
        combineVolume: false,
        packVolumes: [packer.catalog.volumes[options.volumeNumber - 1]],
      ),
      outputDirectory: options.outputDirectory,
    );
    if (epubPaths.isEmpty ||
        epubPaths.any((epubPath) => !File(epubPath).existsSync())) {
      throw StateError('The packer completed without creating an EPUB file.');
    }
    emitMachineEvent('completed', {'epubPaths': epubPaths});
    return 0;
  } catch (error, stackTrace) {
    emitMachineEvent('failed', {
      'error': error.toString(),
      'stackTrace': stackTrace.toString(),
    });
    return 1;
  }
}
