import 'package:flutter/foundation.dart';
import 'dart:io' show Platform;

/// API Configuration — Thay doi BASE_URL theo moi truong chay
abstract class ApiConstants {
  // ======================================================
  // Tự động nhận diện thiết bị để dùng đúng localhost hoặc 10.0.2.2
  // ======================================================
  static String get baseUrl {
    if (kIsWeb) {
      return 'https://momcare.icu/api';
      // return 'http://localhost:5017/api';
    }

    if (Platform.isAndroid) {
      return 'https://momcare.icu/api';
      // return 'http://10.0.2.2:5017/api';
    }

    return 'https://momcare.icu/api';
    // return 'http://localhost:5017/api';
  }

  // ── Authentication ──────────────────────────────────────
  static const String login = '/Authentication/login';
  static const String googleLogin = '/Authentication/google';
  static const String register = '/Authentication/register';
  static const String logout = '/Authentication/logout';
  static const String logoutAll = '/Authentication/logout-all';
  static const String refreshToken = '/Authentication/refresh-token';
  static const String forgotPassword = '/Authentication/forgot-password';
  static const String resetPassword = '/Authentication/reset-password';
  static const String changePassword = '/Authentication/change-password';

  // ── Onboarding ──────────────────────────────────────────
  static const String onboardingMe = '/onboarding/me';
  static const String onboarding = '/onboarding';

  // ── Baby Tracking ────────────────────────────────────────
  // {babyId} se duoc replace khi goi
  static String feedings(String babyId) => '/babies/$babyId/feedings';
  static String feedingDelete(String babyId, String feedingId) =>
      '/babies/$babyId/feedings/$feedingId';

  static String sleep(String babyId) => '/babies/$babyId/sleep';
  static String sleepUpdate(String babyId, String sleepId) =>
      '/babies/$babyId/sleep/$sleepId';
  static String sleepDelete(String babyId, String sleepId) =>
      '/babies/$babyId/sleep/$sleepId';

  static String solidFoods(String babyId) => '/babies/$babyId/solid-foods';
  static String solidFoodDelete(String babyId, String solidFoodId) =>
      '/babies/$babyId/solid-foods/$solidFoodId';


  static String weights(String babyId) => '/babies/$babyId/weights';
  static String weightDelete(String babyId, String weightId) =>
      '/babies/$babyId/weights/$weightId';

  static String dailySummary(String babyId) => '/babies/$babyId/summary';
  static String dailySummaryList(String babyId) => '/babies/$babyId/summary/list';
  static String evaluateDailySummaryNow(String babyId) => '/babies/$babyId/summary/evaluate-now';

  // ── Subscription ───────────────────────────────────────────
  static const String subscriptionStatus = '/subscriptions/my-status';
  static const String subscriptionUpgrade = '/subscriptions/upgrade';
  static const String paymentCreate = '/payments/create';
  static String paymentStatus(String orderCode) => '/payments/status/$orderCode';
  static const String promoCodeRedeem = '/promo-codes/redeem';

  // ── Knowledge ────────────────────────────────────────────
  static const String knowledgeCategories = '/knowledge/categories';
  static String knowledgeSubCategories(String categoryId) =>
      '/knowledge/categories/$categoryId/subcategories';
  static String knowledgeBySubCategory(String subCategoryId) =>
      '/knowledge/subcategory/$subCategoryId';
  static String knowledgeById(String id) => '/knowledge/$id';
  static const String knowledgeSearch = '/knowledge/search';
  static String knowledgeLike(String id) => '/knowledge/$id/like';
  static String knowledgeComments(String id) => '/knowledge/$id/comments';

  // ── Pregnancy ───────────────────────────────────────────
  static const String pregnancyStatus = '/pregnancy/status';
  static const String pregnancyAppointments = '/pregnancy/appointments';
  static String pregnancyCompleteAppointment(String id) =>
      '/pregnancy/appointments/$id/complete';

