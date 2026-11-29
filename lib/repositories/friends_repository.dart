import '../models/app_user.dart';
import '../models/friend_request.dart';
import '../services/firestore_service.dart';

class FriendsRepository {
  final FirestoreService _firestoreService;

  FriendsRepository({FirestoreService? firestoreService})
      : _firestoreService = firestoreService ?? FirestoreService();

  Stream<List<String>> watchFriendIds(String uid) =>
      _firestoreService.watchFriendIds(uid);

  Future<List<String>> getFriendIdsOnce(String uid) =>
      _firestoreService.getFriendIdsOnce(uid);

  Future<List<AppUser>> getFriendsProfiles(List<String> friendIds) =>
      _firestoreService.getUsersByIds(friendIds);

  Future<List<AppUser>> getDiscoverableUsers(String currentUserId) =>
      _firestoreService.getAllUsersExcept(currentUserId);

  Stream<List<FriendRequest>> watchIncomingRequests(String uid) =>
      _firestoreService.watchIncomingRequests(uid);

  Stream<List<FriendRequest>> watchOutgoingRequests(String uid) =>
      _firestoreService.watchOutgoingRequests(uid);

  Future<void> sendFriendRequest({
    required String demandeurId,
    required String receveurId,
  }) =>
      _firestoreService.sendFriendRequest(
        demandeurId: demandeurId,
        receveurId: receveurId,
      );

  Future<void> acceptFriendRequest(FriendRequest request) =>
      _firestoreService.acceptFriendRequest(request);

  Future<void> declineFriendRequest(String requestId) =>
      _firestoreService.declineFriendRequest(requestId);
}