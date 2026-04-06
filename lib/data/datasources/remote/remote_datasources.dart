import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:cloudinary_public/cloudinary_public.dart';
import 'package:uuid/uuid.dart';
import '../../../core/errors/failures.dart';
import '../../models/models.dart';

const _uuid = Uuid();

// ── Firebase Auth DataSource ──────────────────────────────────────────────────
abstract class AuthRemoteDataSource {
  Stream<User?> get authStateChanges;
  Future<UserModel> loginWithEmail(
      {required String email, required String password});
  Future<UserModel> signupWithEmail(
      {required String name, required String email, required String password});
  Future<UserModel> signInWithGoogle();
  Future<void> sendPasswordResetEmail(String email);
  Future<void> logout();
  Future<UserModel?> getCurrentUser();
  Future<UserModel> updateProfile({String? name, File? photoFile});
}

class AuthRemoteDataSourceImpl implements AuthRemoteDataSource {
  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;
  final GoogleSignIn _googleSignIn;

  AuthRemoteDataSourceImpl({
    required FirebaseAuth auth,
    required FirebaseFirestore firestore,
    required GoogleSignIn googleSignIn,
  })  : _auth = auth,
        _firestore = firestore,
        _googleSignIn = googleSignIn;

  @override
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  @override
  Future<UserModel> loginWithEmail(
      {required String email, required String password}) async {
    try {
      final credential = await _auth.signInWithEmailAndPassword(
          email: email, password: password);
      return await _getOrCreateUserDoc(credential.user!);
    } on FirebaseAuthException catch (e) {
      throw AuthException(_mapAuthError(e.code));
    }
  }

  @override
  Future<UserModel> signupWithEmail(
      {required String name,
        required String email,
        required String password}) async {
    try {
      final credential = await _auth.createUserWithEmailAndPassword(
          email: email, password: password);
      await credential.user!.updateDisplayName(name);
      final model = UserModel.fromFirebaseUser(
          uid: credential.user!.uid,
          name: name,
          email: email,
          photoUrl: null);
      await _firestore
          .collection('users')
          .doc(credential.user!.uid)
          .set(model.toFirestore());
      return model;
    } on FirebaseAuthException catch (e) {
      throw AuthException(_mapAuthError(e.code));
    }
  }

  @override
  Future<UserModel> signInWithGoogle() async {
    try {
      final googleUser = await _googleSignIn.authenticate();
      final googleAuth = googleUser.authentication;
      final credential = GoogleAuthProvider.credential(
        // accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );
      final userCredential = await _auth.signInWithCredential(credential);
      return await _getOrCreateUserDoc(userCredential.user!);
    } on FirebaseAuthException catch (e) {
      throw AuthException(_mapAuthError(e.code));
    } catch (e) {
      throw AuthException('Google sign-in failed: $e');
    }
  }

  @override
  Future<void> sendPasswordResetEmail(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email);
    } on FirebaseAuthException catch (e) {
      throw AuthException(_mapAuthError(e.code));
    }
  }

  @override
  Future<void> logout() async {
    await _googleSignIn.signOut();
    await _auth.signOut();
  }

  @override
  Future<UserModel?> getCurrentUser() async {
    final user = _auth.currentUser;
    if (user == null) return null;
    return await _getOrCreateUserDoc(user);
  }

  @override
  Future<UserModel> updateProfile({String? name, File? photoFile}) async {
    try {
      final user = _auth.currentUser!;
      if (name != null) await user.updateDisplayName(name);
      await _firestore.collection('users').doc(user.uid).update({
        if (name != null) 'name': name,
      });
      return UserModel.fromFirebaseUser(
        uid: user.uid,
        name: name ?? user.displayName ?? '',
        email: user.email ?? '',
        photoUrl: user.photoURL,
      );
    } catch (e) {
      throw AuthException('Failed to update profile');
    }
  }

  Future<UserModel> _getOrCreateUserDoc(User user) async {
    final docRef = _firestore.collection('users').doc(user.uid);
    final doc = await docRef.get();
    if (!doc.exists) {
      final model = UserModel.fromFirebaseUser(
        uid: user.uid,
        name: user.displayName ?? user.email?.split('@').first ?? 'User',
        email: user.email ?? '',
        photoUrl: user.photoURL,
      );
      await docRef.set(model.toFirestore());
      return model;
    }
    return UserModel.fromFirestore(doc);
  }

  String _mapAuthError(String code) {
    switch (code) {
      case 'user-not-found':
        return 'No account found with this email';
      case 'wrong-password':
        return 'Incorrect password';
      case 'email-already-in-use':
        return 'An account already exists with this email';
      case 'invalid-email':
        return 'Please enter a valid email address';
      case 'weak-password':
        return 'Password must be at least 6 characters';
      case 'too-many-requests':
        return 'Too many attempts. Please try again later';
      case 'user-disabled':
        return 'This account has been disabled';
      default:
        return 'Authentication failed. Please try again';
    }
  }
}

