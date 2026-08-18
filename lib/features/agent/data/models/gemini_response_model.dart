/// Data model representing the raw response structure returned by Gemini API.
class GeminiResponseModel {
  final Map<String, dynamic> rawJson;
  final List<dynamic> candidates;

  GeminiResponseModel({
    required this.rawJson,
    required this.candidates,
  });

  factory GeminiResponseModel.fromJson(Map<String, dynamic> json) {
    return GeminiResponseModel(
      rawJson: json,
      candidates: json['candidates'] as List<dynamic>? ?? [],
    );
  }

  /// Helper to get the first candidate content map.
  Map<String, dynamic>? get _firstCandidateContent {
    if (candidates.isEmpty) return null;
    final first = candidates.first as Map<String, dynamic>?;
    return first?['content'] as Map<String, dynamic>?;
  }

  /// List of parts in the candidate content.
  List<dynamic> get parts {
    final content = _firstCandidateContent;
    return content?['parts'] as List<dynamic>? ?? [];
  }

  /// Indicates if Gemini returned a function call part.
  bool get hasFunctionCall {
    for (final part in parts) {
      if (part is Map<String, dynamic> && part.containsKey('functionCall')) {
        return true;
      }
    }
    return false;
  }

  /// Extracts the function call name if present.
  String? get functionCallName {
    final fc = _functionCallMap;
    return fc?['name'] as String?;
  }

  /// Extracts the function call arguments if present.
  Map<String, dynamic>? get functionCallArgs {
    final fc = _functionCallMap;
    return fc?['args'] as Map<String, dynamic>?;
  }

  /// Helper to extract the functionCall object map from parts.
  Map<String, dynamic>? get _functionCallMap {
    for (final part in parts) {
      if (part is Map<String, dynamic> && part.containsKey('functionCall')) {
        return part['functionCall'] as Map<String, dynamic>?;
      }
    }
    return null;
  }

  /// Helper to get the exact part object containing the functionCall (to send back in model history).
  Map<String, dynamic>? get functionCallPart {
    for (final part in parts) {
      if (part is Map<String, dynamic> && part.containsKey('functionCall')) {
        return part;
      }
    }
    return null;
  }

  /// Extracts the final text answer from response parts.
  String? get textAnswer {
    final buffer = StringBuffer();
    for (final part in parts) {
      if (part is Map<String, dynamic> && part.containsKey('text')) {
        final text = part['text'] as String?;
        if (text != null && text.isNotEmpty) {
          buffer.write(text);
        }
      }
    }
    final result = buffer.toString().trim();
    return result.isNotEmpty ? result : null;
  }
}
