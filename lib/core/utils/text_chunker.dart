import 'package:flutter/foundation.dart';

/// Pure Dart utility function for splitting text into sentence-grouped chunks.
List<String> chunkText(String text, {int maxSentencesPerChunk = 3}) {
  final trimmed = text.trim();
  if (trimmed.isEmpty) {
    debugPrint('[TextChunker] Empty input string provided. Returned 0 chunks.');
    return [];
  }

  // Split text by sentence terminators (. ! ?)
  final sentenceRegExp = RegExp(r'[^.!?]+[.!?]+');
  final matches = sentenceRegExp.allMatches(trimmed);
  final List<String> sentences = [];

  for (final match in matches) {
    final sentence = match.group(0)?.trim();
    if (sentence != null && sentence.isNotEmpty) {
      sentences.add(sentence);
    }
  }

  // Fallback if no explicit sentence terminators were matched
  if (sentences.isEmpty) {
    debugPrint('[TextChunker] No sentence terminators found. Returned 1 fallback chunk (${trimmed.length} chars).');
    return [trimmed];
  }

  final List<String> chunks = [];
  final List<String> currentGroup = [];

  for (final sentence in sentences) {
    currentGroup.add(sentence);
    if (currentGroup.length >= maxSentencesPerChunk) {
      chunks.add(currentGroup.join(' '));
      currentGroup.clear();
    }
  }

  if (currentGroup.isNotEmpty) {
    chunks.add(currentGroup.join(' '));
  }

  debugPrint('[TextChunker] Chunked text (${trimmed.length} chars, ${sentences.length} sentences) into ${chunks.length} chunks.');
  return chunks;
}
