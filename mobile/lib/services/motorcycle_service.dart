import '../core/formatters.dart';
import '../models/motorcycle.dart';
import '../models/rental_period.dart';
import 'api_client.dart';

class MotorcycleService {
  MotorcycleService(this._api);
  final ApiClient _api;

  /// Jika [period] diisi, tiap motor membawa info `is_booked` untuk tanggal tersebut.
  Future<List<Motorcycle>> getAll({RentalPeriod? period}) async {
    final data = await _api.get(
      '/motorcycles',
      query: period == null
          ? null
          : {'start_date': toApiDate(period.start), 'end_date': toApiDate(period.end)},
    ) as List;
    return data.map((e) => Motorcycle.fromJson(e)).toList();
  }

  Future<Motorcycle> getById(String plateNumber) async =>
      Motorcycle.fromJson(await _api.get('/motorcycles/${Uri.encodeComponent(plateNumber)}'));

  // --- khusus admin ---
  Future<Motorcycle> create(Map<String, dynamic> body) async =>
      Motorcycle.fromJson(await _api.post('/motorcycles', body: body));

  Future<Motorcycle> update(String plateNumber, Map<String, dynamic> body) async =>
      Motorcycle.fromJson(await _api.put('/motorcycles/${Uri.encodeComponent(plateNumber)}', body: body));

  Future<void> delete(String plateNumber) => _api.delete('/motorcycles/${Uri.encodeComponent(plateNumber)}');
}
