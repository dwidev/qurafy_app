import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../services/daily_verse_widget_data_service.dart';

/// Menulis daftar ayat harian ke widget saat Home dimuat.
@injectable
class SyncDailyVerseWidgetUseCase extends UseCase<void, NoParams> {
  final DailyVerseWidgetDataService _widgetData;

  const SyncDailyVerseWidgetUseCase(this._widgetData);

  @override
  Future<void> processCall(NoParams params) => _widgetData.sync();
}
