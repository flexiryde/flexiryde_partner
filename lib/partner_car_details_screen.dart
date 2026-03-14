// ignore_for_file: deprecated_member_use, use_super_parameters

import 'models/partner_car.dart';
import 'theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'edit_car_screen.dart';
import 'promotion/promotion_pack_screen.dart';
import 'promotion/services/promotion_insights_service.dart';

// --- Data Models (can be moved to a shared file) ---
class Review {
  final String userName;
  final String userAvatar;
  final double rating;
  final String date;
  final String comment;

  Review({
    required this.userName,
    required this.userAvatar,
    required this.rating,
    required this.date,
    required this.comment,
  });

  factory Review.fromFirestore(DocumentSnapshot doc) {
    Map data = doc.data() as Map<String, dynamic>;
    return Review(
      userName: data['userName'] ?? 'Anonymous',
      userAvatar: data['userAvatar'] ?? '',
      rating: (data['rating'] ?? 0.0).toDouble(),
      date: data['date'] ?? '',
      comment: data['comment'] ?? '',
    );
  }
}

// --- Partner Car Details Screen Widget ---
class PartnerCarDetailsScreen extends StatefulWidget {
  final PartnerCar car;
  const PartnerCarDetailsScreen({Key? key, required this.car})
    : super(key: key);

  @override
  State<PartnerCarDetailsScreen> createState() =>
      _PartnerCarDetailsScreenState();
}

