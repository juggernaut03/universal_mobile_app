// lib/domain/usecases/auth/delete_account.dart

import '../../../core/result/result.dart';
import '../../../core/usecase/usecase.dart';
import '../../repositories/i_auth_repository.dart';

/// Permanently deletes the signed-in user's account and personal data.
final class DeleteAccount extends UseCase<void, NoParams> {
  final IAuthRepository _repository;

  const DeleteAccount(this._repository);

  @override
  Future<Result<void>> call(NoParams params) => _repository.deleteAccount();
}
