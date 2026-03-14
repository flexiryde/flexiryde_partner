import 'package:flutter/material.dart';
import '../models/unified_booking_model.dart';
import 'status_badge.dart';

class BookingCard extends StatelessWidget {
  final UnifiedBooking booking;
  final VoidCallback? onApprove;
  final VoidCallback? onReject;
  final VoidCallback? onEndRide;
  final VoidCallback? onViewDetails;
  final VoidCallback? onFileClaim;
  final VoidCallback? onStartRide;

  const BookingCard({
    super.key,
    required this.booking,
    this.onApprove,
    this.onReject,
    this.onEndRide,
    this.onViewDetails,
    this.onFileClaim,
    this.onStartRide,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      elevation: 2,
      child: InkWell(
        onTap: onViewDetails,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Car image
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child:
                    booking.carImageUrl.isNotEmpty
                        ? Image.network(
                          booking.carImageUrl,
                          width: 60,
                          height: 60,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) {
                            return Container(
                              width: 60,
                              height: 60,
                              color: theme.colorScheme.surfaceContainerHighest,
                              child: Icon(
                                Icons.directions_car,
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            );
                          },
                        )
                        : Container(
                          width: 60,
                          height: 60,
                          color: theme.colorScheme.surfaceContainerHighest,
                          child: Icon(
                            Icons.directions_car,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
              ),
              const SizedBox(width: 16),
              // Car details and actions
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${booking.carBrand} ${booking.carModel}',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        StatusBadge(status: booking.status),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      booking.customerName,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '₦${booking.totalAmount.toStringAsFixed(2)}',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Icon(
                          Icons.calendar_today,
                          size: 14,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          _formatDateRange(),
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                    if (booking.pickupLocation?.isNotEmpty == true)
                      Row(
                        children: [
                          Icon(
                            Icons.location_on,
                            size: 14,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            booking.pickupLocation!,
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ),
                    if (booking.dropoffLocation?.isNotEmpty == true)
                      Row(
                        children: [
                          Icon(
                            Icons.location_on,
                            size: 14,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            booking.dropoffLocation!,
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ),
                    // Action buttons (only for correct statuses)
                    const SizedBox(height: 8),
                    _buildActionButtons(context, theme),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildActionButtons(BuildContext context, ThemeData theme) {
    final status = booking.status;
    List<Widget> actions = [];
    if (status == UnifiedBookingStatus.pending) {
      if (onApprove != null) {
        actions.add(
          ElevatedButton(
            onPressed: onApprove,
            style: ElevatedButton.styleFrom(
              backgroundColor: theme.colorScheme.primary,
              foregroundColor: theme.colorScheme.onPrimary,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              textStyle: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
              minimumSize: Size(0, 0),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: const Text('Approve'),
          ),
        );
      }
      if (onReject != null) {
        actions.add(const SizedBox(width: 8));
        actions.add(
          ElevatedButton(
            onPressed: onReject,
            style: ElevatedButton.styleFrom(
              backgroundColor: theme.colorScheme.error,
              foregroundColor: theme.colorScheme.onError,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              textStyle: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
              minimumSize: Size(0, 0),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: const Text('Reject'),
          ),
        );
      }
    } else if (status == UnifiedBookingStatus.ongoing) {
      if (onEndRide != null) {
        actions.add(
          ElevatedButton(
            onPressed: onEndRide,
            style: ElevatedButton.styleFrom(
              backgroundColor: theme.colorScheme.primary,
              foregroundColor: theme.colorScheme.onPrimary,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              textStyle: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
              minimumSize: Size(0, 0),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: const Text('End Ride'),
          ),
        );
      }
      if (onFileClaim != null) {
        actions.add(const SizedBox(width: 8));
        actions.add(
          ElevatedButton(
            onPressed: onFileClaim,
            style: ElevatedButton.styleFrom(
              backgroundColor: theme.colorScheme.secondary,
              foregroundColor: theme.colorScheme.onSecondary,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              textStyle: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
              minimumSize: Size(0, 0),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: const Text('File Claim'),
          ),
        );
      }
    } else if (status == UnifiedBookingStatus.completed) {
      if (onFileClaim != null) {
        actions.add(
          ElevatedButton(
            onPressed: onFileClaim,
            style: ElevatedButton.styleFrom(
              backgroundColor: theme.colorScheme.secondary,
              foregroundColor: theme.colorScheme.onSecondary,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              textStyle: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
              minimumSize: Size(0, 0),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: const Text('File Claim'),
          ),
        );
      }
      if (onViewDetails != null) {
        actions.add(const SizedBox(width: 8));
        actions.add(
          ElevatedButton(
            onPressed: onViewDetails,
            style: ElevatedButton.styleFrom(
              backgroundColor: theme.colorScheme.primary,
              foregroundColor: theme.colorScheme.onPrimary,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              textStyle: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
              minimumSize: Size(0, 0),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: const Text('View Details'),
          ),
        );
      }
    }
    if (actions.isEmpty) return const SizedBox.shrink();
    return Row(children: actions);
  }

  String _formatDateRange() {
    final start = booking.startDate;
    final end = booking.endDate;
    return '${_formatDate(start)} - ${_formatDate(end)}';
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }
}
