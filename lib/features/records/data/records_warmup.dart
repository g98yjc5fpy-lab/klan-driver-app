import '../../performance/domain/area.dart';
import 'records_repository.dart';

class RecordsWarmup {
  const RecordsWarmup(this._repository);

  final RecordsRepository _repository;

  Future<void> saveFirstPages({
    required String? from,
    required String? to,
    required bool Function() stillWanted,
  }) async {
    for (final area in Area.values) {
      if (!stillWanted()) return;
      try {
        await _repository.refreshPage(
          RecordsQuery(area: area, from: from, to: to),
        );
      } on Object {
        return;
      }
    }
  }
}
