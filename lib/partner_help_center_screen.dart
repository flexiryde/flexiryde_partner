import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'theme/app_theme.dart';
import 'screens/support/partner_support_screen.dart';

// Data Model for an FAQ Item
class FaqItem {
  final String question;
  final String answer;
  bool isExpanded;

  FaqItem({
    required this.question,
    required this.answer,
    this.isExpanded = false,
  });
}

// --- Partner Help Center Screen Widget ---
class PartnerHelpCenterScreen extends StatefulWidget {
  const PartnerHelpCenterScreen({super.key});

  @override
  State<PartnerHelpCenterScreen> createState() =>
      _PartnerHelpCenterScreenState();
}

class _PartnerHelpCenterScreenState extends State<PartnerHelpCenterScreen>
    with TickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  // Placeholder Data for Partner FAQs
  final List<FaqItem> _faqItems = [
    FaqItem(
      question: 'How do I add a new car to my fleet?',
      answer:
          'From your main dashboard (Home screen), tap the floating "+" button at the bottom right. This will take you to the "Add Car" screen where you can fill in all the vehicle details and upload photos.',
    ),
    FaqItem(
      question: 'How do payouts work?',
      answer:
          'All customer payments are processed securely through our gateway. Your earnings (minus the FlexiRyde commission) are added to your in-app wallet. You can request a withdrawal to your registered bank account according to the payout schedule.',
    ),
    FaqItem(
      question: 'How can I update my vehicle\'s availability?',
      answer:
          'On your dashboard, each car in your fleet list has an "Active/Inactive" switch. Simply toggle this switch to make a car available for bookings or temporarily hide it from the customer app.',
    ),
    FaqItem(
      question: 'What happens when I get a new booking?',
      answer:
          'You will receive a real-time notification in your app and an email for every new booking request. You can view all your ongoing, completed, and cancelled bookings in the "Orders" tab.',
    ),
    FaqItem(
      question: 'How can I contact a customer?',
      answer:
          'Once a booking is confirmed, a new conversation thread will appear in your "Chat" tab. You can communicate directly with the customer through the in-app chat to coordinate pickup and other details.',
    ),
  ];

  @override
  void initState() {
    super.initState();
    SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle.light);
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 700),
      vsync: this,
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.15),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeOutCubic),
    );
    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        toolbarHeight: 80.0,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new,
            color: AppTheme.textPrimary,
          ),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          'Help Center',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
            color: AppTheme.textPrimary,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        child: FadeTransition(
          opacity: _fadeAnimation,
          child: SlideTransition(
            position: _slideAnimation,
            child: Container(
              padding: const EdgeInsets.fromLTRB(24.0, 24.0, 24.0, 40.0),
              decoration: BoxDecoration(
                color: AppTheme.surfaceColor,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(24.0),
                  topRight: Radius.circular(24.0),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.08),
                    blurRadius: 16,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildHelpSearchBar(),
                  const SizedBox(height: 32.0),
                  Text(
                    'Frequently Asked Questions',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      color: AppTheme.textPrimary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16.0),
                  ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: _faqItems.length,
                    itemBuilder: (context, index) {
                      return FadeTransition(
                        opacity: Tween<double>(begin: 0, end: 1).animate(
                          CurvedAnimation(
                            parent: _animationController,
                            curve: Interval(
                              index / _faqItems.length,
                              1.0,
                              curve: Curves.easeIn,
                            ),
                          ),
                        ),
                        child: SlideTransition(
                          position: Tween<Offset>(
                            begin: const Offset(0, 0.3),
                            end: Offset.zero,
                          ).animate(
                            CurvedAnimation(
                              parent: _animationController,
                              curve: Interval(
                                index / _faqItems.length,
                                1.0,
                                curve: Curves.easeOutCubic,
                              ),
                            ),
                          ),
                          child: _buildFaqItem(_faqItems[index]),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 32.0),
                  _buildContactUsSection(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // --- WIDGET BUILDER METHODS ---

  Widget _buildHelpSearchBar() {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.cardColor,
        borderRadius: BorderRadius.circular(16.0),
        border: Border.all(color: AppTheme.textTertiary.withValues(alpha: 0.3)),
      ),
      child: TextField(
        style: TextStyle(color: AppTheme.textPrimary),
        decoration: InputDecoration(
          hintText: 'Search for help...',
          hintStyle: TextStyle(color: AppTheme.textTertiary),
          prefixIcon: Icon(Icons.search, color: AppTheme.textTertiary),
          filled: true,
          fillColor: Colors.transparent,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16.0),
            borderSide: BorderSide.none,
          ),
          contentPadding: const EdgeInsets.symmetric(
            vertical: 16.0,
            horizontal: 16.0,
          ),
        ),
      ),
    );
  }

  Widget _buildFaqItem(FaqItem item) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12.0),
      decoration: BoxDecoration(
        color: AppTheme.cardColor,
        borderRadius: BorderRadius.circular(16.0),
        border: Border.all(color: AppTheme.textTertiary.withValues(alpha: 0.3)),
      ),
      child: ExpansionTile(
        title: Text(
          item.question,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w600,
            color: AppTheme.textPrimary,
          ),
        ),
        iconColor: AppTheme.accentColor,
        collapsedIconColor: AppTheme.textTertiary,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16.0),
        ),
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(16.0, 0, 16.0, 16.0),
            child: Text(
              item.answer,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: AppTheme.textSecondary,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContactUsSection() {
    return Container(
      padding: const EdgeInsets.all(24.0),
      decoration: BoxDecoration(
        color: AppTheme.cardColor,
        borderRadius: BorderRadius.circular(16.0),
        border: Border.all(color: AppTheme.accentColor.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Icon(Icons.support_agent, size: 48, color: AppTheme.accentColor),
          const SizedBox(height: 16),
          Text(
            "Can't find your answer?",
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
              color: AppTheme.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            "Contact us and we will be happy to help.",
            textAlign: TextAlign.center,
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: AppTheme.textSecondary),
          ),
          const SizedBox(height: 24),
          PrimaryButton(
            text: 'Contact Support',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const PartnerSupportScreen(),
                ),
              );
            },
            icon: Icons.chat_bubble_outline_rounded,
          ),
        ],
      ),
    );
  }
}
