import 'dart:io';
import 'package:archive/archive.dart';

/// Extracts styled HTML from a .docx file (which is a ZIP archive
/// containing word/document.xml). The HTML is rendered using flutter_html
/// — a pure Dart widget, no platform views, no WebView lifecycle issues.
class DocxPreviewUtils {
  DocxPreviewUtils._();

  /// Returns an HTML string from the DOCX file at [filePath].
  static Future<String> extractHtml(String filePath) async {
    try {
      final file = File(filePath);
      if (!await file.exists()) {
        return '<p style="color:#888">File not found on device.</p>';
      }

      final bytes = await file.readAsBytes();
      final archive = ZipDecoder().decodeBytes(bytes);

      // DOCX structure: word/document.xml holds the body content
      ArchiveFile? docXml;
      for (final f in archive) {
        if (f.name == 'word/document.xml') {
          docXml = f;
          break;
        }
      }

      if (docXml == null) {
        return '<p style="color:#888">Could not read DOCX content.</p>';
      }

      final xmlContent = String.fromCharCodes(docXml.content as List<int>);
      return _convertXmlToHtml(xmlContent);
    } catch (e) {
      return '<p style="color:#888">Failed to load document: $e</p>';
    }
  }

  /// Extracts plain text (used for AI summary context)
  static Future<String> extractText(String filePath) async {
    try {
      final file = File(filePath);
      if (!await file.exists()) return '';
      final bytes = await file.readAsBytes();
      final archive = ZipDecoder().decodeBytes(bytes);
      ArchiveFile? docXml;
      for (final f in archive) {
        if (f.name == 'word/document.xml') {
          docXml = f;
          break;
        }
      }
      if (docXml == null) return '';
      final xml = String.fromCharCodes(docXml.content as List<int>);
      final textRegex = RegExp(r'<w:t[^>]*>([^<]*)</w:t>');
      return textRegex.allMatches(xml).map((m) => m.group(1) ?? '').join(' ');
    } catch (_) {
      return '';
    }
  }

  // ── XML → HTML ─────────────────────────────────────────────────────────────
  static String _convertXmlToHtml(String xml) {
    final buffer = StringBuffer();

    // Process each paragraph <w:p>
    final paraPattern = RegExp(r'<w:p[ >].*?</w:p>', dotAll: true);
    for (final paraMatch in paraPattern.allMatches(xml)) {
      final para = paraMatch.group(0)!;

      // Get paragraph style name
      final styleMatch =
      RegExp(r'<w:pStyle w:val="([^"]+)"').firstMatch(para);
      final styleName = styleMatch?.group(1)?.toLowerCase() ?? '';

      // Collect all text runs in this paragraph
      final runPattern = RegExp(r'<w:r[ >].*?</w:r>', dotAll: true);
      final runBuffer = StringBuffer();

      for (final runMatch in runPattern.allMatches(para)) {
        final run = runMatch.group(0)!;

        // Extract text
        final textMatch = RegExp(r'<w:t[^>]*>(.*?)</w:t>', dotAll: true)
            .firstMatch(run);
        if (textMatch == null) continue;

        String text = _escapeHtml(textMatch.group(1) ?? '');
        if (text.isEmpty) continue;

        // Bold / italic / underline from run properties
        final hasBold = RegExp(r'<w:b/>|<w:b />|<w:b\s').hasMatch(run);
        final hasItalic =
        RegExp(r'<w:i/>|<w:i />|<w:i\s').hasMatch(run);
        final hasUnderline =
        RegExp(r'<w:u w:val="(?!none)').hasMatch(run);

        // Font size from <w:sz w:val="28"> → 28/2 = 14pt
        final sizeMatch = RegExp(r'<w:sz w:val="(\d+)"').firstMatch(run);
        final fontSize = sizeMatch != null
            ? '${(int.parse(sizeMatch.group(1)!) / 2).round()}px'
            : null;

        // Font color from <w:color w:val="FF0000">
        final colorMatch =
        RegExp(r'<w:color w:val="([0-9A-Fa-f]{6})"').firstMatch(run);
        final color = colorMatch != null ? '#${colorMatch.group(1)}' : null;

        // Build inline style
        final styles = <String>[];
        if (fontSize != null) styles.add('font-size:$fontSize');
        if (color != null) styles.add('color:$color');

        String spanText = text;
        if (hasBold) spanText = '<strong>$spanText</strong>';
        if (hasItalic) spanText = '<em>$spanText</em>';
        if (hasUnderline) spanText = '<u>$spanText</u>';
        if (styles.isNotEmpty) {
          spanText = '<span style="${styles.join(';')}">$spanText</span>';
        }

        runBuffer.write(spanText);
      }

      final content = runBuffer.toString();
      if (content.isEmpty) {
        buffer.write('<br/>');
        continue;
      }

      // Map DOCX styles → HTML tags
      if (_isHeading1(styleName)) {
        buffer.write('<h1>$content</h1>');
      } else if (_isHeading2(styleName)) {
        buffer.write('<h2>$content</h2>');
      } else if (_isHeading3(styleName)) {
        buffer.write('<h3>$content</h3>');
      } else if (_isListItem(styleName)) {
        buffer.write('<li>$content</li>');
      } else {
        buffer.write('<p>$content</p>');
      }
    }

    return buffer.toString();
  }

  static bool _isHeading1(String s) =>
      s.contains('heading1') || s == 'title' || s == 'h1';
  static bool _isHeading2(String s) =>
      s.contains('heading2') || s == 'subtitle' || s == 'h2';
  static bool _isHeading3(String s) =>
      s.contains('heading3') || s == 'h3';
  static bool _isListItem(String s) =>
      s.contains('list') || s.contains('bullet') || s.contains('listparagraph');

  static String _escapeHtml(String text) => text
      .replaceAll('&', '&amp;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;')
      .replaceAll('"', '&quot;');
}