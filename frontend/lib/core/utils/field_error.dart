String? firstFieldError(Map<String, List<String>> errors, String field) {
  final messages = errors[field];
  if (messages == null || messages.isEmpty) return null;
  return messages.first;
}
