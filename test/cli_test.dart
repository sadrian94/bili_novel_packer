import 'package:bili_novel_packer/cli.dart';
import 'package:test/test.dart';

void main() {
  test('parses a single-volume download command', () {
    DownloadOptions options = parseDownloadOptions([
      'download',
      '--book-id',
      '28',
      '--volume',
      '1',
      '--output-dir',
      'C:/books',
      '--add-chapter-title',
    ]);
    expect(options.bookId, '28');
    expect(options.volumeNumber, 1);
    expect(options.outputDirectory, 'C:/books');
    expect(options.addChapterTitle, isTrue);
  });

  test('rejects missing output directory', () {
    expect(
      () => parseDownloadOptions([
        'download',
        '--book-id',
        '28',
        '--volume',
        '1',
      ]),
      throwsArgumentError,
    );
  });
}
