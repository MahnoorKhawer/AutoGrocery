import 'package:get/get_navigation/src/routes/get_route.dart';
import 'package:grocer_ai/features/add_or_edit_profile_screen/add_or_edit_profile_screen_binding.dart';
import 'package:grocer_ai/features/add_or_edit_profile_screen/add_or_edit_profile_screen_view.dart';

import 'package:grocer_ai/features/change_language/change_language_binding.dart';
import 'package:grocer_ai/features/change_language/change_language_screen.dart';
import 'package:grocer_ai/features/dashboard/grocery/grocery_binding.dart';
import 'package:grocer_ai/features/dashboard/grocery/grocery_view.dart';
import 'package:grocer_ai/features/dashboard/main/dashboard_binding.dart';
import 'package:grocer_ai/features/dashboard/main/dashboard_view.dart';
import 'package:grocer_ai/features/dashboard/settings/settings_binding.dart';
import 'package:grocer_ai/features/dashboard/settings/settings_view.dart';
import 'package:grocer_ai/features/dashboard/summary/summary_binding.dart';
import 'package:grocer_ai/features/dashboard/summary/summary_view.dart';
import 'package:grocer_ai/features/dashboard/wishlist/wishlist_binding.dart';
import 'package:grocer_ai/features/dashboard/wishlist/wishlist_view.dart';
import 'package:grocer_ai/features/forgot_password_screen/forgot_password_screen_binding.dart';
import 'package:grocer_ai/features/forgot_password_screen/forgot_password_screen_view.dart';
import 'package:grocer_ai/features/get_started_screen/get_started_screen_binding.dart';
import 'package:grocer_ai/features/get_started_screen/get_started_screen_logic.dart';
import 'package:grocer_ai/features/get_started_screen/get_started_screen_view.dart';
import 'package:grocer_ai/features/dashboard/home/home_binding.dart';
import 'package:grocer_ai/features/dashboard/home/home_screens.dart';
import 'package:grocer_ai/features/introduction_screen/introduction_screen_binding.dart';
import 'package:grocer_ai/features/introduction_screen/introduction_screen_view.dart';
import 'package:grocer_ai/features/sign_in/sign_in_binding.dart';
import 'package:grocer_ai/features/sign_in/sign_in_screens.dart';
import 'package:grocer_ai/features/sign_up/sign_up_binding.dart';
import 'package:grocer_ai/features/sign_up/sign_up_view.dart';

import 'package:grocer_ai/features/splash/splash_binding.dart';
import 'package:grocer_ai/features/splash/splash_view.dart';

import '../features/monthly_list_confirmation/monthly_list_confirmation_binding.dart';
import '../features/monthly_list_confirmation/monthly_list_confirmation_view.dart';
import '../features/notification_settings/notification_setting_binding.dart';
import '../features/notification_settings/notification_settings_view.dart';
import '../features/notifications/notifications_binding.dart';
import '../features/notifications/notifications_view.dart';
import 'app_routes.dart';

class AppPages {
  static var list = [
    GetPage(
      name: AppRoutes.splash,
      page: () => const SplashView(),
      binding: SplashScreenBinding(),
    ),
    GetPage(
      name: AppRoutes.introduction,
      page: () => IntroductionScreenPage(),
      binding: IntroductionScreenBinding(),
    ),

    GetPage(
      name: AppRoutes.getStarted,
      page: () => GetStartedScreenPage(),
      binding: GetStartedScreenBinding(),
    ),

    GetPage(
      name: AppRoutes.changeLanguage,
      page: () => ChangeLanguageScreen(),
      binding: ChangeLanguageBinding(),
    ),

    GetPage(
      name: AppRoutes.signIn,
      page: () => SignInScreen(),
      binding: SignInBinding(),
    ),

    GetPage(
      name: AppRoutes.signUp,
      page: () => SignUpPage(),
      binding: SignUpBinding(),
    ),

    GetPage(
      name: AppRoutes.forgotPassword,
      page: () => ForgotPasswordScreenPage(),
      binding: ForgotPasswordScreenBinding(),
    ),

    GetPage(
      name: AppRoutes.addOrEditProfile,
      page: () => AddOrEditProfileScreenPage(),
      binding: AddOrEditProfileScreenBinding(),
    ),

    //Dashboard
    GetPage(
      name: AppRoutes.dashboard,
      page: () => DashboardView(),
      binding: DashboardBinding(),
    ),


    GetPage(
      name: AppRoutes.home,
      page: () => HomeScreen(),
      binding: HomeBinding(),
    ),
    GetPage(
      name: AppRoutes.grocery,
      page: () => GroceryView(),
      binding: GroceryBinding(),
    ),
    GetPage(
      name: AppRoutes.settings,
      page: () => SettingsView(),
      binding: SettingsBinding(),
    ),
    GetPage(
      name: AppRoutes.wishlist,
      page: () => WishlistView(),
      binding: WishlistBinding(),
    ),
    GetPage(
      name: AppRoutes.summary,
      page: () => SummaryView(),
      binding: SummaryBinding(),
    ),

    // Inside the list:
    GetPage(
      name: AppRoutes.monthlyListConfirmation,
      page: () => const MonthlyListConfirmationView(),
      binding: MonthlyListConfirmationBinding(),
    ),

    GetPage(
      name: AppRoutes.notificationSettings,
      page: () => const NotificationSettingsPage(),
      binding: NotificationSettingBinding(),
    ),

    GetPage(
      name: AppRoutes.notifications,
      page: () => const NotificationsPage(),
      binding: NotificationsBinding(),
    ),
  ];
}
