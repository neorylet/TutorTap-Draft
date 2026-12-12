/// Returns [singular] when [count] == 1, otherwise [plural] (defaults to singular + 's').
String pluralize(int count, String singular, [String? plural]) =>
    count == 1 ? singular : (plural ?? '${singular}s');