// ── Firestore Document DataSource ─────────────────────────────────────────────
abstract class DocumentRemoteDataSource {
  Stream<List<DocumentModel>> watchDocuments(String userId);
  Future<DocumentModel> getDocument(
      {required String userId, required String documentId});
  Future<DocumentModel> saveDocument(
      {required String userId, required DocumentModel document});
  Future<void> updateDocument(
      {required String userId, required DocumentModel document});
  Future<void> deleteDocument(
      {required String userId, required String documentId});
  Future<List<DocumentModel>> getDocuments(String userId);
}

class DocumentRemoteDataSourceImpl implements DocumentRemoteDataSource {
  final FirebaseFirestore _firestore;
  DocumentRemoteDataSourceImpl({required FirebaseFirestore firestore})
      : _firestore = firestore;

  CollectionReference<Map<String, dynamic>> _docsRef(String userId) =>
      _firestore.collection('users').doc(userId).collection('documents');

  @override
  Stream<List<DocumentModel>> watchDocuments(String userId) {
    return _docsRef(userId)
        .orderBy('uploadedAt', descending: true)
        .snapshots()
        .map((s) => s.docs.map((d) => DocumentModel.fromFirestore(d)).toList());
  }

  @override
  Future<DocumentModel> getDocument(
      {required String userId, required String documentId}) async {
    final doc = await _docsRef(userId).doc(documentId).get();
    if (!doc.exists) throw const DocumentException('Document not found');
    return DocumentModel.fromFirestore(doc);
  }

  @override
  Future<List<DocumentModel>> getDocuments(String userId) async {
    final snap = await _docsRef(userId)
        .orderBy('uploadedAt', descending: true)
        .get();
    return snap.docs.map((d) => DocumentModel.fromFirestore(d)).toList();
  }

  @override
  Future<DocumentModel> saveDocument(
      {required String userId, required DocumentModel document}) async {
    await _docsRef(userId).doc(document.id).set(document.toFirestore());
    return document;
  }

  @override
  Future<void> updateDocument(
      {required String userId, required DocumentModel document}) async {
    await _docsRef(userId).doc(document.id).update(document.toFirestore());
  }

  @override
  Future<void> deleteDocument(
      {required String userId, required String documentId}) async {
    await _docsRef(userId).doc(documentId).delete();
  }
}

// ── Cloudinary DataSource ─────────────────────────────────────────────────────
abstract class CloudinaryDataSource {
  bool get isInitialized;
  Future<CloudinaryUploadResult> uploadFile({
    required File file,
    required String folder,
    required String publicId,
  });
  Future<void> deleteFile(String publicId);
}

class CloudinaryDataSourceImpl implements CloudinaryDataSource {
  CloudinaryPublic? _cloudinary;

  void initialize({required String cloudName, required String uploadPreset}) {
    _cloudinary = CloudinaryPublic(cloudName, uploadPreset, cache: false);
  }

  @override
  bool get isInitialized => _cloudinary != null;

  @override
  Future<CloudinaryUploadResult> uploadFile({
    required File file,
    required String folder,
    required String publicId,
  }) async {
    if (_cloudinary == null) {
      throw const StorageException('Cloudinary not initialized');
    }
    try {
      final response = await _cloudinary!.uploadFile(
        CloudinaryFile.fromFile(
          file.path,
          folder: folder,
          publicId: publicId,
          resourceType: CloudinaryResourceType.Auto,
        ),
      );
      return CloudinaryUploadResult(
        publicId: response.publicId,
        secureUrl: response.secureUrl,
        fileSize: await file.length(),
      );
    } catch (e) {
      throw StorageException('Upload failed: $e');
    }
  }

  @override
  Future<void> deleteFile(String publicId) async {
    // Unsigned preset cannot delete — Firestore ref is removed instead
  }
}

class CloudinaryUploadResult {
  final String publicId;
  final String secureUrl;
  final int fileSize;

  const CloudinaryUploadResult({
    required this.publicId,
    required this.secureUrl,
    required this.fileSize,
  });
}

// ── Config DataSource ─────────────────────────────────────────────────────────
abstract class ConfigRemoteDataSource {
  Future<AppConfigModel> getAppConfig();
}

class ConfigRemoteDataSourceImpl implements ConfigRemoteDataSource {
  final FirebaseFirestore _firestore;
  AppConfigModel? _cached;

