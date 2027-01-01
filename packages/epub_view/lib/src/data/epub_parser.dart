import 'package:epub_view/src/data/epub_cfi_reader.dart';
import 'package:html/dom.dart' as dom;

import 'models/paragraph.dart';

export 'package:epubx/epubx.dart' hide Image;

List<EpubChapter> parseChapters(EpubBook epubBook) =>
    epubBook.Chapters!.fold<List<EpubChapter>>(
      [],
      (acc, next) {
        acc.add(next);
        next.SubChapters!.forEach(acc.add);
        return acc;
      },
    );

List<dom.Element> convertDocumentToElements(dom.Document document) =>
    document.getElementsByTagName('body').first.children;

List<dom.Element> _removeAllDiv(List<dom.Element> elements) {
  final List<dom.Element> result = [];

  for (final node in elements) {
    if (node.localName == 'div' && node.children.length > 1) {
      result.addAll(_removeAllDiv(node.children));
    } else {
      result.add(node);
    }
  }

  return result;
}

ParseParagraphsResult parseParagraphs(
  List<EpubChapter> chapters,
  EpubContent? content,
) {
  String? filename = '';
  // Elements of the current file and the index of its first paragraph. Several
  // chapters in a row can point to the same file.
  List<dom.Element> elmList = [];
  int fileStart = 0;
  final List<int> chapterIndexes = [];
  final paragraphs = chapters.fold<List<Paragraph>>(
    [],
    (acc, next) {
      final isNewFile = filename != next.ContentFileName;
      if (isNewFile) {
        filename = next.ContentFileName;
        final document = EpubCfiReader().chapterDocument(next);
        elmList = document == null
            ? []
            : _removeAllDiv(convertDocumentToElements(document));
        fileStart = acc.length;
        acc.addAll(elmList
            .map((element) => Paragraph(element, chapterIndexes.length)));
      }

      if (next.Anchor == null) {
        chapterIndexes.add(fileStart);
        return acc;
      }

      final index = elmList.indexWhere(
        (elm) => elm.outerHtml.contains(
          'id="${next.Anchor}"',
        ),
      );
      if (index != -1) {
        chapterIndexes.add(fileStart + index);
      } else {
        // Stay at the previous chapter of this file to keep the indexes sorted
        chapterIndexes.add(
          isNewFile || chapterIndexes.isEmpty ? fileStart : chapterIndexes.last,
        );
      }
      return acc;
    },
  );

  return ParseParagraphsResult(paragraphs, chapterIndexes);
}

class ParseParagraphsResult {
  ParseParagraphsResult(this.flatParagraphs, this.chapterIndexes);

  final List<Paragraph> flatParagraphs;
  final List<int> chapterIndexes;
}
