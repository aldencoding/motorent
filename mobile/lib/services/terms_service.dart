import '../models/terms.dart';
import 'api_client.dart';

class TermsService {
  TermsService(this._api);
  final ApiClient _api;

  Future<Terms> getLatest() async => Terms.fromJson(await _api.get('/terms'));
}
