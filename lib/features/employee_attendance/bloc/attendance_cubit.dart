import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:school_erp_app/core/session/session.dart';
import 'package:school_erp_app/core/network/api_exception.dart';

import '../data/attendance.dart';
import '../repository/attendance_repository.dart';

class AttendanceState {
  const AttendanceState({
    this.data,
    this.error,
    this.punchError,
    this.busy = false,
  });
  final Attendance? data;
  final String? error;
  final String? punchError;
  final bool busy;
}

class AttendanceCubit extends Cubit<AttendanceState> {
  AttendanceCubit(this.repo, this.session) : super(const AttendanceState());
  final AttendanceRepository repo;
  final Session session;

  Future<void> load([String? month]) => _run(() => repo.fetch(session, month));

  Future<void> slide(Future<bool> Function(int accuracy) confirm) async {
    final data = state.data;
    if (data == null ||
        !data.enabled ||
        data.month != data.today.substring(0, 7)) {
      return;
    }
    await _run(() async {
      final position = await repo.locate();
      if (isClosed || !await confirm(position.accuracy.ceil()) || isClosed) {
        return data;
      }
      if (DateTime.now().difference(position.timestamp).abs() >
          const Duration(minutes: 1)) {
        throw StateError('Location expired. Slide again to get a fresh fix.');
      }
      return repo.punch(session, data, position);
    }, isPunch: true);
  }

  Future<void> _run(
    Future<Attendance> Function() operation, {
    bool isPunch = false,
  }) async {
    if (state.busy || isClosed) return;
    final previous = state.data;
    emit(AttendanceState(data: previous, busy: true));
    try {
      final next = await operation();
      if (!isClosed) emit(AttendanceState(data: next));
    } catch (e) {
      if (isClosed) return;
      final message = switch (e) {
        ApiException() => e.message,
        TimeoutException() =>
          'Location timed out. Move to an open area and try again.',
        StateError() => e.message,
        _ => 'Attendance unavailable. Please retry.',
      };
      emit(
        AttendanceState(
          data: previous,
          error: isPunch ? null : message,
          punchError: isPunch ? message : null,
        ),
      );
    }
  }
}
