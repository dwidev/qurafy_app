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
    final stopwatch = Stopwatch()..start();
    final useCaseName = runtimeType.toString();

    try {
      final result = await processCall(params);
      stopwatch.stop();
      _logToAlice(
        useCaseName: useCaseName,
        params: params,
        result: result,
        durationMs: stopwatch.elapsedMilliseconds,
      );
      return Right(result);
    } on ServerException catch (e, stack) {
      stopwatch.stop();
      _logToAlice(
        useCaseName: useCaseName,
        params: params,
        error: e,
        durationMs: stopwatch.elapsedMilliseconds,
      );
      _recordNonFatalError(e, stack);
      return Left(
        ServerFailure(
          message: e.message,
          code: e.code,
          statusCode: e.statusCode,
        ),
      );
    } on UnauthorizedException catch (e, stack) {
      stopwatch.stop();
      _logToAlice(
        useCaseName: useCaseName,
        params: params,
        error: e,
        durationMs: stopwatch.elapsedMilliseconds,
      );
      _recordNonFatalError(e, stack);
      return Left(UnauthorizedFailure(message: e.message, code: e.code));
    } on NetworkException catch (e) {
      stopwatch.stop();
      _logToAlice(
        useCaseName: useCaseName,
        params: params,
        error: e,
        durationMs: stopwatch.elapsedMilliseconds,
      );
      return Left(NetworkFailure(message: e.message));
    } on CacheException catch (e, stack) {
      stopwatch.stop();
      _logToAlice(
        useCaseName: useCaseName,
        params: params,
        error: e,
        durationMs: stopwatch.elapsedMilliseconds,
      );
      _recordNonFatalError(e, stack);
      return Left(CacheFailure(message: e.message));
    } catch (e, stack) {
      stopwatch.stop();
      _logToAlice(
        useCaseName: useCaseName,
        params: params,
        error: e,
        durationMs: stopwatch.elapsedMilliseconds,
      );
      _recordNonFatalError(e, stack);
      return Left(ServerFailure(message: 'Unexpected error: $e'));
    }
  }

  void _logToAlice({
    required String useCaseName,
    required Params params,
    dynamic result,
    dynamic error,
    required int durationMs,
  }) {
    if (getIt.isRegistered<AliceService>()) {
      getIt<AliceService>().logUseCase(
        useCaseName: useCaseName,
        params: params,
        result: result,
        error: error,
        durationMs: durationMs,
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