  // ── Custom Appointments ──────────────────────────────────
  static const String appointments = '/appointments';
  static String appointmentById(String id) => '/appointments/$id';
  static String completeAppointment(String id) => '/appointments/$id/complete';

  // ── Profile ─────────────────────────────────────────────
  static const String profile = '/profile';

  // ── Family Access ──────────────────────────────────────────
  static const String familyGrants = '/family-access/grants';
  static String familyGrantRevoke(String id) => '/family-access/grants/$id';
  static String familyGrantUpdate(String id) => '/family-access/grants/$id';
  static const String familyLogin = '/family-access/login';
  static const String familyMoodAnalysis = '/family/me/mood/analysis';
  static const String familyReminders = '/family/me/reminders';
  static const String familyBabySummary = '/family/me/baby-summary';
  static const String familyPostpartumHealth = '/family/me/postpartum-health';
  static const String familySelfRevoke = '/family-access/my-link';
  static const String familyConnectedGrants = '/family/connected/grants';
  static String familyTokenForGrant(String grantId) => '/family-access/token/$grantId';

  // ── Mom Health ──────────────────────────────────────────
  static String momHealth(String motherId) => '/MomHealth/mother/$motherId';
  static String momHealthById(String id, String motherId) => '/MomHealth/$id/mother/$motherId';
  static String momHealthSummary(String motherId) => '/MomHealth/summary/mother/$motherId';

  // ── Mental Health ────────────────────────────────────────
  static const String mentalHealth = '/MentalHealth';
  static const String mentalHealthHistory = '/MentalHealth/history';
  static const String mentalHealthAnalysis = '/MentalHealth/analysis';

  // ── Notifications ─────────────────────────────────────────
  static const String notifications = '/notifications';
  static const String notificationsUnreadCount = '/notifications/unread-count';
  static const String notificationsReadAll = '/notifications/read-all';
  static String notificationMarkRead(String id) => '/notifications/$id/read';

  // ── Community ──────────────────────────────────────────────
  static const String communityFeed = '/community/feed';
  static const String communityPosts = '/community/posts';
  static String communityPostLike(String id) => '/community/posts/$id/like';
  static String communityPostComments(String id) => '/community/posts/$id/comments';
  static String communityPostDelete(String id) => '/community/posts/$id';
  static const String communitySearch = '/community/search';
  static String communityPostUpdate(String id) => '/community/posts/$id';
  static String communityCommentUpdate(String id) => '/community/comments/$id';
  static String communityCommentDelete(String id) => '/community/comments/$id';

  // ── Chat ───────────────────────────────────────────────────
  static const String chatConversations = '/chat/conversations';
  static const String chatbotAsk = '/chatbot/ask';
  static String chatMessages(String id) => '/chat/conversations/$id/messages';
  static String chatMarkRead(String id) => '/chat/conversations/$id/read';
  static const String chatUserSearch = '/chat/users/search';
  static String chatMessageEdit(String id) => '/chat/messages/$id';
  static String chatMessageRecall(String id) => '/chat/messages/$id';

  // SignalR Hub URL
  static String get chatHubUrl {
    if (kIsWeb) {
      // return 'https://localhost:7269/hubs/chat'; // Local Development (Non-Docker)
      // return 'http://localhost:5017/hubs/chat';    // Docker Compose
      return 'https://momcare.icu/hubs/chat';    // Docker Compose
    }
    if (Platform.isAndroid) {
      // return 'https://10.0.2.2:7269/hubs/chat'; // Local Development (Non-Docker)
      // return 'http://10.0.2.2:5017/hubs/chat';    // Docker Compose
      return 'https://momcare.icu/hubs/chat';    // Docker Compose
    }
    return 'https://momcare.icu/hubs/chat';
  }

  // ── AI Agent ───────────────────────────────────────────────
  static const String aiAgentChat = '/ai-agent/chat';
  static const String aiAgentConfirmAction = '/ai-agent/confirm-action';
}
