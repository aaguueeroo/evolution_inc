/// The simulation's public surface (architecture §2): everything outside
/// `lib/sim` imports only this file.
library;

export 'commands.dart';
export 'content/content_catalog.dart';
export 'content/content_validator.dart' show ContentIssue, ContentValidator, IssueLevel, equilibriumStockShare;
export 'content/defs.dart';
export 'content/json_reader.dart' show ContentFormatException, JsonReader;
export 'ids.dart';
export 'limits.dart' show logSize;
export 'run_types.dart';
export 'sim_events.dart';
export 'simulation.dart'
    show Incompatible, IncompatibleReason, LoadResult, NewRunParams, Resumed, SavedRunScore, Simulation, StepResult, engineVersion;
export 'state/state_codec.dart' show SaveIncompatible, saveFormat, saveSchemaVersion;
export 'snapshot.dart';
