/// The simulation's public surface (architecture §2): everything outside
/// `lib/sim` imports only this file.
library;

export 'content/content_catalog.dart';
export 'content/content_validator.dart' show ContentIssue, ContentValidator, IssueLevel, equilibriumStockShare;
export 'content/defs.dart';
export 'content/json_reader.dart' show ContentFormatException;
export 'ids.dart';
