import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

class ContactButton extends StatefulWidget {
  final String phoneNumber;
  final String message;
  final String role; // 'parent' | 'teacher'
  final IconData icon;

  const ContactButton({
    super.key,
    required this.phoneNumber,
    required this.message,
    required this.role,
    this.icon = Icons.chat_outlined,
  });

  @override
  State<ContactButton> createState() => _ContactButtonState();
}

class _ContactButtonState extends State<ContactButton> {
  bool _isLaunching = false;

  Future<void> _launchWhatsApp() async {
    setState(() {
      _isLaunching = true;
    });

    try {
      // Clean phone number (remove spaces, plus, hyphens)
      String cleanPhone = widget.phoneNumber.replaceAll(RegExp(r'[\s\-\+]'), '');
      if (cleanPhone.length == 10) {
        cleanPhone = '91$cleanPhone'; // Default to Indian country code
      }

      final uri = Uri.parse(
        'https://wa.me/$cleanPhone?text=${Uri.encodeComponent(widget.message)}',
      );

      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Could not open WhatsApp for ${widget.phoneNumber}'),
              backgroundColor: Colors.redAccent,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error launching WhatsApp: $e'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLaunching = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // Green WhatsApp color palette
    const whatsappColor = Color(0xFF25D366);

    return FilledButton.icon(
      style: FilledButton.styleFrom(
        backgroundColor: whatsappColor,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
      onPressed: _isLaunching ? null : _launchWhatsApp,
      icon: _isLaunching
          ? const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: Colors.white,
              ),
            )
          : Icon(widget.icon, size: 18),
      label: Text(
        'Contact ${widget.role == 'parent' ? 'Parent' : 'Teacher'}',
        style: const TextStyle(
          fontFamily: 'Inter',
          fontWeight: FontWeight.bold,
          fontSize: 14,
        ),
      ),
    );
  }
}
