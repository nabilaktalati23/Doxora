import 'dart:isolate';

/// Runs [work] on [argument] in a background isolate and returns its result.
///
/// Everything heavy in the image engine goes through this one function, with
/// **one** argument object and a top-level or static [work]. That is on purpose:
/// a closure sent to an isolate carries every variable of the scope it was made
/// in (a pixel buffer that was already moved, or `this` of a widget state),
/// and sending such a closure fails or copies far more than intended. A tear-off
/// of a top-level function and a single message carry nothing else.
///
/// The pixels themselves should travel as `TransferableTypedData`, which moves
/// the bytes instead of copying them twice.
Future<R> runInBackground<A, R>(R Function(A argument) work, A argument) =>
    Isolate.run(() => work(argument));
