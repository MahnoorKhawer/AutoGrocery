import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:grocer_ai/Widgets/common_text.dart';

import 'package:grocer_ai/generated/assets.dart';
//import 'package:grocer_ai/google_ads/custom_ad.dart';

import 'package:grocer_ai/features/dashboard/home/home_controller.dart';
import 'package:grocer_ai/routes/app_routes.dart';
import 'package:grocer_ai/utils/color.dart';

import 'package:grocer_ai/utils/constant.dart';
import 'package:grocer_ai/utils/sizer_utils.dart';
import 'package:intl/intl.dart';

import '../../../Widgets/dashboard_appbar.dart';
import '../main/dashboard_logic.dart';

class HomeScreen extends StatelessWidget {
  HomeScreen({super.key});

  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  @override
  Widget build(BuildContext context) {

    return GetBuilder<HomeController>(
      id: Constant.idHome,
      builder: (logic) {
        return Scaffold(
          key: _scaffoldKey,
          backgroundColor: Get.theme.colorScheme.onBackground,
          appBar: DashboardAppBar(
            userName: logic.userData?.name ?? 'Guest',
            userImage: '',
            actions: [
              // **ADD NOTIFICATION BELL ICON**
              GetBuilder<HomeController>(
                id: 'notificationBadge',
                builder: (logic) {
                  return Stack(
                    children: [
                      IconButton(
                        icon: Icon(
                          Icons.notifications_outlined,
                          color: AppColor.white,
                        ),
                        onPressed: () {
                          Get.toNamed(AppRoutes.notifications);
                        },
                      ),
                      if (logic.unreadNotificationCount > 0)
                        Positioned(
                          right: 8,
                          top: 8,
                          child: Container(
                            padding: const EdgeInsets.all(4),
                            decoration: const BoxDecoration(
                              color: Colors.red,
                              shape: BoxShape.circle,
                            ),
                            constraints: const BoxConstraints(
                              minWidth: 16,
                              minHeight: 16,
                            ),
                            child: Text(
                              '${logic.unreadNotificationCount}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),
            ],
          ),
          body: SafeArea(
            child: RefreshIndicator(
              onRefresh: () async => logic.refreshSummaryData(),
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(20.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Welcome Section
                    _buildWelcomeSection(logic),

                    SizedBox(height: AppSizes.height_3),

                    // Quick Summary Cards
                    _buildQuickSummary(logic),
                    SizedBox(height: AppSizes.height_2),
                    // Add this after the existing summary cards in _buildMonthlySummaryCards()
                    if (logic.hasExpensePrediction)
                      Container(
                        padding: EdgeInsets.all(AppSizes.width_4),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              Colors.purple.shade400,
                              Colors.deepPurple.shade600,
                            ],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.purple.withOpacity(0.3),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withOpacity(0.2),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: const Icon(
                                    Icons.insights,
                                    color: Colors.white,
                                    size: 24,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'Predicted Expense',
                                        style: TextStyle(
                                          color: Colors.white70,
                                          fontSize: 14,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        'PKR ${logic.predictedMonthlyExpense.toStringAsFixed(0)}',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 24,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Row(
                                children: const [
                                  Icon(
                                    Icons.info_outline,
                                    color: Colors.white70,
                                    size: 16,
                                  ),
                                  SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      'Based on your last 3 months of spending',
                                      style: TextStyle(
                                        color: Colors.white70,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    SizedBox(height: AppSizes.height_2),
                    // Affordable Wishlist Items
                    if (logic.affordableWishlistItems.isNotEmpty) ...[
                      SizedBox(height: AppSizes.height_2),
                      _buildAffordableWishlistSection(logic),
                      SizedBox(height: AppSizes.height_2),
                    ],
                    SizedBox(height: AppSizes.height_2),
                    // Quick Actions
                    _buildQuickActions(logic),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildWelcomeSection(HomeController logic) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(AppSizes.width_4),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Get.theme.colorScheme.primary.withOpacity(0.9),
            Get.theme.colorScheme.primary.withOpacity(0.3),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Good ${_getGreeting()}!',
            style: Get.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w600,
              color: AppColor.white,
            ),
          ),
          SizedBox(height: AppSizes.height_1),
          Text(
            'Welcome back, ${logic.userData?.name ?? 'Guest'}',
            style: Get.textTheme.bodyLarge?.copyWith(
              color: AppColor.white.withOpacity(0.7),
            ),
          ),
          SizedBox(height: AppSizes.height_2),
          Text(
            'Here\'s your financial overview for ${DateFormat('MMMM yyyy').format(DateTime.now())}',
            style: Get.textTheme.bodyMedium?.copyWith(
              color: AppColor.white.withOpacity(0.6),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickSummary(HomeController logic) {
    if (logic.isLoadingSummary) {
      return _buildLoadingSummaryCards();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Monthly Overview',
          style: Get.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.bold,
            color: Get.theme.colorScheme.primary,
          ),
        ),
        SizedBox(height: AppSizes.height_2),
        Row(
          children: [
            Expanded(
              child: _buildSummaryCard(
                'Income',
                logic.getFormattedCurrency(logic.currentMonthIncome),
                Icons.trending_up,
                Colors.green,
                () => logic.navigateToSummary(),
              ),
            ),
            SizedBox(width: AppSizes.width_2),
            Expanded(
              child: _buildSummaryCard(
                'Spending',
                logic.getFormattedCurrency(logic.currentMonthSpending),
                Icons.shopping_cart,
                Colors.orange,
                () => logic.navigateToSummary(),
              ),
            ),
          ],
        ),
        SizedBox(height: AppSizes.height_2),
        _buildSummaryCard(
          'Available Savings',
          logic.getFormattedCurrency(logic.currentMonthSavings),
          Icons.savings,
          logic.currentMonthSavings >= 0 ? Colors.blue : Colors.red,
          () => logic.navigateToSummary(),
          isFullWidth: true,
        ),
      ],
    );
  }

  Widget _buildSummaryCard(
    String title,
    String amount,
    IconData icon,
    Color color,
    VoidCallback onTap, {
    bool isFullWidth = false,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.all(AppSizes.width_4),
        decoration: BoxDecoration(
          color: AppColor.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Get.theme.shadowColor.withOpacity(0.1),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(icon, color: color, size: 20),
                ),
                const Spacer(),
                Icon(
                  Icons.arrow_forward_ios,
                  size: 14,
                  color: Get.theme.colorScheme.primary.withOpacity(0.8),
                ),
              ],
            ),
            SizedBox(height: AppSizes.height_2),
            Text(
              title,
              style: Get.textTheme.bodyMedium?.copyWith(
                color: Get.theme.colorScheme.primary.withOpacity(0.7),
              ),
            ),
            SizedBox(height: AppSizes.height_1),
            Text(
              amount,
              style: Get.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: Get.theme.colorScheme.primary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLoadingSummaryCards() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Monthly Overview',
          style: Get.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.bold,
            color: Get.theme.colorScheme.primary,
          ),
        ),
        SizedBox(height: AppSizes.height_2),
        Row(
          children: [
            Expanded(child: _buildLoadingCard()),
            SizedBox(width: AppSizes.width_2),
            Expanded(child: _buildLoadingCard()),
          ],
        ),
        SizedBox(height: AppSizes.height_2),
        _buildLoadingCard(),
      ],
    );
  }

  Widget _buildLoadingCard() {
    return Container(
      height: 100,
      padding: EdgeInsets.all(AppSizes.width_4),
      decoration: BoxDecoration(
        color: Get.theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Get.theme.shadowColor.withOpacity(0.1),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            // width: 40,
            // height: 40,
            decoration: BoxDecoration(
              color: Get.theme.colorScheme.primary.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
          ),
          const Spacer(),
          Container(
            // width: double.infinity,
            // height: 12,
            decoration: BoxDecoration(
              color: Get.theme.colorScheme.primary.withOpacity(0.1),
              borderRadius: BorderRadius.circular(6),
            ),
          ),
          SizedBox(height: AppSizes.height_1),
          Container(
            // width: 80,
            // height: 16,
            decoration: BoxDecoration(
              color: Get.theme.colorScheme.onSurface.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAffordableWishlistSection(HomeController logic) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'You Can Afford',
              style: Get.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
                color: Get.theme.colorScheme.onSurface,
              ),
            ),
            TextButton(
              onPressed: () {
                // Navigate to full wishlist
                Get.find<DashboardLogic>().changeTab(
                  2,
                ); // Assuming wishlist is at index 2
              },
              child: Text('View All'),
            ),
          ],
        ),
        SizedBox(height: AppSizes.height_2),
        SizedBox(
          height: 120,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: logic.affordableWishlistItems.length,
            itemBuilder: (context, index) {
              final item = logic.affordableWishlistItems[index];
              return Container(
                width: 200,
                margin: EdgeInsets.only(
                  right: index == logic.affordableWishlistItems.length - 1
                      ? 0
                      : 12,
                ),
                padding: EdgeInsets.all(AppSizes.width_3),
                decoration: BoxDecoration(
                  color: AppColor.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: Colors.green.withOpacity(0.3),
                    width: 1,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Get.theme.shadowColor.withOpacity(0.1),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: Colors.green.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Icon(
                            Icons.check_circle,
                            color: Colors.green,
                            size: 16,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          logic.getFormattedCurrency(
                            double.tryParse(item.cost) ?? 0.0,
                          ),
                          style: Get.textTheme.bodySmall?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: Colors.green,
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: AppSizes.height_2),
                    Text(
                      item.name,
                      style: Get.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: AppColor.black,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const Spacer(),
                    InkWell(
                      onTap: () {
                        Get.find<DashboardLogic>().changeTab(2);
                      },
                      child: Text(
                        'Tap to fulfill',
                        style: Get.textTheme.bodySmall?.copyWith(
                          color: AppColor.gray,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildQuickActions(HomeController logic) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Quick Actions',
          style: Get.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.bold,
            color: Get.theme.colorScheme.primary,
          ),
        ),
        SizedBox(height: AppSizes.height_2),
        Row(
          children: [
            Expanded(
              child: _buildActionCard(
                'Add Grocery',
                'Track new purchase',
                Icons.add_shopping_cart,
                Colors.blue,
                () {
                  // Navigate to add grocery screen
                  Get.toNamed(AppRoutes.grocery);
                },
              ),
            ),
            SizedBox(width: AppSizes.width_2),
            Expanded(
              child: _buildActionCard(
                'Add Wishlist',
                'Save for later',
                Icons.favorite_border,
                Colors.purple,
                () {
                  // Navigate to add wishlist screen
                  Get.toNamed(AppRoutes.wishlist);
                },
              ),
            ),
          ],
        ),
        SizedBox(height: AppSizes.height_2),
        Row(
          children: [
            Expanded(
              child: _buildActionCard(
                'View Reports',
                'Analyze spending',
                Icons.analytics,
                Colors.orange,
                () {
                  Get.find<DashboardLogic>().changeTab(3);
                },
              ),
            ),

            //TODO:Add a navigation to set up your income / budget
            // SizedBox(width: AppSizes.width_2),
            // Expanded(
            //   child: _buildActionCard(
            //     'Set Budget',
            //     'Plan your month',
            //     Icons.account_balance_wallet,
            //     Colors.green,
            //         () {
            //       // Navigate to budget setting screen
            //       Get.toNamed('/set-budget');
            //     },
            //   ),
            // ),
          ],
        ),
      ],
    );
  }

  Widget _buildActionCard(
    String title,
    String subtitle,
    IconData icon,
    Color color,
    VoidCallback onTap,
  ) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.all(AppSizes.width_4),
        decoration: BoxDecoration(
          color: AppColor.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Get.theme.shadowColor.withOpacity(0.1),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: color, size: 24),
            ),
            SizedBox(height: AppSizes.height_2),
            Text(
              title,
              style: Get.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: Get.theme.colorScheme.primary,
              ),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: AppSizes.height_1),
            Text(
              subtitle,
              style: Get.textTheme.bodySmall?.copyWith(
                color: Get.theme.colorScheme.primary.withOpacity(0.6),
              ),
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  String _getGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) {
      return 'Morning';
    } else if (hour < 17) {
      return 'Afternoon';
    } else {
      return 'Evening';
    }
  }
}
