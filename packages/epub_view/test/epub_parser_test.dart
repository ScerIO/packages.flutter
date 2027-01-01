import 'package:epub_view/src/data/epub_parser.dart';
import 'package:flutter_test/flutter_test.dart';

EpubChapter _chapter(String file, String body, {String? anchor}) =>
    EpubChapter()
      ..Title = anchor ?? file
      ..ContentFileName = file
      ..Anchor = anchor
      ..HtmlContent = '<html><body>$body</body></html>'
      ..SubChapters = [];

void main() {
  const intro = '<h1>Intro</h1><p>Intro text</p>';
  const poems = '<h1 id="p9">Poem 9</h1><p>Poem 9 text</p>'
      '<h1 id="p10">Poem 10</h1><p>Poem 10 text</p>';
  const outro = '<h1 id="p11">Poem 11</h1><p>Poem 11 text</p>';

  /// The text of the paragraph each chapter starts at.
  List<String> chapterStarts(ParseParagraphsResult result) => [
        for (final index in result.chapterIndexes)
          result.flatParagraphs[index].element.text,
      ];

  group('parseParagraphs', () {
    test('finds the start of chapters that share a file', () {
      final result = parseParagraphs([
        _chapter('intro.html', intro),
        _chapter('poems.html', poems, anchor: 'p9'),
        _chapter('poems.html', poems, anchor: 'p10'),
        _chapter('outro.html', outro, anchor: 'p11'),
      ], null);

      expect(
        chapterStarts(result),
        ['Intro', 'Poem 9', 'Poem 10', 'Poem 11'],
      );
      expect(result.chapterIndexes, [0, 2, 4, 6]);
      expect(result.flatParagraphs, hasLength(8));
    });

    test('counts an anchor from the start of the book', () {
      final result = parseParagraphs([
        _chapter('intro.html', intro),
        _chapter(
          'outro.html',
          '<p>Before the heading</p>$outro',
          anchor: 'p11',
        ),
      ], null);

      expect(chapterStarts(result), ['Intro', 'Poem 11']);
    });

    test('keeps the indexes in order when an anchor is missing', () {
      final result = parseParagraphs([
        _chapter('poems.html', poems, anchor: 'p9'),
        _chapter('poems.html', poems, anchor: 'p10'),
        _chapter('poems.html', poems, anchor: 'missing'),
        _chapter('outro.html', outro, anchor: 'missing'),
      ], null);

      expect(result.chapterIndexes, [0, 2, 2, 4]);
    });

    test('handles a first chapter without a file', () {
      final result = parseParagraphs([
        _chapter('', '', anchor: 'missing'),
        _chapter('intro.html', intro),
      ], null);

      expect(result.chapterIndexes, [0, 0]);
    });

    test('starts chapters without an anchor at the start of their file', () {
      final result = parseParagraphs([
        _chapter('intro.html', intro),
        _chapter('poems.html', poems),
        _chapter('poems.html', poems, anchor: 'p10'),
      ], null);

      expect(chapterStarts(result), ['Intro', 'Poem 9', 'Poem 10']);
    });
  });
}
