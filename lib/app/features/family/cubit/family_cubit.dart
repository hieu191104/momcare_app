import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import '../../../../data/repositories/family_repository_impl.dart';
import '../../../../data/models/family_models.dart';

// ── States ───────────────────────────────────────────────────

abstract class FamilyState extends Equatable {
  const FamilyState();

  @override
  List<Object?> get props => [];
}

class FamilyInitial extends FamilyState {
  const FamilyInitial();
}

class FamilyLoading extends FamilyState {
  const FamilyLoading();
}

class FamilyGrantsLoaded extends FamilyState {
  final List<FamilyGrantModel> grants;
  final FamilyGrantModel? newlyCreatedGrant;

  const FamilyGrantsLoaded({
    required this.grants,
    this.newlyCreatedGrant,
  });

  @override
  List<Object?> get props => [grants, newlyCreatedGrant];
}

class FamilyError extends FamilyState {
  final String message;
  const FamilyError(this.message);

  @override
  List<Object?> get props => [message];
}

// ── Cubit ────────────────────────────────────────────────────

class FamilyCubit extends Cubit<FamilyState> {
  final FamilyRepositoryImpl _familyRepository;

  FamilyCubit(this._familyRepository) : super(const FamilyInitial());

  Future<void> loadGrants() async {
    emit(const FamilyLoading());
    try {
      final grants = await _familyRepository.getGrants();
      emit(FamilyGrantsLoaded(grants: grants));
    } catch (e) {
      emit(FamilyError(e.toString().replaceAll('Exception: ', '')));
    }
  }

  Future<void> createGrant({
    required String displayName,
    required String relationship,
    required bool canViewMood,
    required bool canViewAppointments,
    required bool canViewBabyTracking,
    required bool canViewPostpartumHealth,
  }) async {
    emit(const FamilyLoading());
    try {
      final newGrant = await _familyRepository.createGrant(
        displayName: displayName,
        relationship: relationship,
        canViewMood: canViewMood,
        canViewAppointments: canViewAppointments,
        canViewBabyTracking: canViewBabyTracking,
        canViewPostpartumHealth: canViewPostpartumHealth,
      );
      final updatedGrants = await _familyRepository.getGrants();
      emit(FamilyGrantsLoaded(grants: updatedGrants, newlyCreatedGrant: newGrant));
    } catch (e) {
      emit(FamilyError(e.toString().replaceAll('Exception: ', '')));
    }
  }

  Future<void> revokeGrant(String id) async {
    emit(const FamilyLoading());
    try {
      await _familyRepository.revokeGrant(id);
      final updatedGrants = await _familyRepository.getGrants();
      emit(FamilyGrantsLoaded(grants: updatedGrants));
    } catch (e) {
      emit(FamilyError(e.toString().replaceAll('Exception: ', '')));
    }
  }

  Future<void> updateGrant({
    required String id,
    required String displayName,
    required String relationship,
    required bool canViewMood,
    required bool canViewAppointments,
    required bool canViewBabyTracking,
    required bool canViewPostpartumHealth,
  }) async {
    emit(const FamilyLoading());
    try {
      await _familyRepository.updateGrant(
        id: id,
        displayName: displayName,
        relationship: relationship,
        canViewMood: canViewMood,
        canViewAppointments: canViewAppointments,
        canViewBabyTracking: canViewBabyTracking,
        canViewPostpartumHealth: canViewPostpartumHealth,
      );
      final updatedGrants = await _familyRepository.getGrants();
      emit(FamilyGrantsLoaded(grants: updatedGrants));
    } catch (e) {
      emit(FamilyError(e.toString().replaceAll('Exception: ', '')));
    }
  }

  void clearNewlyCreatedGrant() {
    if (state is FamilyGrantsLoaded) {
      final currentState = state as FamilyGrantsLoaded;
      emit(FamilyGrantsLoaded(grants: currentState.grants, newlyCreatedGrant: null));
    }
  }
}
