import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../service/database.dart'; // Import DatabaseService

class MyBookingsPage extends StatefulWidget {
  const MyBookingsPage({super.key});

  @override
  State<MyBookingsPage> createState() => _MyBookingsPageState();
}

class _MyBookingsPageState extends State<MyBookingsPage> {
  User? _currentUser;
  final DatabaseService _databaseService = DatabaseService(); // Instantiated DatabaseService

  @override
  void initState() {
    super.initState();
    _currentUser = FirebaseAuth.instance.currentUser;
    FirebaseAuth.instance.authStateChanges().listen((user) {
      if (mounted) {
        setState(() {
          _currentUser = user;
        });
      }
    });
  }

  void _showBookingDetailsDialog(Map<String, dynamic> booking, String bookingId) {
    final bookingDate = (booking['bookingDate'] as Timestamp?)?.toDate();
    final startDate = (booking['startDate'] as Timestamp?)?.toDate();
    final endDate = (booking['endDate'] as Timestamp?)?.toDate();
    final dynamic addOnsData = booking['addOns'];
    List<String> displayedAddOns = [];

    if (addOnsData is List) {
      displayedAddOns = List<String>.from(addOnsData);
    } else if (addOnsData is Map<String, dynamic>) {
      displayedAddOns = addOnsData.entries
          .map((entry) => '${entry.key}: RM ${entry.value}')
          .toList();
    }

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(
            booking['eventName'] ?? 'Booking Details',
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('Booking ID: $bookingId'),
                const Divider(),
                const SizedBox(height: 8),
                Text('Start Date: ${startDate != null ? DateFormat('yyyy-MM-dd').format(startDate) : 'N/A'}'),
                Text('End Date: ${endDate != null ? DateFormat('yyyy-MM-dd').format(endDate) : 'N/A'}'),
                Text('Days: ${booking['days'] ?? 'N/A'}'),
                Text('Visitor Pax: ${booking['visitorPax'] ?? 'N/A'}'),
                Text('Total Price: RM ${booking['totalPrice'] ?? 'N/A'}'),
                Text('Booked On: ${bookingDate != null ? DateFormat('yyyy-MM-dd HH:mm').format(bookingDate) : 'N/A'}'),
                Text('Status: ${booking['status'] ?? 'N/A'}'),
                if (displayedAddOns.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  const Text('Selected Add-Ons:', style: TextStyle(fontWeight: FontWeight.bold)),
                  ...displayedAddOns.map((item) => Text('- $item')),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Close'),
            )
          ],
        );
      },
    );
  }

  void _showSubmitReviewDialog(Map<String, dynamic> booking, String bookingId) {
    int selectedRating = 5;
    final TextEditingController feedbackController = TextEditingController();
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text('Review for ${booking['eventName']}'),
              content: Form(
                key: formKey,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text('Select your rating:'),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(5, (index) {
                          final ratingValue = index + 1;
                          return IconButton(
                            icon: Icon(
                              ratingValue <= selectedRating
                                  ? Icons.star
                                  : Icons.star_border,
                              color: Colors.amber,
                              size: 32,
                            ),
                            onPressed: () {
                              setDialogState(() {
                                selectedRating = ratingValue;
                              });
                            },
                          );
                        }),
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: feedbackController,
                        maxLines: 4,
                        decoration: const InputDecoration(
                          labelText: 'Feedback / Comment',
                          hintText: 'Share your experience (5-500 characters)...',
                          border: OutlineInputBorder(),
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Please enter your feedback';
                          }
                          if (value.trim().length < 5) {
                            return 'Feedback must be at least 5 characters';
                          }
                          if (value.trim().length > 500) {
                            return 'Feedback cannot exceed 500 characters';
                          }
                          return null;
                        },
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: () async {
                    if (formKey.currentState!.validate()) {
                      final reviewData = {
                        'userId': _currentUser!.uid,
                        'userName': _currentUser!.displayName ?? _currentUser!.email ?? 'Anonymous',
                        'bookingId': bookingId,
                        'eventHallPackageId': booking['eventHallPackageId'] ?? '',
                        'eventName': booking['eventName'] ?? '',
                        'rating': selectedRating,
                        'feedback': feedbackController.text.trim(),
                        'timestamp': FieldValue.serverTimestamp(),
                      };

                      await _databaseService.submitReview(reviewData);

                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Review submitted successfully!'),
                            backgroundColor: Colors.green,
                          ),
                        );
                        Navigator.pop(context);
                        setState(() {}); // Refresh layout
                      }
                    }
                  },
                  child: const Text('Submit'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_currentUser == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('My Bookings')),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text('Please log in to view your bookings.'),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: () => context.go('/sign-in'),
                child: const Text('Go to Login'),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('My Bookings')),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('bookings')
            .where('userId', isEqualTo: _currentUser!.uid)
            .orderBy('bookingDate', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(
              child: Text(
                'No booking history',
                style: TextStyle(fontSize: 18, color: Colors.grey),
              ),
            );
          }

          return ListView.builder(
            itemCount: snapshot.data!.docs.length,
            itemBuilder: (context, index) {
              final bookingDoc = snapshot.data!.docs[index];
              final booking = bookingDoc.data() as Map<String, dynamic>;
              final bookingId = bookingDoc.id;
              final bookingDate = (booking['bookingDate'] as Timestamp?)
                  ?.toDate();
              final startDate = (booking['startDate'] as Timestamp?)?.toDate();
              final endDate = (booking['endDate'] as Timestamp?)?.toDate();
              final bookingStatus = booking['status'] as String?;

              final dynamic addOnsData = booking['addOns'];
              List<String> displayedAddOns = [];

              if (addOnsData is List) {
                displayedAddOns = List<String>.from(addOnsData);
              } else if (addOnsData is Map<String, dynamic>) {
                displayedAddOns = addOnsData.entries
                    .map((entry) => '${entry.key}: RM ${entry.value}')
                    .toList();
              }

              return Card(
                margin: const EdgeInsets.all(8.0),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              booking['eventName'] ?? 'N/A',
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              TextButton(
                                onPressed: () => _showBookingDetailsDialog(booking, bookingId),
                                child: const Text('Details'),
                              ),
                              if (bookingStatus == 'Accepted')
                                TextButton.icon(
                                  icon: const Icon(Icons.edit, size: 20),
                                  label: const Text('Edit'),
                                  style: TextButton.styleFrom(
                                    foregroundColor: Colors.blue,
                                  ),
                                  onPressed: () {
                                    context.go(
                                      '/edit-booking',
                                      extra: {'docId': bookingId, 'data': booking},
                                    );
                                  },
                                ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Start Date: ${startDate != null ? DateFormat('yyyy-MM-dd').format(startDate) : 'N/A'}',
                      ),
                      Text(
                        'End Date: ${endDate != null ? DateFormat('yyyy-MM-dd').format(endDate) : 'N/A'}',
                      ),
                      Text('Days: ${booking['days'] ?? 'N/A'}'),
                      Text('Visitor Pax: ${booking['visitorPax'] ?? 'N/A'}'),
                      Text('Total Price: RM ${booking['totalPrice'] ?? 'N/A'}'),
                      Text(
                        'Booked On: ${bookingDate != null ? DateFormat('yyyy-MM-dd HH:mm').format(bookingDate) : 'N/A'}',
                      ),
                      if (displayedAddOns.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        const Text(
                          'Selected Add-Ons:',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                        ...displayedAddOns.map((item) => Text('- $item')),
                      ],
                      const SizedBox(height: 4),
                      Text(
                        'Status: ${booking['status'] ?? 'N/A'}',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      if (bookingStatus == 'Accepted')
                        Padding(
                          padding: const EdgeInsets.only(top: 8.0),
                          child: ElevatedButton(
                            onPressed: () {
                              context.go(
                                '/payment',
                                extra: {
                                  'bookingId': bookingId,
                                  'bookingData': booking,
                                },
                              );
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.green,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8.0),
                              ),
                            ),
                            child: const Text('Pay Now'),
                          ),
                        ),
                      if (bookingStatus == 'Paid' || bookingStatus == 'Completed')
                        FutureBuilder<bool>(
                          future: _databaseService.hasUserReviewedBooking(bookingId),
                          builder: (context, reviewSnapshot) {
                            if (reviewSnapshot.connectionState == ConnectionState.waiting) {
                              return const SizedBox(
                                height: 36,
                                child: Center(
                                  child: SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(strokeWidth: 2),
                                  ),
                                ),
                              );
                            }
                            final hasReviewed = reviewSnapshot.data ?? false;
                            return Padding(
                              padding: const EdgeInsets.only(top: 8.0),
                              child: ElevatedButton.icon(
                                icon: Icon(hasReviewed ? Icons.rate_review : Icons.add_comment),
                                label: Text(hasReviewed ? 'Reviewed' : 'Submit Review & Feedback'),
                                onPressed: hasReviewed
                                    ? null
                                    : () => _showSubmitReviewDialog(booking, bookingId),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: hasReviewed ? Colors.grey : Colors.amber.shade800,
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8.0),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