class _PartnerCarDetailsScreenState extends State<PartnerCarDetailsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    // Increment analytics view for promoted cars
    final car = widget.car;
    // No city/state fields on PartnerCar; use brand as a fallback traffic source
    final trafficSource = car.brand.isNotEmpty ? car.brand : null;
    if (trafficSource != null) {
      PromotionInsightsService.incrementView(car.id, state: trafficSource);
    } else {
      PromotionInsightsService.incrementView(car.id);
    }
    // TODO: If location is added to PartnerCar, use it for traffic source
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: _buildAppBar(context, theme),
      body: FutureBuilder<DocumentSnapshot>(
        future:
            FirebaseFirestore.instance
                .collection('cars')
                .doc(widget.car.id)
                .get(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(
                    color: AppTheme.accentColor,
                    strokeWidth: 3,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Loading car details...',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: AppTheme.textSecondary,
                    ),
                  ),
                ],
              ),
            );
          }
          if (!snapshot.hasData || !snapshot.data!.exists) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.error_outline,
                    size: 64,
                    color: AppTheme.textSecondary,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    "Car not found",
                    style: theme.textTheme.titleLarge?.copyWith(
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    "The car details could not be loaded",
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: AppTheme.textSecondary,
                    ),
                  ),
                ],
              ),
            );
          }

          final carData = snapshot.data!.data() as Map<String, dynamic>;
          final patchedCarData = {
            ...carData,
            'id': carData['id'] ?? snapshot.data!.id,
          };

          return SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildImageHeader(context, theme, patchedCarData),
                Container(
                  decoration: BoxDecoration(
                    color: AppTheme.surfaceColor,
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(24),
                      topRight: Radius.circular(24),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.1),
                        blurRadius: 10,
                        offset: const Offset(0, -5),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      _buildCarTitleSection(theme, patchedCarData),
                      SizedBox(height: 8),
                      SizedBox(
                        height: 600, // Give enough height for TabBarView
                        child: _buildAboutAndReviewsSection(
                          theme,
                          patchedCarData,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  AppBar _buildAppBar(BuildContext context, ThemeData theme) {
    return AppBar(
      backgroundColor: AppTheme.backgroundColor,
      elevation: 0,
      leading: Container(
        margin: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: AppTheme.surfaceColor,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.1),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: IconButton(
          icon: Icon(
            Icons.arrow_back_ios_new,
            color: AppTheme.textPrimary,
            size: 20,
          ),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      title: Text(
        'Car Details',
        style: theme.textTheme.titleLarge?.copyWith(
          color: AppTheme.textPrimary,
          fontWeight: FontWeight.bold,
        ),
      ),
      centerTitle: true,
      actions: [
        Container(
          margin: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: AppTheme.accentColor,
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: AppTheme.accentColor.withValues(alpha: 0.3),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: IconButton(
            icon: Icon(Icons.edit, color: AppTheme.primaryColor, size: 20),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => EditCarScreen(car: widget.car),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildImageHeader(
    BuildContext context,
    ThemeData theme,
    Map<String, dynamic> patchedCarData,
  ) {
    final List<dynamic>? images = patchedCarData['imageUrls'] as List<dynamic>?;
    final List<String> imageUrls = images?.whereType<String>().toList() ?? [];
    final hasImages = imageUrls.isNotEmpty;
    final PageController pageController = PageController();
    int currentPage = 0;

    return StatefulBuilder(
      builder: (context, setState) {
        return Container(
          height: 400,
          padding: const EdgeInsets.all(16.0),
          child: Stack(
            children: [
              // Image gallery or placeholder
              ClipRRect(
                borderRadius: BorderRadius.circular(24.0),
                child:
                    hasImages
                        ? PageView.builder(
                          controller: pageController,
                          itemCount: imageUrls.length,
                          onPageChanged:
                              (index) => setState(() => currentPage = index),
                          itemBuilder: (context, index) {
                            return Image.network(
                              imageUrls[index],
                              fit: BoxFit.cover,
                              width: double.infinity,
                              height: double.infinity,
                              errorBuilder:
                                  (c, e, s) => Container(
                                    color: AppTheme.surfaceColor,
                                    child: Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Icon(
                                          Icons.directions_car,
                                          size: 64,
                                          color: AppTheme.textSecondary,
                                        ),
                                        const SizedBox(height: 8),
                                        Text(
                                          'Image not available',
                                          style: theme.textTheme.bodyMedium
                                              ?.copyWith(
                                                color: AppTheme.textSecondary,
                                              ),
                                        ),
                                      ],
                                    ),
                                  ),
                            );
                          },
                        )
                        : Container(
                          color: AppTheme.surfaceColor,
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.directions_car,
                                size: 64,
                                color: AppTheme.textSecondary,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'No images available',
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: AppTheme.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
              ),
              // Page indicator (dots)
              if (hasImages)
                Positioned(
                  bottom: 16,
                  left: 0,
                  right: 0,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(
                      imageUrls.length,
                      (index) => AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        width: currentPage == index ? 16 : 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color:
                              currentPage == index
                                  ? AppTheme.accentColor
                                  : AppTheme.textTertiary.withOpacity(0.5),
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                  ),
                ),
              // Rating badge
              Positioned(
                top: 16,
                left: 16,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.7),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: Colors.amber.withValues(alpha: 0.3),
                      width: 1,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.star, color: Colors.amber, size: 18),
                      const SizedBox(width: 6),
                      Text(
                        (patchedCarData['rating'] ?? 0.0).toStringAsFixed(1),
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              // Price badge
              Positioned(
                top: 16,
                right: 16,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        AppTheme.accentColor,
                        AppTheme.accentColor.withValues(alpha: 0.8),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: AppTheme.accentColor.withValues(alpha: 0.3),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Text(
                    'N${patchedCarData['priceFullDay']?.toStringAsFixed(0) ?? '0'}/day',
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: AppTheme.primaryColor,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              // Promote Car Button
              Positioned(
                bottom: 16,
                right: 16,
                child: GestureDetector(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder:
                            (context) =>
                                PromotionPackScreen(carData: patchedCarData),
                      ),
                    );
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 14,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.accentColor,
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: [
                        BoxShadow(
                          color: AppTheme.accentColor.withOpacity(0.4),
                          blurRadius: 16,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.campaign,
                          color: AppTheme.primaryColor,
                          size: 22,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Promote Car',
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: AppTheme.primaryColor,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildCarTitleSection(ThemeData theme, Map<String, dynamic> carData) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 24, 16, 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.cardColor,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            carData['brand'] ?? 'N/A',
            style: theme.textTheme.labelLarge?.copyWith(
              color: AppTheme.textSecondary,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            carData['model'] ?? 'N/A',
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.bold,
              color: AppTheme.textPrimary,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Icon(Icons.location_on, size: 16, color: AppTheme.textSecondary),
              const SizedBox(width: 4),
              Text(
                (carData['state'] != null &&
                        carData['country'] != null &&
                        carData['state'] != '' &&
                        carData['country'] != '')
                    ? '${carData['state']}, ${carData['country']}'
                    : 'Location not set',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: AppTheme.textSecondary,
                ),
              ),
              if (carData['pickupAddress'] != null &&
                  carData['pickupAddress'] != '') ...[
                const SizedBox(height: 8),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.home_outlined,
                      size: 16,
                      color: AppTheme.textSecondary,
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        carData['pickupAddress'],
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: AppTheme.textSecondary,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: AppTheme.successColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: AppTheme.successColor.withValues(alpha: 0.3),
                  ),
                ),
                child: Text(
                  'Active',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: AppTheme.successColor,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildAboutAndReviewsSection(
    ThemeData theme,
    Map<String, dynamic> carData,
  ) {
    return Column(
      children: [
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: AppTheme.cardColor,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 10,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: TabBar(
            controller: _tabController,
            labelColor: AppTheme.accentColor,
            unselectedLabelColor: AppTheme.textSecondary,
            indicatorColor: AppTheme.accentColor,
            indicatorSize: TabBarIndicatorSize.tab,
            indicatorWeight: 3,
            labelStyle: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
            unselectedLabelStyle: theme.textTheme.titleMedium,
            tabs: const [Tab(text: 'About'), Tab(text: 'Reviews')],
          ),
        ),
        const SizedBox(height: 16),
        Expanded(
          child: TabBarView(
            controller: _tabController,
            children: [_buildAboutTab(theme, carData), _buildReviewsTab(theme)],
          ),
        ),
      ],
    );
  }

  Widget _buildAboutTab(ThemeData theme, Map<String, dynamic> carData) {
    // Extract nested objects for easier access
    Map<String, dynamic> details = carData['details'] ?? {};
    Map<String, dynamic> benefits = carData['benefits'] ?? {};
    Map<String, dynamic> extraServices = carData['extraServices'] ?? {};

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Description Card
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppTheme.cardColor,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 10,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.description,
                      color: AppTheme.primaryColor,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Description',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  carData['about'] ?? 'No description provided.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: AppTheme.textSecondary,
                    height: 1.6,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Car Details Card
          _buildInfoCard(theme, 'CAR DETAILS', Icons.directions_car, [
            _buildDetailRow(
              theme,
              'Vehicle Type',
              carData['vehicleType'] ?? 'N/A',
            ),
            _buildDetailRow(
              theme,
              'Transmission',
              carData['transmission'] ?? 'N/A',
            ),
            _buildDetailRow(theme, 'Fuel', details['fuel'] ?? 'N/A'),
            _buildDetailRow(
              theme,
              'Seats',
              details['seats']?.toString() ?? 'N/A',
            ),
            _buildDetailRow(
              theme,
              'Luggage',
              carData['luggageCapacity'] ?? 'N/A',
            ),
            _buildDetailRow(
              theme,
              'Interior color',
              carData['interiorColor'] ?? 'N/A',
            ),
            _buildDetailRow(
              theme,
              'Exterior color',
              carData['exteriorColor'] ?? 'N/A',
            ),
            _buildDetailRow(
              theme,
              'Year',
              carData['year']?.toString() ?? 'N/A',
            ),
            _buildDetailRow(
              theme,
              'Mileage',
              carData['mileage'] != null ? '${carData['mileage']} km' : 'N/A',
            ),
            _buildDetailRow(
              theme,
              'License Plate',
              carData['licensePlate'] ?? 'N/A',
            ),
            _buildDetailRow(
              theme,
              'Driver Option',
              carData['driverOption'] ?? 'N/A',
            ),
            if (carData['selfDriveCautionFee'] != null &&
                carData['selfDriveCautionFee'] > 0)
              _buildDetailRow(
                theme,
                'Caution Fee',
                '₦${carData['selfDriveCautionFee'].toStringAsFixed(0)}',
              ),
          ]),
          const SizedBox(height: 20),

          // Benefits Card
          _buildInfoCard(theme, 'BENEFITS', Icons.star, [
            _buildBenefitRow(theme, 'Free WI-FI', benefits['wifi'] == true),
            _buildBenefitRow(
              theme,
              'Refreshment',
              benefits['refreshments'] == true,
            ),
            _buildBenefitRow(
              theme,
              'Bluetooth connectivity',
              benefits['bluetooth'] == true,
            ),
            _buildBenefitRow(theme, 'Air conditioning', benefits['ac'] == true),
            _buildBenefitRow(
              theme,
              'USB Charging',
              benefits['usbCharging'] == true,
            ),
            _buildBenefitRow(
              theme,
              'GPS / Navigation',
              benefits['gpsNavigation'] == true,
            ),
            _buildBenefitRow(
              theme,
              'Child Seat',
              benefits['childSeat'] == true,
            ),
          ]),
          const SizedBox(height: 20),

          // Extra Services Card
          _buildInfoCard(theme, 'EXTRA SERVICES', Icons.add_circle, [
            _buildExtraServiceRow(
              theme,
              'Security Escort',
              extraServices['security'],
            ),
            _buildExtraServiceRow(
              theme,
              'Body Guards',
              extraServices['bodyguards'],
            ),
            _buildExtraServiceRow(
              theme,
              'Insurance Coverage',
              extraServices['insurance'],
              isInsurance: true,
            ),
          ]),
          const SizedBox(height: 20),

          // Host Details Card
          _buildHostDetail(theme, carData),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _buildInfoCard(
    ThemeData theme,
    String title,
    IconData icon,
    List<Widget> children,
  ) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.cardColor,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: AppTheme.primaryColor, size: 20),
              const SizedBox(width: 8),
              Text(
                title,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textPrimary,
                  letterSpacing: 1.2,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ...children,
        ],
      ),
    );
  }

  Widget _buildDetailRow(ThemeData theme, String title, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            title,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: AppTheme.textSecondary,
            ),
          ),
          Text(
            value,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.bold,
              color: AppTheme.textPrimary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBenefitRow(ThemeData theme, String title, bool isAvailable) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            title,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: AppTheme.textSecondary,
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color:
                  isAvailable
                      ? AppTheme.successColor.withValues(alpha: 0.1)
                      : AppTheme.errorColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color:
                    isAvailable
                        ? AppTheme.successColor.withValues(alpha: 0.3)
                        : AppTheme.errorColor.withValues(alpha: 0.3),
              ),
            ),
            child: Text(
              isAvailable ? 'Yes' : 'No',
              style: theme.textTheme.labelSmall?.copyWith(
                color:
                    isAvailable ? AppTheme.successColor : AppTheme.errorColor,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildExtraServiceRow(
    ThemeData theme,
    String title,
    dynamic serviceData, {
    bool isInsurance = false,
  }) {
    if (serviceData == null) return const SizedBox.shrink();

    Map<String, dynamic> service =
        serviceData is Map ? Map<String, dynamic>.from(serviceData) : {};
    bool isOffered = service['offered'] ?? false;
    if (!isOffered) return const SizedBox.shrink();

    if (isInsurance) {
      String type = service['type'] ?? '-';
      double? premium = service['premium']?.toDouble();
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 8.0),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              '$title (${type.isNotEmpty ? type : '-'})',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: AppTheme.textSecondary,
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: AppTheme.accentColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: AppTheme.accentColor.withValues(alpha: 0.3),
                ),
              ),
              child: Text(
                premium != null ? '₦${premium.toStringAsFixed(0)}' : 'N/A',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: AppTheme.accentColor,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      );
    }

    double? price = service['price']?.toDouble();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            title,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: AppTheme.textSecondary,
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: AppTheme.accentColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: AppTheme.accentColor.withValues(alpha: 0.3),
              ),
            ),
            child: Text(
              price != null ? '₦${price.toStringAsFixed(0)}' : 'N/A',
              style: theme.textTheme.labelSmall?.copyWith(
                color: AppTheme.accentColor,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHostDetail(ThemeData theme, Map<String, dynamic> carData) {
    final String? partnerId = carData['hostId'];

    if (partnerId == null) {
      return _buildHostDetailCard(
        theme,
        avatarUrl: null,
        name: 'Partner',
        location: 'No Location',
        rating: '0.0',
      );
    }

    return FutureBuilder<DocumentSnapshot>(
      future:
          FirebaseFirestore.instance
              .collection('partners')
              .doc(partnerId)
              .get(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppTheme.cardColor,
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Center(child: CircularProgressIndicator()),
          );
        }
        if (!snapshot.hasData || !snapshot.data!.exists) {
          return _buildHostDetailCard(
            theme,
            avatarUrl: null,
            name: 'Partner',
            location: 'Location not found',
            rating: '0.0',
          );
        }

        final partnerData = snapshot.data!.data() as Map<String, dynamic>;

        // Determine the display name based on account type
        String displayName;
        if (partnerData['accountType'] == 'company' &&
            partnerData['companyName']?.isNotEmpty == true) {
          displayName = partnerData['companyName'];
        } else {
          String firstName = partnerData['firstName'] ?? '';
          String lastName = partnerData['lastName'] ?? '';
          displayName = [
            firstName,
            lastName,
          ].where((s) => s.isNotEmpty).join(' ');
          if (displayName.isEmpty) displayName = 'Partner';
        }

        final city = partnerData['city'] ?? '';
        final state = partnerData['state'] ?? '';
        final hostLocation = [
          city,
          state,
        ].where((s) => s.isNotEmpty).join(', ');
        final hostRating = (partnerData['rating'] ?? 0.0).toStringAsFixed(1);
        final hostAvatarUrl = partnerData['avatarUrl'];

        return _buildHostDetailCard(
          theme,
          avatarUrl: hostAvatarUrl,
          name: displayName,
          location: hostLocation.isNotEmpty ? hostLocation : 'No Location',
          rating: hostRating,
        );
      },
    );
  }

  Widget _buildHostDetailCard(
    ThemeData theme, {
    required String? avatarUrl,
    required String name,
    required String location,
    required String rating,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.cardColor,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.person, color: AppTheme.accentColor, size: 20),
              const SizedBox(width: 8),
              Text(
                'HOST DETAILS',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textPrimary,
                  letterSpacing: 1.2,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: AppTheme.accentColor.withValues(alpha: 0.3),
                    width: 2,
                  ),
                ),
                child: CircleAvatar(
                  radius: 32,
                  backgroundColor: AppTheme.surfaceColor,
                  backgroundImage:
                      avatarUrl != null ? NetworkImage(avatarUrl) : null,
                  child:
                      avatarUrl == null
                          ? Icon(
                            Icons.person,
                            color: AppTheme.textSecondary,
                            size: 32,
                          )
                          : null,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(
                          Icons.location_on,
                          size: 16,
                          color: AppTheme.textSecondary,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          location,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: AppTheme.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: Colors.amber.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: Colors.amber.withValues(alpha: 0.3),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.star, color: Colors.amber, size: 16),
                    const SizedBox(width: 4),
                    Text(
                      rating,
                      style: theme.textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: Colors.amber,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildReviewsTab(ThemeData theme) {
    return StreamBuilder<QuerySnapshot>(
      stream:
          FirebaseFirestore.instance
              .collection('cars')
              .doc(widget.car.id)
              .collection('reviews')
              .orderBy('timestamp', descending: true)
              .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                CircularProgressIndicator(
                  color: AppTheme.accentColor,
                  strokeWidth: 3,
                ),
                const SizedBox(height: 16),
                Text(
                  'Loading reviews...',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: AppTheme.textSecondary,
                  ),
                ),
              ],
            ),
          );
        }
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.rate_review,
                  size: 64,
                  color: AppTheme.textSecondary,
                ),
                const SizedBox(height: 16),
                Text(
                  "No reviews yet",
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: AppTheme.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  "Be the first to review this car",
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: AppTheme.textSecondary,
                  ),
                ),
              ],
            ),
          );
        }
        final reviews =
            snapshot.data!.docs
                .map((doc) => Review.fromFirestore(doc))
                .toList();
        return ListView.separated(
          padding: const EdgeInsets.all(16.0),
          itemCount: reviews.length,
          separatorBuilder: (context, index) => const SizedBox(height: 16),
          itemBuilder: (context, index) {
            return _buildReviewCard(reviews[index], theme);
          },
        );
      },
    );
  }

  Widget _buildReviewCard(Review review, ThemeData theme) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.cardColor,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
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
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: AppTheme.accentColor.withValues(alpha: 0.3),
                    width: 2,
                  ),
                ),
                child: CircleAvatar(
                  radius: 24,
                  backgroundColor: AppTheme.surfaceColor,
                  backgroundImage:
                      review.userAvatar.isNotEmpty
                          ? NetworkImage(review.userAvatar)
                          : null,
                  child:
                      review.userAvatar.isEmpty
                          ? Icon(
                            Icons.person,
                            color: AppTheme.textSecondary,
                            size: 24,
                          )
                          : null,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      review.userName,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(Icons.star, color: Colors.amber, size: 16),
                        const SizedBox(width: 4),
                        Text(
                          review.rating.toString(),
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          review.date,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: AppTheme.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            review.comment,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: AppTheme.textSecondary,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}