  ConfigRemoteDataSourceImpl({required FirebaseFirestore firestore})
      : _firestore = firestore;

  @override
  Future<AppConfigModel> getAppConfig() async {
    if (_cached != null) return _cached!;
    try {
      final geminiDoc =
      await _firestore.collection('app_config').doc('gemini').get();
      final cloudinaryDoc =
      await _firestore.collection('app_config').doc('cloudinary').get();
      if (!geminiDoc.exists || !cloudinaryDoc.exists) {
        throw const ServerException('App config not found in Firestore');
      }
      _cached = AppConfigModel.fromFirestore(
        geminiData: geminiDoc.data()!,
        cloudinaryData: cloudinaryDoc.data()!,
      );
      return _cached!;
    } catch (e) {
      throw ServerException('Failed to load config: $e');
    }
  }
}

// ── Tag DataSource ────────────────────────────────────────────────────────────
abstract class TagRemoteDataSource {
  Stream<List<TagModel>> watchTags(String userId);
  Future<TagModel> createTag({required String userId, required TagModel tag});
  Future<void> deleteTag({required String userId, required String tagId});
}

class TagRemoteDataSourceImpl implements TagRemoteDataSource {
  final FirebaseFirestore _firestore;
  TagRemoteDataSourceImpl({required FirebaseFirestore firestore})
      : _firestore = firestore;

  CollectionReference<Map<String, dynamic>> _tagsRef(String userId) =>
      _firestore.collection('users').doc(userId).collection('tags');

  @override
  Stream<List<TagModel>> watchTags(String userId) {
    return _tagsRef(userId)
        .snapshots()
        .map((s) => s.docs.map((d) => TagModel.fromFirestore(d)).toList());
  }

  @override
  Future<TagModel> createTag(
      {required String userId, required TagModel tag}) async {
    await _tagsRef(userId).doc(tag.id).set(tag.toFirestore());
    return tag;
  }

  @override
  Future<void> deleteTag(
      {required String userId, required String tagId}) async {
    await _tagsRef(userId).doc(tagId).delete();
  }
}

// ── Chat DataSource ───────────────────────────────────────────────────────────
abstract class ChatRemoteDataSource {
  Future<Map<String, dynamic>?> getChatSession(
      {required String userId, required String documentId});
  Future<void> saveChatSession(
      {required String userId, required Map<String, dynamic> session});
  Future<void> saveMessage(
      {required String userId,
        required String chatId,
        required ChatMessageModel message});
  Future<List<ChatMessageModel>> getMessages(
      {required String userId, required String chatId});
  Future<void> clearMessages({required String userId, required String chatId});
}

class ChatRemoteDataSourceImpl implements ChatRemoteDataSource {
  final FirebaseFirestore _firestore;
  ChatRemoteDataSourceImpl({required FirebaseFirestore firestore})
      : _firestore = firestore;

  @override
  Future<Map<String, dynamic>?> getChatSession(
      {required String userId, required String documentId}) async {
    final q = await _firestore
        .collection('users')
        .doc(userId)
        .collection('chats')
        .where('documentId', isEqualTo: documentId)
        .limit(1)
        .get();
    if (q.docs.isEmpty) return null;
    return {'id': q.docs.first.id, ...q.docs.first.data()};
  }

  @override
  Future<void> saveChatSession(
      {required String userId,
        required Map<String, dynamic> session}) async {
    final id = session['id'] as String;
    final data = Map<String, dynamic>.from(session)..remove('id');
    await _firestore
        .collection('users')
        .doc(userId)
        .collection('chats')
        .doc(id)
        .set(data);
  }

  @override
  Future<void> saveMessage(
      {required String userId,
        required String chatId,
        required ChatMessageModel message}) async {
    await _firestore
        .collection('users')
        .doc(userId)
        .collection('chats')
        .doc(chatId)
        .collection('messages')
        .doc(message.id)
        .set(message.toFirestore());
  }

  @override
  Future<List<ChatMessageModel>> getMessages(
      {required String userId, required String chatId}) async {
    final snap = await _firestore
        .collection('users')
        .doc(userId)
        .collection('chats')
        .doc(chatId)
        .collection('messages')
        .orderBy('timestamp')
        .get();
    return snap.docs.map((d) => ChatMessageModel.fromFirestore(d)).toList();
  }

  @override
  Future<void> clearMessages(
      {required String userId, required String chatId}) async {
    final batch = _firestore.batch();
    final msgs = await _firestore
        .collection('users')
        .doc(userId)
        .collection('chats')
        .doc(chatId)
        .collection('messages')
        .get();
    for (final doc in msgs.docs) {
      batch.delete(doc.reference);
    }
    await batch.commit();
  }
}