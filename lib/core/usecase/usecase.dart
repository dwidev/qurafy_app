import 'package:equatable/equatable.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart' show protected;
import 'package:fpdart/fpdart.dart';

import '../di/injection.dart';
import '../error/exceptions.dart';
import '../error/failures.dart';
import '../monitoring/alice_service.dart';

abstract class UseCase<T, Params> {
  const UseCase();

  Future<Either<Failure, T>> call(Params params) async {
    final useCaseName = runtimeType.toString();

    try {
      final result = await processCall(params);
      return Right(result);
    } on ServerException catch (e, stack) {
      _logErrorToAlice(e, stack, '$useCaseName: ${e.message}');
      _recordNonFatalError(e, stack);
      return Left(
        ServerFailure(
          message: e.message,
          code: e.code,
          statusCode: e.statusCode,
        ),
      );
    } on UnauthorizedException catch (e, stack) {
      _logErrorToAlice(e, stack, '$useCaseName: ${e.message}');
      _recordNonFatalError(e, stack);
      return Left(UnauthorizedFailure(message: e.message, code: e.code));
    } on NetworkException catch (e, stack) {
      _logErrorToAlice(e, stack, '$useCaseName: ${e.message}');
      return Left(NetworkFailure(message: e.message));
    } on CacheException catch (e, stack) {
      _logErrorToAlice(e, stack, '$useCaseName: ${e.message}');
      _recordNonFatalError(e, stack);
      return Left(CacheFailure(message: e.message));
    } catch (e, stack) {
      _logErrorToAlice(e, stack, '$useCaseName: $e');
      _recordNonFatalError(e, stack);
      return Left(ServerFailure(message: 'Unexpected error: $e'));
    }
  }

  void _logErrorToAlice(Object error, StackTrace stackTrace, String reason) {
    if (getIt.isRegistered<AliceService>()) {
      getIt<AliceService>().addLog(
        exception: error,
        stackTrace: stackTrace,
        reason: reason,
      );
    }
  }

  void _recordNonFatalError(dynamic error, StackTrace stack) {
    try {
      FirebaseCrashlytics.instance.recordError(error, stack, fatal: false);
    } catch (_) {}
  }

  @protected
  Future<T> processCall(Params params);
}

abstract class StreamUseCase<T, Params> {
  const StreamUseCase();

  Stream<Either<Failure, T>> call(Params params);
}

class NoParams extends Equatable {
  const NoParams();

  @override
  List<Object?> get props => [];
}
