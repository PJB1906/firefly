import 'dart:js_interop';

@JS('saveFlightSummary')
external void _save(JSString text);
void saveSummary(String report) => _save(report.toJS);
