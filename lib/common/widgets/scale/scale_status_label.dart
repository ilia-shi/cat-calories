import 'package:cat_calories_core/features/scale/domain/scale_connection.dart';

String scaleStatusLabel(ScaleStatus status) {
  switch (status) {
    case ScaleStatus.notPaired:
      return 'No scale paired';
    case ScaleStatus.searching:
      return 'Searching…';
    case ScaleStatus.connected:
      return 'Connected';
    case ScaleStatus.notFound:
      return 'Not found';
  }
}
