import '../entities/user_timezone.dart';

abstract class UserTimezoneRepository {
  Future<UserTimezone> getTimezone();
  Future<UserTimezone> updateTimezone(String timezone);
}
