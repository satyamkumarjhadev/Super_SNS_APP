import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:khujo_app/screens/Wishlist/booking_wishlist_widget.dart';
import 'package:khujo_app/screens/helper_widgets/appbar_widget.dart';

class WishlistMscreen extends ConsumerWidget {
  final List<String> bookingFavourites;
  const WishlistMscreen({super.key, required this.bookingFavourites});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      backgroundColor: const Color.fromARGB(255, 250, 248, 248),
      appBar: customAppBar("Favourites"),
      body: BookingWishlistWidget(favouriteIds: bookingFavourites),
    );
  }
}
