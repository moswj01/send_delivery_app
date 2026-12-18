import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:send/app/config/api_config.dart';

class AdCard extends StatelessWidget {
  final String image;
  final String title;
  const AdCard({required this.image, required this.title});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 180,
      margin: const EdgeInsets.only(right: 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        image: DecorationImage(image: AssetImage(image), fit: BoxFit.cover),
      ),
      child: Align(
        alignment: Alignment.bottomLeft,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: Colors.black.withOpacity(0.5),
            borderRadius: const BorderRadius.only(
              bottomLeft: Radius.circular(16),
              bottomRight: Radius.circular(16),
            ),
          ),
          child: Text(
            title,
            style: GoogleFonts.notoSansThai(
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ),
    );
  }
}

class DiscountCard extends StatelessWidget {
  final String title;
  final String desc;
  const DiscountCard({required this.title, required this.desc});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 0.5 * MediaQuery.of(context).size.width - 24, // 2 cards + padding
      height: 70,
      decoration: BoxDecoration(
        color: Colors.orange[50],
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.orange.shade200),
      ),
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            title,
            style: GoogleFonts.notoSansThai(
              fontWeight: FontWeight.bold,
              color: Colors.orange,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 4),
          Text(desc, style: GoogleFonts.notoSansThai(fontSize: 13)),
        ],
      ),
    );
  }
}

class PartnerCard extends StatelessWidget {
  final String image;
  final String name;
  const PartnerCard({required this.image, required this.name});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 80,
      height: 80,
      margin: const EdgeInsets.only(right: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            spreadRadius: 1,
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: image.isNotEmpty
            ? Image.network(
                "${ApiConfig.origin}" + image,
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) {
                  return Container(
                    padding: const EdgeInsets.all(8),
                    child: Icon(
                      Icons.store,
                      color: Colors.grey.shade400,
                      size: 40,
                    ),
                  );
                },
              )
            : Container(
                padding: const EdgeInsets.all(8),
                child: Icon(Icons.store, color: Colors.grey.shade400, size: 40),
              ),
      ),
    );
  }
}
