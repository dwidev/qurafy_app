import 'package:equatable/equatable.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart' show kDebugMode, protected, debugPrint;
import 'package:flutter/services.dart' show PlatformException;
import 'package:fpdart/fpdart.dart';

import '../di/injection.dart';
import '../network/error/exceptions.dart';
import '../network/error/failures.dart';
import '../monitoring/alice_service.dart';

abstract class UseCase<T, Params> {
  const UseCase();

  Future<Either<Failure, T>> call(Params params) async {
    final useCaseName = runtimeType.toString();
    final context = _buildLogContext(useCaseName, params);

    try {
      final result = await processCall(params);
      return Right(result);
    } on UnauthorizedException catch (e) {
      return Left(UnauthorizedFailure(message: e.message, code: e.code));
    } on ServerException catch (e, stack) {
      _logErrorToAlice(e, stack, '$context: ${e.message}');
      _recordNonFatalError(e, stack);
      return Left(
        ServerFailure(
          message: e.message,
          code: e.code,
          statusCode: e.statusCode,
          data: e.data,
        ),
      );
    } on NetworkException catch (e, stack) {
      _logErrorToAlice(e, stack, '$context: ${e.message}');
      return Left(NetworkFailure(message: e.message));
    } on CacheException catch (e, stack) {
      _logErrorToAlice(e, stack, '$context: ${e.message}');
      _recordNonFatalError(e, stack);
      return Left(CacheFailure(message: e.message));
    } on PlatformException catch (e, stack) {
      // Native rejections are expected outcomes (user denied authorization, OS
      // too old, user cancelled the picker), so they are logged but never
      // reported to Crashlytics as errors.
      _logErrorToAlice(e, stack, '$context: ${e.code} ${e.message ?? ''}');
      return Left(PlatformFailure(message: e.message ?? e.code, code: e.code));
    } catch (e, stack) {
      _logErrorToAlice(e, stack, '$context: $e');
      _recordNonFatalError(e, stack);
      return Left(
        ServerFailure(
          message: 'Terjadi kesalahan pada server. Coba lagi nanti.',
          code: 'UNEXPECTED_ERROR',
        ),
      );
    }
  }

  String _buildLogContext(String useCaseName, Params params) {
    if (params is NoParams) return useCaseName;
    try {
      return '$useCaseName(${params.toString()})';
    } catch (_) {
      return '$useCaseName(${params.runtimeType})';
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

  void _recordNonFatalError(Object error, StackTrace stack) {
    try {
      FirebaseCrashlytics.instance.recordError(error, stack, fatal: false);
    } catch (loggingError) {
      if (kDebugMode) {
        debugPrint(
          '[UseCase] Failed to record error to Crashlytics: $loggingError',
        );
      }
    }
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
