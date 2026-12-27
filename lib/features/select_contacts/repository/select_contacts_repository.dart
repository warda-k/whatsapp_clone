import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_contacts/flutter_contacts.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:whatsapp_clone/common/utils/utils.dart';
import 'package:whatsapp_clone/models/user_model.dart';
import 'package:whatsapp_clone/features/chat/screens/mobile_chat_screen.dart';

final selectContactsRepositoryProvider = Provider(
  (ref) => SelectContactsRepository(
    firestore: FirebaseFirestore.instance,
  ),
);

class SelectContactsRepository {
  final FirebaseFirestore firestore;

  SelectContactsRepository({required this.firestore});

  void selectContact(Contact selectedContact, BuildContext context) async {
    try {
      final usersCollection = await firestore.collection('users').get();
      bool isFound = false;
      // Every number saved for this contact, in +<country><number> form.
      final contactNumbers = selectedContact.phones
          .map((p) => toInternational(
              p.normalizedNumber.isNotEmpty ? p.normalizedNumber : p.number))
          .where((n) => n.isNotEmpty)
          .toSet();
      for (var document in usersCollection.docs) {
        final userModel = UserModel.fromMap(document.data());
        if (contactNumbers.contains(userModel.phoneNumber)) {
          isFound = true;
          Navigator.of(context)
              .pushNamed(MobileChatScreen.routeName, arguments: {
            'name': userModel.name,
            'uid': userModel.uid,
          });
          break;
        }
      }
      if (!isFound) {
        showSnackBar(
            context, '${selectedContact.displayName} is not on WorldApp');
      }
    } catch (e) {
      showSnackBar(context, e.toString());
    }
  }

  Future<List<Contact>> getContacts(
      // BuildContext context,
      ) async {
    late List<Contact> contactsList = [];
    try {
      if (await FlutterContacts.requestPermission()) {
        contactsList = await FlutterContacts.getContacts(
          withProperties: true,
          withPhoto: true,
          withThumbnail: true,
        );
      }
    } catch (e) {
      // showSnackBar(context, e.toString());
      debugPrint(e.toString());
    }
    return contactsList;
  }
}

/// Country code added to numbers saved without one (e.g. 0301 1234567).
/// The original clone used +91 (India); change this for another country.
const kDefaultCountryCode = '92';

/// Turns "0301 123-4567", "00923011234567" or "+92 301 1234567" into "+923011234567".
String toInternational(String raw) {
  final hasPlus = raw.trim().startsWith('+');
  var digits = raw.replaceAll(RegExp(r'[^0-9]'), '');
  if (digits.isEmpty) return '';
  if (hasPlus) return '+$digits';
  if (digits.startsWith('00')) return '+${digits.substring(2)}';
  if (digits.startsWith('0')) digits = digits.substring(1);
  if (digits.startsWith(kDefaultCountryCode) && digits.length > 10) return '+$digits';
  return '+$kDefaultCountryCode$digits';
}
